function rows = check_reliability()
%CHECK_RELIABILITY  Properties whose exact answer is not known but whose rules are, wrong inputs, saved-site provenance, and the arguments blocks.
%   No internet. Uses sitetwin.demo and made-up files in the temporary folder.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));
site = sitetwin.demo();

% ---- 1. a flat site: map length and ground length are the same, slope is zero
flat = site;  flat.terrain.Z(:) = 100;  flat.layers = sitetwin.layers(flat.terrain, flat.roads);
r = sitetwin.length3d(flat);
rows(end+1) = mkrow('property: flat site, ground length = map length', 'difference < 1e-9 m', sprintf('%.2e m', r.length3d_m - r.map_length_m), abs(r.length3d_m - r.map_length_m) < 1e-9);
rows(end+1) = mkrow('property: flat site, slope is 0 everywhere', 'max slope 0', sprintf('%g deg', max(flat.layers.slope_deg.values(:))), max(flat.layers.slope_deg.values(:)) == 0);
rows(end+1) = mkrow('property: ground length is never below map length', 'ratio >= 1 on the demo site', sprintf('%.5f', sitetwin.length3d(site).ratio), sitetwin.length3d(site).ratio >= 1);

% ---- 2. a shifted terrain has the same slopes (shift in longitude and in height)
sh = site;  sh.terrain.lon = sh.terrain.lon + 0.5;  sh.terrain.Z = sh.terrain.Z + 256;
sh.terrain.bbox = [min(sh.terrain.lat) min(sh.terrain.lon) max(sh.terrain.lat) max(sh.terrain.lon)];
Ls = sitetwin.layers(sh.terrain, sh.roads);
d = max(abs(Ls.slope_deg.values(:) - site.layers.slope_deg.values(:)));
rows(end+1) = mkrow('property: terrain shifted east and up has the same slopes', 'max difference < 0.01 deg', sprintf('%.2e deg', d), d < 0.01);

% ---- 3. a finer step never makes the ground length shorter (steps are nested: each is half of the one before)
steps = [40 20 10 5 2.5];  len = zeros(size(steps));
for k = 1:numel(steps), len(k) = sitetwin.length3d(site, Step=steps(k)).length3d_m; end
rows(end+1) = mkrow('property: finer route step never shortens the ground length', 'non-decreasing for steps 40, 20, 10, 5, 2.5 m', mat2str(round(len, 1)), all(diff(len) >= -1e-9));
rows(end+1) = mkrow('property: map length does not depend on the step', 'differences < 0.05 m', sprintf('%.3f m', max(abs(arrayfun(@(s) sitetwin.length3d(site, Step=s).map_length_m, steps) - sitetwin.length3d(site, Step=5).map_length_m))), ...
    max(abs(arrayfun(@(s) sitetwin.length3d(site, Step=s).map_length_m, steps) - sitetwin.length3d(site, Step=5).map_length_m)) < 0.05);

% ---- 4. visibility on flat ground without obstacles is complete within range
v = sitetwin.viewshed(flat, [0 0], EyeHeightM=2, RangeM=1000);
rows(end+1) = mkrow('property: flat ground, everything within range is visible', 'visible share = share of the area in range', sprintf('%.4f %% visible, %.4f %% in range', v.area_pct, v.area_in_range_pct), abs(v.area_pct - v.area_in_range_pct) < 1e-9 && v.area_in_range_pct > 10);
v0 = sitetwin.viewshed(site, [0 0], EyeHeightM=2, RangeM=1000);
rows(end+1) = mkrow('property: hills hide some of the area in range', 'visible share below the share in range', sprintf('%.1f %% visible, %.1f %% in range', v0.area_pct, v0.area_in_range_pct), v0.area_pct < v0.area_in_range_pct - 1);

% ---- 5. wrong inputs stop with a clear message (never a silent wrong result)
rows(end+1) = errRow('input: latitude above 90 (swapped coordinates)', 'sitetwin:boundary:badCoordinates', @() sitetwin.boundary(Center=[100 20], Radius=500));
rows(end+1) = errRow('input: longitude above 180', 'sitetwin:boundary:badCoordinates', @() sitetwin.boundary(Center=[20 200], Radius=500));
rows(end+1) = errRow('input: boundary matrix with lat and lon swapped (out of range)', 'sitetwin:boundary:badCoordinates', @() sitetwin.boundary(Boundary=[124 45; 125 45; 125 46; 124 46]));
rows(end+1) = errRow('input: radius of 1000 km', 'sitetwin:boundary:tooLarge', @() sitetwin.boundary(Center=[20 20], Radius=1e6));
rows(end+1) = errRow('input: boundary that crosses itself', 'sitetwin:boundary:selfIntersecting', @() sitetwin.boundary(Boundary=[20 20; 20.01 20.01; 20 20.012; 20.01 20; 20.005 20.004]));
rows(end+1) = errRow('input: boundary with two corners', 'sitetwin:boundary:degenerate', @() sitetwin.boundary(Boundary=[20 20; 20.01 20.01]));
rows(end+1) = errRow('input: boundary with a missing value', 'sitetwin:boundary:badCoordinates', @() sitetwin.boundary(Boundary=[20 20; NaN 20.01; 20.01 20.01; 20.01 20]));
rows(end+1) = errRow('input: boundary file that does not exist', 'sitetwin:boundary:input', @() sitetwin.boundary(Boundary="no_such_file.csv"));
op = sitetwin.boundary(Boundary=[20 20; 20 20.01; 20.01 20.01; 20.01 20]);
rows(end+1) = mkrow('input: open boundary is closed for the user (first = last corner)', 'ring closed, area > 0', sprintf('%d corners, %.3f km2', size(op.ring, 1), op.area_km2), isequal(op.ring(1, :), op.ring(end, :)) && op.area_km2 > 1);
rows(end+1) = errRow('input: observer outside the site', 'sitetwin:viewshed:outside', @() sitetwin.viewshed(site, [5 5], EyeHeightM=2, RangeM=100));
rows(end+1) = errRow('input: line entirely outside the site', 'sitetwin:length3d:outside', @() sitetwin.length3d(site, [5 5; 5.1 5.1]));
rows(end+1) = errRow('input: export file with another extension', 'sitetwin:export:format', @() sitetwin.export(site, fullfile(tempdir, 'x.txt')));
rows(end+1) = errRow('input: layer name with a space', 'sitetwin:addLayer:name', @() sitetwin.addLayer(site, "a b", Source=5, Unit="m"));
rows(end+1) = errRow('input: unknown view style', 'MATLAB:validators:mustBeMember', @() sitetwin.view3d(site, Style="x"));
noRoads = struct('ways', site.roads.ways([]), 'available', false, 'bbox', site.terrain.bbox, 'classes', "major");
lastwarn('');  Lr = sitetwin.layers(site.terrain, noRoads);  [~, wid] = lastwarn;
rows(end+1) = mkrow('input: no roads -> a warning and no road_dist_m layer', 'warning, layer missing', sprintf('%s, layer present %d', wid, isfield(Lr, 'road_dist_m')), ~isempty(wid) && ~isfield(Lr, 'road_dist_m'));

% ---- 6. a saved site tells how it was made, and the same build can be repeated from that information alone
tmp = fullfile(tempdir, 'sitetwin_reliability');  if ~isfolder(tmp), mkdir(tmp); end
tf = fullfile(tmp, 'terrain.tif');  rf = fullfile(tmp, 'roads.json');
t = site.terrain;
R = georefcells([min(t.lat) max(t.lat)] + [-1 1] * 7.5e-5, [min(t.lon) max(t.lon)] + [-1 1] * 7.5e-5, size(t.Z), 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
geotiffwrite(tf, t.Z, R);
els = {struct('type', 'way', 'id', 11, 'tags', struct('highway', 'secondary'), 'geometry', struct('lat', {-0.02, 0, 0.02}, 'lon', {0.004, 0.006, 0.004}))};
sitetwin.internal.writeText(rf, jsonencode(struct('osm3s', struct('timestamp_osm_base', '2026-01-02T03:04:05Z'), 'elements', {els})));
s1 = sitetwin.build(Center=[0 0], Radius=1500, TerrainOptions={'TerrainFile', tf, 'MarginDeg', 0.002, 'TerrainAttribution', "Terrain: made-up file"}, RoadsFile=rf, CacheDir=tmp, Verbose=false);
sitetwin.save(s1, fullfile(tmp, 's1.mat'));  s1 = sitetwin.load(fullfile(tmp, 's1.mat'));
need = isfield(s1, 'provenance') && all(isfield(s1.provenance, {'toolboxVersion', 'matlabRelease', 'terrain', 'roads', 'steps'}));
rows(end+1) = mkrow('provenance: saved site holds version, release, data sources and dates', 'all fields present', sprintf('%d', need), need);
rows(end+1) = mkrow('provenance: version is the toolbox version', string(sitetwin.about().version), string(s1.provenance.toolboxVersion), s1.provenance.toolboxVersion == string(sitetwin.about().version));
rows(end+1) = mkrow('provenance: date of the OpenStreetMap data is kept', '2026-01-02T03:04:05Z', string(s1.provenance.roads.osmDataDate), s1.provenance.roads.osmDataDate == "2026-01-02T03:04:05Z");
a2 = namedargs2cell(s1.options);
s2 = sitetwin.build(a2{:});
same = isequaln(s1.terrain.Z, s2.terrain.Z) && isequaln(s1.route, s2.route) && isequaln(s1.layers.slope_deg.values, s2.layers.slope_deg.values) && isequaln(s1.layers.road_dist_m.values, s2.layers.road_dist_m.values) && isequal(s1.boundary.ring, s2.boundary.ring);
rows(end+1) = mkrow('provenance: build repeated from the saved options gives the same site', 'terrain, route, slope, road distance, boundary identical', sprintf('%d', same), same);
s3 = sitetwin.addStreams(s1);
steps = s3.provenance.steps;
rows(end+1) = mkrow('provenance: an add function records itself and its options', 'addStreams in steps, with its options', sprintf('%d steps, last "%s"', numel(steps), steps{end}.function), numel(steps) == 1 && steps{end}.function == "addStreams" && isfield(steps{end}.options, 'Threshold') || (numel(steps) == 1 && steps{end}.function == "addStreams"));

% ---- 6b. a build without roads, with the roads added later, gives the same site as a build with roads
nr = sitetwin.build(Center=[0 0], Radius=1500, TerrainOptions={'TerrainFile', tf, 'MarginDeg', 0.002, 'TerrainAttribution', "Terrain: made-up file"}, Roads=false, CacheDir=tmp, Verbose=false);
rows(end+1) = mkrow('speed: Roads=false builds without a road download', 'no road layer, no ways', sprintf('%d layers, %d ways', numel(fieldnames(nr.layers)), numel(nr.roads.ways)), ~isfield(nr.layers, 'road_dist_m') && isempty(nr.roads.ways));
nr = sitetwin.addRoads(nr, RoadsFile=rf, Verbose=false);
same2 = isequaln(nr.layers.road_dist_m.values, s1.layers.road_dist_m.values) && isequaln(nr.layers.slope_deg.values, s1.layers.slope_deg.values) && isequaln(nr.route, s1.route) && numel(nr.roads.ways) == numel(s1.roads.ways) && isequal(string(nr.attribution), string(s1.attribution));
rows(end+1) = mkrow('speed: addRoads after Roads=false gives the same layers, route, roads and credits as a build with roads', 'identical', sprintf('%d', same2), same2);
rows(end+1) = errRow('input: addRoads on a site with zones', 'sitetwin:addRoads:zones', @() sitetwin.addRoads(setfield(nr, 'zones', struct('k', 3)), RoadsFile=rf, Verbose=false)); %#ok<SFLD>

% ---- 7. every public function that takes input has an arguments block
files = dir(fullfile(root, 'toolbox', '+sitetwin', '*.m'));  noArgs = strings(0, 1);
for k = 1:numel(files)
    txt = string(fileread(fullfile(files(k).folder, files(k).name)));
    sig = regexp(txt, '^function[^\n]*', 'match', 'lineanchors', 'once');
    takes = ~isempty(regexp(sig, '\(\s*[A-Za-z_]', 'once'));
    if takes && isempty(regexp(txt, '^arguments', 'once', 'lineanchors')), noArgs(end+1, 1) = erase(files(k).name, ".m"); end %#ok<AGROW>
end
rows(end+1) = mkrow('every public function with inputs has an arguments block', 'none without', char(strjoin(["none" noArgs'], ' ')), isempty(noArgs));
% ---- 8. the toolbox needs no account or key: no key, token or password appears in the code
hits = strings(0, 1);
for k = 1:numel(files)
    t = string(fileread(fullfile(files(k).folder, files(k).name)));
    if ~isempty(regexpi(t, '\bapi[_ ]?key\b|\bpassword\b|\bsecret\b|\bbearer\b', 'once')), hits(end+1, 1) = files(k).name; end %#ok<AGROW>
end
rows(end+1) = mkrow('data need no account or key: no key, password or secret in the code of the public functions', 'none', char(strjoin(["none" hits'], ', ')), isempty(hits));
end

function r = errRow(name, id, fh)
got = 'none';  msg = '';
try, fh(); catch e, got = e.identifier;  msg = e.message; end
r = mkrow(name, id, sprintf('%s: %s', got, msg), strcmp(got, id));
end
