function info = export(site, file, opts)
%EXPORT  Write the boundary, route, your own points and the zones of a site to KML or GeoJSON.
%
%   Syntax:
%   sitetwin.export(site, "site.geojson")                      boundary + route (+ zones if they exist)
%   sitetwin.export(site, "site.kml", Points=T)                 T: table with lat, lon (and name, any other columns)
%   sitetwin.export(site, "site.geojson", Include=["boundary" "points"], Points=[lat lon; lat lon])
%   info = sitetwin.export(...)                                 file, format, bytes, feature counts
%
%   Description:
%   The format follows the extension: .geojson or .json (GeoJSON, RFC 7946, WGS84, order lon,lat[,height]) or .kml (KML 2.2).
%   Include (default: boundary, route, and zones if site.zones exists, points if Points is given):
%     "boundary"  one Polygon (exterior ring, counter-clockwise as RFC 7946 asks; the vertices of the boundary) with
%                 length_km, area_km2 (and length3d_km if the terrain is there)
%     "route"     one LineString (all route points, in route order, with the height elev_m) with length_m (map), length3d_m
%     "points"    one Point per row of Points, with the other table columns as properties (names P1, P2 .. if no name column)
%     "zones"     the squares of sitetwin.addZones as Polygons (properties cell, zone, score) and the boundary runs of each cell
%                 as LineStrings (properties cell, zone, length_m). Zone numbers carry no meaning.
%   Options: Name (document name), Description (text put in the file), RoutePoints (false; true also writes every route
%   point as a Point with all its columns), Overwrite (false: an existing file is an error), Precision (decimals of lat/lon, 7 =
%   about 1 cm).
%
%   HEIGHT REFERENCE: GeoJSON third coordinates are metres from the Copernicus DEM GLO-30 (above the EGM2008 geoid, a 30 m surface model, not ellipsoid
%   heights). KML files carry NO heights: every geometry is clampToGround (drawn on the ground of the viewer's own terrain). Both files say so in their
%   description. Note="text" is written into the name, the description and every feature of both formats (for example "fictional facility on real terrain"). The attribution of the data is stored in the file
%   (GeoJSON member "attribution", KML document description). Not exported: imagery (never), layers and grids.
%
%   Inputs:
%     site  site structure.
%     file  text: output file; .geojson, .json, .kml, .csv (the route table) or .tif (one layer as a GeoTIFF).
%     Include  list of "boundary", "route", "zones", "points": default boundary, route and, if present, zones and points.
%     Points  table with lat, lon or a matrix [lat lon]: your own points.
%     Name, Description, Note  text: kept in the file.
%     RoutePoints  true or false, default false: also write the route points.
%     Overwrite  true or false, default false.
%     Precision  decimals, 1 to 10, default 7 (7 decimals of a degree is about 1 cm).
%     Layer  text, default "elevation_m": the layer written to a .tif file (any name in site.layers).
%
%   Outputs:
%     info  structure: file, format, bytes, feature counts.
%
%   Example:
%       sitetwin.export(site, fullfile(tempdir, "site.geojson"), Overwrite=true);
%       sitetwin.export(site, fullfile(tempdir, "site.kml"), Overwrite=true);
%
%   Limits:
%     .csv holds the route table (columns s_m, lat, lon, elev_m, ...). .tif is a single-band GeoTIFF in WGS84 degrees (needs the Mapping Toolbox) with NaN as no data.
%     GeoJSON uses WGS84 with longitude first (RFC 7946). KML is version 2.2. Heights are written where the site has them.
%
%   See also: sitetwin.save, sitetwin.length3d, sitetwin.addZones
arguments
    site (1,1) struct
    file (1,1) string
    opts.Include (1,:) string = string.empty
    opts.Points = []
    opts.Name (1,1) string = "sitetwin site"
    opts.Description (1,1) string = ""
    opts.Note (1,1) string = ""                  % kept in the name, the description and every feature, e.g. "fictional facility on real terrain"
    opts.RoutePoints (1,1) logical = false
    opts.Overwrite (1,1) logical = false
    opts.Precision (1,1) double {mustBeInteger, mustBeInRange(opts.Precision, 1, 10)} = 7
    opts.Layer (1,1) string = "elevation_m"
end
[~, ~, ext] = fileparts(file);
ext = lower(ext);
switch ext
    case {'.geojson', '.json'}, fmt = "GeoJSON";
    case '.kml', fmt = "KML";
    case '.csv', fmt = "CSV";
    case {'.tif', '.tiff'}, fmt = "GeoTIFF";
    otherwise, error('sitetwin:export:format', 'The file extension must be .geojson, .json, .kml, .csv or .tif (got "%s").', ext);
end
if isfile(file) && ~opts.Overwrite
    error('sitetwin:export:exists', 'The file %s exists already. Use Overwrite=true to replace it.', file);
end
folder = fileparts(file);
if folder ~= "" && ~isfolder(folder), mkdir(folder); end
if fmt == "CSV"
    if ~(isfield(site, 'route') && istable(site.route) && height(site.route) > 1), error('sitetwin:export:route', 'The site has no route (site.route).'); end
    T = site.route;
    writetable(T, file);
    info = struct('file', char(file), 'format', 'CSV', 'bytes', dir(file).bytes, 'features', height(T));
    return
elseif fmt == "GeoTIFF"
    if ~isfield(site.layers, opts.Layer), error('sitetwin:export:layer', 'The site has no layer "%s". Layers: %s.', opts.Layer, strjoin(string(fieldnames(site.layers))', ', ')); end
    t = site.terrain;  V = single(site.layers.(opts.Layer).values);
    dla = abs(median(diff(t.lat)));  dlo = abs(median(diff(t.lon)));
    R = georefcells([min(t.lat) - dla / 2, max(t.lat) + dla / 2], [min(t.lon) - dlo / 2, max(t.lon) + dlo / 2], size(V), 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
    if isfile(file), delete(file); end
    geotiffwrite(file, V, R);
    info = struct('file', char(file), 'format', 'GeoTIFF', 'bytes', dir(file).bytes, 'layer', char(opts.Layer), 'size', size(V));
    return
end
inc = opts.Include;
if isempty(inc)
    inc = ["boundary" "route"];
    if isfield(site, 'zones') && ~isempty(site.zones), inc(end+1) = "zones"; end
    if ~isempty(opts.Points), inc(end+1) = "points"; end
end
bad = setdiff(inc, ["boundary" "route" "points" "zones"]);
if ~isempty(bad), error('sitetwin:export:include', 'Unknown item "%s" in Include (use boundary, route, points, zones).', bad(1)); end
pr = opts.Precision;
F = struct('kind', {}, 'name', {}, 'geom', {}, 'xy', {}, 'z', {}, 'props', {});
ring = site.boundary.ring;
if any(inc == "boundary")
    r = ring;  if norm(r(1, :) - r(end, :)) > 1e-12, r(end+1, :) = r(1, :); end
    xy = r(:, [2 1]);
    if signedArea(xy) < 0, xy = flipud(xy); end            % counter-clockwise (RFC 7946)
    pb = struct('length_km', site.boundary.length_km, 'area_km2', site.boundary.area_km2);
    if isfield(site, 'terrain') && isfield(site, 'layers') && isfield(site.layers, 'elevation_m')
        l3 = sitetwin.length3d(site, "boundary");  pb.length3d_km = l3.length3d_m / 1e3;
    end
    F(end+1) = feat("boundary", "boundary", "Polygon", xy, [], pb);
end
if any(inc == "route")
    if ~(isfield(site, 'route') && istable(site.route) && height(site.route) > 1)
        error('sitetwin:export:route', 'The site has no route (site.route).');
    end
    T = site.route;
    pr_ = struct('length_m', T.s_m(end), 'points', height(T));
    if ismember('s3d_m', T.Properties.VariableNames), pr_.length3d_m = T.s3d_m(end); end
    z = [];  if ismember('elev_m', T.Properties.VariableNames), z = T.elev_m; end
    F(end+1) = feat("route", "route", "LineString", [T.lon T.lat], z, pr_);
    if opts.RoutePoints
        vn = T.Properties.VariableNames;
        for k = 1:height(T)
            pp = struct();
            for j = 1:numel(vn), pp.(vn{j}) = T.(vn{j})(k); end
            zz = [];  if ~isempty(z), zz = z(k); end
            F(end+1) = feat("route_point", "route point " + k, "Point", [T.lon(k) T.lat(k)], zz, pp); %#ok<AGROW>
        end
    end
end
if any(inc == "points")
    if isempty(opts.Points), error('sitetwin:export:points', 'Include has "points" but Points is empty.'); end
    P = opts.Points;
    if istable(P)
        if ~all(ismember(["lat" "lon"], string(P.Properties.VariableNames))), error('sitetwin:export:points', 'The Points table needs the columns lat and lon.'); end
    else
        P = double(P);
        if size(P, 2) ~= 2, error('sitetwin:export:points', 'Points must be an N-by-2 array [lat lon] or a table with lat and lon.'); end
        P = table(P(:, 1), P(:, 2), "P" + (1:size(P, 1))', 'VariableNames', {'lat', 'lon', 'name'});
    end
    vn = string(P.Properties.VariableNames);
    for k = 1:height(P)
        pp = struct();
        for j = vn(~ismember(vn, ["lat" "lon" "name"]))
            val = P.(j)(k);
            if iscell(val), val = val{1}; end
            pp.(matlab.lang.makeValidName(j)) = val;
        end
        nm = "point " + k;  if any(vn == "name"), nm = string(P.name(k)); end
        F(end+1) = feat("point", nm, "Point", [P.lon(k) P.lat(k)], [], pp); %#ok<AGROW>
    end
end
if any(inc == "zones")
    if ~(isfield(site, 'zones') && ~isempty(site.zones)), error('sitetwin:export:zones', 'The site has no zones (run sitetwin.addZones first).'); end
    Zs = site.zones;  fr = Zs.frame;  cs = Zs.params.CellSize;
    cells = Zs.cells;  zc = cells.zone;  sc = cells{:, 5};
    for k = 1:Zs.squares.n
        x = Zs.squares.x_m(k);  y = Zs.squares.y_m(k);
        c = Zs.squares.cell(k);
        xs = x + cs / 2 * [-1 1 1 -1 -1]';  ys = y + cs / 2 * [-1 -1 1 1 -1]';
        xy = [fr.lon0 + xs / fr.kx, fr.lat0 + ys / fr.ky];                      % counter-clockwise
        F(end+1) = feat("zone_square", "zone " + zc(c) + " square " + k, "Polygon", xy, [], struct('cell', c, 'zone', zc(c), 'score', sc(c))); %#ok<AGROW>
    end
    cellOf = Zs.pieces.cell(:);  brk = [1; find(diff(cellOf) ~= 0) + 1; numel(cellOf) + 1];
    for k = 1:numel(brk) - 1
        ii = brk(k):brk(k+1) - 1;  c = cellOf(ii(1));
        if numel(ii) < 2, continue, end
        F(end+1) = feat("zone_run", "zone " + zc(c) + " boundary run", "LineString", [Zs.pieces.lon(ii) Zs.pieces.lat(ii)], [], ...
            struct('cell', c, 'zone', zc(c), 'length_m', sum(Zs.pieces.length_m(ii)))); %#ok<AGROW>
    end
end
if opts.Note ~= "", for q = 1:numel(F), F(q).props.note = char(opts.Note); end, end
att = string(site.attribution(:));
desc = opts.Description;
href = "Height reference: GeoJSON heights are metres from the Copernicus DEM GLO-30 (above the EGM2008 geoid, 30 m surface model); KML has no heights, all geometry is clamped to the ground.";
if fmt == "KML", href = "Height reference: none stored, all geometry is clampToGround (heights of the Copernicus DEM GLO-30, above the EGM2008 geoid, are in the GeoJSON export only)."; end
desc = strjoin([desc(desc ~= ""); href], " ");
if opts.Note ~= "", desc = opts.Note + ". " + desc;  opts.Name = opts.Name + " (" + opts.Note + ")"; end
if fmt == "GeoJSON"
    txt = geojsonText(F, opts.Name, desc, att, pr);
else
    txt = kmlText(F, opts.Name, desc, att, pr, site);
end
fid = fopen(file, 'w', 'n', 'UTF-8');
if fid < 0, error('sitetwin:export:write', 'Cannot write %s', file); end
c = onCleanup(@() fclose(fid));
fwrite(fid, txt, 'char');
clear c
info = struct('file', char(file), 'format', char(fmt), 'bytes', dir(file).bytes, 'features', numel(F), ...
    'kinds', {cellstr(unique([F.kind]))}, 'counts', struct('boundary', nnz([F.kind] == "boundary"), 'route', nnz([F.kind] == "route"), ...
    'points', nnz([F.kind] == "point"), 'zoneSquares', nnz([F.kind] == "zone_square"), 'zoneRuns', nnz([F.kind] == "zone_run"), 'route_points', nnz([F.kind] == "route_point")));
end

function f = feat(kind, name, geom, xy, z, props)
f = struct('kind', string(kind), 'name', string(name), 'geom', string(geom), 'xy', xy, 'z', z, 'props', props);
end

function a = signedArea(xy)
a = sum(xy(1:end-1, 1) .* xy(2:end, 2) - xy(2:end, 1) .* xy(1:end-1, 2)) / 2;
end

% ------------------------------------------------------------------ GeoJSON
function txt = geojsonText(F, name, desc, att, pr)
parts = strings(numel(F), 1);
for k = 1:numel(F)
    f = F(k);
    xy = round(f.xy, pr);
    if isempty(f.z), co = xy; else, co = [xy round(f.z(:), 2)]; end
    switch f.geom
        case "Point", g = struct('type', 'Point', 'coordinates', co(1, :));
        case "LineString", g = struct('type', 'LineString', 'coordinates', co);
        case "Polygon", g = struct('type', 'Polygon', 'coordinates', {{co}});
    end
    pp = f.props;  pp.kind = char(f.kind);  pp.name = char(f.name);
    parts(k) = string(jsonencode(struct('type', 'Feature', 'geometry', g, 'properties', pp)));
end
head = string(jsonencode(struct('type', 'FeatureCollection', 'name', char(name), 'description', char(desc), 'attribution', {cellstr(att)})));
head = extractBefore(head, strlength(head));                              % drop the closing brace, add the features
txt = head + ',"features":[' + newline + strjoin(parts, "," + newline) + newline + "]}" + newline;
end

% ------------------------------------------------------------------ KML
function txt = kmlText(F, name, desc, att, pr, site)
q = @xmlEsc;
L = strings(0, 1);
L(end+1) = '<?xml version="1.0" encoding="UTF-8"?>';
L(end+1) = '<kml xmlns="http://www.opengis.net/kml/2.2">';
L(end+1) = '<Document>';
L(end+1) = "<name>" + q(name) + "</name>";
L(end+1) = "<description>" + q(strjoin([desc; "Data attribution:"; att], newline)) + "</description>";
L(end+1) = '<Style id="boundary"><LineStyle><color>ff1ec8ff</color><width>3</width></LineStyle><PolyStyle><fill>0</fill></PolyStyle></Style>';
L(end+1) = '<Style id="route"><LineStyle><color>ff2020ff</color><width>2</width></LineStyle></Style>';
L(end+1) = '<Style id="point"><IconStyle><scale>1.0</scale></IconStyle></Style>';
pal = ["ff3c3cff" "ff3cb4ff" "ff50c878" "ffe0a030" "ffb040c0" "ff808080"];
nz = 6;
for k = 1:nz
    L(end+1) = sprintf('<Style id="zone%d"><LineStyle><color>%s</color><width>3</width></LineStyle><PolyStyle><color>66%s</color></PolyStyle></Style>', k, pal(k), extractAfter(pal(k), 2));
end
for k = 1:numel(F)
    f = F(k);
    L(end+1) = "<Placemark><name>" + q(f.name) + "</name>";
    sid = char(f.kind);
    if f.kind == "zone_square" || f.kind == "zone_run", sid = "zone" + min(max(f.props.zone, 1), nz); end
    if f.kind == "route_point", sid = "point"; end
    L(end+1) = "<styleUrl>#" + sid + "</styleUrl>";
    L(end+1) = "<ExtendedData><Data name=""kind""><value>" + q(f.kind) + "</value></Data>";
    fn = fieldnames(f.props);
    for j = 1:numel(fn)
        v = f.props.(fn{j});
        if isnumeric(v) || islogical(v), vs = string(sprintf('%.10g', v)); else, vs = string(v); end
        L(end+1) = "<Data name=""" + q(fn{j}) + """><value>" + q(vs) + "</value></Data>"; %#ok<AGROW>
    end
    L(end+1) = "</ExtendedData>";
    xy = round(f.xy, pr);
    if isempty(f.z), z = zeros(size(xy, 1), 1); else, z = round(f.z(:), 2); end
    fmtc = "%." + pr + "f,%." + pr + "f,%.2f";
    cs = strjoin(compose(fmtc, xy(:, 1), xy(:, 2), z), " ");
    switch f.geom
        case "Point", L(end+1) = "<Point><altitudeMode>clampToGround</altitudeMode><coordinates>" + cs + "</coordinates></Point>";
        case "LineString", L(end+1) = "<LineString><tessellate>1</tessellate><altitudeMode>clampToGround</altitudeMode><coordinates>" + cs + "</coordinates></LineString>";
        case "Polygon", L(end+1) = "<Polygon><tessellate>1</tessellate><altitudeMode>clampToGround</altitudeMode><outerBoundaryIs><LinearRing><coordinates>" + cs + "</coordinates></LinearRing></outerBoundaryIs></Polygon>";
    end
    L(end+1) = "</Placemark>";
end
L(end+1) = '</Document>';
L(end+1) = '</kml>';
txt = strjoin(L, newline) + newline;
end

function s = xmlEsc(s)
s = string(s);
s = replace(s, "&", "&amp;");  s = replace(s, "<", "&lt;");  s = replace(s, ">", "&gt;");  s = replace(s, '"', "&quot;");
end
