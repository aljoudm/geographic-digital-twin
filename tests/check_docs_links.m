function rows = check_docs_links()
%CHECK_DOCS_LINKS  Every relative link in the README, CONTRIBUTING and docs/ pages points to a file that exists; no old function or option names; the word "library" is not used for this toolbox.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));
pages = [dir(fullfile(root, 'docs', '**', '*.md')); dir(fullfile(root, 'README.md')); dir(fullfile(root, 'CONTRIBUTING.md'))];
dead = strings(0, 1);  old = strings(0, 1);  lib = strings(0, 1);  n = 0;
oldNames = ["sitetwin.landcover(" "sitetwin.streams(" "sitetwin.buildings(" "sitetwin.lines(" "sitetwin.zones(" "MaxRoadDist=" "RoadMaxDistM"];
for k = 1:numel(pages)
    f = fullfile(pages(k).folder, pages(k).name);  txt = string(fileread(f));
    rel = erase(string(f), string(root) + filesep);
    tok = regexp(txt, '\]\(([^)\s]+)\)', 'tokens');
    for q = 1:numel(tok)
        t = string(tok{q}{1});
        if startsWith(t, ["http" "mailto:" "#"]), continue, end
        t = extractBefore(t + "#", "#");  n = n + 1;
        if ~(isfile(fullfile(pages(k).folder, t)) || isfolder(fullfile(pages(k).folder, t))), dead(end+1, 1) = rel + " -> " + t; end %#ok<AGROW>
    end
    if ~contains(rel, ["function_reference" "CHANGELOG"])
        if any(contains(txt, oldNames)), old(end+1, 1) = rel; end %#ok<AGROW>
        body = regexprep(txt, "standard library", "");
        if ~contains(rel, "PLAN_STRUCTURE") && contains(body, "library"), lib(end+1, 1) = rel; end %#ok<AGROW>
    end
end
rows(end+1) = mkrow('docs: relative links point to existing files', 'no dead link in ' + string(n) + ' links', char(strjoin(["none" dead'], '; ')), isempty(dead));
rows(end+1) = mkrow('docs: no old function or option names', 'none', char(strjoin(["none" old'], '; ')), isempty(old));
rows(end+1) = mkrow('docs: the word "library" is not used for the toolbox', 'none', char(strjoin(["none" lib'], '; ')), isempty(lib));
end
