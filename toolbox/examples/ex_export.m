%EX_EXPORT  Write the boundary, route, invented points and zones of the Tuwaiq circle and of Notional Site C (a fictional facility on
%   real terrain) to GeoJSON and KML, read the files back, and draw a figure FROM THE GEOJSON FILE (not from the site) on open
%   imagery (Sentinel-2 cloudless by EOX). The points are invented; the zone numbers carry no meaning.
%   Needs the sites saved by ex_tuwaiq.m and ex_site_c.m (figDir/*.mat). Files go to the folder figDir (default: sitetwin_figures in the current folder) (ignored by git).
here = fileparts(mfilename('fullpath'));  root = fileparts(here);  addpath(root);
if ~exist('figDir', 'var'), figDir = fullfile(pwd, 'sitetwin_figures'); end   % where the files go (set figDir before running to change it)
outDir = figDir;
noteC = "fictional facility on real terrain";
ky = 111195;
P = struct('tag', {'tuwaiq', 'siteC'}, 'file', {'tuwaiq_site.mat', 'siteC_outline5_s2_site.mat'}, 'off', {[800 300; -1500 -500; 0 2000], [-2300 200; 100 -2200; 1900 1600]}, ...
    'name', {"Tuwaiq escarpment (3 km circle)", "Notional Site, Layout B"});
for k = 1:numel(P)
    p = P(k);
    site = sitetwin.load(fullfile(outDir, p.file));
    site.route = sitetwin.route(site.boundary, site.terrain, site.layers);
    site = sitetwin.addZones(site, Layers="slope_deg", K=3, CellSize=500, Replicates=20);
    c = mean(site.boundary.ring);  kx = ky * cosd(c(1));
    Pt = table(c(1) + p.off(:, 2) / ky, c(2) + p.off(:, 1) / kx, "invented point " + (1:3)', [5; 5; 5], 'VariableNames', {'lat', 'lon', 'name', 'eye_m'});
    desc = "Invented points; zone numbers carry no meaning.";
    note = "";  if p.tag == "siteC", note = noteC; end
    base = fullfile(outDir, "export_" + p.tag);
    ij = sitetwin.export(site, base + ".geojson", Points=Pt, Name=p.name, Description=desc, Note=note, Overwrite=true);
    ik = sitetwin.export(site, base + ".kml", Points=Pt, Name=p.name, Description=desc, Note=note, Overwrite=true);
    fprintf('\n== %s ==\n%s: %d features, %d B\n%s: %d features, %d B\n', p.tag, ij.file, ij.features, ij.bytes, ik.file, ik.features, ik.bytes);
    disp(ij.counts);
    % read back
    G = jsondecode(fileread(base + ".geojson"));  F = G.features;  if ~iscell(F), F = num2cell(F); end
    kind = string(cellfun(@(f) f.properties.kind, F, 'UniformOutput', false));
    gt = readgeotable(base + ".geojson");  kt = readgeotable(base + ".kml");
    fprintf('read back: geojson %d features (%d rows by readgeotable), kml %d rows by readgeotable\n', numel(F), height(gt), height(kt));
    b = F{find(kind == "boundary", 1)};  bc = reshape(b.geometry.coordinates, [], 2);
    r = F{find(kind == "route", 1)};  rc = r.geometry.coordinates;
    fprintf('boundary: %d vertices, route: %d points, length %.3f m (map) %.3f m (ground), area %.4f km2\n', size(bc, 1), size(rc, 1), r.properties.length_m, r.properties.length3d_m, b.properties.area_km2);
    % figure drawn from the file
    im = site.imagery;  ib = im.bbox;
    fg = figure('Visible', 'off', 'Position', [50 50 1300 1000], 'Color', 'w');
    ax = axes(fg);  hold(ax, 'on');
    image(ax, [ib(2) ib(4)], [ib(3) ib(1)], sitetwin.internal.enhanceImagery(double(im.rgb) / 255));
    set(ax, 'YDir', 'normal');
    cm = [0.1 0.7 0.2; 1 0.8 0; 0.9 0.1 0.1];
    for q = find(kind == "zone_square")'
        co = F{q}.geometry.coordinates;  co = reshape(co, [], 2);
        patch(ax, co(:, 1), co(:, 2), cm(F{q}.properties.zone, :), 'FaceAlpha', 0.30, 'EdgeColor', 'none');
    end
    for q = find(kind == "zone_run")'
        co = F{q}.geometry.coordinates;
        plot(ax, co(:, 1), co(:, 2), '-', 'Color', cm(F{q}.properties.zone, :), 'LineWidth', 4);
    end
    plot(ax, bc(:, 1), bc(:, 2), '-', 'Color', [1 1 1], 'LineWidth', 1.2);
    plot(ax, rc(:, 1), rc(:, 2), '.', 'Color', [0 0 0], 'MarkerSize', 3);
    for q = find(kind == "point")'
        co = F{q}.geometry.coordinates;
        plot(ax, co(1), co(2), 'o', 'MarkerFaceColor', [1 0 1], 'MarkerEdgeColor', 'w', 'MarkerSize', 10);
        text(ax, co(1), co(2), "  " + string(F{q}.properties.name), 'Color', 'w', 'FontWeight', 'bold', 'FontSize', 10, 'BackgroundColor', [0 0 0 0.45], 'Margin', 1);
    end
    axis(ax, 'tight');  xl = xlim(ax);  yl = ylim(ax);  pad = 0.08 * max(diff(xl) * cosd(c(1)), diff(yl)) ;
    set(ax, 'DataAspectRatio', [1 cosd(c(1)) 1], 'XLim', xl + [-1 1] * pad / cosd(c(1)), 'YLim', yl + [-1 1] * pad, 'TickLabelInterpreter', 'none');
    xlabel(ax, 'longitude [deg]');  ylabel(ax, 'latitude [deg]');  grid(ax, 'on');
    ttl = p.name;  if note ~= "", ttl = ttl + " (" + note + ")"; end
    title(ax, ttl + ": drawn from " + string(ij.file(find(ij.file == filesep, 1, 'last') + 1:end)) + " (zones: colour = zone number, no meaning)", 'Interpreter', 'none');
    att = unique([string(G.attribution(:)); string(im.attribution)], 'stable');
    annotation(fg, 'textbox', [0.01 0.005 0.98 0.08], 'String', cellstr(att), 'EdgeColor', 'none', 'FontSize', 7, 'Interpreter', 'none', 'VerticalAlignment', 'bottom');
    exportgraphics(fg, base + "_300dpi.png", 'Resolution', 300);  close(fg);
end
fprintf('files written to %s\n', char(java.io.File(outDir).getCanonicalPath()));
