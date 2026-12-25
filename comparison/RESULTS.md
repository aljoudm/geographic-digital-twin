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

**Possibly affected by another MATLAB session** that was running on the same computer at least part of the time (found later, 25 Dec 2026). Treat these times as provisional; they will be repeated with nothing else running.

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
uses the middle of the bounding box of the boundary, `sitetwin.addZones` uses the mean of the vertices. The boundary rings are identical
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

---

# Second site: "Notional Site C" (fictional facility on real terrain)

> **REPLACED.** Every number in this section belongs to the old outline 1 (11.59 km). The reference outline is now Layout B (outline 5); its numbers, from a rerun with the same rules, are in the section "Notional Site, Layout B" below. The outline 1 numbers are kept only as history.

Rules: addendum of `RULES.md` (written before the measurements). **Run times were not measured** (another MATLAB session was running).
Outline: `examples/site_c/outline_1.csv` (hand-drawn polygon, not an OpenStreetMap object). Original = `sasg26` at `0ea9dc0`, a copy edited
(pristine copy kept; the edits are in `newsite/original_edits.diff`). Drivers: `newsite/driver_original_siteC.m`, `newsite/driver_sitetwin_siteC.m`;
full output of every run: `newsite/attempts/`; numbers: `newsite/analyse_siteC.m`.

## Lines, files, values, failures

| | original (edited copy) | sitetwin |
|---|---|---|
| driver, code lines | 32 (30 without the 2 lines that only collect results for this comparison) | 6 (3 without the 3 collecting lines) |
| code lines changed in the original's own files | 27 (2 added, 25 removed) in 2 files | 0 |
| **lines written or changed, without the collecting lines** | **57** | **3** |
| files touched or created | 3 (2 edited, 1 new driver) | 1 (new driver) |
| library code that runs (files, code lines) | 4 files, 122 lines (the 2 edited files: 97) | 22 files, 742 lines |
| site-specific values written | 1 (path of the outline file) | 1 (path of the outline file) |
| Sudair values still in the code that runs | 4 left in `config/sasg_config.m` (OSM way id, substation way id, search box, published area), unused; function names end in `_sudair`; the substation query still runs for no use and answers "No substation found" | 0 |
| attempts to the first complete run | 1 | 1 |
| failed runs | 0 | 0 |

Notes. (1) The original's edits were decided by reading its code, not by failures: the plant lookup and the published-area check (19 lines) were removed
and replaced by reading the outline file, one condition of the DEM function was shortened and its Esri imagery download (5 lines, which this comparison does not need and
the project rules do not allow outside paper figures) was removed. Without these edits the unchanged code does not stop: it returns the Sudair outline for any site in its search box.
(2) The original has no function for slope, road distance or a route file as results: those parts (about 20 of the 30 driver lines) are new code written here and
are counted like any other line; sitetwin gives them from `sitetwin.build` and `writetable(site.route, ...)`. (3) One run of the first harness script
stopped on a wrong file path in the script that starts MATLAB (my script, not either library); it is not counted.
(4) The original driver assumes the site lies in one 1-degree latitude row of DEM tiles (the original's own `assert`).

## Differences in the outputs (sitetwin minus original)

| output | result |
|---|---|
| boundary length | 11.590977 km both, difference 0 |
| area | 8.005225 km2 both, difference 0 |
| terrain | 457 x 477 cells both, same extent, all cells shared, largest height difference 0 m |
| slope grid | largest difference 0 deg (same formula: central differences on the 30 m grid) |
| road-distance grid | differs: median difference 15 m, 95th percentile 5.6 km, 65 794 of 217 989 cells differ by more than 100 m; the largest values are 6.8 km (original) and 10.2 km (sitetwin) |
| roads read | 2 ways both (both servers answered the same way in this run) |
| route | 580 rows (original) and 581 (sitetwin): the original's new code steps 20 m in a flat frame (last distance 11 580.0 m) and sitetwin along the haversine length (11 590.98 m); at the same positions elevation and slope differ by 0 and road distance by at most 108 m (median 44 m); start point the same (row 1, the gate) |

The road-distance difference has a measured cause in the original's grid method (the code copied into the driver from `intrinsic_risk_grid`): road points outside the DEM grid are
moved onto its border, so 440 of the border cells have distance 0 although no road is there; the distance of the cells inside then depends on them. sitetwin measures the distance to the road lines themselves
(border cells with distance below one cell: 8). This is a behaviour of the original's method, which its zone score also uses; it is not something sitetwin was asked to copy.
At the route points the two methods differ by at most 108 m.

## Where the original is better or equal

- Library size: 122 code lines in 4 files against 742 in 22 files.
- Failures and attempts: equal (0 and 1).
- Site-specific values written: equal (1).
- Slope and terrain: identical results.

## Where sitetwin is smaller

- Lines written or changed: 3 against 57; files touched: 1 against 3; Sudair values left in the code that runs: 0 against 4.

## Not measured

Run times (repeat later, nothing else running); plotting; more than one outline; a site spanning two latitude tile rows; the original's zone score (not used here).

---

# Notional Site, Layout B (outline 5): the new-site comparison rerun with the same rules

Same rules as the addendum of `RULES.md` (nothing changed in the rules or in the counting); only the outline file differs: `examples/site_c/outline_5.csv`
(fictional facility on real terrain). Original = `sasg26` at `0ea9dc0`, a fresh copy of the same edited copy with the one path changed and an empty data folder
(so no cached terrain or roads from outline 1). Drivers: `newsite/driver_original_siteC_B.m`, `newsite/driver_sitetwin_siteC_B.m`, started by `newsite/run_attempt_B.sh`;
full output: `newsite/attemptsB/`. **Run times were not measured.**

| | original (edited copy) | sitetwin |
|---|---|---|
| driver, code lines | 32 (30 without the 2 collecting lines) | 6 (3 without the 3 collecting lines) |
| lines written or changed, without the collecting lines | 57 | 3 |
| site-specific values written | 1 (path of the outline file) | 1 (path of the outline file) |
| attempts to the first complete run / failed runs | 1 / 0 | 1 / 0 |
| library code that runs (files, code lines) | 4 files, 122 lines | 23 files, 791 lines (the library has grown since the first comparison: 22 files, 742 lines) |

| output | result (sitetwin minus original) |
|---|---|
| boundary length | 7.450303 km both, difference 0 |
| area | 3.259239 km2 both, difference 0 |
| terrain | 441 x 415 cells both, same extent, all cells shared, largest height difference 0 m |
| slope grid | largest difference 0 deg |
| road-distance grid | differs in every cell: median 47.7 m, 51 978 of 183 015 cells differ by more than 100 m, 95th percentile 4.1 km; largest value 6.3 km (original) and 8.3 km (sitetwin) |
| roads read | 2 ways both |
| route | 373 rows (original, last distance 7440.0 m) and 374 (sitetwin, 7450.3 m); at the same positions elevation and slope differ by 0 and road distance by at most 108 m (median 44.6 m) |

The measured cause of the road-distance difference is the same as for outline 1 (road points outside the DEM grid are moved onto its border in the original's grid method);
I did not count the border cells again for this outline, so no number is given for it here.

Where the original is better or equal: library size (122 lines in 4 files against 791 in 23), failures and attempts (equal), site-specific values (equal), terrain and slope (identical).
Where sitetwin is smaller: lines written or changed (3 against 57), files touched (1 against 3).
Not measured: run times, plotting, a site spanning two latitude tile rows, the original's zone score.
