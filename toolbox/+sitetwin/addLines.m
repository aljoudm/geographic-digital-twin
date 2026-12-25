function site = addLines(site, opts)
%ADDLINES  Lines from OpenStreetMap (railway, road or power line) in the area of the site, joined into one line.
%
%   Syntax:
%   site = sitetwin.addLines(site, Type="railway")
%   site = sitetwin.addLines(site, Type="railway", Name="Haramain", AsRoute=true)
%   site = sitetwin.addLines(site, Type="powerline", LinesFile="saved.json")
%
%   Description:
%   Type: "railway" (railway=rail; sidings, yards and spurs left out unless Service=true), "road" (main roads: motorway
%   to tertiary and their links) or "powerline" (power=line). Name keeps only ways whose name, name:en, ref or operator
%   contains the text (case ignored). The ways come from the Overpass API (a cache is used; LinesFile reads a saved
%   Overpass JSON answer "out geom tags;" instead of the internet). Ways that leave the area are returned whole.
%
%   Joining: two way ends closer than JoinTol metres (default 3) are the same point. Connected ways become a chain. If a
%   chain branches, the longest path between two of its ends is kept and the other ways are listed as unused. Chains are
%   then linked end to end, starting from the longest chain, as long as the next chain starts within GapMax metres
%   (default 2000). Every such link is a GAP (a place where the data has no way): it is reported, never hidden. Chains
%   that run alongside the line already built (more than half of their points within ParallelM metres, default 300:
%   the second track of a double line) are NOT linked: a line must not double back. They and any chain that is too far
%   to link are listed in unlinked.
%
%   Result: site.lines.<Type> with
%     ways      table of the downloaded ways (id, name, ref, operator, service, length_m)
%     chains    struct array: ways (ids), lat, lon, length_m
%     line      the linked line: lat, lon, s_m (distance along it, haversine, sphere 6371008.8 m), gapAfter (true where
%               the segment to the next vertex is a straight gap), length_m, gap_m (total length of the gaps)
%     gaps      table: from_chain, to_chain, gap_m, lat, lon (where the gap starts)
%     unlinked  chains left out (index and length), unused  ways dropped from branches
%   AsRoute=true makes the line the route of the site (open line, Step metres apart, with the layer values and the column
%   on_gap). The route is the LONGEST CHAIN only, unless BridgeGaps=true, which crosses the gaps with straight lines
%   (flagged with on_gap). Parts of the line outside the terrain grid are cut off, and the warning says how much.
%
%   Inputs:
%     site  site structure.
%     Type  "railway", "road" or "powerline". Required.
%     Name  text, default "": keep only ways whose name, reference or operator contains this text.
%     Service  true or false, default false: include sidings and yards (railway).
%     JoinTol  metres, default 3: ends closer than this are joined.
%     GapMax  metres, default 2000: the longest gap that is reported as a gap.
%     ParallelM  metres, default 300: parallel lines closer than this are treated as one.
%     LinesFile  text, default "": a saved Overpass answer.
%     AsRoute  true or false, default false: use the joined line as the route of the site.
%     BridgeGaps  true or false, default false: close gaps by straight pieces.
%     Step  metres, default 20: spacing of the route points.
%     CacheDir [text, default: sitetwin_cache in the temporary folder], Endpoints, MaxAttempts [count, 2], RetryPause [s, 3], Timeout [s, 60], UseCurl [true], Verbose [true]: download settings and messages.
%
%   Outputs:
%     site  the site with site.lines.<type>: ways, chains, joined line with its length, gaps, attribution. With AsRoute=true also site.route.
%
%   Example:
%       site = sitetwin.addLines(site, Type="railway");   % needs: internet
%
%   Limits:
%     OpenStreetMap is not complete; gaps are reported, never hidden. A joined line is only as good as the ways.
%
%   See also: sitetwin.roads, sitetwin.length3d, sitetwin.route
arguments
    site (1,1) struct
    opts.Type (1,1) string {mustBeMember(opts.Type, ["railway" "road" "powerline"])}
    opts.Name (1,1) string = ""
    opts.Service (1,1) logical = false
    opts.JoinTol (1,1) double {mustBePositive} = 3
    opts.GapMax (1,1) double {mustBePositive} = 2000
    opts.ParallelM (1,1) double {mustBePositive} = 300
    opts.LinesFile (1,1) string = ""
    opts.AsRoute (1,1) logical = false
    opts.BridgeGaps (1,1) logical = false
    opts.Step (1,1) double {mustBePositive} = 20
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.Endpoints (1,:) string = ["https://overpass.private.coffee/api/interpreter" "https://overpass-api.de/api/interpreter"]
    opts.MaxAttempts (1,1) double = 2
    opts.RetryPause (1,1) double = 3
    opts.Timeout (1,1) double = 60
    opts.UseCurl (1,1) logical = true
    opts.Verbose (1,1) logical = true
end
if ~isfield(opts, 'Type'), error('sitetwin:addLines:input', 'Type is required: "railway", "road" or "powerline".'); end
type = opts.Type;
bb = round(site.terrain.bbox * 1e5) / 1e5;
switch type
    case "railway"
        filt = '["railway"="rail"]';  if ~opts.Service, filt = [filt '["service"!~"."]']; end
    case "road"
        filt = '["highway"~"^(motorway|trunk|primary|secondary|tertiary|motorway_link|trunk_link|primary_link|secondary_link|tertiary_link)$"]';
    case "powerline"
        filt = '["power"="line"]';
end
tag = char(type);
q = sprintf('[out:json][timeout:180];way%s(%.5f,%.5f,%.5f,%.5f);out geom tags;', filt, bb(1), bb(2), bb(3), bb(4));
txt = '';  available = false;
if opts.LinesFile ~= ""
    if ~isfile(opts.LinesFile), error('sitetwin:addLines:input', 'LinesFile not found: %s', opts.LinesFile); end
    txt = sitetwin.internal.readText(opts.LinesFile);  available = true;
else
    if ~isfolder(opts.CacheDir), mkdir(opts.CacheDir); end
    key = sitetwin.internal.djb2(filt);
    cf = fullfile(opts.CacheDir, sprintf('lines_%s_%s_S%.5f_W%.5f_N%.5f_E%.5f.json', tag, string(key), bb(1), bb(2), bb(3), bb(4)));
    if isfile(cf) && dir(cf).bytes > 0
        txt = sitetwin.internal.readText(cf);  available = true;
    else
        [txt, ~, lastMsg] = sitetwin.internal.overpassQuery(q, opts);
        if isempty(txt)
            warning('sitetwin:addLines:unavailable', 'The lines could not be downloaded from any Overpass endpoint (last error: %s). Nothing was changed.', lastMsg);
            return
        end
        sitetwin.internal.writeText(cf, txt);  available = true;
    end
end
W = parseLines(txt, type);
if type == "railway" && ~opts.Service, W = subsetWays(W, W.service == ""); end
if opts.Name ~= ""
    hay = lower(W.name + " " + W.nameEn + " " + W.ref + " " + W.operator);
    keep = contains(hay, lower(opts.Name));
    W = subsetWays(W, keep);
end
if isempty(W.id)
    warning('sitetwin:addLines:none', 'No %s ways were found in this area%s.', type, ternary(opts.Name ~= "", " with the name """ + opts.Name + """", ""));
    return
end
ky = 111195;  lat0 = mean(site.terrain.bbox([1 3]));  kx = ky * cosd(lat0);
R = 6371008.8;
wl = zeros(numel(W.id), 1);
for k = 1:numel(W.id), wl(k) = pathLength(W.lat{k}, W.lon{k}, R); end

% ---- join: ends within JoinTol are one node
nw = numel(W.id);
E = zeros(2 * nw, 2);
for k = 1:nw, E(2*k-1, :) = [W.lon{k}(1) * kx, W.lat{k}(1) * ky];  E(2*k, :) = [W.lon{k}(end) * kx, W.lat{k}(end) * ky]; end
nodeOf = clusterPoints(E, opts.JoinTol);
sN = nodeOf(1:2:end);  tN = nodeOf(2:2:end);
% closed ways or parallel ways between the same two nodes: keep the longest per node pair
[sN2, tN2] = deal(min(sN, tN), max(sN, tN));
used = true(nw, 1);  dropped = false(nw, 1);
selfLoop = sN2 == tN2;
used(selfLoop) = false;
pairKey = sN2 * 1e7 + tN2;
for u = unique(pairKey(~selfLoop))'
    ii = find(pairKey == u & ~selfLoop);
    if numel(ii) > 1, [~, o] = max(wl(ii)); ii(o) = [];  used(ii) = false; end
end
dropped = ~used;
ids = find(used);
G = graph(sN(ids), tN(ids), wl(ids));
comp = conncomp(G);
chains = struct('ways', {}, 'lat', {}, 'lon', {}, 'length_m', {});
branchDrop = false(nw, 1);
for c = 1:max(comp)
    nodes = find(comp == c);
    eIdx = find(ismember(sN(ids), nodes));  we = ids(eIdx);
    if numel(we) == 0, continue, end
    deg = degree(G, nodes);
    ends = nodes(deg == 1);
    if all(deg <= 2) && ~isempty(ends)
        a = ends(1);  b = ends(2);
    elseif isempty(ends)                                   % a ring: cut it at the first node
        a = nodes(1);  b = nodes(1);
    else                                                   % branching: the two ends farthest apart along the ways
        Dm = distances(G, ends, ends);  [~, im] = max(Dm(:));  [ia, ib] = ind2sub(size(Dm), im);  a = ends(ia);  b = ends(ib);
    end
    if a == b
        nb = neighbors(G, a);  nb = nb(1);  pth = [a nb];  tmpG = rmedge(G, a, nb);
        p2 = shortestpath(tmpG, nb, a);  pth = [a p2];
    else
        pth = shortestpath(G, a, b);
    end
    wayPath = zeros(numel(pth) - 1, 1);
    for j = 1:numel(pth) - 1
        cand = ids(((sN(ids) == pth(j) & tN(ids) == pth(j+1)) | (sN(ids) == pth(j+1) & tN(ids) == pth(j))));
        [~, o] = max(wl(cand));  wayPath(j) = cand(o);
    end
    la = [];  lo = [];
    for j = 1:numel(wayPath)
        k = wayPath(j);  wla = W.lat{k};  wlo = W.lon{k};
        if sN(k) ~= pth(j), wla = flipud(wla);  wlo = flipud(wlo); end        % oriented along the path
        if j > 1, wla = wla(2:end);  wlo = wlo(2:end); end
        la = [la; wla];  lo = [lo; wlo]; %#ok<AGROW>
    end
    chains(end+1) = struct('ways', W.id(wayPath)', 'lat', la, 'lon', lo, 'length_m', pathLength(la, lo, R)); %#ok<AGROW>
    branchDrop(setdiff(we, wayPath)) = true;
end
[~, ord] = sort([chains.length_m], 'descend');  chains = chains(ord);
nC = numel(chains);

% ---- link the chains end to end from the longest one; every link is a gap
lineLat = chains(1).lat;  lineLon = chains(1).lon;  gapAfter = false(numel(lineLat), 1);
usedC = false(nC, 1);  usedC(1) = true;  par = false(nC, 1);
gaps = struct('from_chain', {}, 'to_chain', {}, 'gap_m', {}, 'lat', {}, 'lon', {});
lastChain = 1;  firstChain = 1;
while true
    best = Inf;  bc = 0;  bAtEnd = true;  bRev = false;
    pe = [lineLon(end) * kx, lineLat(end) * ky];  ps = [lineLon(1) * kx, lineLat(1) * ky];
    for c = find(~usedC & ~par)'
        if isParallel(chains(c), lineLat, lineLon, kx, ky, opts.ParallelM), par(c) = true;  continue, end
        c0 = [chains(c).lon(1) * kx, chains(c).lat(1) * ky];  c1 = [chains(c).lon(end) * kx, chains(c).lat(end) * ky];
        cand = [norm(pe - c0) true false; norm(pe - c1) true true; norm(ps - c1) false false; norm(ps - c0) false true];
        [d, ic] = min(cand(:, 1));
        if d < best, best = d;  bc = c;  bAtEnd = logical(cand(ic, 2));  bRev = logical(cand(ic, 3)); end
    end
    if bc == 0 || best > opts.GapMax, break, end
    cl = chains(bc).lat;  co = chains(bc).lon;  if bRev, cl = flipud(cl);  co = flipud(co); end
    usedC(bc) = true;
    if bAtEnd
        gaps(end+1) = struct('from_chain', lastChain, 'to_chain', bc, 'gap_m', gapLen(lineLat(end), lineLon(end), cl(1), co(1), R), 'lat', lineLat(end), 'lon', lineLon(end)); %#ok<AGROW>
        gapAfter(end) = true;
        lineLat = [lineLat; cl];  lineLon = [lineLon; co];  gapAfter = [gapAfter; false(numel(cl), 1)];
        lastChain = bc;
    else
        gaps(end+1) = struct('from_chain', bc, 'to_chain', firstChain, 'gap_m', gapLen(cl(end), co(end), lineLat(1), lineLon(1), R), 'lat', cl(end), 'lon', co(end)); %#ok<AGROW>
        ga = false(numel(cl), 1);  ga(end) = true;
        lineLat = [cl; lineLat];  lineLon = [co; lineLon];  gapAfter = [ga; gapAfter];
        firstChain = bc;
    end
end
s = [0; cumsum(hav(lineLat(1:end-1), lineLon(1:end-1), lineLat(2:end), lineLon(2:end), R))];
Ln.lat = lineLat;  Ln.lon = lineLon;  Ln.s_m = s;  Ln.gapAfter = gapAfter;  Ln.length_m = s(end);
Ln.gap_m = sum([gaps.gap_m]);  Ln.chainsUsed = find(usedC)';

out.type = type;
out.ways = table(W.id, W.name, W.ref, W.operator, W.service, wl, 'VariableNames', {'id', 'name', 'ref', 'operator', 'service', 'length_m'});
out.ways.Properties.VariableUnits = {'1', '', '', '', '', 'm'};
out.chains = chains;
out.line = Ln;
if isempty(gaps), out.gaps = table(zeros(0, 1), zeros(0, 1), zeros(0, 1), zeros(0, 1), zeros(0, 1), 'VariableNames', {'from_chain', 'to_chain', 'gap_m', 'lat', 'lon'});
else, out.gaps = struct2table(gaps); end
out.unlinked = struct('chain', {}, 'length_m', {}, 'parallel', {});
for c = find(~usedC)', out.unlinked(end+1) = struct('chain', c, 'length_m', chains(c).length_m, 'parallel', par(c)); end
out.unused = W.id(branchDrop | dropped)';
out.bbox = bb;  out.available = available;  out.options = rmfield(opts, intersect(fieldnames(opts), {'Endpoints'}));
out.attribution = sitetwin.internal.attribution("osm");
if opts.Verbose
    fprintf('sitetwin.addLines: %d %s ways -> %d chain(s); line %.3f km, %d gap(s) totalling %.1f m, %d chain(s) not linked, %d way(s) unused\n', ...
        numel(W.id), type, nC, Ln.length_m / 1e3, numel(gaps), Ln.gap_m, nnz(~usedC), numel(out.unused));
end
if ~isempty(gaps)
    warning('sitetwin:addLines:gaps', 'The %s line has %d gap(s) where OpenStreetMap has no way (%.1f m in total, largest %.1f m). They are listed in site.lines.%s.gaps.', ...
        type, numel(gaps), Ln.gap_m, max([gaps.gap_m]), type);
end
if ~isfield(site, 'lines') || isempty(site.lines), site.lines = struct(); end
site.lines.(char(type)) = out;
if ~any(contains(string(site.attribution), "OpenStreetMap"))
    site.attribution = [site.attribution(:); out.attribution(:)];
end

% ---- as route
if opts.AsRoute
    if opts.BridgeGaps, la = lineLat;  lo = lineLon;  ga = gapAfter;
    else
        la = chains(1).lat;  lo = chains(1).lon;  ga = false(numel(la), 1);
        if ~isempty(gaps)
            warning('sitetwin:addLines:partial', 'The route is the longest chain only (%.3f km of a %.3f km line); BridgeGaps=true crosses the %d gap(s) with straight lines.', ...
                chains(1).length_m / 1e3, Ln.length_m / 1e3, numel(gaps));
        end
    end
    bbx = site.terrain.bbox;
    inb = la >= bbx(1) & la <= bbx(3) & lo >= bbx(2) & lo <= bbx(4);
    if ~all(inb)
        r = diff([0; inb; 0]);  st = find(r == 1);  en = find(r == -1) - 1;
        [~, o] = max(en - st);
        cut = numel(la) - (en(o) - st(o) + 1);
        la = la(st(o):en(o));  lo = lo(st(o):en(o));  ga = ga(st(o):en(o));
        warning('sitetwin:addLines:cut', '%d vertices of the line lie outside the terrain grid and were cut off; the route is the longest part inside. Use a larger site to keep more.', cut);
    end
    if numel(la) < 2, error('sitetwin:addLines:outside', 'The line has fewer than 2 vertices inside the terrain grid.'); end
    T = sitetwin.route(struct('ring', [la lo]), site.terrain, site.layers, Step=opts.Step, Closed=false);
    sv = [0; cumsum(hav(la(1:end-1), lo(1:end-1), la(2:end), lo(2:end), R))];
    onGap = false(height(T), 1);
    for j = find(ga(:)')
        onGap = onGap | (T.s_m >= sv(j) - 1e-6 & T.s_m <= sv(j+1) + 1e-6);
    end
    T.on_gap = onGap;
    T.Properties.VariableUnits = [T.Properties.VariableUnits(1:end-1) {'1'}];
    site.route = T;
    site.zones = [];                                   % zones were made for the old route
end
site = sitetwin.internal.recordStep(site, "addLines", opts);
end

% =====================================================================================================
function W = parseLines(txt, type)
d = jsondecode(txt);
if ~isfield(d, 'elements'), error('sitetwin:addLines:badReply', 'The answer has no "elements" field.'); end
els = d.elements;  n = numel(els);
W = struct('id', zeros(0, 1), 'name', strings(0, 1), 'nameEn', strings(0, 1), 'ref', strings(0, 1), 'operator', strings(0, 1), ...
    'service', strings(0, 1), 'lat', {{}}, 'lon', {{}});
for k = 1:n
    if iscell(els), e = els{k}; else, e = els(k); end
    if ~isfield(e, 'geometry') || ~isfield(e, 'tags'), continue, end
    tg = e.tags;
    ok = (type == "railway" && isfield(tg, 'railway') && string(tg.railway) == "rail") || ...
         (type == "road" && isfield(tg, 'highway')) || (type == "powerline" && isfield(tg, 'power') && string(tg.power) == "line");
    if ~ok, continue, end
    g = e.geometry;  if numel(g) < 2, continue, end
    W.id(end+1, 1) = e.id;
    W.name(end+1, 1) = tagOf(tg, 'name');  W.nameEn(end+1, 1) = tagOf(tg, 'name_en');
    W.ref(end+1, 1) = tagOf(tg, 'ref');  W.operator(end+1, 1) = tagOf(tg, 'operator');  W.service(end+1, 1) = tagOf(tg, 'service');
    W.lat{end+1, 1} = [g.lat]';  W.lon{end+1, 1} = [g.lon]';
end
end

function s = tagOf(tg, f)
if isfield(tg, f), s = string(tg.(f)); else, s = ""; end
end

function W = subsetWays(W, keep)
f = fieldnames(W);
for i = 1:numel(f), W.(f{i}) = W.(f{i})(keep); end
end

function L = pathLength(la, lo, R)
if numel(la) < 2, L = 0; return, end
L = sum(hav(la(1:end-1), lo(1:end-1), la(2:end), lo(2:end), R));
end

function d = hav(la1, lo1, la2, lo2, R)
a = sind((la2 - la1) / 2).^2 + cosd(la1) .* cosd(la2) .* sind((lo2 - lo1) / 2).^2;
d = 2 * R * asin(min(sqrt(a), 1));
end

function d = gapLen(la1, lo1, la2, lo2, R)
d = hav(la1, lo1, la2, lo2, R);
end

function id = clusterPoints(P, tol)
% points closer than tol (metres, flat frame) share a node id (single linkage)
n = size(P, 1);  id = (1:n)';
ix = sitetwin.internal.withinRange(P, tol);
for i = 1:n
    for j = ix{i}
        a = find1(id, i);  b = find1(id, j);
        if a ~= b, id(max(a, b)) = min(a, b); end
    end
end
for i = 1:n, id(i) = find1(id, i); end
[~, ~, id] = unique(id);
end

function r = find1(id, i)
r = i;
while id(r) ~= r, r = id(r); end
end

function tf = isParallel(ch, lineLat, lineLon, kx, ky, tol)
% true when more than half of the chain lies within tol metres of the line (sampled every ~50 m)
sa = densify(lineLat, lineLon, kx, ky);  sb = densify(ch.lat, ch.lon, kx, ky);
[~, d] = sitetwin.internal.nearestPoint(sa, sb);
tf = mean(d <= tol) > 0.5;
end

function P = densify(la, lo, kx, ky)
x = lo * kx;  y = la * ky;
s = [0; cumsum(hypot(diff(x), diff(y)))];
if s(end) < 1, P = [x y]; return, end
[su, iu] = unique(s);
q = unique([0:50:s(end), s(end)])';
P = [interp1(su, x(iu), q), interp1(su, y(iu), q)];
end

function out = ternary(c, a, b)
if c, out = a; else, out = b; end
end
