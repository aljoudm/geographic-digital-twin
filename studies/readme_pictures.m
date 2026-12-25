% README_PICTURES  The three small pictures of real places in images/ (README and docs). Made only from Sentinel-2 (recent scene, Provider="sentinel2")
%   and Copernicus DEM GLO-30; the full credit is printed on each picture. No picture from another provider is used.
%   Needs the saved sites in figures/ (tuwaiq_s2_site.mat, siteC_s2_site.mat) and the paper map figures/paper/layout_A_map.png; the coast is built here
%   (internet, first time). Each picture is a JPEG below 300 KB.
here = fileparts(mfilename('fullpath'));  root = fileparts(here);  addpath(fullfile(root, 'toolbox'));
outDir = fullfile(root, 'images');  figDir = fullfile(root, 'figures');
% 1. the Tuwaiq escarpment
S = load(fullfile(figDir, 'tuwaiq_s2_site.mat'));  site = S.site;
f = sitetwin.view3d(site, View=[-75 24], Window=3800, VerticalExaggeration=1, ShowRoads=false);
saveJpg(f, fullfile(outDir, 'tuwaiq_cliff.jpg'), 1100, 'Tuwaiq escarpment, Saudi Arabia');
% 2. a coast on the Red Sea
cacheDir = fullfile(tempdir, 'sitetwin_cache');
site = sitetwin.build(Center=[26.585 36.235], Radius=6000, CacheDir=cacheDir, Verbose=false);
site = sitetwin.addImagery(site, Provider="sentinel2", CacheDir=cacheDir, Verbose=false);
f = sitetwin.view3d(site, View=[200 28], ShowRoads=false);
saveJpg(f, fullfile(outDir, 'red_sea_coast.jpg'), 1100, 'Red Sea coast, Saudi Arabia');
% 3. the fictional layout (map made by studies/site_c/ex_notional_layouts.m)
S = load(fullfile(figDir, 'siteC_s2_site.mat'));  att = strjoin(unique(string(S.site.attribution), 'stable'), ' | ');
A = imread(fullfile(figDir, 'paper', 'layout_A_map.png'));
f = figure('Visible', 'off', 'Color', 'w', 'Units', 'pixels', 'Position', [100 100 800 960]);
ax = axes(f, 'Position', [0.02 0.20 0.96 0.76]);  imshow(A, 'Parent', ax);
title(ax, 'Fictional facility on real terrain: invented layout A (fence, roads, gate, buildings)', 'FontSize', 10);
annotation(f, 'textbox', [0.02 0.01 0.96 0.17], 'String', "Yellow: invented fence. White: invented roads and buildings. Orange triangle: invented gate. Blue dots: invented observation points. Contrast of the picture enhanced for display. " + att, 'FontSize', 6.5, 'EdgeColor', 'none', 'VerticalAlignment', 'top');
saveJpg(f, fullfile(outDir, 'fictional_layout.jpg'), 800, 'fictional layout');

function saveJpg(f, file, ~, ~)
tmp = [tempname '.png'];  exportgraphics(f, tmp, Resolution=110);  close(f);
rgb = imread(tmp);  delete(tmp);
for q = 90:-5:40
    imwrite(rgb, file, 'Quality', q);
    d = dir(file);  if d.bytes < 280e3, break, end
end
fprintf('%s: %dx%d px, %.0f KB, quality %d\n', file, size(rgb, 2), size(rgb, 1), d.bytes / 1e3, q);
end
