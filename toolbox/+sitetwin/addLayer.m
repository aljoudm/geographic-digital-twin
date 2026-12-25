function site = addLayer(site, name, opts)
%ADDLAYER  Add your own layer (a measured or derived fact with a unit) on the terrain grid of a site.
%
%   Syntax:
%   site = sitetwin.addLayer(site, "soil_moisture", Source=S, Unit="m3/m3")
%
%   Description:
%   Source is one of
%     struct(Z, lat, lon)      a regular grid (lat and lon vectors, either direction); resampled bilinearly to the
%                              terrain grid; NaN outside the grid.
%     "file.tif"               GeoTIFF with a geographic CRS (lat/lon degrees); same resampling. A projected file is refused.
%     "points.csv"             columns lat, lon, value: each cell takes the nearest point if it lies within MaxDistance
%                              metres, else NaN. Method="linear" interpolates between points (NaN outside their hull).
%     "polygons.csv"           columns polygon_id, lat, lon, value: the value of the polygon a cell is inside, NaN outside.
%                              Where polygons overlap the LATER polygon wins and a warning says so.
%     @(lat, lon) ...          function handle; called once with two arrays of the grid size, must return the same size.
%   Unit is required ("1" for dimensionless). Name must be a valid variable name and not used yet (use Replace=true to
%   overwrite a layer you added yourself). Description is stored; the source is recorded in it.
%
%   The layer is stored as site.layers.(name) with fields name, unit, values, origin ("user"), description.
%   Distances for points use the flat local frame of sitetwin.layers (111195 m per degree of latitude).
%
%   Inputs:
%     site  site structure.
%     name  text: name of the layer (letters, digits, underscores, starting with a letter).
%     Source  a grid structure (Z, lat, lon), a GeoTIFF file name, or a CSV file name with columns lat, lon, value. Required.
%     Unit  text, default "": unit of the values.
%     Description  text, default "".
%     MaxDistance  metres, default 1000: for point files, the farthest a cell may be from a point.
%     Method  "nearest" (default) or "linear" for point files.
%     Replace  true or false, default false: allow replacing a layer of the same name.
%
%   Outputs:
%     site  the site with site.layers.<name>: name, unit, values (on the terrain grid, NaN where there is no value), origin, description.
%
%   Example:
%       t = site.terrain;
%       S = struct('Z', magic(3), 'lat', linspace(min(t.lat), max(t.lat), 3), 'lon', linspace(min(t.lon), max(t.lon), 3));
%       site = sitetwin.addLayer(site, "my_value", Source=S, Unit="1");
%       disp(site.layers.my_value.unit)
%
%   Limits:
%     Grids are resampled bilinearly; the values outside your data are NaN. A GeoTIFF in a projected coordinate system is refused.
%
%   See also: sitetwin.layers, sitetwin.addZones, sitetwin.view3d
arguments
    site (1,1) struct
    name (1,1) string
    opts.Source
    opts.Unit (1,1) string = ""
    opts.Description (1,1) string = ""
    opts.MaxDistance (1,1) double {mustBePositive} = 1000
    opts.Method (1,1) string {mustBeMember(opts.Method, ["nearest" "linear"])} = "nearest"
    opts.Replace (1,1) logical = false
end
if ~isfield(opts, 'Source'), error('sitetwin:addLayer:source', 'Source is required.'); end
if strlength(strtrim(opts.Unit)) == 0
    error('sitetwin:addLayer:unit', 'Unit is required (use "1" for a dimensionless layer).');
end
if ~isvarname(name)
    error('sitetwin:addLayer:name', '"%s" is not a valid layer name (letters, digits and underscores, starting with a letter).', name);
end
if isfield(site.layers, name)
    if ~(opts.Replace && isfield(site.layers.(name), 'origin') && site.layers.(name).origin == "user")
        error('sitetwin:addLayer:exists', 'A layer called "%s" already exists. Choose another name (Replace=true replaces only your own layers).', name);
    end
end
t = site.terrain;
lat = t.lat(:);  lon = t.lon(:)';
[LO, LA] = meshgrid(lon, lat);
S = opts.Source;
if isa(S, 'function_handle')
    V = S(LA, LO);
    if ~isnumeric(V) || ~isequal(size(V), size(LA))
        error('sitetwin:addLayer:handleSize', 'The function must return an array of size %dx%d (the terrain grid); it returned %s.', size(LA, 1), size(LA, 2), mat2str(size(V)));
    end
    V = double(V);  src = "function handle";
elseif isstruct(S)
    V = fromGrid(S, LA, LO);  src = "grid";
elseif isstring(S) || ischar(S)
    f = string(S);
    if ~isfile(f), error('sitetwin:addLayer:file', 'File not found: %s', f); end
    [~, ~, ext] = fileparts(f);
    switch lower(ext)
        case {'.tif', '.tiff'}
            V = fromGrid(readTif(f), LA, LO);  src = "GeoTIFF " + string(fileNameOnly(f));
        case '.csv'
            [V, src] = fromCsv(f, LA, LO, opts);
        otherwise
            error('sitetwin:addLayer:file', 'Unsupported file type "%s" (use .tif, .tiff or .csv).', ext);
    end
else
    error('sitetwin:addLayer:source', 'Source must be a grid struct, a file name or a function handle.');
end
if ~any(isfinite(V(:)))
    error('sitetwin:addLayer:outside', 'The layer has no value anywhere on the site grid (%s does not cover the site).', src);
end
d = opts.Description;
if d == "", d = "User layer."; end
d = d + sprintf(' Source: %s. Resampled to the %dx%d terrain grid; %.1f%% of cells have a value.', src, size(V, 1), size(V, 2), 100 * mean(isfinite(V(:))));
site.layers.(name) = struct('name', char(name), 'unit', char(opts.Unit), 'values', V, 'origin', "user", 'description', char(d));
site = sitetwin.internal.recordStep(site, "addLayer", opts);
end

function V = fromGrid(S, LA, LO)
need = ["Z" "lat" "lon"];
if ~all(isfield(S, cellstr(need)))
    error('sitetwin:addLayer:grid', 'A grid needs the fields Z, lat and lon.');
end
Z = double(S.Z);  la = double(S.lat(:));  lo = double(S.lon(:));
if size(Z, 1) ~= numel(la) || size(Z, 2) ~= numel(lo)
    error('sitetwin:addLayer:grid', 'Z is %dx%d but lat has %d and lon has %d values.', size(Z, 1), size(Z, 2), numel(la), numel(lo));
end
if numel(la) < 2 || numel(lo) < 2, error('sitetwin:addLayer:grid', 'A grid needs at least 2 rows and 2 columns.'); end
if la(1) > la(end), la = flipud(la); Z = flipud(Z); end
if lo(1) > lo(end), lo = flipud(lo); Z = fliplr(Z); end
F = griddedInterpolant({la, lo}, Z, 'linear', 'none');
V = F(LA, LO);
end

function S = readTif(f)
try
    [A, R] = readgeoraster(f, 'OutputType', 'double');
catch err
    error('sitetwin:addLayer:tif', 'Could not read the GeoTIFF: %s', err.message);
end
if ~isa(R, 'map.rasterref.GeographicCellsReference') && ~isa(R, 'map.rasterref.GeographicPostingsReference')
    error('sitetwin:addLayer:crs', 'The GeoTIFF is not in a geographic CRS (lat/lon degrees). Reproject it to WGS84 first.');
end
A = A(:, :, 1);
[nr, nc] = size(A);
if isa(R, 'map.rasterref.GeographicCellsReference')
    dlat = diff(R.LatitudeLimits) / nr;  dlon = diff(R.LongitudeLimits) / nc;
    la = R.LatitudeLimits(1) + dlat * ((1:nr)' - 0.5);  lo = R.LongitudeLimits(1) + dlon * ((1:nc)' - 0.5);
else
    la = linspace(R.LatitudeLimits(1), R.LatitudeLimits(2), nr)';  lo = linspace(R.LongitudeLimits(1), R.LongitudeLimits(2), nc)';
end
% ColumnsStartFrom "north" means the first row is the northernmost: latitudes descend down the rows
if R.ColumnsStartFrom == "north", la = flipud(la); end
if R.RowsStartFrom == "east", lo = flipud(lo); end
A(A <= -3e38) = NaN;
S = struct('Z', A, 'lat', la, 'lon', lo);
end

function n = fileNameOnly(f)
[~, a, b] = fileparts(f);  n = char(string(a) + string(b));
end

function [V, src] = fromCsv(f, LA, LO, opts)
T = readtable(f, 'VariableNamingRule', 'preserve');
vn = lower(string(T.Properties.VariableNames));
T.Properties.VariableNames = cellstr(vn);
need = ["lat" "lon" "value"];
if ~all(ismember(need, vn))
    error('sitetwin:addLayer:csv', 'The CSV needs the columns lat, lon, value (and polygon_id for polygons); found: %s.', strjoin(vn, ', '));
end
ky = 111195;  lat0 = mean(LA(:));  kx = ky * cosd(lat0);
if ismember("polygon_id", vn)
    V = NaN(size(LA));  id = T.polygon_id;  ids = unique(id, 'stable');  claimed = false(size(LA));  overlap = false;
    for k = 1:numel(ids)
        r = id == ids(k);
        if nnz(r) < 3, error('sitetwin:addLayer:csv', 'Polygon %s has fewer than 3 vertices.', string(ids(k))); end
        if numel(unique(T.value(r))) > 1
            error('sitetwin:addLayer:csv', 'Polygon %s has more than one value; give one value per polygon.', string(ids(k)));
        end
        in = inpolygon(LO, LA, T.lon(r), T.lat(r));
        overlap = overlap | any(in(:) & claimed(:));
        V(in) = T.value(find(r, 1));  claimed = claimed | in;
    end
    if overlap
        warning('sitetwin:addLayer:overlap', 'Some polygons overlap; where they do, the later polygon in the file wins.');
    end
    src = sprintf('polygons CSV %s (%d polygons)', fileNameOnly(f), numel(ids));
else
    ok = isfinite(T.lat) & isfinite(T.lon) & isfinite(T.value);
    if ~any(ok), error('sitetwin:addLayer:csv', 'The CSV has no valid points.'); end
    px = (T.lon(ok) - LO(1)) * kx;  py = (T.lat(ok) - LA(1)) * ky;  pv = T.value(ok);
    gx = (LO - LO(1)) * kx;  gy = (LA - LA(1)) * ky;
    if opts.Method == "linear"
        if nnz(ok) < 3, error('sitetwin:addLayer:csv', 'Method="linear" needs at least 3 points.'); end
        Fi = scatteredInterpolant(px, py, pv, 'linear', 'none');
        V = Fi(gx, gy);
        src = sprintf('points CSV %s (%d points, linear)', fileNameOnly(f), nnz(ok));
    else
        [ix, dd] = sitetwin.internal.nearestPoint([px py], [gx(:) gy(:)]);
        V = pv(ix);  V(dd > opts.MaxDistance) = NaN;  V = reshape(V, size(LA));
        src = sprintf('points CSV %s (%d points, nearest within %g m)', fileNameOnly(f), nnz(ok), opts.MaxDistance);
    end
end
end
