function cfg = toolboxConfig()
%TOOLBOXCONFIG  The names and folders of this toolbox in one place. The build scripts read only this file, so they can be reused for another toolbox
%   by changing the values below (and nothing else).
root = fileparts(fileparts(mfilename('fullpath')));
cfg.root          = root;
cfg.shortName     = "geographicDigitalTwin";                   % root folder name, project file, icon file (letters, digits, underscores)
cfg.toolboxName   = "Geographic Digital Twin Toolbox";         % name in the Add-On Manager and of the .mltbx file
cfg.namespace     = "sitetwin";                                % the package folder +sitetwin in toolbox/
cfg.identifier    = "7d0b4f0e-5b1e-4a62-9a52-6d7d8b0c9a11";    % fixed once: it identifies the toolbox when a user installs a new version
cfg.toolboxFolder = fullfile(root, 'toolbox');
cfg.testsFolder   = fullfile(root, 'tests');
cfg.releaseFolder = fullfile(root, 'release');
cfg.imageFile     = fullfile(root, 'images', cfg.shortName + ".jpg");
cfg.gettingStarted = fullfile(root, 'toolbox', 'doc', 'GettingStarted.mlx');
cfg.summary       = "Turns a location into a simulation-ready geographic model: terrain, boundary, roads, layers, 3D views, export.";
cfg.authors       = "Aljoud Almousa, Yomna Almalki";
cfg.contentsFile  = fullfile(root, 'toolbox', 'Contents.m');
end
