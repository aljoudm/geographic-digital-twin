# Notional Site C: fictional facility on real terrain

An example site for the library: a made-up fenced facility (nothing is built, no real facility is meant or copied) on a real mountain edge and plain.
Coordinates are given only as precisely as the example needs (4 decimals, about 10 m).

- `outline_1.csv`, `outline_2.csv`, `outline_3.csv`: three different hand-drawn fence outlines on the same terrain (row 1 = main gate, then the corners clockwise).
- `make_outlines.m`: the vertex lists and how the files are made. `fence_stats.m`: corners, sides, steepest slope.
- `ex_site_c_outlines.m`: a top view and a 3D picture of each outline. `ex_site_c.m`: all outputs for one outline (default 1).
- `ROUTE_CSV.md`: the columns of the route file, its start point and direction.

Terrain: Copernicus DEM GLO-30. Roads: OpenStreetMap contributors, ODbL. Imagery in the pictures: Sentinel-2 cloudless by EOX IT Services GmbH (CC BY 4.0).
