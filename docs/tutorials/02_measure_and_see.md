# Tutorial 2: measure and see

You will measure a line of your own over the ground, see what the step size does, and ask what can be seen from a point. It uses the artificial site, so you need no internet.

```matlab
site = sitetwin.demo();
```

## 1. A line of your own

A line is a list of `[latitude longitude]` rows.

```matlab
line = [-0.01 -0.01; 0 0; 0.01 0.012];
r = sitetwin.length3d(site, line);
fprintf("%.1f m on the map, %.1f m over the ground.\n", r.map_length_m, r.length3d_m);
plot(r.s_m, r.elev_m); xlabel("distance along the line [m]"); ylabel("height [m]");
```

The plot is the height profile of the line.

## 2. The step

The line is cut into pieces of `Step` metres. A smaller step follows the ground more closely, so the ground length cannot become shorter.

```matlab
for step = [40 20 10 5]
    fprintf("Step %2d m: %.2f m\n", step, sitetwin.length3d(site, line, Step=step).length3d_m);
end
```

On this smooth site all four numbers are 3311.80 m: the line is straight between its points and the ground is smooth between the grid cells. On rough ground a smaller step gives a longer line, never a shorter one. The terrain has cells of 15 m here (30 m in a real site), so relief smaller than a cell is not in it: the true length is at least the number you get.

## 3. What can be seen from a point?

```matlab
v = sitetwin.viewshed(site, [0 0], EyeHeightM=10, RangeM=1200);
fprintf("%.1f %% of the site is visible; %.1f %% is within range.\n", v.area_pct, v.area_in_range_pct);
```

You should see 42.4 % visible and 64.2 % within range. The difference of the two numbers is hidden by the terrain, not by distance. To see it:

```matlab
[~, site2] = sitetwin.viewshed(site, [0 0], EyeHeightM=10, RangeM=1200);
f = sitetwin.view3d(site2, Style="data", ColorBy="visible_count", Points=[0 0], PointLabels="observer");
```

## Exercises

1. Eye height 2 m, 10 m and 30 m, range 1200 m, from the centre. How does the visible share change?
2. What is the highest point of the line `[-0.01 -0.01; 0 0; 0.01 0.012]`, and how far along the line is it?

## Solutions

```matlab
% Exercise 1
for h = [2 10 30]
    v = sitetwin.viewshed(site, [0 0], EyeHeightM=h, RangeM=1200);
    fprintf("eye %2d m: %.1f %% visible\n", h, v.area_pct);
end
```

The visible shares are 25.7 %, 42.4 % and 63.6 % (of 64.2 % within range): a higher eye sees more, and never more than the area in range.

```matlab
% Exercise 2
r = sitetwin.length3d(site, [-0.01 -0.01; 0 0; 0.01 0.012]);
[h, k] = max(r.elev_m);
fprintf("highest point %.1f m, %.0f m along the line\n", h, r.s_m(k));
```

The highest point is 133.0 m, 3019 m along the line.

Previous: [Tutorial 1](01_first_site.md). Next: [Tutorial 3: compare two layouts](03_compare_layouts.md).
