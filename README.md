# Geographic Digital Twin Toolbox

[![tests](https://github.com/aljoudm/geographicDigitalTwin/actions/workflows/tests.yml/badge.svg)](https://github.com/aljoudm/geographicDigitalTwin/actions/workflows/tests.yml)

![The Tuwaiq escarpment in Saudi Arabia: Sentinel-2 picture on Copernicus DEM terrain, credit printed on the picture](images/tuwaiq_cliff.jpg)

The toolbox turns a place into a model that a simulation can read: terrain, boundary, roads, layers (height, slope, distance to a road) and a route along the boundary. You can look at it in 3D, measure over the ground, ask what is visible from a point, and write files for other programs. The code is MATLAB. The interactive viewer is a web page (three.js) that MATLAB writes.

It is for students and researchers who need a checkable model of a real place. The data are open and need no account or key.

## Install

Download this repository (green Code button, Download ZIP), unpack it, and in MATLAB run `addpath("<folder you unpacked>/toolbox")`. (A ready-made `.mltbx` file is made by `buildtool package`.) You need MATLAB with the Mapping Toolbox and the Image Processing Toolbox. The Statistics and Machine Learning Toolbox is needed only for `addZones`.

## Your first result: no internet

```matlab
site = sitetwin.demo();            % an artificial site made by code, not a real place
f = sitetwin.view3d(site);         % 3D view
r = sitetwin.length3d(site);       % map length and length over the ground
sitetwin.export(site, "demo.geojson", Overwrite=true);   % a file for QGIS and other programs
```

## Your first real place

```matlab
% needs: internet
site = sitetwin.build(Center=[24.94 45.99], Radius=3000);   % downloads data once
```

The first build downloads terrain tiles and can take a few minutes. After that it takes seconds. Start with the [first tutorial](docs/tutorials/01_first_site.md) or open `toolbox/doc/GettingStarted.mlx`.

## Learn more

[Documentation](docs/README.md): tutorials, how-to pages, explanations, reference. [Which tool should I use?](docs/which_tool.md). [Reliability](docs/RELIABILITY.md): what each claim rests on.

## Limits

- 30 m terrain smooths cliffs; trees and buildings are inside the heights.
- Streams are computed, not observed. OpenStreetMap is not complete.
- Building heights are often assumed and marked so.
- Terrain is supported from 86 degrees south to 86 degrees north; above 50 degrees the source is coarser east-west and is resampled (no added detail). Sea tiles are filled with 0 m and marked; a place at sea needs `AllowOpenSea`. The 180th meridian is not supported.

## Cite and licence

[CITATION.cff](CITATION.cff). MIT licence ([license.txt](license.txt)). Data keep their own licences and credit is printed on every figure ([docs/reference/data_sources.md](docs/reference/data_sources.md)). Changes: [CHANGELOG.md](CHANGELOG.md). Contributing: [CONTRIBUTING.md](CONTRIBUTING.md).
