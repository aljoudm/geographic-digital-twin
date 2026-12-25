function T = run_tests(opts)
%RUN_TESTS  Run the sitetwin tests and print a table of required vs actual results.
%   run_tests                 offline tests only (no internet needed)
%   run_tests(Network=true)   also the download tests (downloads DEM tiles, queries Overpass)
%
%   Checks that compare with the original source repositories are SKIPPED (not passed) unless the
%   environment variable SITETWIN_SOURCES points to the folder holding the two clones.
arguments
    opts.Network (1,1) logical = false
end
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root, 'toolbox'));  addpath(fullfile(root, 'tests'));
names = ["test_boundary" "test_terrain_offline" "test_roads_offline" "test_layers_offline" "test_view_offline" "test_terrainfile_offline" "test_userlayers_offline" "test_sudair_sources" "test_lines_offline" "test_bathymetry_offline" "test_site_c_outlines" "test_site_c_new_outlines" "test_surface_offline" "test_viewshed_offline" "test_length3d_offline" "test_export_offline" "test_viewer_template" "test_imagery_offline" "test_s2_offset" "test_file_imagery" "test_viewer_online" "test_photo_style" "test_contrast" "test_audit"];
if opts.Network
    names = [names "net_terrain" "net_roads" "net_build"];
end
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
for k = 1:numel(names)
    try
        r = feval(names(k));
    catch err
        r = mkrow(names(k) + ": crashed", "no error", err.message, false);
    end
    rows = [rows, r(:)']; %#ok<AGROW>
end
fprintf('\n%-58s | %-34s | %-52s | %s\n', 'check', 'required', 'actual', 'result');
fprintf('%s\n', repmat('-', 1, 160));
for k = 1:numel(rows)
    if rows(k).skipped, res = 'SKIPPED'; elseif rows(k).pass, res = 'PASS'; else, res = 'FAIL'; end
    fprintf('%-58s | %-34s | %-52s | %s\n', clip(rows(k).name, 58), clip(rows(k).required, 34), clip(rows(k).actual, 52), res);
end
nf = nnz(~[rows.pass] & ~[rows.skipped]);
fprintf('\n%d checks: %d passed, %d failed, %d skipped\n', numel(rows), nnz([rows.pass]), nf, nnz([rows.skipped]));
if nargout > 0
    T = struct2table(rows);
end
end

function s = clip(s, n)
s = char(s);
if numel(s) > n, s = [s(1:n-3) '...']; end
end
