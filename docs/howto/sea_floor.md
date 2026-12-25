# Add the sea floor

**You need:** a GEBCO or ETOPO file that you download yourself (the toolbox ships no sea-floor data), and its credit text. **You get:** the layers `seabed_depth_m` and `elevation_with_sea_m` and a coast join marked as approximate.

```matlab
% needs: your own file (gebco_tile.nc)
site = sitetwin.addBathymetry(site, File="gebco_tile.nc", Attribution="GEBCO Compilation Group (2023) GEBCO 2023 Grid");
f = sitetwin.view3d(site, Style="data", ColorBy="elevation_with_sea_m");
```

The coast is where the terrain and the bathymetry meet; the join is marked as approximate within a band (`CoastBand`). Coarse files give a coarse coast.

See `help sitetwin.addBathymetry`.
