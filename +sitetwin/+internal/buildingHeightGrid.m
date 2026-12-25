function G = buildingHeightGrid(fp, bbox, step, skip)
%BUILDINGHEIGHTGRID  Raster of building heights [m] (0 = no building) on a fine grid, from footprints.
%   G = buildingHeightGrid(fp, bbox, step)        fp: footprints (lat, lon, height_m), bbox [S W N E], step [m]
%   A cell has the height of the building whose footprint contains the cell centre (the tallest if several); the cell that
%   holds the middle of a footprint is also set, so that a building smaller than the step is not lost.
%   G: H (single), lat (column, north to south), lon (row), dlat, dlon, step.
%   skip: indices of footprints to leave out (default none).
if nargin < 4, skip = []; end
ky = 111195;  lat0 = mean(bbox([1 3]));  kx = ky * cosd(lat0);
maxCells = 3e7;
sz = ((bbox(3) - bbox(1)) * ky / step) * ((bbox(4) - bbox(2)) * kx / step);
if sz > maxCells, step = step * sqrt(sz / maxCells); end
dlat = step / ky;  dlon = step / kx;
lat = (bbox(3):-dlat:bbox(1))';  lon = bbox(2):dlon:bbox(4);
H = zeros(numel(lat), numel(lon), 'single');
for q = 1:numel(fp)
    if ismember(q, skip), continue, end
    la = fp(q).lat(:);  lo = fp(q).lon(:);
    r0 = max(1, floor((bbox(3) - max(la)) / dlat));  r1 = min(numel(lat), ceil((bbox(3) - min(la)) / dlat) + 1);
    c0 = max(1, floor((min(lo) - bbox(2)) / dlon));  c1 = min(numel(lon), ceil((max(lo) - bbox(2)) / dlon) + 1);
    if r1 < r0 || c1 < c0, continue, end
    [LO, LA] = meshgrid(lon(c0:c1), lat(r0:r1));
    m = inpolygon(LO, LA, lo, la);
    blk = H(r0:r1, c0:c1);
    blk(m) = max(blk(m), single(fp(q).height_m));
    H(r0:r1, c0:c1) = blk;
    rc = round((bbox(3) - mean(la)) / dlat) + 1;  cc = round((mean(lo) - bbox(2)) / dlon) + 1;
    if rc >= 1 && rc <= numel(lat) && cc >= 1 && cc <= numel(lon), H(rc, cc) = max(H(rc, cc), single(fp(q).height_m)); end
end
G = struct('H', H, 'lat', lat, 'lon', lon, 'dlat', dlat, 'dlon', dlon, 'step', step);
end
