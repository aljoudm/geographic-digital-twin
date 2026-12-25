%EX_IMAGERY_S2  For the five example sites: add one recent cloud-free Sentinel-2 scene (native 10 m), keep the old imagery for the
%   comparison, and print the numbers before (open EOX mosaic with the old stretch) and after (documented Sentinel-2 chain).
%   Files go to the folder figDir (default: sitetwin_figures in the current folder) (ignored by git). Needs the internet the first time (scene pixels are cached in the temp folder).
here = fileparts(mfilename('fullpath'));  root = fileparts(here);  addpath(root);  addpath(here);
if ~exist('figDir', 'var'), figDir = fullfile(pwd, 'sitetwin_figures'); end   % where the files go (set figDir before running to change it)
fig = figDir;  cacheDir = fullfile(tempdir, 'sitetwin_cache');
S = struct('tag', {'tuwaiq', 'siteC', 'sudair', 'jebel_shams', 'diriyah'}, ...
    'file', {'tuwaiq_site.mat', 'siteC_outline1_site.mat', 'sudair_site.mat', 'jebel_shams_site.mat', 'diriyah_site.mat'});
res = struct('tag', {}, 'before', {}, 'after', {}, 'scene', {}, 'provider_before', {});
for k = 1:numel(S)
    f = fullfile(fig, S(k).file);
    if S(k).tag == "sudair" && ~isfile(f)
        site = sitetwin.build(Boundary=fullfile(here, 'sites', 'sudair.csv'), RoadClasses="major", CacheDir=cacheDir);
        site.imagery = [];
        sitetwin.save(site, f);
    else
        site = sitetwin.load(f);
    end
    % before: the open EOX mosaic with the old stretch (what the earlier viewer showed)
    old = sitetwin.imagery(site.terrain, Provider="eox", CacheDir=cacheDir, Verbose=false);
    rgbOld = uint8(255 * sitetwin.internal.enhanceImagery(double(old.rgb) / 255));
    mb = imagery_metrics(rgbOld, old.mPerPixel);
    site = sitetwin.addImagery(site, Provider="sentinel2", CacheDir=cacheDir);
    im = site.imagery;
    ma = imagery_metrics(im.rgb, (im.bbox(3) - im.bbox(1)) * 111195 / size(im.rgb, 1));
    fprintf('\n%s: scene %s (%s), window cloud %.2f %%\n', S(k).tag, im.scene.id, im.scene.date, im.scene.cloud_window);
    fprintf('  before (EOX + old stretch): %s\n  after  (Sentinel-2 chain):  %s\n', jsonencode(mb), jsonencode(ma));
    res(end+1) = struct('tag', S(k).tag, 'before', mb, 'after', ma, 'scene', im.scene, 'provider_before', 'eox'); %#ok<SAGROW>
    sitetwin.save(site, fullfile(fig, S(k).tag + "_s2_site.mat"));
end
save(fullfile(fig, 'imagery_metrics.mat'), 'res');
