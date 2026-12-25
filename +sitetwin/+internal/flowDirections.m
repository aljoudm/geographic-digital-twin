function [tgt, dirCode] = flowDirections(Z, dx, dy)
%FLOWDIRECTIONS  D8 flow directions on a grid. tgt(i) = linear index of the cell that cell i drains to (0 = leaves the grid
%   or has nowhere to go). Depressions are filled first (imfill); flat ground drains towards cells that can drain.
%   Z must have no NaN. Rows run north to south or the other way; only the grid spacing dx, dy [m] matters.
[ny, nx] = size(Z);
Zf = imfill(Z);                                          % fill depressions that do not touch the border
off = [-1 -1; -1 0; -1 1; 0 -1; 0 1; 1 -1; 1 0; 1 1];   % [drow dcol]
dist = [hypot(dy, dx); dy; hypot(dy, dx); dx; dx; hypot(dy, dx); dy; hypot(dy, dx)];
best = zeros(ny, nx);  dirCode = zeros(ny, nx);
for k = 1:8
    nb = shiftGrid(Zf, off(k, 1), off(k, 2));
    s = (Zf - nb) / dist(k);
    s(isnan(nb)) = -Inf;
    better = s > best;
    best(better) = s(better);  dirCode(better) = k;
end
N = ny * nx;
[R, C] = ndgrid(1:ny, 1:nx);
tgt = zeros(N, 1);
has = dirCode(:) > 0;
tgt(has) = find(has) + off(dirCode(has), 1) + off(dirCode(has), 2) * ny;     % column-major linear index offset
% flat cells (no lower neighbour) that are not on the border walk towards cells that already drain (layer by layer)
border = R == 1 | R == ny | C == 1 | C == nx;
resolved = reshape(has, ny, nx) | border;                % border cells without a lower neighbour are outlets
for it = 1:N
    if all(resolved(:)), break, end
    res0 = double(resolved);  newly = false(ny, nx);
    for k = 1:8
        nbRes = shiftGrid(res0, off(k, 1), off(k, 2));  nbRes(isnan(nbRes)) = 0;
        nbZ = shiftGrid(Zf, off(k, 1), off(k, 2));
        cand = ~resolved & ~newly & nbRes == 1 & nbZ == Zf;
        idx = find(cand);
        tgt(idx) = idx + off(k, 1) + off(k, 2) * ny;
        newly(idx) = true;
    end
    if ~any(newly(:)), break, end
    resolved = resolved | newly;
end
end

function B = shiftGrid(A, dr, dc)
% B(i,j) = A(i+dr, j+dc), NaN outside the grid
[ny, nx] = size(A);
B = nan(ny, nx);
r1 = max(1, 1 - dr):min(ny, ny - dr);  c1 = max(1, 1 - dc):min(nx, nx - dc);
B(r1, c1) = A(r1 + dr, c1 + dc);
end
