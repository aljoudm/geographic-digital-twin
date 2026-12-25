%EX_RAILWAY  A public railway in Saudi Arabia (Haramain high-speed line, OpenStreetMap) as the route of a site.
%   Needs the internet (terrain tile, OpenStreetMap). Optional variable before running: cacheDir.
%   Joins the ways into one line, reports gaps, samples terrain along it and saves a map and a profile in figDir.
here = fileparts(mfilename('fullpath'));
addpath(fileparts(here));
if ~exist('cacheDir', 'var'), cacheDir = fullfile(tempdir, 'railway_cache'); end
site = sitetwin.build(Center=[23.72 39.815], Radius=12000, CacheDir=cacheDir);
site = sitetwin.addLines(site, Type="railway", CacheDir=cacheDir, AsRoute=true);
Ln = site.lines.railway;  T = site.route;
fprintf('%d ways, %d chain(s): %s km; line %.3f km; %d gap(s); route %d points, %.3f km, max slope %.1f deg\n', height(Ln.ways), numel(Ln.chains), ...
    mat2str(round([Ln.chains.length_m] / 1e3, 2)), Ln.line.length_m / 1e3, height(Ln.gaps), height(T), T.s_m(end) / 1e3, max(T.slope_deg));
if ~exist('figDir', 'var'), figDir = fullfile(pwd, 'sitetwin_figures'); end   % where the files go (set figDir before running to change it)
figdir = figDir;  if ~isfolder(figdir), mkdir(figdir); end
t = site.terrain;
f = figure('Visible', 'off', 'Position', [50 50 1100 900]);
ax = axes(f);  imagesc(ax, t.lon, flipud(t.lat), flipud(double(t.Z)));  set(ax, 'YDir', 'normal');  axis(ax, 'image');  colormap(ax, gray(256));
cb = colorbar(ax);  cb.Label.String = 'height [m]';  hold(ax, 'on');
plot(ax, site.boundary.ring(:, 2), site.boundary.ring(:, 1), 'c-', 'LineWidth', 1);
for c = 1:numel(Ln.chains), plot(ax, Ln.chains(c).lon, Ln.chains(c).lat, '-', 'LineWidth', 1.5); end
plot(ax, T.lon, T.lat, 'r-', 'LineWidth', 2);
if height(Ln.gaps) > 0, plot(ax, Ln.gaps.lon, Ln.gaps.lat, 'mo', 'MarkerSize', 10, 'LineWidth', 2); end
xlabel(ax, 'longitude [deg]');  ylabel(ax, 'latitude [deg]');
title(ax, sprintf('Railway line from OpenStreetMap, route in red (%.1f km), %d gap(s)', T.s_m(end) / 1e3, height(Ln.gaps)));
annotation(f, 'textbox', [0.01 0.005 0.98 0.06], 'String', {char(site.attribution(1)), char(strjoin(string(site.attribution(2:end)), '; '))}, 'EdgeColor', 'none', 'FontSize', 8, 'Interpreter', 'none');
exportgraphics(f, fullfile(figdir, 'railway_map.png'), 'Resolution', 150);  close(f);
f = figure('Visible', 'off', 'Position', [50 50 1100 600]);
subplot(2, 1, 1);  plot(T.s_m / 1e3, T.elev_m, 'k-');  ylabel('height [m]');  grid on;  title('Profile along the railway route (Copernicus GLO-30, 30 m grid)');
subplot(2, 1, 2);  plot(T.s_m / 1e3, T.slope_deg, 'b-');  ylabel('slope [deg]');  xlabel('distance along the route [km]');  grid on;
exportgraphics(f, fullfile(figdir, 'railway_profile.png'), 'Resolution', 150);  close(f);
writetable(T, fullfile(figdir, 'railway_route.csv'));
fprintf('saved %s\n', fullfile(figdir, 'railway_map.png'));
