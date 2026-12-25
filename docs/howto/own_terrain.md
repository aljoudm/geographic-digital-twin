# Use my own terrain

**You need:** a height grid as a GeoTIFF in geographic coordinates (degrees), with north up, that covers the site and a small margin. **You get:** a site built on your terrain, with no terrain download.

```matlab
% needs: your own file (dem.tif)
site = sitetwin.build(Center=[24.94 45.99], Radius=1000, ...
    TerrainOptions={'TerrainFile', "dem.tif", 'TerrainAttribution', "Terrain: <your provider>"});
```

The grid of your file becomes the grid of the site, so a finer file gives finer slopes. The credit text is printed on every figure. A file that does not cover the site, or has no coordinate system, is refused with a message.

Without the internet also give roads from a saved answer, or none: `RoadsFile="roads.json"`, or build with `Roads=false` ([how to build faster](build_faster.md)).

See `help sitetwin.terrain` and the Live Script `toolbox/examples/ex06_own_terrain_and_picture.mlx`, which runs without internet.
