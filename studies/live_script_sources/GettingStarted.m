%[text] # Getting started with the Geographic Digital Twin Toolbox
%[text] This page takes about ten minutes of your time (plus a few minutes of download the first time). You need MATLAB with the Mapping Toolbox, the Image Processing Toolbox and the Statistics and Machine Learning Toolbox, and an internet connection for the first run (terrain, roads and pictures are downloaded once and kept in a cache folder).
%[text] You will build a small model of a place, look at it in 3D, measure a line over the ground and write files for other programs.
%%
%[text] ## 1. Check the installation
sitetwin.about
%[text] The line shows the name and the version of the toolbox.
%%
%[text] ## 2. Build a site
%[text] A site is a circle (here 3 km radius) around a point. The point is given as [latitude longitude] in degrees. The example is a place on the Tuwaiq escarpment in Saudi Arabia.
site = sitetwin.build(Center=[24.94 45.99], Radius=3000);
%[text] The first run downloads the terrain tiles (Copernicus DEM, 30 m; up to four tiles of about 25 MB) and the main roads of OpenStreetMap. This can take a few minutes. The next run takes seconds, because the data are kept in a cache folder.
%[text] The result is a structure. These are its main fields.
disp(fieldnames(site)')
%%
%[text] ## 3. Look at it
%[text] The terrain, coloured by slope, with the boundary on the ground:
f = sitetwin.view3d(site, Style="data", ColorBy="slope_deg");
%[text] The terrain with a satellite picture (Sentinel-2 cloudless by EOX, 10 m per pixel, with its credit on the figure):
site = sitetwin.addImagery(site);
f = sitetwin.view3d(site);
%[text] Save the picture as a file:
exportgraphics(f, fullfile(tempdir, "my_site.png"), Resolution=200);
%%
%[text] ## 4. Measure over the ground
%[text] A map length and the length over the terrain surface, side by side:
r = sitetwin.length3d(site);
fprintf("Boundary: %.0f m on the map, %.0f m over the ground.\n", r.map_length_m, r.length3d_m);
%%
%[text] ## 5. Keep the site and write files for other programs
sitetwin.save(site, fullfile(tempdir, "my_site.mat"));
site = sitetwin.load(fullfile(tempdir, "my_site.mat"));    % later, without the internet
sitetwin.export(site, fullfile(tempdir, "my_site.geojson"), Overwrite=true);
%[text] The GeoJSON file opens in QGIS, in `readgeotable`, and in most map programs.
%%
%[text] ## Where to go next
%[text] - Your own boundary: `sitetwin.build(Boundary="my_boundary.csv")` (columns lat and lon).
%[text] - What is seen from a point: `help sitetwin.viewshed`.
%[text] - Every function has a help page with an example: `help sitetwin.addStreams`, or `doc sitetwin.build`.
%[text] - The folder `examples` holds longer scripts, and `docs/` in the repository holds the how-to pages and the data sources.
%[text] Limits: terrain is the 30 m surface model (trees and buildings are inside the heights); the streams are computed, not observed; the pictures are 10 m per pixel. Credits are printed on every figure.
