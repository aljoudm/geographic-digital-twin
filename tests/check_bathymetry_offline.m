function rows = check_bathymetry_offline()
%TEST_BATHYMETRY_OFFLINE  addBathymetry with made-up GEBCO-style files (NetCDF and GeoTIFF), no internet, no real data.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
ky = 111195;
lat = linspace(30.05, 29.95, 101)';  lon = linspace(50.00, 50.10, 101);
kx = ky * cosd(mean(lat([1 end])));
[LO, ~] = meshgrid(lon, lat);
Zc = single(zeros(size(LO)));  landC = LO > 50.05;  Zc(landC) = 20 + 100 * (LO(landC) - 50.05);       % sea (0 m) west of 50.05 E
t = struct('Z', Zc, 'lat', lat, 'lon', lon, 'bbox', [29.95 50.00 30.05 50.10], 'attribution', "test terrain");
site = struct('boundary', struct('ring', [30.02 50.02; 30.02 50.08; 29.98 50.08; 29.98 50.02; 30.02 50.02], 'length_km', 0), 'terrain', t, 'roads', [], ...
    'layers', sitetwin.layers(t), 'zones', [], 'attribution', "test terrain");
tmp = tempname;  mkdir(tmp);  cl = onCleanup(@() rmdir(tmp, 's'));
% ---- a GEBCO-like file: 15 arc-second spacing, int16, variable "elevation(lon,lat)"; its coastline is at 50.052 E (about 140 m off)
step = 1 / 240;
fl = (49.90:step:50.20)';  fa = (29.90:step:30.10)';
[FL, FA] = meshgrid(fl, fa);
slope = 0.05;
E = -slope * (50.052 - FL) * kx;  E(FL >= 50.052) = 10;
E = round(E);
nc = fullfile(tmp, 'gebco_test.nc');
nccreate(nc, 'lon', 'Dimensions', {'lon', numel(fl)}, 'Datatype', 'double');  ncwrite(nc, 'lon', fl);
nccreate(nc, 'lat', 'Dimensions', {'lat', numel(fa)}, 'Datatype', 'double');  ncwrite(nc, 'lat', fa);
nccreate(nc, 'elevation', 'Dimensions', {'lon', numel(fl), 'lat', numel(fa)}, 'Datatype', 'int16');  ncwrite(nc, 'elevation', int16(E'));
att = "Test credit text";
s1 = sitetwin.addBathymetry(site, File=nc, Attribution=att, Datum="mean sea level", CoastBand=500);
D = s1.layers.seabed_depth_m.values;  W = s1.layers.elevation_with_sea_m.values;  A = s1.layers.coast_join_approx.values;
seaIn = LO < 50.045;
exD = slope * (50.052 - LO) * kx;
rows(end+1) = mkrow('bathymetry: depth on open sea cells', 'equals the file within its 1 m rounding (0.51)', sprintf('max %.3f m over %d cells', max(abs(D(seaIn) - exD(seaIn))), nnz(seaIn)), max(abs(D(seaIn) - exD(seaIn))) < 0.51);
rows(end+1) = mkrow('bathymetry: no depth on land', 'NaN on every land cell', sprintf('%d of %d land cells NaN', nnz(isnan(D(landC))), nnz(landC)), all(isnan(D(landC))));
rows(end+1) = mkrow('bathymetry: elevation_with_sea', 'land = Copernicus height, sea = -depth', sprintf('%.2e / %.2e', max(abs(W(landC) - double(Zc(landC)))), max(abs(W(~landC) + D(~landC)), [], 'omitnan')), ...
    isequal(W(landC), double(Zc(landC))) && max(abs(W(~landC) + D(~landC)), [], 'omitnan') < 1e-9);
rows(end+1) = mkrow('bathymetry: terrain is not changed', 'site.terrain.Z identical', string(isequal(s1.terrain.Z, Zc)), isequal(s1.terrain.Z, Zc));
band = abs(LO - 50.05) * kx <= 400;                       % the band is measured from the coastline CELLS: +-1 cell (about 100 m) of uncertainty
rows(end+1) = mkrow('bathymetry: coastline join flagged near the coast (band 500 m, +-1 cell)', '1 within 400 m, 0 beyond 700 m', sprintf('within 400 m: %d of %d flagged; beyond 700 m: %d flagged', nnz(A(band) == 1), nnz(band), nnz(A(abs(LO - 50.05) * kx > 700) == 1)), ...
    all(A(band) == 1) && ~any(A(abs(LO - 50.05) * kx > 700) == 1));
strip = LO > 50.05 & LO < 50.052;
rows(end+1) = mkrow('bathymetry: land/sea disagreement is flagged', 'the 140 m strip where the sources disagree is 1', sprintf('%d cells in the strip, all 1: %d', nnz(strip), all(A(strip) == 1)), all(A(strip) == 1));
rows(end+1) = mkrow('bathymetry: resolution from the file', '463 m x 401 m (15 arc-second at 30 N)', sprintf('%.0f m x %.0f m', s1.bathymetry.cell_m), abs(s1.bathymetry.cell_m(1) - 463.3) < 1 && abs(s1.bathymetry.cell_m(2) - 401.2) < 1);
rows(end+1) = mkrow('bathymetry: datum and attribution stated', 'datum text from Datum=, attribution in site.attribution', char(s1.bathymetry.datum) + " | " + char(s1.attribution(end)), ...
    s1.bathymetry.datum == "mean sea level" && s1.attribution(end) == "Bathymetry: " + att && contains(s1.layers.seabed_depth_m.description, "mean sea level"));
s2 = sitetwin.addBathymetry(site, File=nc, Attribution=att);
sdef = sitetwin.addBathymetry(site, File=nc, Attribution=att);
rows(end+1) = mkrow('bathymetry: default coast band = 3 cells of the file', '3 x 463 m = 1390 m', sprintf('%.0f m', sdef.bathymetry.coastBand_m), abs(sdef.bathymetry.coastBand_m - 3 * 463.3) < 3);
rows(end+1) = mkrow('bathymetry: no datum anywhere is said plainly', 'text says "not stated in the file"', extractBefore(s2.bathymetry.datum, 32), contains(s2.bathymetry.datum, "not stated in the file"));
nc2 = fullfile(tmp, 'gebco_att.nc');  copyfile(nc, nc2);  ncwriteatt(nc2, '/', 'vertical_datum', 'test datum from the file');
s3 = sitetwin.addBathymetry(site, File=nc2, Attribution=att, Datum="ignored");
rows(end+1) = mkrow('bathymetry: datum attribute of the file wins', 'test datum from the file', s3.bathymetry.datum, s3.bathymetry.datum == "test datum from the file");
% ---- GeoTIFF with the same field
tf = fullfile(tmp, 'b.tif');
R = georefcells([29.90 - step / 2, 30.10 + step / 2], [49.90 - step / 2, 50.20 + step / 2], size(E), 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
geotiffwrite(tf, single(flipud(E)), R);
s4 = sitetwin.addBathymetry(site, File=tf, Attribution=att, Datum="mean sea level");
D4 = s4.layers.seabed_depth_m.values;
rows(end+1) = mkrow('bathymetry: GeoTIFF gives the same depths as NetCDF', 'max difference < 0.6 m on open sea', sprintf('%.3f m', max(abs(D4(seaIn) - D(seaIn)))), max(abs(D4(seaIn) - D(seaIn))) < 0.6);
% ---- errors and coverage
ids = strings(1, 4);
try, sitetwin.addBathymetry(site, File=nc); catch e, ids(1) = e.identifier; end
try, sitetwin.addBathymetry(site, File=fullfile(tmp, 'none.nc'), Attribution=att); catch e, ids(2) = e.identifier; end
far = site;  far.terrain.bbox = far.terrain.bbox + [10 10 10 10];  far.terrain.lat = far.terrain.lat + 10;  far.terrain.lon = far.terrain.lon + 10;
try, sitetwin.addBathymetry(far, File=nc, Attribution=att); catch e, ids(3) = e.identifier; end
try, sitetwin.addBathymetry(site, File=nc, Attribution=att, Variable="nothere"); catch e, ids(4) = e.identifier; end
rows(end+1) = mkrow('bathymetry: no attribution, no file, site outside the file, bad variable', 'attribution, file, outside, variable', strjoin(extractAfter(ids, ":"), ', '), ...
    isequal(ids, ["sitetwin:addBathymetry:attribution" "sitetwin:addBathymetry:file" "sitetwin:addLayer:outside" "sitetwin:addBathymetry:variable"]));
half = site;  half.terrain.bbox(4) = 50.30;  half.terrain.lon = linspace(50.00, 50.30, 101);  half.terrain.Z = single(zeros(101, 101));
lastwarn('');  sitetwin.addBathymetry(half, File=nc, Attribution=att);  [~, wid] = lastwarn;
rows(end+1) = mkrow('bathymetry: partial coverage gives a warning', 'sitetwin:addBathymetry:coverage', wid, strcmp(wid, 'sitetwin:addBathymetry:coverage'));
end
