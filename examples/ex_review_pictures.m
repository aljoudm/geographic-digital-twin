%EX_REVIEW_PICTURES  Far and near views of the five example sites, land-cover pictures, and photo-style pictures (Tuwaiq 3, Jebel Shams 2, proof site 3).
%   Needs the sites saved by the example scripts (figures/<tag>_s2_site.mat, figures/proof_option2_site.mat, figures/notional_B_site.mat). Pictures are 2048 x 1536 (a 1024 x 768 figure at 192 dpi).
%   Files go to outDir (default figures/review, ignored by git). Open data only: Copernicus DEM, OpenStreetMap, Sentinel-2, ESA WorldCover; for the proof site NAIP and 3DEP.
%   Diriyah: footprints larger than 50 000 m2 are left out (a walled compound drawn as one polygon is not one building; see the note on the picture).
%   "Notional Site" is a fictional facility on real terrain.
here = fileparts(mfilename('fullpath'));  root = fileparts(here);  addpath(root);
if ~exist('outDir', 'var'), outDir = fullfile(root, 'figures', 'review'); end
if ~isfolder(outDir), mkdir(outDir); end
fig = fullfile(root, 'figures');  sz = [1024 768];
save_ = @(f, name) saveExact(f, fullfile(outDir, name));
S = struct('tag', {'tuwaiq', 'sudair', 'jebel_shams', 'diriyah', 'notional_B'}, 'title', {"Tuwaiq escarpment", "Sudair", "Jebel Shams", "Diriyah", "Notional Site, Layout B (fictional facility on real terrain)"});
for k = 1:numel(S)
    s = sitetwin.load(fullfile(fig, S(k).tag + "_s2_site.mat"));
    if S(k).tag == "sudair", pts = {'Points', mean(s.boundary.ring), 'PointLabels', "solar panel fields"}; else, pts = {}; end
    ring = s.boundary.ring;  half = max(max(ring) - min(ring)) * 111195 / 2;
    f = sitetwin.view3d(s, 'Visible', false, 'Size', sz, 'Title', S(k).title + ": far", pts{:});  save_(f, S(k).tag + "_far.png");  close(f);
    f = sitetwin.view3d(s, 'Visible', false, 'Size', sz, 'Title', S(k).title + ": near", 'View', [-35 26], 'Window', max(0.9 * half, 900), pts{:});  save_(f, S(k).tag + "_near.png");  close(f);
    if isfield(s, 'landcover') && ~isempty(s.landcover)
        f = sitetwin.view3d(s, 'Visible', false, 'Size', sz, 'Landcover', true, 'Title', S(k).title + ": land cover", pts{:});  save_(f, S(k).tag + "_landcover.png");  close(f);
    end
end
% photo style
ph = struct('tag', {'tuwaiq', 'tuwaiq', 'tuwaiq', 'jebel_shams', 'jebel_shams'}, 'view', {[-20 22], [-70 20], [60 24], [-20 22], [110 18]}, 'win', {NaN, 4000, 3500, NaN, 3500});
for k = 1:numel(ph)
    s = sitetwin.load(fullfile(fig, ph(k).tag + "_s2_site.mat"));
    f = sitetwin.view3d(s, Style="photo", Visible=false, Size=sz, View=ph(k).view, Window=ph(k).win);  save_(f, sprintf('photo_%s_%d.png', ph(k).tag, k));  close(f);
end
p2 = sitetwin.load(fullfile(fig, 'proof_option2_site.mat'));
cams = {[-45 14 1500 900]; [-20 30 2600 1300]; [-100 12 2000 1000]};
for k = 1:3
    f = sitetwin.view3d(p2, Style="photo", Visible=false, Size=sz, View=cams{k}(1:2), Distance=cams{k}(3), Window=cams{k}(4));  save_(f, sprintf('photo_proof_%d.png', k));  close(f);
end

function saveExact(f, file)
% the figure is exported at 192 dpi and set to exactly 2048 x 1536 pixels (the window system changes the figure size by a few percent)
tmp = [tempname '.png'];  exportgraphics(f, tmp, 'Resolution', 192);  A = imread(tmp);  delete(tmp);
if ~isequal(size(A, 1:2), [1536 2048]), A = imresize(A, [1536 2048], 'bicubic'); end
imwrite(A, file);
end
