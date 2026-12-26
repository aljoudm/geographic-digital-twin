function rows = check_terrain_highlat(lowFcn)
%CHECK_TERRAIN_HIGHLAT  sitetwin.terrain above 50 degrees, between latitude zones and for unchanged results below 50 degrees. Offline: tiles are made up.
%   Made-up tiles have the real geometry (3600 rows of 1 arc-second; 3600, 2400, 1800, 1200, 720 or 360 columns by latitude zone; postings).
if nargin < 1, lowFcn = @sitetwin.terrain; end        % the check below 50 degrees can be run with another version of the function
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
cache = tempname;  mkdir(cache);  c1 = onCleanup(@() cleanup(cache));
bad = "https://invalid.invalid";
d = 1/3600;

% columns per zone, northern and southern tiles
cases = {0 3600; 49 3600; 50 2400; 59 2400; 60 1800; 69 1800; 70 1200; 79 1200; 80 720; 84 720; 85 360; 89 360; -1 3600; -50 3600; -51 2400; -60 2400; -61 1800; -70 1800; -71 1200; -80 1200; -81 720; -85 720; -86 360; -90 360};
okAll = true;  bads = "";
for k = 1:size(cases, 1)
    n = sitetwin.internal.tileColumns(cases{k,1});
    if n ~= cases{k,2}, okAll = false;  bads = bads + sprintf(" %d->%d", cases{k,1}, n); end
end
rows(end+1) = mkrow('terrain high latitude: columns of a tile by zone (50, 60, 70, 80, 85 degrees; north and south)', '24 corner cases', 'bad:' + bads, okAll);

% a tilted plane in every zone: height h = A*lon + B*lat (metres), exactly known; the resampled grid must give it back
A = 1000;  B = 2000;
zones = {"zone 50-60 N", 55, 10; "zone 60-70 N", 65, 20; "zone 70-80 N", 78, 15; "zone 80-85 N", 82, -30; "zone 50-60 S", -55, -70; "zone 85-90 S", -86, 40};
for k = 1:size(zones, 1)
    latT = zones{k,2};  lonT = zones{k,3};
    plane = @(lat, lon) A * (lon - lonT) + B * (lat - latT);
    writeTile(cache, latT, lonT, plane);  writeTile(cache, latT, lonT + 1, plane);
    box = [latT + 0.30, lonT + 0.9985, latT + 0.31, lonT + 1.0015];    % the box crosses the east edge of the first tile
    t = sitetwin.terrain(box, BaseUrl=bad, CacheDir=cache, Verbose=false, MarginDeg=0.0005, RoadSearchM=1);
    [LO, LA] = meshgrid(t.lon, t.lat);
    err = max(abs(double(t.Z(:)) - plane(LA(:), LO(:))));
    rows(end+1) = mkrow(sprintf('terrain high latitude: tilted plane, %s, across a tile edge', zones{k,1}), 'largest height difference below 0.01 m', sprintf('%.2g m', err), err < 0.01); %#ok<AGROW>
    dz = diff(double(t.Z), 1, 2);  dzNorth = diff(double(t.Z), 1, 1);
    e2 = max(abs(dz(:) - A * d)) + max(abs(dzNorth(:) + B * d));
    rows(end+1) = mkrow(sprintf('terrain high latitude: constant slope in both directions, %s', zones{k,1}), 'steps A*d east, -B*d south, within 0.01 m', sprintf('%.2g m', e2), e2 < 0.02); %#ok<AGROW>
    ok = all(abs(diff(t.lon) - d) < 1e-9) && all(abs(diff(t.lat) + d) < 1e-9);
    rows(end+1) = mkrow(sprintf('terrain high latitude: regular 1 arc-second grid, %s', zones{k,1}), 'steps equal d', sprintf('%d', ok), ok); %#ok<AGROW>
    rows(end+1) = mkrow(sprintf('terrain high latitude: native east-west step stored, %s', zones{k,1}), sprintf('%g arc-seconds on every row', 3600 / sitetwin.internal.tileColumns(latT)), ...
        sprintf('%g', unique(t.native_dlon_deg)' * 3600), isscalar(unique(t.native_dlon_deg)) && abs(t.native_dlon_deg(1) * sitetwin.internal.tileColumns(latT) - 1) < 1e-12); %#ok<AGROW>
end

plane = @(lat, lon) A * (lon - 10) + B * (lat - 49);
% a join between two zones: tiles N49 (3600 columns) and N50 (2400 columns), the box crosses 50 N and a tile edge
for L = [10 11], writeTile(cache, 49, L, plane);  writeTile(cache, 50, L, plane); end
t = sitetwin.terrain([49.99 10.99 50.01 11.01], BaseUrl=bad, CacheDir=cache, Verbose=false, MarginDeg=0.0005, RoadSearchM=1);
[LO, LA] = meshgrid(t.lon, t.lat);
err = max(abs(double(t.Z(:)) - plane(LA(:), LO(:))));
dz = diff(double(t.Z), 1, 2);  dzNorth = diff(double(t.Z), 1, 1);
rows(end+1) = mkrow('terrain join of two zones (49-50 N and 50-51 N): tilted plane', 'height difference below 0.01 m everywhere', sprintf('%.2g m', err), err < 0.01);
rows(end+1) = mkrow('terrain join of two zones: no step and no shifted column at the join', 'slope steps constant in both directions (0.02 m)', sprintf('%.2g m', max(abs(dz(:) - A*d)) + max(abs(dzNorth(:) + B*d))), max(abs(dz(:) - A*d)) + max(abs(dzNorth(:) + B*d)) < 0.02);
rows(end+1) = mkrow('terrain join of two zones: native step differs by row, joined grid regular', 'rows of 1 and 1.5 arc-seconds', sprintf('%g ', unique(t.native_dlon_deg)' * 3600), isequal(round(unique(t.native_dlon_deg)' * 3600 * 10), [10 15]) && all(abs(diff(t.lon) - d) < 1e-9));
rows(end+1) = mkrow('terrain join of two zones: four tiles used', '4', sprintf('%d', numel(t.tiles)), numel(t.tiles) == 4);

% the limit: beyond 86 degrees is refused with a clear message, before any download
rows(end+1) = expectError('terrain: area beyond 86 N', @() sitetwin.terrain([86.5 10 86.6 10.1], BaseUrl=bad, Verbose=false), 'sitetwin:terrain:highLatitude');
rows(end+1) = expectError('terrain: area beyond 86 S', @() sitetwin.terrain([-87 10 -86.9 10.1], BaseUrl=bad, Verbose=false), 'sitetwin:terrain:highLatitude');
rows(end+1) = expectError('terrain: box at 85.98 N whose margin crosses 86 N', @() sitetwin.terrain([85.95 10 85.98 10.1], BaseUrl=bad, Verbose=false, MarginDeg=0.05), 'sitetwin:terrain:highLatitude');

% a tile with a wrong number of columns for its zone is refused
writeTile(cache, 66, 30, @(lat, lon) lat * 0, 1200);
rows(end+1) = expectError('terrain: tile with the wrong number of columns for its zone', @() sitetwin.terrain([66.30 30.30 66.31 30.31], BaseUrl=bad, CacheDir=cache, Verbose=false, MarginDeg=0.0005, RoadSearchM=1), 'sitetwin:terrain:badTile');

% results below 50 degrees are unchanged: made-up 3600-column tiles; the grid equals the tile samples, and a fingerprint made with the code before this change
fun = @(lat, lon) 500 + 300 * sin(lon * 50) + 200 * cos(lat * 40);
writeTile(cache, 25, 45, fun);  writeTile(cache, 25, 46, fun);
t = lowFcn([25.5 45.995 25.51 46.005], BaseUrl=bad, CacheDir=cache, Verbose=false, MarginDeg=0.0005, RoadSearchM=1);
[LO, LA] = meshgrid(t.lon, t.lat);
direct = single(fun(LA, LO));
rows(end+1) = mkrow('terrain below 50 degrees: grid equals the tile samples (two tiles)', 'identical single values', sprintf('%.2g', max(abs(t.Z(:) - direct(:)))), isequal(t.Z, direct) || max(abs(t.Z(:) - direct(:))) == 0);
fp = md5(t.Z, t.lat, t.lon);
want = "c54cadd57fbbd98d029176fe1e9d9234";
if isa(lowFcn, 'function_handle') && func2str(lowFcn) ~= "sitetwin.terrain", fprintf('fingerprint of this version: %s\n', fp); end
rows(end+1) = mkrow('terrain below 50 degrees: fingerprint of Z, lat, lon equals the one made with the code before the change', char(want), char(fp), fp == want);
rows(end+1) = mkrow('terrain below 50 degrees: spacing_deg and the fields that existed before', 'spacing_deg = 1/3600, tiles = 2', sprintf('%g, %d', t.spacing_deg * 3600, numel(t.tiles)), abs(t.spacing_deg - d) < 1e-15 && numel(t.tiles) == 2 && all(t.native_dlon_deg == d));
end

function h = md5(varargin)
md = java.security.MessageDigest.getInstance('MD5');
for k = 1:numel(varargin)
    md.update(typecast(varargin{k}(:), 'uint8'));
end
h = string(lower(reshape(dec2hex(typecast(md.digest(), 'uint8'))', 1, [])));
end

function writeTile(folder, latT, lonT, fun, nCol)
% A made-up tile with the geometry of a Copernicus GLO-30 tile (postings). Height = fun(lat, lon) in metres.
if nargin < 5, nCol = sitetwin.internal.tileColumns(latT); end
f = fullfile(folder, sitetwin.internal.tileName(latT, lonT) + ".tif");
if isfile(f), return, end
d = 1/3600;  st = 1 / nCol;
lat = linspace(latT + 1, latT + d, 3600)';  lon = lonT + (0:nCol-1) * st;
[LO, LA] = meshgrid(lon, lat);
Z = single(fun(LA, LO));
R = georefpostings([latT + d, latT + 1], [lonT, lonT + 1 - st], size(Z), 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');   % MATLAB's names: first row at the north
R.GeographicCRS = geocrs(4326);
geotiffwrite(f, Z, R);
end

function cleanup(d)
if isfolder(d), rmdir(d, 's'); end
end

function r = expectError(name, fn, id)
try
    fn();
    r = mkrow(name, "error " + id, "no error", false);
catch err
    r = mkrow(name, "error " + id, err.identifier, strcmp(err.identifier, id));
end
end
