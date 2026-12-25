# Tutorial 1: your first site

You will make a site, look at it, measure a line over the ground and write a file for another program. It takes about ten minutes. You need MATLAB with the toolbox installed ([README](../../README.md)). You need no internet for this tutorial except in the last part.

## 1. Make a site

`sitetwin.demo` makes an artificial site by code. It is not a real place: the terrain is a made-up surface, so that every reader gets the same numbers.

```matlab
site = sitetwin.demo();
disp(fieldnames(site)')
```

A site is a structure. It holds the boundary, the terrain (a grid of heights), the roads, the layers (facts about every cell, each with a unit), the route (the boundary cut into points) and the credit text. See [Concepts](../explanations/concepts.md) and the [glossary](../reference/glossary.md).

## 2. Look at it

```matlab
f = sitetwin.view3d(site);
```

A 3D picture opens. The credit is printed under the picture: here it says that the terrain is artificial. Every picture the toolbox makes carries the credit of its data.

## 3. Measure along the ground

A map gives the length of a line as if the ground were flat. The ground is not flat.

```matlab
r = sitetwin.length3d(site);
fprintf("Boundary: %.0f m on the map, %.0f m over the ground.\n", r.map_length_m, r.length3d_m);
```

You should see 9422 m on the map and 9446 m over the ground. The second number is never smaller than the first.

## 4. Write a file for another program

```matlab
out = fullfile(tempdir, "tutorial1");
if ~isfolder(out), mkdir(out); end
sitetwin.export(site, fullfile(out, "site.geojson"), Overwrite=true);
disp(dir(out))
```

The file opens in QGIS and in any program that reads GeoJSON ([how to export](../howto/export.md)).

## 5. A real place

Give a point as `[latitude longitude]` in degrees and a radius in metres. The terrain tiles and the roads are downloaded once; the first build takes a few minutes, the next one takes seconds.

```matlab
% needs: internet
site = sitetwin.build(Center=[24.94 45.99], Radius=3000);
f = sitetwin.view3d(site);
```

Everything you did with the demo site works on this site. If the road server is slow, build without roads and add them later ([how to build faster](../howto/build_faster.md)).

## Exercises

1. How many cells does the terrain grid have, and what are the lowest and the highest height in metres?
2. By how many percent is the boundary longer over the ground than on the map?

## Solutions

```matlab
% Exercise 1
size(site.terrain.Z)
[min(site.terrain.Z, [], "all") max(site.terrain.Z, [], "all")]
```

The grid has 301 x 301 cells. The heights run from 0 m to about 193 m.

```matlab
% Exercise 2
r = sitetwin.length3d(site);
100 * (r.length3d_m / r.map_length_m - 1)
```

The answer is about 0.26 %. A gentle terrain makes a small difference; on the steep wall of a cliff it can be much larger.

Next: [Tutorial 2: measure and see](02_measure_and_see.md).
