# Concepts

**Site.** A structure that `sitetwin.build` returns. It holds the boundary, the terrain, the roads, the layers and the route. Functions that start with `add` take a site and return a site with one more part (`addImagery`, `addLandcover`, `addStreams`, `addBuildings`, `addLines`, `addBathymetry`, `addLayer`, `addZones`).

**Terrain.** A grid of heights. The default source is Copernicus DEM GLO-30 (30 m cells, a surface model: trees and buildings are inside the heights). You can give your own GeoTIFF instead.

**Layer.** A fact about every terrain cell, with a unit: `elevation_m`, `slope_deg`, `road_dist_m`, and your own with `addLayer`. A layer has no weight and no meaning attached.

**Zone.** An optional split of the boundary into square cells, each with a number from 1 to K. The numbers carry no meaning. Zones are off by default.

**Route.** The boundary cut into points a fixed distance apart, with the distance along it and the layer values at every point.

**Credit.** Every data set has a credit text. It is kept in `site.attribution` and printed on every figure, viewer page and export.

**What is computed and what is observed.** Heights, roads, buildings and pictures are data from outside. Slope, distance to a road, streams and the visible area are computed from them. Streams are computed from the terrain and are not observed. A building height without a tag is assumed and marked so.

**Units.** Metres for lengths and heights, degrees for angles and coordinates, square kilometres for areas. A name ends with its unit (`_m`, `_km`, `_deg`) where this helps.
