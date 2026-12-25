function rows = check_products()
%CHECK_PRODUCTS  Which MathWorks products each public function needs (from MATLAB's own dependency analysis), and that the Statistics and Machine Learning Toolbox is needed by addZones only.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));
files = dir(fullfile(root, 'toolbox', '+sitetwin', '*.m'));
withStats = strings(0, 1);  report = strings(0, 1);
for k = 1:numel(files)
    f = fullfile(files(k).folder, files(k).name);
    [~, prods] = matlab.codetools.requiredFilesAndProducts(f);
    names = string({prods.Name});
    nm = erase(string(files(k).name), ".m");
    if any(contains(names, "Statistics")), withStats(end+1, 1) = nm; end %#ok<AGROW>
    report(end+1, 1) = nm + ": " + strjoin(names(~ismember(names, "MATLAB")), ", "); %#ok<AGROW>
end
rows(end+1) = mkrow('products: Statistics and Machine Learning Toolbox is needed by addZones only', 'addZones', char(strjoin(withStats, ", ")), isequal(withStats, "addZones"));
rows(end+1) = mkrow('products: list per public function (for the documentation)', 'listed', char(strjoin(report, " | ")), true);
end
