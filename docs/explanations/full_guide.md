# Geographic Digital Twin Toolbox: full guide

This is the long text of the toolbox (the short front page is `README.md`). An open-source MATLAB toolbox that turns a location into a simulation-ready geographic model.

Give it a centre and a radius (or a boundary file). It downloads the terrain and the roads, makes layers
(elevation, slope, distance to the nearest road), samples them along the boundary as a route table, and shows
the result as a realistic 3D view or as an interactive web page that works offline.

Written in MATLAB, namespace `+sitetwin`. The interactive viewer is a web page (three.js) that MATLAB writes.

## Install

Install the file `Geographic Digital Twin Toolbox.mltbx` (double click it in MATLAB, or use the Add-On Manager), or download the repository as a ZIP file and run `addpath(fullfile("<folder>","toolbox"))`. The path may contain spaces.

The offline tests: `buildtool test` in the repository folder.

Offline tests pass on R2022a, R2022b, R2024a and R2026a (GitHub Actions and a local run). The toolbox needs these products:

| Toolbox | Used for |
|---|---|
| Mapping Toolbox | reading and writing GeoTIFF files, map projections |
| Image Processing Toolbox | image resizing and filtering, distance transforms |
| Statistics and Machine Learning Toolbox | `addZones` only (k-means) |

Internet is needed only to download data the first time (terrain tiles, roads, imagery). Downloads are cached in
`fullfile(tempdir,"sitetwin_cache")` (change it with the `CacheDir` option). After `sitetwin.save` a site opens
with no internet.

## A 5-line example

```matlab
site = sitetwin.build(Center=[24.94 45.99], Radius=3000);   % terrain + roads + layers + route
site = sitetwin.addImagery(site);                           % optional, open satellite image
sitetwin.view3d(site);                                      % realistic 3D figure (Style="data" for layer colours)
sitetwin.viewer(site);                                      % interactive page (Mode="browser" for the browser)
sitetwin.save(site, "mysite.mat");                          % later: site = sitetwin.load("mysite.mat")
```

`toolbox/examples/ex_tuwaiq.m` does this for a cliff and writes figures, a page and `route.csv` into `figures/`.

## What you get

`site` is a struct: `boundary`, `terrain`, `roads`, `layers` (each with a name, a unit and values), `route`
(a table along the boundary: `s_m, lat, lon, elev_m, slope_deg, road_dist_m, road_dist_upper_bound, s3d_m`; `s_m` is the map distance, `s3d_m` the distance over the terrain surface),
`attribution`, and `imagery` if added.

| Function | Purpose |
|---|---|
| `sitetwin.build` | everything in one call |
| `boundary`, `terrain`, `roads`, `layers`, `route` | the single steps |
| `imagery`, `addImagery` | satellite image of the area (cached, never stored in the repository); `Provider="sentinel2"` = one recent cloud-free Sentinel-2 scene at 10 m |
| `view3d` | realistic or data-style 3D figure, light or dark, vertical exaggeration written on the figure |
| `viewer` | one HTML page: rotate, zoom, click for lat, lon, height and slope, layer overlay, vertical scale |
| `save`, `load` | keep a finished site in one file |

## The viewer

`sitetwin.viewer(site)` writes an HTML page and opens it in a MATLAB window (`uifigure` + `uihtml`) or, with
`Mode="browser"`, in your browser. The page contains the data and a local copy of Three.js, so it works by double
click with no internet. Left drag rotates, wheel or pinch zooms, right drag or two fingers move. Near the site the
full 30 m grid is used, further away a coarser grid. The camera cannot go under the ground.

## Your own layers and optional zones

```matlab
site = sitetwin.addLayer(site, "soil_moisture", Source="moisture.tif", Unit="m3/m3");   % grid, GeoTIFF, points or polygons CSV, or @(lat,lon)
site = sitetwin.addZones(site, Layers=["slope_deg" "road_dist_m"], Weights=[1 1], K=3);    % optional; numbers 1..K carry no meaning
```

`studies/ex_sudair_zones.m` reproduces the original Sudair score (boundary 32.3044 km, 29.0824 km2).

## Lines from OpenStreetMap (railway, road, power line)

```matlab
site = sitetwin.addLines(site, Type="railway", AsRoute=true);   % joins the ways, reports gaps, uses the line as the route
```

Ways whose ends are within 3 m are joined. A place where the data has no way is reported as a gap (never hidden); the
second track of a double line is listed as unlinked, not joined. The route then carries the distance along the line
(`s_m`) and a column `on_gap`. `toolbox/examples/ex_railway.m` runs it on the Haramain high-speed railway in Saudi Arabia.

## Sea floor (optional)

```matlab
site = sitetwin.addBathymetry(site, File="gebco_subset.nc", Attribution="<credit text of your file>");
```

Bathymetry is not shipped or downloaded: you give a GEBCO or ETOPO file (NetCDF or GeoTIFF) and its credit text. The layers
`seabed_depth_m`, `elevation_with_sea_m` and `coast_join_approx` are added; the join at the coast is approximate (30 m
terrain against a coarser file, and possibly different vertical datums), the resolution and datum are stored in
`site.bathymetry`. Tried on an open part of the Saudi Red Sea coast with ETOPO 2022 (`toolbox/examples/ex_coast.m`): 463 m x 428 m cells, heights relative to EGM2008 (as written in the file), the file's 0 m line is a median 320 m (90%: 1.5 km, maximum 2.1 km) from the OpenStreetMap shoreline, the 30 m terrain coast a median 20 m.

## Land cover, buildings, streams (all optional)
```matlab
site = sitetwin.addStreams(site);                 % drainage lines COMPUTED from the DEM (not observed)
site = sitetwin.addBuildings(site);               % OpenStreetMap footprints; height tag, else an ASSUMED default (6 m)
site = sitetwin.addLandcover(site);               % ESA WorldCover 10 m (downloads the 3 x 3 degree tile, 3 to 15 MB)
sitetwin.view3d(site, Landcover=true);         % streams and buildings are drawn when present; land cover on request
```
`view3d` and the offline viewer show them and print what they are: streams are computed (D8 on the 30 m DEM, unreliable on flat
ground and at the grid edge), buildings without a height tag have an ASSUMED height (warm colour, counted on the figure), land
cover is a 2021 classification (about 77 % overall accuracy). A site without buildings in OpenStreetMap says so. Nothing is
added unless you call these functions; the default results do not change.
Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover
consortium, CC BY 4.0 (DOI 10.5281/zenodo.7254221; licence read from the Zenodo record of the dataset).
Example: `toolbox/examples/ex_surface.m`.

## Viewshed (what is visible from a point)
```matlab
v = sitetwin.viewshed(site, [lat1 lon1; lat2 lon2], 5, 3000);   % eye 5 m above ground, range 3 km, two points
v.area_pct, v.route_pct                                          % % of the area inside the boundary / of the route length
[v, site2] = sitetwin.viewshed(site, obs, 5, 3000, Buildings=true);   % site2 has the layer visible_count
sitetwin.view3d(site2, ColorBy="visible_count", Points=obs, Note=v.note);
```
Line of sight over the 30 m Copernicus DEM (bilinear, every 15 m, curvature and refraction 0.13 optional), optionally blocked by
building footprints (5 m raster; the building an observer stands in is ignored). **Limit:** the DEM is a 30 m surface model, so
fences, poles, small rocks and relief narrower than about 30 m are not seen, and with `Buildings=true` buildings that are already
in the DEM are counted twice; on flat ground a few metres of DEM noise make the result speckled at low eye heights. Checked against a
wall with an analytic shadow edge, the horizon formula, reciprocity, and MATLAB's `viewshed` (about 99 % of the cells agree on
a made-up hilly terrain). Example: `toolbox/examples/ex_viewshed.m` (invented observer points only).

## Length over the ground
```matlab
r = sitetwin.length3d(site, "boundary");        % or "route", or any [lat lon] polyline
r.map_length_m, r.length3d_m, r.ratio            % map length next to the length over the terrain
```
The line is cut into pieces of at most 5 m (plus the places where it crosses a grid line, where the bilinear surface bends),
and the length is the sum of `sqrt(piece^2 + dz^2)` on the 30 m DEM. The route table has the same number in the new last column
`s3d_m` (`s_m` unchanged). **Limit:** the DEM smooths relief smaller than 30 m, so the true ground length is at least this large.
Example: `toolbox/examples/ex_length3d.m` (fence of Notional Site C: 11.591 km on the map, 11.625 km over the ground).

## Imagery at 10 m and how it is processed
`site = sitetwin.addImagery(site, Provider="sentinel2")` takes the newest scene of the last year that covers the whole box, has no no-data
pixel and at most 0.5 % cloud, cloud shadow or cirrus inside the box (scene classification layer). Only the pixels of the box are read
(HTTP byte ranges, a few MB). If no scene can be read the toolbox warns and uses the EOX mosaic. The same documented chain is applied to
every site (`sitetwin.internal.processImagery`): common gain (band ratios kept) -> contrast-limited tone curve (gain at most 1.9, range
0.08..0.96) -> colour follows the luminance -> unsharp mask (1 px, 0.5) clamped to the local 5 x 5 range, so there is no halo. Nothing is
invented: no upscaling, no AI, no painted texture. The viewer page shows the picture at its own size (never below 10 m per pixel unless
it is larger than 8192 pixels), with mipmaps and full anisotropic filtering, prints the image resolution on screen and stops the zoom
where one image pixel covers 5 screen pixels. The viewer lights the terrain from the sun of the scene.

**Sentinel-2 offset.** Processing baseline 04.00 and later add an offset of -0.1 to the reflectance. The Earth Search files already have it applied
(`earthsearch:boa_offset_applied`, and the catalogue still lists `offset: -0.1` in `raster:bands`; see Element84/earth-search issue 71, and the flag is
sometimes wrong). `sitetwin.internal.s2Offset` therefore decides from the pixels as well: if the darkest 0.1 % of the values are far below DN 1000 the
offset is already applied and 0 is used, otherwise the listed offset. If flag and pixels disagree the pixels win and a warning
`sitetwin:sentinel2:offsetFlag` is given. The decision and its reason are stored in `site.imagery.offsetDecision`,
old cached scenes are corrected when they are loaded, and every band is limited from below to a reflectance of 0.004 (noise level) so that no pixel has
a band at exactly zero.

## Export to KML and GeoJSON
```matlab
sitetwin.export(site, "site.geojson");                              % boundary + route (+ zones if computed)
sitetwin.export(site, "site.kml", Points=T, Name="my site");        % T: table with lat, lon (+ name, other columns)
```
GeoJSON (RFC 7946, lon,lat,height; the boundary polygon is written counter-clockwise) or KML 2.2, chosen by the extension. Items:
boundary (Polygon with length and area), route (LineString with the DEM heights, map and ground length), your points, zones
(the squares as Polygons and the boundary runs as LineStrings; zone numbers carry no meaning). The attribution of the data is stored
in the file; imagery is never exported. The tests write both formats and read them back with `jsondecode`, an XML parser, MATLAB's
`readgeotable` and Python's standard library. Example: `toolbox/examples/ex_export.m`.

## Example: Notional Site C (fictional facility on real terrain)

`studies/site_c/` holds a made-up fenced facility on real terrain (fictional facility on real terrain; nothing is built): three hand-drawn fence outlines, the pictures, `ex_site_c.m` for the outputs (length, area, terrain, slope, road distance, route file, elevation profile, 300 dpi figure, offline viewer) and `ROUTE_CSV.md`, which says what a reader of the route file needs. Comparison with the original code: `comparison/`.

## Photo look, proof of your own files, virtual survey

- `sitetwin.view3d(site, Style="photo")` and `sitetwin.viewer(site, Style="photo")`: a photograph look of the same data (very weak shading, because the picture already holds real shadows; sky, light haze, a 33 degree lens, a
  low aerial view, no lines or labels at the start, vertical scale 1). The camera stays far enough that one image pixel covers at most 2 screen pixels; closer than that the picture says on screen that the data ends there.
  For less sharpening of Sentinel-2 use `addImagery(site, Provider="sentinel2", SharpenAmount=0.15)`.
- `studies/proof/`: option 2 proven on Mount Mitchell, North Carolina (a natural mountain with trees) with free NAIP 0.6 m aerial imagery (taken 2022-09-21) and the USGS 3DEP 1 m lidar terrain
  (collected 2017); both are US Government data in the public domain (USGS asks for credit). About 63 MB for the 2 km x 2 km box are downloaded once outside the repository; nothing is committed.
  The figure (`ex_proof_figure_mitchell.m`) shows the same camera with option 1 and option 2. `ex_proof_option2.m` (El Capitan, California) is kept only as the example of the steep-wall limit;
  `proof_candidates.m` measured the slope of the candidate places (rule: no military, radar or security site).
- `studies/virtual_survey/`: five short scripts (question at the top, answer at the end, one 300 dpi figure each). `studies/streams_vs_osm.m`: computed streams against OpenStreetMap waterways, both directions.
- `sitetwin.viewshed`: cells with no elevation are "unknown", never "visible", and are left out of the percentages. `sitetwin.export(..., Note=...)` keeps a label such as "fictional facility on real terrain" in the file;
  GeoJSON heights are metres above the EGM2008 geoid (Copernicus DEM), KML has no heights (clampToGround). `sitetwin.addBuildings(..., MaxAreaM2=...)` leaves out compounds drawn as one huge polygon.

## What it can and cannot do

Everything works by default with free, open data and no account or key. Your own files and an outside provider are options.

| | 1. Open data (default) | 2. Your own files | 3. Outside provider (your own key, viewer only) |
|---|---|---|---|
| What you need | nothing (internet to download once) | a georeferenced image (for example an aerial orthophoto) and, if you have one, a terrain GeoTIFF | your own key from the provider, pasted into the page |
| Detail | image 10 m per pixel (Sentinel-2; see the line below the table), terrain 30 m (Copernicus DEM) | whatever your files have, down to 1 m or finer | what the provider serves |
| Internet | to download once, then offline | offline | needed every time the page is used |
| Licence | open licences, credit is printed on every picture (Sentinel-2, Copernicus DEM, OpenStreetMap ODbL, ESA WorldCover CC BY 4.0) | yours: you give the credit text and it is printed | the provider's terms and prices apply; these images are not saved in site files or exports |
| Limits | smooth cliffs, coarse pixels | covers only the place of your files; clear errors if the place, the coordinate system or the coverage do not fit | off by default; without a key the page says what is missing and shows the open imagery |

**Default image source.** The image is Sentinel-2 at 10 m. A call without `Provider` uses the EOX cloudless Sentinel-2 mosaic (made from 2016 data); `Provider="sentinel2"` fetches one recent Sentinel-2 scene instead (its date is printed in the credit), and the examples `ex_imagery_s2`, `ex_proof_option2`, `site_c/ex_notional_layouts` and `site_c/ex_site_c_new_outlines` and the saved sites behind the review pictures and `NUMBERS.md` use that recent scene. The examples `ex_surface`, `ex_tuwaiq` (unless `provider="sentinel2"` is set before running it), `ex_coast`, `site_c/ex_site_c` and `site_c/ex_site_c_outlines` use the EOX mosaic.

What it cannot do:

- 30 m terrain smooths cliffs: a vertical wall becomes a steep slope over one or two cells, so its height and steepness are wrong.
- Satellites and aircraft look straight down: they do not see a cliff face. A picture taken from above is stretched on a steep wall by 1/cos(slope): 1.4 times at 45 degrees, 3.9 at 75 degrees, 11.5 at 85 degrees. Even with 0.5 m imagery and 1 m terrain (El Capitan, California: 0.6 m NAIP and 3DEP lidar) a granite wall shows stretched ground colour, and no blur or invented texture is added. On a place whose 95th-percentile slope is under 45 degrees the stretching stays below 1.4 times on at least 95 % of the ground.
- Buildings often have an assumed height (a warm colour marks them); OpenStreetMap only has a height where someone entered it.
- Streams are computed from the terrain (flow over the surface), not observed; small or man-made channels can be missing or wrong.
- Road data can be incomplete: OpenStreetMap is made by volunteers and some roads and tracks are missing.
- Fine open data (sub-metre images, 1 m terrain) exist only in some countries, for example the United States (NAIP and 3DEP); elsewhere use your own files.

The same text is in the viewer under the button "About the data" (it is read from `resources/about_data.md`).

## Other limits

(The limits of terrain, images, buildings, streams and roads are in the table above, "What it cannot do".)

- Road distance is exact for the roads that were downloaded. A road beyond the searched area is not seen, so
  such cells are flagged as upper bounds (`upper_bound`).
- Buildings and trees are part of the surface model. For finer terrain pass your own GeoTIFF (geographic CRS, north-up, no gaps):
  `sitetwin.terrain(..., TerrainFile="file.tif", TerrainAttribution="...")`.
- DEM tiles are supported from 86 degrees south to 86 degrees north, and not across the antimeridian (180th meridian). Above 50 degrees the east-west spacing of the source is 1.5 to 10 arc-seconds and the toolbox resamples it linearly onto the 1 arc-second grid: this does not add detail (`terrain.native_dlon_deg` keeps the real spacing). See [Copernicus tiles](../reference/data_sources.md#copernicus-dem-tile-layout-and-latitude).
- OpenStreetMap servers (Overpass) are sometimes busy; the toolbox retries, then builds the site without roads and
  warns. `RoadsFile` loads a saved Overpass answer for offline use.

## Data sources and licences

- Land cover (optional): ESA WorldCover 2021 v200, CC BY 4.0, credit printed on figures and in the viewer.
- Buildings (optional): OpenStreetMap contributors, ODbL.
| Data | Source | Licence / condition |
|---|---|---|
| Terrain | Copernicus DEM GLO-30, AWS Open Data | free, keep the Copernicus attribution (printed on every figure) |
| Roads | OpenStreetMap contributors | ODbL, keep the attribution |
| Imagery (what a call without `Provider` gives) | Sentinel-2 cloudless 2016 by EOX IT Services GmbH, contains modified Copernicus Sentinel data 2016 | CC BY 4.0 |
| Imagery (`Provider="sentinel2"`: the recent scene, used where the default image source paragraph says so) | One Sentinel-2 L2A scene (bands B04, B03, B02) read from the AWS Open Data archive through the Earth Search catalogue; the scene date is printed in the credit: "Contains modified Copernicus Sentinel data <year>" | free, full and open (Sentinel Data Legal Notice) |
| Imagery (optional, own key, browser only) | Online viewer tile providers, for example Esri with the user's own key | the provider's terms and prices apply; not stored in site files |
| Viewer | Three.js r147 | MIT (`resources/viewer/LICENSE_three.txt`) |

Satellite imagery and terrain tiles are never committed to this repository. The toolbox itself is MIT licensed
(see `license.txt`).
