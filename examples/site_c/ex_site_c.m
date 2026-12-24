%EX_SITE_C  "Notional Site C": a fictional facility on real terrain (nothing is built; the fence outline is drawn by hand).
%   Outputs with sitetwin only: length, area, terrain, slope, road distance, route.csv, the elevation profile along the
%   fence, one realistic 300 dpi figure with open imagery (EOX) and the offline viewer page. Files go to the "figures"
%   folder of this repository (ignored by git). Choose the outline by defining outline = 1, 2 or 3 before running
%   (default 1, see ex_site_c_outlines.m); cacheDir may be defined too. Row 1 of the route is the main gate and the
%   route runs clockwise seen from above (see ROUTE_CSV.md).
%
%   Terrain: Copernicus DEM GLO-30. Roads: OpenStreetMap contributors, ODbL.
%   Imagery: Sentinel-2 cloudless (https://s2maps.eu) by EOX IT Services GmbH, contains modified Copernicus Sentinel data 2016, CC BY 4.0.
here = fileparts(mfilename('fullpath'));  outDir = fullfile(here, '..', '..', 'figures');
if ~isfolder(outDir), mkdir(outDir); end
if ~exist('outline', 'var'), outline = 1; end
args = {};  if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
note = "Notional Site C: fictional facility on real terrain";
tag = sprintf('siteC_outline%d', outline);

site = sitetwin.build('Boundary', fullfile(here, sprintf('outline_%d.csv', outline)), 'RoadClasses', "all", args{:});
site = sitetwin.addImagery(site, 'Provider', "eox", args{:});
sitetwin.save(site, fullfile(outDir, [tag '_site.mat']));
s = fence_stats(site);  disp(struct2table(s));
T = site.route;
fprintf('%s\nlength %.3f km, area %.3f km2, terrain %dx%d cells, %.0f..%.0f m, route %d points\n', note, site.boundary.length_km, ...
    site.boundary.area_km2, size(site.terrain.Z), min(site.terrain.Z(:)), max(site.terrain.Z(:)), height(T));

% route.csv: one comment line first (lines starting with # are skipped by readtable(..., 'CommentStyle', '#'))
f = fullfile(outDir, [tag '_route.csv']);
fid = fopen(f, 'w');  fprintf(fid, '# %s. Row 1 = main gate, clockwise seen from above, closed (last row = first). See examples/site_c/ROUTE_CSV.md\n', note);  fclose(fid);
writetable(T, f, 'WriteMode', 'append', 'WriteVariableNames', true);

% elevation profile along the fence
fg = figure('Visible', 'off', 'Position', [50 50 1200 650]);
ax1 = subplot(2, 1, 1);  area(ax1, T.s_m / 1000, T.elev_m, 'FaceColor', [.85 .78 .62], 'EdgeColor', [.4 .3 .1]);  hold(ax1, 'on');
plot(ax1, 0, T.elev_m(1), 'v', 'MarkerFaceColor', 'r', 'MarkerEdgeColor', 'r');  text(ax1, 0.05, T.elev_m(1) + 8, 'main gate');
ylim(ax1, [min(T.elev_m) - 20, max(T.elev_m) + 30]);  ylabel(ax1, 'elevation [m]');  grid(ax1, 'on');
title(ax1, note + ": elevation along the fence (clockwise from the gate)");
ax2 = subplot(2, 1, 2);  plot(ax2, T.s_m / 1000, T.slope_deg, 'Color', [.6 .1 .1]);  hold(ax2, 'on');  yline(ax2, 25, '--k', '25 deg');
ylabel(ax2, 'slope [deg]');  xlabel(ax2, 'distance along the fence [km]');  grid(ax2, 'on');
annotation(fg, 'textbox', [0.01 0.005 0.98 0.04], 'String', 'Terrain: Copernicus DEM GLO-30 (30 m grid; slope is the slope of that grid, steeper short faces are smoothed). Roads: OpenStreetMap contributors, ODbL.', 'EdgeColor', 'none', 'FontSize', 8);
exportgraphics(fg, fullfile(outDir, [tag '_profile.png']), 'Resolution', 150);  close(fg);

% one realistic 300 dpi figure (open imagery), seen from the plain towards the mountain
fg = sitetwin.view3d(site, View=[-115 24], Window=4500, VerticalExaggeration=1.5, Title=note, Visible=false);
exportgraphics(fg, fullfile(outDir, [tag '_realistic_300dpi.png']), 'Resolution', 300);  close(fg);

% the offline viewer page
sitetwin.viewer(site, Mode="none", File=fullfile(outDir, [tag '_viewer.html']), Title=note);
fprintf('files written to %s\n', char(java.io.File(outDir).getCanonicalPath()));
disp(T.Properties.VariableNames);  disp(T.Properties.VariableUnits);
