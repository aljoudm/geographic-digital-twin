function rows = check_terrainfile_offline()
%TEST_TERRAINFILE_OFFLINE  terrain(..., TerrainFile=...) with a synthetic finer GeoTIFF (no internet).
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'blocknet'), '-begin');  c0 = onCleanup(@() rmpath(fullfile(here, 'blocknet')));
% a 10 m grid (cells), heights are a known function of position
dl = 10 / 111195;
latN = 10.2;  lonW = 9.8;  nr = 4000;  nc = 4000;
Rr = georefcells([latN - nr * dl, latN], [lonW, lonW + nc * dl], [nr nc], 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
latc = latN - ((1:nr)' - 0.5) * dl;  lonc = lonW + ((1:nc) - 0.5) * dl;
Z = single(500 + 2000 * (latc - 10) + 1500 * (lonc - 10) + 20 * sin(2000 * latc) * cos(1500 * lonc));
f = [tempname '.tif'];  c1 = onCleanup(@() delete(f));
geotiffwrite(f, Z, Rr);
b = sitetwin.boundary(Center=[10 10], Radius=500);
t = sitetwin.terrain(b, TerrainFile=f, MarginDeg=0.002, RoadSearchM=300, TerrainAttribution="Terrain: test file");
ri = ismember(round(latc, 9), round(t.lat, 9));  ci = ismember(round(lonc, 9), round(t.lon, 9));
same = isequal(t.Z, Z(ri, ci));
rows(end+1) = mkrow('TerrainFile: heights equal the file', 'cropped grid identical to the file cells', sprintf('%dx%d, identical=%d', size(t.Z, 1), size(t.Z, 2), same), same);
rows(end+1) = mkrow('TerrainFile: finer spacing, descending lat', 'about 10 m, lat descending', sprintf('%.2f m, desc=%d', t.spacing_deg(1) * 111195, all(diff(t.lat) < 0)), abs(t.spacing_deg(1) * 111195 - 10) < 0.01 && all(diff(t.lat) < 0));
rows(end+1) = mkrow('TerrainFile: covers boundary and margin', 'bbox contains the aoi minus one cell', mat2str(t.bbox, 5), t.bbox(1) <= t.aoi(1) + dl && t.bbox(3) >= t.aoi(3) - dl && t.bbox(2) <= t.aoi(2) + dl && t.bbox(4) >= t.aoi(4) - dl);
rows(end+1) = mkrow('TerrainFile: attribution is the one given', 'text given by the caller', char(t.attribution), t.attribution == "Terrain: test file");
% the rest of the library works on a finer grid
rd = struct('ways', struct('id', 1, 'class', "secondary", 'name', "x", 'lat', [10.003; 10.003], 'lon', [9.99; 10.01]), ...
    'bbox', t.bbox, 'classes', "major", 'available', true);
L = sitetwin.layers(t, rd);
T = sitetwin.route(b, t, L);
rows(end+1) = mkrow('TerrainFile: layers and route on the finer grid', 'all finite, road about 333 m from the centre', sprintf('%.0f..%.0f m, %d points', min(L.road_dist_m.values(:)), max(L.road_dist_m.values(:)), height(T)), all(isfinite(L.road_dist_m.values(:))) && all(isfinite(T.elev_m)));
% errors
try, sitetwin.terrain(sitetwin.boundary(Center=[10.15 9.0], Radius=500), TerrainFile=f); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('TerrainFile: area outside the file', 'sitetwin:terrain:fileCoverage', id, strcmp(id, 'sitetwin:terrain:fileCoverage'));
try, sitetwin.terrain(b, TerrainFile=fullfile(tempdir, 'nope.tif')); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('TerrainFile: missing file', 'sitetwin:terrain:fileMissing', id, strcmp(id, 'sitetwin:terrain:fileMissing'));
Zn = Z;  Zn(2200:2260, 2200:2260) = -32768;             % rows and columns near (10 N, 10 E), inside the test area
f2 = [tempname '.tif'];  c2 = onCleanup(@() delete(f2));  geotiffwrite(f2, Zn, Rr);
try, sitetwin.terrain(b, TerrainFile=f2, MarginDeg=0.002, RoadSearchM=300); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('TerrainFile: no-data cells inside the area', 'sitetwin:terrain:fileNoData (not filled)', id, strcmp(id, 'sitetwin:terrain:fileNoData'));
end
