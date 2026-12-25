function rows = check_docs_code()
%CHECK_DOCS_CODE  Every MATLAB code block in the README, the tutorials and the how-to pages runs, or is marked "% needs: <reason>" (then it is skipped).
%   The blocks of one page run one after the other in one workspace, in the temporary folder. How-to pages start with site = sitetwin.demo().
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));
pages = [{fullfile(root, 'README.md')}; ...
    cellstr(fullfile({dir(fullfile(root, 'docs', 'tutorials', '*.md')).folder}, {dir(fullfile(root, 'docs', 'tutorials', '*.md')).name})'); ...
    cellstr(fullfile({dir(fullfile(root, 'docs', 'howto', '*.md')).folder}, {dir(fullfile(root, 'docs', 'howto', '*.md')).name})')];
for k = 1:numel(pages)
    txt = string(fileread(pages{k}));
    blocks = regexp(txt, '```matlab\r?\n(.*?)```', 'tokens');
    [~, nm, ~] = fileparts(pages{k});  label = nm + ".md";
    if isempty(blocks), continue, end
    run_ = strings(0, 1);  nSkip = 0;
    for b = 1:numel(blocks)
        code = string(blocks{b}{1});
        if contains(code, "% needs:"), nSkip = nSkip + 1; continue, end
        run_(end+1, 1) = code; %#ok<AGROW>
    end
    if isempty(run_)
        rows(end+1) = mkrow("docs code " + label + ": blocks run", "all blocks run or are marked", sprintf('%d block(s), all marked "needs"', nSkip), true); rows(end).skipped = true; %#ok<AGROW>
        continue
    end
    err = runBlocks(run_, ~contains(pages{k}, 'tutorials') && ~endsWith(pages{k}, 'README.md'));
    rows(end+1) = mkrow("docs code " + label + ": blocks run", "no error (" + numel(run_) + " block(s) run, " + nSkip + " marked needs)", ternary(err == "", "ran", err), err == ""); %#ok<AGROW>
end
end

function err = runBlocks(blocks, withDemo)
work = tempname;  mkdir(work);  here = pwd;  cd(work);  c = onCleanup(@() cd(here));
before = findall(0, 'Type', 'figure');
code = strjoin(blocks, newline);
if withDemo, code = "site = sitetwin.demo();" + newline + code; end
f = fullfile(work, 'docs_blocks.m');  writelines(code, f);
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
