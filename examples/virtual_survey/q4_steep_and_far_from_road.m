% QUESTION: Which parts of a mountain boundary are steeper than 15 degrees, or more than 2 km from a mapped road? (a 3 km circle on a mountain plateau)
args = {};  if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
site = sitetwin.build('Center', [23.24 57.26], 'Radius', 3000, 'Verbose', false, args{:});
T = site.route;  steep = T.slope_deg > 15;  far = T.road_dist_m > 2000;       % the route is the boundary, one point every 20 m
f = figure('Visible', 'off', 'Position', [50 50 1100 1000]);  ax = axes(f);  hold(ax, 'on');
imagesc(ax, site.terrain.lon, site.terrain.lat, double(site.terrain.Z));  colormap(ax, gray);  set(ax, 'YDir', 'normal');  colorbar(ax);
plot(ax, T.lon, T.lat, '-', 'Color', [1 1 1], 'LineWidth', 1);  plot(ax, T.lon(steep), T.lat(steep), 'r.', 'MarkerSize', 9);  plot(ax, T.lon(far), T.lat(far), 'c.', 'MarkerSize', 5);
axis(ax, 'tight');  daspect(ax, [1 cosd(23.24) 1]);  xlabel(ax, 'longitude [deg]');  ylabel(ax, 'latitude [deg]');
title(ax, sprintf('Boundary: red = steeper than 15 deg (%.0f %%), cyan = more than 2 km from a road (%.0f %%); background = height [m]', 100 * mean(steep), 100 * mean(far)));
annotation(f, 'textbox', [0.01 0.005 0.98 0.05], 'String', char(strjoin(string(site.attribution(:))', ' | ')), 'EdgeColor', 'none', 'FontSize', 7);
exportgraphics(f, fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'figures', 'survey_q4_steep_far.png'), 'Resolution', 300);
% ANSWER:
fprintf('%.1f %% of the boundary (%.2f km) is steeper than 15 deg; %.1f %% (%.2f km) is more than 2 km from a mapped road (30 m terrain smooths cliffs; OSM roads may be missing).\n', 100 * mean(steep), 0.02 * sum(steep), 100 * mean(far), 0.02 * sum(far));
fprintf('Road distance is only an upper bound at %.0f %% of the points (no road in the searched area).\n', 100 * mean(T.road_dist_upper_bound));
