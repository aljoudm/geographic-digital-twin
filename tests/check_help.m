function rows = check_help()
%CHECK_HELP  Every public function has a one-line summary and the headings Syntax, Inputs, Outputs, Example, Limits and See also, in this order (Description may stand between Syntax and Inputs); every example that needs no internet runs.
%   The example code is the text between "Example:" and "See also:" of the help. A line that ends with "% needs: <reason>" marks an example that
%   cannot run here (internet, or a file of the user); it is reported as skipped with that reason. The other examples run on a made-up site
%   (variable site, from tests/mkSynthSite.m); files they write go to the temporary folder.
root = fileparts(fileparts(mfilename('fullpath')));
files = dir(fullfile(root, 'toolbox', '+sitetwin', '*.m'));
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
for k = 1:numel(files)
    fn = erase(files(k).name, '.m');
    h = string(help("sitetwin." + fn));
    hl = splitlines(h);
    okSummary = any(startsWith(strtrim(hl), upper(fn) + " ")) || any(startsWith(strtrim(hl), fn + " "));
    heads = ["Syntax:" "Inputs:" "Outputs:" "Example:" "Limits:" "See also:"];
    pos = arrayfun(@(h) find(startsWith(strtrim(hl), h), 1), heads, 'UniformOutput', false);
    okHeads = all(~cellfun(@isempty, pos)) && issorted([pos{:}]);
    iEx = pos{4};  iSee = pos{5};      % the example ends where Limits: starts
    rows(end+1) = mkrow("help " + fn + ": summary and the headings in order", "Syntax, Inputs, Outputs, Example, Limits, See also", sprintf('summary %d, headings %d', okSummary, okHeads), okSummary && okHeads); %#ok<AGROW>
    if isempty(iEx) || isempty(iSee), continue, end
    code = strtrim(hl(iEx+1:iSee-1));  code = code(code ~= "");
    need = regexp(code, '%\s*needs:\s*(.*)$', 'tokens', 'once');
    need = need(~cellfun(@isempty, need));
    if ~isempty(need)
        rows(end+1) = mkrow("help " + fn + ": example runs", "runs", "needs " + strjoin(string(need{1}), " "), false, true); %#ok<AGROW>
        continue
    end
    err = runExample(code);
    rows(end+1) = mkrow("help " + fn + ": example runs", "runs without error", ifelse(err == "", "ran", err), err == ""); %#ok<AGROW>
end
end

function err = runExample(code)
site = mkSynthSite();                                    %#ok<NASGU>
before = findall(0, 'Type', 'figure');
try
    evalc(strjoin(code, newline));                       % the example sees the variable site
    err = "";
catch e
    err = string(e.identifier) + ": " + string(e.message);
end
extra = setdiff(findall(0, 'Type', 'figure'), before);  close(extra);
end

function s = ifelse(c, a, b)
if c, s = a; else, s = b; end
end
