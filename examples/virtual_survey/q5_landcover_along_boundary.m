% QUESTION: What land cover does the boundary run through? (a 1.5 km circle in a town on a desert plain)
args = {};  if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
site = sitetwin.build('Center', [24.7347 46.5731], 'Radius', 1500, 'RoadClasses', "all", 'Verbose', false, args{:});
site = sitetwin.addLandcover(site, 'Verbose', false, args{:});                  % ESA WorldCover 2021, 10 m, CC BY 4.0
lc = site.landcover;  T = site.route;
code = double(lc.codes(sub2ind(size(lc.codes), round(interp1(lc.lat(:), 1:numel(lc.lat), T.lat)), round(interp1(lc.lon(:), 1:numel(lc.lon), T.lon)))));
[u, ~, g] = unique(code);  pct = 100 * accumarray(g, 1) / numel(code);  nm = arrayfun(@(c) lc.classes.name(lc.classes.code == c), u);
f = figure('Visible', 'off', 'Position', [50 50 1200 700]);  tiledlayout(f, 1, 2);  nexttile;  barh(categorical(nm), pct);  xlabel('share of the boundary length [%]');  grid on;
nexttile;  [LC, lg] = sitetwin.internal.landcoverImage(lc, lc.lat, lc.lon, numel(lc.lat), numel(lc.lon));  image(lc.lon, lc.lat, LC);  set(gca, 'YDir', 'normal');  hold on;  plot(T.lon, T.lat, 'w-', 'LineWidth', 1.5);  daspect([1 cosd(24.73) 1]);
hp = gobjects(1, numel(lg));  for q = 1:numel(lg), hp(q) = patch(NaN, NaN, lg(q).rgb, 'EdgeColor', 'k');  end       % one colour square per class, as in the legend of the pictures
legend(hp, {lg.label}, 'Location', 'southoutside', 'NumColumns', 2, 'FontSize', 8);  xlabel('longitude [deg]');  ylabel('latitude [deg]');
sgtitle('Land cover along the boundary (ESA WorldCover 2021, 10 m; white line = boundary)');  annotation(f, 'textbox', [0.01 0.005 0.98 0.05], 'String', lc.note, 'EdgeColor', 'none', 'FontSize', 7);
exportgraphics(f, fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'figures', 'survey_q5_landcover.png'), 'Resolution', 300);
% ANSWER:
[~, o] = sort(pct, 'descend');  fprintf('Along the boundary: %s. (A model-made map, about 75 %% accurate in general; "Built-up" is a map class, not a building survey.)\n', strjoin(compose('%s %.0f %%', [nm(o) pct(o)]), ', '));
