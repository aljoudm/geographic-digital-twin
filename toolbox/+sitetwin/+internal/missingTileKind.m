function kind = missingTileKind(name, cacheDir, baseUrl, opts)
%MISSINGTILEKIND  Why does a Copernicus GLO-30 tile not exist? "sea", "unreleased" (land that GLO-30 Public does not publish) or "unknown".
%   Official rule (data description of the public Copernicus DEM copy on AWS): ocean areas have no tile in GLO-30 and GLO-90; a small set of
%   tiles covering particular countries is not released in GLO-30 Public but exists in GLO-90, which has worldwide coverage. So a tile that is
%   missing in GLO-30 and also missing in GLO-90 contains no land (sea); a tile missing in GLO-30 but listed in GLO-90 is land.
%   Both tile lists (tileList.txt of the two public buckets) are kept in cacheDir; a list older than 30 days is fetched again.
%   "unknown": a list could not be read, so it cannot be shown that the tile is sea.
arguments
    name (1,1) string
    cacheDir (1,1) string
    baseUrl (1,1) string
    opts.Timeout (1,1) double = 60
    opts.MaxAttempts (1,1) double = 2
    opts.RetryPause (1,1) double = 2
end
kind = "unknown";
key = regexprep(name, '^.*_COG_\d+_', '');
l30 = tileList(fullfile(cacheDir, "glo30_tileList.txt"), baseUrl + "/tileList.txt", opts);
if isempty(l30), return, end
if any(l30 == key), return, end            % the list says the tile exists, so the request failed for another reason
url90 = strrep(baseUrl, "copernicus-dem-30m", "copernicus-dem-90m") + "/tileList.txt";
if url90 == baseUrl + "/tileList.txt" && ~isfile(fullfile(cacheDir, "glo90_tileList.txt")), return, end
l90 = tileList(fullfile(cacheDir, "glo90_tileList.txt"), url90, opts);
if isempty(l90), return, end
if any(l90 == key), kind = "unreleased"; else, kind = "sea"; end
end

function keys = tileList(file, url, o)
keys = strings(0, 1);
if isfile(file) && days(datetime('now') - datetime(dir(file).datenum, 'ConvertFrom', 'datenum')) > 30, delete(file); end
try
    sitetwin.internal.fetchFile(url, file, Timeout=o.Timeout, MaxAttempts=o.MaxAttempts, RetryPause=o.RetryPause, Verbose=false);
catch
    return
end
txt = splitlines(string(fileread(file)));
txt = strtrim(txt(strlength(txt) > 0));
keys = regexprep(txt, '^.*_COG_\d+_', '');
end
