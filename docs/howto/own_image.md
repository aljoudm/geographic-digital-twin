# Use my own image

You need a georeferenced image (for example an aerial orthophoto as GeoTIFF with a coordinate system). Give the credit text: it is printed on every figure.

```matlab
site = sitetwin.addImagery(site, File="ortho.tif", Attribution="Imagery: <your provider>", Licence="<licence>");
f = sitetwin.view3d(site);
```

A file without a coordinate system, a file at the wrong place or a file that covers only part of the site is refused with a clear message. For a site finer than 30 m give your own terrain too: `sitetwin.terrain(b, TerrainFile="dem.tif")`. See `help sitetwin.addImagery` and `help sitetwin.terrain`.
