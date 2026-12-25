function makeLiveScripts()
%MAKELIVESCRIPTS  Convert the sources in studies/live_script_sources/*.m (and the getting-started source) to Live Scripts in toolbox/examples and toolbox/doc.
%   The sources are plain code files with %[text] lines (the text of the Live Script). Needs a MATLAB that has matlab.internal.liveeditor.openAndSave.
cfg = toolboxConfig();
src = dir(fullfile(cfg.root, 'studies', 'live_script_sources', '*.m'));
for k = 1:numel(src)
    [~, n] = fileparts(src(k).name);
    if n == "GettingStarted", dst = cfg.gettingStarted; else, dst = fullfile(cfg.toolboxFolder, 'examples', n + ".mlx"); end
    if isfile(dst), delete(dst); end
    matlab.internal.liveeditor.openAndSave(fullfile(src(k).folder, src(k).name), char(dst));
    fprintf('%s\n', dst);
end
end
