function rows = net_build()
%NET_BUILD  The go / no-go gate: build a site never used during development, from an empty cache, with no code change.
%   Needs internet (one DEM tile of about 40 MB, one Overpass query). Overpass failures are reported as FAIL rows,
%   and the rest of the site is still checked.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
cache = fullfile(tempdir, 'sitetwin_test_build_cache');
if isfolder(cache), rmdir(cache, 's'); end
mkdir(cache);  c = onCleanup(@() rmdir(cache, 's'));
rs = rng;
site = sitetwin.build(Center=[23.24 57.26], Radius=3000, CacheDir=cache, Verbose=false);
rows(end+1) = mkrow('build: random stream unchanged', 'identical', 'compared', isequal(rs, rng));
b = site.boundary;  T = site.route;  L = site.layers;
rows(end+1) = mkrow('build: boundary closed', 'first = last', 'checked', isequal(b.ring(1,:), b.ring(end,:)));
rows(end+1) = mkrow('build: circle perimeter', '2*pi*3 km = 18.850 (+-0.1 %)', sprintf('%.4f km', b.length_km), abs(b.length_km / (2*pi*3) - 1) < 1e-3);
rows(end+1) = mkrow('build: every route point has a height', '0 NaN', sprintf('%d NaN of %d', nnz(isnan(T.elev_m)), height(T)), ~any(isnan(T.elev_m)));
rows(end+1) = mkrow('build: heights are realistic', 'inside 0..3500 m', sprintf('%.0f..%.0f m', min(T.elev_m), max(T.elev_m)), min(T.elev_m) > 0 && max(T.elev_m) < 3500);
rows(end+1) = mkrow('build: last s_m = boundary length', '< 0.1 %', sprintf('%.3f vs %.3f km', T.s_m(end)/1e3, b.length_km), abs(T.s_m(end) / (b.length_km * 1e3) - 1) < 1e-3);
rows(end+1) = mkrow('build: elevation and slope layers', 'both present', strjoin(string(fieldnames(L))', ','), isfield(L, 'elevation_m') && isfield(L, 'slope_deg'));
rows(end+1) = mkrow('build: Overpass answered', 'roads available', sprintf('available=%d, %d ways', site.roads.available, numel(site.roads.ways)), site.roads.available);
if site.roads.available && ~isempty(site.roads.ways)
    rows(end+1) = mkrow('build: road_dist_m layer', 'present', 'present', isfield(L, 'road_dist_m'));
end

% ---- a circle across four DEM tiles: no step at the joins (downloads about 155 MB)
rmdir(cache, 's');  mkdir(cache);
s4 = sitetwin.build(Center=[24.95 45.99], Radius=3000, CacheDir=cache, Verbose=false, RoadsFile=writeNoRoads(cache));
t = s4.terrain;  Z = double(t.Z);  lat = t.lat(:);  lon = t.lon(:)';
rows(end+1) = mkrow('four tiles: count', '4 tiles, grid crosses 25 N and 46 E', sprintf('%d tiles', numel(t.tiles)), ...
    numel(t.tiles) == 4 && lat(end) < 25 && lat(1) > 25 && lon(1) < 46 && lon(end) > 46);
jS = find(lon >= 46, 1);  iS = find(lat <= 25, 1);
dx = abs(diff(Z, 1, 2));  dy = abs(diff(Z, 1, 1));
rx = mean(dx(:, jS-1)) / mean(mean(dx(:, [jS-16:jS-3 jS+2:jS+15])));
ry = mean(dy(iS-1, :)) / mean(mean(dy([iS-16:iS-3 iS+2:iS+15], :)));
rows(end+1) = mkrow('four tiles: no step at the 46 E join', 'mean |dZ| ratio 0.7..1.3', sprintf('%.3f', rx), rx > 0.7 && rx < 1.3);
rows(end+1) = mkrow('four tiles: no step at the 25 N join', 'mean |dZ| ratio 0.7..1.3', sprintf('%.3f', ry), ry > 0.7 && ry < 1.3);
rows(end+1) = mkrow('four tiles: no NaN, realistic heights', '0 NaN, 0..1500 m', sprintf('%d NaN, %.0f..%.0f m', nnz(isnan(Z)), min(Z(:)), max(Z(:))), ~any(isnan(Z(:))) && min(Z(:)) > 0 && max(Z(:)) < 1500);
end

function f = writeNoRoads(dirName)
% an empty Overpass answer: this part of the test is about terrain, not about the server
f = fullfile(dirName, 'no_roads.json');
sitetwin.internal.writeText(f, '{"elements":[]}');
end
