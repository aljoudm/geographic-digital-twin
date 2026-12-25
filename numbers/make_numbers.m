%MAKE_NUMBERS  Re-runs the scripts behind NUMBERS.md and saves the results as small text files in numbers/ (no imagery, no terrain).
%   Needs the saved sites of the examples (figures/*.mat, see studies/ex_review_pictures.m), the work copy of the comparison (workRoot), and the sources (SITETWIN_SOURCES).
%   Nothing is adjusted: whatever comes out is written.
outHere = fileparts(mfilename('fullpath'));  root = fileparts(outHere);  addpath(fullfile(root, 'toolbox'));  addpath(fullfile(root, 'tests'));   % (the scripts that are run set their own variable here)
if ~exist('workRoot', 'var'), workRoot = getenv('SITETWIN_COMPARE_WORK'); end          % the folder used by comparison/measure_all.m
% 1. layouts (writes studies/site_c/layouts_comparison.md and figures/notional_layouts_comparison.csv)
if ~exist('cacheDir', 'var'), cacheDir = fullfile(tempdir, 'sitetwin_cache_siteC_B'); end
run(fullfile(root, 'studies', 'site_c', 'ex_notional_layouts.m'));
copyfile(fullfile(root, 'figures', 'notional_layouts_comparison.csv'), fullfile(outHere, 'layouts_comparison.csv'));
% 2. streams against OpenStreetMap (writes numbers/streams_vs_osm.csv)
run(fullfile(root, 'studies', 'streams_vs_osm.m'));
% 3. Sudair: the two programs, 145 and 142 cells (output text of comparison/analyse.m)
sf = fullfile(outHere, 'sudair_comparison.txt');  if isfile(sf), delete(sf); end            % the file is written new each time (diary would append)
diary(sf);  run(fullfile(root, 'comparison', 'analyse.m'));  diary off;
L = string(splitlines(fileread(sf)));  L = strrep(L, string(workRoot) + filesep, "");           % no local path in the file
a = find(startsWith(L, "--- M4"), 1);                                                          % no run times in the file (they depend on the machine and were not measured under controlled conditions)
if ~isempty(a), b = a + find(startsWith(L(a+1:end), "--- "), 1);  if isempty(b), b = numel(L) + 1; end, L(a:b-1) = []; end
L(L == "" & [false; L(1:end-1) == ""]) = [];
writelines(L, sf);
% 4. viewshed against MATLAB's viewshed on a made-up terrain (the rows of tests/check_viewshed_offline.m)
r = check_viewshed_offline();  keep = contains(string({r.name}), 'MATLAB viewshed');
T = struct2table(r(keep));  writetable(T, fullfile(outHere, 'viewshed_vs_matlab.csv'));
disp(T);
