# Add my own data layer

**You need:** values that belong to places: a GeoTIFF grid, a grid you made in MATLAB, or a CSV file of points with the columns `lat`, `lon` and `value`. **You get:** a layer in `site.layers` with a name and a unit, which the 3D view, the route and the other functions use like the built-in layers. You do not change any code of the toolbox.

```matlab
t = site.terrain;
[LO, LA] = meshgrid(t.lon, t.lat);
dist = hypot(LA * 111195, LO * 111195);                       % distance from the centre of the demo site in metres
grid = struct("Z", single(dist), "lat", t.lat, "lon", t.lon);
site = sitetwin.addLayer(site, "centre_dist_m", Source=grid, Unit="m", Description="Distance from the centre");
disp(site.layers.centre_dist_m.unit)
f = sitetwin.view3d(site, Style="data", ColorBy="centre_dist_m");
```

Other sources:

- A GeoTIFF file (geographic coordinates): `Source="my_layer.tif"`.
- A CSV file of points: `Source="points.csv"`; each cell takes the value of the nearest point, or an interpolation with `Method="linear"`; cells farther than `MaxDistance` metres from every point stay NaN.

The name has letters, digits and underscores only. A name that exists is refused unless `Replace=true`. Values outside your data are NaN, never zero. A layer is a fact with a unit: it has no weight and no meaning attached. If you use it for a decision, the decision rule is yours.

To use your own data source for terrain, imagery or roads, see [own terrain](own_terrain.md), [own image](own_image.md) and the `RoadsFile` option of `sitetwin.build`.

See `help sitetwin.addLayer`.
