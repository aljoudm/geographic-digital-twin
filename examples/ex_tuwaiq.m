%EX_TUWAIQ  A site with a cliff: the Tuwaiq escarpment west of Riyadh.
%   The 3 km circle sits across the 46 E and 25 N DEM tile borders (four tiles are downloaded, about 155 MB,
%   the first time). Writes figures and route.csv into the "figures" folder of this repository
%   (ignored by git). A different cache folder can be used by defining cacheDir before running.
%
%   Terrain: Copernicus DEM GLO-30. Roads: OpenStreetMap contributors, ODbL.
%   LIMIT: the DEM has a 30 m grid and is a surface model. A vertical or overhanging cliff appears as a steep
%   slope over at least one or two cells, so its height and steepness are smoothed (a 200 m escarpment seen
%   here has a steepest face of a few tens of metres at about 35 to 45 degrees, not 90 degrees).

center = [24.95 45.99];                      % start point; the escarpment crosses the circle (checked on the terrain)
radius = 3000;                               % metres
outDir = fullfile(fileparts(mfilename('fullpath')), '..', 'figures');
if ~isfolder(outDir), mkdir(outDir); end
args = {};
if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end

t0 = tic;
site = sitetwin.build('Center', center, 'Radius', radius, args{:});
fprintf('build time %.0f s, %d tile(s)\n', toc(t0), numel(site.terrain.tiles));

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

% figures: camera on the low (west) side, vertical exaggeration written on the figure
ex = 3;
f1 = sitetwin.view3d(site, ColorBy="elevation_m", VerticalExaggeration=ex, View=[-75 28], Window=3500, ...
    Title="Tuwaiq escarpment: elevation (seen from the low, west side)", Visible=false);
exportgraphics(f1, fullfile(outDir, 'tuwaiq_3d_elevation.png'), Resolution=130);
f2 = sitetwin.view3d(site, ColorBy="slope_deg", VerticalExaggeration=ex, View=[-75 28], Window=3500, ...
    Title="Tuwaiq escarpment: slope (seen from the low, west side)", Visible=false);
exportgraphics(f2, fullfile(outDir, 'tuwaiq_3d_slope.png'), Resolution=130);
writetable(T, fullfile(outDir, 'tuwaiq_route.csv'));
fprintf('figures written to %s\n', char(java.io.File(outDir).getCanonicalPath()));
