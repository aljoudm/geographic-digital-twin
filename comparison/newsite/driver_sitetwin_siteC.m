% Driver, sitetwin, Notional Site C. Needs repoRoot and cacheDir.
addpath(fullfile(repoRoot, 'toolbox'));
site = sitetwin.build(Boundary=fullfile(repoRoot, 'studies', 'site_c', 'outline_1.csv'), RoadClasses="all", CacheDir=cacheDir, Verbose=false);
writetable(site.route, 'route.csv');
t = site.terrain;  rd = site.layers.road_dist_m;
res = struct('length_km', site.boundary.length_km, 'area_km2', site.boundary.area_km2, 'Z', t.Z, 'lat', t.lat, 'lon', t.lon, 'slope', site.layers.slope_deg.values, 'roadDist', rd.values, 'nRoads', numel(site.roads.ways), 'route', site.route);
save('res_sitetwin_siteC.mat', 'res');
