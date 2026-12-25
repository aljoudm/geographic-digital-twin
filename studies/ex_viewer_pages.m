%EX_VIEWER_PAGES  Rebuild the offline viewer pages of the example sites (figures/viewer_<tag>.html), the photo-style pages for Tuwaiq and the proof site,
%   and copy the Tuwaiq, Notional Site and proof-site pages into outDir (default figures/review). Every page is made with the current code, so none is an old build.
%   Needs the saved sites (see ex_review_pictures.m). Open the pages in a normal browser (WebGL); they work offline.
here = fileparts(mfilename('fullpath'));  root = fileparts(here);  addpath(fullfile(root, 'toolbox'));
fig = fullfile(root, 'figures');
if ~exist('outDir', 'var'), outDir = fullfile(fig, 'review'); end
if ~isfolder(outDir), mkdir(outDir); end
T = struct('tag', {'tuwaiq', 'sudair', 'jebel_shams', 'diriyah', 'notional_B'}, 'title', {"Tuwaiq escarpment", "Sudair", "Jebel Shams", "Diriyah", "Notional Site, Layout B (fictional facility on real terrain)"});
for k = 1:numel(T)
    s = sitetwin.load(fullfile(fig, T(k).tag + "_s2_site.mat"));
    o = sitetwin.viewer(s, Mode="none", Title=T(k).title, File=fullfile(fig, "viewer_" + T(k).tag + ".html"));
    fprintf('%s: %.1f MB\n', o.file, o.bytes / 1e6);
end
s = sitetwin.load(fullfile(fig, 'tuwaiq_s2_site.mat'));
sitetwin.viewer(s, Mode="none", Style="photo", Title="Tuwaiq escarpment (photo style)", File=fullfile(fig, 'viewer_tuwaiq_photo.html'));
p = sitetwin.load(fullfile(fig, 'proof_option2_site.mat'));
sitetwin.viewer(p, Mode="none", Title="El Capitan: your own files (NAIP 0.54 m + 3DEP 1 m)", File=fullfile(fig, 'viewer_proof_option2.html'));
sitetwin.viewer(p, Mode="none", Style="photo", Title="El Capitan (photo style)", File=fullfile(fig, 'viewer_proof_option2_photo.html'));
for n = ["viewer_tuwaiq" "viewer_tuwaiq_photo" "viewer_notional_B" "viewer_proof_option2" "viewer_proof_option2_photo"]
    copyfile(fullfile(fig, n + ".html"), fullfile(outDir, n + ".html"));
end
