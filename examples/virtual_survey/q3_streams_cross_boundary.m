% QUESTION: Where do computed streams cross the boundary of the Notional Site (Layout B, fictional facility on real terrain)?
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));
args = {};  if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
site = sitetwin.build('Boundary', fullfile(root, 'examples', 'site_c', 'outline_5.csv'), 'RoadClasses', "all", 'Verbose', false, args{:});
site = sitetwin.streams(site);                                           % COMPUTED from the 30 m terrain (default: at least 0.5 km2 upstream)
ring = site.boundary.ring;  X = [];  Y = [];  U = [];
for s = site.streams.lines(:)'
    [x, y, ii] = polyxpoly(s.lon(:), s.lat(:), ring(:, 2), ring(:, 1));  X = [X; x];  Y = [Y; y];  u = s.up_km2(:);  U = [U; u(max(1, min(numel(u), ceil(ii(:, 1)))))]; %#ok<AGROW>
end
f = figure('Visible', 'off', 'Position', [50 50 1100 1000]);  ax = axes(f);  hold(ax, 'on');  for s = site.streams.lines(:)', plot(ax, s.lon, s.lat, '-', 'Color', [0.2 0.6 1], 'LineWidth', 1); end
plot(ax, ring(:, 2), ring(:, 1), 'k-', 'LineWidth', 2);  scatter(ax, X, Y, 60, U, 'filled', 'MarkerEdgeColor', 'k');  colorbar(ax);  axis(ax, 'tight');  daspect(ax, [1 cosd(mean(ring(:, 1))) 1]);
title(ax, sprintf('Computed streams (blue) cross the boundary at %d places (colour: upstream area [km^2])', numel(X)));  xlabel(ax, 'longitude [deg]');  ylabel(ax, 'latitude [deg]');
annotation(f, 'textbox', [0.01 0.005 0.98 0.05], 'String', site.streams.note, 'EdgeColor', 'none', 'FontSize', 7);
exportgraphics(f, fullfile(root, 'figures', 'survey_q3_streams.png'), 'Resolution', 300);
% ANSWER:
fprintf('%d crossings; the largest drains %.1f km2 upstream at %.4f N, %.4f E. Streams are computed from the 30 m terrain, not observed.\n', numel(X), max([U; 0]), Y(U == max(U)), X(U == max(U)));
