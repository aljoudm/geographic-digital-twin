function D = sudair_road_dist_grid(terrain, ways, clampOutside)
%SUDAIR_ROAD_DIST_GRID  Distance to the nearest road by the GRID method of the original Sudair code (examples only).
%   Road points (every 20 m) are put on the nearest grid cell, the distance is bwdist times the mean cell size.
%   Road points outside the grid are dropped (the original clamped them to the edge, which makes false roads there);
%   clampOutside=true reproduces the original on purpose (used only to compare with it).
if nargin < 3, clampOutside = false; end
ky = 111195;  lat = terrain.lat(:);  lon = terrain.lon(:)';  [nr, nc] = size(terrain.Z);
lat0 = mean(lat([1 end]));  kx = ky * cosd(lat0);
dLat = abs(lat(1) - lat(end)) / (nr - 1);  dLon = abs(lon(end) - lon(1)) / (nc - 1);
pxM = mean([dLon * kx, dLat * ky]);
bw = false(nr, nc);
for k = 1:numel(ways)
    la = ways(k).lat(:);  lo = ways(k).lon(:);
    s = [0; cumsum(hypot(diff(la) * ky, diff(lo) * kx))];
    if s(end) < 1, continue; end
    [su, iu] = unique(s);  q = (0:20:s(end))';
    pla = interp1(su, la(iu), q);  plo = interp1(su, lo(iu), q);
    r = round((lat(1) - pla) / dLat) + 1;  c = round((plo - lon(1)) / dLon) + 1;
    if clampOutside                       % the original code: road points outside the grid are put on its edge
        r = min(max(r, 1), nr);  c = min(max(c, 1), nc);
    end
    in = r >= 1 & r <= nr & c >= 1 & c <= nc;
    bw(sub2ind([nr nc], r(in), c(in))) = true;
end
D = bwdist(bw) * pxM;
end
