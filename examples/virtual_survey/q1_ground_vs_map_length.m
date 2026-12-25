% QUESTION: How much longer is the boundary over the ground than on the map? (a 3 km circle on a mountain edge)
args = {};  if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
site = sitetwin.build('Center', [24.94 45.99], 'Radius', 3000, 'Verbose', false, args{:});
r = sitetwin.length3d(site);                                          % map length and length over the 30 m terrain surface
f = figure('Visible', 'off', 'Position', [50 50 1300 600]);
ax = axes(f);  yyaxis(ax, 'left');  plot(ax, r.s_m / 1000, r.elev_m, 'k-', 'LineWidth', 1.5);  ylabel(ax, 'height along the boundary [m] (black line)');  ax.YAxis(1).Color = 'k';
yyaxis(ax, 'right');  plot(ax, r.s_m / 1000, r.s3d_m - r.s_m, 'r-', 'LineWidth', 1.5);  ylabel(ax, 'extra length so far [m] (red line)');  ax.YAxis(2).Color = 'r';
xlabel(ax, 'distance along the boundary on the map [km]');  grid(ax, 'on');
title(ax, sprintf('Boundary of a 3 km circle: map %.3f km, over the ground %.3f km (+%.0f m, %.2f %%)', r.map_length_m / 1000, r.length3d_m / 1000, r.excess_m, 100 * (r.ratio - 1)));
annotation(f, 'textbox', [0.01 0.005 0.98 0.06], 'String', [r.limit ' ' char(strjoin(string(site.attribution(:))', ' | '))], 'EdgeColor', 'none', 'FontSize', 7);
exportgraphics(f, fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'figures', 'survey_q1_length.png'), 'Resolution', 300);
% ANSWER:
fprintf('Over the ground the boundary is %.0f m longer than on the map (%.2f %%): %.3f km against %.3f km. Real relief is rougher than the 30 m grid, so this is a lower bound.\n', r.excess_m, 100 * (r.ratio - 1), r.length3d_m / 1000, r.map_length_m / 1000);
