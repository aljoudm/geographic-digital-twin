function v = toolboxVersion()
%TOOLBOXVERSION  The one place of the version number: the second line of toolbox/Contents.m ("% Version 0.1.0"). Semantic versioning.
cfg = toolboxConfig();
txt = string(splitlines(fileread(cfg.contentsFile)));
t = regexp(txt, '^%\s*Version\s+(\d+\.\d+\.\d+)', 'tokens', 'once');
t = t(~cellfun(@isempty, t));
if isempty(t), error('toolbox:version', 'No line "%% Version X.Y.Z" in %s.', cfg.contentsFile); end
v = string(t{1}{1});
end
