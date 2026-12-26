function mkTile(folder, latT, lonT, fun, nCol)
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

