# Add buildings

**You need:** a site and, the first time, the internet. **You get:** `site.buildings`, footprints with heights, which the 3D view and `viewshed(..., Buildings=true)` use.

```matlab
% needs: internet
site = sitetwin.addBuildings(site, MarginM=500);
disp(site.buildings.nTag)       % buildings with a height tag
```

The height of each building is the OpenStreetMap `height` tag; otherwise `building:levels` times `LevelHeight` (3 m, assumed); otherwise `DefaultHeight` (6 m, assumed). `nTag`, `nLevels` and `nDefault` count each kind, and assumed heights are marked on the 3D view. Only buildings mapped as ways are read, not buildings mapped as multipolygon relations, and OpenStreetMap is not complete.

To work without the internet give a saved Overpass answer. This one holds a single building at the middle of the demo site:

```matlab
b = struct("type", "way", "id", 1, "tags", struct("building", "yes", "height", "12"), ...
    "geometry", struct("lat", {0.0002, 0.0002, 0.0004, 0.0004, 0.0002}, "lon", {0.0002, 0.0004, 0.0004, 0.0002, 0.0002}));
file = fullfile(tempdir, "buildings.json");
fid = fopen(file, "w");  fwrite(fid, jsonencode(struct("elements", {{b}})));  fclose(fid);
site = sitetwin.addBuildings(site, BuildingsFile=file, Verbose=false);
disp(site.buildings.count)
```

See `help sitetwin.addBuildings`.
