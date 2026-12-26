function r = tileListed(name, cacheDir)
%TILELISTED  "missing" if a fresh cached copy of the GLO-30 tile list does not contain the tile, "listed" if it does, "unknown" without a fresh list.
r = "unknown";
f = fullfile(cacheDir, "glo30_tileList.txt");
if ~isfile(f), return, end
if days(datetime('now') - datetime(dir(f).datenum, 'ConvertFrom', 'datenum')) > 30, return, end
key = regexprep(name, '^.*_COG_\d+_', '');
txt = strtrim(splitlines(string(fileread(f))));
keys = regexprep(txt(strlength(txt) > 0), '^.*_COG_\d+_', '');
if any(keys == key), r = "listed"; else, r = "missing"; end
end
