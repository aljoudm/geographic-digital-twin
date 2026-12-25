# route.csv of "Notional Site C" (fictional facility on real terrain): what a reader needs

Written by `ex_site_c.m` (`figures/siteC_outline<k>_route.csv`). Nothing here connects two libraries: this is only the file format.

- **Line 1** is a comment that starts with `#`. Skip it: `readtable(f, 'CommentStyle', '#')` in MATLAB, `pandas.read_csv(f, comment='#')` in Python.
- **Line 2** has the column names, then one row every 20 m (the last step is a little shorter). Decimal point, comma separator, UTF-8.

| column | unit | meaning |
|---|---|---|
| `s_m` | m | distance along the line from the start; haversine on a sphere of radius 6371008.8 m; the last value is the boundary length |
| `lat` | deg | latitude, WGS84, north positive |
| `lon` | deg | longitude, WGS84, east positive |
| `elev_m` | m | Copernicus DEM GLO-30 surface height above the EGM2008 geoid, bilinear at the point |
| `slope_deg` | deg | slope of the DEM grid at the point (central differences over the 30 m grid, so short steep faces are smoothed) |
| `road_dist_m` | m | distance to the nearest OpenStreetMap road (all classes) |
| `road_dist_upper_bound` | 0 or 1 | 1 where `road_dist_m` is only an upper bound (a closer road may lie outside the searched area) |
| `s3d_m` | m | distance along the line measured over the terrain surface (30 m DEM; `s_m` plus the height changes, never smaller than `s_m`). New column, last; the columns above did not change. `s_m` is still the map distance. |

- **Start point:** row 1 (`s_m = 0`) is the main gate, in the middle of the side nearest to the road. It is not a corner.
- **Direction:** clockwise seen from above (north up). The line is closed: the last row has the same position as the first row.
- The `lat` and `lon` of the corners are in `outline_<k>.csv` (row 1 is the gate, then the corners clockwise).
- The numbers describe terrain and a hand-drawn outline only. Nothing is built; no real facility is copied.
