function make_map(resultsFile, outFile, dataDir)
%MAKE_MAP  Study 1 figure for a paper: world map of the places by result. 16 cm wide, 300 dpi, no satellite picture.
%   Land is the Natural Earth 1:10m land polygon (public domain), drawn light gray. The three results differ in shape and in filling, and the colours are
%   Okabe-Ito colours, so the map reads in grayscale and for colour-blind readers.
arguments
    resultsFile (1,1) string
    outFile (1,1) string = ""
    dataDir (1,1) string = fullfile(string(getenv("SITETWIN_STUDY_DATA")) + "", "anywhere")
end
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));
if outFile == "", outFile = fullfile(root, 'figures', 'anywhere_map.png'); end
if ~isfolder(fileparts(outFile)), mkdir(fileparts(outFile)); end
R = readtable(resultsFile, 'TextType', 'string');
isHigh = R.errorId == "sitetwin:terrain:highLatitude";                     % a clear message that says what is not supported: counted as "no data"
cls = repmat("success", height(R), 1);
cls(startsWith(R.outcome, "no data") | isHigh) = "stopped, clear message";
cls(R.outcome == "failure" & ~isHigh) = "failure";
land = shaperead(fullfile(dataDir, "ne_10m_land.shp"), 'UseGeoCoords', true);
f = figure('Visible', 'off', 'Units', 'inches', 'Position', [1 1 6.3 3.0], 'Color', 'w');
ax = axes(f, 'Position', [0.07 0.25 0.91 0.64]);  hold(ax, 'on');
for q = 1:numel(land)
    patch(ax, 'XData', land(q).Lon(:), 'YData', land(q).Lat(:), 'FaceColor', [0.82 0.82 0.82], 'EdgeColor', [0.5 0.5 0.5], 'LineWidth', 0.25);
end
for l = -60:30:60, plot(ax, [-180 180], [l l], ':', 'Color', [0.7 0.7 0.7], 'LineWidth', 0.3); end
plot(ax, [-180 180], [50 50], '--', 'Color', [0.35 0.35 0.35], 'LineWidth', 0.5);  plot(ax, [-180 180], [-50 -50], '--', 'Color', [0.35 0.35 0.35], 'LineWidth', 0.5);
text(ax, -178, 52.5, '50 N', 'FontSize', 5.5, 'Color', [0.3 0.3 0.3]);  text(ax, -178, -52.5, '50 S', 'FontSize', 5.5, 'Color', [0.3 0.3 0.3]);
blue = [0 0.447 0.698];  verm = [0.835 0.369 0];
s = cls == "success";    h1 = scatter(ax, R.lon(s), R.lat(s), 22, blue, 'o', 'filled', 'MarkerEdgeColor', 'k', 'LineWidth', 0.4);
n = cls == "stopped, clear message";  h2 = scatter(ax, R.lon(n), R.lat(n), 34, verm, '^', 'filled', 'MarkerEdgeColor', 'k', 'LineWidth', 0.5);
x = cls == "failure";    h3 = scatter(ax, R.lon(x), R.lat(x), 40, 'k', 'x', 'LineWidth', 1.2);
leg = {sprintf('correct site (%d)', sum(s)), sprintf('stopped with a clear message (%d)', sum(n))};  hh = [h1 h2];
if any(x), leg{end+1} = sprintf('failure (%d)', sum(x));  hh(end+1) = h3; end
legend(ax, hh, leg, 'Location', 'southoutside', 'Orientation', 'horizontal', 'FontSize', 6.5, 'Box', 'off');
axis(ax, [-180 180 -60 85]);  box(ax, 'on');
set(ax, 'FontSize', 6.5, 'XTick', -180:60:180, 'YTick', -60:30:80, 'Layer', 'top');
xlabel(ax, 'longitude (deg)', 'FontSize', 7);  ylabel(ax, 'latitude (deg)', 'FontSize', 7);
title(ax, sprintf('Does the toolbox give a correct site? %d places, 2 km circle', height(R)), 'FontSize', 8, 'FontWeight', 'bold');
annotation(f, 'textbox', [0.01 0.005 0.98 0.05], 'String', 'Land: Natural Earth (public domain). Terrain used in the runs: Copernicus DEM GLO-30; roads: OpenStreetMap contributors (ODbL).', ...
    'FontSize', 5.5, 'EdgeColor', 'none', 'Interpreter', 'none', 'VerticalAlignment', 'bottom');
exportgraphics(f, outFile, 'Resolution', 300);
close(f);
fprintf('%s\n', outFile);
end
