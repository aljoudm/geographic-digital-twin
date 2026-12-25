# Plan for the structure of the toolbox (nothing is moved yet)

Part 2 of the quality work. It has the audit of the public functions and the proposed folder tree. The checklist of the guide is in `BEST_PRACTICES.md`.

## 1. Audit of the public functions, as a new user sees them

"Breaks" says whether existing user code would stop working. Where it does, the old name stays for one minor version and warns (`sitetwin:deprecated`), then it is removed.

| # | Now | Proposed | Why | Breaks |
|---|---|---|---|---|
| 1 | Add-functions are mixed: `addImagery`, `addBathymetry`, `addLayer` take a site and return a site, and so do `landcover`, `streams`, `buildings`, `lines`, `zones` | `addLandcover`, `addStreams`, `addBuildings`, `addLines`, `addZones` (same arguments) | One rule: a function that takes a site and returns a site starts with `add`. Names of data (`landcover`) then mean data | yes (old names kept and warn) |
| 2 | Length of a margin: `Margin` is in degrees in `build`, `terrain`, `imagery` and in metres in `buildings` | `MarginDeg` for degrees, `MarginM` for metres | Same name, two units | yes (old names kept) |
| 3 | The same idea has three names: `RoadSearchM` (build), `RoadMaxDistM` (terrain), `MaxRoadDist` (build), `MaxDist` (layers) | `RoadSearchM` for how far roads are fetched, `MaxRoadDistM` for the cap of the layer | One idea, one name, unit at the end | yes |
| 4 | Units in names: `Radius`, `Step`, `Timeout` have no unit in the name; `RoadSearchM` has | Rule: lengths in metres, angles in degrees, time in seconds, as stated in the help; a unit suffix only where two units are possible (rows 2, 3) | Fewer clumsy names, still no doubt about units | no |
| 5 | The network options `Endpoints`, `MaxAttempts`, `RetryPause`, `Timeout`, `UseCurl` are repeated in `roads`, `buildings`, `lines` | One option `Network` (struct with those fields), the same in the three functions | 15 option lines become 3; one place to document | yes (old options kept) |
| 6 | File options: `File` (imagery, landcover, bathymetry), `TerrainFile`, `RoadsFile`, `BuildingsFile`, `LinesFile` | Keep: a name says which data the file replaces. Document the rule | They are not wrong; the rule is only missing | no |
| 7 | Struct fields mix styles: `mPerPixel`, `fromCache`, `nDownloaded` (camelCase) and `length_km`, `area_km2`, `s_m` (snake_case with unit) | Rule: layer names and table columns are `snake_case_unit` (they are data); struct fields are `lowerCamelCase`, with the unit as a suffix after an underscore where a number has a unit (`length_km` stays) | A user guesses a field name without reading | yes for fields that change (list will be in CHANGELOG) |
| 8 | Error identifiers: `sitetwin:view:imageryExtent` (function is `view3d`), `sitetwin:bathymetry:*` (function is `addBathymetry`), `sitetwin:input:region`, `sitetwin:io:write` | `sitetwin:<publicFunction>:<problem>` everywhere; internal functions use their own function name | Codes that catch an identifier can rely on the pattern | yes only for code that catches those identifiers |
| 9 | Error messages: some start with a function name, some with a capital letter and a full sentence, some give no hint | One form: what is wrong, the value found, what to do | A stranger can fix the call without reading code | no |
| 10 | `view3d` options `Style` = realistic, photo, data; `viewer` options `Style` = standard, photo | `viewer` accepts `realistic` as the name of `standard` (both accepted) | Same word, same picture | no (additive) |
| 11 | `viewer` carries tuning and diagnostic options: `Benchmark`, `CoarseStride`, `DetailRadius`, `MaxLayerCells`, `MaxTileMB`, `MaxTexture` | Document them as "advanced" in a separate block of the help; move `Benchmark` to `+internal` | A new user sees 20 options and needs 3 | `Benchmark` only |
| 12 | `Provider` list of `imagery` and `addImagery` contains `"esri"`, which only gives an error (disabled on purpose) | Keep the name so that the error can explain; remove it from the list shown by tab completion by validating in code | Tab completion should offer only what works | no |
| 13 | Order of a point: `Center=[lat lon]`, `Points` of `view3d` and `export`, `observers` of `viewshed` are all [lat lon], but this is written in only some helps | Same sentence in every help: "[latitude longitude] in degrees" | Many users expect [lon lat] | no |
| 14 | `viewshed(site, observers, eyeH, range)` has two positional numbers with units that are not in the names | Also accept `EyeHeightM=` and `RangeM=` as name-value; positional stays | Calls become readable | no (additive) |
| 15 | `layers(terrain, roads)` and `route(boundary, terrain, layers)` are steps that `build` calls; users rarely call them | Keep public, group in the help as "building blocks" | Tests and advanced users use them; moving them breaks code for little gain | no |
| 16 | Names that equal MATLAB functions when imported: `boundary`, `lines`, `load`, `save`, `export` | Keep (they are in a namespace); the help and the README say "always call with the prefix `sitetwin.`; do not `import sitetwin.*`" | Renaming would hurt more than it helps | no |
| 17 | No version function | `sitetwin.about()` prints and returns name, version, release, licence, credits (part 3) | The guide asks for one version number; a bug report needs it | no (additive) |
| 18 | `sitetwin.imagery` returns a different struct for each provider (the Sentinel-2 one has `scene`, `processing`; the file one has other fields) | One list of fields, always present (empty where not used) | Code that reads `img.scene` should not fail on EOX | yes only for code that tests `isfield` |
| 19 | `site.options` is a copy of the call options (some are cell arrays of other options) | Document it as "what was asked, for the record", never read by the library | A stranger may think it can be edited | no |
| 20 | Help texts: long, no common layout, "See also" mostly missing | Same layout, part 4 | The guide and the MATLAB `doc` page expect it | no |
| 21 | `+internal` contains files that are unused or used only by studies (`enhanceImagery`, `naturalColor`, `profile3d`, `dataView`; to be checked with a call graph before anything is deleted) | Delete only what no code, test or study calls; list in CHANGELOG | Less to maintain | no |

I changed no name. If you agree to a row, I do it in part 3 with a test for the old name and its warning.

## 2. Proposed folder tree

The repository keeps its name; the project file and the packaging use `geographicDigitalTwin` (the guide asks for letters, digits and underscores; see the question at the end).

```
geographic-digital-twin/              (root of the repository)
  README.md                           short front page
  license.txt                         MIT text (was LICENSE)
  CHANGELOG.md  CONTRIBUTING.md  CITATION.cff     ours, not in the guide
  NUMBERS.md                          stays (paper refers to it)
  buildfile.m                         tasks: check, test, package
  geographicDigitalTwin.prj           MATLAB project (R2025a packaging task)
  .gitignore  .gitattributes  .github/ (workflows, issue templates)
  images/                             README picture, toolbox icon
  docs/                               concepts, how-to, reference, data sources, validation, BEST_PRACTICES.md
  tests/                              function-based tests, tests/data
  buildUtilities/                     scripts for version, check, package
  comparison/                         stays (paper refers to it)
  numbers/                            stays (paper refers to it)
  studies/                            NOT shipped: proof/, virtual_survey/, streams_vs_osm.m, contrast_comparison.m,
                                      imagery_metrics.m, imagery_colour_check.m, site_c generation scripts and outline CSVs
  release/                            the .mltbx (not in source control)
  toolbox/                            everything the user gets, nothing else
    +sitetwin/  (+internal/)
    resources/                        viewer page, about_data.md
    doc/GettingStarted.mlx
    examples/                         Live Scripts, one per topic (surface, tuwaiq, coast, imagery, buildings, viewshed, length3d,
                                      railway, export, notional site); small data files they need sit in examples/data
```

## 3. Effect of the move

| Thing | What changes |
|---|---|
| `git mv` | History of every file is kept: `+sitetwin`, `resources` into `toolbox/`; `examples/*.m` that stay user examples become `.mlx` in `toolbox/examples/` (the old `.m` is `git mv`-ed to the same place first, then converted, so the history follows); `examples/proof`, `virtual_survey`, studies into `studies/` |
| Path of the library | Every script and test that does `addpath(root)` must do `addpath(fullfile(root,'toolbox'))`. The MATLAB project puts `toolbox/` on the path; the tests use a path fixture; studies call one helper that does it |
| Tests | `tests/run_tests.m` and the `test_*.m` files are converted to function-based tests (`matlab.unittest` with `buildtool test`); the old runner is removed after the check count is equal or higher. Offline tests run in CI; tests needing internet or the source clones are tagged and skipped with a message |
| Scripts | `numbers/make_numbers.m`, `comparison/*.m`, `studies/*` get the new paths. The figures keep going to `<root>/figures/` (ignored by git) |
| README | New short front page; the old text moves to `docs/` without loss; README and `resources/about_data.md` still show the same data-source text (a test checks it) |
| NUMBERS.md | Script names in the table are updated to the new paths; values, commits and result files stay |
| Saved paths | Site `.mat` files do not store library paths. `.mltbx` contains `toolbox/` only. Examples that read an outline CSV find it through the example's own folder |
| Paper | `comparison/`, `numbers/` and `NUMBERS.md` stay in the root as you asked |

## 4. Questions for the owner

1. Root folder name for the project file and the packaging: `geographicDigitalTwin` (my proposal). The repository itself is not renamed.
2. Toolbox name shown in Add-Ons: "Geographic Digital Twin Toolbox".
3. Live Scripts are binary `.mlx`. The guide asks for them. They do not diff well in git; I will mark them binary in `.gitattributes`.
4. Which rows of the audit may break old names? I propose rows 1, 2, 3, 5, 7, 8 with a warning for one minor version.
5. Minimum release: R2025a (the guide's packaging method); tested only on R2026a.
