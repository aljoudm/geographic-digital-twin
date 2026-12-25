function site = addZones(site, opts)
%ADDZONES  Optional: split the boundary into square cells and give every cell a number 1..K. Off by default.
%
%   Syntax:
%   site = sitetwin.addZones(site, Layers=["slope_deg" "road_dist_m"], Weights=[1 1], K=3)
%   site = sitetwin.addZones(site, Labels="my_label_layer")
%
%   Description:
%   The zone numbers have NO meaning attached. With a score, zone 1 simply has the smallest cell scores.
%   Cells (as in the method this is generalised from): squares of side CellSize [m] that the boundary crosses;
%   a cell whose boundary length is under MergeFrac*CellSize is merged into the neighbour that continues the boundary.
%
%   Own score:  every chosen layer is scaled to 0..1 with Scale ([lo hi] per layer, values clipped; default = min and
%               max over the site), combined with Weights (normalised to sum 1), smoothed with a Gaussian of Smooth
%               grid cells (default 0 = none), and the cell score is the Percentile (default 90) of the grid values
%               inside the cell. K-means (K groups, default 3) on the cell scores gives the zones; the thresholds are
%               the midpoints between sorted centres. Seed and Replicates control k-means (a local random stream is
%               used: the global random stream is not changed).
%   Own labels: Labels="layer_name" (a user layer of integer labels): each cell takes the most frequent label
%               inside it; the zone number is that label.
%   Step [m] (default 5) is the spacing of the boundary pieces used to measure lengths.
%
%   site.zones: cells (table: id, lat, lon, length_m, score, zone), k, centres, thresholds, params, pieces (struct with
%   the cell id of every boundary piece), squares. If a route exists, it gets a column "zone" (nearest boundary piece).
%
%   Inputs:
%     site  site structure.
%     Layers  list of layer names, default none: layers that make the score.
%     Weights  numbers, default equal weights.
%     Scale  scaling of each layer before the score, default none.
%     Smooth  cells, default 0: Gaussian smoothing of the score.
%     Percentile  0 to 100, default 90: percentile of the score in each square.
%     K  integer of 2 or more, default 3: number of zones.
%     Seed  number, default 20261123: seed of the k-means start (the global random stream is not touched).
%     Replicates  integer, default 50: k-means restarts.
%     CellSize  metres, default 250: side of the squares.
%     MergeFrac  default 0.25: small boundary pieces are merged into a neighbour.
%     Step  metres, default 5.
%     Labels  text, default "": use an existing layer of labels instead of a score.
%
%   Outputs:
%     site  the site with site.zones (cells, k, centres, thresholds, params, squares, length_km, note) and a zone column in site.route.
%
%   Example:
%       site = sitetwin.addZones(site, Layers="slope_deg", K=3);
%       disp(site.zones.k)
%
%   Limits:
%     Zone numbers carry no meaning. Needs the Statistics and Machine Learning Toolbox (k-means). The squares depend on the origin of the local frame.
%
%   See also: sitetwin.addLayer, sitetwin.layers, sitetwin.export
arguments
    site (1,1) struct
    opts.Layers (1,:) string = string.empty
    opts.Weights (1,:) double = []
    opts.Scale = []
    opts.Smooth (1,1) double {mustBeNonnegative} = 0
    opts.Percentile (1,1) double {mustBeInRange(opts.Percentile, 0, 100)} = 90
    opts.K (1,1) double {mustBeInteger, mustBeGreaterThanOrEqual(opts.K, 2)} = 3
    opts.Seed (1,1) double = 20261123
    opts.Replicates (1,1) double {mustBePositive, mustBeInteger} = 50
    opts.CellSize (1,1) double {mustBePositive} = 250
    opts.MergeFrac (1,1) double {mustBeNonnegative} = 0.25
    opts.Step (1,1) double {mustBePositive} = 5
    opts.Labels (1,1) string = ""
end
t = site.terrain;  ring = site.boundary.ring;  cs = opts.CellSize;
useLabels = opts.Labels ~= "";
lat = t.lat(:);  lon = t.lon(:)';
ky = 111195;  lat0 = mean(ring(:, 1));  lon0 = mean(ring(:, 2));  kx = ky * cosd(lat0);
[LO, LA] = meshgrid(lon, lat);
Gx = (LO - lon0) * kx;  Gy = (LA - lat0) * ky;

% ---- the value on the grid: a score, or labels
if useLabels
    if ~isfield(site.layers, opts.Labels), error('sitetwin:addZones:layer', 'The label layer "%s" does not exist.', opts.Labels); end
    V = double(site.layers.(opts.Labels).values);
    lv = V(isfinite(V));
    if isempty(lv) || any(lv ~= round(lv)), error('sitetwin:addZones:labels', 'The label layer "%s" must hold integer labels.', opts.Labels); end
    params = struct('Labels', opts.Labels, 'CellSize', cs, 'MergeFrac', opts.MergeFrac, 'Step', opts.Step);
else
    if isempty(opts.Layers), error('sitetwin:addZones:layers', 'Give Layers (and Weights), or Labels.'); end
    nL = numel(opts.Layers);
    w = opts.Weights;  if isempty(w), w = ones(1, nL); end
    if numel(w) ~= nL || any(w < 0) || sum(w) <= 0, error('sitetwin:addZones:weights', 'Weights must be %d non-negative numbers, not all zero.', nL); end
    w = w / sum(w);
    sc = opts.Scale;
    if isempty(sc), sc = NaN(nL, 2); end
    if ~isequal(size(sc), [nL 2]), error('sitetwin:addZones:scale', 'Scale must be a %dx2 matrix [lo hi] per layer, or empty.', nL); end
    score = zeros(size(Gx));
    for k = 1:nL
        nm = opts.Layers(k);
        if ~isfield(site.layers, nm)
            error('sitetwin:addZones:layer', 'The layer "%s" does not exist in this site (available: %s). If it is road_dist_m, the roads were not available.', nm, strjoin(string(fieldnames(site.layers))', ', '));
        end
        v = double(site.layers.(nm).values);
        if any(~isfinite(v(:))), error('sitetwin:addZones:nan', 'The layer "%s" has NaN cells; a score needs a value everywhere on the grid.', nm); end
        lo = sc(k, 1);  hi = sc(k, 2);
        if isnan(lo), lo = min(v(:)); end
        if isnan(hi), hi = max(v(:)); end
        if hi <= lo, error('sitetwin:addZones:scale', 'The scale of "%s" is empty (lo %g, hi %g).', nm, lo, hi); end
        sc(k, :) = [lo hi];
        score = score + w(k) * min(max((v - lo) / (hi - lo), 0), 1);
    end
    if opts.Smooth > 0, score = imgaussfilt(score, opts.Smooth); end
    V = score;
    params = struct('Layers', opts.Layers, 'Weights', w, 'Scale', sc, 'Smooth', opts.Smooth, 'Percentile', opts.Percentile, ...
        'K', opts.K, 'Seed', opts.Seed, 'Replicates', opts.Replicates, 'CellSize', cs, 'MergeFrac', opts.MergeFrac, 'Step', opts.Step);
end

% ---- the boundary in small pieces, and the square each piece lies in
x = (ring(:, 2) - lon0) * kx;  y = (ring(:, 1) - lat0) * ky;
seg = hypot(diff(x), diff(y));  mx = [];  my = [];  ml = [];
for i = 1:numel(seg)
    n = max(ceil(seg(i) / opts.Step), 1);  tt = ((1:n)' - 0.5) / n;
    mx = [mx; x(i) + tt * (x(i+1) - x(i))];  my = [my; y(i) + tt * (y(i+1) - y(i))];  ml = [ml; repmat(seg(i) / n, n, 1)]; %#ok<AGROW>
end
x0 = floor(min([x; Gx(:)]) / cs) * cs;  y0 = floor(min([y; Gy(:)]) / cs) * cs;
NX = ceil((max([x; Gx(:)]) - x0) / cs) + 1;  NY = ceil((max([y; Gy(:)]) - y0) / cs) + 1;
cid = @(px, py) (floor((py - y0) / cs)) * NX + floor((px - x0) / cs) + 1;
bid = cid(mx, my);
Lsq = accumarray(bid, ml, [NX * NY 1]);
sq = find(Lsq > 0);  nSq = numel(sq);

% ---- merge short edge cells into the neighbour that continues the boundary
lab = (1:NX * NY)';  thr = opts.MergeFrac * cs;  seq = bid(:);
while true
    glen = accumarray(lab(bid), ml, [NX * NY 1]);
    small = find(glen > 0 & glen < thr);  if isempty(small), break; end
    [~, o] = sort(glen(small));  small = small(o);
    s = lab(seq);  did = false;
    for g = small'
        idx = find(s == g);
        nb = [s(mod(idx - 2, numel(s)) + 1); s(mod(idx, numel(s)) + 1)];  nb = nb(nb ~= g);
        if isempty(nb), continue; end
        [~, j] = max(glen(nb));  lab(lab == g) = nb(j);  did = true;  break;
    end
    if ~did, break; end
end
ulab = unique(lab(sq));  ng = numel(ulab);
gidx = zeros(NX * NY, 1);  [~, loc] = ismember(lab(sq), ulab);  gidx(sq) = loc;
Lc = accumarray(gidx(bid), ml, [ng 1]);

% ---- one value per cell
pidx = gidx(cid(Gx(:), Gy(:)));  ok = pidx > 0 & isfinite(V(:));
if any(accumarray(pidx(ok), 1, [ng 1], [], 0) == 0)
    error('sitetwin:addZones:nodata', 'Some cells have no grid values inside them (the grid does not cover the whole boundary, or the layer is NaN there).');
end
if useLabels
    cellVal = accumarray(pidx(ok), V(ok), [ng 1], @mode);
    zone = cellVal;  centres = [];  thresholds = [];  k = numel(unique(zone));
else
    cellVal = double(accumarray(pidx(ok), V(ok), [ng 1], @(v) sitetwin.internal.percentile(v, opts.Percentile)));
    if numel(unique(cellVal)) < opts.K
        error('sitetwin:addZones:fewDistinct', ['There are %d distinct cell scores but K = %d groups are asked for. ' ...
            'Use a smaller K, a smaller CellSize, or layers that vary more along the boundary.'], numel(unique(cellVal)), opts.K);
    end
    stream = RandStream('twister', 'Seed', opts.Seed);
    [~, C] = kmeans(cellVal, opts.K, 'Replicates', opts.Replicates, 'Start', 'plus', 'Options', statset('Streams', stream));
    centres = sort(C(:));
    thresholds = (centres(1:end-1) + centres(2:end)) / 2;
    zone = ones(ng, 1);
    for j = 1:numel(thresholds), zone(cellVal >= thresholds(j)) = j + 1; end
    k = opts.K;
end

% ---- outputs
cy = floor((sq - 1) / NX);  cxs = (sq - 1) - cy * NX;
sqx = x0 + (cxs + 0.5) * cs;  sqy = y0 + (cy + 0.5) * cs;
cx = accumarray(loc, Lsq(sq) .* sqx, [ng 1]) ./ accumarray(loc, Lsq(sq), [ng 1]);
cyy = accumarray(loc, Lsq(sq) .* sqy, [ng 1]) ./ accumarray(loc, Lsq(sq), [ng 1]);
Z.cells = table((1:ng)', lat0 + cyy / ky, lon0 + cx / kx, Lc, cellVal, zone, ...
    'VariableNames', {'id', 'lat', 'lon', 'length_m', 'score', 'zone'});
Z.cells.Properties.VariableUnits = {'1', 'deg', 'deg', 'm', '1', '1'};
if useLabels, Z.cells.Properties.VariableNames{5} = 'label'; end
Z.k = k;  Z.centres = centres;  Z.thresholds = thresholds;  Z.params = params;
Z.pieces = struct('lat', lat0 + my / ky, 'lon', lon0 + mx / kx, 'length_m', ml, 'cell', gidx(bid));
Z.squares = struct('x_m', sqx, 'y_m', sqy, 'cell', loc, 'n', nSq, 'merged', nSq - ng);
Z.frame = struct('lat0', lat0, 'lon0', lon0, 'kx', kx, 'ky', ky);
Z.length_km = sum(ml) / 1e3;
Z.note = "Zone numbers carry no meaning; with a score, zone 1 has the smallest cell scores.";
site.zones = Z;

% ---- route: the zone of the nearest boundary piece
if isfield(site, 'route') && istable(site.route) && ~isempty(site.route)
    T = site.route;  hadZone = ismember('zone', T.Properties.VariableNames);
    rx = (T.lon - lon0) * kx;  ry = (T.lat - lat0) * ky;
    ip = sitetwin.internal.nearestPoint([mx my], [rx ry]);
    T.zone = zone(gidx(bid(ip)));
    if ~hadZone
        vu = T.Properties.VariableUnits;
        T.Properties.VariableUnits = [vu(1:end-1) {'1'}];
    end
    site.route = T;
end
site = sitetwin.internal.recordStep(site, "addZones", opts);
end
