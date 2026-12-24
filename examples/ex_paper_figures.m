%EX_PAPER_FIGURES  Static figures at 300 dpi with Esri World Imagery, for papers (attribution printed on the figure).
%   Reads sites saved with sitetwin.save (for example by ex_tuwaiq) from the "figures" folder and writes
%   <name>_paper_esri_300dpi.png next to them. The Esri imagery is used only for these static pictures:
%   it is NOT stored in the site files, in the viewer pages or in the repository (figures/ is ignored by git).
%   Read the Esri terms of use before publishing: the attribution is required and printed on the figure.
%   Define sites = {file, [az el], windowMetres; ...} before running to choose your own views.

outDir = fullfile(fileparts(mfilename('fullpath')), '..', 'figures');
if ~exist('sites', 'var')
    sites = {'tuwaiq_site.mat', [-75 24], 3800; 'jebel_shams_site.mat', [-20 32], NaN};
end
for k = 1:size(sites, 1)
    site = sitetwin.load(fullfile(outDir, sites{k, 1}));
    site.imagery = [];                                           % never the open image: this figure uses Esri only
    a = string(site.attribution(:));  site.attribution = a(~startsWith(a, "Imagery:"));   % and not its attribution line
    W = sites{k, 3};  ring = site.boundary.ring;
    ky = 111195;  lat0 = mean(ring(:,1));  lon0 = mean(ring(:,2));
    if isnan(W), W = 4500; end
    dLat = (W + 400) / ky;  dLon = (W + 400) / (ky * cosd(lat0));
    box = [lat0 - dLat, lon0 - dLon, lat0 + dLat, lon0 + dLon];
    img = sitetwin.imagery(box, Provider="esri", MaxPixels=6000, MetresPerPixel=1);
    if ~img.available, warning('No Esri imagery for %s; skipped.', sites{k, 1}); continue, end
    fprintf('%s: Esri image %dx%d px, %.2f m per pixel\n', sites{k, 1}, size(img.rgb, 2), size(img.rgb, 1), img.mPerPixel);
    f = sitetwin.view3d(site, Imagery=img, View=sites{k, 2}, Window=sites{k, 3}, Visible=false, Size=[1200 800]);
    [~, nm] = fileparts(sites{k, 1});
    exportgraphics(f, fullfile(outDir, strrep(nm, '_site', '') + "_paper_esri_300dpi.png"), Resolution=300);
    close(f);
end
