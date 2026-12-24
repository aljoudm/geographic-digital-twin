function e = edgeDist(lat, lon, bb, lat0)
%EDGEDIST  Distance [m] from points to the nearest edge of the box bb = [S W N E] (0 for points outside).
%   Same flat local frame as the layers: 111195 m per degree of latitude, times cos(lat0) for longitude.
ky = 111195;  kx = ky * cosd(lat0);
e = min(min((lat - bb(1)) * ky, (bb(3) - lat) * ky), min((lon - bb(2)) * kx, (bb(4) - lon) * kx));
e = max(e, 0);
end
