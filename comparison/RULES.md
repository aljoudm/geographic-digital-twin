# Measuring rules: Sudair with the original code and with sitetwin

Written BEFORE any measurement (25 Dec 2026). The numbers go to `RESULTS.md`; nothing is described with adjectives.

## What is compared

One site, Sudair, and the same outputs from both:

1. boundary length [km] and area [km2];
2. terrain: the height grid over the site;
3. zones: 3 zones per 250 m cell of the boundary, score = 0.4 slope + 0.25 road distance (normalised), scale 0..40 deg and 0..3000 m,
   smoothing 6 cells, 90th percentile, k-means K = 3, seed 20261123, 50 replicates, main road classes.

"Original" = the repository `sasg26` (and its copy of the DAS-map code in `third_party/dasmap`), run unchanged from a COPY of the
folders `config`, `src` and `third_party/dasmap` in a working folder. The local clones of the two repositories are never written to.
The original as shipped makes Sudair zones with K = 2 and a forced class near a substation, so it does not give output 3 by itself.
Output 3 is made by calling its own functions `intrinsic_risk_grid` and `zone_classify` from a driver. Output 2 is made by the DEM
part of `prepare_terrain_sudair.m`, copied into the driver (the Esri imagery of that function is not needed for these outputs and is
not run). The original boundary comes from the live OpenStreetMap way in its config; the sitetwin boundary from `examples/sites/sudair.csv`
(a polygon derived from the same OpenStreetMap data).

## Measures

**M1. Lines of code the user must write or edit** to get outputs 1 to 3 from an empty working folder.
A counted line is a line that is not empty and does not start with `%` (after blanks). Lines are counted by `comparison/count_lines.m`,
not by hand. Counted files: the driver of each side, and every helper file that the user must also copy (original: none beyond the
driver; sitetwin: `examples/sudair_road_dist_grid.m`, needed for the same score). Only code needed for the SAME outputs is counted.
The code of the libraries is NOT counted as zero: it is reported in a separate row (M1b): the code lines of every file the driver
runs, found with `matlab.codetools.requiredFilesAndProducts`, for each side.

**M2. Files touched**: files the user creates or edits (a driver counts as one).

**M3. Manual steps** (things the user does besides starting the driver) and **hard-coded site values** in the code that runs:
M3a. manual steps for Sudair itself; M3b. for a NEW site: the number of site-specific values that must be changed, counted by listing
file and line in `RESULTS.md`. A value is site-specific if it is a number, id or name that belongs to Sudair (for example an OpenStreetMap way id,
a bounding box, a published area, a file name of Sudair).

**M4. Run time**: wall-clock time of the whole driver in a fresh MATLAB process (`matlab -batch`), measured inside the driver with
`tic`/`toc` (MATLAB start-up not included), same computer, same network.
- Cold: the working folder and the download cache are empty before the run (the internet is used). 5 runs each.
- Cached: the cache from a cold run is kept. 5 runs each.
All 5 values, the median and the range are reported. A run that fails (for example a server error) is reported as a failure
with its message and is repeated; failures are counted. Times depend on the network and on the OpenStreetMap server, and this is stated.

**M5. Difference in results** (sitetwin minus original):
length and area; terrain: extent and size of each grid, and on the cells both grids share (matched by latitude and longitude to
1e-9 deg) the largest absolute height difference; zones: number of cells, number of cells whose zone differs, cells per zone, largest
difference of cell scores. The road lists are downloaded at the time of each run, so a difference in the number of ways is also reported.

## Reporting

- Every measure in which the original is better or equal is listed with its number, in the same table, with no hiding.
- No word such as "easier" or "better" is used; only numbers and what was measured.
- What was not measured is listed (for example plotting, the DAS parts of the original, a second site).

---

# Addendum: a NEW site ("Notional Site C", a fictional facility on real terrain)

Written BEFORE the new-site measurements (25 Dec 2026). Run times are NOT measured for this part (another MATLAB session was running on the computer);
see the note on the Sudair times in `RESULTS.md`.

## What is compared

The site is the hand-drawn outline `examples/site_c/outline_1.csv` (a polygon, not an OpenStreetMap object). The outputs are the same for both sides:

1. boundary length [km] and area [km2];
2. terrain: the height grid over the site (Copernicus DEM GLO-30, same margin);
3. slope grid [deg], from the terrain grid;
4. road-distance grid [m], from the OpenStreetMap roads of all classes in the search area;
5. a route file: one row every 20 m along the boundary with distance, lat, lon, elevation, slope and road distance.

No zones, so the old Sudair zone score and its helper file are not used. The original code has no function for outputs 3 to 5 as separate
results (it computes slope and road distance only inside `intrinsic_risk_grid`, as parts of a zone score, and has no route file).
So the original side must write those parts as new code; the lines are counted like any other line.

## How the original is changed

A COPY of `config`, `src` and `third_party/dasmap` of `sasg26` is made in a working folder (never the clone itself); a pristine second copy is kept.
The copy is edited until it gives outputs 1 to 5 for the new site, using the original's own functions wherever they can be used.
Counting is done from `git diff --no-index` between the pristine copy and the edited copy plus the new files:

- **lines changed**: every added or removed line that is not empty and not a comment (a changed line counts as 1 removed + 1 added);
- **files touched**: files edited, plus new files created;
- **site values**: every number, id or name of the old site that had to be replaced, and every new site-specific value written, listed with file and line;
- **failures**: every run that stops with an error, with the FULL error text, the edit that followed, and the number of attempts to the first complete run;
- the work is stopped after 30 attempts, or when an output cannot be made; this is reported as it is.

## How sitetwin is used

One driver, written from the public help text of the functions only (no reading of their code). Same counting: lines written (no comments, no blank lines),
files created, site values, failures with the full text.

## Checks of the outputs

Length, area: difference. Terrain, slope, road distance: shape, extent, and on the cells both grids share the largest absolute difference.
Route: number of rows, largest difference of each column on rows that match (same distance along the boundary). The number of OpenStreetMap
ways read is reported because the two sides ask the server separately.

## Reporting

As above: numbers only; every measure in which the original is better or equal is listed; what was not measured is listed.
