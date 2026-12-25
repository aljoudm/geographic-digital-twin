# Tutorial 3: compare two layouts

Two outlines are drawn on the same ground. Which one is longer over the ground, and how much of it can be seen from a point? Both outlines use the same terrain and the same rules, so the numbers can be compared. You need no internet.

## 1. Two outlines

A helper function puts a new outline on a site and makes its route again.

```matlab
site = sitetwin.demo();
ringA = [-0.008 -0.010; -0.008 0.010; 0.008 0.010; 0.008 -0.010];
ringB = [-0.012 -0.004; -0.012 0.004; 0.012 0.004; 0.012 -0.004];
withBoundary = @(s, ring) setfield(setfield(s, "boundary", sitetwin.boundary(Boundary=ring)), "route", ...
    sitetwin.route(sitetwin.boundary(Boundary=ring), s.terrain, s.layers));
siteA = withBoundary(site, ringA);
siteB = withBoundary(site, ringB);
```

## 2. Measure both

```matlab
names = ["A" "B"];  sites = {siteA, siteB};
for k = 1:2
    s = sites{k};
    r = sitetwin.length3d(s);
    v = sitetwin.viewshed(s, [0 0], EyeHeightM=2, RangeM=1500);
    fprintf("Layout %s: %.2f km2, fence %.0f m on the map, %.0f m over the ground, %.1f %% visible from the centre.\n", ...
        names(k), s.boundary.area_km2, r.map_length_m, r.length3d_m, v.area_pct);
end
```

You should see layout A with 3.96 km2, 8006 m on the map, 8025 m over the ground and 44.7 % visible, and layout B with 2.37 km2, 7116 m, 7126 m and 24.6 %. Layout B is a long thin rectangle, layout A a nearly square one: B has the shorter fence but sees less of its area from the centre.

## 3. Show both with the same rules

```matlab
f = sitetwin.view3d(siteA, Title="Layout A");
f2 = sitetwin.view3d(siteB, Title="Layout B");
```

Give the credit of your data under every figure; the toolbox prints it for you.

## Exercises

1. Add a third layout C, a square of 0.006 degrees on each side, centred at the origin. How does it compare?
2. Which layout has the largest ratio of ground length to map length? Why can the ratio differ although the terrain is the same?

## Solutions

```matlab
% Exercise 1
ringC = [-0.003 -0.003; -0.003 0.003; 0.003 0.003; 0.003 -0.003];
siteC = withBoundary(site, ringC);
r = sitetwin.length3d(siteC);
v = sitetwin.viewshed(siteC, [0 0], EyeHeightM=2, RangeM=1500);
fprintf("Layout C: %.2f km2, %.0f m on the map, %.0f m over the ground, %.1f %% visible.\n", siteC.boundary.area_km2, r.map_length_m, r.length3d_m, v.area_pct);
```

```matlab
% Exercise 2
names3 = ["A" "B" "C"];  sites = {siteA, siteB, siteC};
for k = 1:3
    fprintf("%s: ratio %.5f\n", names3(k), sitetwin.length3d(sites{k}).ratio);
end
```

The ratios are 1.00231 (A), 1.00127 (B) and 1.00097 (C); C has 0.45 km2, 2669 m on the map, 2671 m over the ground and 59.7 % visible. The ratio depends on how steep the ground is under the line, not on the length. A line along a flat valley has a ratio near 1; a line over a hill has a larger one.

Previous: [Tutorial 2](02_measure_and_see.md).
