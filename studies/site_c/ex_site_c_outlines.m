%EX_SITE_C_OUTLINES  "Notional Site C": three different fence outlines, a top view and a 3D picture of each.
%   Fictional facility on real terrain. Run make_outlines first (the CSV files are in this folder). Pictures go to
%   the "figures" folder of the repository (ignored by git). cacheDir can be defined before running.
%   Terrain: Copernicus DEM GLO-30. Roads: OpenStreetMap contributors, ODbL. Imagery: Sentinel-2 cloudless (EOX).
here = fileparts(mfilename('fullpath'));  outDir = fullfile(here, '..', '..', 'figures');
if ~isfolder(outDir), mkdir(outDir); end
args = {};  if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
for k = 1:3
    site = sitetwin.build('Boundary', fullfile(here, sprintf('outline_%d.csv', k)), 'RoadClasses', "all", 'Verbose', false, args{:});
    site = sitetwin.addImagery(site, 'Verbose', false, args{:});
    s = fence_stats(site);  disp(struct2table(s));
    ttl = sprintf('Notional Site C, outline %d: fictional facility on real terrain', k);
    f = sitetwin.view3d(site, View=[0 89], Window=4200, Title=ttl + " (top view)", Visible=false);
    exportgraphics(f, fullfile(outDir, sprintf('siteC_outline%d_top.png', k)), Resolution=130);  close(f);
    f = sitetwin.view3d(site, View=[-115 24], Window=4500, VerticalExaggeration=1.5, Title=ttl, Visible=false);
    exportgraphics(f, fullfile(outDir, sprintf('siteC_outline%d_3d.png', k)), Resolution=130);  close(f);
end
