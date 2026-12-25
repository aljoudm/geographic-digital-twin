function rows = test_site_c_new_outlines()
%TEST_SITE_C_NEW_OUTLINES  Offline geometry checks of the new fence outlines 4 to 6 and their fictional contents (examples/site_c); old outlines 1 to 3 must still exist.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));  dir_ = fullfile(root, 'examples', 'site_c');
ok = all(arrayfun(@(k) isfile(fullfile(dir_, sprintf('outline_%d.csv', k))), 1:3));
rows(end+1) = mkrow("old outlines 1 to 3 kept", "3 files present", sprintf('%d', ok), ok);
for k = 4:6
    nm = sprintf('site C outline %d: ', k);
    b = sitetwin.boundary(Boundary=fullfile(dir_, sprintf('outline_%d.csv', k)));
    ring = b.ring(1:end-1, :);  C = mean(ring);  ky = 111195;  kx = ky * cosd(C(1));
    xy = @(la, lo) [(lo - C(2)) * kx, (la - C(1)) * ky];
    G = xy(ring(1,1), ring(1,2));  V = xy(ring(2:end,1), ring(2:end,2));  n = size(V, 1);  W = V([2:n 1], :);
    side = hypot(W(:,1) - V(:,1), W(:,2) - V(:,2));
    rows(end+1) = mkrow(nm + "length 6 to 10 km", "6 <= L <= 10 km", sprintf('%.2f km', b.length_km), b.length_km >= 6 && b.length_km <= 10); %#ok<AGROW>
    ps = polyshape(V(:,1), V(:,2), 'Simplify', false);
    rows(end+1) = mkrow(nm + "simple polygon, clockwise", "no crossing, clockwise", sprintf('%d', issimplified(ps)), issimplified(ps) && sum(V(:,1) .* W(:,2) - W(:,1) .* V(:,2)) < 0); %#ok<AGROW>
    rows(end+1) = mkrow(nm + "straight sides, clear corners, at most 8 corners", "4 <= corners <= 8, each side >= 400 m", sprintf('%d corners, shortest %.0f m', n, min(side)), n >= 4 && n <= 8 && min(side) >= 400); %#ok<AGROW>
    rows(end+1) = mkrow(nm + "unequal sides", "longest / shortest >= 1.5", sprintf('%.1f', max(side) / min(side)), max(side) / min(side) >= 1.5); %#ok<AGROW>
    d = zeros(n, 1);  for i = 1:n, e = W(i,:) - V(i,:);  tt = max(0, min(1, dot(G - V(i,:), e) / dot(e, e)));  d(i) = norm(G - (V(i,:) + tt * e)); end
    rows(end+1) = mkrow(nm + "gate on a side", "within 10 m of a side", sprintf('%.1f m', min(d)), min(d) < 10); %#ok<AGROW>
    T = readtable(fullfile(dir_, sprintf('outline_%d_contents.csv', k)), 'TextType', 'string');
    rows(end+1) = mkrow(nm + "contents: gate, access road, inner road, 5 blocks", "1 gate, 2+2 road points, 5 blocks x 4", sprintf('%d, %d, %d, %d', sum(T.kind == "gate"), sum(T.kind == "access_road"), sum(T.kind == "inner_road"), sum(T.kind == "block")), ...
        sum(T.kind == "gate") == 1 && sum(T.kind == "access_road") == 2 && sum(T.kind == "inner_road") == 2 && sum(T.kind == "block") == 20); %#ok<AGROW>
    B = T(T.kind == "block", :);  P = xy(B.lat, B.lon);
    inside = all(inpolygon(P(:,1), P(:,2), [V(:,1); V(1,1)], [V(:,2); V(1,2)]) | false(size(P,1),1));
    ir = T(T.kind == "inner_road", :);  Q = xy(ir.lat, ir.lon);
    ok2 = inside && inpolygon(Q(2,1), Q(2,2), V(:,1), V(:,2));
    rows(end+1) = mkrow(nm + "blocks and inner road inside the fence", "all inside", sprintf('%d', ok2), ok2); %#ok<AGROW>
    ar = T(T.kind == "access_road", :);  A = xy(ar.lat, ar.lon);
    rows(end+1) = mkrow(nm + "access road starts at the gate and lies outside the fence", "start within 1 m of the gate, end outside", sprintf('%.1f m', norm(A(1,:) - G)), norm(A(1,:) - G) < 1 && ~inpolygon(A(2,1), A(2,2), V(:,1), V(:,2))); %#ok<AGROW>
end
% access road rule: it ends on the first public road it meets (layout_contents.m)
addpath(dir_);
xy0 = @(la, lo) [lo * 111195, la * 111195];
CT = table(["access_road"; "access_road"], ["a"; "a"], [1; 2], [0; 0], [0; 0.04], 'VariableNames', {'kind', 'name', 'seq', 'lat', 'lon'});
CT = [CT; table("inner_road", "i", 1, 0, 0, 'VariableNames', {'kind', 'name', 'seq', 'lat', 'lon'}); table("inner_road", "i", 2, 0, 0.001, 'VariableNames', {'kind', 'name', 'seq', 'lat', 'lon'})];
st = struct('roads', struct('ways', struct('id', 7, 'lat', [-0.01; 0.01], 'lon', [0.01; 0.01])));
c1 = layout_contents(st, CT, xy0);  c2 = layout_contents(struct('roads', struct('ways', struct('id', {}, 'lat', {}, 'lon', {}))), CT, xy0);
rows(end+1) = mkrow("access road ends on the first public road it meets", "ends at 0.01 deg east (1112 m), trimmed", sprintf('%.0f m, trimmed %d', c1.access(2,1), c1.access_trimmed), abs(c1.access(2,1) - 1111.95) < 1 && c1.access_trimmed);
rows(end+1) = mkrow("access road without a road in the way keeps its end", "4448 m, not trimmed", sprintf('%.0f m, trimmed %d', c2.access(2,1), c2.access_trimmed), abs(c2.access(2,1) - 4447.8) < 1 && ~c2.access_trimmed);
end
