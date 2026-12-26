function make_figure(outFile)
%MAKE_FIGURE  Study 2 figure for a paper: errors of the free 30 m terrain against 1 m lidar terrain, by place. 16 cm wide, 300 dpi.
%   Colours are the Okabe-Ito colours that are told apart by colour-blind readers; the two series of a panel also differ in lightness, so the
%   figure reads in grayscale.
arguments
    outFile (1,1) string = ""
end
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));
if outFile == "", outFile = fullfile(root, 'figures', 'terrain_error_figure.png'); end
if ~isfolder(fileparts(outFile)), mkdir(fileparts(outFile)); end
T = readtable(fullfile(root, 'numbers', 'terrain_error.csv'), 'TextType', 'string');
places = ["mitchell" "arches" "iowa" "hatteras" "zion"];
lab = ["Mitchell" "Arches" "Iowa" "Hatteras" "Zion"];
g = @(p, grp, m) T.value(T.place == p & T.group == grp & T.measure == m);
get = @(grp, m) arrayfun(@(p) g(p, grp, m), places);
dark = [0 0.447 0.698];  light = [0.337 0.706 0.914];  orange = [0.835 0.369 0];  yellow = [0.941 0.894 0.259];
f = figure('Visible', 'off', 'Units', 'inches', 'Position', [1 1 6.3 5.4], 'Color', 'w');
tl = tiledlayout(f, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');  tl.Units = 'normalized';  tl.OuterPosition = [0 0.07 1 0.93];
fs = 7;
ax = nexttile(tl);
b = bar(ax, [get("all", "height_err_median")' get("all", "height_err_p95")'], 'grouped');
b(1).FaceColor = dark;  b(2).FaceColor = light;  set(ax, 'YScale', 'log', 'XTick', 1:5, 'XTickLabel', lab, 'XTickLabelRotation', 0, 'FontSize', fs, 'YLim', [0.1 400]);  ylabel(ax, 'height error (m)');
title(ax, '(a) Height error', 'FontSize', fs + 1);  legend(ax, {'median', '95th percentile'}, 'Location', 'northwest', 'FontSize', fs - 1, 'Box', 'off');  grid(ax, 'on');
ax = nexttile(tl);
b = bar(ax, [get("all", "route_slope_absdiff_median")' get("all", "route_slope_absdiff_p95")'], 'grouped');
b(1).FaceColor = dark;  b(2).FaceColor = light;  set(ax, 'XTick', 1:5, 'XTickLabel', lab, 'XTickLabelRotation', 0, 'FontSize', fs);  ylabel(ax, 'slope difference along the route (deg)');
title(ax, '(b) Slope along the route', 'FontSize', fs + 1);  grid(ax, 'on');
ax = nexttile(tl);
d = -get("all", "length_step5_diff_pct")';   % how much too short the 30 m terrain is
b = bar(ax, d, 0.55);  b.FaceColor = orange;  set(ax, 'XTick', 1:5, 'XTickLabel', lab, 'XTickLabelRotation', 0, 'FontSize', fs);  ylabel(ax, 'ground length too short with 30 m terrain (%)');
title(ax, '(c) Length over the ground (step 5 m)', 'FontSize', fs + 1);  grid(ax, 'on');
for q = 1:numel(d), text(ax, q, d(q), sprintf('%.1f', max(d(q), 0)), 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', fs - 1); end
xlim(ax, [0.4 5.6]);  ylim(ax, [min(0, min(d) * 1.2) max(d) * 1.2 + 0.1]);
ax = nexttile(tl);
b = bar(ax, [get("all", "view_agree_mean")'], 0.55);  b.FaceColor = dark;  set(ax, 'XTick', 1:5, 'XTickLabel', lab, 'XTickLabelRotation', 0, 'FontSize', fs);  xlim(ax, [0.4 5.6]);  ylim(ax, [0 108]);  yticks(ax, 0:20:100);
ylabel(ax, 'cells where both terrains agree (%)');  title(ax, '(d) Visible area from five points', 'FontSize', fs + 1);  grid(ax, 'on');
a = get("all", "view_agree_mean");
for q = 1:5, text(ax, q, a(q), sprintf('%.0f', a(q)), 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', fs - 1); end
title(tl, 'Free 30 m terrain (Copernicus) against 1 m lidar terrain (USGS 3DEP)', 'FontSize', fs + 1, 'FontWeight', 'bold');
annotation(f, 'textbox', [0.01 0.005 0.98 0.06], 'String', 'Terrain: Copernicus DEM GLO-30 (c) DLR e.V. and Airbus Defence and Space GmbH, provided under COPERNICUS by the EU and ESA; USGS 3D Elevation Program (3DEP). Land cover: ESA WorldCover 2021 (CC BY 4.0).', ...
    'FontSize', 5.5, 'EdgeColor', 'none', 'Interpreter', 'none', 'VerticalAlignment', 'bottom');
exportgraphics(f, outFile, 'Resolution', 300);
close(f);
fprintf('%s\n', outFile);
end
