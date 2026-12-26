# Changelog

Ours, not in the MathWorks guide. The format follows "Keep a Changelog"; versions follow semantic versioning
(a change of a function name or of a result field is a major change once the version is 1.0.0 or higher).
Versions and release dates are added by the owners when a release is made.

## Unreleased

### Changed
- `sitetwin.terrain` works from 86 degrees south to 86 degrees north. Tiles above 50 degrees have fewer columns (1.5 to 10 arc-seconds east-west); they are resampled linearly onto the 1 arc-second grid, `terrain.native_dlon_deg` keeps the real spacing, and the help says that no detail is added. Results below 50 degrees are exactly the same as before.
- A terrain tile that does not exist because it is entirely sea (checked against the official GLO-30 and GLO-90 tile lists) is filled with 0 m with the warning `sitetwin:terrain:seaFilled`; `terrain.filled`, `terrain.filled_tiles` and the layer `sea_filled` mark the filled cells. An area that is entirely sea stops with `sitetwin:terrain:allSea` unless `AllowOpenSea=true` is given (in `build`: `TerrainOptions={'AllowOpenSea',true}`). A missing tile that is land, or cannot be shown to be sea, still stops with `sitetwin:terrain:noTile`. `sitetwin.viewshed` and `sitetwin.addStreams` warn on filled cells. Sites with no filled cell are unchanged. Old messages replaced: `sitetwin:terrain:highLatitude` now only beyond 86 degrees; `sitetwin:terrain:noTile` for open sea is now `sitetwin:terrain:allSea`.
- Tests: `check_terrain_offline` no longer tests the 50 degree refusals (now in `check_terrain_highlat`, which refuses beyond 86 degrees); `net_terrain` expects `allSea` for the open-sea area.

### Studies
- `studies/high_latitude`, and the second run of `studies/anywhere` (63 of 65 correct, 20 of 20 new places).
- `studies/anywhere` (65 places) and `studies/terrain_error` (five places against 1 m lidar), with results in `NUMBERS.md` and `docs/RELIABILITY.md`. No code changed; the limits of `build`, `length3d` and `viewshed` in their help now carry the numbers of the two studies.

### Added
- `Contrast="strong"` and `ContrastLimits=[lo hi]` for `sitetwin.addImagery` and `sitetwin.imagery`: a display step that stretches the
  luminance of the picture between its 1st and 99th percentile and keeps the colour ratios. The default `"natural"` gives the same picture as before.
  The credit line says "Contrast enhanced for display." and `site.imagery.contrast` stores the mode, the limits and the share of limited pixels.
- Checklist of the MathWorks toolbox guide (`docs/BEST_PRACTICES.md`) and the plan for the folder structure (`docs/PLAN_STRUCTURE.md`).

- `EyeHeightM=` and `RangeM=` for `sitetwin.viewshed` (the positional arguments still work).
- `sitetwin.load` reads site files of the earlier format (format 1) and renames the fields listed below. `sitetwin.save` writes format 2.

### Documentation
- Help layout of every public function: Syntax, Description, Inputs, Outputs, Example, Limits, See also (tested by `tests/check_help.m`).
- `README.md` is a short front page. The former long README is `docs/guide.md`. New: `docs/` how-to pages, concepts, data sources, validation, gallery, function reference (generated), `toolbox/doc/GettingStarted.mlx`.
- Every public function has an Example and a See also line. `tests/check_help.m` runs every example that needs no internet.
- Local `cogRead` reads `file:///` URLs directly (no curl).

### Structure
- Folders follow the MATLAB toolbox guide: `toolbox/` (everything that is shipped: `+sitetwin`, `resources`, `examples`), `tests/`, `docs/`, `images/`, `buildUtilities/`, `buildfile.m`, `license.txt`, project file `geographicDigitalTwin.prj`.
- Scripts that are not user examples moved to `studies/` (comparison with the original code, proof on Mount Mitchell, paper figures, the fictional site, the survey questions, the sample boundary).
- Tests: function-based tests in `tests/tToolbox.m` (MATLAB Testing Framework); the former `test_*.m` files are now `check_*.m` (they still return one row per check). `buildtool check | test | package`.
- `sitetwin.about` and `toolbox/Contents.m` (the only place of the version number).
- Examples write to the folder `figDir` (default `sitetwin_figures` in the current folder).

### Renamed (no old names are kept; the library has no release yet)
Functions that take a site and return a site now all start with `add`:

| Old | New |
|---|---|
| `sitetwin.landcover` | `sitetwin.addLandcover` |
| `sitetwin.streams` | `sitetwin.addStreams` |
| `sitetwin.buildings` | `sitetwin.addBuildings` |
| `sitetwin.lines` | `sitetwin.addLines` |
| `sitetwin.zones` | `sitetwin.addZones` |

Options (same values and defaults, only the names):

| Function | Old | New |
|---|---|---|
| `build`, `terrain`, `roads`, `imagery` | `Margin` (degrees) | `MarginDeg` |
| `addBuildings` | `Margin` (metres) | `MarginM` |
| `terrain` | `RoadMaxDistM` | `RoadSearchM` |
| `build` | `MaxRoadDist` | `MaxRoadDistM` |
| `layers` | `MaxDist` | `MaxRoadDistM` |
| `viewer` | `Style="standard"` | `Style="realistic"` (the default) |
| `viewer` | `Benchmark` | removed from the public options (`sitetwin.internal.viewerBenchmark`) |
| `imagery`, `addImagery` | `Provider="esri"` | no longer in the list of providers (it never worked; the call is refused by the argument check) |

Fields of results that a user reads (read from old site files by `sitetwin.load`):

| Result | Old | New |
|---|---|---|
| `site.buildings` | `n_tag`, `n_levels`, `n_default`, `left_out` | `nTag`, `nLevels`, `nDefault`, `leftOut` |
| `site.streams` | `n_channel_cells` | `nChannelCells` |
| `site.landcover` | `unknown_codes` | `unknownCodes` |
| `site.imagery` | `offset_decision`, `source_file` | `offsetDecision`, `sourceFile` |
| `sitetwin.length3d` result | `points_outside_grid` | `pointsOutsideGrid` |
| `sitetwin.viewshed` result | `route_visible` | `routeVisible` |
| `sitetwin.export` info | `zone_squares`, `zone_runs` | `zoneSquares`, `zoneRuns` |

Table columns and layer names are not changed. Every imagery result now has the same fields (`processing`, `scene`, `offsetDecision`, `sourceFile`, `contrast` are empty where they do not apply).

Error identifiers now have the form `sitetwin:<function>:<problem>`. A public function uses its own name (`sitetwin:addLandcover:...`, `sitetwin:addStreams:...`,
`sitetwin:addBathymetry:...`, `sitetwin:view3d:...`, `sitetwin:imagery:...`); a helper in `+internal` uses its own name (`sitetwin:toBBox:region`,
`sitetwin:fetchFile:failed`, `sitetwin:fetchFile:notFound`, `sitetwin:curlPost:...`, `sitetwin:writeText:write`, `sitetwin:overpassQuery:...`, `sitetwin:parseWays:badReply`,
`sitetwin:flowAccumulation:cycle`). Old: `sitetwin:input:region`, `sitetwin:download:*`, `sitetwin:io:write`, `sitetwin:curl:*`, `sitetwin:roads:badReply`, `sitetwin:view:imageryExtent`.

### Checked, not changed
- No file in `+sitetwin/+internal` is unused: every function is called from the library (call graph and text search over the repository). Nothing was deleted.
- Table columns, layer names and the data inside the files are unchanged. The numbers in `NUMBERS.md` were recomputed and are the same.

- Statistics and Machine Learning Toolbox is no longer needed except for `addZones` (k-means): `prctile`, `knnsearch` and `rangesearch` are replaced by base MATLAB (`sitetwin.internal.percentile`, `nearestPoint`, `withinRange`), checked against the originals by `tests/check_nostats.m` (identical to 1e-12). Because of this the code count of the Sudair comparison changed from 1087 lines in 26 files to 1177 lines in 31 files (the count follows the code); no result changed.
- `sitetwin.demo`: an artificial site made by code, for the first result without internet.
- Three small pictures of real places in `images/` (Sentinel-2 and Copernicus DEM only; terms in docs/data_sources.md).
- Saved sites hold `site.provenance` (toolbox version, MATLAB release, data sources, date of the OpenStreetMap data, every add function with its options). `site.options.Boundary` now holds the real boundary (matrix or file name) so that a build can be repeated from `site.options`.
- Wrong input stops with a clear message: latitude or longitude out of range for Center (`sitetwin:boundary:badCoordinates`), radius above 200 km (`tooLarge`), a boundary that crosses itself (`selfIntersecting`), a line entirely outside the site (`sitetwin:length3d:outside`).
- Tests of properties (flat site, shifted terrain, finer step, flat visibility) and of wrong inputs: `tests/check_reliability.m`. GitHub Actions also runs Windows and macOS.
- Seven short Live Scripts in `toolbox/examples/` (one question each), made from `studies/live_script_sources/` by `buildUtilities/makeLiveScripts.m`; a test runs every one.
- `sitetwin.export` also writes `.csv` (route table) and `.tif` (one layer as GeoTIFF, `Layer=`). `tests/check_formats.m` reads CSV, GeoJSON, KML and GeoTIFF back and compares values and coordinates; a GitHub Actions job opens GeoJSON and GeoTIFF with Python (rasterio) and checks the position.
- Faster first build when roads are slow: `sitetwin.build(..., Roads=false)` builds without roads, `sitetwin.addRoads` adds them later with identical results to a build with roads (tested). `sitetwin.roads` gives up after `TotalTimeout` (default 240 s, the former worst case) with a message that says what to do. The terrain step says how many tiles it needs.
- `docs/` in four kinds: tutorials (three, with exercises and solutions), how-to pages (own boundary, terrain, image, layer; build faster; export; others), explanations, reference (function reference, data sources, glossary). New: `docs/which_tool.md`, `docs/RELIABILITY.md`. Tests: `check_docs_code.m` (every code block of README, tutorials and how-to pages runs or is marked `% needs:`), `check_docs_links.m`, `check_products.m`. CONTRIBUTING.md rewritten. The old plan file `docs/PLAN_STRUCTURE.md` is removed.
