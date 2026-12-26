# Function reference

Made from the help text of the functions by `buildUtilities/generateFunctionReference.m`. Do not edit by hand.

- [sitetwin.about](#about)
- [sitetwin.addBathymetry](#addbathymetry)
- [sitetwin.addBuildings](#addbuildings)
- [sitetwin.addImagery](#addimagery)
- [sitetwin.addLandcover](#addlandcover)
- [sitetwin.addLayer](#addlayer)
- [sitetwin.addLines](#addlines)
- [sitetwin.addRoads](#addroads)
- [sitetwin.addStreams](#addstreams)
- [sitetwin.addZones](#addzones)
- [sitetwin.boundary](#boundary)
- [sitetwin.build](#build)
- [sitetwin.demo](#demo)
- [sitetwin.export](#export)
- [sitetwin.imagery](#imagery)
- [sitetwin.layers](#layers)
- [sitetwin.length3d](#length3d)
- [sitetwin.load](#load)
- [sitetwin.roads](#roads)
- [sitetwin.route](#route)
- [sitetwin.save](#save)
- [sitetwin.terrain](#terrain)
- [sitetwin.view3d](#view3d)
- [sitetwin.viewer](#viewer)
- [sitetwin.viewshed](#viewshed)

## about

```text
ABOUT  Name and version of the Geographic Digital Twin Toolbox.

   Syntax:
   info = sitetwin.about() returns a structure with the fields name, version and release. Without an output argument it prints one line.

   Description:
   The version number is kept in one place only: the line "% Version X.Y.Z" in toolbox/Contents.m (semantic versioning).

   Inputs:
     (none)

   Outputs:
     info  structure: name (text), version (text X.Y.Z), release (text); printed as one line when no output is requested.

   Example:
       sitetwin.about

   Limits:
     Reads the version from toolbox/Contents.m.

   See also: sitetwin.build, sitetwin.save.
```

## addBathymetry

```text
ADDBATHYMETRY  Optional: sea-floor depth from a bathymetry file YOU provide (GEBCO or ETOPO, NetCDF or GeoTIFF).

   Syntax:
   site = sitetwin.addBathymetry(site, File="gebco_2023_n24_s23_w37_e39.nc", Attribution="<text required by the provider>")
   site = sitetwin.addBathymetry(site, File="ETOPO_2022_v1_15s_N30E030_surface.tif", Attribution="...", Datum="mean sea level")

   Description:
   Nothing is downloaded. The library does not ship bathymetry; the file is yours, and so is the attribution text
   (GEBCO and ETOPO ask for credit; give the wording from the product page).

   File formats: NetCDF with a 2-D height variable (GEBCO: "elevation" with lon and lat; Variable= picks another one) or
   a GeoTIFF in a geographic CRS. Heights are metres, positive up, negative below the sea surface.

   Layers added (all on the terrain grid):
     seabed_depth_m        [m]  depth of the sea floor below the datum, on cells that the Copernicus terrain shows as sea
                                (height <= 0); NaN on land.
     elevation_with_sea_m  [m]  Copernicus height on land, the file's height on sea cells (negative below the datum).
     bathymetry_file_m     [m]  the file's own heights resampled to the grid (land and sea).
     coast_join_approx     [1]  1 where the join of the two sources is APPROXIMATE: within CoastBand metres (default: 3 cells of the file, the size of the file's coastline error measured on a real coast, see examples/ex_coast.m)
                                of the coastline of the terrain (measured from the coastline cells: uncertain by about
                                one terrain cell), and wherever the two sources disagree about land and sea;
                                0 elsewhere.
   site.bathymetry: file, source resolution in metres (cell size of the file, from its own grid), vertical datum text,
   CoastBand, attribution, fractions. The terrain itself (site.terrain.Z) is not changed.

   Vertical datum: taken from the file itself (NetCDF attribute vertical_datum; GeoTIFF description such as
   "Topography-Bathymetry; EGM2008 height") when it states one; otherwise
   from Datum=. If neither exists the text says "not stated in the file". Copernicus GLO-30 heights are above the
   EGM2008 geoid; the sea-floor heights are relative to the datum of your file (normally mean sea level), so the two
   differ slightly and the join is approximate by that amount as well as by the different resolutions
   (30 m terrain, hundreds of metres for the bathymetry).

   Inputs:
     site  site structure.
     File  text: GEBCO or ETOPO file (NetCDF or GeoTIFF) that you provide. Required.
     Attribution  text, default "": the credit the provider asks for; printed on figures.
     Datum  text, default "": vertical datum of the file, kept as a note.
     Variable  text, default "": name of the height variable in a NetCDF file.
     CoastBand  metres, default: two cells of the file: width of the band where the coast join is marked approximate.

   Outputs:
     site  the site with site.bathymetry (file, cell_m, grid, datum, coastBand_m, attribution, seaFraction and approxFraction [0 to 1], coverage) and the layers seabed_depth_m [m], elevation_with_sea_m [m], bathymetry_file_m [m] and coast_join_approx [1].

   Example:
       site = sitetwin.addBathymetry(site, File="gebco_tile.nc", Attribution="GEBCO Compilation Group (2023) GEBCO 2023 Grid");   % needs: your own bathymetry file

   Limits:
     Works on a site with no land: terrain tiles that are entirely sea are filled with 0 m (sitetwin.terrain, option AllowOpenSea), and the depth comes from your file; nothing in those cells is measured by the terrain. Tides and waves are not modelled, and the depth is only as fine as your file (hundreds of metres). The library ships no bathymetry. Coarse files (about 400 m or 15 arc seconds) give a coarse coast. The join of terrain and bathymetry is marked approximate within CoastBand.

   See also: sitetwin.view3d, sitetwin.addImagery, sitetwin.build
```

## addBuildings

```text
ADDBUILDINGS  Building footprints from OpenStreetMap (Overpass), with a height for each: the height tag if there is one.

   Syntax:
   site = sitetwin.addBuildings(site)                    footprints in the boundary box plus 500 m
   site = sitetwin.addBuildings(site, MarginM=1000, DefaultHeight=8)
   site = sitetwin.addBuildings(site, BuildingsFile="saved.json")    a saved Overpass answer instead of the internet

   Description:
   Height of each building, in this order:
     "tag"                       the OSM height tag (a number, metres; "12", "12.5", "12 m" are read)
     "levels [ASSUMED 3 m/level]"   building:levels x LevelHeight (default 3 m): an ASSUMPTION
     "default [ASSUMED]"         DefaultHeight (default 6 m): an ASSUMPTION, used when neither tag exists or the tag is not a number
   Every assumed height is marked in height_source and counted; figures and the viewer print the count.
   MaxAreaM2 (default Inf = nothing left out): footprints larger than this are not kept (a walled compound drawn as one polygon is not one building);
   site.buildings.leftOut lists their ids and the note says how many.

   Output site.buildings: footprints (struct array: id, lat, lon, height_m, height_source, kind), count, nTag,
   nLevels, nDefault, bbox, available, fromCache, endpoint, default_height_m, level_height_m, attribution, note.
   Footprints that are not closed or have fewer than 3 vertices are dropped. Only buildings mapped as ways are read:
   buildings mapped as multipolygon relations (large or complex ones) are NOT included, and parts (building:part)
   are not read. OpenStreetMap is incomplete in many places (in a desert it may hold no building at all).
   If the server cannot be reached a warning is given and the list is empty (available=false).

   Inputs:
     site  site structure.
     MarginM  metres, default 500: how far beyond the boundary box buildings are read.
     DefaultHeight  metres, default 6: height used when a building has no height and no levels (assumed).
     LevelHeight  metres per level, default 3 (assumed).
     BuildingsFile  text, default "": a saved Overpass answer, so that nothing is downloaded.
     MaxAreaM2  square metres, default Inf: larger footprints are left out.
     CacheDir [text, default: sitetwin_cache in the temporary folder], Endpoints, MaxAttempts [count, 2], RetryPause [s, 3], Timeout [s, 60], UseCurl [true], Verbose [true]: download settings and messages.

   Outputs:
     site  the site with site.buildings: footprints (id, lat, lon, height_m, height_source, kind), count, nTag, nLevels, nDefault, leftOut, attribution, note.

   Example:
       site = sitetwin.addBuildings(site, MarginM=500);   % needs: internet
       disp(site.buildings.nTag)

   Limits:
     Buildings that are mapped as multipolygon relations are not read. Assumed heights are marked as such. OpenStreetMap is made by volunteers and is not complete.

   See also: sitetwin.addLines, sitetwin.viewshed, sitetwin.view3d
```

## addImagery

```text
ADDIMAGERY  Download satellite imagery for a site and store it in site.imagery (so that save/load keep it).

   Syntax:
   site = sitetwin.addImagery(site)                    open imagery (Sentinel-2 cloudless, CC BY 4.0)
   site = sitetwin.addImagery(site, Provider="sentinel2")   one recent cloud-free Sentinel-2 scene at 10 m (falls back to EOX)
   site = sitetwin.addImagery(site, File="ortho.tif", Attribution="Imagery: ...")   your own georeferenced image (option 2);
        together with sitetwin.terrain(..., TerrainFile=...) the site can be 1 m or finer. Errors: no CRS, wrong place, partial cover.
   site = sitetwin.addImagery(site, Provider="none")   remove the imagery
   site = sitetwin.addImagery(site, Contrast="strong")   display contrast: luminance stretched between its 1st and 99th percentile, colour ratios kept
        (default "natural" = the picture as it is). ContrastLimits=[lo hi] fixes the limits for pictures that are compared. Picture only, no number changes.
   If the download fails a warning is given and site.imagery stays empty.

   Inputs:
     site  site structure.
     Provider  "eox" (default), "sentinel2", "file" or "none".
     File  text, default "": your own georeferenced image (then Provider is "file").
     Attribution, Licence  text: credit and licence of your own file; printed on figures.
     MetresPerPixel  metres, default: 10 for the open providers.
     SharpenAmount  0 to 1, default 0.5: strength of the Sentinel-2 sharpening.
     Contrast  "natural" (default) or "strong": display contrast only, no number changes.
     ContrastLimits  [lo hi] luminance (0 to 1), default [] : fixed limits for "strong", so that pictures can be compared.
     CacheDir, Verbose: as for the other download functions.

   Outputs:
     site  the site with site.imagery (rgb, bbox, provider, attribution, licence, mPerPixel, contrast, scene, ...). If the download fails, a warning is given and site.imagery stays empty.

   Example:
       site = sitetwin.addImagery(site, Provider="eox");   % needs: internet
       f = sitetwin.view3d(site);

   Limits:
     10 m per pixel for the open providers: no detail below that. Pictures from above are stretched on steep walls. Your own file must have a coordinate system and cover the site.

   See also: sitetwin.imagery, sitetwin.view3d, sitetwin.viewer
```

## addLandcover

```text
ADDLANDCOVER  Land cover of the site from ESA WorldCover (10 m, 11 classes, open data, CC BY 4.0).

   Syntax:
   site = sitetwin.addLandcover(site)                       downloads the 3 x 3 degree tile(s) (about 3 to 15 MB each, cached)
   site = sitetwin.addLandcover(site, File="tile.tif")      a WorldCover GeoTIFF you already have (no download); a list of files is allowed

   Description:
   Source: ESA WorldCover 2021 v200, https://esa-worldcover.org, DOI 10.5281/zenodo.7254221. Licence CC BY 4.0 (checked on the
   Zenodo record of the dataset); the credit "(c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data
   (2021) processed by ESA WorldCover consortium" is added to site.attribution and printed on figures and in the viewer.
   Tiles: s3://esa-worldcover/v200/2021/map/ESA_WorldCover_10m_2021_v200_<N|S><lat>_<E|W><lon>_Map.tif (public, no key).

   Output site.landcover: codes (uint8, the 10 m raster cut to the terrain box), lat, lon (vectors of the pixel centres),
   classes (table: code, name, colour, area_km2_in_grid, percent_in_grid, percent_in_boundary), source, year, version,
   attribution, note. And the layer site.layers.landcover_class on the terrain grid (the class of the 10 m pixel that is
   nearest to the middle of each terrain cell; unit "class code"; origin "derived"). The layer is a code, not a quantity: do
   not interpolate it.

   LIMITS: WorldCover is a classification made by a model from Sentinel-1 and Sentinel-2 images of 2021; its global
   overall accuracy is about 77 %% (about 74 %% for the 2020 version, see the product validation report) and it is less
   accurate for bare/sparse ground, shrubland and in arid regions. "Built-up" means the class of the map, not a
   building survey. The 10 m pixels are not aligned with the 30 m DEM cells.

   Inputs:
     site  site structure.
     File  text or list of texts, default: none: WorldCover GeoTIFF files that you already have (then nothing is downloaded).
     CacheDir [text], Verbose [true]: as for the other download functions.

   Outputs:
     site  the site with site.landcover (codes of 10 m pixels, lat, lon, classes table with areas in km2 and percent, source, year, version, attribution) and the layer landcover_class.

   Example:
       site = sitetwin.addLandcover(site);   % needs: internet
       disp(site.landcover.classes(:, ["name" "percent_in_boundary"]))

   Limits:
     A classification made by a model (overall accuracy about 77 %); weaker for bare ground, shrubland and arid regions. "Built-up" is a map class, not a building survey. The layer is a class code: do not interpolate it.

   See also: sitetwin.addStreams, sitetwin.view3d, sitetwin.layers
```

## addLayer

```text
ADDLAYER  Add your own layer (a measured or derived fact with a unit) on the terrain grid of a site.

   Syntax:
   site = sitetwin.addLayer(site, "soil_moisture", Source=S, Unit="m3/m3")

   Description:
   Source is one of
     struct(Z, lat, lon)      a regular grid (lat and lon vectors, either direction); resampled bilinearly to the
                              terrain grid; NaN outside the grid.
     "file.tif"               GeoTIFF with a geographic CRS (lat/lon degrees); same resampling. A projected file is refused.
     "points.csv"             columns lat, lon, value: each cell takes the nearest point if it lies within MaxDistance
                              metres, else NaN. Method="linear" interpolates between points (NaN outside their hull).
     "polygons.csv"           columns polygon_id, lat, lon, value: the value of the polygon a cell is inside, NaN outside.
                              Where polygons overlap the LATER polygon wins and a warning says so.
     @(lat, lon) ...          function handle; called once with two arrays of the grid size, must return the same size.
   Unit is required ("1" for dimensionless). Name must be a valid variable name and not used yet (use Replace=true to
   overwrite a layer you added yourself). Description is stored; the source is recorded in it.

   The layer is stored as site.layers.(name) with fields name, unit, values, origin ("user"), description.
   Distances for points use the flat local frame of sitetwin.layers (111195 m per degree of latitude).

   Inputs:
     site  site structure.
     name  text: name of the layer (letters, digits, underscores, starting with a letter).
     Source  a grid structure (Z, lat, lon), a GeoTIFF file name, or a CSV file name with columns lat, lon, value. Required.
     Unit  text, default "": unit of the values.
     Description  text, default "".
     MaxDistance  metres, default 1000: for point files, the farthest a cell may be from a point.
     Method  "nearest" (default) or "linear" for point files.
     Replace  true or false, default false: allow replacing a layer of the same name.

   Outputs:
     site  the site with site.layers.<name>: name, unit, values (on the terrain grid, NaN where there is no value), origin, description.

   Example:
       t = site.terrain;
       S = struct('Z', magic(3), 'lat', linspace(min(t.lat), max(t.lat), 3), 'lon', linspace(min(t.lon), max(t.lon), 3));
       site = sitetwin.addLayer(site, "my_value", Source=S, Unit="1");
       disp(site.layers.my_value.unit)

   Limits:
     Grids are resampled bilinearly; the values outside your data are NaN. A GeoTIFF in a projected coordinate system is refused.

   See also: sitetwin.layers, sitetwin.addZones, sitetwin.view3d
```

## addLines

```text
ADDLINES  Lines from OpenStreetMap (railway, road or power line) in the area of the site, joined into one line.

   Syntax:
   site = sitetwin.addLines(site, Type="railway")
   site = sitetwin.addLines(site, Type="railway", Name="Haramain", AsRoute=true)
   site = sitetwin.addLines(site, Type="powerline", LinesFile="saved.json")

   Description:
   Type: "railway" (railway=rail; sidings, yards and spurs left out unless Service=true), "road" (main roads: motorway
   to tertiary and their links) or "powerline" (power=line). Name keeps only ways whose name, name:en, ref or operator
   contains the text (case ignored). The ways come from the Overpass API (a cache is used; LinesFile reads a saved
   Overpass JSON answer "out geom tags;" instead of the internet). Ways that leave the area are returned whole.

   Joining: two way ends closer than JoinTol metres (default 3) are the same point. Connected ways become a chain. If a
   chain branches, the longest path between two of its ends is kept and the other ways are listed as unused. Chains are
   then linked end to end, starting from the longest chain, as long as the next chain starts within GapMax metres
   (default 2000). Every such link is a GAP (a place where the data has no way): it is reported, never hidden. Chains
   that run alongside the line already built (more than half of their points within ParallelM metres, default 300:
   the second track of a double line) are NOT linked: a line must not double back. They and any chain that is too far
   to link are listed in unlinked.

   Result: site.lines.<Type> with
     ways      table of the downloaded ways (id, name, ref, operator, service, length_m)
     chains    struct array: ways (ids), lat, lon, length_m
     line      the linked line: lat, lon, s_m (distance along it, haversine, sphere 6371008.8 m), gapAfter (true where
               the segment to the next vertex is a straight gap), length_m, gap_m (total length of the gaps)
     gaps      table: from_chain, to_chain, gap_m, lat, lon (where the gap starts)
     unlinked  chains left out (index and length), unused  ways dropped from branches
   AsRoute=true makes the line the route of the site (open line, Step metres apart, with the layer values and the column
   on_gap). The route is the LONGEST CHAIN only, unless BridgeGaps=true, which crosses the gaps with straight lines
   (flagged with on_gap). Parts of the line outside the terrain grid are cut off, and the warning says how much.

   Inputs:
     site  site structure.
     Type  "railway", "road" or "powerline". Required.
     Name  text, default "": keep only ways whose name, reference or operator contains this text.
     Service  true or false, default false: include sidings and yards (railway).
     JoinTol  metres, default 3: ends closer than this are joined.
     GapMax  metres, default 2000: the longest gap that is reported as a gap.
     ParallelM  metres, default 300: parallel lines closer than this are treated as one.
     LinesFile  text, default "": a saved Overpass answer.
     AsRoute  true or false, default false: use the joined line as the route of the site.
     BridgeGaps  true or false, default false: close gaps by straight pieces.
     Step  metres, default 20: spacing of the route points.
     CacheDir [text, default: sitetwin_cache in the temporary folder], Endpoints, MaxAttempts [count, 2], RetryPause [s, 3], Timeout [s, 60], UseCurl [true], Verbose [true]: download settings and messages.

   Outputs:
     site  the site with site.lines.<type>: ways, chains, joined line with its length, gaps, attribution. With AsRoute=true also site.route.

   Example:
       site = sitetwin.addLines(site, Type="railway");   % needs: internet

   Limits:
     OpenStreetMap is not complete; gaps are reported, never hidden. A joined line is only as good as the ways.

   See also: sitetwin.roads, sitetwin.length3d, sitetwin.route
```

## addRoads

```text
ADDROADS  Add the roads (OpenStreetMap) to a site that was built without them, and make the road distance layer.

   Syntax:
   site = sitetwin.addRoads(site)
   site = sitetwin.addRoads(site, RoadsFile="roads.json")     a saved Overpass answer, no internet

   Description:
   Use it after sitetwin.build(..., Roads=false), which is quick because it does not wait for the road server. The result is
   the same as a build with roads: the same road list, the same road_dist_m layer and the same route table (with the column
   road_dist_m). It also works on a site that has roads already: they are replaced. Run it before sitetwin.addZones: zones are
   made from the layers and the route, and a site with zones is refused.

   Inputs:
     site  site structure made by sitetwin.build.
     Classes  "major" (default: the classes the site was built with), "all" or a list of OpenStreetMap highway classes.
     RoadsFile  text, default "": a saved Overpass answer (no download).
     MaxRoadDistM  metres, default: the value the site was built with: upper limit of the road distance layer.
     MarginM  metres, default: RoadSearchM of the build: roads are read this far beyond the terrain grid.
     CacheDir, Endpoints, MaxAttempts, RetryPause, Timeout, UseCurl, Verbose: as for sitetwin.roads.

   Outputs:
     site  the site with site.roads, the layer road_dist_m [m], the column road_dist_m of site.route and the credit of OpenStreetMap.

   Example:
       site = sitetwin.build(Center=[24.94 45.99], Radius=3000, Roads=false);   % needs: internet
       site = sitetwin.addRoads(site);                                           % needs: internet

   Limits:
     If no server answers, a warning is given and the site keeps no roads. OpenStreetMap is made by volunteers and is not complete.

   See also: sitetwin.build, sitetwin.roads, sitetwin.layers
```

## addStreams

```text
ADDSTREAMS  Drainage lines COMPUTED from the terrain grid (not observed): where the water would run if it ran over the DEM.

   Syntax:
   site = sitetwin.addStreams(site)                        channels draining at least 0.5 km2
   site = sitetwin.addStreams(site, Threshold=0.1)         Threshold: upstream area [km2] from which a cell is a channel

   Description:
   Method (D8): depressions of the DEM are filled (imfill), every cell sends its water to the lowest of its 8 neighbours
   (steepest descent; flat ground is resolved by walking towards the cells that can drain), and the upstream area of
   every cell is the number of cells that drain through it times the cell area (flat local frame of sitetwin.layers).
   Cells at or above Threshold are channels; they are joined into lines from every source down to a junction or the
   edge of the grid.

   Output: site.streams with fields
     lines             struct array: lat, lon (column vectors), up_km2 (upstream area at every vertex)
     threshold_km2, cell_km2, nChannelCells, length_km (sum of the channel pieces)
     computed (true), note (text to print wherever the lines are shown), method
   and a layer site.layers.upstream_area_km2 (origin "computed") on the terrain grid.

   LIMITS, stated honestly:
    - These lines are computed from a 30 m surface model. They are NOT a survey of where water flows. A wadi that
      is wider or narrower than the grid, embankments, culverts, buildings and trees in the DEM, and the 1 to 2 m
      noise of the DEM all change them.
    - On flat ground (plains) the direction of the lines depends on small DEM errors and on the flat-area rule; do not
      trust the lines there.
    - Water that comes from outside the grid is not counted: upstream areas near the edge are too small (the
      grid edge cuts the catchments). Small catchments next to the edge may be missing.
    - Nothing is known about whether the channel holds water.

   Inputs:
     site  site structure.
     Threshold  square kilometres, default 0.5: upstream area above which a cell is a channel.

   Outputs:
     site  the site with site.streams (lines, threshold_km2, cell_km2, nChannelCells, length_km, computed, method, note) and the layer upstream_area_km2 [km2].

   Example:
       site = sitetwin.addStreams(site);
       disp(site.streams.nChannelCells)

   Limits:
     Cells filled with sea level (terrain tiles that are entirely sea) are left out: upstream_area_km2 is NaN there and a warning is given. Streams are computed from the 30 m terrain, not observed. Small and man-made channels can be missing or wrong. The threshold is not tuned to any place.

   See also: sitetwin.addLandcover, sitetwin.view3d, sitetwin.layers
```

## addZones

```text
ADDZONES  Optional: split the boundary into square cells and give every cell a number 1..K. Off by default.

   Syntax:
   site = sitetwin.addZones(site, Layers=["slope_deg" "road_dist_m"], Weights=[1 1], K=3)
   site = sitetwin.addZones(site, Labels="my_label_layer")

   Description:
   The zone numbers have NO meaning attached. With a score, zone 1 simply has the smallest cell scores.
   Cells (as in the method this is generalised from): squares of side CellSize [m] that the boundary crosses;
   a cell whose boundary length is under MergeFrac*CellSize is merged into the neighbour that continues the boundary.

   Own score:  every chosen layer is scaled to 0..1 with Scale ([lo hi] per layer, values clipped; default = min and
               max over the site), combined with Weights (normalised to sum 1), smoothed with a Gaussian of Smooth
               grid cells (default 0 = none), and the cell score is the Percentile (default 90) of the grid values
               inside the cell. K-means (K groups, default 3) on the cell scores gives the zones; the thresholds are
               the midpoints between sorted centres. Seed and Replicates control k-means (a local random stream is
               used: the global random stream is not changed).
   Own labels: Labels="layer_name" (a user layer of integer labels): each cell takes the most frequent label
               inside it; the zone number is that label.
   Step [m] (default 5) is the spacing of the boundary pieces used to measure lengths.

   site.zones: cells (table: id, lat, lon, length_m, score, zone), k, centres, thresholds, params, pieces (struct with
   the cell id of every boundary piece), squares. If a route exists, it gets a column "zone" (nearest boundary piece).

   Inputs:
     site  site structure.
     Layers  list of layer names, default none: layers that make the score.
     Weights  numbers, default equal weights.
     Scale  scaling of each layer before the score, default none.
     Smooth  cells, default 0: Gaussian smoothing of the score.
     Percentile  0 to 100, default 90: percentile of the score in each square.
     K  integer of 2 or more, default 3: number of zones.
     Seed  number, default 20261123: seed of the k-means start (the global random stream is not touched).
     Replicates  integer, default 50: k-means restarts.
     CellSize  metres, default 250: side of the squares.
     MergeFrac  default 0.25: small boundary pieces are merged into a neighbour.
     Step  metres, default 5.
     Labels  text, default "": use an existing layer of labels instead of a score.

   Outputs:
     site  the site with site.zones (cells, k, centres, thresholds, params, squares, length_km, note) and a zone column in site.route.

   Example:
       site = sitetwin.addZones(site, Layers="slope_deg", K=3);
       disp(site.zones.k)

   Limits:
     Zone numbers carry no meaning. Needs the Statistics and Machine Learning Toolbox (k-means). The squares depend on the origin of the local frame.

   See also: sitetwin.addLayer, sitetwin.layers, sitetwin.export
```

## boundary

```text
BOUNDARY  Site boundary as a closed ring, with length and area.

   Syntax:
   b = sitetwin.boundary(Boundary="site.csv")          CSV with columns lat, lon (header optional)
   b = sitetwin.boundary(Boundary=ringNx2)              matrix, columns [lat lon] in degrees
   b = sitetwin.boundary(Center=[lat lon], Radius=3000) circle of Radius metres (NPoints vertices)

   Description:
   A CSV with a header may use the column names lat/latitude and lon/lng/longitude in any order.
   Without a header the first two columns are taken as lat, lon.

   Output fields: ring (closed Nx2 [lat lon]), lat, lon (column vectors), bbox [S W N E],
   centre [lat lon] (middle of the bbox), length_km (haversine), planar_length_km, area_km2,
   nVertices (distinct vertices), kind ("polygon" or "circle").

   Length and area follow the original method: haversine on a sphere of radius 6371008.8 m,
   and a local planar frame (111195 m per degree of latitude) for the planar length and area.

   Inputs:
     Boundary  a CSV file name (columns lat, lon), or a matrix [lat lon] in degrees.
     Center  [lat lon] in degrees; with Radius.
     Radius  metres, 200000 at most: radius of a circle around Center.
     NPoints  integer, default 72, at least 8: corners of the circle.

   Outputs:
     b  structure: ring (closed, N x 2 [lat lon], degrees), lat, lon, bbox [S W N E], centre, length_km, planar_length_km, area_km2, nVertices, kind ("polygon" or "circle").

   Example:
       b = sitetwin.boundary(Center=[10 10], Radius=3000);
       fprintf("%.3f km, %.3f km2\n", b.length_km, b.area_km2);

   Limits:
     An open ring is closed for you. A ring that crosses itself, has fewer than 3 corners, a missing value or coordinates out of range is refused with a message. Swapped latitude and longitude can only be detected when a value is out of range.

   See also: sitetwin.build, sitetwin.terrain, sitetwin.export
```

## build

```text
BUILD  Build the geographic model of a place from its location.

   Syntax:
   site = sitetwin.build(Center=[lat lon], Radius=3000)     circle of Radius metres
   site = sitetwin.build(Boundary="my_site.csv")             columns lat, lon (header optional)
   site = sitetwin.build(Boundary=ringNx2)

   Description:
   Steps: boundary -> terrain (Copernicus GLO-30) -> roads (OpenStreetMap) -> layers -> route.
   Everything downloaded is cached in CacheDir (default: a folder in tempdir).

   Options
     MarginDeg     terrain context around the boundary box [deg] (default 0.05)
     RoadSearchM   roads are taken this far [m] beyond the terrain grid, and the terrain margin is at least
                   this wide (default 3000)
     RoadClasses   "major" (default), "all", or a list of highway values
     RoadsFile     a saved Overpass JSON to use instead of the internet
     Roads         false: build without roads (no road download, no road_dist_m layer); add them later with sitetwin.addRoads
     MaxRoadDistM cap [m] for the road_dist_m layer (default Inf: none)
     RouteStep     distance between route points [m] (default 20)
     NPoints       vertices of a Center/Radius circle (default 72)
     CacheDir      download cache
     TerrainOptions, RoadsOptions   cell arrays of extra name-value pairs for terrain and roads
     Verbose       print progress (default true)

   site fields: boundary, terrain, roads, layers, zones (empty: zones are optional and not computed here),
   route (table), attribution, options.

   Inputs:
     Center, Radius, NPoints  as for sitetwin.boundary: a circle ...
     Boundary  ... or your own boundary (file or matrix).
     MarginDeg  degrees, default 0.05: margin of the terrain around the boundary.
     RoadSearchM  metres, default 3000: roads are read this far outside the terrain.
     RoadClasses  "major" (default), "all" or a list of OpenStreetMap highway classes.
     RoadsFile  text, default "": a saved Overpass answer (no download).
     Roads  true (default) or false: false builds without roads, which are then added later with sitetwin.addRoads.
     MaxRoadDistM  metres, default Inf: upper limit of the road distance layer.
     RouteStep  metres, default 20: spacing of the route points.
     TerrainOptions, RoadsOptions  cell arrays of name-value pairs for sitetwin.terrain and sitetwin.roads (for example your own TerrainFile).
     CacheDir, Verbose: as for the other download functions.

   Outputs:
     site  structure: boundary, terrain, roads, layers (elevation_m [m], slope_deg [deg], road_dist_m [m]), zones (empty), route (table), attribution, options, provenance.

   Example:
       site = sitetwin.build(Center=[24.94 45.99], Radius=3000);   % needs: internet
       f = sitetwin.view3d(site);

   Limits:
     Needs the internet the first time (terrain tiles, roads) unless you give TerrainOptions with a file and RoadsFile. The first build can take minutes. Terrain from 86 degrees south to 86 degrees north for the Copernicus tiles; above 50 degrees the east-west spacing of the source is coarser and is resampled (no added detail, see sitetwin.terrain); beyond 86 degrees the build stops with sitetwin:terrain:highLatitude. It also stops, with a clear message, over open sea (no tile) and where the circle crosses the 180th meridian. Roads may be missing where OpenStreetMap has none (12 of 65 places); the build says so. Sea: a terrain tile that is entirely sea (shown by the official tile lists) is filled with 0 m with a warning; an area that is entirely sea needs TerrainOptions={'AllowOpenSea',true} (see sitetwin.terrain, docs/howto/place_at_sea.md).

   See also: sitetwin.addRoads, sitetwin.boundary, sitetwin.terrain, sitetwin.save, sitetwin.view3d
```

## demo

```text
DEMO  An artificial site made by code: no internet, no key, no download. It is NOT a real place.

   Syntax:
   site = sitetwin.demo()

   Description:
   The terrain is a made-up surface (a valley with a ridge and two hills, heights 0 to about 190 m, 301 x 301 cells of about 15 m) at
   latitude 0, longitude 0. The boundary is a circle of 1500 m radius, with two made-up roads. The site has the same fields as a site from
   sitetwin.build, so every function of the toolbox accepts it. Use it to learn the toolbox before you build a real place, and in tests.
   Everything in it is the same on every call and on every computer.

   The attribution says that the data are artificial; it is printed on the figures.

   Inputs:
     (none)

   Outputs:
     site  structure with boundary, terrain, roads, layers, zones (empty), route, attribution, options.

   Example:
       site = sitetwin.demo();
       f = sitetwin.view3d(site);
       r = sitetwin.length3d(site);
       fprintf("map %.1f m, over the ground %.1f m\n", r.map_length_m, r.length3d_m);

   Limits:
     Artificial: not a real place. 301 x 301 cells of about 15 m, heights 0 to about 190 m.

   See also: sitetwin.build, sitetwin.view3d, sitetwin.viewer, sitetwin.length3d, sitetwin.viewshed, sitetwin.export.
```

## export

```text
EXPORT  Write the boundary, route, your own points and the zones of a site to KML or GeoJSON.

   Syntax:
   sitetwin.export(site, "site.geojson")                      boundary + route (+ zones if they exist)
   sitetwin.export(site, "site.kml", Points=T)                 T: table with lat, lon (and name, any other columns)
   sitetwin.export(site, "site.geojson", Include=["boundary" "points"], Points=[lat lon; lat lon])
   info = sitetwin.export(...)                                 file, format, bytes, feature counts

   Description:
   The format follows the extension: .geojson or .json (GeoJSON, RFC 7946, WGS84, order lon,lat[,height]) or .kml (KML 2.2).
   Include (default: boundary, route, and zones if site.zones exists, points if Points is given):
     "boundary"  one Polygon (exterior ring, counter-clockwise as RFC 7946 asks; the vertices of the boundary) with
                 length_km, area_km2 (and length3d_km if the terrain is there)
     "route"     one LineString (all route points, in route order, with the height elev_m) with length_m (map), length3d_m
     "points"    one Point per row of Points, with the other table columns as properties (names P1, P2 .. if no name column)
     "zones"     the squares of sitetwin.addZones as Polygons (properties cell, zone, score) and the boundary runs of each cell
                 as LineStrings (properties cell, zone, length_m). Zone numbers carry no meaning.
   Options: Name (document name), Description (text put in the file), RoutePoints (false; true also writes every route
   point as a Point with all its columns), Overwrite (false: an existing file is an error), Precision (decimals of lat/lon, 7 =
   about 1 cm).

   HEIGHT REFERENCE: GeoJSON third coordinates are metres from the Copernicus DEM GLO-30 (above the EGM2008 geoid, a 30 m surface model, not ellipsoid
   heights). KML files carry NO heights: every geometry is clampToGround (drawn on the ground of the viewer's own terrain). Both files say so in their
   description. Note="text" is written into the name, the description and every feature of both formats (for example "fictional facility on real terrain"). The attribution of the data is stored in the file
   (GeoJSON member "attribution", KML document description). Not exported: imagery (never), layers and grids.

   Inputs:
     site  site structure.
     file  text: output file; .geojson, .json, .kml, .csv (the route table) or .tif (one layer as a GeoTIFF).
     Include  list of "boundary", "route", "zones", "points": default boundary, route and, if present, zones and points.
     Points  table with lat, lon or a matrix [lat lon]: your own points.
     Name, Description, Note  text: kept in the file.
     RoutePoints  true or false, default false: also write the route points.
     Overwrite  true or false, default false.
     Precision  decimals, 1 to 10, default 7 (7 decimals of a degree is about 1 cm).
     Layer  text, default "elevation_m": the layer written to a .tif file (any name in site.layers).

   Outputs:
     info  structure: file, format, bytes, feature counts.

   Example:
       sitetwin.export(site, fullfile(tempdir, "site.geojson"), Overwrite=true);
       sitetwin.export(site, fullfile(tempdir, "site.kml"), Overwrite=true);

   Limits:
     .csv holds the route table (columns s_m, lat, lon, elev_m, ...). .tif is a single-band GeoTIFF in WGS84 degrees (needs the Mapping Toolbox) with NaN as no data.
     GeoJSON uses WGS84 with longitude first (RFC 7946). KML is version 2.2. Heights are written where the site has them.

   See also: sitetwin.save, sitetwin.length3d, sitetwin.addZones
```

## imagery

```text
IMAGERY  Satellite image of a box, downloaded in tiles, stitched and cached. Never committed to the repository.

   Syntax:
   img = sitetwin.imagery([S W N E])
   img = sitetwin.imagery(site.terrain, Provider="eox")

   Description:
   Providers
     "eox"   Sentinel-2 cloudless by EOX IT Services GmbH, the 2016 mosaic (layer "s2cloudless"), 10 m per pixel,
             licence CC BY 4.0 (free to use, also commercially, with attribution). DEFAULT: it is the open choice.
     Esri is NOT a provider (a call with Provider="esri" is refused by the argument check). Esri World Imagery without the user's own key is not clearly allowed by the published Esri terms (the legacy keyless
             tile service is deprecated and the new basemap service needs a key and the account holder's agreement). The library therefore
             never calls Esri by itself. With your own key you can use it in the browser only: sitetwin.viewer(site, Online=true,
             TileProvider="esri"); the key is pasted into the page, kept in memory, never stored, and the images are not saved in site files.

     "sentinel2"  ONE recent, cloud-free Sentinel-2 L2A scene at its native 10 m (bands B04, B03, B02 at 16 bit), read from the
             public AWS Open Data archive (Earth Search catalogue, no key). Copernicus Sentinel data are free, full and open
             (Sentinel Data Legal Notice); the credit and the scene date are in img.attribution. The pixels go through the
             documented chain of sitetwin.internal.processImagery (colour balance, contrast-limited tone curve, halo-free
             sharpening); img.processed is true and img.processing lists the numbers. If the scene cannot be read the function
             warns (sitetwin:imagery:sentinel2) and uses "eox" instead. Options: SceneDays (365), MaxWindowCloud (0.5 %).

     "file" (or File="ortho.tif", Attribution="...", Licence="...")  your own georeferenced image, for example a aerial orthophoto; see
             sitetwin.internal.fileImagery. Shown as it is (no stretch). Clear errors for a missing CRS, a wrong place or partial cover.

   Pixels are square in DEGREES (the image is exactly the requested box). The image is cached in CacheDir as a
   JPEG file (a lossy copy of the provider's tiles, quality 90). If the download fails a warning is issued
   and img.available is false: the views then use natural terrain colours.

   Contrast="natural" (default: the picture as it is) or "strong": a display step after the chain above (luminance stretched between its 1st and
   99th percentile to 0.06..0.92, colour ratios kept; see sitetwin.internal.enhanceContrast). ContrastLimits=[lo hi] fixes the luminance
   limits (0..1) so that pictures that are compared get the same stretch. The result has img.contrast (mode, limits, share of limited pixels)
   and "Contrast enhanced for display." in img.attribution. Works for every provider and for your own file.

   Output: rgb (uint8, rows run north to south), bbox [S W N E], provider, attribution (string),
   licence (string), mPerPixel (nominal), available, fromCache.

   Inputs:
     region  [S W N E] in degrees, or a terrain structure, or a boundary structure.
     Provider  "eox" (default), "sentinel2" or "file".
     File, Attribution, Licence  your own georeferenced image and its credit.
     MetresPerPixel  metres, default 10.
     MaxPixels  default 4096: largest side in pixels.
     MarginDeg  degrees, default 0.
     Contrast, ContrastLimits  display contrast, see addImagery.
     SceneDays, MaxWindowCloud, SharpenAmount, TileSize, Timeout, CacheDir, Verbose: settings of the Sentinel-2 chain and the download.

   Outputs:
     img  structure: rgb (uint8, rows run north to south), bbox [S W N E], provider, attribution, licence, mPerPixel, available, fromCache, contrast, scene.

   Example:
       img = sitetwin.imagery(site.terrain, Provider="eox");   % needs: internet
       imshow(img.rgb)

   Limits:
     Pictures are cached and never stored in the repository. 10 m per pixel for the open providers.

   See also: sitetwin.addImagery, sitetwin.terrain, sitetwin.view3d
```

## layers

```text
LAYERS  Built-in layers on the terrain grid: elevation, slope and distance to the nearest road.

   Syntax:
   L = sitetwin.layers(terrain, roads)
   L = sitetwin.layers(terrain, roads, MaxRoadDistM=3000, Step=5)

   Description:
   L is a struct; each field is one layer with the fields
     name, unit, values (same size as terrain.Z), origin ("derived"), description.
   Layers: elevation_m [m], slope_deg [deg], road_dist_m [m] (only if there are roads), sea_filled [1] (only if terrain tiles were filled with sea level: 1 where the
   height is not measured but set to 0 m).
   These are facts about the place: no weights, no scaling, no smoothing.

   slope_deg    atand(hypot(dz/dx, dz/dy)) from central differences. The grid spacing in metres is
                111195 m per degree of latitude and 111195*cosd(lat0) per degree of longitude, lat0 = middle
                of the grid (a flat local frame on a sphere, the same constants as the original code).
   road_dist_m  distance in metres from every grid cell to the nearest road, in the same flat frame.
                Roads are sampled every Step metres (default 5), so the distance is exact to within Step/2.
                Roads outside the grid are used as they are (a road just outside the grid is the nearest
                road for the cells next to it); nothing is clamped to the grid edge. The distance is only as
                complete as the road list: a cell whose nearest road lies outside the downloaded area gets
                a distance that is too large. Such cells are flagged: L.road_dist_m.upper_bound is a logical grid,
                true where the value is larger than the distance to the edge of the searched road area (a closer
                road may exist outside, the value is an upper bound). MaxRoadDistM (default Inf = no cap) limits the value.
                If roads is empty or missing, the layer is not made (a warning is given if roads was passed).

   Inputs:
     terrain  terrain structure (from sitetwin.terrain).
     roads  road structure from sitetwin.roads, default none.
     MaxRoadDistM  metres, default Inf: cap of the road distance.
     Step  default 5.

   Outputs:
     L  structure with one field per layer: name, unit, values (same size as terrain.Z), origin, description. Layers: elevation_m [m], slope_deg [deg], road_dist_m [m] (only with roads), sea_filled [1] (only with filled sea tiles).

   Example:
       L = sitetwin.layers(site.terrain, site.roads);
       disp(fieldnames(L))

   Limits:
     Facts about the place: no weights, no scaling, no smoothing. The road distance is the distance to the nearest mapped road; a road that is not mapped is not counted.

   See also: sitetwin.addLayer, sitetwin.route, sitetwin.roads
```

## length3d

```text
LENGTH3D  True length along the ground of any line: the map length and the length over the terrain surface, side by side.

   Syntax:
   r = sitetwin.length3d(site)                         the boundary of the site (closed)
   r = sitetwin.length3d(site, "route")                 the route of the site
   r = sitetwin.length3d(site, [lat lon; lat lon; ...]) any polyline (open); Closed=true closes it
   r = sitetwin.length3d(site, T)                       a table with columns lat and lon

   Description:
   The line is cut into pieces of at most Step metres (default 5), the height of each point is the bilinear sample of the
   DEM, and the length is the sum of sqrt(piece^2 + dz^2). The map length uses the same pieces without dz (haversine, sphere of
   radius 6371008.8 m, as s_m of the route).

   Output: map_length_m, length3d_m, excess_m, ratio (length3d / map), mean_abs_slope_deg (atand of the sum of |dz| over the
   map length), s_m, s3d_m, elev_m (profile at the pieces), step_m, pointsOutsideGrid, limit (text).
   LIMIT: the DEM is a 30 m grid (a surface model): relief smaller than the grid is smoothed, so the true length over the
   real ground is at least length3d_m (a lower bound). A steep cliff face is a gentle slope in the grid.

   Inputs:
     site  site structure.
     line  "boundary" (default), "route", a matrix [lat lon] or a table with lat and lon.
     Step  metres, default 5: length of the pieces the line is cut into.
     Closed  true or false, default false: close an open line.

   Outputs:
     r  structure: map_length_m [m], length3d_m [m], excess_m [m], ratio, mean_abs_slope_deg [deg], s_m, s3d_m, elev_m (profile), step_m, pointsOutsideGrid, limit.

   Example:
       r = sitetwin.length3d(site);
       fprintf("map %.1f m, over the ground %.1f m\n", r.map_length_m, r.length3d_m);

   Limits:
     The 30 m surface smooths relief: the true length over the ground is at least length3d_m. In five places compared with 1 m lidar the 30 m result was too short by 0.06 % (flat farmland), 1.8 %, 2.8 % and 18.6 % (canyon); see studies/terrain_error. The step (1 to 30 m) changes the length by less than 0.02 %. On sea cells filled with 0 m (terrain.filled) the length follows the sea surface; for the length along the sea floor use a copy of the site with site.terrain.Z = single(site.layers.elevation_with_sea_m.values) after sitetwin.addBathymetry. A line entirely outside the site is refused; points partly outside count as flat and are counted.

   See also: sitetwin.route, sitetwin.boundary, sitetwin.viewshed
```

## load

```text
LOAD  Open a site kept with sitetwin.save. Needs no internet.

   Syntax:
   site = sitetwin.load("mysite.mat")
   Files written by earlier versions (format 1) are read too; a few field names are renamed on loading (see CHANGELOG.md).

   Inputs:
     file  text: a MAT file written by sitetwin.save.

   Outputs:
     site  the saved site. Files of format 1 are read and their field names updated.

   Example:
       f = fullfile(tempdir, "mysite.mat");
       sitetwin.save(site, f);
       site2 = sitetwin.load(f);

   Limits:
     Needs no internet. A file that is not a site is refused.

   See also: sitetwin.save, sitetwin.build
```

## roads

```text
ROADS  Roads inside a bounding box from OpenStreetMap (Overpass API), with a download cache.

   Syntax:
   r = sitetwin.roads([S W N E])                    main roads only (default)
   r = sitetwin.roads(b, MarginDeg=0.05)               b from sitetwin.boundary; MarginDeg [deg] widens the box
   r = sitetwin.roads(bb, Classes="all")            every highway=* way
   r = sitetwin.roads(bb, Classes=["primary" "track"])
   r = sitetwin.roads(bb, RoadsFile="saved.json")   read a saved Overpass JSON instead of the internet

   Description:
   Classes="major" (default) means motorway, trunk, primary, secondary, tertiary and their *_link ways.
   Ways that cross the box edge are returned whole (they are not clipped).

   RoadsFile: a JSON file saved from an Overpass "out geom tags;" answer (for example a file in the
   cache folder). Nothing is downloaded. The ways are not clipped to the box, but the Classes filter is
   applied (use Classes="all" to keep everything in the file).

   Endpoints are tried in order (default: overpass.private.coffee, then overpass-api.de); each attempt that
   fails with an error answer is repeated at once with the system curl. If the server cannot be reached
   (default 2 attempts per endpoint, 60 s timeout) a warning (sitetwin:roads:unavailable) is issued and the road list is EMPTY; nothing is
   thrown.

   Output: ways (struct array with id, class, name, lat, lon), bbox, classes, available,
   fromCache, endpoint, attribution.

   Inputs:
     region  [S W N E] in degrees, or a boundary or terrain structure.
     Classes  "major" (default), "all" or a list of highway classes.
     MarginDeg  degrees, default 0.
     RoadsFile  text, default "": a saved Overpass answer.
     CacheDir [text, default: sitetwin_cache in the temporary folder], Endpoints, MaxAttempts [count, 2], RetryPause [s, 3], Timeout [s, 60], TotalTimeout [s, 240], UseCurl [true], Verbose [true]: download settings and messages.

   Outputs:
     r  structure: ways (id, class, name, lat, lon), bbox, classes, available, fromCache, endpoint, dataDate (date of the OpenStreetMap data), attribution.

   Example:
       r = sitetwin.roads(site.terrain.bbox);   % needs: internet
       disp(height(r.ways))

   Limits:
     If no server answers, a warning is given and the road list is empty (available = false). OpenStreetMap is not complete.

   See also: sitetwin.layers, sitetwin.addLines, sitetwin.build
```

## route

```text
ROUTE  A line along the boundary, with distance along it and the layer values at every point.

   Syntax:
   T = sitetwin.route(b, terrain, layers)              step 20 m
   T = sitetwin.route(b, terrain, layers, Step=10)
   writetable(T, "route.csv")

   Description:
   The closed boundary ring is cut into points a fixed distance apart (default 20 m, linear in lat/lon),
   the first and last point are the same place. s_m is the distance along the line [m], measured with the
   haversine formula (sphere of radius 6371008.8 m); there is no slack factor, so the last s_m is the
   boundary length. Closed=false treats the line as open (used for lines such as a railway). Layer values are bilinear samples of the layer grids.

   Columns: s_m [m], lat [deg], lon [deg], elev_m [m], slope_deg [deg], road_dist_m [m] and
   road_dist_upper_bound (logical; true where road_dist_m is only an upper bound because a closer road may lie
   outside the searched road area). The last two exist only if the road layer exists.
   s3d_m [m] (last of these columns): the distance along the same line measured over the terrain surface (the map length
   s_m plus the height changes, sqrt(piece^2 + dz^2) summed over pieces of at most 5 m on the bilinear DEM), at the same
   points. s_m is NOT changed. s3d_m >= s_m. It is the length on the 30 m DEM surface: real ground has more relief than
   the DEM, so the true ground length is at least this large. Length3D=false leaves the column out.
   Units are in T.Properties.VariableUnits.

   Inputs:
     boundary  boundary structure.
     terrain  terrain structure.
     layers  layer structure from sitetwin.layers.
     Step  metres, default 20.
     Closed  true (default): the ring is closed.
     Length3D  true (default): add the column s3d_m.

   Outputs:
     T  table: one row per point with s_m [m, distance along the line], lat, lon [degrees], elev_m [m], slope_deg [deg], road_dist_m [m] (if there are roads), s3d_m [m] if requested, and zone after addZones.

   Example:
       T = sitetwin.route(site.boundary, site.terrain, site.layers, Step=50);
       disp(T(1:3, :))

   Limits:
     Distances use a sphere of radius 6371008.8 m. Layer values are sampled from a 30 m grid.

   See also: sitetwin.boundary, sitetwin.length3d, sitetwin.layers
```

## save

```text
SAVE  Keep a finished site (terrain, roads, layers, route, imagery if added) in one MAT file.

   Syntax:
   sitetwin.save(site, "mysite.mat")  and later, with no internet:  site = sitetwin.load("mysite.mat")
   The file holds the downloaded data of OpenStreetMap and Copernicus DEM (and imagery if it was added with
   sitetwin.addImagery), so keep the attributions with it. Imagery must never be committed to a public repository.

   Inputs:
     site  site structure.
     file  text: MAT file name.

   Outputs:
     file  text: the file written (format 2).

   Example:
       f = fullfile(tempdir, "mysite.mat");
       sitetwin.save(site, f);

   Limits:
     The file holds downloaded data and imagery: keep the credits with it, and never commit imagery to a public repository.

   See also: sitetwin.load, sitetwin.export
```

## terrain

```text
TERRAIN  Height grid from Copernicus DEM GLO-30 tiles for a bounding box plus margin.

   Syntax:
   t = sitetwin.terrain(b)                     b from sitetwin.boundary, or a vector [S W N E]
   t = sitetwin.terrain(b, MarginDeg=0.05, CacheDir="...")

   Description:
   Any number of 1x1 degree tiles is downloaded (once; cached) and joined into one grid.
   N/S and E/W tile names are handled. Above 50 degrees north or south the tiles have fewer columns (1.5 to 10 arc-seconds
   between samples east-west, 1 arc-second north-south). They are resampled linearly along each row onto the same 1 arc-second grid that the
   rest of the toolbox uses; this does not add detail, and t.native_dlon_deg keeps the real east-west spacing of each row. Supported: 86 degrees
   south to 86 degrees north; beyond that the function stops with sitetwin:terrain:highLatitude.

   TerrainFile="finer.tif" uses your own finer height grid (GeoTIFF, geographic coordinates, north up, no
   no-data cells inside the area) instead of the download. 30 m is the limit of the free global data; a local
   survey or lidar grid can be much finer. Give its attribution with TerrainAttribution. Very fine grids are big:
   17 km x 17 km at 1 m is 290 million cells.

   Sea: Copernicus GLO-30 has no tile where a 1 x 1 degree square is entirely sea. A missing tile is not always sea, though: a few land tiles are not
   released in GLO-30 Public. The toolbox therefore checks the official tile lists of the public Copernicus DEM copy (GLO-30 and the worldwide GLO-90): a tile
   missing in both is sea. Such a tile is filled with 0 m (sea level), with a warning (sitetwin:terrain:seaFilled), and the filled cells are marked in
   t.filled and in the layer sea_filled of sitetwin.layers. A tile that is land, or that cannot be shown to be sea (the lists cannot be read), is never filled: the
   function stops with sitetwin:terrain:noTile. If the whole area is sea the function stops with sitetwin:terrain:allSea unless you give AllowOpenSea=true;
   the result is then a flat model at 0 m with no measured value in it. Tides and waves are not modelled.

   MarginDeg [deg] is the context kept around the box. It is never smaller than RoadSearchM metres
   (default 3000), so that a distance-to-road layer has terrain cells up to that distance from the box.

   Output: Z (single, rows north to south), lat (column, descending), lon (row, ascending),
   bbox of the grid [S W N E], aoi (requested area), margin [dLat dLon], tiles (names),
   nDownloaded, spacing_deg, native_dlon_deg, cacheDir, attribution;
   only if tiles were filled with sea: filled (logical, same size as Z) and filled_tiles (names).

   Inputs:
     region  boundary structure or [S W N E] in degrees.
     MarginDeg  degrees, default 0.05.
     RoadSearchM  metres, default 3000: the margin is at least this wide.
     CacheDir, BaseUrl, Timeout, Verbose: download settings.
     AllowOpenSea  logical, default false: accept an area that is entirely sea (flat 0 m, nothing measured).
     TerrainFile  text, default "": your own height grid (GeoTIFF, geographic coordinates, north up).
     TerrainAttribution  text: credit of your own file.

   Outputs:
     t  structure: Z (single, metres, rows north to south), lat (column, descending), lon (row, ascending), bbox [S W N E], aoi, margin, tiles, nDownloaded, spacing_deg, native_dlon_deg, cacheDir, attribution.

   Example:
       b = sitetwin.boundary(Center=[24.94 45.99], Radius=3000);
       t = sitetwin.terrain(b);   % needs: internet
       surf(t.lon, t.lat, double(t.Z), EdgeColor="none")

   Limits:
     Copernicus DEM GLO-30 is a surface model with 30 m cells and is used from 86 degrees south to 86 degrees north. Above 50 degrees the east-west spacing of the source is 1.5 to 10 arc-seconds: the grid is interpolated, so it is smoother than 30 m cells suggest and has no more detail. Your own file must cover the area.

   See also: sitetwin.boundary, sitetwin.layers, sitetwin.build
```

## view3d

```text
VIEW3D  3D view of a site. Style "realistic" (default): satellite image or natural colours draped on the terrain with

   Syntax:
   hillshade, perspective camera, thin boundary and roads on the ground. Style "data": terrain coloured by a layer.
   f = sitetwin.view3d(site)                                    realistic (imagery if site.imagery exists)
   f = sitetwin.view3d(site, Theme="dark", VerticalExaggeration=2)
   f = sitetwin.view3d(site, Style="data", ColorBy="slope_deg")
   exportgraphics(f, "site.png", Resolution=200)

   Description:
   Options (both styles): VerticalExaggeration (1; written on the figure when not 1), ShowRoads (true), Colormap,
   CLim, Title, View ([azimuth elevation]; the camera is on the side given by azimuth: 0 south, 90 east, 180 north,
   -90 west), Window (half-width in metres of the area shown), Visible, BoundaryColorBy ("" = plain line).
   Realistic only: Points ([lat lon] rows: marked with a post and a label, e.g. observer points), PointLabels (default P1, P2, ...),
   Note (one more line of text printed under the notes), ShowStreams (true; drawn if site.streams exists, see sitetwin.addStreams: COMPUTED lines, the figure says so),
   ShowBuildings (true; drawn if site.buildings exists, extruded footprints; buildings with an ASSUMED height are
   in a warmer colour and counted on the figure), Landcover (false; true tints the image with the ESA WorldCover
   classes of site.landcover and prints a legend), Theme ("light"|"dark"), Imagery ("auto" = site.imagery | "none" | an imagery struct),
   ColorBy ("" = none; a layer name tints the terrain), SunAzimuth (300), SunAltitude (30), FieldOfView (22),
   Distance (camera distance in metres, automatic by default), Size (figure size in pixels).
   Style "photo" (a photograph look of the same data): the satellite or aerial picture is NOT shaded again (it already contains real shadows; only a very weak
   relief shading, 7 %), no extra sharpening, a sky gradient, light blue haze growing with distance, a normal lens (33 degrees, about 40 mm), a low aerial viewpoint
   (View default [-20 22]), vertical scale 1, no boundary line, roads, labels, north arrow or scale bar unless you ask for them (ShowRoads, ShowBoundary=true, Points).
   The camera distance is chosen so that one image pixel is not stretched over more than 2 screen pixels (Distance overrides it); if you move closer the
   figure says on screen that the data ends there. No detail is invented.
   Style "data": ColorBy defaults to "elevation_m"; axes are metres east and north of the middle of the grid.
   Rotate with the left mouse button, zoom with the wheel, move with the right button or the pan tool.
   The attribution of the data (and of the imagery) is printed on the figure.

   Inputs:
     site  site structure.
     Style  "realistic" (default), "photo" or "data".
     Theme  "light" (default) or "dark".
     Imagery  "auto" (default), or an imagery structure.
     ColorBy  text: layer name for Style="data".
     VerticalExaggeration  default 1 (written on the figure when not 1).
     ShowRoads, ShowBoundary, ShowStreams, ShowBuildings, Landcover  true or false.
     Points, PointLabels  your own points [lat lon] and their labels.
     Note, Title  text printed on the figure.
     View [azimuth elevation] degrees, Window metres, Distance metres, FieldOfView degrees: camera.
     SunAzimuth, SunAltitude  degrees, default 300 and 30.
     Size  [width height] pixels, default [1200 800].
     Colormap, CLim, Haze, Visible: see the help text.

   Outputs:
     f  figure handle. Credits are printed on the figure.

   Example:
       f = sitetwin.view3d(site, Style="data", ColorBy="slope_deg");
       exportgraphics(f, fullfile(tempdir, "site.png"), Resolution=100);

   Limits:
     30 m terrain: cliffs are smoothed. Pictures are stretched on steep walls. Assumed building heights are marked.

   See also: sitetwin.viewer, sitetwin.addImagery, sitetwin.viewshed
```

## viewer

```text
VIEWER  Interactive 3D viewer of a site: one HTML page that works offline (double click it).

   Syntax:
   out = sitetwin.viewer(site)                         opens it in a MATLAB window (uifigure + uihtml)
   out = sitetwin.viewer(site, Mode="browser")         opens it in the default web browser
   out = sitetwin.viewer(site, Mode="none", File="site.html")   only writes the page

   Description:
   The page contains the terrain, the boundary, the roads, the layers and the image (satellite image if it was added
   with sitetwin.addImagery, else natural colours), plus a local copy of Three.js (MIT licence, see
   resources/viewer/LICENSE_three.txt). No internet is needed to view it.
   Mouse: left drag rotates, wheel zooms, right drag moves. Touch: one finger rotates, two fingers zoom and move.
   Click or tap a point to read latitude, longitude, height and slope. Buttons: reset view, top view, image,
   boundary and roads on/off, a layer overlay, and the vertical scale (shown as xN). The camera cannot go under the ground.
   More detail near the site (30 m grid) and less far away (every CoarseStride-th grid point).
   If the site has them, the page also shows streams (sitetwin.addStreams: COMPUTED from the DEM, not observed; a note says so),
   buildings (sitetwin.addBuildings; extruded footprints, warm colour = ASSUMED height) and land cover (sitetwin.addLandcover;
   a button swaps the image for the classes, with a legend). Each has a switch in the panel.
   Real limit: the terrain is the 30 m Copernicus DEM; cliffs steeper than the grid are smoothed.

   Online=true (PROTOTYPE): the page also streams image tiles from a tile server by level of detail, sharper
   near the camera; the terrain stays ours. It needs the internet and is NOT an offline page. TileProvider:
   "eox" (Sentinel-2 cloudless 2016, CC BY 4.0, no key, about 10 m per pixel so no sharper than the offline image),
   "esri" (Esri World Imagery through the ArcGIS basemap tile service: needs your own free ArcGIS API key, asked
   for in the page and kept only in that browser, never written in the page or the repository; read the Esri
   terms), "custom" (TileUrl with {z}/{x}/{y}, and TileAttribution). Use Mode="browser" for online pages.

   Levels of detail (offline): if the picture is larger than 2500 pixels per side (Tiles="auto"; "on"/"off" force it) the page also carries a
   pyramid of 256 pixel image tiles (embedded, web-mercator layout, down to the picture's own resolution, MaxTileMB limits the size). The camera
   loads sharper tiles as it comes closer, the surface mesh of each tile follows the height grid, tiles have skirts (no cracks) and the overview
   picture stays under them (no grey gaps). Works offline and for your own files (addImagery File=...).

   Options: Mode ("window" | "browser" | "none"), File (default: sitetwin_viewer.html in the temporary folder),
   Title, Theme ("light"|"dark"), VerticalExaggeration (start value), Imagery ("auto"|"none"), CoarseStride (4),
   DetailRadius (metres around the boundary middle in full detail; default 1.35 x boundary half-size + 500),
   MaxLayerCells (700000), MaxTexture (8192 pixels: the picture is shrunk only above this), Process (true; false = show the image exactly as given).
   Style="photo": a photograph look. Very weak relief shading (the picture already holds real shadows), a sky gradient, light haze, a 33 degree lens
   (about 40 mm), a low aerial start view, boundary, roads and streams switched off at the start (the tick boxes bring them back), and zoom stops when
   one image pixel would cover more than 2 screen pixels (the panel then says the data ends there). Use addImagery(..., SharpenAmount=0.15) for little sharpening.
   Output: struct with file, bytes, mode, figure (the uifigure or []), grid and mesh sizes.

   Inputs:
     site  site structure.
     Mode  "window" (default), "browser" or "none".
     File  text: where the page is written.
     Title, Theme, VerticalExaggeration, Imagery, Style, Tiles, MaxTileMB, MaxTexture, CoarseStride, DetailRadius, MaxLayerCells, Process: see the help text.
     Online, TileProvider, TileUrl, TileAttribution, MaxTileZoom  default off: outside tile providers with your own key; nothing is stored.

   Outputs:
     out  structure: file, bytes, mode, figure (the window or []), grid and mesh sizes.

   Example:
       out = sitetwin.viewer(site, Mode="none", File=fullfile(tempdir, "site.html"));

   Limits:
     The page works offline (Three.js is included). Outside tile providers need the internet and their own terms.

   See also: sitetwin.view3d, sitetwin.addImagery, sitetwin.export
```

## viewshed

```text
VIEWSHED  What is visible from one or several points, blocked by the terrain and, if you ask, by buildings.

   Syntax:
   v = sitetwin.viewshed(site, [lat lon], 10, 3000)                    one observer, eye 10 m above ground, range 3 km
   v = sitetwin.viewshed(site, [lat1 lon1; lat2 lon2], 10, 5000)       several observers (the union is reported)
   v = sitetwin.viewshed(site, T, [10; 15], 5000)                      T: table with lat, lon; one height per observer
   v = sitetwin.viewshed(site, [lat lon], EyeHeightM=10, RangeM=3000)   the same with names
   [v, site2] = sitetwin.viewshed(...)                                 site2 also has the layer visible_count
   v = sitetwin.viewshed(..., TargetHeight=2, Buildings=true, Curvature=false)

   Description:
   A terrain cell (or route point) is visible from an observer if the straight line from the eye (ground + height) to the
   point (ground + TargetHeight) stays above the terrain, sampled every Step metres (default 15, half a DEM cell) with
   bilinear heights. With Buildings=true (needs site.buildings) it must also stay above ground + building height, on a
   5 m raster of the footprints; the building an observer stands in is ignored (the observer is on it).
   Curvature (default true) lowers distant ground by (1-Refraction) d^2 / (2 R), R = 6371008.8 m, Refraction = 0.13.
   Cells farther than range from an observer are not visible from it.

   Output v: visible (logical, terrain grid, any observer), count (uint8, observers that see the cell), area_pct (% of the
   cells inside the boundary that are visible), area_in_range_pct (% of them within range of some observer: the rest cannot
   be seen because it is too far, not because it is blocked), route_pct (% of the route LENGTH that is SEEN) and route_in_range_pct (% of the route length within range of some observer: a distance, NOT a visibility),
   routeVisible (logical per route point), observers (table: lat, lon, ground_m, eye_m, area_pct, route_pct, visible_km2),
   options, limits (text) and note (one line to print under a figure).

   Cells with no elevation (NaN) are UNKNOWN, never visible: v.unknown marks cells that were not seen and for which the line of sight crossed a NaN cell (or
   that are NaN themselves); they are left out of the percentages (area_pct, route_pct, observers.*_pct) and reported as v.unknown_pct and v.route_unknown_pct.
   Without NaN in the terrain every number is as before.

   LIMITS, stated honestly:
    - The terrain is the 30 m Copernicus DEM, a surface model: walls, fences, poles, vehicles, small rocks, trees and any
      relief narrower than about 30 m are not in it, and a cliff is smoothed into a slope. A point that is "visible" here
      may be hidden by something the DEM does not hold, and the DEM already includes many large buildings and trees:
      with Buildings=true those are counted twice. The result is a map of large-scale blocking, not a survey.
    - Targets are points at TargetHeight above the ground at cell centres (30 m cells); a cell is a yes or no.
    - Building heights without a height tag are ASSUMED (see sitetwin.addBuildings); the result changes with them.

   Inputs:
     site  site structure.
     observers  [lat lon] rows or a table with lat and lon.
     EyeHeightM  metres above ground, one value or one per observer (or the third positional argument).
     RangeM  metres, positive scalar: farthest distance looked at (or the fourth positional argument).
     TargetHeight  metres, default 0.
     Buildings  true or false, default false.
     Curvature  true (default); Refraction  0 to 0.5, default 0.13.
     Step  metres, default 15; BuildingStep  metres, default 5.

   Outputs:
     v  structure: visible (logical grid), count, area_pct [%], area_in_range_pct [%], route_pct [%], route_in_range_pct [%], routeVisible, observers (table), unknown_pct, options, limits, note. [v, site2] also returns the site with the layer visible_count.

   Example:
       c = [mean(site.terrain.lat) mean(site.terrain.lon)];
       v = sitetwin.viewshed(site, c, EyeHeightM=10, RangeM=1500);
       disp(v)

   Limits:
     The terrain is a 30 m surface model: walls, fences, poles and small relief are not in it. Cells without height are unknown, never visible. Cells filled with sea level (terrain.filled) are a flat sea surface: the result there is the geometry of a flat surface on a round Earth, not an observation (warning sitetwin:viewshed:seaFilled). Against 1 m lidar terrain the visible area from five points agreed on 79 to 96 % of the cells, but the visible share itself differed by a factor of 2.3 to 2.8 in two of five places (studies/terrain_error): treat it as a first estimate.

   See also: sitetwin.view3d, sitetwin.addBuildings, sitetwin.length3d
```
