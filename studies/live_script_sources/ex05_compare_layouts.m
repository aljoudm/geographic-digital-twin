%[text] # Compare two layouts
%[text] Question: two outlines are drawn on the same ground. Which one is longer over the ground, and how much of each can be seen from a point?
site = sitetwin.demo();
ringA = [-0.008 -0.010; -0.008 0.010; 0.008 0.010; 0.008 -0.010];
ringB = [-0.012 -0.004; -0.012 0.004; 0.012 0.004; 0.012 -0.004];
siteA = withBoundary(site, ringA);
siteB = withBoundary(site, ringB);
names = ["A" "B"];
for k = 1:2
    s = {siteA, siteB}; s = s{k};
    r = sitetwin.length3d(s);
    v = sitetwin.viewshed(s, [0 0], EyeHeightM=2, RangeM=1500);
    fprintf("Layout %s: area %.2f km2, fence %.0f m on the map, %.0f m over the ground, %.1f %% visible from the centre.\n", names(k), s.boundary.area_km2, r.map_length_m, r.length3d_m, v.area_pct);
end
%[text] Both layouts use the same terrain and the same rules, so the numbers can be compared. Give the credit of your data under every figure.
%%
function s = withBoundary(site, ring)
s = site;
s.boundary = sitetwin.boundary(Boundary=ring);
s.route = sitetwin.route(s.boundary, s.terrain, s.layers);
end
