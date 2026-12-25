function rows = check_layers_offline()
%TEST_LAYERS_OFFLINE  layers, route, RoadsFile and text-encoding tests with made-up data (no internet).
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
ky = 111195;
% ---- a small made-up terrain: a plane rising 20 deg towards the east, near 30 N
lat = linspace(30.02, 30.00, 41)';  lon = linspace(50.00, 50.02, 41);
kx = ky * cosd(mean(lat([1 end])));
[LO, ~] = meshgrid(lon, lat);
Z = single(tand(20) * (LO - lon(1)) * kx + 100);
t = struct('Z', Z, 'lat', lat, 'lon', lon, 'attribution', "test");
% a road running east-west at lat 29.995 (just SOUTH of the grid, outside it)
w = struct('id', 1, 'class', "primary", 'name', "", 'lat', [29.995; 29.995], 'lon', [49.99; 50.03]);
rd = struct('ways', w, 'bbox', [29.99 49.98 30.03 50.04], 'classes', "major", 'available', true);
L = sitetwin.layers(t, rd);
rows(end+1) = mkrow('layers: elevation equals the terrain', 'max difference 0', sprintf('%g', max(abs(double(L.elevation_m.values(:)) - double(Z(:))))), isequal(L.elevation_m.values, Z));
rows(end+1) = mkrow('layers: slope of a 20 deg plane', '20 deg (+-0.01) inside', sprintf('%.4f..%.4f', min(L.slope_deg.values(:)), max(L.slope_deg.values(:))), ...
    all(abs(L.slope_deg.values(:) - 20) < 0.01));
d0 = (30.00 - 29.995) * ky;                                    % southern row to the road
D = L.road_dist_m.values;
rows(end+1) = mkrow('layers: distance to a road outside the grid', sprintf('%.1f m at south edge (no clamp)', d0), sprintf('%.1f..%.1f m', min(D(end,:)), max(D(end,:))), ...
    all(abs(D(end,:) - d0) < 0.5));
exp1 = (lat - 29.995) * ky;
rows(end+1) = mkrow('layers: distance grows north exactly', 'max error < 0.5 m', sprintf('%.3f m', max(abs(D(:,20) - exp1))), max(abs(D(:,20) - exp1)) < 0.5);
rows(end+1) = mkrow('layers: description names classes and cap', 'contains "no cap" and "major"', char(extractBefore(L.road_dist_m.description, 40) + "..."), ...
    contains(L.road_dist_m.description, "no cap") && contains(L.road_dist_m.description, "major"));
L2 = sitetwin.layers(t, rd, MaxRoadDistM=300);
rows(end+1) = mkrow('layers: MaxRoadDistM cap', 'max = 300', sprintf('%g', max(L2.road_dist_m.values(:))), max(L2.road_dist_m.values(:)) == 300 && contains(L2.road_dist_m.description, "capped at 300"));
lastwarn('');
L3 = sitetwin.layers(t, struct('ways', w([]), 'bbox', [0 0 0 0], 'classes', "major", 'available', false));
[~, wid] = lastwarn;
rows(end+1) = mkrow('layers: no roads -> warning, no road layer', 'warning noRoads, 2 layers', sprintf('%s, %d layers', wid, numel(fieldnames(L3))), ...
    strcmp(wid, 'sitetwin:layers:noRoads') && ~isfield(L3, 'road_dist_m'));
lastwarn('');
L4 = sitetwin.layers(t);
[~, wid] = lastwarn;
rows(end+1) = mkrow('layers: roads not given -> no warning', 'no warning, 2 layers', sprintf('"%s", %d layers', wid, numel(fieldnames(L4))), isempty(wid) && numel(fieldnames(L4)) == 2);
try, sitetwin.layers(struct('Z', ones(2, 2, 'single'), 'lat', [1; 0], 'lon', [0 1])); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('layers: 2x2 grid refused', 'sitetwin:layers:input', id, strcmp(id, 'sitetwin:layers:input'));

% ---- route
ring = [30.015 50.005; 30.015 50.015; 30.005 50.015; 30.005 50.005; 30.015 50.005];
b = struct('ring', ring, 'length_km', 0);
T = sitetwin.route(b, t, L, Step=20);
seg = 2 * 6371008.8 * asin(sqrt(sind(diff(ring(:,1))/2).^2 + cosd(ring(1:end-1,1)).*cosd(ring(2:end,1)).*sind(diff(ring(:,2))/2).^2));
rows(end+1) = mkrow('route: last s_m = haversine length', '< 1e-6 m', sprintf('%.2e m', abs(T.s_m(end) - sum(seg))), abs(T.s_m(end) - sum(seg)) < 1e-6);
rows(end+1) = mkrow('route: s_m increasing, step <= 20 m', 'all diff > 0, max <= 20', sprintf('max %.3f m', max(diff(T.s_m))), all(diff(T.s_m) > 0) && max(diff(T.s_m)) <= 20 + 1e-9);
rows(end+1) = mkrow('route: closed', 'first = last point', sprintf('%g %g', T.lat(end) - T.lat(1), T.lon(end) - T.lon(1)), T.lat(end) == T.lat(1) && T.lon(end) == T.lon(1));
rows(end+1) = mkrow('route: columns', 's_m,lat,lon,elev_m,slope_deg,road_dist_m,road_dist_upper_bound,s3d_m', strjoin(T.Properties.VariableNames, ','), ...
    isequal(T.Properties.VariableNames, {'s_m','lat','lon','elev_m','slope_deg','road_dist_m','road_dist_upper_bound','s3d_m'}));
rows(end+1) = mkrow('route: units stored', 'm,deg,deg,m,deg,m,1,m', strjoin(T.Properties.VariableUnits, ','), isequal(T.Properties.VariableUnits, {'m','deg','deg','m','deg','m','1','m'}));
% upper bound: the searched road area is [29.99 49.98 30.03 50.04]; the road is at 29.995 (inside it)
ubm = L.road_dist_m.upper_bound;
ky0 = 111195;  kx0 = ky0 * cosd(mean(lat([1 end])));
[~, iN] = min(abs(lat - 30.02));  [~, iM] = min(abs(lat - 30.01));  [~, jM] = min(abs(lon - 50.01));  [~, jW] = min(abs(lon - 50.00));
dN = D(iN, jM);  eN = (30.03 - lat(iN)) * ky0;             % north row: 2780 m to the road, only 1112 m to the edge
dM = D(iM, jW);  eM = min([(lat(iM) - 29.99) * ky0, (30.03 - lat(iM)) * ky0, (lon(jW) - 49.98) * kx0, (50.04 - lon(jW)) * kx0]);
rows(end+1) = mkrow('upper bound: cell farther than the edge is flagged', sprintf('D=%.0f > edge=%.0f -> true', dN, eN), sprintf('flag=%d', ubm(iN, jM)), dN > eN && ubm(iN, jM));
rows(end+1) = mkrow('upper bound: cell nearer than the edge is not flagged', sprintf('D=%.0f < edge=%.0f -> false', dM, eM), sprintf('flag=%d', ubm(iM, jW)), dM < eM && ~ubm(iM, jW));
rows(end+1) = mkrow('upper bound: count in the description', 'description states the number of flagged cells', sprintf('%d flagged', nnz(ubm)), contains(L.road_dist_m.description, sprintf('%d of %d cells', nnz(ubm), numel(ubm))) && nnz(ubm) > 0);
mid = T.lat > 30.0 & T.road_dist_m < 556;
exR = T.road_dist_m > sitetwin.internal.edgeDist(T.lat, T.lon, [29.99 49.98 30.03 50.04], mean(lat([1 end])));
rows(end+1) = mkrow('upper bound: route flag follows the same rule', 'flag = (value > edge distance)', sprintf('%d flagged of %d', nnz(T.road_dist_upper_bound), height(T)), isequal(T.road_dist_upper_bound, exR));
Lc = sitetwin.layers(t, rd, MaxRoadDistM=300);
rows(end+1) = mkrow('upper bound: a capped cell is not an upper bound', 'no flag where value = cap', sprintf('%d flagged at cap', nnz(Lc.road_dist_m.upper_bound & Lc.road_dist_m.values == 300)), ~any(Lc.road_dist_m.upper_bound(Lc.road_dist_m.values == 300)));
clear mid
e = 100 + tand(20) * (T.lon - lon(1)) * kx;
rows(end+1) = mkrow('route: elevation equals the plane at the points', 'max error < 0.05 m', sprintf('%.4f m', max(abs(T.elev_m - e))), max(abs(T.elev_m - e)) < 0.05);
rows(end+1) = mkrow('route: road distance at the points', 'max error < 0.5 m', sprintf('%.3f m', max(abs(T.road_dist_m - (T.lat - 29.995) * ky))), max(abs(T.road_dist_m - (T.lat - 29.995) * ky)) < 0.5);
rows(end+1) = mkrow('route: no zone column when zones were not computed', 'no "zone" column', 'columns checked', ~ismember('zone', T.Properties.VariableNames));
T0 = sitetwin.route(b, t, L3);
rows(end+1) = mkrow('route: without road layer', 'no road_dist_m column', strjoin(T0.Properties.VariableNames, ','), ~ismember('road_dist_m', T0.Properties.VariableNames));

% ---- RoadsFile, class filter, Arabic text (written as UTF-8 and read back unchanged)
ar = char([1591 1585 1610 1602 32 1575 1604 1605 1604 1603]);
js = ['{"elements":[{"type":"way","id":1,"tags":{"highway":"primary","name":"' ar '"},"geometry":[{"lat":30.0,"lon":50.0},{"lat":30.001,"lon":50.001}]},' ...
      '{"type":"way","id":2,"tags":{"highway":"track"},"geometry":[{"lat":30.0,"lon":50.0},{"lat":30.002,"lon":50.0}]}]}'];
f = [tempname '.json'];  c = onCleanup(@() delete(f));
sitetwin.internal.writeText(f, js);
back = sitetwin.internal.readText(f);
fid = fopen(f, 'r');  nb = numel(fread(fid, Inf, 'uint8'));  fclose(fid);
rows(end+1) = mkrow('text: Arabic survives write+read', 'identical text, UTF-8 bytes', sprintf('same=%d, %d bytes for %d chars', isequal(back, js), nb, numel(js)), isequal(back, js) && nb == numel(js) + nnz(js > 127));   % every non-ASCII letter here takes 2 bytes in UTF-8
r1 = sitetwin.roads([29.9 49.9 30.1 50.1], RoadsFile=f, Verbose=false);
rows(end+1) = mkrow('RoadsFile: major filter, Arabic name', '1 way (track dropped), name intact', sprintf('%d way(s), name ok=%d', numel(r1.ways), strcmp(char(r1.ways(1).name), ar)), ...
    numel(r1.ways) == 1 && r1.available && strcmp(char(r1.ways(1).name), ar));
r2 = sitetwin.roads([29.9 49.9 30.1 50.1], RoadsFile=f, Classes="all", Verbose=false);
rows(end+1) = mkrow('RoadsFile: Classes="all" keeps both', '2 ways', sprintf('%d', numel(r2.ways)), numel(r2.ways) == 2);
try, sitetwin.roads([29.9 49.9 30.1 50.1], RoadsFile="no_such_file.json"); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('RoadsFile: missing file', 'sitetwin:roads:input', id, strcmp(id, 'sitetwin:roads:input'));
g = [tempname '.json'];  c2 = onCleanup(@() delete(g));
sitetwin.internal.writeText(g, '{"a":1}');
try, sitetwin.roads([29.9 49.9 30.1 50.1], RoadsFile=g); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('RoadsFile: not an Overpass answer', 'sitetwin:roads:input', id, strcmp(id, 'sitetwin:roads:input'));
% cache with an Arabic name written through roads' own cache path (unreachable server, so use the file writer directly)
cdir = tempname;  mkdir(cdir);  c3 = onCleanup(@() rmdir(cdir, 's'));
sitetwin.internal.writeText(fullfile(cdir, 'roads_major_S29.90000_W49.90000_N30.10000_E50.10000.json'), js);
r3 = sitetwin.roads([29.9 49.9 30.1 50.1], CacheDir=cdir, Endpoints="http://invalid.invalid/x", Verbose=false);
rows(end+1) = mkrow('roads cache: Arabic name read back', 'fromCache, name intact', sprintf('fromCache=%d, ok=%d', r3.fromCache, strcmp(char(r3.ways(1).name), ar)), r3.fromCache && strcmp(char(r3.ways(1).name), ar));

% ---- real stored data (needs the original clones: SITETWIN_SOURCES = folder holding sasg26)
src = getenv('SITETWIN_SOURCES');
demF = fullfile(src, 'sasg26', 'data', 'dem', 'dem_aoi.mat');  rdF = fullfile(src, 'sasg26', 'data', 'roads_osm.mat');
if isempty(src) || ~isfile(demF) || ~isfile(rdF)
    rows(end+1) = mkrow('stored real roads via RoadsFile + layers', 'needs SITETWIN_SOURCES', 'not found', false, true);
else
    S = load(rdF);  Dm = load(demF);  R0 = S.roads;
    el = cell(1, numel(R0));                                      % write the stored roads as an Overpass answer
    for k = 1:numel(R0)
        pts = arrayfun(@(a, o) sprintf('{"lat":%.7f,"lon":%.7f}', a, o), R0(k).lat, R0(k).lon, 'UniformOutput', false);
        el{k} = sprintf('{"type":"way","id":%d,"tags":{"highway":"%s"},"geometry":[%s]}', k, R0(k).class, strjoin(pts, ','));
    end
    jf = [tempname '.json'];  c4 = onCleanup(@() delete(jf));
    sitetwin.internal.writeText(jf, ['{"elements":[' strjoin(el, ',') ']}']);
    rr = sitetwin.roads([25.6 45.4 25.95 45.9], RoadsFile=jf, Classes="all", Verbose=false);
    same = numel(rr.ways) == numel(R0);
    if same, same = all(arrayfun(@(k) max(abs(rr.ways(k).lat - R0(k).lat)) < 1e-7 && max(abs(rr.ways(k).lon - R0(k).lon)) < 1e-7 && string(R0(k).class) == rr.ways(k).class, 1:numel(R0))); end
    rows(end+1) = mkrow('stored real roads: file -> RoadsFile', 'same ways, classes, coordinates (1e-7 deg)', sprintf('%d ways, identical=%d', numel(rr.ways), same), same);
    tt = struct('Z', single(Dm.Z), 'lat', Dm.lat(:), 'lon', Dm.lon(:)');
    LL = sitetwin.layers(tt, rr);
    [nr0, nc0] = size(Dm.Z);                                      % pixel size exactly as the original intrinsic_risk_grid
    [gx, gy] = gradient(double(Dm.Z), abs(Dm.lon(end) - Dm.lon(1)) / (nc0 - 1) * ky * cosd(mean(Dm.lat([1 end]))), abs(Dm.lat(1) - Dm.lat(end)) / (nr0 - 1) * ky);
    rows(end+1) = mkrow('stored DEM: slope equals original formula', 'max difference < 1e-9 deg', sprintf('%g', max(abs(LL.slope_deg.values(:) - atand(hypot(gx(:), gy(:)))))), max(abs(LL.slope_deg.values(:) - atand(hypot(gx(:), gy(:))))) < 1e-9);
    rows(end+1) = mkrow('stored DEM: elevation equals file', 'max difference 0 m', sprintf('%g', max(abs(double(LL.elevation_m.values(:)) - double(Dm.Z(:))))), isequal(LL.elevation_m.values, single(Dm.Z)));
    rows(end+1) = mkrow('stored DEM+roads: road_dist_m made, finite', 'all finite, min < 50 m', sprintf('%.1f..%.0f m', min(LL.road_dist_m.values(:)), max(LL.road_dist_m.values(:))), all(isfinite(LL.road_dist_m.values(:))) && min(LL.road_dist_m.values(:)) < 50);
end

% ---- view3d error and no-meaning-words rule
site = struct('terrain', t, 'layers', L, 'boundary', struct('ring', ring), 'roads', rd, 'route', T, 'attribution', "test");
try, sitetwin.view3d(site, ColorBy="nope", Visible=false); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('view3d: unknown layer', 'sitetwin:view3d:layer', id, strcmp(id, 'sitetwin:view3d:layer'));
fig = sitetwin.view3d(site, ColorBy="slope_deg", BoundaryColorBy="elevation_m", Visible=false);
rows(end+1) = mkrow('view3d: draws with colour by layer', 'a figure', class(fig), isa(fig, 'matlab.ui.Figure'));
close(fig);
root = fileparts(fileparts(mfilename('fullpath')));
files = [dir(fullfile(root, 'toolbox', '+sitetwin', '*.m')); dir(fullfile(root, 'toolbox', '+sitetwin', '+internal', '*.m'))];
bad = strings(0, 1);
for k = 1:numel(files)
    s = lower(fileread(fullfile(files(k).folder, files(k).name)));
    if ~isempty(regexp(s, 'risk|threat|intrusion|fiber|fibre|interrogator|cctv', 'once')), bad(end+1) = string(files(k).name); end %#ok<AGROW>
end
rows(end+1) = mkrow('+sitetwin: no risk / DAS words', 'no file contains them', char(strjoin(["none" bad(:)'], ' ') ), isempty(bad));
end
