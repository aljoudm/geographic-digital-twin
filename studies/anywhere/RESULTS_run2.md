# Study 1, second run: results

Rules: [RULES_run2.md](RULES_run2.md) (written before the run). The first run ([RESULTS.md](RESULTS.md): 58 of 65 correct, 7 stopped, 0 failed) is unchanged and stays the first result. Files: `results_run2.csv`, `results_new20.csv`, `numbers/anywhere_run2.csv`. Run time was not measured. What changed in the toolbox before this run: terrain above 50 degrees, and tiles that are entirely sea (see `studies/high_latitude/RESULTS.md`, `docs/howto/place_at_sea.md`).

## The same 65 places

| | First run | Second run |
|---|---|---|
| correct site, ten checks passed | 58 of 65 (89.2 %, 95 % interval 79 to 95 %) | **63 of 65 (96.9 %, 89 to 99 %)** |
| stopped with a clear message | 7 | 2 |
| failed | 0 | 0 |

By kind, second run: city 9 of 9, coast 10 of 10 (first run 6 of 10), mountain 9 of 9, desert 7 of 7, plain 10 of 10, forest 10 of 10, difficult 8 of 10 (first run 7 of 10).

The two that still stop are by design: the place on the 180th meridian (`sitetwin:boundary:badCoordinates`, antimeridian not supported) and the open-sea place (`sitetwin:terrain:allSea`, because the option `AllowOpenSea` was not given). The five places that stopped above 50 degrees now work. The open-sea place run with `AllowOpenSea=true` (an extra row, not in the 65) built with 100 % of the cells filled and passed all checks.

**The 58 places that worked before give the same numbers.** For each of them z_min, z_max, median and maximum slope, map length, ground length, visible share and number of road ways were compared with the first run: 0 differences (at a relative tolerance of 1e-9). The terrain grid itself is exactly equal (`studies/high_latitude/identical_to_before.m`).

## 20 new places, reported separately

All 20 gave a correct site (20 of 20; 95 % interval 84 to 100 %). No place stopped, none failed.

| Group | Places | Result | Notes |
|---|---|---|---|
| land above 50 degrees (hl01 to hl10) | 10 (Asia 3, Europe 3, North America 3, South America 1; Natural Earth counts the Russian part east of the Urals as Europe) | 10 of 10 | latitudes 50.3 to 58.0 north and 52.1 south |
| small islands whose margin touches a missing sea tile (sea01 to sea05) | 5 | 5 of 5 built; 4 had sea cells (1.6 to 13.2 % filled), 1 had none | |
| coasts (sea06 to sea10) | 5 | 5 of 5 built; 5 had sea cells (0.2 to 19.4 % filled) | |

One of the ten (sea01, a small island in the Atlantic at 39.7 north) did not touch a sea tile: the selection used a slightly wider longitude margin than the build uses, so a few candidates were too far from the tile edge. The place is kept and reported as it is. All places with filled cells showed the warning `sitetwin:terrain:seaFilled` and the marked layer `sea_filled`. 7 of the 10 new land places above 50 degrees and 8 of the 10 sea places have no road in OpenStreetMap inside the circle; the toolbox said so each time.

Replaced for military or security tags while selecting the 20: 1 candidate (no name given).

## Other functions on real sites above 50 degrees

Four real sites (58, 59.5 and 72 degrees north; 52 degrees south): `build`, `layers`, `length3d`, `viewshed`, `addStreams`, `addLandcover`, `addImagery` (EOX and Sentinel-2), `view3d`, `viewer` ran without error; the exports are covered by check 9 of the 85 places (GeoJSON, CSV, GeoTIFF read back). One observation, not an error: the EOX picture has about 1/cos(latitude) times more columns than the Sentinel-2 picture (1699 against 900 at 58 degrees) because a pixel is the same size in degrees in both directions; the picture covers the right area.

## Doubts

- The places are not a random sample of the Earth (see the first run). The new 20 are drawn by the stated rules, but the sea places depend on how a candidate is defined.
- Resampling above 50 degrees makes the grid smoother in the east-west direction than the cell size suggests; slope there is slope of an interpolated surface. Compared with an independent reader the heights are the same (largest difference 1.2e-4 m), which says the interpolation is done as stated, not that the terrain is better.
- The tile-list rule for sea relies on the public lists being complete; if a list could not be read, the toolbox does not fill (tested).
