%EX_TUWAIQ  A site with a cliff: the Tuwaiq escarpment west of Riyadh (the exact location is to be confirmed).
%   The 3 km circle sits across the 46 E and 25 N DEM tile borders (four tiles are downloaded, about 155 MB,
%   the first time). Writes figures, an interactive page, the site file and route.csv into the folder figDir (default: sitetwin_figures in the current folder) of
%   this repository (ignored by git). A different cache folder can be used by defining cacheDir before running;
%
%   Terrain: Copernicus DEM GLO-30. Roads: OpenStreetMap contributors, ODbL. Imagery: see the figure text.
%   LIMIT: the DEM has a 30 m grid and is a surface model. A vertical or overhanging cliff appears as a steep
%   slope over at least one or two cells, so its height and steepness are smoothed (a 200 m escarpment seen
%   here has a steepest face of a few tens of metres at about 35 to 45 degrees, not 90 degrees).

center = [24.94 45.99];                      % the escarpment crosses the circle (checked on the terrain)
radius = 3000;                               % metres
if ~exist('figDir', 'var'), figDir = fullfile(pwd, 'sitetwin_figures'); end   % where the files go (set figDir before running to change it)
outDir = figDir;
if ~isfolder(outDir), mkdir(outDir); end
args = {};
if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
if ~exist('provider', 'var'), provider = "eox"; end

t0 = tic;
site = sitetwin.build('Center', center, 'Radius', radius, args{:});
fprintf('build time %.0f s, %d tile(s)\n', toc(t0), numel(site.terrain.tiles));
site = sitetwin.addImagery(site, 'Provider', provider, args{:});
sitetwin.save(site, fullfile(outDir, 'tuwaiq_site.mat'));

t = site.terrain;  L = site.layers;  T = site.route;
lat = t.lat(:);  lon = t.lon(:)';
ky = 111195;  kx = ky * cosd(mean(lat([1 end])));
[LO, LA] = meshgrid(lon, lat);
in = inpolygon(LO, LA, site.boundary.ring(:,2), site.boundary.ring(:,1));
Z = double(t.Z);  S = L.slope_deg.values;
fprintf('inside the circle: %.0f..%.0f m, max slope %.1f deg\n', min(Z(in)), max(Z(in)), max(S(in)));
fprintf('whole grid:        %.0f..%.0f m, max slope %.1f deg\n', min(Z(:)), max(Z(:)), max(S(:)));

% west-east profile through the centre (this escarpment faces west)
F = griddedInterpolant({flipud(lat), lon}, flipud(Z), 'linear', 'none');
d = (-2500:15:2500)';                        % metres west of the centre
z = F(center(1) * ones(size(d)), center(2) - d / kx);
slope = atand(abs(gradient(z, 15)));
drop = max(z(d < 500)) - min(z(d > -500));
fprintf('profile at %.2f N: plateau %.0f m, foot %.0f m, drop %.0f m, steepest %.1f deg\n', center(1), max(z(d < 500)), min(z(d > -500)), drop, max(slope));
steep = movmean(slope, 3) >= 30;
if any(steep)
    fprintf('part of the profile steeper than 30 deg: %d m wide, %.0f m of height\n', 15 * nnz(steep), max(z(steep)) - min(z(steep)));
else
    fprintf('no part of the profile is steeper than 30 deg\n');
end

% realistic figures from the low (west) side: vertical scale x1 and x2 (written on the figure when it is not 1)
for ve = [1 2]
    f = sitetwin.view3d(site, View=[-75 24], Window=3800, VerticalExaggeration=ve, ...
        Title="Tuwaiq escarpment, seen from the west", Visible=false);
    exportgraphics(f, fullfile(outDir, sprintf('tuwaiq_realistic_x%d.png', ve)), Resolution=130);  close(f);
end
% the data style, coloured by a layer
f = sitetwin.view3d(site, Style="data", ColorBy="slope_deg", VerticalExaggeration=3, View=[-75 28], Window=3500, ...
    Title="Tuwaiq escarpment: slope (seen from the low, west side)", Visible=false);
exportgraphics(f, fullfile(outDir, 'tuwaiq_3d_slope.png'), Resolution=130);  close(f);
% the interactive page (open it with a double click, no internet needed)
v = sitetwin.viewer(site, Mode="none", File=fullfile(outDir, 'tuwaiq_viewer.html'), Title="Tuwaiq escarpment");
writetable(T, fullfile(outDir, 'tuwaiq_route.csv'));
fprintf('files written to %s\n', char(java.io.File(outDir).getCanonicalPath()));
