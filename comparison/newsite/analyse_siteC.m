%ANALYSE_SITEC  Differences of the two sides for Notional Site C (needs both res_*.mat from run_attempt.sh).
here = fileparts(mfilename('fullpath'));
if ~exist('workRoot', 'var'), error('Set workRoot (the folder that holds siteC/edited and siteC/st) first.'); end
W = [workRoot '/siteC'];
O = load([W '/edited/res_original_siteC.mat']).res;  S = load([W '/st/res_sitetwin_siteC.mat']).res;
fprintf('length km: original %.6f, sitetwin %.6f, diff %.2e\n', O.length_km, S.length_km, S.length_km - O.length_km);
fprintf('area km2: original %.6f, sitetwin %.6f, diff %.2e\n', O.area_km2, S.area_km2, S.area_km2 - O.area_km2);
fprintf('terrain: original %dx%d lat %.5f..%.5f lon %.5f..%.5f | sitetwin %dx%d lat %.5f..%.5f lon %.5f..%.5f\n', size(O.Z), min(O.lat), max(O.lat), min(O.lon), max(O.lon), size(S.Z), min(S.lat), max(S.lat), min(S.lon), max(S.lon));
[li, ia] = ismembertol(O.lat(:), S.lat(:), 1e-9, 'DataScale', 1);  [lj, ja] = ismembertol(O.lon(:), S.lon(:), 1e-9, 'DataScale', 1);
fprintf('shared rows %d, columns %d\n', nnz(li), nnz(lj));
cmp = @(a, b, nm) fprintf('%-9s max |diff| %.4g, median |diff| %.4g, cells differing by >1e-6: %d of %d\n', nm, max(abs(a(:)-b(:))), median(abs(a(:)-b(:))), nnz(abs(a(:)-b(:)) > 1e-6), numel(a));
ri = find(li);  cj = find(lj);
cmp(double(O.Z(ri, cj)), double(S.Z(ia(ri), ja(cj))), 'terrain');
cmp(O.slope(ri, cj), S.slope(ia(ri), ja(cj)), 'slope');
cmp(O.roadDist(ri, cj), S.roadDist(ia(ri), ja(cj)), 'roadDist');
fprintf('roads read: original %d ways, sitetwin %d ways\n', O.nRoads, S.nRoads);
a = O.route;  b = S.route;
fprintf('route rows: original %d, sitetwin %d; last s_m %.3f vs %.3f\n', height(a), height(b), a.s_m(end), b.s_m(end));
n = min(height(a), height(b));
for v = ["s_m" "lat" "lon" "elev_m" "slope_deg" "road_dist_m"], fprintf('  route %-11s max |diff| on %d rows: %.4g\n', v, n, max(abs(a.(v)(1:n) - b.(v)(1:n)))); end
fprintf('route start: original (%.5f, %.5f), sitetwin (%.5f, %.5f)\n', a.lat(1), a.lon(1), b.lat(1), b.lon(1));
% same positions: sample both grids at the ORIGINAL route points
G = @(R, V) interp2(R.lon(:)', flipud(R.lat(:)), flipud(V), a.lon, a.lat, 'linear');
fprintf('same positions (original route points): elev diff max %.3g, slope diff max %.3g, road distance diff max %.3g m (median %.3g)\n', ...
    max(abs(G(O, double(O.Z)) - G(S, double(S.Z)))), max(abs(G(O, O.slope) - G(S, S.slope))), max(abs(G(O, O.roadDist) - G(S, S.roadDist))), median(abs(G(O, O.roadDist) - G(S, S.roadDist))));
d = abs(O.roadDist - S.roadDist);  fprintf('road distance: original max %.0f m, sitetwin max %.0f m; sitetwin minus original: median %.1f m, 95%% %.1f m\n', max(O.roadDist(:)), max(S.roadDist(:)), median(S.roadDist(:) - O.roadDist(:)), prctile(S.roadDist(:) - O.roadDist(:), 95));
fprintf('cells where sitetwin differs by more than 100 m: %d of %d\n', nnz(d > 100), numel(d));
% lines
repoRoot = fileparts(fileparts(here));  addpath(here);  addpath(fullfile(fileparts(here), 'toolbox'));
fo = string(fullfile(here, 'driver_original_siteC.m'));  fs = string(fullfile(here, 'driver_sitetwin_siteC.m'));
nO = count_lines(fo);  nS = count_lines(fs);
harn = @(f) nnz(startsWith(strtrim(splitlines(string(fileread(f)))), ["res = " "save(" "t = site.terrain"]));
fprintf('driver code lines: original %d (of which %d only collect results for the comparison), sitetwin %d (of which %d)\n', nO, harn(fo), nS, harn(fs));
cur = pwd;  cd([W '/edited']);  addpath('config');  addpath(genpath('src'));  addpath('third_party/dasmap');
fl = string(matlab.codetools.requiredFilesAndProducts(fo));  cd(cur);
fl = fl(startsWith(fl, [strrep(W, '/', filesep) filesep 'edited']) & ~endsWith(fl, 'driver_original_siteC.m'));
fprintf('original: library files run %d, code lines %d (the 2 edited files %d)\n', numel(fl), sum(count_lines(fl)), sum(count_lines(fl(contains(fl, ["fetch_boundary_sudair" "prepare_terrain_sudair"])))));
addpath(fullfile(repoRoot, 'toolbox'));
gl = string(matlab.codetools.requiredFilesAndProducts(fs));  gl = gl(startsWith(gl, repoRoot) & ~contains(gl, [filesep 'comparison' filesep]));
fprintf('sitetwin: library files run %d, code lines %d\n', numel(gl), sum(count_lines(gl)));
