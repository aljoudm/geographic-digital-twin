# Checklist: MathWorks "MATLAB Toolbox Best Practices"

Source: https://github.com/mathworks/toolboxdesign (README of the repository; the page says it is "continuously evolving", so it is read again before the final status).
One row for every recommendation of the guide. "Status now" is what the repository has today. "Final status" is filled in at the end (part 5) and
says "done" only for things that were checked. Rows marked **ours** are additions of this project; they are not in the guide.

Part: 3 = structure, 4 = help and documentation, 5 = test as a stranger.

| # | Recommendation of the guide | Status now | What we will do | Part | Final status |
|---|---|---|---|---|---|
| 1 | Root folder name: short English name, without the word "toolbox", starts with a letter, only letters, digits and underscores | not done: the repository is called `geographic-digital-twin` (hyphens) | Use `geographicDigitalTwin` for the project file and the packaging. Renaming the repository is left to the owner (rule: no renaming now). Needs the owner's answer | 3 | open |
| 2 | `README.md` in the root: short user summary with installation, then a pointer to GettingStarted.mlx; the rest for collaborators | partly: long README, no pointer to a GettingStarted file | Short front page (about 500 words); long text moves to `docs/`; contributor text in CONTRIBUTING.md | 4 | open |
| 3 | `license.txt` in the root | not done: the file is called `LICENSE` | `git mv LICENSE license.txt`, same MIT text | 3 | open |
| 4 | `images/` folder for the README images | not done | Create `images/` with the README picture and the toolbox icon | 3, 4 | open |
| 5 | `toolbox/` folder with everything that is shared with users and nothing else | not done: `+sitetwin`, `resources`, `examples` are in the root, mixed with studies and tests | Move with `git mv`: `toolbox/+sitetwin`, `toolbox/resources`, `toolbox/doc`, `toolbox/examples` | 3 | open |
| 6 | Small toolbox (< 20 functions): public functions at the top level, helpers in `private/` | not applicable: 22 public functions, so the "larger project" rule applies | none | - | open |
| 7 | Larger toolbox: group by functionality or by namespace; internal code in `<toolbox>.internal` | done in structure: namespace `+sitetwin`, internal code in `+sitetwin/+internal` (check: nothing a user needs is only in `+internal`) | Audit in `docs/PLAN_STRUCTURE.md` lists what should move | 2, 3 | open |
| 8 | `toolbox/doc/GettingStarted.mlx`, shown to users after installation | not done | Write it as a Live Script; check that the Add-On manager shows it after installing the .mltbx | 4, 5 | open |
| 9 | Examples as Live Scripts in `toolbox/examples/` | not done: examples are .m scripts mixed with studies | One Live Script per topic; studies and proof scripts stay outside `toolbox/` | 3, 4 | open |
| 10 | Argument validation with an `arguments` block (R2019a), for checking and tab completion | done for all public functions (to be re-checked by a test that lists public functions without an `arguments` block) | Add the test | 4 | open |
| 11 | `functionSignatures.json` if more control over tab completion is needed | not done | Check whether the `arguments` blocks are enough for the namespace functions; add the file only if completion is missing | 3 | open |
| 12 | Namespaces (packages) | done: `+sitetwin`, `+internal` | none | - | open |
| 13 | MATLAB Apps in `toolbox/apps/` | not applicable: there is no .mlapp; the viewer is a function that writes a web page | none | - | open |
| 14 | MEX functions (MEX.md of the guide) | not applicable: pure MATLAB, no compiled code | none | - | open |
| 15 | Package as a MATLAB Toolbox file (.mltbx) | not done | `buildtool package` makes it from `toolbox/` only | 3 | open |
| 16 | R2025a and newer: toolbox packaging with the Package Toolbox task of a MATLAB Project; project file named like the root folder, in the root | not done | `geographicDigitalTwin.prj` in the root; packaging task in `buildfile.m` (checked on R2026a, the release installed here) | 3 | open |
| 17 | Releases before R2025a: `toolboxPackaging.prj` | not applicable: the build targets R2025a and newer. The minimum release is stated in the README and tested only on R2026a | State it honestly | 3 | open |
| 18 | Toolbox icon image named like the root folder, in `images/` | not done | `images/geographicDigitalTwin.jpg` | 3 | open |
| 19 | Project file and icon under source control | not done | commit both | 3 | open |
| 20 | The .mltbx goes in `release/` and is not under source control | not done | `release/` in `.gitignore` | 3 | open |
| 21 | Package everything in `toolbox/` and nothing else, no exclusions; include all apps | not done | The packaging task takes the folder `toolbox/` only; a test unpacks the .mltbx and compares the file list | 3 | open |
| 22 | Toolbox name with spaces for readability ("Geographic Digital Twin Toolbox"); GitHub release files need underscores | not done | Name set in the project/packaging task. No release now (rule) | 3 | open |
| 23 | Semantic versioning, one version for the toolbox | not done: no version number | One place (`toolbox/Contents.m`-style version file read by `sitetwin.about`), 0.x until the owner decides | 3 | open |
| 24 | Release strategy (GitHub release and File Exchange link, or source repository link, or shared file) | not applicable now: the owner does the release when both libraries are ready | none | - | open |
| 25 | Tests with the MATLAB Testing Framework, function-based tests, in `tests/` in the root | not done: own runner `run_tests` with row structs | Convert to function-based tests, no check lost, count before and after | 3 | open |
| 26 | GitHub Actions by MathWorks to run the tests | not done | `.github/workflows` with `matlab-actions/setup-matlab` and `run-build`; offline tests on every push; honest result | 3 | open |
| 27 | MATLAB Project, file named like the root folder, in the root, under source control | not done | as row 16 | 3 | open |
| 28 | Root of the source repository; `.gitattributes` and `.gitignore` in the root (MATLAB template) | partly: `.gitignore` yes, `.gitattributes` no | Add `.gitattributes` (binary: .mlx, .mltbx, .mat, images); extend `.gitignore` | 3 | open |
| 29 | Packaging and shipping scripts in `buildUtilities/` | not done | Scripts for version, check, package | 3 | open |
| 30 | `buildtool` and `buildfile.m` (R2022b and newer) | not done | tasks: check (code analyser), test (offline), package | 3 | open |
| 31 | "Open in MATLAB Online" badge | not done | Add only after checking what works in MATLAB Online (the viewer opens a browser; downloads need internet) | 3 | open |
| 32 | File Exchange badge | not applicable until an entry exists | none (rule) | - | open |
| 33 | Example repositories | information only, no recommendation | none | - | open |
| 34 | **ours** same help layout for every public function (summary, syntax, inputs with units and defaults, outputs, example, limits, See also) | not done: help text is long but not in one layout | Rewrite; tests that run the examples and check "See also" | 4 | open |
| 35 | **ours** `docs/` (concepts, how-to, reference, data sources, validation) | not done | Write; reference is generated from the help text | 4 | open |
| 36 | **ours** CHANGELOG.md, CONTRIBUTING.md, issue templates, CITATION.cff | partly done: the four files exist (authors Aljoud Almousa and Yomna Almalki) | Keep CHANGELOG.md up to date (renames list); version and date of CITATION.cff are added at the release | 4 | open |
| 37 | **ours** `sitetwin.about()` | not done | Add (part of row 23) | 3 | open |
