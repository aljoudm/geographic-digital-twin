# Build a place at sea

**You need:** a point in the sea, internet (for the tile lists), and, if you want depth, a GEBCO or ETOPO file that you download yourself. **You get:** a flat model at sea level with every cell marked as "not measured", and with the file the depth of the sea floor.

Copernicus GLO-30 has no tile where a 1 by 1 degree square is entirely sea. The toolbox checks the official tile lists (GLO-30 and the worldwide GLO-90): a tile that is missing in both contains no land, so it is filled with 0 m. A missing tile that is land (a few are not released in the public data) is never filled; the build stops with `sitetwin:terrain:noTile`.

- A site on land or coast that only touches a sea tile builds by itself, with the warning `sitetwin:terrain:seaFilled`.
- A site that is entirely sea stops with `sitetwin:terrain:allSea` unless you ask for it, so that nobody gets a flat model by mistake:

```matlab
% needs: internet
site = sitetwin.build(Center=[20.5 38.5], Radius=2000, TerrainOptions={"AllowOpenSea", true});
mean(site.terrain.filled(:))        % 1: every cell is filled, nothing is measured
site.layers.sea_filled.values;      % the same mask as a layer (1 = filled, 0 = measured)
```

Then add the depth from your file (no new way of use):

```matlab
% needs: your own file (ETOPO_2022_v1_15s_N30E030_surface.tif)
site = sitetwin.addBathymetry(site, File="ETOPO_2022_v1_15s_N30E030_surface.tif", Attribution="NOAA NCEI, ETOPO 2022 15 Arc-Second Global Relief Model");
f = sitetwin.view3d(site, Style="data", ColorBy="elevation_with_sea_m");
```

What the functions give on cells that are filled:

- `slope_deg` is 0 (a level surface); `sitetwin.viewshed` warns, because the visible area is the geometry of a flat surface on a round Earth; `sitetwin.addStreams` leaves the cells out.
- `sitetwin.length3d` follows the sea surface (the terrain height 0 m), so the length over the ground equals the map length. For the length along the sea floor, make a copy of the site with the sea floor as terrain: `s2 = site; s2.terrain.Z = single(site.layers.elevation_with_sea_m.values); sitetwin.length3d(s2, "route")`.
- Roads: none are found; the build says so with `sitetwin:layers:noRoads` and goes on.
- The 180th meridian is not supported: a site that crosses it stops with a clear message.

Limits: tides and waves are not modelled. The depth is only as fine as your file (hundreds of metres for the 15 arc-second files), and its datum is not the datum of the terrain. Nothing is measured in the filled cells.

See `help sitetwin.terrain` and `help sitetwin.addBathymetry`.
