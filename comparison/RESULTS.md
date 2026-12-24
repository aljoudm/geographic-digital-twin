# Results: Sudair with the original code and with sitetwin

Measured 24-25 Dec 2026, one computer (Windows 11, MATLAB R2026a), rules in `RULES.md` (written before the measurements).
Original = `sasg26` at commit `0ea9dc0` (copied to a working folder; the clone was not written to). sitetwin = this repository.
Scripts: `driver_original.m`, `driver_sitetwin.m` (the code each side needs), `measure_all.m` (timing), `analyse.m` (numbers below),
`count_lines.m`. Raw times: `results/times.csv`.

## M1 Lines of code the user writes or edits (same outputs)

| | original | sitetwin |
|---|---|---|
| driver | 39 | 8 |
| helper file that must be copied (`examples/sudair_road_dist_grid.m`, needed for the same score) | 0 | 22 |
| **total** | **39** | **30** |

M1b, code of the libraries that the driver runs (not counted as zero):

| | original | sitetwin |
|---|---|---|
| files | 7 | 25 (24 of the library, 1 example helper) |
| code lines | 205 | 1038 (1016 of the library, 22 helper) |

The original's 39 lines include 21 lines adapted from `prepare_terrain_sudair.m` (the DEM part) and 3 lines for parameters (`zone_params` call,
`zone_k = 3`, and one line for the fields `lambda_*_range` and `Cov_CCTV` that `zone_classify` reads but `zone_params` does not set). Original: smaller library (205 against 1038 lines);
sitetwin: fewer lines to write (30 against 39). sitetwin runs more than the outputs asked for here (route, layers, roads class
filter, checks), and its 1038 lines are the size of everything it runs.

## M2 Files touched

| | original | sitetwin |
|---|---|---|
| files the user creates or edits | 1 | 2 |

Original is smaller by 1.

## M3 Manual steps and hard-coded site values

M3a, Sudair itself: original 1 (copy the DEM block into the driver, counted in M1); sitetwin 1 (copy `sudair_road_dist_grid.m`, counted in M1).

M3b, a NEW site, site-specific values that must be changed in code that runs:

| original (file:line) | sitetwin |
|---|---|
| `config/sasg_config.m:6` OSM way id; `:8` search box (4 numbers); `:9` published area; function names `*_sudair` in 2 files | `driver_sitetwin.m:3` the boundary file name (or `Center` and `Radius`: 3 numbers) |
| 3 values (6 numbers), plus finding the way id in the printed candidate list | 1 value |

## M4 Run time (seconds, whole driver, MATLAB start-up not included)

| | runs (s) | median | range | failed attempts |
|---|---|---|---|---|
| original, cold | 274.8, 302.9, 297.7, 235.6, 276.2 | 276.2 | 235.6 to 302.9 | 3 (runs 2, 3, 5 failed once; repeated; the error text was not kept) |
| sitetwin, cold | 236.7, 197.6, 138.1, 299.5, 140.2 | 197.6 | 138.1 to 299.5 | 0 |
| original, cached | 5.0, 5.3, 6.1, 5.7, 5.3 | 5.3 | 5.0 to 6.1 | 0 |
| sitetwin, cached | 6.4, 5.1, 4.9, 5.0, 4.8 | 5.0 | 4.8 to 6.4 | 0 |

Cold runs include the DEM download (25 MB tile from AWS) and the OpenStreetMap queries; they depend on the network and on the
OpenStreetMap servers (the original uses overpass-api.de with 15 s pauses between its 4 attempts; sitetwin tries private.coffee first,
then overpass-api.de). The cold ranges overlap. Cached medians differ by 0.3 s, the ranges overlap.

## M5 Difference in results (sitetwin minus original)

| | original | sitetwin | difference |
|---|---|---|---|
| boundary length [km] | 32.3044 | 32.3044 | 0.0000 |
| area [km2] | 29.0824 | 29.0824 | 0.0000 |
| terrain grid | 587 x 652, lat 25.6847..25.8475, lon 45.4958..45.6767 | same | 0 (587 x 652 shared cells, largest height difference 0.0000 m) |
| roads used (ways) | 153 | 147 | 6 (different search box, different server snapshots) |
| zone cells | 145 | 142 | 3 |

The 3 cells come from the origin of the local frame in which the squares are laid: the original driver (following its `run_zones.m`)
uses the middle of the bounding box of the boundary, `sitetwin.zones` uses the mean of the vertices. The boundary rings are identical
(26 vertices, same order, difference 0). With the original code run with the vertex-mean origin on the same downloaded data:

| | original, bounding-box origin | original, vertex-mean origin | sitetwin |
|---|---|---|---|
| cells | 145 | 142 | 142 |
| cells per zone | [66 47 32] | [66 46 30] | [66 46 30] |

With the same origin: 0 cells have a different zone; the largest difference of a cell score is 2.5e-4 (the two programs use a different
latitude for the metres per degree of longitude; with the same latitude the score grids agree to 1e-7, see `tests/test_sudair_sources.m`).

## Where the original is better or equal (all measures)

- Library size: 205 code lines against 1038.
- Files the user touches: 1 against 2.
- Cached run time: not different (5.3 s and 5.0 s, ranges overlap). Cold run time: not different in range; the sitetwin median is lower.
- Zones: the original's own default origin gives 145 cells, sitetwin 142; neither is a reference, they are different conventions.

## Where sitetwin is smaller or has no failures

- Lines the user writes: 30 against 39 (8 against 39 without the helper).
- Site-specific values to change for a new site: 1 against 3.
- Failed cold attempts: 0 against 3 (cause of the original's failures not recorded; the OpenStreetMap server answered errors at times).

## Not measured

Plotting and figures; the DAS parts of the original; imagery (the original also downloads Esri imagery in `prepare_terrain_sudair`, not run
here); a second site; memory use; the zones of the original as shipped (K = 2 with a forced class near the substation).
