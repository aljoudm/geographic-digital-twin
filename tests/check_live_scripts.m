function rows = check_live_scripts()
%CHECK_LIVE_SCRIPTS  Every Live Script source (studies/live_script_sources/*.m) runs. Lines marked "% needs: <reason>" are left out and reported as skipped.
%   The scripts run in the temporary folder; figures they open are closed. The .mlx files in toolbox/ are made from these sources
%   (buildUtilities/makeLiveScripts.m); a check below tells when a source and its .mlx file are missing one another.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));
src = dir(fullfile(root, 'studies', 'live_script_sources', '*.m'));
work = fullfile(tempdir, 'sitetwin_live_scripts');  if ~isfolder(work), mkdir(work); end
for k = 1:numel(src)
    [~, n] = fileparts(src(k).name);
    txt = splitlines(string(fileread(fullfile(src(k).folder, src(k).name))));
    need = contains(txt, "% needs:");
    if n == "GettingStarted", mlx = fullfile(root, 'toolbox', 'doc', 'GettingStarted.mlx'); else, mlx = fullfile(root, 'toolbox', 'examples', n + ".mlx"); end
    rows(end+1) = mkrow("live script " + n + ": .mlx file exists", "file present", string(isfile(mlx)), isfile(mlx)); %#ok<AGROW>
    code = txt(~need);
    f = fullfile(work, "run_" + n + ".m");  writelines(code, f);
    err = runIn(f);
    r = mkrow("live script " + n + ": runs without error", "no error" + ternary(any(need), " (" + nnz(need) + " line(s) need the internet, left out)", ""), ternary(err == "", "ran", err), err == "");
    rows(end+1) = r; %#ok<AGROW>
end
end

function err = runIn(f)
before = findall(0, 'Type', 'figure');  here = pwd;  cd(tempdir);  c = onCleanup(@() cd(here));
try
    evalc("run('" + string(f) + "')");  err = "";
catch e
    err = string(e.identifier) + ": " + string(e.message);
end
close(setdiff(findall(0, 'Type', 'figure'), before));
end

function s = ternary(c, a, b)
if c, s = a; else, s = b; end
end
