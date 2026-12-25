%EX_SUDAIR_ZONES  The original Sudair score (0.4 slope + 0.25 road distance, smoothed, K = 3, 250 m cells) as an example.
%   Needs the internet (terrain tiles, OpenStreetMap roads). Optional variables before running: cacheDir.
%   The zone numbers carry no meaning; this example only shows how optional zones work.
%   The boundary is studies/sites/sudair.csv: length 32.3044 km, area 29.0824 km2.
here = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(here), 'toolbox'));  addpath(here);
if ~exist('cacheDir', 'var'), cacheDir = fullfile(tempdir, 'sudair_cache'); end
site = sitetwin.build(Boundary=fullfile(here, 'sites', 'sudair.csv'), RoadClasses="major", CacheDir=cacheDir);
fprintf('boundary: %.4f km, %.4f km2\n', site.boundary.length_km, site.boundary.area_km2);
% the original code measures road distance on the grid (bwdist); add it as a user layer to reproduce its score
site = sitetwin.addLayer(site, "road_dist_grid_m", Unit="m", Description="Road distance by the grid method of the original code.", ...
    Source=struct('Z', sudair_road_dist_grid(site.terrain, site.roads.ways), 'lat', site.terrain.lat, 'lon', site.terrain.lon));
site = sitetwin.addZones(site, Layers=["slope_deg" "road_dist_grid_m"], Weights=[0.4 0.25], Scale=[0 40; 0 3000], Smooth=6, ...
    Percentile=90, K=3, Seed=20261123, Replicates=50, CellSize=250);
C = site.zones.cells;
fprintf('%d cells; cells per zone %s; boundary km per zone %s\n', height(C), mat2str(accumarray(C.zone, 1)'), ...
    mat2str(round(accumarray(C.zone, C.length_m)' / 1e3, 2)));
figdir = fullfile(fileparts(here), 'figures');  if ~isfolder(figdir), mkdir(figdir); end
f = sitetwin.view3d(site, Style="data", ColorBy="slope_deg", BoundaryColorBy="zone", Visible=false);
exportgraphics(f, fullfile(figdir, 'sudair_zones.png'), 'Resolution', 150);  close(f);
writetable(site.route, fullfile(figdir, 'sudair_route.csv'));
fprintf('saved %s\n', fullfile(figdir, 'sudair_zones.png'));
