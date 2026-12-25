function file = packageToolbox()
%PACKAGETOOLBOX  Package the folder toolbox/ (and nothing else) into release/<toolbox name>.mltbx. The release folder is not in source control.
cfg = toolboxConfig();
if ~isfolder(cfg.releaseFolder), mkdir(cfg.releaseFolder); end
file = fullfile(cfg.releaseFolder, cfg.toolboxName + ".mltbx");
if isfile(file), delete(file); end
opts = matlab.addons.toolbox.ToolboxOptions(cfg.toolboxFolder, cfg.identifier);
opts.ToolboxName = cfg.toolboxName;
opts.ToolboxVersion = char(toolboxVersion());
opts.Summary = char(cfg.summary);
opts.Description = char(cfg.summary);
opts.AuthorName = char(cfg.authors);
opts.OutputFile = char(file);
if isfile(cfg.imageFile), opts.ToolboxImageFile = char(cfg.imageFile); end
if isfile(cfg.gettingStarted), opts.ToolboxGettingStartedGuide = char(cfg.gettingStarted); end
% the folders on the path of the user: the toolbox folder (holds +sitetwin); doc, examples and resources are data
opts.ToolboxMatlabPath = {char(cfg.toolboxFolder)};
matlab.addons.toolbox.packageToolbox(opts);
fprintf('packaged %s (version %s)\n', file, toolboxVersion());
end
