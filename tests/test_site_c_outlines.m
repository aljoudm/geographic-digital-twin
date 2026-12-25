function rows = test_site_c_outlines()
%TEST_SITE_C_OUTLINES  Offline checks of the three drawn fence outlines of the fictional example site (examples/site_c).
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));
for k = 1:3
    b = sitetwin.boundary(Boundary=fullfile(root, 'examples', 'site_c', sprintf('outline_%d.csv', k)));
    ring = b.ring(1:end-1, :);  C = mean(ring);  ky = 111195;  kx = ky * cosd(C(1));
    V = [(ring(2:end,2) - C(2)) * kx, (ring(2:end,1) - C(1)) * ky];       % corners; row 1 of the file is the gate
    g = [(ring(1,2) - C(2)) * kx, (ring(1,1) - C(1)) * ky];
    n = size(V, 1);  W = V([2:n 1], :);  side = hypot(W(:,1) - V(:,1), W(:,2) - V(:,2));
    nm = sprintf('site C outline %d: ', k);
    rows(end+1) = mkrow(nm + "length 8 to 12 km", "8 <= L <= 12 km", sprintf('%.2f km', b.length_km), b.length_km >= 8 && b.length_km <= 12); %#ok<AGROW>
    ps = polyshape(V(:,1), V(:,2), 'Simplify', false);
    rows(end+1) = mkrow(nm + "no self-crossing", "simple polygon", sprintf('%d', issimplified(ps)), issimplified(ps)); %#ok<AGROW>
    cw = sum(V(:,1) .* W(:,2) - W(:,1) .* V(:,2)) < 0;  refl = 0;
    for i = 1:n
        a = V(i,:) - V(mod(i-2, n) + 1, :);  c2 = W(i,:) - V(i,:);  cr = a(1) * c2(2) - a(2) * c2(1);
        if (cw && cr > 0) || (~cw && cr < 0), refl = refl + 1; end
    end
    rows(end+1) = mkrow(nm + "at least one inward corner, clockwise", ">= 1 inward, clockwise", sprintf('%d inward, clockwise=%d', refl, cw), refl >= 1 && cw); %#ok<AGROW>
    rows(end+1) = mkrow(nm + "unequal sides", "longest / shortest >= 2", sprintf('%.1f', max(side) / min(side)), max(side) / min(side) >= 2); %#ok<AGROW>
    % the gate lies on a side (middle of it), not at a corner; coordinates have 4 decimals (about 10 m), so the gate can be a few metres off the side line
    d = zeros(n, 1);  for i = 1:n, e = W(i,:) - V(i,:);  tt = max(0, min(1, dot(g - V(i,:), e) / dot(e, e)));  d(i) = norm(g - (V(i,:) + tt * e)); end
    dc = min(hypot(V(:,1) - g(1), V(:,2) - g(2)));
    rows(end+1) = mkrow(nm + "gate lies on a side, away from corners", "within 10 m of a side (file resolution), >100 m from a corner", sprintf('%.1f m, %.0f m', min(d), dc), min(d) < 10 && dc > 100); %#ok<AGROW>
end
end
