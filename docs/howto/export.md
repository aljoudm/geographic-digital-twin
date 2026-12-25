# Export to other programs

**You need:** a site. **You get:** files that QGIS, Python and other programs open.

```matlab
out = fullfile(tempdir, "export_howto");
sitetwin.export(site, fullfile(out, "site.geojson"), Overwrite=true);                  % boundary and route
sitetwin.export(site, fullfile(out, "site.kml"), Overwrite=true, Points=[0 0]);        % your own points too
sitetwin.export(site, fullfile(out, "route.csv"), Overwrite=true);                     % the route table
sitetwin.export(site, fullfile(out, "elevation_m.tif"), Layer="elevation_m", Overwrite=true);   % a layer as GeoTIFF
sitetwin.save(site, fullfile(out, "site.mat"));                                        % everything, for MATLAB
```

- **GeoJSON** follows RFC 7946 (WGS84, longitude first, heights in metres). Opens in QGIS, Python (`geopandas`, `json`) and `readgeotable`.
- **KML** is version 2.2, clamped to the ground. Opens in Google Earth and QGIS.
- **CSV** is the route table with its units in the column names where they are known.
- **GeoTIFF** holds one layer in WGS84 degrees. Opens in QGIS and Python (`rasterio`). The files are written with the Mapping Toolbox.
- **MAT** holds the whole site, including the version of the toolbox and the dates of the data. `sitetwin.load` reads it with no internet.

A GitHub Actions test opens the GeoJSON and the GeoTIFF with Python and checks the position. Credit text: GeoJSON and KML carry it inside the file; for CSV and GeoTIFF write the credit (`site.attribution`) next to the file when you use it in a figure.

See `help sitetwin.export`.
