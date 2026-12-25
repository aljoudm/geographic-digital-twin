function site = load(file)
%LOAD  Open a site kept with sitetwin.save. Needs no internet.
%
%   Syntax:
%   site = sitetwin.load("mysite.mat")
%   Files written by earlier versions (format 1) are read too; a few field names are renamed on loading (see CHANGELOG.md).
%
%   Inputs:
%     file  text: a MAT file written by sitetwin.save.
%
%   Outputs:
%     site  the saved site. Files of format 1 are read and their field names updated.
%
%   Example:
%       f = fullfile(tempdir, "mysite.mat");
%       sitetwin.save(site, f);
%       site2 = sitetwin.load(f);
%
%   Limits:
%     Needs no internet. A file that is not a site is refused.
%
%   See also: sitetwin.save, sitetwin.build
arguments
    file (1,1) string
end
if ~isfile(file) && isfile(file + ".mat"), file = file + ".mat"; end
if ~isfile(file), error('sitetwin:load:missing', 'File not found: %s', file); end
S = builtin('load', file);
if ~isfield(S, 'site') || ~isfield(S, 'sitetwin_format')
    error('sitetwin:load:notASite', '%s was not written by sitetwin.save.', file);
end
if S.sitetwin_format > 2
    error('sitetwin:load:newerFormat', 'The file was written by a newer version of the library (format %d).', S.sitetwin_format);
end
site = S.site;
if S.sitetwin_format < 2, site = migrateV1(site); end
end

function site = migrateV1(site)
% Format 1 files used snake_case names for a few fields. They are renamed when the file is read; nothing else changes.
map = {'buildings', {'n_tag' 'nTag'; 'n_levels' 'nLevels'; 'n_default' 'nDefault'; 'left_out' 'leftOut'}; ...
       'streams', {'n_channel_cells' 'nChannelCells'}; ...
       'landcover', {'unknown_codes' 'unknownCodes'}; ...
       'imagery', {'offset_decision' 'offsetDecision'; 'source_file' 'sourceFile'}};
for k = 1:size(map, 1)
    f = map{k, 1};
    if isfield(site, f) && isstruct(site.(f)) && isscalar(site.(f))
        for j = 1:size(map{k, 2}, 1)
            o = map{k, 2}{j, 1};  n = map{k, 2}{j, 2};
            if isfield(site.(f), o), site.(f).(n) = site.(f).(o);  site.(f) = rmfield(site.(f), o); end
        end
    end
end
end
