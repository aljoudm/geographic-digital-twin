function [X, Y, U] = stream_crossings(site, mergeM)
%STREAM_CROSSINGS  Places where the computed streams (site.streams) cross the boundary. X = longitude, Y = latitude, U = upstream area [km2].
%   A computed line often zigzags across the boundary (it follows 30 m cells), so several crossings less than mergeM metres apart (default 60 m, two cells)
%   are ONE crossing: the place with the largest upstream area is kept. Rule stated in the question scripts; counted this way everywhere.
if nargin < 2, mergeM = 60; end
ring = site.boundary.ring;  ky = 111195;  kx = ky * cosd(mean(ring(:, 1)));
X = [];  Y = [];  U = [];
for s = site.streams.lines(:)'
    [x, y, ii] = polyxpoly(s.lon(:), s.lat(:), ring(:, 2), ring(:, 1));
    u = s.up_km2(:);  X = [X; x(:)];  Y = [Y; y(:)];  U = [U; u(max(1, min(numel(u), ceil(ii(:, 1)))))]; %#ok<AGROW>
end
n = numel(X);  c = zeros(n, 1);  k = 0;
P = [X * kx, Y * ky];
for i = 1:n
    if c(i) > 0, continue, end
    k = k + 1;  c(i) = k;  st = i;
    while ~isempty(st)
        a = st(end);  st(end) = [];
        nb = find(c == 0 & hypot(P(:, 1) - P(a, 1), P(:, 2) - P(a, 2)) < mergeM);
        c(nb) = k;  st = [st; nb]; %#ok<AGROW>
    end
end
keep = zeros(k, 1);
for j = 1:k, m = find(c == j);  [~, b] = max(U(m));  keep(j) = m(b); end
X = X(keep);  Y = Y(keep);  U = U(keep);
end
