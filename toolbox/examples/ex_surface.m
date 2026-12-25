%EX_SURFACE  Streams, buildings and land cover on three places: the Tuwaiq escarpment, Notional Site C (a fictional
%   facility on real terrain) and a public town (Diriyah, Riyadh) that does have buildings in OpenStreetMap.
%   Writes realistic 300 dpi figures (open imagery: Sentinel-2 cloudless by EOX) and viewer pages into the folder figDir (default: sitetwin_figures in the current folder)
%   of this repository (ignored by git). It uses the sites saved by ex_tuwaiq.m and ex_site_c.m (figures/tuwaiq_site.mat,
%   figures/siteC_outline1_site.mat) if they exist, else builds them (this downloads DEM tiles). The town is built with
%   sitetwin.build (one DEM tile) and buildings come from OpenStreetMap (Overpass).
%
%   Land cover needs the ESA WorldCover tile(s) (3 x 3 degrees, 3 to 15 MB each, from the public AWS bucket esa-worldcover).
%   They are only used if present in the cache folder or if you set  allowWorldCoverDownload = true  before running.
%
%   Streams are COMPUTED from the 30 m DEM, not observed. Heights of buildings without a height tag are ASSUMED (6 m).
here = fileparts(mfilename('fullpath'));  root = fileparts(here);
addpath(root);
if ~exist('figDir', 'var'), figDir = fullfile(pwd, 'sitetwin_figures'); end   % where the files go (set figDir before running to change it)
outDir = figDir;  if ~isfolder(outDir), mkdir(outDir); end
if ~exist('allowWorldCoverDownload', 'var'), allowWorldCoverDownload = false; end
if ~exist('cacheDir', 'var'), cacheDir = sitetwin.internal.defaultCache(); end
noteC = "Notional Site C: fictional facility on real terrain";

place = struct('tag', {'tuwaiq', 'siteC', 'diriyah'}, ...
    'file', {'tuwaiq_site.mat', 'siteC_outline1_site.mat', 'diriyah_site.mat'}, ...
    'view', {[-75 24], [-115 24], [-30 28]}, 'window', {3800, 4500, 1500}, 've', {1.5, 1.5, 1}, ...
    'title', {"Tuwaiq escarpment, seen from the west", noteC, "Diriyah (a public town), seen from the south-west"});
for k = 1:numel(place)
    p = place(k);
    f = fullfile(outDir, p.file);
    if isfile(f)
        site = sitetwin.load(f);
    else
        switch p.tag
            case 'tuwaiq', site = sitetwin.build('Center', [24.94 45.99], 'Radius', 3000, 'CacheDir', cacheDir);
            case 'siteC',  site = sitetwin.build('Boundary', fullfile(here, 'site_c', 'outline_1.csv'), 'RoadClasses', "all", 'CacheDir', cacheDir);
            case 'diriyah', site = sitetwin.build('Center', [24.7347 46.5731], 'Radius', 1500, 'RoadClasses', "all", 'CacheDir', cacheDir);
        end
    end
    if ~isfield(site, 'imagery') || isempty(site.imagery), site = sitetwin.addImagery(site, 'Provider', "eox", 'CacheDir', cacheDir); end
    site = sitetwin.addStreams(site);
    site = sitetwin.addBuildings(site, 'MarginM', 800, 'CacheDir', cacheDir);
    fprintf('\n== %s ==\n%s\n%s\n', p.tag, site.streams.note, site.buildings.note);
    fprintf('streams: %d lines, %d channel cells, %.1f km, threshold %.2f km2\n', numel(site.streams.lines), site.streams.nChannelCells, site.streams.length_km, site.streams.threshold_km2);
    useLC = false;
    tiles = sitetwin.internal.worldcoverTiles(site.terrain.bbox);
    have = all(arrayfun(@(t) isfile(fullfile(cacheDir, "ESA_WorldCover_10m_2021_v200_" + t + "_Map.tif")), tiles));
    if have || allowWorldCoverDownload
        site = sitetwin.addLandcover(site, 'CacheDir', cacheDir);  useLC = true;
        disp(site.landcover.classes(site.landcover.classes.percent_in_grid > 0, {'code', 'name', 'percent_in_grid', 'percent_in_boundary'}));
    else
        fprintf('land cover: WorldCover tile(s) %s not in the cache and downloads are not allowed here: skipped\n', strjoin(tiles, ', '));
    end
    sitetwin.save(site, fullfile(outDir, strrep(p.file, '_site.mat', '_surface.mat')));
    % one realistic 300 dpi figure per site
    f1 = sitetwin.view3d(site, View=p.view, Window=p.window, VerticalExaggeration=p.ve, Title=p.title, Visible=false, ShowStreams=p.tag ~= "diriyah", Landcover=false);
    exportgraphics(f1, fullfile(outDir, sprintf('surface_%s_300dpi.png', p.tag)), 'Resolution', 300);  close(f1);
    if useLC
        f2 = sitetwin.view3d(site, View=p.view, Window=p.window, VerticalExaggeration=p.ve, Title=p.title, Visible=false, Landcover=true);
        exportgraphics(f2, fullfile(outDir, sprintf('surface_%s_landcover_300dpi.png', p.tag)), 'Resolution', 300);  close(f2);
    end
    sitetwin.viewer(site, Mode="none", File=fullfile(outDir, sprintf('surface_%s_viewer.html', p.tag)), Title=p.title);
end
fprintf('files written to %s\n', char(java.io.File(outDir).getCanonicalPath()));
