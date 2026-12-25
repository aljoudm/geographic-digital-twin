# Use my own image

**You need:** a georeferenced image of your site, for example an aerial orthophoto as GeoTIFF with a coordinate system, and the right to use it. **You get:** a 3D view with your picture on the terrain, with your credit printed on it.

```matlab
% needs: your own file (ortho.tif)
site = sitetwin.addImagery(site, File="ortho.tif", Attribution="Imagery: <your provider>", Licence="<licence>");
f = sitetwin.view3d(site);
```

`Attribution` is printed on every figure and in every viewer page: write it as the provider asks.

A file without a coordinate system, a file at the wrong place or a file that covers only part of the site is refused with a clear message.

For a site finer than 30 m give your own terrain too ([how to use my own terrain](own_terrain.md)). A complete example that runs without internet is the Live Script `toolbox/examples/ex06_own_terrain_and_picture.mlx`.

See `help sitetwin.addImagery`.
