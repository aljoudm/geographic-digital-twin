# Export to other programs

```matlab
sitetwin.export(site, "site.geojson");                  % boundary and route
sitetwin.export(site, "site.kml", Points=[24.94 45.99]);  % your own points too
sitetwin.save(site, "site.mat");                        % everything, for MATLAB
```

GeoJSON follows RFC 7946 (WGS84, longitude first). KML is version 2.2. Both open in QGIS and `readgeotable`. Use `Overwrite=true` to replace a file. See `help sitetwin.export`.
