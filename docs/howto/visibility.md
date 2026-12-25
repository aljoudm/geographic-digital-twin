# Find what is visible from a point

```matlab
v = sitetwin.viewshed(site, [24.94 45.99], EyeHeightM=10, RangeM=3000);
disp(v)
```

The terrain blocks the view (and buildings, if you ask: `Buildings=true`). Several points are allowed: the union is reported. The curvature of the Earth is included. The terrain has 30 m cells, so small obstacles are not seen by the calculation. See `help sitetwin.viewshed`.
