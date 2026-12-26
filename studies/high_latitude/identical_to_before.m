function identical_to_before(oldFcn, cacheDir, outFile)
%IDENTICAL_TO_BEFORE  Compare the terrain of every Study 1 place that was built (below 50 degrees) between an older version of sitetwin.terrain and the present one.
%   oldFcn: handle of the older function (a copy of terrain.m under another name). For each place the fields Z, lat, lon, bbox, aoi, margin, tiles,
%   nDownloaded, spacing_deg, cacheDir and attribution must be exactly equal (isequal), and the new fields are listed. cacheDir: folder with the tiles.
arguments
    oldFcn (1,1) function_handle
    cacheDir (1,1) string
    outFile (1,1) string = ""
end
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));
P = readtable(fullfile(root, 'numbers', 'anywhere.csv'), 'TextType', 'string');
P = P(P.outcome == "success", :);
same = false(height(P), 1);  extra = "";
old = ["Z" "lat" "lon" "bbox" "aoi" "margin" "tiles" "nDownloaded" "spacing_deg" "cacheDir" "attribution"];
for k = 1:height(P)
    b = sitetwin.boundary(Center=[P.lat(k) P.lon(k)], Radius=2000);
    a = oldFcn(b, CacheDir=cacheDir, Verbose=false);
    n = sitetwin.terrain(b, CacheDir=cacheDir, Verbose=false);
    ok = all(arrayfun(@(f) isequal(a.(f), n.(f)), old)) && isequal(sort(string(fieldnames(a))), sort(old(:)));
    same(k) = ok;
    extra = strjoin(setdiff(string(fieldnames(n)), string(fieldnames(a)))', ", ");
end
fprintf('%d of %d places: old and new terrain exactly equal in all old fields; new fields: %s\n', sum(same), numel(same), extra);
if outFile ~= "", writetable(table(P.id, same, 'VariableNames', ["id" "identical"]), outFile); end
end
