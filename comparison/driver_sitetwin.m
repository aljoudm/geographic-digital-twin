% Driver for sitetwin. Needs repoRoot (folder of +sitetwin) and cacheDir; run with the current folder anywhere.
addpath(fullfile(repoRoot, 'toolbox'));  addpath(fullfile(repoRoot, 'studies'));
site = sitetwin.build(Boundary=fullfile(repoRoot, 'studies', 'sites', 'sudair.csv'), RoadClasses="major", CacheDir=cacheDir, Verbose=false);
t = site.terrain;
site = sitetwin.addLayer(site, "road_dist_grid_m", Unit="m", Source=struct('Z', sudair_road_dist_grid(t, site.roads.ways), 'lat', t.lat, 'lon', t.lon));
site = sitetwin.addZones(site, Layers=["slope_deg" "road_dist_grid_m"], Weights=[0.4 0.25], Scale=[0 40; 0 3000], Smooth=6, Percentile=90, K=3, Seed=20261123, Replicates=50, CellSize=250);
C = site.zones.cells;
res = struct('length_km', site.boundary.length_km, 'area_km2', site.boundary.area_km2, 'Z', t.Z, 'lat', t.lat, 'lon', t.lon, 'nRoads', numel(site.roads.ways), ...
    'cells', table(C.id, C.lat, C.lon, C.score, C.zone, 'VariableNames', {'id', 'lat', 'lon', 'score', 'zone'}));
