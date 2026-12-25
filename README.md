# Geographic Digital Twin Toolbox

[![tests](https://github.com/aljoudm/geographic-digital-twin/actions/workflows/tests.yml/badge.svg)](https://github.com/aljoudm/geographic-digital-twin/actions/workflows/tests.yml)

![Made-up terrain, no data: the icon of the toolbox](images/geographicDigitalTwin.jpg)

The Geographic Digital Twin Toolbox turns a place into a model that a simulation can read. You give it a point and a radius, or the boundary of your site. It returns the terrain, the boundary, the roads, layers (height, slope, distance to the nearest road) and a route along the boundary. You can look at the result in 3D, measure over the ground, ask what is visible from a point, and write files for other programs.

It is written in MATLAB only. The data are open: Copernicus DEM for terrain, OpenStreetMap for roads and buildings, Sentinel-2 for pictures. You need no account and no key. You can use your own terrain and your own pictures instead.

## Who it is for

People who need a quick, checkable model of a real place: students, researchers and engineers who plan a survey, test an algorithm on real terrain or draw a site for a report.

## Install

Download `Geographic Digital Twin Toolbox.mltbx` and double click it in MATLAB. Or download this repository and add the `toolbox` folder to the path. You need the Mapping Toolbox, the Image Processing Toolbox and the Statistics and Machine Learning Toolbox. The offline tests pass on R2022a, R2022b, R2024a and R2026a.

## Five lines

```matlab
site = sitetwin.build(Center=[24.94 45.99], Radius=3000);   % downloads once, then cached
site = sitetwin.addImagery(site);                           % Sentinel-2 picture, 10 m per pixel
f = sitetwin.view3d(site);                                  % realistic 3D view with credits
r = sitetwin.length3d(site);                                % map length and length over the ground
sitetwin.export(site, "site.geojson");                      % boundary and route for QGIS and others
```

## Learn more

- Start here: open `toolbox/doc/GettingStarted.mlx` (about ten minutes), or type `doc sitetwin.build`.
- How-to pages, concepts, data sources and validation: [docs/](docs/README.md).
- Every function has help with an example: `help sitetwin.addStreams`.
- Example scripts: [toolbox/examples](toolbox/examples) and the [gallery](docs/gallery.md).

## Limits

- The terrain has 30 m cells: cliffs are smoothed and trees and buildings are inside the heights.
- Pictures from above are stretched on steep walls. Nothing is invented to hide this.
- Streams are computed from the terrain, not observed. OpenStreetMap is made by volunteers and is not complete.
- Buildings often have an assumed height. It is marked as assumed.
- Fine open data (sub-metre pictures, 1 m terrain) exist only in some countries. Elsewhere use your own files.
- Tested offline on R2022a, R2022b, R2024a and R2026a. Tests that need the internet were run on R2026a only.

## How to cite

Use the file [CITATION.cff](CITATION.cff) (GitHub shows a "Cite this repository" button).

## Data and licence

The toolbox is under the MIT licence ([license.txt](license.txt)). Data keep their own licences: Copernicus DEM, OpenStreetMap (ODbL), ESA WorldCover (CC BY 4.0), Sentinel-2 (open). The credit is printed on every figure. Pictures and terrain tiles are never stored in this repository. See [docs/data_sources.md](docs/data_sources.md).

Changes are listed in [CHANGELOG.md](CHANGELOG.md). To contribute, read [CONTRIBUTING.md](CONTRIBUTING.md).
