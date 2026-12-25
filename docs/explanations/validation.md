# Validation

What was compared, what agreed and what did not. The numbers come from scripts in the repository; [NUMBERS.md](../../NUMBERS.md) lists them with the script and the file of each, and [comparison/RESULTS.md](../../comparison/RESULTS.md) holds the full comparison.

## Tests

`buildtool test` runs 493 checks on a made-up site (no internet). Some checks are skipped with a message where a program, a data set or the internet is not available: the original Sudair code, a stored roads file, and the help examples that need the internet (the message names the reason). A skipped check is not counted as passed. The offline tests pass on R2022a, R2022b, R2024a and R2026a (GitHub Actions). Tests that download data were run on R2026a only.

## Comparison with the code the boundary and zone method comes from

Same boundary (26 corners), same terrain (587 x 652 cells, largest height difference 0.0000 m). Boundary length 32.3044 km and area 29.0824 km2 are equal in both. With the same origin of the 250 m squares, 0 cells have a different zone and the largest difference of a cell score is 2.5e-4. With the default origin of each program the cell counts differ (145 and 142); neither is a reference, they are different conventions.

What did not agree: the number of OpenStreetMap ways used (153 and 147) because the two programs use a different search box and read different server snapshots. Run times: no clear difference (cold runs overlap, cached runs differ by 0.3 s). The original code failed on 3 of 8 cold attempts, the cause was not recorded.

## Viewshed against MATLAB's `viewshed`

On made-up hilly terrain (121 x 201 cells of 30 m): 98.74 % of the cells agree on flat Earth and 98.72 % with curvature and refraction 0.13. The required minimum was 95 %. This is synthetic terrain, not a real place.

## Computed streams against OpenStreetMap waterways (Tuwaiq box)

84.9 % of the computed length lies within 100 m of an OpenStreetMap waterway (35.1 % when the lines are shifted by 1 km). Only 46.3 % of the OpenStreetMap waterway length is found by the computed lines (18.3 % when shifted). This second number is weak. OpenStreetMap is not complete in a desert, so neither number measures truth. The rule was written before the first run and nothing was tuned.

## Picture contrast

The option `Contrast="strong"` changes the picture only. At four places the share of clipped colour values was 0.00 %. On the Red Sea coast the sea became nearly black and on the Tuwaiq escarpment the picture looked heavy, so the default stays "natural".

## Known limits of the checks

The cliff smoothing, the picture stretching on steep walls and the assumed building heights are not errors that a test can find. They are limits of the data and are listed in [data_sources.md](../reference/data_sources.md).
