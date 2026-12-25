%EX_COAST  Sea floor on an open part of the Red Sea coast of Saudi Arabia (no port, no industry in public maps).
%   Needs the internet (terrain tile, OpenStreetMap coastline) and a bathymetry file that YOU downloaded, for example
%   ETOPO 2022 15 arc-second tile N30E030 (NOAA NCEI). Set before running:
%     bathymetryFile = "<folder>\ETOPO_2022_v1_15s_N30E030_surface.tif";
%   Optional: cacheDir. The file is never copied into the repository.
%   It measures how far the terrain coastline and the bathymetry coastline are from the OpenStreetMap shoreline.
here = fileparts(mfilename('fullpath'));
addpath(fileparts(here));
if ~exist('bathymetryFile', 'var'), error('Set bathymetryFile to your ETOPO or GEBCO file (see the help of this example).'); end
if ~exist('cacheDir', 'var'), cacheDir = fullfile(tempdir, 'coast_cache'); end
credit = "NOAA National Centers for Environmental Information. 2022. ETOPO 2022 15 Arc-Second Global Relief Model. NOAA NCEI. https://doi.org/10.25921/fd45-gt74";
site = sitetwin.build(Center=[26.585 36.235], Radius=6000, CacheDir=cacheDir);
site = sitetwin.addBathymetry(site, File=bathymetryFile, Attribution=credit);
B = site.bathymetry;
fprintf('file cell size %.0f m x %.0f m; datum: %s\n', B.cell_m, B.datum);
fprintf('sea %.1f%% of the grid, join flagged approximate on %.1f%%\n', 100 * B.seaFraction, 100 * B.approxFraction);
D = site.layers.seabed_depth_m.values;
fprintf('depth on sea cells: %.0f..%.0f m\n', min(D(:), [], 'omitnan'), max(D(:), [], 'omitnan'));
% ---- true shoreline: OpenStreetMap natural=coastline (a way is a line with land on its left)
t = site.terrain;  bb = t.bbox;
q = sprintf('[out:json][timeout:90];way[natural=coastline](%.5f,%.5f,%.5f,%.5f);out geom;', bb(1), bb(2), bb(3), bb(4));
cf = fullfile(cacheDir, 'coastline.json');
if ~isfile(cf)
    o = struct('Endpoints', ["https://overpass-api.de/api/interpreter" "https://overpass.private.coffee/api/interpreter"], 'MaxAttempts', 2, 'RetryPause', 3, 'Timeout', 60, 'UseCurl', true, 'Verbose', false);
    txt = sitetwin.internal.overpassQuery(q, o);  if isempty(txt), error('The OSM coastline could not be downloaded.'); end
    sitetwin.internal.writeText(cf, txt);
end
J = jsondecode(sitetwin.internal.readText(cf));  ky = 111195;  kx = ky * cosd(mean(bb([1 3])));
P = zeros(0, 2);
for k = 1:numel(J.elements)
    g = J.elements(k).geometry;  x = [g.lon]' * kx;  y = [g.lat]' * ky;
    s = [0; cumsum(hypot(diff(x), diff(y)))];  qq = unique([0:10:s(end), s(end)])';
    P = [P; interp1(s, x, qq), interp1(s, y, qq)]; %#ok<AGROW>
end
pd = @(A, B) sqrt((A(:, 1) - B(:, 1)').^2 + (A(:, 2) - B(:, 2)').^2);    % distances between two sets of points (base MATLAB)
distTo = @(lat, lon) min(pd(P, [lon(:) * kx, lat(:) * ky]), [], 1)';
Z = double(t.Z);  [LO, LA] = meshgrid(t.lon, t.lat);
sea = Z <= 0;  edge = sea & imdilate(~sea, ones(3));
dCop = distTo(LA(edge), LO(edge));
% bathymetry coastline: where the file's own heights change sign (its 0 m line), on the terrain grid
Bf = site.layers.bathymetry_file_m.values;
bEdge = (Bf < 0) & imdilate(Bf >= 0, ones(3));
dBat = distTo(LA(bEdge), LO(bEdge));
% the other way round: for every point of the OSM shoreline, the distance to the nearest coast cell of each source
Q = [LO(edge) * kx, LA(edge) * ky];  Qb = [LO(bEdge) * kx, LA(bEdge) * ky];
sOsm = P;  dOsmCop = min(pd(Q, sOsm), [], 1)';  dOsmBat = min(pd(Qb, sOsm), [], 1)';
ap = site.layers.coast_join_approx.values;  F = griddedInterpolant({flipud(t.lat), t.lon}, flipud(ap), 'nearest', 'none');
inFlag = F(sOsm(:, 2) / ky, sOsm(:, 1) / kx);
fprintf('OSM shoreline (%d points) to the nearest TERRAIN coast cell:   median %.0f m, 90%% %.0f m, max %.0f m\n', size(P, 1), median(dOsmCop), prctile(dOsmCop, 90), max(dOsmCop));
fprintf('OSM shoreline to the nearest BATHYMETRY 0 m cell:               median %.0f m, 90%% %.0f m, max %.0f m\n', median(dOsmBat), prctile(dOsmBat, 90), max(dOsmBat));
fprintf('terrain coast cells to the OSM shoreline: median %.0f m, 90%% %.0f m, max %.0f m (%d cells)\n', median(dCop), prctile(dCop, 90), max(dCop), numel(dCop));
fprintf('bathymetry 0 m cells to the OSM shoreline (includes islands and reef flats): median %.0f m, 90%% %.0f m, max %.0f m (%d cells)\n', median(dBat), prctile(dBat, 90), max(dBat), numel(dBat));
fprintf('share of the OSM shoreline that lies inside the cells flagged coast_join_approx: %.1f%%\n', 100 * mean(inFlag == 1));
% ---- figure: terrain with the sea floor, imagery draped, sources credited
if ~exist('figDir', 'var'), figDir = fullfile(pwd, 'sitetwin_figures'); end   % where the files go (set figDir before running to change it)
figdir = figDir;  if ~isfolder(figdir), mkdir(figdir); end
s2 = sitetwin.addImagery(site, CacheDir=cacheDir, Verbose=false);
s2.terrain.Z = single(s2.layers.elevation_with_sea_m.values);
s2.attribution = [s2.attribution(:); string(site.attribution(end))];
f = sitetwin.view3d(s2, VerticalExaggeration=2, Visible=false, View=[-90 22], Title="Red Sea coast: terrain and sea floor (ETOPO 2022), looking east");
exportgraphics(f, fullfile(figdir, 'coast_seafloor_3d.png'), 'Resolution', 150);  close(f);
fprintf('saved %s\n', fullfile(figdir, 'coast_seafloor_3d.png'));
