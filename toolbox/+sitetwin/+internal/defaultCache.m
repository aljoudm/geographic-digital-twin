function d = defaultCache()
%DEFAULTCACHE  Default download cache folder (outside any synced project folder).
d = string(fullfile(tempdir, 'sitetwin_cache'));
end
