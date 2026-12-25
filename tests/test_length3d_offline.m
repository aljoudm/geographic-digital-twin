function rows = test_length3d_offline()
%TEST_LENGTH3D_OFFLINE  Length over the terrain surface (route column s3d_m and sitetwin.length3d) against known answers.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
ky = 111195;  ny = 161;  nx = 161;
lat = linspace(10.03, 9.99, ny)';  lon = linspace(20, 20.04, nx);
kx = ky * cosd(mean(lat([1 end])));
[LO, LA] = meshgrid(lon, lat);
X = (LO - lon(1)) * kx;  Y = (LA - lat(end)) * ky;          % metres east / north
mk = @(Zg) mkSite(Zg, lat, lon);
R = 6371008.8;
hv = @(a, b) 2 * R * asin(sqrt(sind((b(1) - a(1)) / 2)^2 + cosd(a(1)) * cosd(b(1)) * sind((b(2) - a(2)) / 2)^2));

% ---- 1. plane rising 0.2 m per m towards the east, line along a row: length x sqrt(1 + 0.2^2)
S = mk(100 + 0.2 * X);
a = [lat(80) lon(20)];  b = [lat(80) lon(140)];
r = sitetwin.length3d(S, [a; b]);
Lh = hv(a, b);
rows(end+1) = mkrow('length3d: plane, line uphill', 'map length x sqrt(1 + 0.2^2)', sprintf('%.3f m vs %.3f m (ratio %.6f)', r.length3d_m, Lh * sqrt(1.04), r.ratio), abs(r.length3d_m / (Lh * sqrt(1.04)) - 1) < 1e-4 && abs(r.map_length_m - Lh) < 1e-3);
rows(end+1) = mkrow('length3d: map length of the line vs one haversine', 'within 1 mm (pieces follow a parallel, the chord is a great circle)', sprintf('%.3e m', abs(r.map_length_m - Lh)), abs(r.map_length_m - Lh) < 1e-3);
% ---- 2. the same plane, line across the slope: no extra length
c = [lat(20) lon(60); lat(140) lon(60)];
r = sitetwin.length3d(S, c);
rows(end+1) = mkrow('length3d: plane, line along the contour (north-south)', 'ratio = 1', sprintf('%.8f', r.ratio), abs(r.ratio - 1) < 1e-7);
% ---- 3. diagonal line: slope along the line = 0.2 cos(45 deg)
d = [lat(140) lon(20); lat(20) lon(140)];
r = sitetwin.length3d(S, d);
dx = (lon(140) - lon(20)) * kx;  dy = (lat(20) - lat(140)) * ky;  s = 0.2 * dx / hypot(dx, dy);
rows(end+1) = mkrow('length3d: plane, diagonal line', 'ratio = sqrt(1 + (0.2 cos a)^2)', sprintf('%.6f vs %.6f', r.ratio, sqrt(1 + s^2)), abs(r.ratio - sqrt(1 + s^2)) < 2e-4);
% ---- 4. a row over a zig-zag: node to node, exact
Zz = 100 + 15 * mod(round((LO - lon(1)) / (lon(2) - lon(1))), 2);          % alternate columns 0 / 15 m
Sz = mk(Zz);
a = [lat(80) lon(1)];  b = [lat(80) lon(121)];                              % 120 cells = 3600 m of map length
r = sitetwin.length3d(Sz, [a; b], Step=5);
hp = hv([lat(80) lon(1)], [lat(80) lon(2)]);
exp3 = 0;  for q = 1:120, exp3 = exp3 + hypot(hv([lat(80) lon(q)], [lat(80) lon(q+1)]), 15); end
rows(end+1) = mkrow('length3d: zig-zag of 15 m over 30 m cells, node to node', 'sum of sqrt(cell^2 + 15^2) over 120 cells', sprintf('%.4f vs %.4f m', r.length3d_m, exp3), abs(r.length3d_m / exp3 - 1) < 1e-5);
% ---- 5. flat: equal
Sf = mk(zeros(ny, nx));
r = sitetwin.length3d(Sf);
rows(end+1) = mkrow('length3d: flat ground, whole boundary', 'length3d = map length', sprintf('%.9f m vs %.9f m', r.length3d_m, r.map_length_m), abs(r.length3d_m - r.map_length_m) < 1e-6 && r.excess_m == 0);
% ---- 6. the route column
H = hills(X, Y);  Sh = mk(H);
T = Sh.route;
Tn = sitetwin.route(Sh.boundary, Sh.terrain, Sh.layers, Step=20, Length3D=false);
rows(end+1) = mkrow('route: s3d_m is the last column, unit m', 's3d_m, m', string(T.Properties.VariableNames{end}) + ", " + T.Properties.VariableUnits{end}, T.Properties.VariableNames{end} == "s3d_m" && T.Properties.VariableUnits{end} == "m");
same = isequal(T(:, 1:end-1), Tn);
rows(end+1) = mkrow('route: all earlier columns identical to the route without s3d_m', 'identical (s_m unchanged)', sprintf('identical=%d, columns %d vs %d', same, width(T) - 1, width(Tn)), same);
rows(end+1) = mkrow('route: s3d_m >= s_m, starts at 0, increasing', 'true', sprintf('first %g, min(s3d-s) %.3g, max diff step %.2f', T.s3d_m(1), min(T.s3d_m - T.s_m), max(diff(T.s3d_m))), T.s3d_m(1) == 0 && all(T.s3d_m >= T.s_m - 1e-9) && all(diff(T.s3d_m) > 0));
rl = sitetwin.length3d(Sh, "boundary");
rows(end+1) = mkrow('route: last s3d_m = sitetwin.length3d of the boundary', 'within 1e-6 relative', sprintf('%.4f vs %.4f m', T.s3d_m(end), rl.length3d_m), abs(T.s3d_m(end) / rl.length3d_m - 1) < 1e-6);
rows(end+1) = mkrow('route: last s_m still the map length', 'equals length3d map length', sprintf('%.4f vs %.4f m', T.s_m(end), rl.map_length_m), abs(T.s_m(end) - rl.map_length_m) < 1e-3);
% ---- 7. finer pieces change the answer very little (convergence)
r5 = sitetwin.length3d(Sh, "boundary", Step=5);  r1 = sitetwin.length3d(Sh, "boundary", Step=1);  r20 = sitetwin.length3d(Sh, "boundary", Step=20);
rows(end+1) = mkrow('length3d: step 5 m vs 1 m', 'differ by less than 0.1 %', sprintf('5 m: %.2f, 1 m: %.2f, 20 m: %.2f', r5.length3d_m, r1.length3d_m, r20.length3d_m), abs(r5.length3d_m / r1.length3d_m - 1) < 1e-3);
rows(end+1) = mkrow('length3d: ratio on hills', '> 1', sprintf('%.5f (mean |slope| %.2f deg)', r5.ratio, r5.mean_abs_slope_deg), r5.ratio > 1 && r5.excess_m > 0);
% ---- 8. inputs
tb = table(a(1) * [1; 1], [a(2); b(2)], 'VariableNames', {'lat', 'lon'});
rt = sitetwin.length3d(Sz, tb);
rows(end+1) = mkrow('length3d: table with lat and lon', 'same as the array', sprintf('%.4f vs %.4f', rt.length3d_m, exp3), abs(rt.length3d_m / exp3 - 1) < 1e-5);
try, sitetwin.length3d(Sz, [1 2]); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('length3d: a single point', 'sitetwin:length3d:input', id, strcmp(id, 'sitetwin:length3d:input'));
lastwarn('');  ro = sitetwin.length3d(Sz, [lat(80) lon(1); lat(80) lon(160) + 0.1]);
[~, wid] = lastwarn;
rows(end+1) = mkrow('length3d: line leaves the grid', 'warning, outside points counted', sprintf('%s, %d outside', wid, ro.points_outside_grid), strcmp(wid, 'sitetwin:length3d:outside') && ro.points_outside_grid > 0);
rows(end+1) = mkrow('length3d: states the DEM limit', 'text mentions the 30 m DEM and a lower bound', char(r5.limit), contains(r5.limit, "30 m DEM") && contains(r5.limit, "at least"));
end

function S = mkSite(Z, lat, lon)
t = struct('Z', single(Z), 'lat', lat, 'lon', lon, 'attribution', "test", 'bbox', [min(lat) min(lon) max(lat) max(lon)]);
b = sitetwin.boundary(Boundary=[lat(30) lon(30); lat(30) lon(130); lat(130) lon(130); lat(130) lon(30)]);
L = sitetwin.layers(t);
S = struct('boundary', b, 'terrain', t, 'roads', [], 'layers', L, 'zones', [], 'route', sitetwin.route(b, t, L, Step=20), 'attribution', "test");
end

function Z = hills(X, Y)
Z = 300 + 40 * sin(X / 400) .* cos(Y / 300) + 25 * sin(X / 170 + Y / 230) + 60 * exp(-((X - 2500).^2 + (Y - 2200).^2) / 4e5);
end
