function plan = buildfile
%BUILDFILE  Tasks for buildtool: check the code, run the offline tests, package the toolbox.
%   buildtool check        code analyser on toolbox/ (stops on errors)
%   buildtool test         offline tests (tests that need the internet or another program are skipped with a message)
%   buildtool package      release/<toolbox name>.mltbx from toolbox/ only
%   buildtool              check, test and package
%   The names and folders are in buildUtilities/toolboxConfig.m; this file does not change for another toolbox.
addpath(fullfile(fileparts(mfilename('fullpath')), 'buildUtilities'));    % reachable in every release
plan = buildplan(localfunctions);
plan("test").Dependencies = "check";
plan("package").Dependencies = ["check" "test"];
plan.DefaultTasks = ["check" "test" "package"];
end

function checkTask(~)
% Code analyser over the toolbox folder: errors stop the build, warnings are listed.
cfg = toolboxConfig();
issues = codeIssues(cfg.toolboxFolder);
errs = issues.Issues(issues.Issues.Severity == "error", :);
if ~isempty(issues.Issues), disp(groupcounts(issues.Issues, "Severity")); end
if ~isempty(errs)
    error("check:errors", "The code analyser found %d error(s); first: %s line %d: %s", height(errs), errs.Location(1), errs.LineStart(1), errs.Description(1));
end
end

function testTask(~)
% All tests in tests/ with the MATLAB Testing Framework. Tests that need the internet or another program say why they are skipped.
cfg = toolboxConfig();
addpath(cfg.toolboxFolder);  c = onCleanup(@() rmpath(cfg.toolboxFolder));
import matlab.unittest.TestRunner matlab.unittest.TestSuite matlab.unittest.plugins.*
suite = TestSuite.fromFile(fullfile(cfg.testsFolder, 'tToolbox.m'));
runner = TestRunner.withTextOutput(OutputDetail="Terse");
results = run(runner, suite);
fprintf('%d tests, %d checks (rows of the check files and the version test), %d failed, %d incomplete\n', numel(results), getappdata(0, 'sitetwinChecks'), nnz([results.Failed]), nnz([results.Incomplete]));
rmappdata(0, 'sitetwinChecks');
assertSuccess(results);
end

function packageTask(~)
% The .mltbx holds the folder toolbox/ and nothing else.
packageToolbox();
end
