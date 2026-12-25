function v = sampleGrid(terrain, values, lat, lon)
%SAMPLEGRID  Bilinear values of a grid (same grid as terrain.Z) at points lat, lon. NaN outside the grid.
%   v is a column vector with one value per point.
F = griddedInterpolant({flipud(terrain.lat(:)), terrain.lon(:)}, flipud(double(values)), 'linear', 'none');
v = F(lat(:), lon(:));
end
