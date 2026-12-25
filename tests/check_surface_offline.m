function rows = check_surface_offline()
%TEST_SURFACE_OFFLINE  landcover, buildings and streams, and their display, with made-up data and known answers (no internet).
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'blocknet'), '-begin');
c0 = onCleanup(@() rmpath(fullfile(here, 'blocknet')));
tmp = tempname;  mkdir(tmp);  cl = onCleanup(@() rmdir(tmp, 's'));
[site, info] = mkSynthSite(tmp);

% ================= streams: planes and valleys with exact answers
ny = 60;  nx = 50;  ky = 111195;  lat = linspace(30.01, 30.00, ny)';  lon = linspace(50, 50.01, nx);
dy = 0.01 / (ny - 1) * ky;  dx = 0.01 / (nx - 1) * ky * cosd(30.005);
[X, Y] = meshgrid((0:nx-1) * dx, (0:ny-1) * dy);              % Y grows towards the south (row 1 = north)
mk = @(Zg) struct('terrain', struct('Z', single(Zg), 'lat', lat, 'lon', lon), 'layers', struct(), 'boundary', struct('ring', [30.005 50.005]));
sp = sitetwin.addStreams(mk(100 - 0.05 * Y), Threshold=0.01);
acc = sp.layers.upstream_area_km2.values / sp.streams.cell_km2;
rows(end+1) = mkrow('streams: plane sloping south, upstream cells at the south edge', 'every column = 60 cells exactly', sprintf('min %.4f max %.4f', min(acc(end, :)), max(acc(end, :))), all(abs(acc(end, :) - ny) < 1e-9));
valley = 100 - 0.05 * Y + 0.3 * abs(X - X(1, 25));
sv = sitetwin.addStreams(mk(valley), Threshold=0.5 * ny * nx * dx * dy / 1e6);
accv = sv.layers.upstream_area_km2.values / sv.streams.cell_km2;
rows(end+1) = mkrow('streams: V valley, all water leaves at the valley foot', 'outlet = all 3000 cells', sprintf('%.0f cells', accv(end, 25)), abs(accv(end, 25) - nx * ny) < 1e-9);
ln = sv.streams.lines;
allLon = vertcat(ln.lon);
rows(end+1) = mkrow('streams: channel lies on the valley floor', 'all vertices at column 25 (+-1 cell)', sprintf('lon %.6f..%.6f, floor at %.6f', min(allLon), max(allLon), lon(25)), ...
    all(abs(allLon - lon(25)) <= 1.01 * (lon(2) - lon(1))));
% conservation with a pit (a depression that must be filled)
Zp = 100 - 0.05 * Y;  Zp(30, 25) = Zp(30, 25) - 5;  Zp(31, 25) = Zp(31, 25) - 3;
sp2 = sitetwin.addStreams(mk(Zp), Threshold=0.01);
[tg, ~] = sitetwin.internal.flowDirections(double(Zp), dx, dy);
a2 = sitetwin.internal.flowAccumulation(tg);
rows(end+1) = mkrow('streams: pit is filled, water is conserved', 'sum over outlets = 3000; interior cells without a receiver = 0', ...
    sprintf('sum %.0f; %d interior sinks', sum(a2(tg == 0)), nnz(tg == 0 & ~isBorder(ny, nx))), sum(a2(tg == 0)) == nx * ny && nnz(tg == 0 & ~isBorder(ny, nx)) == 0);
% a flat plate with one exit on the border
Zf = zeros(ny, nx);  Zf(:, 1) = 1;  Zf(1:end-1, end) = 1;  Zf(end, end) = -1;  Zf(2:end-1, 2:end-1) = 0.5;
[tg3, ~] = sitetwin.internal.flowDirections(Zf, dx, dy);
a3 = sitetwin.internal.flowAccumulation(tg3);
rows(end+1) = mkrow('streams: flat ground drains to the only exit', 'no cycle; all 3000 cells reach outlets', sprintf('sum over outlets %.0f', sum(a3(tg3 == 0))), sum(a3(tg3 == 0)) == nx * ny);
rows(end+1) = mkrow('streams: says computed, not observed', 'computed=true, layer origin "computed", note has COMPUTED', sprintf('%d, %s', sp.streams.computed, sp.layers.upstream_area_km2.origin), ...
    sp.streams.computed && sp.layers.upstream_area_km2.origin == "computed" && contains(sp.streams.note, "COMPUTED") && contains(sp.streams.note, "not observed"));
s0 = sitetwin.addStreams(site, Threshold=0.5);
rows(end+1) = mkrow('streams: other layers and fields untouched', 'elevation_m, slope_deg, route identical', 'compared', ...
    isequal(s0.layers.elevation_m, site.layers.elevation_m) && isequal(s0.layers.slope_deg, site.layers.slope_deg) && isequal(s0.route, site.route) && isequal(s0.terrain, site.terrain));

% ================= buildings
sb = sitetwin.addBuildings(site, BuildingsFile=info.buildingsFile, Verbose=false);
B = sb.buildings;
rows(end+1) = mkrow('buildings: count (open way and relation without geometry dropped)', '100', sprintf('%d', B.count), B.count == 100);
rows(end+1) = mkrow('buildings: height source counts', 'tag 29, levels 30, default 41', sprintf('tag %d, levels %d, default %d', B.nTag, B.nLevels, B.nDefault), B.nTag == 29 && B.nLevels == 30 && B.nDefault == 41);
fp = B.footprints;  h = [fp.height_m];  src = [fp.height_source];
rows(end+1) = mkrow('buildings: "12.5 m" is read; "tall" is not a number', '12.5 from tag; default 6 [ASSUMED]', sprintf('%g (%s); %g (%s)', h(1), src(1), h(2), src(2)), h(1) == 12.5 && src(1) == "tag" && h(2) == 6 && contains(src(2), "[ASSUMED"));
rows(end+1) = mkrow('buildings: levels give 2 x 3 m, marked ASSUMED', '6 m, source mentions ASSUMED', sprintf('%g (%s)', h(31), src(31)), h(31) == 6 && contains(src(31), "ASSUMED"));
rows(end+1) = mkrow('buildings: every height that is not a tag is marked [ASSUMED', 'all non-tag sources contain ASSUMED', sprintf('%d of %d', nnz(contains(src(src ~= "tag"), "ASSUMED")), nnz(src ~= "tag")), all(contains(src(src ~= "tag"), "ASSUMED")));
sb8 = sitetwin.addBuildings(site, BuildingsFile=info.buildingsFile, DefaultHeight=8, Verbose=false);
h8 = [sb8.buildings.footprints.height_m];
isDef = startsWith(src, "default");
rows(end+1) = mkrow('buildings: DefaultHeight changes only the default ones', 'the 41 default ones at 8 m, the others unchanged', sprintf('%d of the default ones at 8 m; others unchanged=%d', nnz(h8(isDef) == 8), isequal(h8(~isDef), h(~isDef))), ...
    nnz(h8(isDef) == 8) == 41 && isequal(h8(~isDef), h(~isDef)));
arM = arrayfun(@(q) polyarea((q.lon - mean(q.lon)) * 111195 * cosd(mean(q.lat)), (q.lat - mean(q.lat)) * 111195), fp);  thr = median(arM);
sbm = sitetwin.addBuildings(site, BuildingsFile=info.buildingsFile, MaxAreaM2=thr, Verbose=false);
rows(end+1) = mkrow('buildings: MaxAreaM2 leaves out the larger footprints and says so', 'count = those not larger than the limit; ids listed; note says it', sprintf('%d kept of %d, %d ids, note %d', sbm.buildings.count, B.count, numel(sbm.buildings.leftOut), contains(sbm.buildings.note, 'left out')), sbm.buildings.count == nnz(arM <= thr) && numel(sbm.buildings.leftOut) == nnz(arM > thr) && contains(sbm.buildings.note, 'left out') && ~isfield(B, 'leftOut'));
f1 = fp(5);  xm = (f1.lon - mean(f1.lon)) * 111195 * cosd(10);  ym = (f1.lat - mean(f1.lat)) * 111195;
ar = polyarea(xm, ym);
rows(end+1) = mkrow('buildings: footprint area of a 20 m square', '400 m2 (+-2 %)', sprintf('%.1f m2, %d vertices', ar, numel(f1.lat)), abs(ar - 400) < 8 && numel(f1.lat) == 4);
rows(end+1) = mkrow('buildings: attribution and note', 'OpenStreetMap, ODbL; note counts the ASSUMED', B.note, any(contains(sb.attribution, "Buildings:")) && contains(B.note, "ASSUMED for 71"));
ef = fullfile(tmp, 'empty.json');  fid = fopen(ef, 'w');  fwrite(fid, '{"elements":[]}');  fclose(fid);
se = sitetwin.addBuildings(site, BuildingsFile=ef, Verbose=false);
rows(end+1) = mkrow('buildings: none in the area', 'count 0, available, note says none', sprintf('%d, %d, %s', se.buildings.count, se.buildings.available, extractBefore(se.buildings.note + " ", 40)), ...
    se.buildings.count == 0 && se.buildings.available && contains(se.buildings.note, "none in OpenStreetMap"));
lastwarn('');  bad = ["https://invalid.invalid/api/interpreter" "https://invalid2.invalid/api/interpreter"];
sf = sitetwin.addBuildings(site, Endpoints=bad, MaxAttempts=1, UseCurl=false, CacheDir=fullfile(tmp, 'c'), Verbose=false);
[~, wid] = lastwarn;
rows(end+1) = mkrow('buildings: server unreachable', 'warning, empty list, available=false, nothing cached', sprintf('%s, %d, %d', wid, sf.buildings.count, sf.buildings.available), ...
    strcmp(wid, 'sitetwin:addBuildings:unavailable') && sf.buildings.count == 0 && ~sf.buildings.available && isempty(dir(fullfile(tmp, 'c', 'buildings_*'))));

% ================= land cover
sl = sitetwin.addLandcover(site, File=info.landcoverFile, Verbose=false);
lc = sl.landcover;
% expected shares computed straight from the made-up raster, inside the terrain box
t = site.terrain;  la = t.lat(:);  lo = t.lon(:)';
A = info.landcover.A;  Rla = info.landcover.lat;  Rlo = info.landcover.lon;
mr = Rla >= min(la) & Rla <= max(la);  mc = Rlo >= min(lo) & Rlo <= max(lo);
sub = A(mr, mc);
expPct = @(code) 100 * nnz(sub == code) / numel(sub);
got = @(code) lc.classes.percent_in_grid(lc.classes.code == code);
d = max(abs([got(10) - expPct(10), got(30) - expPct(30), got(60) - expPct(60), got(80) - expPct(80)]));
rows(end+1) = mkrow('landcover: class shares in the grid vs the raster', 'within 0.3 percentage points', sprintf('max difference %.3f points (tree %.1f, grass %.1f, bare %.1f, water %.1f %%)', d, got(10), got(30), got(60), got(80)), d < 0.3);
rows(end+1) = mkrow('landcover: shares add up', '100 % in grid and in boundary', sprintf('%.3f, %.3f', sum(lc.classes.percent_in_grid), sum(lc.classes.percent_in_boundary)), ...
    abs(sum(lc.classes.percent_in_grid) - 100) < 1e-9 && abs(sum(lc.classes.percent_in_boundary) - 100) < 1e-9);
V = sl.layers.landcover_class.values;
at = @(la0, lo0) V(find(abs(la - la0) == min(abs(la - la0)), 1), find(abs(lo - lo0) == min(abs(lo - lo0)), 1));
pts = [9.97 9.96 60; 10.04 9.96 10; 10.002 9.96 30; 10.002 10.05 80];
vals = arrayfun(@(k) at(pts(k, 1), pts(k, 2)), 1:4);
rows(end+1) = mkrow('landcover: layer value at four known places', '60, 10, 30, 80', mat2str(vals), isequal(vals, pts(:, 3)'));
rows(end+1) = mkrow('landcover: layer, unit, origin, credit', 'class code, derived, CC BY 4.0 in attribution', sl.layers.landcover_class.unit + ", " + sl.layers.landcover_class.origin, ...
    sl.layers.landcover_class.unit == "class code" && any(contains(sl.attribution, "ESA WorldCover") & contains(sl.attribution, "CC BY 4.0")) && size(V, 1) == numel(la) && size(V, 2) == numel(lo));
rows(end+1) = mkrow('landcover: other layers untouched', 'elevation_m, slope_deg identical', 'compared', isequal(sl.layers.elevation_m, site.layers.elevation_m) && isequal(sl.layers.slope_deg, site.layers.slope_deg));
tn = [string(sitetwin.internal.worldcoverTiles([24.9 45.9 25.0 46.1])), string(sitetwin.internal.worldcoverTiles([21.3 43.5 21.4 43.6])), ...
      string(sitetwin.internal.worldcoverTiles([-33.6 -70.7 -33.4 -70.5])), string(sitetwin.internal.worldcoverTiles([47.2 11.3 47.4 11.5]))];
rows(end+1) = mkrow('landcover: tile names (3 x 3 degrees, south-west corner)', 'N24E045, N21E042, S36W072, N45E009', strjoin(tn, ', '), isequal(tn, ["N24E045" "N21E042" "S36W072" "N45E009"]));
tn2 = sitetwin.internal.worldcoverTiles([23.9 44.9 24.1 45.1]);
rows(end+1) = mkrow('landcover: a box on a tile corner needs 4 tiles', '4 names', strjoin(tn2, ','), numel(tn2) == 4);
try, sitetwin.addLandcover(site, File=fullfile(tmp, 'nofile.tif'), Verbose=false); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('landcover: missing file', 'sitetwin:addLandcover:file', id, strcmp(id, 'sitetwin:addLandcover:file'));
far = site;  far.terrain.lat = far.terrain.lat + 20;
try, sitetwin.addLandcover(far, File=info.landcoverFile, Verbose=false); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('landcover: file does not cover the site', 'sitetwin:addLandcover:coverage', id, strcmp(id, 'sitetwin:addLandcover:coverage'));
try, sitetwin.addLandcover(site, Verbose=false, CacheDir=fullfile(tmp, 'nocache')); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('landcover: download needed but internet blocked', 'sitetwin:fetchFile:failed (no crash elsewhere)', id, strcmp(id, 'sitetwin:fetchFile:failed') || strcmp(id, 'sitetwin:test:networkBlocked'));

% ================= display: view3d and the viewer
full = sl;  full.buildings = sb.buildings;  full.streams = s0.streams;  full.layers.upstream_area_km2 = s0.layers.upstream_area_km2;
full.attribution = unique([sl.attribution(:); sb.attribution(:)], 'stable');
f0 = sitetwin.view3d(site, Visible=false);
rows(end+1) = mkrow('view3d: a site without the new parts shows no note', 'no COMPUTED, ASSUMED or Land cover text', sprintf('%d', hasText(f0, 'COMPUTED') + hasText(f0, 'ASSUMED') + hasText(f0, 'Land cover')), ...
    ~hasText(f0, 'COMPUTED') && ~hasText(f0, 'ASSUMED') && ~hasText(f0, 'Land cover'));
nPatch0 = numel(findobj(f0, 'Type', 'patch'));  close(f0);
f1 = sitetwin.view3d(full, Visible=false, Window=2500, Landcover=true);
rows(end+1) = mkrow('view3d: notes on the figure', 'COMPUTED (streams), ASSUMED (buildings), Land cover legend, CC BY credit', ...
    sprintf('%d %d %d %d', hasText(f1, 'COMPUTED from the 30 m DEM (not observed)'), hasText(f1, 'ASSUMED for 71'), hasText(f1, 'Tree cover'), hasText(f1, 'CC BY 4.0')), ...
    hasText(f1, 'COMPUTED from the 30 m DEM (not observed)') && hasText(f1, 'ASSUMED for 71') && hasText(f1, 'Tree cover') && hasText(f1, 'CC BY 4.0'));
nPatch1 = numel(findobj(f1, 'Type', 'patch'));  close(f1);
rows(end+1) = mkrow('view3d: buildings drawn as one mesh', 'one more patch than without buildings (+legend squares)', sprintf('%d -> %d', nPatch0, nPatch1), nPatch1 > nPatch0);
f2 = sitetwin.view3d(full, Visible=false, ShowStreams=false, ShowBuildings=false);
rows(end+1) = mkrow('view3d: switches off', 'no stream, building or land-cover text', sprintf('%d', hasText(f2, 'COMPUTED') + hasText(f2, 'ASSUMED') + hasText(f2, 'Land cover')), ...
    ~hasText(f2, 'COMPUTED') && ~hasText(f2, 'ASSUMED') && ~hasText(f2, 'Land cover') && ~hasText(f2, 'ESA WorldCover'));
close(f2);
fa = fullfile(tmp, 'a.html');  fb = fullfile(tmp, 'b.html');
sitetwin.viewer(full, Mode="none", File=fa, Title="t");  sitetwin.viewer(site, Mode="none", File=fb, Title="t");
Da = pageData(fa);  Db = pageData(fb);
nA = nnz(cellfun(@(b) b.a == 1, Da.buildings));
rows(end+1) = mkrow('viewer: buildings, streams and land cover in the page', '100 buildings (71 assumed), streams, 4 legend classes', ...
    sprintf('%d buildings (%d assumed), %d streams, %d classes, %d notes', numel(Da.buildings), nA, numel(Da.streams), numel(Da.landcover.legend), numel(Da.notes)), ...
    numel(Da.buildings) == 100 && nA == 71 && ~isempty(Da.streams) && numel(Da.landcover.legend) == 4 && numel(Da.notes) == 3);
rows(end+1) = mkrow('viewer: the notes say computed and assumed', 'COMPUTED ... (not observed); ASSUMED', strjoin(string(Da.notes), ' | '), ...
    any(contains(string(Da.notes), "COMPUTED")) && any(contains(string(Da.notes), "not observed")) && any(contains(string(Da.notes), "ASSUMED")));
rows(end+1) = mkrow('viewer: a site without them has none', 'no buildings, streams, land cover, notes', sprintf('%d %d %d %d', numel(Db.buildings), numel(Db.streams), ~isempty(Db.landcover), numel(Db.notes)), ...
    isempty(Db.buildings) && isempty(Db.streams) && isempty(Db.landcover) && isempty(Db.notes));
% the page script must at least parse
[st, ~] = system('node --version');
if st == 0
    html = fileread(fa);  tok = regexp(html, '<script>(.*?)</script>', 'tokens');
    js = tok{end}{1};  jf = fullfile(tmp, 'page.js');  fid = fopen(jf, 'w');  fwrite(fid, js);  fclose(fid);
    [st2, out] = system(['node --check "' jf '"']);
    rows(end+1) = mkrow('viewer: page script parses (node --check)', 'no syntax error', strtrim(out) + "exit " + st2, st2 == 0);
else
    rows(end+1) = mkrow('viewer: page script parses (node --check)', 'node available', 'node not found', false, true);
end
end

function tf = hasText(f, str)
t = findobj(f, 'Type', 'text');
tf = any(arrayfun(@(h) any(contains(string(h.String), str)), t));
end

function m = isBorder(ny, nx)
[R, C] = ndgrid(1:ny, 1:nx);
m = reshape(R == 1 | R == ny | C == 1 | C == nx, [], 1);
end

function D = pageData(file)
html = fileread(file);
tok = regexp(html, '<script id="sitedata" type="application/json">(.*?)</script>', 'tokens', 'once');
D = jsondecode(strrep(tok{1}, '<\/', '</'));
if isfield(D, 'buildings') && isstruct(D.buildings), D.buildings = num2cell(D.buildings); end
if isfield(D, 'streams') && isnumeric(D.streams), D.streams = num2cell(D.streams, 2); end
end
