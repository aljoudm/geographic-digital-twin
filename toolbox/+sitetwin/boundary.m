function b = boundary(opts)
%BOUNDARY  Site boundary as a closed ring, with length and area.
%
%   Syntax:
%   b = sitetwin.boundary(Boundary="site.csv")          CSV with columns lat, lon (header optional)
%   b = sitetwin.boundary(Boundary=ringNx2)              matrix, columns [lat lon] in degrees
%   b = sitetwin.boundary(Center=[lat lon], Radius=3000) circle of Radius metres (NPoints vertices)
%
%   Description:
%   A CSV with a header may use the column names lat/latitude and lon/lng/longitude in any order.
%   Without a header the first two columns are taken as lat, lon.
%
%   Output fields: ring (closed Nx2 [lat lon]), lat, lon (column vectors), bbox [S W N E],
%   centre [lat lon] (middle of the bbox), length_km (haversine), planar_length_km, area_km2,
%   nVertices (distinct vertices), kind ("polygon" or "circle").
%
%   Length and area follow the original method: haversine on a sphere of radius 6371008.8 m,
%   and a local planar frame (111195 m per degree of latitude) for the planar length and area.
%
%   Inputs:
%     Boundary  a CSV file name (columns lat, lon), or a matrix [lat lon] in degrees.
%     Center  [lat lon] in degrees; with Radius.
%     Radius  metres, 200000 at most: radius of a circle around Center.
%     NPoints  integer, default 72, at least 8: corners of the circle.
%
%   Outputs:
%     b  structure: ring (closed, N x 2 [lat lon], degrees), lat, lon, bbox [S W N E], centre, length_km, planar_length_km, area_km2, nVertices, kind ("polygon" or "circle").
%
%   Example:
%       b = sitetwin.boundary(Center=[10 10], Radius=3000);
%       fprintf("%.3f km, %.3f km2\n", b.length_km, b.area_km2);
%
%   Limits:
%     An open ring is closed for you. A ring that crosses itself, has fewer than 3 corners, a missing value or coordinates out of range is refused with a message. Swapped latitude and longitude can only be detected when a value is out of range.
%
%   See also: sitetwin.build, sitetwin.terrain, sitetwin.export
arguments
    opts.Boundary = []
    opts.Center (1,:) double = []
    opts.Radius double = []
    opts.NPoints (1,1) double {mustBeInteger, mustBeGreaterThanOrEqual(opts.NPoints, 8)} = 72
end
hasB = ~isempty(opts.Boundary);
hasC = ~isempty(opts.Center);
if hasB == hasC
    error('sitetwin:boundary:input', 'Give exactly one of Boundary=... or Center=[lat lon] with Radius=metres.');
end
if hasC
    if numel(opts.Center) ~= 2 || any(~isfinite(opts.Center))
        error('sitetwin:boundary:input', 'Center must be [lat lon] in degrees.');
    end
    if abs(opts.Center(1)) > 90 || abs(opts.Center(2)) > 180
        error('sitetwin:boundary:badCoordinates', 'Center must be [lat lon] in degrees (lat within +-90, lon within +-180); got [%g %g]. Did you swap latitude and longitude?', opts.Center(1), opts.Center(2));
    end
    if isempty(opts.Radius) || ~isscalar(opts.Radius) || ~(opts.Radius > 0) || ~isfinite(opts.Radius)
        error('sitetwin:boundary:input', 'Center needs Radius=<positive number of metres>.');
    end
    if opts.Radius > 200e3
        error('sitetwin:boundary:tooLarge', 'Radius %g m is larger than 200 km. The toolbox is made for sites of a few km; use a smaller Radius.', opts.Radius);
    end
    ring = circleRing(opts.Center, opts.Radius, opts.NPoints);
    kind = "circle";
else
    ring = readRing(opts.Boundary);
    kind = "polygon";
end
ring = cleanRing(ring);

R = 6371008.8;
a = ring(1:end-1, :);  c = ring(2:end, :);
dlat = deg2rad(c(:,1) - a(:,1));  dlon = deg2rad(c(:,2) - a(:,2));
h = sin(dlat/2).^2 + cosd(a(:,1)) .* cosd(c(:,1)) .* sin(dlon/2).^2;
Lhav = sum(2 * R * asin(min(1, sqrt(h)))) / 1e3;
lat0 = mean(ring(:,1));  ky = 111195;  kx = 111195 * cosd(lat0);
x = (ring(:,2) - mean(ring(:,2))) * kx;  y = (ring(:,1) - lat0) * ky;
Lpl = sum(hypot(diff(x), diff(y))) / 1e3;
A = abs(polyarea(x, y)) / 1e6;
if A * 1e6 < 1
    error('sitetwin:boundary:degenerate', 'The boundary encloses almost no area (%.3g m^2): are the points on one line?', A * 1e6);
end

ps = simplify(polyshape(x(1:end-1), y(1:end-1), 'Simplify', false));      % a ring that crosses itself falls apart into several parts or changes its area
if ps.NumRegions > 1 || ps.NumHoles > 0 || abs(area(ps) - polyarea(x, y)) > 1e-6 * polyarea(x, y)
    error('sitetwin:boundary:selfIntersecting', 'The boundary crosses itself. Check the order of the corners: they must follow the edge of the site once, in one direction.');
end

b.ring = ring;
b.lat = ring(:,1);
b.lon = ring(:,2);
b.bbox = [min(ring(:,1)) min(ring(:,2)) max(ring(:,1)) max(ring(:,2))];
b.centre = [mean(b.bbox([1 3])) mean(b.bbox([2 4]))];
b.length_km = Lhav;
b.planar_length_km = Lpl;
b.area_km2 = A;
b.nVertices = size(ring, 1) - 1;
b.kind = kind;
end

function ring = readRing(src)
if isnumeric(src)
    if size(src, 2) < 2
        error('sitetwin:boundary:input', 'A boundary matrix needs two columns [lat lon].');
    end
    ring = double(src(:, 1:2));
    return
end
if ~(isstring(src) || ischar(src)) || ~isscalar(string(src))
    error('sitetwin:boundary:input', 'Boundary must be a CSV file name or an Nx2 matrix [lat lon].');
end
file = string(src);
if ~isfile(file)
    error('sitetwin:boundary:input', 'Boundary file not found: %s', file);
end
fid = fopen(file, 'r');
first = '';
while ischar(first) && isempty(strtrim(first))
    first = fgetl(fid);
end
fclose(fid);
if ~ischar(first)
    error('sitetwin:boundary:input', 'Boundary file is empty: %s', file);
end
if any(isletter(first))                       % header present: pick columns by name
    T = readtable(file, 'VariableNamingRule', 'preserve');
    names = lower(string(T.Properties.VariableNames));
    iLat = find(ismember(names, ["lat" "latitude"]), 1);
    iLon = find(ismember(names, ["lon" "lng" "long" "longitude"]), 1);
    if isempty(iLat) || isempty(iLon)
        error('sitetwin:boundary:input', 'Header of %s is "%s": need columns named lat and lon (or no header: first two columns are lat, lon).', file, strtrim(first));
    end
    ring = [T{:, iLat}, T{:, iLon}];
else                                          % no header: first two columns are lat, lon
    M = readmatrix(file);
    if size(M, 2) < 2
        error('sitetwin:boundary:input', 'Boundary file %s needs two numeric columns lat, lon.', file);
    end
    ring = M(:, 1:2);
end
end

function ring = cleanRing(ring)
if ~isnumeric(ring) || size(ring, 2) ~= 2 || any(~isfinite(ring(:)))
    error('sitetwin:boundary:badCoordinates', 'Boundary must be an Nx2 array of finite numbers [lat lon].');
end
if any(abs(ring(:,1)) > 90) || any(abs(ring(:,2)) > 180)
    error('sitetwin:boundary:badCoordinates', ...
        'Coordinates out of range (lat must be within +-90, lon within +-180). Columns must be [lat lon]: lat range %.4f..%.4f, lon range %.4f..%.4f.', ...
        min(ring(:,1)), max(ring(:,1)), min(ring(:,2)), max(ring(:,2)));
end
keep = [true; any(abs(diff(ring)) > 1e-12, 2)];     % drop consecutive duplicates
ring = ring(keep, :);
if size(ring, 1) > 1 && norm(ring(1,:) - ring(end,:)) <= 1e-9
    ring(end, :) = ring(1, :);                       % already closed
else
    ring(end+1, :) = ring(1, :);                     % close it
end
if size(ring, 1) < 4
    error('sitetwin:boundary:degenerate', 'A boundary needs at least 3 distinct vertices; got %d.', size(ring, 1) - 1);
end
if max(ring(:,2)) - min(ring(:,2)) > 180
    error('sitetwin:boundary:badCoordinates', 'Boundary spans more than 180 degrees of longitude (antimeridian crossing is not supported).');
end
end

function ring = circleRing(centre, radius, n)
R = 6371008.8;
phi1 = deg2rad(centre(1));  lam1 = deg2rad(centre(2));  dd = radius / R;
brg = (0:n-1)' * (2*pi / n);                          % first vertex due north, clockwise
phi2 = asin(sin(phi1) * cos(dd) + cos(phi1) * sin(dd) * cos(brg));
lam2 = lam1 + atan2(sin(brg) * sin(dd) * cos(phi1), cos(dd) - sin(phi1) * sin(phi2));
ring = [rad2deg(phi2), mod(rad2deg(lam2) + 540, 360) - 180];
ring(end+1, :) = ring(1, :);
end
