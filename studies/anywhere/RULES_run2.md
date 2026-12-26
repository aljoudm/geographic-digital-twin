# Study 1, second run: rules (written before the run)

The first run ([RULES.md](RULES.md), [RESULTS.md](RESULTS.md), `results_run1.csv`) stays as it is: 58 of 65 places correct, 7 stopped with a clear message, 0 failed. It is the first result.

Why a second run: after the first run two limits were removed from `sitetwin.terrain`: terrain above 50 degrees latitude (tiles with fewer columns are resampled, supported 86 S to 86 N) and tiles that are entirely sea (filled with 0 m, marked; an area that is entirely sea needs `AllowOpenSea=true`). The second run asks: do the 58 places give the same numbers, do the stopped places now work, and does it hold for new places?

## Part 1: the same 65 places again

`run_places("run2")` on `places.csv`, the same ten automatic checks, the same outcomes (success; "no data, clear message" = an error id that begins with `sitetwin:` and says what is not available; failure), default options. Expected stops that remain: the place near 180 degrees (antimeridian not supported) and the place in the open sea (`sitetwin:terrain:allSea`, by design). One extra row, `d10_open_sea_allowed`, runs the open-sea place with `AllowOpenSea=true`; it is reported separately and not counted in the 65.

Comparison with the first run: for each of the 58 places that were built, the numbers z_min, z_max, slope_median, slope_max, map_length, ground_length, viewshed_pct and road ways are compared with the first run; every difference is listed (a difference in road ways can come from OpenStreetMap having changed; it is reported, not hidden). The terrain itself must be exactly equal (shown separately in `studies/high_latitude`). Success rates with the 95 % Wilson interval for both runs side by side.

## Part 2: 20 new places, reported separately from the 65

Selection as in `RULES.md`: random draws with a fixed seed written here, military or security places rejected (an OpenStreetMap object with `military` or `landuse=military` within 3000 m; the number replaced is reported, no names), at least 5000 m from any place of the 65 and from each other, at most one `run_places` pass, the same ten checks.

- **hl01 to hl10: land above 50 degrees.** Uniform on the sphere in the two bands 50 to 75 degrees north and 56 to 50 degrees south (weights by area of the bands), on land of the continent in the order Asia, Europe, North America, Asia, Europe, North America, South America, Asia, Europe, North America (continents from Natural Earth 1:110m countries, land from Natural Earth 1:10m land). Seed 20261227 (`rng(20261227, 'twister')`).
- **sea01 to sea10: the margin touches a missing sea tile.** From the vertices of the Natural Earth 1:10m land polygons between 56 S and 75 N (not beyond 179 degrees of longitude) keep those whose circle of 2000 m plus the default margin of 0.05 degrees reaches a 1 by 1 degree tile that is in neither the GLO-30 nor the GLO-90 tile list while the tile of the point itself is in the GLO-30 list. A polygon with an area below 1000 km2 is a small island; the others are coasts. Draw 5 points from the island set and 5 from the coast set (seed 20261228). A place counts as correct if the build gives the land measured, the sea tiles filled and marked, and passes the ten checks; the share of filled cells is reported.

If a real error is found in the toolbox it is written down, corrected, a test is added, and all 65 + 20 places are run again; both the first and the final rates are reported. A stop with a clear message is not an error.
