# Glossary

**Boundary.** The outline of the site as a closed ring of `[lat lon]` corners, from a circle (`Center`, `Radius`) or from your own file or matrix.

**Cell.** One square of a grid. The terrain of a real site has cells of about 30 m (0.00028 degrees).

**Channel.** A cell of the terrain through which more than a threshold area drains (`addStreams`). Computed, not observed.

**Credit (attribution).** The text that names the source and the licence of a data set. Kept in `site.attribution` and printed on every figure, viewer page and export.

**DEM (digital elevation model).** A grid of heights. The default source is Copernicus DEM GLO-30.

**Elevation, height.** Metres above the vertical reference of the data (for Copernicus DEM: the EGM2008 geoid), not above the ground.

**Eye height.** The height of the observer's eye above the ground in `viewshed`.

**GeoJSON, KML, GeoTIFF, CSV.** Open file formats for places, lines, grids and tables. See [how to export](../howto/export.md).

**Ground length (length over the ground).** The length of a line that follows the terrain surface, not the flat map. Never shorter than the map length.

**Layer.** A fact about every cell, with a name, a unit and a description: `elevation_m`, `slope_deg`, `road_dist_m`, your own layers. A layer carries no weight and no meaning.

**Map length.** The length of a line as if the ground were flat (on a sphere of radius 6371008.8 m).

**Provenance.** What a saved site records about how it was made: toolbox version, MATLAB release, data sources and dates, every `add` function with its options (`site.provenance`).

**Range.** In `viewshed`, the farthest distance that is looked at. A cell outside the range is not "hidden"; it is not asked about.

**Route.** The boundary cut into points a fixed distance apart, with the distance along it and the layer values at every point.

**Site.** The structure that `sitetwin.build` (or `sitetwin.demo`) returns.

**Slope.** The steepness of the terrain in degrees, from the heights of the neighbouring cells.

**Surface model.** A height grid that includes what stands on the ground (trees, buildings). Copernicus DEM GLO-30 is one.

**Terrain.** The grid of heights of the site and its margin.

**Viewshed.** The cells that can be seen from one or more points.

**Zone.** An optional split of the boundary into squares with numbers 1 to K. The numbers carry no meaning. Off by default.
