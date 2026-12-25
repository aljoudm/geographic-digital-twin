%ANALYSE  Numbers for RESULTS.md: M1, M1b, M2, M5 and the time table (needs results/ from measure_all.m).
here = fileparts(mfilename('fullpath'));  repoRoot = fileparts(here);  outDir = fullfile(here, 'results');
fprintf('--- M1: lines of code the user writes or edits\n');
fo = string(fullfile(here, 'driver_original.m'));  fs = [string(fullfile(here, 'driver_sitetwin.m')), string(fullfile(repoRoot, 'studies', 'sudair_road_dist_grid.m'))];
nO = count_lines(fo);  nS = count_lines(fs);
fprintf('original: driver_original.m = %d\n', nO);
fprintf('sitetwin: driver_sitetwin.m = %d, sudair_road_dist_grid.m = %d, total %d\n', nS(1), nS(2), sum(nS));
fprintf('--- M1b: library code that the driver runs (all code lines of the files used)\n');
addpath(fullfile(repoRoot, 'toolbox'));  addpath(fullfile(repoRoot, 'studies'));
if ~exist('workRoot', 'var'), error('Set workRoot (the folder used by measure_all) before running analyse.'); end
w = fullfile(workRoot, 'original');
fl = matlab.codetools.requiredFilesAndProducts(fullfile(repoRoot, 'comparison', 'driver_sitetwin.m'));
fl = string(fl(:));  fl = fl(startsWith(fl, repoRoot) & ~contains(fl, [filesep 'comparison' filesep]));
fprintf('sitetwin: %d files, %d lines (of which studies/ helper %d)\n', numel(fl), sum(count_lines(fl)), sum(count_lines(fl(contains(fl, 'studies')))));
cur = pwd;  cd(w);  addpath('config');  c = sasg_config();
fo2 = matlab.codetools.requiredFilesAndProducts(fullfile(here, 'driver_original.m'));
cd(cur);
fo2 = string(fo2(:));  fo2 = fo2(startsWith(fo2, w));
fprintf('original: %d files, %d lines\n', numel(fo2), sum(count_lines(fo2)));
disp(string(fo2(:)));
fprintf('--- M4: times\n');
T = readtable(fullfile(outDir, 'times.csv'));
for side = ["original" "sitetwin"], for kind = ["cold" "cached"]
    s = T(T.side == side & T.kind == kind & T.ok == 1, :);  allr = T(T.side == side & T.kind == kind, :);
    fprintf('%-9s %-7s runs ok %d, failed attempts %d: %s s; median %.1f, range %.1f..%.1f\n', side, kind, height(s), nnz(allr.ok == 0), mat2str(round(s.seconds', 1)), median(s.seconds), min(s.seconds), max(s.seconds));
end, end
fprintf('--- M5: differences (sitetwin minus original), last runs\n');
O = load(fullfile(outDir, 'res_original.mat')).res;  S = load(fullfile(outDir, 'res_sitetwin.mat')).res;
fprintf('length km: original %.4f, sitetwin %.4f, diff %.4f\n', O.length_km, S.length_km, S.length_km - O.length_km);
fprintf('area km2: original %.4f, sitetwin %.4f, diff %.4f\n', O.area_km2, S.area_km2, S.area_km2 - O.area_km2);
fprintf('terrain size: original %dx%d (lat %.4f..%.4f, lon %.4f..%.4f); sitetwin %dx%d (lat %.4f..%.4f, lon %.4f..%.4f)\n', size(O.Z), min(O.lat), max(O.lat), min(O.lon), max(O.lon), size(S.Z), min(S.lat), max(S.lat), min(S.lon), max(S.lon));
[li, ia] = ismembertol(O.lat, S.lat, 1e-9, 'DataScale', 1);  [lj, ja] = ismembertol(O.lon, S.lon, 1e-9, 'DataScale', 1);
fprintf('shared rows %d, shared columns %d; ', nnz(li), nnz(lj));
if any(li) && any(lj)
    d = double(O.Z(li, lj)) - double(S.Z(ia(li), ja(lj)));  fprintf('max |height diff| on shared cells %.4f m (%d cells)\n', max(abs(d(:))), numel(d));
else
    fprintf('no cells share the same latitude and longitude to 1e-9 deg\n');
    % nearest-cell comparison (reported separately)
    [~, ir] = min(abs(O.lat(:) - S.lat(:)'), [], 1);  [~, ic] = min(abs(O.lon(:) - S.lon(:)'), [], 1);
    fprintf('(nearest-cell: max lat offset %.2e deg, max lon offset %.2e deg)\n', max(abs(O.lat(ir) - S.lat(:))), max(abs(O.lon(ic) - S.lon(:))));
end
fprintf('roads used: original %d ways, sitetwin %d ways\n', O.nRoads, S.nRoads);
CO = O.cells;  CS = S.cells;
fprintf('zones: cells original %d, sitetwin %d\n', height(CO), height(CS));
if height(CO) == height(CS)
    fprintf('cells with a different zone: %d; max score difference %.3e; cells per zone original %s, sitetwin %s\n', nnz(CO.zone ~= CS.zone), max(abs(CO.score - CS.score)), mat2str(accumarray(CO.zone, 1)'), mat2str(accumarray(CS.zone, 1)'));
end
fprintf('--- M5b: where the 145 vs 142 cells come from\n');
ringO = readmatrix(fullfile(w, 'data', 'boundary_perimeter.csv'));  ringS = sitetwin.boundary(Boundary=fullfile(repoRoot, 'studies', 'sites', 'sudair.csv')).ring;
fprintf('boundary ring: original %d vertices, sitetwin %d vertices\n', size(ringO, 1), size(ringS, 1));
if isequal(size(ringO), size(ringS)), fprintf('max |vertex difference| same order: %.2e deg; reversed order: %.2e deg\n', max(abs(ringO(:) - ringS(:))), max(abs(ringO(:) - flipud(ringS(:)))) ); end
cur = pwd;  cd(w);  addpath('config');  c = sasg_config();  m = zone_params();  m.zone_k = 3;
m.lambda_cold_range = [0 1];  m.lambda_neutral_range = [0 1];  m.lambda_hot_range = [0 1];  m.Cov_CCTV = 1;
gcfg.m = m;  gcfg.demMat = fullfile(c.dataDir, 'dem', 'dem_aoi.mat');  gcfg.dataDir = fullfile(c.dataDir, 'roads_major');
ring = ringO;
for frame = ["middle of the bounding box (original driver)" "mean of the vertices (sitetwin)"]
    if startsWith(frame, "middle"), la = mean([min(ring(:,1)) max(ring(:,1))]);  lo = mean([min(ring(:,2)) max(ring(:,2))]);
    else, la = mean(ring(:,1));  lo = mean(ring(:,2)); end
    G = intrinsic_risk_grid(gcfg, la, lo);  Zo = zone_classify(m, ring, G, 250);
    fprintf('original code, frame origin = %s: %d cells, per zone %s\n', frame, Zo.nCells, mat2str(Zo.nZone));
    if startsWith(frame, "mean") && Zo.nCells == height(CS)
        fprintf('   vs sitetwin: zones differ in %d cells; max score diff %.3e\n', nnz(Zo.zone ~= CS.zone), max(abs(Zo.risk - CS.score)));
    end
end
cd(cur);
