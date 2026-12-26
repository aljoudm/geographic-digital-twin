# Numbers we may quote

Every number below comes from a script in this repository, was re-run on 25 December 2026, and is stored in a small text file in `numbers/`
(`numbers/make_numbers.m` re-runs all of them). Nothing was adjusted after the run. "Commit" is the commit of the code that made the number
(`1e859dc`); the result files were added by the commit that adds this file (see `git log -- NUMBERS.md`).

Run time was not measured for any number. All sites that are not Sudair are made-up or only used as terrain: the Notional Site is a
**fictional facility on real terrain** (Layout A = `outline_4.csv`, Layout B = `outline_5.csv`).

## 1. Notional Site, Layout A and Layout B

Script: `studies/site_c/ex_notional_layouts.m` (uses `studies/site_c/layout_contents.m`, `studies/virtual_survey/stream_crossings.m`).
Result files: `numbers/layouts_comparison.csv` (full precision), `studies/site_c/layouts_comparison.md` (the table below).
Data: Copernicus DEM GLO-30 (30 m); roads OpenStreetMap contributors (ODbL), Overpass answers of December 2026 (cached); imagery Sentinel-2 L2A scene 2026-12-23 (10 m);
land cover ESA WorldCover 2021 (10 m, about 77 % accurate overall). Streams are computed from the DEM, not observed.
Seen share: 8 invented observation points on a circle of 1500 m radius around the middle of the fence, bearings 0, 45, ... 315 degrees, eye 2 m, range 3 km, 30 m DEM,
line of sight every 15 m; the same rule for both layouts.

| Measure | Unit | Layout A | Layout B | Conditions |
|---|---|---|---|---|
| Map length of the fence | m | 7227 | 7450 | haversine along the polygon |
| Length over the ground | m | 7227 | 7452 | 30 m DEM, a lower bound (real relief is rougher) |
| Area inside | km2 | 3.44 | 3.26 | planar |
| Slope along the fence, mean | deg | 0.6 | 0.8 | 30 m DEM |
| Slope along the fence, 95th percentile | deg | 0.8 | 1.1 | 30 m DEM |
| Slope along the fence, maximum | deg | 1.0 | 7.6 | 30 m DEM; one steep spot on Layout B |
| Distance gate to nearest mapped road | m | 657 | 1826 | OSM roads can be incomplete |
| Distance fence to nearest mapped road, mean | m | 1394 | 2358 | same |
| Distance fence to nearest mapped road, maximum | m | 2477 | 3418 | same |
| Computed stream crossings of the fence | count | **4** | **8** | threshold 0.5 km2 upstream area; crossings less than **60 m** apart (two cells) count once, because a computed line zigzags over the boundary: the raw count for Layout B is 10 |
| Share of the fence SEEN from the 8 points | % | 83 | 84 | rule above |
| Share of the fence within 3 km of at least one point | % | 100 | 100 | a distance, not a visibility |
| Length of the access road to the public track | m | 658 | 1826 | ends on the first OSM track it meets |
| Land cover along the fence | | bare / sparse vegetation 100 % | bare / sparse vegetation 100 % | WorldCover 2021 |

The earlier outline 1 numbers (the old "second site") are replaced by Layout B (`comparison/RESULTS.md`).

## 2. Computed streams against OpenStreetMap waterways (Tuwaiq box)

Script: `studies/streams_vs_osm.m`. Result file: `numbers/streams_vs_osm.csv`.
Box: the terrain box of the Tuwaiq site (24.8631 to 25.0169 N, 45.9103 to 46.0697 E). Computed streams: `sitetwin.addStreams` with its default threshold (0.5 km2 upstream area, 30 m DEM),
169 lines, 323.2 km. OSM: all ways with a `waterway` tag in the box (272 ways, river and stream), 585.8 km, Overpass snapshot of 2026-12-25 14:11 UTC. Both sampled every 10 m, tolerance **100 m**.
The rule was written before the first run and nothing was tuned.

| Measure | Value | Null (computed lines shifted) |
|---|---|---|
| A: share of the computed length within 100 m of an OSM waterway | **84.9 %** (about 85 %) | 35.1 % (35 %) |
| B: share of the OSM waterway length within 100 m of a computed line | **46.3 %** (about 46 %) | 18.3 % (18 %) |

Null: **one** shift, 1 km east and 1 km north together (one diagonal shift, no averaging over shifts), of the computed lines only. It shows what chance gives for this density of lines.
**Weak result:** only 46 % of the OSM waterways are found by the computed lines. OSM is not complete in a desert (many dry valleys are not mapped), so neither number is a measure of truth.

## 3. Sudair: sitetwin against the original code

Scripts: `studies/ex_sudair_zones.m` and the comparison in `comparison/` (`comparison/analyse.m`, text output in `numbers/sudair_comparison.txt`, tables in `comparison/RESULTS.md`).
Boundary: `studies/sites/sudair.csv` (26 vertices, identical in both programs). Terrain: Copernicus DEM GLO-30 (587 x 652 cells, identical in both, largest height difference 0.0000 m).

| Measure | Unit | Original code | sitetwin | Note |
|---|---|---|---|---|
| Boundary length | km | **32.3044** (about 32.30) | 32.3044 | difference 0.0000 |
| Area | km2 | **29.0824** (about 29.08) | 29.0824 | difference 0.0000 |
| Zone cells (250 m squares) | count | **145** | **142** | see below |
| OSM ways used | count | 153 | 147 | different search box and server snapshots |

Why 145 and 142: the two programs lay the 250 m squares in a local frame with a different origin. The original driver uses the middle of the bounding box of the boundary,
`sitetwin.addZones` the mean of the vertices. Run with the vertex-mean origin on the same data the original code also gives **142** cells (per zone [66 46 30], sitetwin [66 46 30]),
0 cells with a different zone and a largest score difference of 2.5e-4. With its own default origin the original code gives 145 cells (per zone [66 47 32]). Neither count is a reference: they are two conventions.
**Limits:** the original code is smaller than the library: 205 code lines in 7 files against 1194 lines in 31 files (the driver the user writes: 39 lines against 30, or 8 without the helper).
The zone numbers carry no meaning.

## 4. Viewshed against MATLAB's `viewshed`

Test: `tests/check_viewshed_offline.m`, section 7 (made-up hilly terrain, 121 x 201 cells of 30 m, observer eye 6 m, range 4 km, target height 0, no internet). Result file: `numbers/viewshed_vs_matlab.csv`.
Needs the Mapping Toolbox.

| Case | Cells that agree |
|---|---|
| flat Earth | **98.74 %** (mine 30.1 % visible, MATLAB 30.5 %) |
| curved Earth, refraction 0.13 | **98.72 %** |

"About 99 %" is these values; the required minimum is 95 %. It is a synthetic terrain, not a real site.

## 5. Does it work anywhere? (65 places, 2 km circle)

Study: `studies/anywhere/` (rules, scripts, [RESULTS.md](studies/anywhere/RESULTS.md)). Result file: `numbers/anywhere.csv`. Needs the internet.

| Result | Places |
|---|---|
| correct site, all 10 checks passed | **58 of 65 (89 %, 95 % interval 79 to 95 %)** |
| stopped with a clear message | 7 (5 above 50 degrees latitude, 1 across the 180th meridian, 1 open sea) |
| failed | 0 |

Second run, after terrain above 50 degrees and sea tiles were added: **63 of 65 (96.9 %, interval 89 to 99 %)**, 2 stopped by design (180th meridian; open sea without `AllowOpenSea`), 0 failed; the 58 that worked before give the same numbers. 20 new places (10 on land above 50 degrees, 10 whose margin touches a missing sea tile): 20 of 20. Files: `numbers/anywhere_run2.csv`.

Among the 58 places that were built, every check passed (0 missing cells, map length within 1.6e-8 of the circle, exported coordinates within 5e-8 degrees). The places are not a random sample of the Earth.

## 6. Error of the free 30 m terrain against 1 m lidar (five places in the USA)

Study: `studies/terrain_error/` ([RESULTS.md](studies/terrain_error/RESULTS.md)). Result file: `numbers/terrain_error.csv`. Circle of 1 km radius, USGS 3DEP 1 m terrain.

| Place | Height error median / 95th (m) | Ground length of the 30 m terrain | Visible area, cells that agree |
|---|---|---|---|
| Iowa farmland | 0.15 / 0.6 | 0.06 % too short | 90 % |
| Hatteras (coast) | 1.2 / 7.8 | 0.05 % too long | 79 % |
| Mitchell (mountain) | 1.7 / 6.8 | 1.8 % too short | 96 % |
| Arches (desert) | 1.0 / 9.6 | 2.8 % too short | 93 % |
| Zion (canyon) | 15 / 119 | 18.6 % too short | 89 % |

The median offset between the two terrains (up to 6.5 m) was removed before the height errors. The visible share itself differed by a factor of 2.3 to 2.8 in two of the five places.

## Limits to quote with the numbers

- Terrain is 30 m (Copernicus DEM): cliffs are smoothed, fences and small relief are not seen; lengths over the ground are lower bounds (too short by up to 18.6 % in a canyon, section 6).
- Terrain above 50 degrees is resampled from 1.5 to 10 arc-second columns; it adds no detail (`numbers/high_latitude.csv`: largest height difference to rasterio 1.2e-4 m). Sea tiles are filled with 0 m and marked; nothing there is measured.
- Building heights, where used, are assumed (a warm colour marks them) unless OpenStreetMap has a height tag.
- Satellite and aerial pictures are stretched on steep walls by 1/cos(slope): 1.4 times at 45 degrees, 3.9 at 75, 11.5 at 85.
- Streams are computed, not observed; OSM waterways and roads are incomplete.
- The seen shares depend on the invented observation points and the one stated rule.
- The original code in the comparison is smaller than the library (lines above): the library does more.
