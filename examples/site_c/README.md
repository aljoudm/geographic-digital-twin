# Notional Site C: fictional facility on real terrain

An example site for the library: a made-up fenced facility (nothing is built, no real facility is meant or copied) on a real mountain edge and plain.
Coordinates are given only as precisely as the example needs (4 decimals, about 10 m).

- `outline_1.csv`, `outline_2.csv`, `outline_3.csv`: three different hand-drawn fence outlines on the same terrain (row 1 = main gate, then the corners clockwise).
- `make_outlines.m`: the vertex lists and how the files are made. `fence_stats.m`: corners, sides, steepest slope.
- `ex_site_c_outlines.m`: a top view and a 3D picture of each outline. `ex_site_c.m`: all outputs for one outline (default 1).
- `ROUTE_CSV.md`: the columns of the route file, its start point and direction.

Terrain: Copernicus DEM GLO-30. Roads: OpenStreetMap contributors, ODbL. Imagery in the pictures: Sentinel-2 cloudless by EOX IT Services GmbH (CC BY 4.0).

## New outlines 4, 5 and 6 (fictional facility on real terrain)

`make_outlines_v2.m` writes `outline_4..6.csv` (row 1 = gate, then the corners clockwise) and `outline_<k>_contents.csv` (gate, access road to the
nearest track, one inner road, five plain building blocks; all invented). The facility stands on the plain; the mountain is behind it and the fence may
reach the foot of the slope but does not go round a hill. Straight sides, 5 or 6 corners, unequal sides, 7.2 to 7.5 km. Outlines 1 to 3 are kept unchanged.
`ex_site_c_new_outlines.m` draws a north-up top view and a 3D view for any outline (set `which_` to 1:6) and prints slope along the fence, slope inside, and
the highest point inside versus the fence. Fictional facility on real terrain. Terrain: Copernicus DEM; roads: OpenStreetMap contributors (ODbL);
imagery: Contains modified Copernicus Sentinel data.
