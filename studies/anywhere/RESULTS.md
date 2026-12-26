# Study 1: does it work anywhere? Results

This is the first run. A second run, after terrain above 50 degrees and sea tiles were added to the toolbox, is in [RESULTS_run2.md](RESULTS_run2.md); this page is not changed by it.

Rules: [RULES.md](RULES.md) (written before the first run; a note at its end says what happened to the selection). Scripts: `select_places.m`, `run_places.m`, `make_map.m`. Places: `places.csv`. One row per place: [numbers/anywhere.csv](../../numbers/anywhere.csv); raw rows with all checks: `results_run1.csv`. Run time was not measured.

## Answer

Of 65 places, **58 gave a correct site** (all ten automatic checks passed): 89.2 % (95 % Wilson interval 79 to 95 %). **7 stopped with a clear message** and were counted separately; **0 failed**. Of the 58 places where the toolbox did not stop, 100 % passed every check (interval 94 to 100 %). The first run and the final run are the same run: no toolbox error was found, so nothing was corrected and nothing was run again. First rate = final rate.

| Kind | Places | Correct site | Stopped, clear message | Failed | Correct (95 % interval) | Correct among those not stopped |
|---|---|---|---|---|---|---|
| city | 9 | 9 | 0 | 0 | 100 % (70 to 100) | 100 % |
| coast | 10 | 6 | 4 | 0 | 60 % (31 to 83) | 100 % (61 to 100) |
| mountain | 9 | 9 | 0 | 0 | 100 % (70 to 100) | 100 % |
| desert | 7 | 7 | 0 | 0 | 100 % (65 to 100) | 100 % |
| plain or farmland | 10 | 10 | 0 | 0 | 100 % (72 to 100) | 100 % |
| forest | 10 | 10 | 0 | 0 | 100 % (72 to 100) | 100 % |
| difficult, chosen on purpose | 10 | 7 | 3 | 0 | 70 % (40 to 89) | 100 % |
| **all** | **65** | **58** | **7** | **0** | **89 % (79 to 95)** | **100 % (94 to 100)** |

The six kinds: the task asked for 50 drawn places in five kinds; the rules use six (forest added) to reach 10 per kind and 60 drawn. 55 drawn places were found: five slots stayed empty after 80 counted draws and were not filled by hand (mountain Africa; desert North America, Europe and South America; city Europe). The interval treats the places as a sample; they are not a random sample of all land (continents were forced to alternate, and kinds were chosen), so the rate is a statement about these 65 places, not about the Earth.

## What stopped, and why

| Places | Message id | What it says |
|---|---|---|
| 5 (coast x4, one above 60 N) | `sitetwin:terrain:highLatitude` | Copernicus GLO-30 tiles have fewer columns above 50 degrees; this version does not handle it |
| 1 (near 180 deg) | `sitetwin:boundary:badCoordinates` | the boundary spans more than 180 degrees of longitude: antimeridian crossing is not supported |
| 1 (open sea) | `sitetwin:terrain:noTile` | no terrain tile exists where the land is entirely sea |

The five stops above 50 degrees are the largest limit found. They were counted as "stopped, clear message" because the message says what is not supported, which is how the rules define it. They are all places that a user above 50 N or S cannot use at all: the toolbox gives no site there. Four of the ten coast places fell there because the draw is uniform on the sphere down to 56 S and up to 75 N, where much coast is. This is the one thing a user would call a missing feature. It was not added because the toolbox is closed for new features; the fix would be to resample the wider tiles onto the 1 arc-second grid (the grid code assumes equal steps in both directions).

## What the checks found in the 58 places that were built

- No missing cell inside any boundary (0 NaN cells in all 58).
- Elevation between -427 m and 5085 m; median slope 0 to 36.9 degrees; maximum slope 76.9 degrees (all below 90).
- Map length equal to the theoretical length of the circle: largest difference 1.6e-8 relative (limit 0.001). Route length equal to the boundary map length within 3e-11.
- Ground length never shorter than map length; largest ratio below 1.3.
- Viewshed from the centre 1.6 to 56.3 % (eye 2 m, range 1.5 km), always inside 0 to 100 %.
- Export read back: GeoJSON largest coordinate difference 5.0e-8 degrees (limit 1e-6), CSV 5.1e-13, GeoTIFF 0.
- The 3D figure was saved for every built place.
- Roads: 12 of the 58 places have no road in OpenStreetMap inside the circle (deserts, forest, a mountain plateau, the place chosen for having no roads, one below 40 S and the tile border); the toolbox said so each time with `sitetwin:layers:noRoads`, and the rest of the site was still built. 46 have roads; the largest has 21 267 ways (the dense city).
- Roads were asked for one place at a time with pauses of 10 s; no server refused, and no pause for a refusal was needed.

## Doubts

- Passing every check shows the numbers are consistent and plausible, not that they are right: the checks do not compare with the ground. For the ground, see Study 2 (30 m terrain against 1 m lidar), which says where the numbers are weak.
- Military or security places: replaced 57 candidates in total, nearly all while drawing cities (OpenStreetMap has `military` objects within 3 km of many large cities); no names are given. One more point: the test only sees what OpenStreetMap tags.
- The selection was interrupted and resumed twice, so the exact draw sequence is not the one of one uninterrupted run (see the note in RULES.md). `places.csv` is the reference.

Figure: world map of the places by result, written to `figures/anywhere_map.png` by `make_map.m` (not stored in the repository).
