# Study 2: how large is the error of the free 30 m terrain? Results

Rules: [RULES.md](RULES.md) (written before the first run; later only a local folder name was removed from it). Script: `run_terrain_error.m` (figure: `make_figure.m`). All numbers are in `numbers/terrain_error.csv` (long table: place, group, measure, value, unit); this page is made from that file. Data: Copernicus DEM GLO-30 (30 m, surface model); USGS 3D Elevation Program (3DEP) 1 m lidar bare-earth terrain, public domain, credit USGS; ESA WorldCover 2021 for the land cover. Run time was not measured.

## Places and what happened

All five places were used with the first named centre; none was replaced (no 1 m no-data in any box: 0.000 %). Boxes: about 2890 x 3400 cells of 1 m, 3.8 to 4.2 million cells inside the circle. Log of attempts: [log.txt](log.txt).

Failed attempts, kept here as they happened:

1. The first run asked the 3DEP service for the whole box in one answer (3355 x 2890 pixels). The service answered "500 Internal Server Error" four times for every place (a smaller request of 2300 x 2300 pixels works). The script was changed to ask for 2 x 2 pieces and join them. The terrain data did not change; only the way they are asked for.
2. Two runs overlapped for a while and wrote into the same files; both were stopped and the study was run again from the start. The numbers below are from that last, complete run.

## Table by place

Circle of 1000 m radius (map length 6281 m). "Open" is every land-cover class except tree cover, built-up and water; "forest" is tree cover (WorldCover class 10). Mitchell is 99.4 % forest, Arches 0.05 %, Iowa 0.9 %, Hatteras 54 %, Zion 20 %, so the open and forest columns of Arches and Iowa rest on few cells.

| measure | Mitchell (mountain, forest) | Arches (desert) | Iowa (farmland) | Hatteras (coast) | Zion (canyon) |
|---|---|---|---|---|---|
| median offset 30 m minus 1 m, removed below (m) | 6.54 | -0.86 | -0.82 | 0.41 | 3.51 |
| height error, median, open + forest (m) | 1.74 | 0.98 | 0.15 | 1.23 | 15.15 |
| height error, 95th percentile (m) | 6.8 | 9.6 | 0.6 | 7.8 | 119.3 |
| cells with error above 5 m (%) | 12.0 | 11.0 | 0.0 | 10.5 | 75.6 |
| median error, open ground (m) | 6.42 | 0.98 | 0.14 | 0.85 | 18.33 |
| median error, forest (m) | 1.74 | 3.32 | 0.92 | 2.01 | 6.58 |
| 95th percentile, open ground (m) | 8.0 | 9.6 | 0.5 | 2.2 | 122.5 |
| 95th percentile, forest (m) | 6.8 | 5.5 | 2.9 | 8.7 | 92.9 |
| mean slope along the route, 30 m terrain (deg) | 24.1 | 8.5 | 1.3 | 2.4 | 35.4 |
| mean slope along the route, 1 m terrain (deg) | 26.1 | 14.4 | 1.9 | 1.5 | 42.0 |
| slope difference along the route, median (deg) | 3.6 | 4.0 | 0.4 | 1.3 | 12.0 |
| slope difference along the route, 95th percentile (deg) | 14.5 | 24.1 | 2.1 | 5.0 | 49.9 |
| ground length, step 1 m, 30 m terrain (m) | 6680.0 | 6360.4 | 6282.9 | 6286.7 | 8010.1 |
| ground length, step 1 m, 1 m terrain (m) | 6799.5 | 6543.4 | 6286.5 | 6283.7 | 9836.4 |
| difference of the 30 m terrain, step 1 m (%) | -1.76 | -2.80 | -0.06 | +0.05 | -18.57 |
| difference of the 30 m terrain, step 5 m (%) | -1.76 | -2.79 | -0.06 | +0.05 | -18.55 |
| difference of the 30 m terrain, step 10 m (%) | -1.76 | -2.79 | -0.06 | +0.05 | -18.55 |
| difference of the 30 m terrain, step 30 m (%) | -1.76 | -2.80 | -0.06 | +0.05 | -18.55 |
| ratio ground / map, 30 m terrain, step 5 m | 1.0635 | 1.0126 | 1.0003 | 1.0009 | 1.2752 |
| ratio ground / map, 1 m terrain, step 5 m | 1.0825 | 1.0417 | 1.0008 | 1.0004 | 1.5657 |
| visible share from the 5 points, 30 m terrain (%) | 11.3 | 10.3 | 20.6 | 11.1 | 23.4 |
| visible share from the 5 points, 1 m terrain (%) | 10.1 | 3.7 | 20.1 | 25.7 | 16.0 |
| cells where both agree, mean of 5 points (%) | 96.1 | 92.8 | 90.3 | 79.5 | 88.9 |
| agreement on open ground (%) | 82.9 | 92.8 | 90.4 | 74.5 | 89.6 |
| agreement in forest (%) | 96.2 | 80.0 | 89.3 | 76.1 | 86.0 |

Notes. The height errors are after removing the median offset of the row 1. The step (1 to 30 m) hardly changes the ground length of a smooth line on either terrain (differences below 0.02 % between steps); the terrain changes it. The viewshed was computed on the 1 m grid itself (no averaging was needed). The viewshed agreement counts cells hidden in both terrains as agreement, so it is high when little is visible: the two visible shares above are the better view of the difference.

## What this means for a user

- **Flat open ground (Iowa, and the open part of the coast):** 30 m is enough for length and slope. Median height error 0.15 to 0.85 m; ground length within 0.06 % of the 1 m result; mean slope along the route 1.3 and 2.4 degrees against 1.9 and 1.5; nothing in the numbers that needs finer data.
- **Rugged or steep terrain (Mitchell, Arches, Zion):** 30 m terrain makes the ground length too short by 1.8 %, 2.8 % and 18.6 %, and the mean slope along the route too low by 2.0, 5.9 and 6.6 degrees (mean 24.1 against 26.1, 8.5 against 14.4, 35.4 against 42.0). The 95th percentile of the height error is 7 to 119 m, and on the canyon floor and walls (Zion) 76 % of the cells differ by more than 5 m. If a length over the ground is used for cost, material or time, use 1 m terrain here, or state the lower bound: the number from 30 m terrain is a lower bound in all three places.
- **Visible area:** the two terrains disagree on 3.9 to 20.5 % of the cells (agreement 79.5 to 96.1 %), and the visible share itself differs a lot: from 10.3 % to 3.7 % at Arches (a factor of 2.8), from 11.1 % to 25.7 % at Hatteras (a factor of 2.3), 23.4 % to 16.0 % at Zion. On a 30 m surface model, trees and buildings hide cells that the bare-earth terrain shows (the median offset of 6.5 m at Mitchell and 3.5 m at Zion is of the size of the trees); small dunes and walls that the 30 m grid smooths away show cells that the 1 m terrain hides. For a question "what can be seen from here" 30 m is a first estimate with an error of a factor of two in the visible area, not a result.
- **Heights above sea level:** the 30 m terrain is a surface model: in forest the heights include the trees. After the offset is removed the median residual is 0.9 to 6.6 m in forest. The offset itself (6.5 m at Mitchell, 3.5 m at Zion) is partly the height of the trees and partly the datum difference; the study cannot separate the two.
- **Rule of thumb from these five places:** if the 95th percentile of the height difference between your terrain and a finer one is below 1 m (Iowa), lengths and slopes agree within 0.1 % and 1 degree; if it is 7 m or more, expect lengths 2 % or more too short and slopes 2 to 7 degrees too low, and more than 18 % too short where there are walls.

## Limits of the study

Five places in the USA, one date of lidar per place, a bare-earth model compared with a surface model, and the 1 m terrain is resampled by the service to a geographic grid (1 m north-south, 15 to 25 % finer east-west). The land-cover class of a cell is a model result (overall accuracy about 77 %). The pooled results are not given as one number: the five places are too different, and only per-place summaries of the errors are kept, not the 20 million single errors.
