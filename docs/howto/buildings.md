# Add buildings

```matlab
site = sitetwin.addBuildings(site, MarginM=500);
disp(site.buildings.nTag)       % buildings with a height tag
```

The height of each building is the OpenStreetMap `height` tag; otherwise `building:levels` times 3 m (assumed), otherwise a default (assumed). `site.buildings.nTag`, `nLevels` and `nDefault` count each kind. Assumed heights are marked on the 3D view. To work without the internet pass a saved Overpass answer: `BuildingsFile="saved.json"`.
