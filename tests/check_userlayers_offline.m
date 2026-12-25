function rows = check_userlayers_offline()
%TEST_USERLAYERS_OFFLINE  addLayer and zones with made-up data and known answers (no internet).
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
ky = 111195;
lat = linspace(30.04, 30.00, 81)';  lon = linspace(50.00, 50.04, 81);
kx = ky * cosd(mean(lat([1 end])));
[LO, LA] = meshgrid(lon, lat);
Z = single(100 + 50 * (LO - lon(1)) / (lon(end) - lon(1)));
t = struct('Z', Z, 'lat', lat, 'lon', lon, 'attribution', "test");
L = sitetwin.layers(t);
ring = [30.030 50.010; 30.030 50.030; 30.010 50.030; 30.010 50.010; 30.030 50.010];
b = struct('ring', ring, 'length_km', 0);
site = struct('boundary', b, 'terrain', t, 'roads', [], 'layers', L, 'zones', [], 'route', sitetwin.route(b, t, L, Step=20));
tmp = tempname;  mkdir(tmp);  cl = onCleanup(@() rmdir(tmp, 's'));

% ---- grid: a linear field in lat/lon, on a different grid and in the opposite direction
g.lat = linspace(30.00, 30.04, 21)';  g.lon = linspace(50.04, 50.00, 17);       % ascending lat, descending lon
[GL, GA] = meshgrid(g.lon, g.lat);  g.Z = 2 * GA + 3 * GL;
s1 = sitetwin.addLayer(site, "lin", Source=g, Unit="1");
ex = 2 * LA + 3 * LO;
rows(end+1) = mkrow('addLayer grid: linear field resampled', 'error < 1e-9 (exact for linear)', sprintf('%.2e', max(abs(s1.layers.lin.values(:) - ex(:)))), max(abs(s1.layers.lin.values(:) - ex(:))) < 1e-9);
rows(end+1) = mkrow('addLayer: fields and origin', 'name,unit,values,origin,description; user', strjoin(fieldnames(s1.layers.lin)', ',') + " " + s1.layers.lin.origin, ...
    isequal(fieldnames(s1.layers.lin)', {'name', 'unit', 'values', 'origin', 'description'}) && s1.layers.lin.origin == "user" && isequal(size(s1.layers.lin.values), size(Z)));
g2 = g;  g2.lat = g.lat(6:15);  g2.Z = g.Z(6:15, :);                                  % covers only part of the site
s2 = sitetwin.addLayer(site, "part", Source=g2, Unit="1");
inPart = LA >= g2.lat(1) & LA <= g2.lat(end);
rows(end+1) = mkrow('addLayer grid: NaN outside the grid', 'NaN exactly outside', sprintf('%d NaN, %d expected', nnz(isnan(s2.layers.part.values)), nnz(~inPart)), isequal(isnan(s2.layers.part.values), ~inPart));

% ---- GeoTIFF
f = fullfile(tmp, 'g.tif');
R = georefcells([30.00 30.04], [50.00 50.04], [40 40], 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
[cx, cy] = meshgrid(50.04/40 * 0 + 50.00 + 0.04 * ((1:40) - 0.5) / 40, 30.04 - 0.04 * ((1:40)' - 0.5) / 40);
A = single(10 * (cy - 30) + 5 * (cx - 50));
geotiffwrite(f, A, R);
s3 = sitetwin.addLayer(site, "tif", Source=f, Unit="K");
ex3 = 10 * (LA - 30) + 5 * (LO - 50);  ins = LA > 30.0005 & LA < 30.0395 & LO > 50.0005 & LO < 50.0395;
rows(end+1) = mkrow('addLayer GeoTIFF: values', 'error < 1e-4 inside', sprintf('%.2e', max(abs(s3.layers.tif.values(ins) - ex3(ins)))), max(abs(s3.layers.tif.values(ins) - ex3(ins))) < 1e-4);
fp = fullfile(tmp, 'p.tif');
Rp = maprefcells([0 4000], [0 4000], [40 40]);
geotiffwrite(fp, A, Rp, 'CoordRefSysCode', 32639);
try, sitetwin.addLayer(site, "bad", Source=fp, Unit="K"); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('addLayer: projected GeoTIFF refused', 'sitetwin:addLayer:crs', id, strcmp(id, 'sitetwin:addLayer:crs'));

% ---- points CSV
P = table([30.020; 30.020; 30.025], [50.015; 50.025; 50.020], [1; 2; 3], 'VariableNames', {'lat', 'lon', 'value'});
fpts = fullfile(tmp, 'pts.csv');  writetable(P, fpts);
s4 = sitetwin.addLayer(site, "pts", Source=fpts, Unit="1", MaxDistance=300);
V = s4.layers.pts.values;
[~, i1] = min(abs(lat - 30.020));  [~, j1] = min(abs(lon - 50.015));
rows(end+1) = mkrow('addLayer points: value at a point', '1', sprintf('%g', V(i1, j1)), V(i1, j1) == 1);
dd = hypot((LO - 50.015) * kx, (LA - 30.020) * ky);  near1 = dd <= 300 & dd < hypot((LO - 50.025) * kx, (LA - 30.020) * ky) & dd < hypot((LO - 50.020) * kx, (LA - 30.025) * ky);
rows(end+1) = mkrow('addLayer points: nearest within 300 m, else NaN', 'cells of point 1 are 1; far cells NaN', sprintf('%d cells ok, %d NaN', all(V(near1) == 1), nnz(isnan(V))), all(V(near1) == 1) && isnan(V(1, 1)) && nnz(isnan(V)) > 0.5 * numel(V));
fl = fullfile(tmp, 'plane.csv');  [pa, pb] = meshgrid(30.00:0.01:30.04, 50.00:0.01:50.04);
writetable(table(pa(:), pb(:), 4 * pa(:) - 2 * pb(:), 'VariableNames', {'lat', 'lon', 'value'}), fl);
s5 = sitetwin.addLayer(site, "plane", Source=fl, Unit="1", Method="linear");
rows(end+1) = mkrow('addLayer points: linear interpolation of a plane', 'error < 1e-9', sprintf('%.2e', max(abs(s5.layers.plane.values(:) - (4 * LA(:) - 2 * LO(:))))), max(abs(s5.layers.plane.values(:) - (4 * LA(:) - 2 * LO(:)))) < 1e-9);

% ---- polygons CSV (two squares; the later one overlaps the first)
poly = table([1 1 1 1 2 2 2 2]', [30.01 30.01 30.03 30.03 30.02 30.02 30.035 30.035]', [50.01 50.03 50.03 50.01 50.02 50.035 50.035 50.02]', [7 7 7 7 9 9 9 9]', ...
    'VariableNames', {'polygon_id', 'lat', 'lon', 'value'});
fpo = fullfile(tmp, 'poly.csv');  writetable(poly, fpo);
lastwarn('');
s6 = sitetwin.addLayer(site, "poly", Source=fpo, Unit="1");
[~, wid] = lastwarn;
V = s6.layers.poly.values;
in1 = inpolygon(LO, LA, [50.01 50.03 50.03 50.01], [30.01 30.01 30.03 30.03]);  in2 = inpolygon(LO, LA, [50.02 50.035 50.035 50.02], [30.02 30.02 30.035 30.035]);
rows(end+1) = mkrow('addLayer polygons: value inside, NaN outside', 'poly 1 = 7, outside NaN', sprintf('%d cells = 7, %d NaN', nnz(V(in1 & ~in2) == 7), nnz(isnan(V))), all(V(in1 & ~in2) == 7) && all(isnan(V(~in1 & ~in2))));
rows(end+1) = mkrow('addLayer polygons: later polygon wins, with a warning', 'poly 2 = 9 in the overlap; warning overlap', sprintf('%d cells = 9; %s', nnz(V(in2) == 9), wid), all(V(in2) == 9) && strcmp(wid, 'sitetwin:addLayer:overlap'));

% ---- function handle
s7 = sitetwin.addLayer(site, "fh", Source=@(la, lo) la + lo, Unit="deg");
rows(end+1) = mkrow('addLayer function handle: values', 'lat + lon', sprintf('%.2e', max(abs(s7.layers.fh.values(:) - (LA(:) + LO(:))))), isequal(s7.layers.fh.values, LA + LO));
try, sitetwin.addLayer(site, "fh2", Source=@(la, lo) 1, Unit="1"); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('addLayer: wrong size from the handle', 'sitetwin:addLayer:handleSize', id, strcmp(id, 'sitetwin:addLayer:handleSize'));

% ---- errors
ids = strings(1, 5);
try, sitetwin.addLayer(site, "x", Source=g); catch e, ids(1) = e.identifier; end
try, sitetwin.addLayer(site, "1bad name", Source=g, Unit="1"); catch e, ids(2) = e.identifier; end
try, sitetwin.addLayer(site, "slope_deg", Source=g, Unit="1"); catch e, ids(3) = e.identifier; end
gout = g;  gout.lat = gout.lat + 5;
try, sitetwin.addLayer(site, "far", Source=gout, Unit="1"); catch e, ids(4) = e.identifier; end
try, sitetwin.addLayer(site, "nofile", Source=fullfile(tmp, 'nope.csv'), Unit="1"); catch e, ids(5) = e.identifier; end
rows(end+1) = mkrow('addLayer: no unit, bad name, used name, grid outside, no file', 'unit, name, exists, outside, file', strjoin(extractAfter(ids, "sitetwin:addLayer:"), ', '), ...
    isequal(ids, ["sitetwin:addLayer:unit" "sitetwin:addLayer:name" "sitetwin:addLayer:exists" "sitetwin:addLayer:outside" "sitetwin:addLayer:file"]));

% ---- zones: a user layer that is 1 on the west half of the boundary and 0 on the east half
site8 = sitetwin.addLayer(site, "west", Source=@(la, lo) double(lo < 50.020), Unit="1");
s0 = rng;  r0 = rand(1, 3);  rng(s0);
z = sitetwin.addZones(site8, Layers="west", K=2, CellSize=500, Seed=1);
s1r = rng;  rng(s0);  r1 = rand(1, 3);
rows(end+1) = mkrow('zones: global random stream unchanged', 'same next numbers', sprintf('%g %g', r0(1), r1(1)), isequal(s1r.State, s0.State));
C = z.zones.cells;  pc = z.zones.pieces;
isW = pc.lon < 50.020 - 0.006;  isE = pc.lon > 50.020 + 0.006;       % away from the 500 m cells that straddle the border
zp = C.zone(pc.cell);
rows(end+1) = mkrow('zones: two groups split west/east', 'pieces away from the border: west and east differ', sprintf('west %s, east %s', mat2str(unique(zp(isW))'), mat2str(unique(zp(isE))')), ...
    isscalar(unique(zp(isW))) && isscalar(unique(zp(isE))) && unique(zp(isW)) ~= unique(zp(isE)));
rows(end+1) = mkrow('zones: zone 1 has the smaller scores', 'score of zone 1 cells < zone 2 cells', sprintf('%.2f < %.2f', max(C.score(C.zone == 1)), min(C.score(C.zone == 2))), max(C.score(C.zone == 1)) < min(C.score(C.zone == 2)));
rows(end+1) = mkrow('zones: cell lengths add up to the boundary', '|sum - perimeter| < 0.01 m', sprintf('%.4f m', abs(sum(C.length_m) - z.zones.length_km * 1e3)), abs(sum(C.length_m) - z.zones.length_km * 1e3) < 0.01);
per = sum(2 * 6371008.8 * asin(sqrt(sind(diff(ring(:, 1)) / 2).^2 + cosd(ring(1:end-1, 1)) .* cosd(ring(2:end, 1)) .* sind(diff(ring(:, 2)) / 2).^2)));
rows(end+1) = mkrow('zones: length is close to the haversine perimeter', 'within 0.5%', sprintf('%.1f vs %.1f m', sum(C.length_m), per), abs(sum(C.length_m) / per - 1) < 0.005);
rows(end+1) = mkrow('zones: route gets a zone column', 'column zone, values in 1..2, unit 1', sprintf('%s, %s', mat2str(unique(z.route.zone)'), z.route.Properties.VariableUnits{end}), ...
    ismember('zone', z.route.Properties.VariableNames) && all(ismember(z.route.zone, 1:2)) && z.route.Properties.VariableUnits{end} == "1" && numel(z.route.Properties.VariableUnits) == width(z.route));
z2 = sitetwin.addZones(z, Layers="west", K=2, CellSize=500, Seed=1);
rows(end+1) = mkrow('zones: run twice gives the same zones', 'identical', string(isequal(z2.zones.cells, z.zones.cells)), isequal(z2.zones.cells, z.zones.cells) && width(z2.route) == width(z.route));
% weights are normalised: (2,2) equals (1,1)
za = sitetwin.addZones(site8, Layers=["west" "slope_deg"], Weights=[1 1], K=2, CellSize=500);
zb = sitetwin.addZones(site8, Layers=["west" "slope_deg"], Weights=[5 5], K=2, CellSize=500);
rows(end+1) = mkrow('zones: weights are normalised', 'same scores for [1 1] and [5 5]', sprintf('%.2e', max(abs(za.zones.cells.score - zb.zones.cells.score))), max(abs(za.zones.cells.score - zb.zones.cells.score)) < 1e-12);
% fewer distinct scores than K
try, sitetwin.addZones(site8, Layers="west", K=4, CellSize=500); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('zones: fewer distinct scores than K', 'sitetwin:addZones:fewDistinct', id, strcmp(id, 'sitetwin:addZones:fewDistinct'));
try, sitetwin.addZones(site8, Layers="road_dist_m", K=2); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('zones: a missing layer stops with a message', 'sitetwin:addZones:layer', id, strcmp(id, 'sitetwin:addZones:layer'));
% user labels pass through
site9 = sitetwin.addLayer(site, "lab", Source=@(la, lo) 1 + (lo >= 50.020) + 2 * (la > 30.020 & lo >= 50.020), Unit="1");
zl = sitetwin.addZones(site9, Labels="lab", CellSize=500);
pl = zl.zones.pieces;  lbl = zl.zones.cells.zone(pl.cell);
expect = 1 + (pl.lon >= 50.020) + 2 * (pl.lat > 30.020 & pl.lon >= 50.020);
away = abs(pl.lon - 50.020) > 0.002 & abs(pl.lat - 30.020) > 0.002;                % away from the label borders (cells are 500 m wide)
rows(end+1) = mkrow('zones: user labels pass through', 'cell label = most frequent label inside', sprintf('%.0f%% of pieces away from borders agree', 100 * mean(lbl(away) == expect(away))), mean(lbl(away) == expect(away)) > 0.9 && all(ismember(unique(lbl), [1 2 4])));
% a score with NaN is refused
site10 = sitetwin.addLayer(site, "holey", Source=g2, Unit="1");
try, sitetwin.addZones(site10, Layers="holey", K=2); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('zones: a layer with NaN cells is refused', 'sitetwin:addZones:nan', id, strcmp(id, 'sitetwin:addZones:nan'));
end
