# Find what is visible from a point

**You need:** a site, the point as `[lat lon]`, the eye height above the ground and the range. No internet. **You get:** the visible share of the area and of the route, and a layer you can draw.

```matlab
v = sitetwin.viewshed(site, [0 0], EyeHeightM=10, RangeM=1200);
fprintf("%.1f %% visible, %.1f %% within range\n", v.area_pct, v.area_in_range_pct);
```

The terrain blocks the view; buildings do too, if you ask (`Buildings=true` after `addBuildings`). The curvature of the Earth is included. Several points are allowed: the union is reported. To draw it:

```matlab
[~, site2] = sitetwin.viewshed(site, [0 0], EyeHeightM=10, RangeM=1200);
f = sitetwin.view3d(site2, Style="data", ColorBy="visible_count");
```

A point outside the site is refused. The terrain has 30 m cells in a real site, so walls, fences and small relief are not in it: a place that is "visible" may be hidden by something the terrain does not hold.

See `help sitetwin.viewshed`.
