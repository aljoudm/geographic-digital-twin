% Driver for the ORIGINAL code (sasg26 + DAS-map). Run with the working folder (a copy of config, src, third_party/dasmap) as current folder.
addpath('config');  c = sasg_config();
mkdir(c.dataDir);
out = fetch_boundary_sudair();
ring = out.ring;
demMat = fullfile(c.dataDir, 'dem', 'dem_aoi.mat');
if ~isfile(demMat)
    mkdir(fileparts(demMat));
    aoi.lat = [min(ring(:,1)) max(ring(:,1))] + [-1 1] * 0.05;
    aoi.lon = [min(ring(:,2)) max(ring(:,2))] + [-1 1] * 0.05;
    base = 'https://copernicus-dem-30m.s3.amazonaws.com/Copernicus_DSM_COG_10_N%02d_00_E%03d_00_DEM/Copernicus_DSM_COG_10_N%02d_00_E%03d_00_DEM.tif';
    latT = floor(aoi.lat(1)):floor(aoi.lat(2));  lonT = floor(aoi.lon(1)):floor(aoi.lon(2));
    Z = [];  lon = [];
    for t = lonT
        f = fullfile(fileparts(demMat), sprintf('tile_N%02d_E%03d.tif', latT, t));
        websave(f, sprintf(base, latT, t, latT, t));
        [A, R] = readgeoraster(f, 'OutputType', 'double');
        lat = linspace(R.LatitudeLimits(2), R.LatitudeLimits(1), size(A,1))';
        lon = [lon, linspace(R.LongitudeLimits(1), R.LongitudeLimits(2), size(A,2))];
        Z = [Z, A];
        delete(f);
    end
    ri = lat >= aoi.lat(1) & lat <= aoi.lat(2);  ci = lon >= aoi.lon(1) & lon <= aoi.lon(2);
    lat = lat(ri);  lon = lon(ci);  Z = single(Z(ri, ci));
    save(demMat, 'Z', 'lat', 'lon');
end
m = zone_params();
m.zone_k = 3;
m.lambda_cold_range = [0 1];  m.lambda_neutral_range = [0 1];  m.lambda_hot_range = [0 1];  m.Cov_CCTV = 1;
Rr = load(fullfile(c.dataDir, 'roads_osm.mat'));
roads = Rr.roads(ismember([Rr.roads.class], m.road_classes));
rd = fullfile(c.dataDir, 'roads_major');
mkdir(rd);
save(fullfile(rd, 'roads_osm.mat'), 'roads');
gcfg.m = m;  gcfg.demMat = demMat;  gcfg.dataDir = rd;
G = intrinsic_risk_grid(gcfg, mean([min(ring(:,1)) max(ring(:,1))]), mean([min(ring(:,2)) max(ring(:,2))]));
Zo = zone_classify(m, ring, G, m.cell_size);
D = load(demMat);
res = struct('length_km', out.L_haversine_km, 'area_km2', out.area_km2, 'Z', D.Z, 'lat', D.lat, 'lon', D.lon, 'nRoads', numel(roads), ...
    'cells', table(Zo.id, Zo.lat, Zo.lon, Zo.risk, Zo.zone, 'VariableNames', {'id', 'lat', 'lon', 'score', 'zone'}));
