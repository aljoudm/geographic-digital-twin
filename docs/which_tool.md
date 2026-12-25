# Which tool should I use?

This toolbox makes a checkable model of one real place of a few kilometres from open data, in MATLAB: terrain, boundary, roads, layers and a route, with the length over the ground and the visible area. Other tools do other things better. The statements about other tools below come from their own pages (read on 26 December 2026); look there for the current state.

| If you need | Look at | Why |
|---|---|---|
| Terrain analysis in MATLAB: drainage networks, river profiles, geomorphometry, landscape evolution | [TopoToolbox 3](https://github.com/TopoToolbox/topotoolbox3) | Its own description: a set of MATLAB functions for the analysis and visualization of topographic data, with tools for DEMs, drainage networks, river profiles and hydrological modelling. This toolbox computes only slope, simple streams, length over the ground and visibility. TopoToolbox 3 needs MATLAB R2023b or newer and the Image Processing Toolbox. |
| A 3D city model with buildings, trees and land cover as one voxel model, and solar or view-index simulation, in Python | [VoxCity](https://github.com/kunifujiwara/VoxCity) | Its own description: a Python framework that builds grid-based 3D city models from open data and runs solar, view and microclimate analyses, with export to ENVI-met, PALM and others. This toolbox has no voxel model and no solar simulation; its buildings are footprints with heights. |
| Digitizing, editing, maps for print, many data formats, work in a team | [QGIS](https://qgis.org/) | Free and open source desktop GIS for Windows, macOS and Linux with editing and cartography tools. This toolbox exports GeoJSON, KML, CSV and GeoTIFF that QGIS opens ([how to export](howto/export.md)). |
| A model of one place inside MATLAB, with the same rules for every place, credits printed on every figure, tests you can run, and files for other programs | this toolbox | Open data without an account. A demo site that needs no internet. The limits of each data set are written in the help of the function that uses it. |

When this toolbox is not the right one:

- You need terrain of 1 m or finer and surveyed buildings: use your own data in a GIS first; this toolbox can take your terrain and your picture, but it was made for 30 m terrain.
- You need a city of many square kilometres with simulation of sun and wind: look at VoxCity or a dedicated simulator.
- You need river or landscape analysis: use TopoToolbox.
- You do not use MATLAB: use QGIS, VoxCity or your own language; the exported files are open formats.

The tools can be used together: build the site here, export GeoJSON or GeoTIFF, open it in QGIS.
