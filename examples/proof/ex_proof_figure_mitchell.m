%EX_PROOF_FIGURE_MITCHELL  Option 1 beside option 2 on the same place, with the same camera and the same size (Mount Mitchell, North Carolina, a natural mountain with trees).
%   Option 1 = free global data: Sentinel-2 10 m, Copernicus DEM 30 m. Option 2 = your own files: NAIP aerial image + USGS 3DEP 1 m lidar terrain (both US Government, public domain).
%   Needs figures/mitchell_option1_site.mat and mitchell_option2_site.mat (built from examples/proof/proof_candidates.m data and sitetwin.build, see the first lines of numbers in the report: sitetwin.build with TerrainFile for option 2, Center [35.76 -82.265], Radius 500, Margin 0.0035).
%   Dates: Sentinel-2 from the scene that was read; NAIP 2022-09-21 (USGS National Map NAIP service catalogue, the four quarter-quad images that cover the box, all 2022-09-21);
%   3DEP project NC_Phase5_2018_A18, lidar collected 2017-02-11 to 2017-04-11 (service catalogue). Nothing is guessed; the two pictures are from different seasons.
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));  addpath(root);
fig = fullfile(root, 'figures');
if ~exist('outFile', 'var'), outFile = fullfile(fig, 'mitchell_option1_vs_option2.png'); end
s1 = sitetwin.load(fullfile(fig, 'mitchell_option1_site.mat'));  s2 = sitetwin.load(fullfile(fig, 'mitchell_option2_site.mat'));
cam = struct('View', [20 14], 'Distance', 1500);
tmp = {tempname, tempname};
S = {s1, s2};
for k = 1:2
    f = sitetwin.view3d(S{k}, Style="photo", Visible=false, Size=[1280 960], View=cam.View, Distance=cam.Distance);
    exportgraphics(f, [tmp{k} '.png'], 'Resolution', 150);  close(f);
end
A = imread([tmp{1} '.png']);  B = imread([tmp{2} '.png']);  delete([tmp{1} '.png'], [tmp{2} '.png']);
h = min(size(A, 1), size(B, 1));  w = min(size(A, 2), size(B, 2));  A = A(1:h, 1:w, :);  B = B(1:h, 1:w, :);     % same size (crop of a pixel or two at most, never a stretch)
F = figure('Visible', 'off', 'Position', [20 20 1500 860], 'Color', 'w');
cap1 = {'Option 1: free global data.', sprintf('Image: Copernicus Sentinel-2 L2A, %.0f m per pixel, scene of %s.', s1.imagery.mPerPixel, string(s1.imagery.scene.date)), ...
    sprintf('Terrain: Copernicus DEM GLO-30, %.0f m per cell.', s1.terrain.spacing_deg(1) * 111195)};
cap2 = {'Option 2: your own files.', sprintf('Image: USDA NAIP aerial image, %.2f m per pixel, taken 2022-09-21.', s2.imagery.mPerPixel), ...
    sprintf('Terrain: USGS 3DEP lidar DEM, %.0f m per cell, lidar collected 2017-02-11 to 2017-04-11.', s2.terrain.spacing_deg(1) * 111195)};
P = {A, B};  caps = {cap1, cap2};  x0 = [0.015 0.510];  wAx = 0.475;  hAx = wAx * 1500 * (h / w) / 860;
for k = 1:2
    ax = axes(F, 'Position', [x0(k) 0.255 wAx hAx]);  imshow(P{k}, 'Parent', ax);
    annotation(F, 'textbox', [x0(k) 0.255 + hAx + 0.005 wAx 0.04], 'String', caps{k}{1}(1:8), 'EdgeColor', 'none', 'FontWeight', 'bold', 'FontSize', 13, 'HorizontalAlignment', 'center');
    annotation(F, 'textbox', [x0(k) 0.255 - 0.115 wAx 0.11], 'String', caps{k}, 'EdgeColor', 'none', 'FontSize', 10, 'Interpreter', 'none', 'VerticalAlignment', 'top');
end
annotation(F, 'textbox', [0 0.955 1 0.04], 'String', 'Same place, same camera, same size: Mount Mitchell, North Carolina (a natural mountain with trees)', 'EdgeColor', 'none', 'FontWeight', 'bold', 'FontSize', 14, 'HorizontalAlignment', 'center');
annotation(F, 'textbox', [0.01 0.005 0.98 0.12], 'EdgeColor', 'none', 'FontSize', 8, 'Interpreter', 'none', 'VerticalAlignment', 'bottom', 'String', { ...
    'The two pictures are from different seasons (winter 2026 and September 2022), so the colours differ. Roads: (c) OpenStreetMap contributors, ODbL.', ...
    'NAIP and 3DEP: US Government data, public domain; credit: USDA National Agriculture Imagery Program (NAIP) via the USGS National Map, and USGS 3D Elevation Program.', ...
    'Copernicus DEM: (c) DLR e.V. 2010-2014 and (c) Airbus Defence and Space GmbH 2014-2018, provided under COPERNICUS by the European Union and ESA.', ...
    'Contains modified Copernicus Sentinel data 2026.'});
exportgraphics(F, outFile, 'Resolution', 300);  close(F);
fprintf('saved %s\n', outFile);
