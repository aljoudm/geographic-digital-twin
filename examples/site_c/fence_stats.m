function s = fence_stats(site)
%FENCE_STATS  Numbers for a fence outline made by make_outlines: row 1 of the boundary is the gate, the rest are corners.
%   Corners, shortest and longest side (between corners, the gate is not a corner), most inward corners, steepest slope
%   along the fence, no-self-crossing check, and the distance from the gate to the nearest road of the road layer.
ring = site.boundary.ring(1:end-1, :);   C = mean(ring);
ky = 111195;  kx = ky * cosd(C(1));
V = [(ring(2:end,2) - C(2)) * kx, (ring(2:end,1) - C(1)) * ky];     % corners, metres
n = size(V, 1);  W = V([2:n 1], :);  side = hypot(W(:,1) - V(:,1), W(:,2) - V(:,2));
cw = sum(V(:,1) .* W(:,2) - W(:,1) .* V(:,2)) < 0;
refl = 0;
for i = 1:n
    a = V(i,:) - V(mod(i-2, n) + 1, :);  b = W(i,:) - V(i,:);
    cr = a(1) * b(2) - a(2) * b(1);  if (cw && cr > 0) || (~cw && cr < 0), refl = refl + 1; end
end
T = site.route;
s = struct('corners', n, 'inward_corners', refl, 'shortest_side_m', min(side), 'longest_side_m', max(side), ...
    'max_slope_deg', max(T.slope_deg), 'slope_p95_deg', prctile(T.slope_deg, 95), 'share_above_25deg', mean(T.slope_deg > 25), ...
    'length_km', site.boundary.length_km, 'area_km2', site.boundary.area_km2, ...
    'self_crossing', ~issimplified(polyshape(V(:,1), V(:,2), 'Simplify', false)), ...
    'gate_road_dist_m', T.road_dist_m(1), 'min_elev_m', min(T.elev_m), 'max_elev_m', max(T.elev_m));
end
