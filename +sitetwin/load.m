function site = load(file)
%LOAD  Open a site kept with sitetwin.save. Needs no internet.
%   site = sitetwin.load("mysite.mat")
arguments
    file (1,1) string
end
if ~isfile(file) && isfile(file + ".mat"), file = file + ".mat"; end
if ~isfile(file), error('sitetwin:load:missing', 'File not found: %s', file); end
S = builtin('load', file);
if ~isfield(S, 'site') || ~isfield(S, 'sitetwin_format')
    error('sitetwin:load:notASite', '%s was not written by sitetwin.save.', file);
end
if S.sitetwin_format > 1
    error('sitetwin:load:newerFormat', 'The file was written by a newer version of the library (format %d).', S.sitetwin_format);
end
site = S.site;
end
