function lon = targetLon(lonT, aoi)
%TARGETLON  Longitudes (row) of the 1 arc-second grid inside aoi [S W N E] that belong to the tiles with west edges lonT.
%   Same values as the columns of 3600-column tiles joined and cut to aoi, so that rows from different latitude zones line up.
d = 1/3600;
lon = [];
for j = 1:numel(lonT)
    lon = [lon, linspace(lonT(j), lonT(j) + 1 - d, 3600)]; %#ok<AGROW>
end
lon = lon(lon >= aoi(2) & lon <= aoi(4));
end
