# Virtual survey: five questions, five short scripts

Each script is at most about 25 lines of your own code: the question is at the top, the answer is printed at the end, and one 300 dpi figure goes to `figures/`
(ignored by git). Define `cacheDir` before running to reuse downloaded data. Everything is open data (Copernicus DEM, OpenStreetMap, Sentinel-2, ESA WorldCover); no key.
Computed streams are computed from the 30 m terrain, not observed. "Notional Site" is a fictional facility on real terrain (outline 5, Layout B).

| script | question |
|---|---|
| `q1_ground_vs_map_length.m` | How much longer is the boundary over the ground than on the map? |
| `q2_seen_from_points.m` | What share of the fence is seen from three given points? |
| `q3_streams_cross_boundary.m` | Where do computed streams cross the boundary? |
| `q4_steep_and_far_from_road.m` | Which parts of the boundary are steep, or far from a road? (a mountain site) |
| `q5_landcover_along_boundary.m` | What land cover does the boundary run through? |
