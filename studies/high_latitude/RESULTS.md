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

## Results below 50 degrees did not change

`identical_to_before.m` builds the terrain of the 58 places of Study 1 that were built (all below 50 degrees) with the code before the change and with the present code: in all 58 places all eleven fields that existed before are exactly equal (`isequal`), and the only new field is `native_dlon_deg`. A fixed fingerprint (MD5 of Z, lat and lon of a made-up two-tile site, made with the old code) is also part of `tests/check_terrain_highlat.m`.
