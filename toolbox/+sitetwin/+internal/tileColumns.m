function n = tileColumns(latT)
%TILECOLUMNS  Number of columns of a Copernicus GLO-30 tile whose south-west corner is at latitude latT (integer degrees).
%   Every tile has 3600 rows of 1 arc-second. The columns are 1, 1.5, 2, 3, 5 and 10 arc-seconds wide in the latitude zones
%   0-50, 50-60, 60-70, 70-80, 80-85 and 85-90 degrees, which gives 3600, 2400, 1800, 1200, 720 and 360 columns. The zone of a tile is the
%   zone of its edge nearest to the equator (southern tiles: -(latT+1)).
%   Source: the data description of the Copernicus DEM on the public AWS bucket (readme.html of copernicus-dem-30m) and the headers of real tiles.
near = latT;
if latT < 0, near = -(latT + 1); end
edges = [50 60 70 80 85];
cols = [3600 2400 1800 1200 720 360];
n = cols(1 + sum(near >= edges));
end
