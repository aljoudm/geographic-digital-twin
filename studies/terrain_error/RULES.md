# Study 2: how large is the error of the free 30 m terrain? Rules (written before the first run)

**Question.** How much do the results of the toolbox change between the free 30 m terrain (Copernicus DEM GLO-30) and 1 m lidar terrain (USGS 3D Elevation Program, 3DEP)?

## Places (5, USA, natural places, no military or security site)

Each place is a circle of 1000 m radius. The first name in a row is used; the alternative is used only if the first has no 1 m data (more than 2 % of the cells of the 1 m box are no-data) and then the replacement is reported.

| # | Kind | Centre (lat, lon) | Alternative |
|---|---|---|---|
| 1 | mountain, forest (Mount Mitchell, North Carolina) | 35.7649, -82.2652 | none |
| 2 | desert (Arches National Park, Utah) | 38.7436, -109.4993 | Joshua Tree, California: 33.9000, -115.8000 |
| 3 | rolling farmland (Iowa) | 41.9500, -93.7500 | Nebraska: 40.9000, -96.7000 |
| 4 | coast (Cape Hatteras, North Carolina) | 35.2508, -75.5288 | Point Reyes, California: 38.0000, -122.9700 |
| 5 | canyon with steep walls (Zion, Utah) | 37.2692, -112.9475 | El Capitan, California: 37.7340, -119.6377 |

## Data

- 1 m terrain: the USGS 3DEP elevation image service (`elevation.nationalmap.gov`, public, no key), asked for the box of the circle plus 0.004 degrees on each side, at 1 m north-south (the service keeps square pixels in degrees; east-west pixels are 15 to 25 % finer), as float32. Files go to `C:\data\terrain_error`, outside the repository. The total download of the study stays below 10 GB (it is expected to be below 0.3 GB). US Government data, public domain; credit "USGS 3D Elevation Program (3DEP)".
- 30 m terrain: the toolbox default (Copernicus DEM GLO-30, 30 m, surface model).
- Land cover: ESA WorldCover 2021 (10 m) through `sitetwin.addLandcover` on the 30 m site.

## Method

Two sites per place, the same boundary (`Center`, `Radius=1000`), `Roads=false`, the same route step (20 m), built with the same functions. The 1 m site uses `TerrainOptions={'TerrainFile', file}`; the 30 m site the default. The five fixed points are the centre and the points 500 m north, east, south and west of it.

**Height reference.** 3DEP heights are bare earth above the NAVD88 datum; Copernicus heights are a surface model above the EGM2008 geoid. The two differ by a roughly constant offset. For each place the median of (30 m height minus 1 m height) over the 1 m points of the circle is computed and reported as `offset_m` and removed before any height error is stated.

**Measures** (each with its definition):

1. Height error: the 30 m terrain is interpolated bilinearly at every 1 m cell centre inside the circle; error = 30 m height minus 1 m height minus `offset_m`. Report the median and the 95th percentile of the absolute error, and the share of cells with absolute error above 5 m. All cells, and separately by land cover (below).
2. Slope along the route: `slope_deg` of each site at the same route points; report the mean of each, the median and 95th percentile of the absolute difference, per place and by land cover at the route points.
3. Length over the ground of the boundary (`length3d`) with `Step` 1, 5, 10 and 30 m for each terrain; report the length, and the ratio length over the ground to map length, and the difference between the terrains.
4. Visible area: `viewshed` from the five fixed points, eye 2 m, range 1000 m, on each site with its own grid. Both results are compared at the 30 m cells: the 1 m result is read at the nearest 1 m cell of every 30 m cell centre inside the circle. Report the share of those cells on which the two agree (visible in both or hidden in both), the visible share of each, and the same by land cover. If the 1 m viewshed needs more than 4 GB of memory or more than one hour in a place, the 1 m terrain is averaged to 3 m cells for the viewshed only, and this is stated in the results.
5. Land cover separation: WorldCover class 10 (tree cover) is "forest"; class 50 (built-up) and 80 (water) are left out of the two groups and counted; all other classes are "open ground". The class of a 1 m cell or a route point is the class of the nearest 30 m cell of the layer `landcover_class` of the 30 m site.

## What is concluded

For each measure the numbers by place and, for open ground against forest, pooled over the five places. Then the plain conclusion for a user: for which questions 30 m is enough and when better terrain is needed, with the numbers that show it. Nothing is tuned after the first run; a failed download or a failed step is logged in `RESULTS.md`.

## Not claimed

Five places are not the world. The 1 m bare-earth terrain is not "the truth": it is lidar of a given year, resampled by the service; the free terrain is a surface model of another time.
