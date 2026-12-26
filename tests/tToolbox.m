function tests = tToolbox
%TTOOLBOX  Function-based tests (MATLAB Testing Framework). One test per check file in this folder.
%   Every check file (check_*.m) returns rows of "name, required, actual, pass, skipped" (see mkrow.m). Each row is one verification here, so
%   no check is lost. A row that is skipped (because a program or data set is not available) is logged with its reason, not counted as passed.
%   Tests that need the internet are not in this file (tests/run_tests.m runs them with Network=true).
tests = functiontests(localfunctions);
end

function setupOnce(tc)
root = fileparts(fileparts(mfilename('fullpath')));
tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'toolbox')));
tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'tests')));
end

function testAbout(tc)
setappdata(0, 'sitetwinChecks', 1);
info = sitetwin.about();
tc.verifyMatches(char(info.version), '^\d+\.\d+\.\d+$');
tc.verifyEqual(info.version, buildVersion());
end

function testBoundary(tc),            runCheck(tc, @check_boundary); end
function testTerrainOffline(tc),      runCheck(tc, @check_terrain_offline); end
function testTerrainHighlat(tc),      runCheck(tc, @check_terrain_highlat); end
function testTerrainSea(tc),          runCheck(tc, @check_terrain_sea); end
function testRoadsOffline(tc),        runCheck(tc, @check_roads_offline); end
function testLayersOffline(tc),       runCheck(tc, @check_layers_offline); end
function testViewOffline(tc),         runCheck(tc, @check_view_offline); end
function testTerrainFileOffline(tc),  runCheck(tc, @check_terrainfile_offline); end
function testUserLayersOffline(tc),   runCheck(tc, @check_userlayers_offline); end
function testSudairSources(tc),       runCheck(tc, @check_sudair_sources); end
function testLinesOffline(tc),        runCheck(tc, @check_lines_offline); end
function testBathymetryOffline(tc),   runCheck(tc, @check_bathymetry_offline); end
function testSurfaceOffline(tc),      runCheck(tc, @check_surface_offline); end
function testViewshedOffline(tc),     runCheck(tc, @check_viewshed_offline); end
function testLength3dOffline(tc),     runCheck(tc, @check_length3d_offline); end
function testExportOffline(tc),       runCheck(tc, @check_export_offline); end
function testImageryOffline(tc),      runCheck(tc, @check_imagery_offline); end
function testFileImagery(tc),         runCheck(tc, @check_file_imagery); end
function testViewerTemplate(tc),      runCheck(tc, @check_viewer_template); end
function testViewerOnline(tc),        runCheck(tc, @check_viewer_online); end
function testPhotoStyle(tc),          runCheck(tc, @check_photo_style); end
function testS2Offset(tc),            runCheck(tc, @check_s2_offset); end
function testSiteCOutlines(tc),       runCheck(tc, @check_site_c_outlines); end
function testSiteCNewOutlines(tc),    runCheck(tc, @check_site_c_new_outlines); end
function testContrast(tc),            runCheck(tc, @check_contrast); end
function testAudit(tc),               runCheck(tc, @check_audit); end
function testHelp(tc),                runCheck(tc, @check_help); end
function testNoStats(tc),             runCheck(tc, @check_nostats); end
function testReliability(tc),         runCheck(tc, @check_reliability); end
function testLiveScripts(tc),         runCheck(tc, @check_live_scripts); end
function testFormats(tc),             runCheck(tc, @check_formats); end
function testDocsCode(tc),            runCheck(tc, @check_docs_code); end
function testDocsLinks(tc),           runCheck(tc, @check_docs_links); end
function testProducts(tc),            runCheck(tc, @check_products); end

function runCheck(tc, fh)
rows = fh();
n = 0; if isappdata(0, 'sitetwinChecks'), n = getappdata(0, 'sitetwinChecks'); end
setappdata(0, 'sitetwinChecks', n + numel(rows));
for k = 1:numel(rows)
    if rows(k).skipped
        tc.log(1, sprintf('SKIPPED %s: %s', rows(k).name, rows(k).actual));
    else
        tc.verifyTrue(logical(rows(k).pass), sprintf('%s (required: %s; actual: %s)', rows(k).name, rows(k).required, rows(k).actual));
    end
end
end

function v = buildVersion()
root = fileparts(fileparts(mfilename('fullpath')));
txt = fileread(fullfile(root, 'toolbox', 'Contents.m'));
t = regexp(txt, '%\s*Version\s+(\d+\.\d+\.\d+)', 'tokens', 'once');
v = string(t{1});
end
