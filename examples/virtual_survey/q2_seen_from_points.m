% QUESTION: What share of the fence of the Notional Site (Layout B, fictional facility on real terrain) is seen from three invented points?
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));
args = {};  if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
site = sitetwin.build('Boundary', fullfile(root, 'examples', 'site_c', 'outline_5.csv'), 'RoadClasses', "all", 'Verbose', false, args{:});
c = mean(site.boundary.ring);  ky = 111195;  kx = ky * cosd(c(1));
P = [c(1) + [900 -700 -300] / ky; c(2) + [-1300 -1500 1500] / kx]';        % three invented points, metres from the middle: (-1300, 900) (-1500, -700) (1500, -300)
v = sitetwin.viewshed(site, P, 2, 3000);                                 % eye 2 m above the ground, range 3 km
f = figure('Visible', 'off', 'Position', [50 50 1100 1000]);  ax = axes(f);  hold(ax, 'on');
[LO, LA] = meshgrid(site.terrain.lon, site.terrain.lat);  imagesc(ax, site.terrain.lon, site.terrain.lat, double(v.visible));  colormap(ax, [0.25 0.25 0.3; 0.5 0.85 0.5]);  set(ax, 'YDir', 'normal');
T = site.route;  plot(ax, T.lon(v.route_visible), T.lat(v.route_visible), 'g.', 'MarkerSize', 8);  plot(ax, T.lon(~v.route_visible), T.lat(~v.route_visible), 'r.', 'MarkerSize', 8);
plot(ax, P(:, 2), P(:, 1), 'wo', 'MarkerFaceColor', 'b', 'MarkerSize', 10);  xlim(ax, c(2) + [-0.04 0.04]);  ylim(ax, c(1) + [-0.04 0.04]);  daspect(ax, [1 cosd(c(1)) 1]);  xlabel(ax, 'longitude [deg]');  ylabel(ax, 'latitude [deg]');
title(ax, sprintf('Notional Site (fictional): fence seen from 3 invented points (blue): green %.0f %%, red = not seen; light green = ground in sight', v.route_pct));
annotation(f, 'textbox', [0.01 0.005 0.98 0.05], 'String', v.note, 'EdgeColor', 'none', 'FontSize', 7);
exportgraphics(f, fullfile(root, 'figures', 'survey_q2_seen.png'), 'Resolution', 300);
% ANSWER:
fprintf('%.0f %% of the fence length is SEEN from the three points. (%.0f %% of the fence lies within 3 km of at least one point: that is range, not visibility.) %.1f %% of the area inside the fence is seen; unknown (no elevation): %.1f %%.\n', v.route_pct, v.route_in_range_pct, v.area_pct, v.unknown_pct);
