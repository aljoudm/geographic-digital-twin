function [sH, s3, z, nBad] = profile3d(terrain, values, ring, step)
%PROFILE3D  Distance along a polyline measured on the map (sH) and over the terrain surface (s3), at points at most step [m] apart.
%   [sH, s3, z, nBad] = profile3d(terrain, values, ring, step)
%   ring: N-by-2 [lat lon]; the polyline is cut into pieces of at most step metres (linear in lat/lon), the height at every
%   point is the bilinear sample of values (same grid as terrain.Z). sH is the haversine distance (sphere of radius
%   6371008.8 m, as in sitetwin.route), s3 adds the height change of every piece: hypot(piece, dz). Where a height is NaN
%   (point outside the grid) the piece is taken as flat and counted in nBad.
R = 6371008.8;
tl = double(terrain.lat(:));  tn = double(terrain.lon(:));
dlat = (tl(end) - tl(1)) / (numel(tl) - 1);  dlon = (tn(end) - tn(1)) / (numel(tn) - 1);
la = ring(1, 1);  lo = ring(1, 2);
for q = 1:size(ring, 1) - 1
    len = hav(ring(q, :), ring(q+1, :), R);
    n = max(1, ceil(len / step));
    t = (1:n)' / n;
    % the bilinear surface bends where the line crosses a grid line: those places are vertices too (length is exact there)
    fa = (ring(q, 1) - tl(1)) / dlat;  fb = (ring(q+1, 1) - tl(1)) / dlat;
    ka = (ring(q, 2) - tn(1)) / dlon;  kb = (ring(q+1, 2) - tn(1)) / dlon;
    t = [t; crossings(fa, fb); crossings(ka, kb)]; %#ok<AGROW>
    t = sort(t);  t = t([true; diff(t) > 1e-9]);                        % no two vertices at the same place
    la = [la; ring(q, 1) + (ring(q+1, 1) - ring(q, 1)) * t]; %#ok<AGROW>
    lo = [lo; ring(q, 2) + (ring(q+1, 2) - ring(q, 2)) * t]; %#ok<AGROW>
end
same = [false; abs(diff(la)) < 1e-12 & abs(diff(lo)) < 1e-12];            % a corner of the ring that is also a crossing
la(same) = [];  lo(same) = [];
z = sitetwin.internal.sampleGrid(terrain, values, la, lo);
dh = hav([la(1:end-1) lo(1:end-1)], [la(2:end) lo(2:end)], R);
dz = diff(z);
bad = isnan(dz);  dz(bad) = 0;
nBad = nnz(isnan(z));
sH = [0; cumsum(dh)];
s3 = [0; cumsum(hypot(dh, dz))];
end

function d = hav(a, b, R)
dlat = deg2rad(b(:,1) - a(:,1));  dlon = deg2rad(b(:,2) - a(:,2));
h = sin(dlat/2).^2 + cosd(a(:,1)) .* cosd(b(:,1)) .* sin(dlon/2).^2;
d = 2 * R * asin(min(1, sqrt(h)));
end

function t = crossings(fa, fb)
% parameters 0 < t < 1 where the fractional grid index passes an integer
t = zeros(0, 1);
if fa == fb, return, end
k = ceil(min(fa, fb) - 1e-9) : floor(max(fa, fb) + 1e-9);
t = (k(:) - fa) / (fb - fa);
t = t(t > 1e-9 & t < 1 - 1e-9);
end
