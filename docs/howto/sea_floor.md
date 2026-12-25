# Add the sea floor

The toolbox ships no sea-floor data. Download a GEBCO or ETOPO file yourself and give its credit text.

```matlab
site = sitetwin.addBathymetry(site, File="gebco_tile.nc", Attribution="GEBCO Compilation Group (2023) GEBCO 2023 Grid");
f = sitetwin.view3d(site);
```

The coast is where the terrain and the bathymetry meet; the join is marked as approximate within a band. See `help sitetwin.addBathymetry`.
