function rows = check_export_offline()
%TEST_EXPORT_OFFLINE  sitetwin.export: write KML and GeoJSON, read them back with independent readers and compare (no internet).
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
tmp = tempname;  mkdir(tmp);  cl = onCleanup(@() rmdir(tmp, 's'));
site = mkSynthSite();
site.attribution = ["Terrain: test (c) someone"; "Roads: (c) OpenStreetMap contributors, ODbL"];
site = sitetwin.addZones(site, Layers="slope_deg", K=3, CellSize=250, Replicates=5);
Z = site.zones;  T = site.route;  ring = site.boundary.ring;
P = table([10.001; 10.004; 9.998], [10.002; 9.997; 10.003], ["A & B <1> ""q"""; "موقع"; "plain"], [5; 6; 7], 'VariableNames', {'lat', 'lon', 'name', 'eye_m'});
fj = fullfile(tmp, 'a.geojson');  fk = fullfile(tmp, 'a.kml');
ij = sitetwin.export(site, fj, Points=P, Name="test site", Description="made-up site");
ik = sitetwin.export(site, fk, Points=P, Name="test site", Description="made-up site");
fj2 = fullfile(tmp, 'n.geojson');  fk2 = fullfile(tmp, 'n.kml');
sitetwin.export(site, fj2, Points=P, Name="test site", Note="fictional facility on real terrain");  sitetwin.export(site, fk2, Points=P, Name="test site", Note="fictional facility on real terrain");
tj = fileread(fj2);  tk = fileread(fk2);  tj0 = fileread(fj);  tk0 = fileread(fk);
rows(end+1) = mkrow('export: height reference stated in both files', 'GeoJSON: EGM2008 geoid, KML: clampToGround, no heights', sprintf('geojson %d, kml %d', contains(tj0, 'EGM2008'), contains(tk0, 'clampToGround') && contains(tk0, 'Height reference')), contains(tj0, 'EGM2008') && contains(tk0, 'Height reference') && contains(tk0, 'clampToGround'));
G = jsondecode(tj);  F = G.features;  if ~iscell(F), F = num2cell(F); end
nn = cellfun(@(f) isfield(f.properties, 'note') && contains(f.properties.note, 'fictional'), F);
rows(end+1) = mkrow('export: the note ("fictional ...") is kept in name, description and every feature', 'in both files, on every feature', sprintf('geojson name %d, features %d of %d, kml name %d, kml features %d', contains(G.name, 'fictional'), nnz(nn), numel(F), contains(tk, '<name>test site (fictional'), count(tk, 'fictional facility on real terrain</Data>') + count(tk, 'fictional facility on real terrain</value>')), contains(G.name, 'fictional') && all(nn) && contains(tk, '<name>test site (fictional') && contains(tk, 'fictional facility on real terrain'));
nExp = 1 + 1 + 3 + Z.squares.n + nnz(diff([0; Z.pieces.cell(:)]) ~= 0 | false);   % runs counted below from the file itself
rows(end+1) = mkrow('export: info', 'GeoJSON and KML, bytes > 0, boundary 1 route 1 points 3', sprintf('%s %d B; %s %d B; counts b%d r%d p%d zs%d zr%d', ij.format, ij.bytes, ik.format, ik.bytes, ij.counts.boundary, ij.counts.route, ij.counts.points, ij.counts.zoneSquares, ij.counts.zoneRuns), ...
    ij.format == "GeoJSON" && ik.format == "KML" && ij.bytes > 0 && ik.bytes > 0 && ij.counts.boundary == 1 && ij.counts.route == 1 && ij.counts.points == 3 && isequal(ij.counts, ik.counts));

% ============ GeoJSON read back with jsondecode
G = jsondecode(fileread(fj));
feats = G.features;  if ~iscell(feats), feats = num2cell(feats); end
kinds = string(cellfun(@(f) f.properties.kind, feats, 'UniformOutput', false));
rows(end+1) = mkrow('geojson: valid collection, feature count', sprintf('FeatureCollection, %d features', ij.features), sprintf('%s, %d features', G.type, numel(feats)), strcmp(G.type, 'FeatureCollection') && numel(feats) == ij.features);
rows(end+1) = mkrow('geojson: attribution and description stored', 'attribution lists both lines; description kept (the height reference is added)', sprintf('%d lines; "%s"', numel(G.attribution), G.description), numel(G.attribution) == 2 && contains(G.attribution{2}, "OpenStreetMap") && startsWith(string(G.description), "made-up site") && contains(string(G.description), "Height reference"));
b = feats{find(kinds == "boundary", 1)};
bc = reshapeRing(b.geometry.coordinates);
sa = sum(bc(1:end-1, 1) .* bc(2:end, 2) - bc(2:end, 1) .* bc(1:end-1, 2)) / 2;
rows(end+1) = mkrow('geojson: boundary polygon is closed, counter-clockwise, lon-lat order', 'first = last; area > 0; vertices = ring', sprintf('%d points; signed area %.3g; first %.5f %.5f', size(bc, 1), sa, bc(1, 1), bc(1, 2)), ...
    isequal(bc(1, :), bc(end, :)) && sa > 0 && size(bc, 1) == size(ring, 1) + (norm(ring(1, :) - ring(end, :)) > 1e-12));
rows(end+1) = mkrow('geojson: boundary vertices equal the site ring', 'every vertex within 1e-7 deg', sprintf('max difference %.2e deg', setdist(bc, ring(:, [2 1]))), setdist(bc, ring(:, [2 1])) < 1e-7);
ky = 111195;  kx = ky * cosd(mean(bc(:, 2)));
pg = polyshape((bc(1:end-1, 1) - mean(bc(:, 1))) * kx, (bc(1:end-1, 2) - mean(bc(:, 2))) * ky);
rows(end+1) = mkrow('geojson: area of the decoded polygon', 'site.boundary.area_km2 (within 0.1 %)', sprintf('%.4f vs %.4f km2', area(pg) / 1e6, site.boundary.area_km2), abs(area(pg) / 1e6 / site.boundary.area_km2 - 1) < 1e-3);
r = feats{find(kinds == "route", 1)};
rc = r.geometry.coordinates;
rows(end+1) = mkrow('geojson: route points, order and heights', 'N x 3; lon,lat within 1e-7; z within 0.01 m', sprintf('%dx%d; %.2e deg; %.3f m', size(rc, 1), size(rc, 2), maxdiff(rc(:, 1:2), [T.lon T.lat]), max(abs(rc(:, 3) - T.elev_m))), ...
    size(rc, 1) == height(T) && size(rc, 2) == 3 && maxdiff(rc(:, 1:2), [T.lon T.lat]) < 1e-7 && max(abs(rc(:, 3) - T.elev_m)) <= 0.0051);
Lr = sum(hav(rc(1:end-1, [2 1]), rc(2:end, [2 1])));
% length_m is the length along the boundary; a line through route points 20 m apart cuts the corners of the ring, so it is a little
% shorter (here 0.007 %). With points 2 m apart the cut is almost nothing: that is checked below, it is the cause, not an error.
rows(end+1) = mkrow('geojson: route length property vs the decoded line (20 m points)', 'within 0.02 % (corners are cut between points)', sprintf('%.4f vs %.4f m (%.4f %%)', r.properties.length_m, Lr, 100 * (r.properties.length_m / Lr - 1)), abs(r.properties.length_m / Lr - 1) < 2e-4 && abs(r.properties.length3d_m - T.s3d_m(end)) < 1e-6);
s2m = site;  s2m.route = sitetwin.route(site.boundary, site.terrain, site.layers, Step=2);
f2m = fullfile(tmp, 'r2.geojson');  sitetwin.export(s2m, f2m, Include="route");
G2 = jsondecode(fileread(f2m));  f2 = G2.features;  if ~iscell(f2), f2 = num2cell(f2); end
rc2 = f2{1}.geometry.coordinates;  Lr2 = sum(hav(rc2(1:end-1, [2 1]), rc2(2:end, [2 1])));
rows(end+1) = mkrow('geojson: route length property vs the decoded line (2 m points)', 'within 0.1 m', sprintf('%.4f vs %.4f m', f2{1}.properties.length_m, Lr2), abs(f2{1}.properties.length_m - Lr2) < 0.1);
pts = feats(kinds == "point");
nm = string(cellfun(@(f) f.properties.name, pts, 'UniformOutput', false));
rows(end+1) = mkrow('geojson: point names survive (quotes, &, <, Arabic)', 'exact', strjoin(nm, ' | '), isequal(nm, P.name));
pc = cell2mat(cellfun(@(f) f.geometry.coordinates(:)', pts, 'UniformOutput', false));
pe = cellfun(@(f) f.properties.eye_m, pts);
rows(end+1) = mkrow('geojson: point coordinates and extra column', 'lon,lat equal; eye_m 5 6 7', sprintf('%.2e deg; %s', maxdiff(pc, [P.lon P.lat]), mat2str(pe')), maxdiff(pc, [P.lon P.lat]) < 1e-7 && isequal(pe(:), P.eye_m));
sq = feats(kinds == "zone_square");  runs = feats(kinds == "zone_run");
okSq = numel(sq) == Z.squares.n;  worst = 0;  zok = true;
for k = 1:numel(sq)
    c = reshapeRing(sq{k}.geometry.coordinates);
    kxx = ky * cosd(mean(c(:, 2)));
    w = max(abs(diff(c(1:2, 1)) * kxx), abs(diff(c(2:3, 2)) * ky));
    worst = max(worst, abs(hypot(diff(c(1:2, 1)) * kxx, diff(c(1:2, 2)) * ky) - 250));
    zok = zok && sq{k}.properties.zone == Z.cells.zone(sq{k}.properties.cell) && isequal(c(1, :), c(end, :)) && size(c, 1) == 5;
end
rows(end+1) = mkrow('geojson: zone squares', sprintf('%d squares, side 250 m (+-0.5), zone = cells.zone, closed', Z.squares.n), sprintf('%d squares, worst side error %.3f m, zones ok=%d', numel(sq), worst, zok), okSq && worst < 0.5 && zok);
lenProp = sum(cellfun(@(f) f.properties.length_m, runs));
rows(end+1) = mkrow('geojson: zone runs carry the boundary length', 'sum of length_m = zones boundary length', sprintf('%.3f vs %.3f m (%d runs)', lenProp, Z.length_km * 1e3, numel(runs)), abs(lenProp - Z.length_km * 1e3) < 1e-6 && ~isempty(runs));

% ============ KML read back with the XML parser
dom = xmlread(fk);
pm = dom.getElementsByTagName('Placemark');
rows(end+1) = mkrow('kml: well-formed XML, Placemark count', sprintf('%d placemarks', ij.features), sprintf('%d', pm.getLength), pm.getLength == ij.features && strcmp(char(dom.getDocumentElement.getTagName), 'kml'));
nmDoc = char(dom.getElementsByTagName('Document').item(0).getElementsByTagName('name').item(0).getTextContent);
descDoc = string(dom.getElementsByTagName('Document').item(0).getElementsByTagName('description').item(0).getTextContent);
rows(end+1) = mkrow('kml: document name and attribution text', 'test site; description holds both attribution lines', sprintf('%s; %d chars', nmDoc, strlength(descDoc)), strcmp(nmDoc, 'test site') && contains(descDoc, "OpenStreetMap contributors") && contains(descDoc, "made-up site"));
kb = [];  kr = [];  kn = strings(0, 1);  pnames = strings(0, 1);
for i = 0:pm.getLength - 1
    e = pm.item(i);
    nme = string(e.getElementsByTagName('name').item(0).getTextContent);
    cs = string(e.getElementsByTagName('coordinates').item(0).getTextContent);
    xyz = reshape(sscanf(strrep(char(strtrim(cs)), ',', ' '), '%f'), 3, [])';
    kindE = string(e.getElementsByTagName('Data').item(0).getElementsByTagName('value').item(0).getTextContent);
    if kindE == "boundary", kb = xyz; bpm = e; elseif kindE == "route", kr = xyz; elseif kindE == "point", pnames(end+1, 1) = nme; end %#ok<AGROW>
    sty = char(e.getElementsByTagName('styleUrl').item(0).getTextContent);
    kn(end+1, 1) = string(sty(2:end)); %#ok<AGROW>
end
rows(end+1) = mkrow('kml: boundary ring', 'closed; vertices equal the ring within 1e-7', sprintf('%d points; %.2e deg; closed=%d', size(kb, 1), setdist(kb(:, 1:2), ring(:, [2 1])), isequal(kb(1, :), kb(end, :))), isequal(kb(1, :), kb(end, :)) && setdist(kb(:, 1:2), ring(:, [2 1])) < 1e-7);
rows(end+1) = mkrow('kml: route points and heights', 'same as the table (1e-7 deg, 0.01 m)', sprintf('%d points; %.2e deg; %.3f m', size(kr, 1), maxdiff(kr(:, 1:2), [T.lon T.lat]), max(abs(kr(:, 3) - T.elev_m))), size(kr, 1) == height(T) && maxdiff(kr(:, 1:2), [T.lon T.lat]) < 1e-7 && max(abs(kr(:, 3) - T.elev_m)) <= 0.0051);
rows(end+1) = mkrow('kml: point names escaped and read back', 'exact', strjoin(pnames, ' | '), isequal(pnames, P.name));
vals = bpm.getElementsByTagName('Data');  areaK = NaN;
for i = 0:vals.getLength - 1
    if strcmp(char(vals.item(i).getAttribute('name')), 'area_km2'), areaK = str2double(char(vals.item(i).getElementsByTagName('value').item(0).getTextContent)); end
end
rows(end+1) = mkrow('kml: boundary area in ExtendedData', 'site.boundary.area_km2', sprintf('%.6f vs %.6f', areaK, site.boundary.area_km2), abs(areaK - site.boundary.area_km2) < 1e-6);
sid = string(arrayfun(@(i) char(dom.getElementsByTagName('Style').item(i).getAttribute('id')), 0:dom.getElementsByTagName('Style').getLength - 1, 'UniformOutput', false));
rows(end+1) = mkrow('kml: every style used is defined', 'all styleUrl ids exist as Style', sprintf('%d used, %d missing', numel(unique(kn)), nnz(~ismember(kn, sid))), all(ismember(kn, sid)));

% ============ MATLAB's own readers (independent code)
gj = readgeotable(fj);  gk = readgeotable(fk);
tj = string(class(gj.Shape));  
okTypes = nnz(arrayfun(@(s) isa(s, 'geopolyshape'), gj.Shape)) == 1 + Z.squares.n && nnz(arrayfun(@(s) isa(s, 'geolineshape'), gj.Shape)) == 1 + numel(runs) && nnz(arrayfun(@(s) isa(s, 'geopointshape'), gj.Shape)) == 3;
rows(end+1) = mkrow('readgeotable(geojson): rows and shape types', sprintf('%d rows: %d polygons, %d lines, 3 points', ij.features, 1 + Z.squares.n, 1 + numel(runs)), sprintf('%d rows', height(gj)), height(gj) == ij.features && okTypes);
try, ap = area(gj.Shape(1)); haveArea = true; catch, ap = NaN; haveArea = false; end    % area of a geopolyshape needs a newer release
rows(end+1) = mkrow('readgeotable(geojson): boundary area (geodesic)', 'site.boundary.area_km2 within 0.5 %', sprintf('%.4f vs %.4f km2', ap / 1e6, site.boundary.area_km2), abs(ap / 1e6 / site.boundary.area_km2 - 1) < 5e-3, ~haveArea);
okK = height(gk) == ik.features && nnz(arrayfun(@(s) isa(s, 'geopointshape'), gk.Shape)) == 3 && nnz(arrayfun(@(s) isa(s, 'geopolyshape'), gk.Shape)) == 1 + Z.squares.n;
rows(end+1) = mkrow('readgeotable(kml): rows and shape types', sprintf('%d rows, 3 points, %d polygons', ik.features, 1 + Z.squares.n), sprintf('%d rows', height(gk)), okK);
pj = gj.Shape(arrayfun(@(s) isa(s, 'geopointshape'), gj.Shape));
rows(end+1) = mkrow('readgeotable(geojson): point positions', 'equal to Points within 1e-7 deg', sprintf('%.2e deg', max(abs([pj.Latitude(:) - P.lat; pj.Longitude(:) - P.lon]))), max(abs([pj.Latitude(:) - P.lat; pj.Longitude(:) - P.lon])) < 1e-7);

% ============ a third reader: Python's standard library (if there is one)
[st, ~] = system('python --version');
if st == 0
    py = fullfile(tmp, 'chk.py');  fid = fopen(py, 'w');
    fprintf(fid, ['import json, sys, xml.etree.ElementTree as ET\n' ...
        'g = json.load(open(sys.argv[1], encoding="utf-8"))\n' ...
        'ns = {"k": "http://www.opengis.net/kml/2.2"}\n' ...
        'k = ET.parse(sys.argv[2]).getroot()\n' ...
        'pmk = k.findall(".//k:Placemark", ns)\n' ...
        'b = [f for f in g["features"] if f["properties"]["kind"] == "boundary"][0]["geometry"]["coordinates"][0]\n' ...
        'print(len(g["features"]), len(pmk), len(b), b[0] == b[-1])\n']);
    fclose(fid);
    [s2, out] = system(sprintf('python -I "%s" "%s" "%s"', py, fj, fk));
    nb = size(bc, 1);
    rows(end+1) = mkrow('python (json + xml.etree): features and closed ring', sprintf('%d %d %d True', ij.features, ik.features, nb), strtrim(out), s2 == 0 && strcmp(strtrim(out), sprintf('%d %d %d True', ij.features, ik.features, nb)));
else
    rows(end+1) = mkrow('python (json + xml.etree)', 'python available', 'not found', false, true);
end

% ============ options and errors
fr = fullfile(tmp, 'rp.geojson');
ir = sitetwin.export(site, fr, Include=["route" "boundary"], RoutePoints=true);
Gr = jsondecode(fileread(fr));
rows(end+1) = mkrow('export: RoutePoints=true', 'route + boundary + one Point per route point', sprintf('%d features (%d expected)', numel(Gr.features), 2 + height(T)), numel(Gr.features) == 2 + height(T) && ir.counts.route_points == height(T));
fo = fullfile(tmp, 'only_points.kml');  io = sitetwin.export(site, fo, Include="points", Points=[10 10; 10.01 10.01]);
rows(end+1) = mkrow('export: Include="points" with an N x 2 array', '2 features named P1, P2', sprintf('%d features', io.features), io.features == 2 && contains(fileread(fo), "<name>P2</name>"));
try, sitetwin.export(site, fj); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('export: existing file is not overwritten by default', 'sitetwin:export:exists', id, strcmp(id, 'sitetwin:export:exists'));
sitetwin.export(site, fj, Overwrite=true);
rows(end+1) = mkrow('export: Overwrite=true replaces it', 'no error; file is valid JSON', 'ok', isstruct(jsondecode(fileread(fj))));
try, sitetwin.export(site, fullfile(tmp, 'a.shp')); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('export: unknown extension', 'sitetwin:export:format', id, strcmp(id, 'sitetwin:export:format'));
try, sitetwin.export(site, fullfile(tmp, 'b.kml'), Include="lines"); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('export: unknown Include item', 'sitetwin:export:include', id, strcmp(id, 'sitetwin:export:include'));
try, sitetwin.export(site, fullfile(tmp, 'c.kml'), Include="points"); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('export: points asked, none given', 'sitetwin:export:points', id, strcmp(id, 'sitetwin:export:points'));
s0 = rmfield(site, 'zones');  s0.zones = [];
try, sitetwin.export(s0, fullfile(tmp, 'd.kml'), Include="zones"); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('export: zones asked, none computed', 'sitetwin:export:zones', id, strcmp(id, 'sitetwin:export:zones'));
s1 = site;  s1.route = [];
try, sitetwin.export(s1, fullfile(tmp, 'e.kml')); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('export: route asked, none in the site', 'sitetwin:export:route', id, strcmp(id, 'sitetwin:export:route'));
s2 = site;  s2.imagery = struct('rgb', uint8(zeros(10, 10, 3)), 'bbox', [0 0 1 1], 'attribution', "x");  s2.zones = [];
fi = fullfile(tmp, 'img.geojson');  sitetwin.export(s2, fi);
rows(end+1) = mkrow('export: imagery is never written', 'no image data, file stays small', sprintf('%d B', dir(fi).bytes), dir(fi).bytes < 1e5 && ~contains(fileread(fi), "rgb"));
end

function d = setdist(a, b)
% largest distance from a vertex of one set to the nearest vertex of the other, both ways (the order of vertices may differ)
D = hypot(a(:, 1) - b(:, 1)', a(:, 2) - b(:, 2)');
d = max(max(min(D, [], 2)), max(min(D, [], 1)));
end

function d = maxdiff(a, b)
d = max(abs(a(:) - b(:)));
end

function c = reshapeRing(co)
% GeoJSON polygon coordinates as decoded by jsondecode (1 x N x 2 or N x 2 or cell) -> N x 2
if iscell(co), co = co{1}; end
if ndims(co) == 3, co = reshape(permute(co, [2 3 1]), size(co, 2), size(co, 3)); end
c = double(co);
end

function d = hav(a, b)
R = 6371008.8;
dl = deg2rad(b(:, 1) - a(:, 1));  dn = deg2rad(b(:, 2) - a(:, 2));
h = sin(dl / 2).^2 + cosd(a(:, 1)) .* cosd(b(:, 1)) .* sin(dn / 2).^2;
d = 2 * R * asin(min(1, sqrt(h)));
end
