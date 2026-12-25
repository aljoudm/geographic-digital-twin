%EX_PROOF_FIGURE_MITCHELL  Option 1 beside option 2 on the same place, with the same camera and the same size (Mount Mitchell, North Carolina, a natural mountain with trees).
%   Option 1 = free global data: Sentinel-2 10 m, Copernicus DEM 30 m. Option 2 = your own files: NAIP aerial image + USGS 3DEP 1 m lidar terrain (both US Government, public domain).
%   Needs figures/mitchell_option1_site.mat and mitchell_option2_site.mat (built from studies/proof/proof_candidates.m data and sitetwin.build, see the first lines of numbers in the report: sitetwin.build with TerrainFile for option 2, Center [35.76 -82.265], Radius 500, Margin 0.0035).
%   Dates: Sentinel-2 from the scene that was read; NAIP 2022-09-21 (USGS National Map NAIP service catalogue, the four quarter-quad images that cover the box, all 2022-09-21);
%   3DEP project NC_Phase5_2018_A18, lidar collected 2017-02-11 to 2017-04-11 (service catalogue). Nothing is guessed; the two pictures are from different seasons.
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));  addpath(fullfile(root, 'toolbox'));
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
% layout in pixels: the figure is exactly as tall as its content (no empty bands). Credits are printed once: in the strip of each picture (the library puts them there).
Wf = 1500;  gap = 24;  wImg = (Wf - 3 * gap) / 2;  hImg = round(wImg * h / w);
hTitle = 46;  hLabel = 34;  hCap = 78;  hFoot = 44;
Hf = hTitle + hLabel + hImg + hCap + hFoot + 12;
F = figure('Visible', 'off', 'Units', 'pixels', 'Position', [20 20 Wf Hf], 'Color', 'w');
pos = @(x, y, ww, hh) [x / Wf, y / Hf, ww / Wf, hh / Hf];
cap1 = {sprintf('Image: Copernicus Sentinel-2 L2A, %.0f m per pixel, scene of %s.', s1.imagery.mPerPixel, string(s1.imagery.scene.date)), ...
    'Terrain: Copernicus DEM GLO-30, 1 arc second (31 m north-south, 25 m east-west here).'};
cap2 = {sprintf('Image: USDA NAIP aerial image, %.2f m per pixel, taken 2022-09-21.', s2.imagery.mPerPixel), ...
    sprintf('Terrain: USGS 3DEP lidar DEM, %.0f m per cell, lidar collected 2017-02-11 to 2017-04-11.', s2.terrain.spacing_deg(1) * 111195)};
P = {A, B};  caps = {cap1, cap2};  lab = {'Option 1: free global data', 'Option 2: your own files'};
yImg = hFoot + hCap;
for k = 1:2
    x = gap + (k - 1) * (wImg + gap);
    ax = axes(F, 'Position', pos(x, yImg, wImg, hImg));  imshow(P{k}, 'Parent', ax);
    annotation(F, 'textbox', pos(x, yImg + hImg + 2, wImg, hLabel), 'String', lab{k}, 'EdgeColor', 'none', 'FontWeight', 'bold', 'FontSize', 13, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
    annotation(F, 'textbox', pos(x, hFoot, wImg, hCap - 4), 'String', caps{k}, 'EdgeColor', 'none', 'FontSize', 10, 'Interpreter', 'none', 'VerticalAlignment', 'top');
end
annotation(F, 'textbox', pos(0, Hf - hTitle, Wf, hTitle), 'String', 'Same place, same camera, same size: Mount Mitchell, North Carolina (a natural mountain with trees)', 'EdgeColor', 'none', 'FontWeight', 'bold', 'FontSize', 14, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
annotation(F, 'textbox', pos(gap, 2, Wf - 2 * gap, hFoot - 2), 'EdgeColor', 'none', 'FontSize', 9, 'Interpreter', 'none', 'VerticalAlignment', 'middle', 'String', { ...
    'The two pictures are from different seasons (winter 2026 and September 2022), so the colours differ. On option 1 the notice in the picture says that the data ends there: nothing is invented.'});
exportgraphics(F, outFile, 'Resolution', 300);  close(F);
fprintf('saved %s\n', outFile);
