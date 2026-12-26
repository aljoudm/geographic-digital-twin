# Study 1: does the toolbox work anywhere? Rules (written before the first run)

**Question.** In how many places does the toolbox give a correct site, and what goes wrong in the others?

## The places (70)

60 places (55 were found, see the note at the end) on the inhabited continents, 10 difficult places chosen on purpose. Total 70.

### 60 drawn places: 10 of each of 6 kinds

Kinds: desert, mountain, coast, city, plain or farmland (that is 5 kinds of 10 = 50 places) and, to reach 60, a sixth kind **forest** (tree cover of WorldCover class 10 at least 50 % of the circle, relief below 500 m). The kind of a place is assigned by a rule applied to data, never by eye. Each place is a circle of 2000 m radius around its centre.

Draw (fixed seed `20261226`, MATLAB `rng(20261226, 'twister')`, one stream, used in this order: kinds in the order city, coast, mountain, desert, plain, forest; places 1 to 10 of a kind; draws inside a place):

- Continents: the 10 places of a kind take the continents in this order: Asia, Africa, North America, South America, Europe, Oceania, Asia, Africa, North America, South America. The continent of a point is the `CONTINENT` field of Natural Earth `ne_110m_admin_0_countries` ("Oceania" counts, "Seven seas" and "Antarctica" do not).
- A random draw is a point uniform on the sphere inside the latitude band -56 to +75 degrees, inside the continent's countries and inside the Natural Earth `ne_10m_land` polygons. Natural Earth is public domain.
- City: the centre is a random place of Natural Earth `ne_10m_populated_places` with at least 500 000 inhabitants (`POP_MAX`) in the continent. Random land points are almost never cities, so cities are drawn from this list.
- Kind rules, measured in the 2000 m circle (in this order, the first rule that is true is the kind):
  1. city: built-up (WorldCover class 50) is at least 30 % of the circle;
  2. coast: the distance of the centre to the nearest vertex of the `ne_10m_land` coastline is at most 2000 m (vertices are densified to 500 m) and the centre is on land;
  3. mountain: relief (highest minus lowest Copernicus DEM cell in the circle) is at least 500 m;
  4. desert: bare or sparse vegetation (class 60) is at least 70 % of the circle;
  5. plain or farmland: cropland (class 40) is at least 30 % and relief is below 150 m;
  6. forest: tree cover (class 10) at least 50 % and relief below 500 m.
- A drawn point is accepted for the slot if its kind is the kind of the slot. At most 80 draws per slot; if none is accepted the slot is reported as empty (not replaced by hand).
- Not accepted: a point within 3000 m of a feature that OpenStreetMap tags `landuse=military` or `military=*` (one count request per candidate, `out count`). If such a point is met, it is counted as a replaced place; the number of replacements is reported, the places are not named.
- A point is also not accepted if it is within 5000 m of an already accepted place (so that places are not the same site).

### 10 difficult places, chosen on purpose

| # | What | Centre (lat, lon) |
|---|---|---|
| d1 | near the 180 degree meridian (circle crosses it) | 71.25, -179.99 (Wrangel Island) |
| d2 | above 60 degrees north | 78.22, 15.63 (Svalbard) |
| d3 | below 40 degrees south | -43.59, 170.14 (Southern Alps, New Zealand) |
| d4 | small island | -19.05, -169.87 (Niue) |
| d5 | below sea level | 31.50, 35.45 (Dead Sea shore) |
| d6 | very steep terrain | 46.577, 8.005 (Eiger, Switzerland) |
| d7 | on a tile border | 39.0, -117.0 (corner of four Copernicus tiles) |
| d8 | no mapped roads | 25.0, 13.0 (Libyan sand sea) |
| d9 | very dense city | 22.32, 114.17 (Mong Kok, Hong Kong) |
| d10 | open sea | 0.0, -30.0 (Atlantic) |

No place is a military or security site. These ten are listed here before the run and are not changed after it.

## What is done for each place

Circle of 2000 m radius (`sitetwin.build(Center=..., Radius=2000)` with the defaults, all roads classes "major"), layers, route, length over the ground (`length3d`), viewshed from the centre (eye 2 m, range 1500 m), 3D figure (`view3d`, saved outside the repository), export (GeoJSON, CSV, GeoTIFF) and reading back.

Roads are asked gently: one request at a time, a pause of at least 10 s between two places, the cache is kept. If a server answers with a refusal (HTTP 429, 403, "too many requests", "rate"), the toolbox stops using that server for the rest of the study and waits 120 s; after three refusals in a row on all servers the run stops and waits 30 minutes before it goes on. The usage rules of the servers are followed: Overpass (OpenStreetMap) no more than one request at a time; AWS open data (Copernicus DEM, WorldCover) with the tile cache, each tile once.

## Checks for each place (a place is a success when all pass)

| # | Check | Pass when |
|---|---|---|
| c1 | cells inside the boundary without elevation | none missing (NaN count 0) |
| c2 | plausible elevation | all heights inside the boundary between -450 m and 9000 m |
| c3 | plausible slope | no NaN, maximum below 90 degrees, median below 60 degrees |
| c4 | map length of the boundary | within 0.1 % of the length of the regular polygon with the same number of corners and radius 2000 m, which is 2 n R sin(pi/n) |
| c5 | ground length | not shorter than the map length (difference at least 0) |
| c6 | route | has points, length equal to the map length within 0.1 % |
| c7 | viewshed | runs, visible share between 0 and 100 % and not NaN |
| c8 | export and reading back | GeoJSON route and boundary coordinates equal within 1e-6 degrees; CSV latitudes and longitudes equal within 1e-9; GeoTIFF values equal to the layer in single precision |
| c9 | figure | the 3D figure is made and saved |
| c10 | roads | the number of ways is reported; no roads is not a failure if the message said so |

## Outcomes

- **success**: all checks pass.
- **no data, clear message**: the build stops with an error whose identifier begins with `sitetwin:` and whose message says what is missing (for example no terrain tile over open sea; antimeridian). Counted separately. It is not an error of the toolbox.
- **failure**: any other result: a check fails, or an error without a `sitetwin:` identifier or a message that does not say what to do.

## Errors found

If a failure is an error of the toolbox: it is written in `RESULTS.md` with the place kind, corrected, a test is added, and all 70 places are run again. Both success rates are reported: the first run and the final run, each with a 95 % Wilson interval, for all 70 places and by kind. Failures are never removed from the first rate.

## Not claimed

The places are not a sample of the world: they are a sample of the places and kinds above. A success means that the checks pass, not that the terrain, the roads or the visibility are true.

## Note added after the selection (the list below was fixed before any place was built)

The selection script was stopped and resumed twice (a speed change, then a bug in how a resumed run counts draws). The file `places.csv` is the final list and is what the first run uses. What happened, as it happened:

- The slots that stayed empty after 80 counted draws are not filled by hand (as written above): mountain slot 2 (Africa), desert slots 3, 5 and 10 (North America, Europe, South America), and city slot 5 (Europe; its record was lost in the first interrupted run, so the reason, probably the military test, is not logged). The study therefore has 55 drawn places and 10 difficult places, 65 in total, not 70.
- A resumed run drew coast slot 1 a second time (a place at 23.4 N, 116.6 E). That second draw was removed; the first draw of the slot is kept. Draws after the resume come from a random stream that replays the earlier draws, so the exact sequence is not the one of an uninterrupted run. The list in `places.csv` is the reference, not the seed.
- Before drawing, a free test was added: a point whose distance to the coast does not fit the kind of the slot is not counted as a draw. Before measuring, the land cover of a point is read first (without the terrain), and the terrain is only built for mountain, desert, plain and forest points that pass. These changes do not change which points qualify.
- Replaced for military or security tags: the column `replaced_military` is a running total. The total is 57 candidates (almost all of them city candidates, where OSM has many `military` objects within 3 km).
