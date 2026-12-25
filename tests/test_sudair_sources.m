function rows = test_sudair_sources()
%TEST_SUDAIR_SOURCES  The Sudair example (score = 0.4 slope + 0.25 road distance, K = 3, 250 m cells) against the original
%   zone_classify, run in MATLAB on the same stored DEM and roads. SKIPPED unless SITETWIN_SOURCES points to the folder
%   that holds the clones DAS-map- and sasg26 (read only).
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));
src = getenv('SITETWIN_SOURCES');
if isempty(src) || ~isfolder(fullfile(src, 'DAS-map-')) || ~isfolder(fullfile(src, 'sasg26'))
    rows(end+1) = mkrow('Sudair zones vs original zone_classify', 'equal', 'SITETWIN_SOURCES not set', false, true);
    return
end
b = sitetwin.boundary(Boundary=fullfile(root, 'examples', 'sites', 'sudair.csv'));
rows(end+1) = mkrow('Sudair boundary length and area', '32.3044 km and 29.0824 km2', sprintf('%.4f km, %.4f km2', b.length_km, b.area_km2), ...
    round(b.length_km, 4) == 32.3044 && round(b.area_km2, 4) == 29.0824);
ring = b.ring;  lat0 = mean(ring(:, 1));  lon0 = mean(ring(:, 2));
D = load(fullfile(src, 'sasg26', 'data', 'dem', 'dem_aoi.mat'));
t = struct('Z', single(D.Z), 'lat', D.lat(:), 'lon', D.lon(:)', 'attribution', "stored");
R = load(fullfile(src, 'sasg26', 'data', 'roads_major', 'roads_osm.mat'));
ways = struct('id', num2cell(1:numel(R.roads)), 'class', cellfun(@string, {R.roads.class}, 'UniformOutput', false), 'name', "", 'lat', {R.roads.lat}, 'lon', {R.roads.lon});
rd = struct('ways', ways, 'bbox', [min(t.lat) min(t.lon) max(t.lat) max(t.lon)], 'classes', "major", 'available', true);
% ---- the library
L = sitetwin.layers(t, rd);
site = struct('boundary', b, 'terrain', t, 'roads', rd, 'layers', L, 'zones', [], 'route', sitetwin.route(b, t, L, Step=20));
Dg = addpath(fullfile(root, 'examples'));  %#ok<NASGU>
cu = onCleanup(@() rmpath(fullfile(root, 'examples')));
site = sitetwin.addLayer(site, "road_dist_grid_m", Source=struct('Z', sudair_road_dist_grid(t, ways), 'lat', t.lat, 'lon', t.lon), Unit="m", ...
    Description="Road distance by the grid method of the original code (bwdist x mean cell size).");
s0 = rng;
site = sitetwin.addZones(site, Layers=["slope_deg" "road_dist_grid_m"], Weights=[0.4 0.25], Scale=[0 40; 0 3000], Smooth=6, Percentile=90, K=3, ...
    Seed=20261123, Replicates=50, CellSize=250, Step=5);
rows(end+1) = mkrow('zones: global random stream unchanged', 'same state', 'compared', isequal(rng().State, s0.State));
C = site.zones.cells;
% ---- the original, run in MATLAB on the same data
addpath(fullfile(src, 'DAS-map-'));  cu2 = onCleanup(@() rmpath(fullfile(src, 'DAS-map-')));
m = struct('zone_w', [0.4 0.25] / 0.65, 'slope_full_deg', 40, 'road_full_m', 3000, 'zone_smooth_sigma', 6, 'zone_step_m', 5, 'min_cell_frac', 0.25, ...
    'cell_risk_pct', 90, 'zone_k', 3, 'zone_kmeans_replicates', 50, 'zone_seed', 20261123, ...
    'lambda_cold_range', [0 1], 'lambda_neutral_range', [0 1], 'lambda_hot_range', [0 1], 'Cov_CCTV', 1);
cfg = struct('m', m, 'demMat', fullfile(src, 'sasg26', 'data', 'dem', 'dem_aoi.mat'), 'dataDir', fullfile(src, 'sasg26', 'data', 'roads_major'));
sO = rng;
G = intrinsic_risk_grid(cfg, lat0, lon0);
Zo = zone_classify(m, ring, G, 250);
rng(sO);
rows(end+1) = mkrow('Sudair cells: same number of cells', 'equal', sprintf('library %d, original %d', height(C), Zo.nCells), height(C) == Zo.nCells);
if height(C) == Zo.nCells
    dz = abs(C.score - Zo.risk);
    rows(end+1) = mkrow('Sudair: cell scores close to the original', 'max |diff| < 5e-4 (frame: see next check)', sprintf('max %.2e, %d of %d cells differ > 1e-6', max(dz), nnz(dz > 1e-6), numel(dz)), max(dz) < 5e-4);
    % The small difference comes from the metres-per-degree of longitude: the library uses the latitude of the middle of
    % the terrain grid (as layers does), the original script uses the latitude of the boundary middle. With the original
    % run in the grid-centre frame, the score GRID must equal the library's to rounding.
    G2 = intrinsic_risk_grid(cfg, mean(t.lat([1 end])), mean(t.lon([1 end])));
    mine = imgaussfilt((0.4 * min(L.slope_deg.values / 40, 1) + 0.25 * min(sudair_road_dist_grid(t, ways, true) / 3000, 1)) / 0.65, 6);
    rows(end+1) = mkrow('Sudair: score grid equals the original in the same frame', 'max |diff| < 1e-6 (original runs in single precision: bwdist returns single)', sprintf('%.2e over %d cells', max(abs(mine(:) - G2.risk(:))), numel(mine)), max(abs(mine(:) - G2.risk(:))) < 1e-6);
    rows(end+1) = mkrow('Sudair: the zone of every cell equals the original', 'all equal', sprintf('%d of %d differ', nnz(C.zone ~= Zo.zone), numel(dz)), isequal(C.zone, Zo.zone));
    rows(end+1) = mkrow('Sudair: cells per zone equal the original run in MATLAB', 'equal (Octave run on other data gave 31/43/71)', sprintf('library %s, original %s', mat2str(accumarray(C.zone, 1)'), mat2str(Zo.nZone)), isequal(accumarray(C.zone, 1)', Zo.nZone));
    rows(end+1) = mkrow('Sudair: thresholds close to the original', '< 1e-4', sprintf('%.2e', max(abs(site.zones.thresholds(:) - [Zo.R_cold; Zo.R_hot]))), max(abs(site.zones.thresholds(:) - [Zo.R_cold; Zo.R_hot])) < 1e-4);
end
end
