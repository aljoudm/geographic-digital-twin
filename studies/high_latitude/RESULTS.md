# Terrain above 50 degrees: what was checked

Code: `sitetwin.terrain` (resamples the tiles of the zones 50 to 90 degrees onto the 1 arc-second grid). Documentation of the tile layout and its sources: `docs/reference/data_sources.md`.

## Tile sizes found (headers of real tiles, read with rasterio and MATLAB)

| Tile | Rows x columns | East-west step | Samples |
|---|---|---|---|
| N55 E010 | 3600 x 2400 | 1.5 arc-seconds | postings, first column on the west edge, first row on the north edge |
| N65 E020 | 3600 x 1800 | 2 |  same |
| N78 E015 | 3600 x 1200 | 3 | same |
| N82 W030, N83 W040 | 3600 x 720 | 5 | same |
| S55 W070 | 3600 x 2400 | 1.5 | same |
| S78 E164 | 3600 x 1200 | 3 | same |
| S81 E040 | 3600 x 720 | 5 | same |
| S86 E040, S90 E040 | 3600 x 360 | 10 | same |

The numbers agree with the zone table in the data description of the public AWS copy of the Copernicus DEM. No tile exists north of 84 degrees in the places tried (N85 and N86 tiles: not found), and the Copernicus tile list has no tile there.

## Independent reader

`export_grids.m` writes the grids made by `sitetwin.terrain` for five places; `compare_rasterio.py` reads the same tiles with rasterio (GDAL), interpolates along each row with numpy and compares every cell. Result (`numbers/high_latitude.csv`): the largest height difference is 1.2e-4 m (the rounding of single precision), in the 10 arc-second zone; the join between the 3600-column and the 2400-column zones differs by 1.0e-5 m.

## Other functions on real sites above 50 degrees

`check_other_functions.m`, four real sites (58, 59.5, 72 north and 52 south): `build`, `layers`, `length3d` (ratio 1.0001 to 1.0015), `viewshed`, `addStreams`, `addLandcover` (WorldCover covers these latitudes), `addImagery` with EOX and Sentinel-2, `view3d` and `viewer` ran without error. All use `cos(latitude)` for east-west metres and needed no change. The exports are checked in all 85 places of Study 1. Not an error: the EOX picture has about 1/cos(latitude) times more columns than the Sentinel-2 picture, because a pixel is the same size in degrees in both directions.

## Sea tiles, real cases

- Coast of Ecuador (tile S04 W082 is sea, the land next to it is measured): `sitetwin:terrain:seaFilled`, 31.5 % of the cells filled, the filled cells are exactly the sea tile and are 0 m, land heights -0.5 to 221 m.
- Open Red Sea (tile N20 E038 is sea) with the ETOPO 2022 15 arc-second file: the site is 100 % filled, the depth layer gives 696 to 1307 m on every cell, none missing. (No place name or facility is used; the places are points in the sea.)
- The 25 tiles that GLO-90 has and GLO-30 Public lacks (land) are never filled.

## Results below 50 degrees did not change

`identical_to_before.m` builds the terrain of the 58 places of Study 1 that were built (all below 50 degrees) with the code before the change and with the present code: in all 58 places all eleven fields that existed before are exactly equal (`isequal`), and the only new field is `native_dlon_deg`. A fixed fingerprint (MD5 of Z, lat and lon of a made-up two-tile site, made with the old code) is also part of `tests/check_terrain_highlat.m`.
