# Build faster when the road server is slow

**The problem.** The first build downloads terrain tiles (about 25 MB each, kept in the cache for the next time) and asks OpenStreetMap for roads. The public road servers are sometimes busy and can answer slowly or not at all; the toolbox tries two servers and gives up after `TotalTimeout` seconds (240 by default).

**The way out.** Build without roads, look at your site, add the roads when the server answers. The result is the same as a build with roads.

```matlab
% needs: internet
site = sitetwin.build(Center=[24.94 45.99], Radius=3000, Roads=false);
site = sitetwin.addRoads(site);
```

`addRoads` makes the layer `road_dist_m` and the route column of the same name, and adds the credit of OpenStreetMap. Run it before `addZones`.

With a saved road file there is no waiting at all: `sitetwin.addRoads(site, RoadsFile="roads.json")`. Every download is cached in `fullfile(tempdir, "sitetwin_cache")`, so the second build of the same place takes seconds.

The build prints what it does and how long it took at each step.

See `help sitetwin.build`, `help sitetwin.addRoads`, `help sitetwin.roads`.
