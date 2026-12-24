function [latT, lonT] = tilesFor(aoi)
%TILESFOR  Integer south-west corners of the GLO-30 tiles that contain samples inside aoi [S W N E].
%   A tile with corner (T, L) holds samples at lat = T + k/3600 (k = 1..3600) and
%   lon = L + k/3600 (k = 0..3599): its top row lies on the next integer latitude, which is
%   why a box that ends exactly on an integer latitude does not need the tile above it.
%   latT is returned north to south, lonT west to east.
d = 1/3600;  tol = 1e-9;
latT = floor(aoi(3) - d + tol) : -1 : ceil(aoi(1) - tol) - 1;
lonT = ceil(aoi(2) - 3599 * d - tol) : floor(aoi(4) + tol);
end
