function info = about()
%ABOUT  Name and version of the Geographic Digital Twin Toolbox.
%   info = sitetwin.about() returns a structure with the fields name, version and release. Without an output argument it prints one line.
%
%   The version number is kept in one place only: the line "% Version X.Y.Z" in toolbox/Contents.m (semantic versioning).
%
%   Example:
%       sitetwin.about
%
%   See also: sitetwin.build, sitetwin.save.
f = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'Contents.m');
txt = splitlines(string(fileread(f)));
name = strtrim(extractAfter(txt(1), "%"));
tok = regexp(txt, '^%\s*Version\s+(\d+\.\d+\.\d+)', 'tokens', 'once');
tok = tok(~cellfun(@isempty, tok));
v = string(tok{1}{1});
s = struct('name', name, 'version', v, 'release', string(matlabRelease.Release));
if nargout == 0
    fprintf('%s, version %s (running on MATLAB %s)\n', s.name, s.version, s.release);
else
    info = s;
end
end
