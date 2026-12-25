%MAKE_OUTLINES_V2  Three NEW fence outlines (4, 5, 6) for "Notional Site C" (a fictional facility on real terrain), with fictional contents.
%   The first three outlines (outline_1..3.csv, make_outlines.m) are kept unchanged. These three stand on the plain, with a mountain
%   behind them as a natural back side: the fence may reach the foot of the slope but does not go round a hill. Straight sides, clear
%   corners, unequal sides, 6 to 10 km. Vertex lists are in km east (x) and north (y) of the centre point, drawn by hand on the slope map
%   and checked by ex_site_c_new_outlines.m (slope along the fence, nothing steep inside, a mountain behind).
%   Contents (all invented, nothing copied from any real facility): one main gate in the middle of the side nearest to a track, an access
%   road in a straight line from the gate to the nearest track point, one inner road from the gate straight into the facility, and five plain
%   rectangular building blocks beside the inner road. Written to outline_<k>.csv (lat, lon; row 1 = gate, then the corners clockwise)
%   and outline_<k>_contents.csv (kind, name, seq, lat, lon). 4 decimals (about 10 m).
%   Terrain/roads for the nearest-track search: Copernicus DEM GLO-30 not needed here; roads: OpenStreetMap contributors, ODbL.
C = [21.373 43.554];
outDir = fileparts(mfilename('fullpath'));
O = {[-3.6 0.9; -3.4 2.95; -1.9 2.95; -1.7 1.6; -2.3 0.8]
     [-2.2 0.4; -2.15 2.8; -0.8 2.7; -0.6 2.2; -0.9 1.3; -1.0 0.3]
     [-0.1 -1.0; 2.3 -1.15; 2.6 -2.05; 1.7 -2.35; -0.1 -2.1]};
args = {};  if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
wide = sitetwin.build('Center', C, 'Radius', 6500, 'RoadClasses', "all", 'Verbose', false, args{:});
ky = 111195;  kx = ky * cosd(C(1));
road = [];  for w = wide.roads.ways(:)', road = [road; (w.lon(:) - C(2)) * kx / 1000, (w.lat(:) - C(1)) * ky / 1000]; end %#ok<AGROW>
sizes = [120 70; 90 90; 160 60; 100 70; 140 80] / 1000;            % block length x width, km
names = ["block A" "block B" "block C" "block D" "block E"];
ll = @(P) [round(C(1) + P(:,2) * 1000 / ky, 4), round(C(2) + P(:,1) * 1000 / kx, 4)];
for k = 1:numel(O)
    V = O{k};  if sum(V(:,1) .* V([2:end 1],2) - V([2:end 1],1) .* V(:,2)) > 0, V = flipud(V); end     % clockwise
    P = [V; V(1,:)];  m = (P(1:end-1,:) + P(2:end,:)) / 2;
    dm = arrayfun(@(i) min(hypot(road(:,1) - m(i,1), road(:,2) - m(i,2))), 1:size(m,1));
    [~, i] = min(dm);
    g = m(i,:);  R = [g; V(i+1:end,:); V(1:i,:)];
    T = table(ll(R), 'VariableNames', {'p'});  T = table(T.p(:,1), T.p(:,2), 'VariableNames', {'lat', 'lon'});
    writetable(T, fullfile(outDir, sprintf('outline_%d.csv', k + 3)));
    % access road: straight from the gate to the nearest track point
    [dmin, j] = min(hypot(road(:,1) - g(1), road(:,2) - g(2)));  tp = road(j,:);
    % inner road: from the gate along the inward normal of the gate side, 85 % of the way to the far fence
    e = P(i+1,:) - P(i,:);  e = e / norm(e);  nrm = [e(2) -e(1)];                  % clockwise polygon: the right-hand normal points inward
    if ~inpolygon(g(1) + 0.05 * nrm(1), g(2) + 0.05 * nrm(2), V(:,1), V(:,2)), nrm = -nrm; end
    len = 0;  while inpolygon(g(1) + (len + 0.02) * nrm(1), g(2) + (len + 0.02) * nrm(2), V(:,1), V(:,2)), len = len + 0.02; end
    ie = g + 0.85 * len * nrm;
    rows = {'gate', 'main gate', 1, g; 'access_road', 'access road', 1, g; 'access_road', 'access road', 2, tp; 'inner_road', 'inner road', 1, g; 'inner_road', 'inner road', 2, ie};
    rowsOut = cell(0, 4);
    for r = 1:size(rows, 1), rowsOut(end+1, :) = [rows(r, 1:3), {ll(rows{r, 4})}]; end %#ok<SAGROW>
    % blocks beside the inner road
    pos = [0.22 0.40 0.58 0.74 0.88] * 0.85 * len;  side = [1 -1 1 -1 1];  ok = true;
    for b = 1:5
        c = g + pos(b) * nrm + side(b) * (0.08 + sizes(b,2) / 2) * [-nrm(2) nrm(1)];
        u = nrm * sizes(b,1) / 2;  v = [-nrm(2) nrm(1)] * sizes(b,2) / 2;
        Q = [c - u - v; c - u + v; c + u + v; c + u - v];
        if ~all(inpolygon(Q(:,1), Q(:,2), V(:,1), V(:,2))), ok = false; end
        for q = 1:4, rowsOut(end+1, :) = {'block', char(names(b)), q, ll(Q(q,:))}; end %#ok<SAGROW>
    end
    CT = table(string(rowsOut(:,1)), string(rowsOut(:,2)), cell2mat(rowsOut(:,3)), cellfun(@(x) x(1), rowsOut(:,4)), cellfun(@(x) x(2), rowsOut(:,4)), 'VariableNames', {'kind', 'name', 'seq', 'lat', 'lon'});
    writetable(CT, fullfile(outDir, sprintf('outline_%d_contents.csv', k + 3)));
    fprintf('outline %d: gate on side %d, nearest track %.0f m from the gate, inner road %.0f m, all blocks inside the fence: %d\n', k + 3, i, dmin * 1000, 0.85 * len * 1000, ok);
end
