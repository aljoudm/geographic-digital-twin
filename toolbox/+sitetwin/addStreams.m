function site = addStreams(site, opts)
%ADDSTREAMS  Drainage lines COMPUTED from the terrain grid (not observed): where the water would run if it ran over the DEM.
%
%   Syntax:
%   site = sitetwin.addStreams(site)                        channels draining at least 0.5 km2
%   site = sitetwin.addStreams(site, Threshold=0.1)         Threshold: upstream area [km2] from which a cell is a channel
%
%   Description:
%   Method (D8): depressions of the DEM are filled (imfill), every cell sends its water to the lowest of its 8 neighbours
%   (steepest descent; flat ground is resolved by walking towards the cells that can drain), and the upstream area of
%   every cell is the number of cells that drain through it times the cell area (flat local frame of sitetwin.layers).
%   Cells at or above Threshold are channels; they are joined into lines from every source down to a junction or the
%   edge of the grid.
%
%   Output: site.streams with fields
%     lines             struct array: lat, lon (column vectors), up_km2 (upstream area at every vertex)
%     threshold_km2, cell_km2, nChannelCells, length_km (sum of the channel pieces)
%     computed (true), note (text to print wherever the lines are shown), method
%   and a layer site.layers.upstream_area_km2 (origin "computed") on the terrain grid.
%
%   LIMITS, stated honestly:
%    - These lines are computed from a 30 m surface model. They are NOT a survey of where water flows. A wadi that
%      is wider or narrower than the grid, embankments, culverts, buildings and trees in the DEM, and the 1 to 2 m
%      noise of the DEM all change them.
%    - On flat ground (plains) the direction of the lines depends on small DEM errors and on the flat-area rule; do not
%      trust the lines there.
%    - Water that comes from outside the grid is not counted: upstream areas near the edge are too small (the
%      grid edge cuts the catchments). Small catchments next to the edge may be missing.
%    - Nothing is known about whether the channel holds water.
%
%   Inputs:
%     site  site structure.
%     Threshold  square kilometres, default 0.5: upstream area above which a cell is a channel.
%
%   Outputs:
%     site  the site with site.streams (lines, threshold_km2, cell_km2, nChannelCells, length_km, computed, method, note) and the layer upstream_area_km2 [km2].
%
%   Example:
%       site = sitetwin.addStreams(site);
%       disp(site.streams.nChannelCells)
%
%   Limits:
%     Cells filled with sea level (terrain tiles that are entirely sea) are left out: upstream_area_km2 is NaN there and a warning is given. Streams are computed from the 30 m terrain, not observed. Small and man-made channels can be missing or wrong. The threshold is not tuned to any place.
%
%   See also: sitetwin.addLandcover, sitetwin.view3d, sitetwin.layers
arguments
    site (1,1) struct
    opts.Threshold (1,1) double {mustBePositive} = 0.5
end
t = site.terrain;
Z = double(t.Z);  lat = t.lat(:);  lon = t.lon(:)';
[ny, nx] = size(Z);
if ny < 3 || nx < 3, error('sitetwin:addStreams:input', 'The terrain grid is too small (%dx%d).', ny, nx); end
Z(~isfinite(Z)) = min(Z(isfinite(Z))) - 1;               % missing cells act as the lowest ground
ky = 111195;  lat0 = mean(lat([1 end]));  kx = ky * cosd(lat0);
dy = abs(lat(1) - lat(end)) / (ny - 1) * ky;  dx = abs(lon(end) - lon(1)) / (nx - 1) * kx;
cellKm2 = dx * dy / 1e6;

[tgt, ~] = sitetwin.internal.flowDirections(Z, dx, dy);
acc = sitetwin.internal.flowAccumulation(tgt);          % cells
upKm2 = reshape(acc, ny, nx) * cellKm2;

seaCells = isfield(t, 'filled') && any(t.filled(:));
if seaCells
    upKm2(t.filled) = NaN;          % cells filled with sea level are a flat surface: flow there means nothing
    warning('sitetwin:addStreams:seaFilled', '%.1f %% of the cells are filled sea level (not measured). Flow on them is meaningless: upstream_area_km2 is NaN there and no stream is drawn on them.', 100 * mean(t.filled(:)));
end
ch = upKm2 >= opts.Threshold;
lines = traceLines(tgt, ch, upKm2, lat, lon, ny, nx);
L = 0;
for k = 1:numel(lines)
    L = L + sum(hypot(diff(lines(k).lat) * ky, diff(lines(k).lon) * kx));
end
S.lines = lines;
S.threshold_km2 = opts.Threshold;
S.cell_km2 = cellKm2;
S.nChannelCells = nnz(ch);
S.length_km = L / 1e3;
S.computed = true;
S.method = "D8 steepest descent on the DEM after filling depressions (imfill); upstream area = drained cells x cell area";
S.note = "Streams: COMPUTED from the 30 m DEM (not observed); unreliable on flat ground and near the grid edge.";
if seaCells, S.note = S.note + " Cells filled with sea level are left out."; end
site.streams = S;
site.layers.upstream_area_km2 = struct('name', "upstream_area_km2", 'unit', "km2", 'values', upKm2, 'origin', "computed", ...
    'description', "Upstream area of every cell from D8 flow directions on the DEM (computed, not observed). Catchments cut by the grid edge are too small near the edge.");
site = sitetwin.internal.recordStep(site, "addStreams", opts);
end

function lines = traceLines(tgt, ch, upKm2, lat, lon, ny, nx)
% join channel cells into lines: start at every channel cell that has no channel cell draining into it
N = ny * nx;
isCh = ch(:);
hasTgt = tgt > 0;
down = zeros(N, 1);
ok = isCh & hasTgt;  ok(ok) = isCh(tgt(ok));
down(ok) = tgt(ok);
inflow = accumarray(down(down > 0), 1, [N 1]);
src = find(isCh & inflow == 0);
visited = false(N, 1);
lines = struct('lat', {}, 'lon', {}, 'up_km2', {});
for s = src'
    path = s;  c = s;
    while down(c) > 0
        c = down(c);  path(end+1, 1) = c; %#ok<AGROW>
        if visited(c), break, end
    end
    visited(path) = true;
    [r, cc] = ind2sub([ny nx], path);
    lines(end+1) = struct('lat', lat(r), 'lon', lon(cc)', 'up_km2', upKm2(path)); %#ok<AGROW>
end
% channel cells left over (a closed loop cannot exist: every path ends), but a lone channel cell with no
% channel neighbour downstream is still a one-vertex source handled above.
end
