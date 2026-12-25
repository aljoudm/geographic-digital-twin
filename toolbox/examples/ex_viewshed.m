%EX_VIEWSHED  What is visible from invented observer points: Tuwaiq escarpment, Notional Site C (a fictional facility on real
%   terrain) and a public town with buildings (Diriyah, Riyadh). The observer points are INVENTED (offsets in metres from the
%   middle of each site); they stand for nothing. Eye height 5 m, targets on the ground.
%   Writes realistic 300 dpi figures (open imagery, EOX) into the folder figDir (default: sitetwin_figures in the current folder) (ignored by git).
%   Needs the sites saved by ex_tuwaiq.m, ex_site_c.m and ex_surface.m (figDir/*.mat), else builds them (downloads DEM tiles).
%   LIMIT: the DEM has a 30 m grid; on flat ground a few metres of DEM noise make the result speckled at a 5 m eye height.
here = fileparts(mfilename('fullpath'));  root = fileparts(here);  addpath(root);
if ~exist('figDir', 'var'), figDir = fullfile(pwd, 'sitetwin_figures'); end   % where the files go (set figDir before running to change it)
outDir = figDir;  if ~isfolder(outDir), mkdir(outDir); end
if ~exist('cacheDir', 'var'), cacheDir = sitetwin.internal.defaultCache(); end
noteC = "Notional Site C: fictional facility on real terrain";
ky = 111195;

P = struct('tag', {'tuwaiq', 'siteC', 'diriyah'}, 'file', {'tuwaiq_site.mat', 'siteC_outline1_site.mat', 'diriyah_site.mat'}, ...
    'off', {[800 300; -1500 -500; 0 2000], [-2300 200; 100 -2200; 1900 1600], [-250 -150; 300 250]}, ...   % [east north] metres from the middle
    'range', {3000, 4000, 1200}, 'view', {[-75 24], [-115 24], [-30 28]}, 'window', {3800, 4500, 1500}, 've', {1.5, 1.5, 1}, ...
    'title', {"Tuwaiq escarpment: viewshed from 3 invented points", noteC, "Diriyah (a public town): viewshed from 2 invented points"});
for k = 1:numel(P)
    p = P(k);
    site = sitetwin.load(fullfile(outDir, p.file));
    c = mean(site.boundary.ring);  kx = ky * cosd(c(1));
    O = [c(1) + p.off(:, 2) / ky, c(2) + p.off(:, 1) / kx];
    fprintf('\n== %s ==\n', p.tag);
    [v, s2] = sitetwin.viewshed(site, O, 5, p.range);
    disp(v.observers);  fprintf('%s\n', v.note);
    fprintf('share of the area within range of some observer: %.1f %%, of the route: %.1f %%\n', v.area_in_range_pct, v.route_in_range_pct);
    ttl = p.title;
    if p.tag == "siteC", ttl = noteC; end
    note = v.note;
    if p.tag == "diriyah"
        site = sitetwin.addBuildings(site, 'MarginM', 800, 'CacheDir', cacheDir);
        vb = sitetwin.viewshed(site, O, 5, p.range, 'Buildings', true);
        fprintf('with buildings (heights mostly ASSUMED): area %.1f %% -> %.1f %%, route %.1f %% -> %.1f %%\n', v.area_pct, vb.area_pct, v.route_pct, vb.route_pct);
        [v, s2] = sitetwin.viewshed(site, O, 5, p.range, 'Buildings', true);
        note = v.note + " Buildings on (" + site.buildings.note + ")";
    end
    n = size(O, 1);
    f = sitetwin.view3d(s2, View=p.view, Window=p.window, VerticalExaggeration=p.ve, ColorBy="visible_count", CLim=[-0.5 n + 0.5], Colormap="turbo", ...
        Points=O, Note=note, Title=ttl, Visible=false, ShowBuildings=p.tag == "diriyah");
    exportgraphics(f, fullfile(outDir, sprintf('viewshed_%s_300dpi.png', p.tag)), 'Resolution', 300);  close(f);
    writetable(v.observers, fullfile(outDir, sprintf('viewshed_%s_observers.csv', p.tag)));
end
fprintf('files written to %s\n', char(java.io.File(outDir).getCanonicalPath()));
