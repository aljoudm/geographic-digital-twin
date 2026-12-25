%EX_LENGTH3D  Length along the ground next to the map length, for the fence of Notional Site C (a fictional facility on real
%   terrain), the 3 km circle at the Tuwaiq escarpment and a public town (Diriyah). Also checks that the route made with the
%   new column s3d_m equals the saved route (made before the column existed) in every old column.
%   Needs the sites saved by ex_tuwaiq.m, ex_site_c.m and ex_surface.m (figDir/*.mat). Writes a 300 dpi figure per site and the
%   route csv files (with s3d_m) into the folder figDir (default: sitetwin_figures in the current folder) (ignored by git).
here = fileparts(mfilename('fullpath'));  root = fileparts(here);  addpath(root);
if ~exist('figDir', 'var'), figDir = fullfile(pwd, 'sitetwin_figures'); end   % where the files go (set figDir before running to change it)
outDir = figDir;
noteC = "Notional Site C: fictional facility on real terrain";
P = struct('tag', {'tuwaiq', 'siteC', 'diriyah'}, 'file', {'tuwaiq_site.mat', 'siteC_outline1_site.mat', 'diriyah_site.mat'}, ...
    'view', {[-75 24], [-115 24], [-30 28]}, 'window', {3800, 4500, 1500}, 've', {1.5, 1.5, 1}, 'name', {"Tuwaiq escarpment (3 km circle)", noteC, "Diriyah (3 km circle)"});
for k = 1:numel(P)
    p = P(k);
    site = sitetwin.load(fullfile(outDir, p.file));
    old = site.route;
    site.route = sitetwin.route(site.boundary, site.terrain, site.layers, 'Step', 20);
    same = isequal(old, site.route(:, 1:width(old)));
    r = sitetwin.length3d(site, "boundary");
    fprintf('\n== %s ==\nold route columns identical to the new route: %d (%d old columns)\n', p.tag, same, width(old));
    fprintf('map length  %.3f m\nground length %.3f m  (+%.1f m, x%.5f)\nmean |slope| along the line %.2f deg, steepest piece %.1f deg\n', ...
        r.map_length_m, r.length3d_m, r.excess_m, r.ratio, r.mean_abs_slope_deg, max(site.route.slope_deg));
    fprintf('route: last s_m %.3f, last s3d_m %.3f\n', site.route.s_m(end), site.route.s3d_m(end));
    f = sitetwin.view3d(site, View=p.view, Window=p.window, VerticalExaggeration=p.ve, BoundaryColorBy="slope_deg", ShowStreams=false, Visible=false, ...
        Title=p.name, Note=sprintf('Boundary: map length %.3f km, length over the ground %.3f km (+%.0f m, DEM 30 m: a lower bound).', r.map_length_m / 1e3, r.length3d_m / 1e3, r.excess_m));
    exportgraphics(f, fullfile(outDir, sprintf('length3d_%s_300dpi.png', p.tag)), 'Resolution', 300);  close(f);
    T = site.route;
    if p.tag == "siteC"
        fid = fopen(fullfile(outDir, 'siteC_outline1_route.csv'), 'w');
        fprintf(fid, '# %s. Row 1 = main gate, clockwise seen from above, closed (last row = first). See examples/site_c/ROUTE_CSV.md\n', noteC);  fclose(fid);
        writetable(T, fullfile(outDir, 'siteC_outline1_route.csv'), 'WriteMode', 'append', 'WriteVariableNames', true);
    else
        writetable(T, fullfile(outDir, sprintf('%s_route.csv', p.tag)));
    end
end
fprintf('files written to %s\n', char(java.io.File(outDir).getCanonicalPath()));
