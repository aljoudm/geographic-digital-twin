%EX_PROOF_FIGURE  Same camera, option 1 (Sentinel-2 10 m + Copernicus 30 m) against option 2 (NAIP 0.54 m + 3DEP 1 m), El Capitan, Yosemite (CA).
%   Run ex_proof_option2 first. Saves figures/proof_el_capitan_opt1.png, _opt2.png, and the side-by-side figures/proof_option1_vs_option2.png (300 dpi).
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));  addpath(fullfile(root, 'toolbox'));
fig = fullfile(root, 'figures');
s1 = sitetwin.load(fullfile(fig, 'proof_option1_site.mat'));  s2 = sitetwin.load(fullfile(fig, 'proof_option2_site.mat'));
if ~exist('cams', 'var'), cams = {[-45 14 1500 900]; [-20 30 2600 1300]}; end
for c = 1:size(cams, 1)
    cm = cams{c};  P = cell(1, 2);
    for k = 1:2
        s = {s1, s2};
        f = sitetwin.view3d(s{k}, Style="photo", Visible=false, Size=[1600 1000], View=cm(1:2), Distance=cm(3), Window=cm(4));
        fn = fullfile(fig, sprintf('proof_el_capitan_cam%d_opt%d.png', c, k));  exportgraphics(f, fn, 'Resolution', 150);  close(f);  P{k} = imread(fn);
    end
    h = 1000;  A = imresize(P{1}, [h NaN]);  B = imresize(P{2}, [h NaN]);
    F = figure('Visible', 'off', 'Position', [100 100 2000 560], 'Color', 'w');
    tiledlayout(F, 1, 2, 'TileSpacing', 'none', 'Padding', 'none');
    nexttile; imshow(P{1}); title('Option 1: free global data (Sentinel-2 10 m, Copernicus DEM 30 m)', 'FontSize', 11);
    nexttile; imshow(P{2}); title('Option 2: own files (NAIP 0.54 m, USGS 3DEP 1 m lidar DEM)', 'FontSize', 11);
    annotation(F, 'textbox', [0 0 1 0.05], 'String', 'El Capitan, Yosemite National Park (CA). Same camera, same window. Imagery: USDA NAIP via USGS The National Map; terrain: USGS 3DEP (both public domain). Option 1: contains modified Copernicus Sentinel data; Copernicus DEM GLO-30.', 'EdgeColor', 'none', 'FontSize', 7, 'HorizontalAlignment', 'center');
    exportgraphics(F, fullfile(fig, sprintf('proof_option1_vs_option2_cam%d.png', c)), 'Resolution', 300);  close(F);
end
