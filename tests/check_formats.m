function rows = check_formats()
%CHECK_FORMATS  Write CSV, GeoJSON, KML and GeoTIFF, read them back with MATLAB's own readers (and by hand), compare values and coordinates. No internet.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
site = sitetwin.demo();
d = fullfile(tempdir, 'sitetwin_formats');  if ~isfolder(d), mkdir(d); end
T = site.route;  ring = site.boundary.ring;

% CSV: the route table
f = fullfile(d, 'route.csv');  sitetwin.export(site, f, Overwrite=true);
C = readtable(f);
dv = max(abs(C.lat - T.lat)); dl = max(abs(C.lon - T.lon)); de = max(abs(C.elev_m - T.elev_m));
rows(end+1) = mkrow('CSV: route read back, same rows and columns', 'same height and column names', sprintf('%d rows, %d columns', height(C), width(C)), height(C) == height(T) && isequal(C.Properties.VariableNames, T.Properties.VariableNames));
rows(end+1) = mkrow('CSV: coordinates and heights read back', 'differences below 1e-9 degrees and 1e-6 m', sprintf('lat %.1e, lon %.1e, height %.1e', dv, dl, de), dv < 1e-9 && dl < 1e-9 && de < 1e-6);

% GeoJSON: boundary and route
f = fullfile(d, 'site.geojson');  sitetwin.export(site, f, Overwrite=true);
J = jsondecode(fileread(f));
fb = J.features(arrayfun(@(q) string(q.properties.kind) == "boundary", J.features));
fr = J.features(arrayfun(@(q) string(q.properties.kind) == "route", J.features));
cb = squeeze(fb.geometry.coordinates);  if ndims(fb.geometry.coordinates) == 3, cb = reshape(fb.geometry.coordinates, [], 2); end
cr = fr.geometry.coordinates;
rows(end+1) = mkrow('GeoJSON: is a FeatureCollection with boundary and route', 'FeatureCollection, 2 features', sprintf('%s, %d features', J.type, numel(J.features)), string(J.type) == "FeatureCollection" && numel(J.features) == 2);
rows(end+1) = mkrow('GeoJSON: route coordinates (lon, lat, height) read back', 'differences below 1e-7 degrees and 0.01 m', sprintf('lon %.1e, lat %.1e, height %.1e', max(abs(cr(:,1)-T.lon)), max(abs(cr(:,2)-T.lat)), max(abs(cr(:,3)-T.elev_m))), max(abs(cr(:,1)-T.lon)) < 1e-7 && max(abs(cr(:,2)-T.lat)) < 1e-7 && max(abs(cr(:,3)-T.elev_m)) < 0.01);
sameRing = size(cb, 1) == size(ring, 1) && (max(abs(sort(cb(:,1)) - sort(ring(:,2)))) < 1e-7) && (max(abs(sort(cb(:,2)) - sort(ring(:,1)))) < 1e-7);
rows(end+1) = mkrow('GeoJSON: boundary corners read back (same set, longitude first)', 'same corners within 1e-7 degrees', sprintf('%d corners', size(cb, 1)), sameRing);
if exist('readgeotable', 'file') == 2
    try
        G = readgeotable(f);  ok = height(G) == 2;  msg = sprintf('%d features, %s', height(G), class(G.Shape));
    catch e, ok = false;  msg = e.message;
    end
    rows(end+1) = mkrow('GeoJSON: opens with readgeotable', '2 features', msg, ok);
end

% KML: the route coordinates
f = fullfile(d, 'site.kml');  sitetwin.export(site, f, Overwrite=true);
K = string(fileread(f));
ls = regexp(K, '<LineString>.*?<coordinates>(.*?)</coordinates>', 'tokens', 'once');
tok = split(strtrim(string(ls{1})));  P = cell2mat(arrayfun(@(q) sscanf(char(q), '%f,%f')', tok, 'UniformOutput', false));
k = 2;
rows(end+1) = mkrow('KML: route coordinates read back (lon, lat)', 'same points, differences below 1e-7 degrees', sprintf('%d points, lon %.1e, lat %.1e', size(P, 1), max(abs(P(:,1)-T.lon)), max(abs(P(:,2)-T.lat))), size(P, 1) == height(T) && max(abs(P(:,1)-T.lon)) < 1e-7 && max(abs(P(:,2)-T.lat)) < 1e-7 && k == 2);
rows(end+1) = mkrow('KML: has the credit text', 'contains "Artificial terrain"', string(contains(K, "Artificial terrain")), contains(K, "Artificial terrain"));

% GeoTIFF: the height layer and the slope layer
for nm = ["elevation_m" "slope_deg"]
    f = fullfile(d, nm + ".tif");  sitetwin.export(site, f, Layer=nm, Overwrite=true);
    [A, R] = readgeoraster(f);  V = site.layers.(nm).values;
    t = site.terrain;
    la = R.LatitudeLimits(2) - (R.LatitudeLimits(2) - R.LatitudeLimits(1)) / size(A, 1) * ((1:size(A, 1))' - 0.5);
    lo = R.LongitudeLimits(1) + diff(R.LongitudeLimits) / size(A, 2) * ((1:size(A, 2)) - 0.5);
    dv = max(abs(double(A) - double(single(V))), [], 'all', 'omitnan');
    dpos = max(max(abs(la - t.lat(:))), max(abs(lo(:) - t.lon(:))));
    rows(end+1) = mkrow("GeoTIFF " + nm + ": values read back", 'same values as the layer stored in single precision', sprintf('max difference %.1e', dv), dv == 0 && isequal(size(A), size(V))); %#ok<AGROW>
    rows(end+1) = mkrow("GeoTIFF " + nm + ": cell centres read back", 'same positions within 1e-9 degrees', sprintf('max difference %.1e degrees', dpos), dpos < 1e-9); %#ok<AGROW>
end
rows(end+1) = errRow('GeoTIFF: unknown layer name', 'sitetwin:export:layer', @() sitetwin.export(site, fullfile(d, 'x.tif'), Layer="nope", Overwrite=true));
rows(end+1) = errRow('export: file exists and Overwrite is not set', 'sitetwin:export:exists', @() sitetwin.export(site, fullfile(d, 'site.kml')));
end

function r = errRow(name, id, fh)
got = 'none';
try, fh(); catch e, got = e.identifier; end
r = mkrow(name, id, got, strcmp(got, id));
end
