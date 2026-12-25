function rows = check_audit()
%TEST_AUDIT  Checks for the renames of the API audit: old site files, shared option definitions, viewshed names, viewer style, same imagery fields.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
here = fileparts(mfilename('fullpath'));  root = fileparts(here);
tmp = tempname;  mkdir(tmp);  cl = onCleanup(@() rmdir(tmp, 's'));
site = mkSynthSite();
% ---- a file of format 1 (old field names) is read and the fields are renamed, nothing else changes
s1 = site;  s1.buildings = struct('count', 3, 'n_tag', 1, 'n_levels', 1, 'n_default', 1, 'left_out', [7; 8]);
s1.streams = struct('n_channel_cells', 42, 'length_km', 1.5);
s1.landcover = struct('unknown_codes', 99);
s1.imagery = struct('offset_decision', "x", 'source_file', "a.tif", 'provider', 'file');
S = struct('site', s1, 'sitetwin_format', 1);  f1 = fullfile(tmp, 'old.mat');  builtin('save', f1, '-struct', 'S', '-v7');
o = sitetwin.load(f1);
ok = o.buildings.nTag == 1 && o.buildings.nLevels == 1 && o.buildings.nDefault == 1 && isequal(o.buildings.leftOut, [7; 8]) && ~isfield(o.buildings, 'n_tag') ...
    && o.streams.nChannelCells == 42 && o.streams.length_km == 1.5 && o.landcover.unknownCodes == 99 && o.imagery.offsetDecision == "x" && o.imagery.sourceFile == "a.tif" && isequal(o.terrain, site.terrain);
rows(end+1) = mkrow('load: a file of format 1 is read, 8 fields renamed', 'new names present, old absent, terrain equal', sprintf('ok %d', ok), ok);
f2 = fullfile(tmp, 'new.mat');  sitetwin.save(site, f2);  q = load(f2);
rows(end+1) = mkrow('save: writes format 2', '2', sprintf('%d', q.sitetwin_format), q.sitetwin_format == 2);
% ---- the network options are the same in the three functions that download from Overpass (same names, defaults, validation)
names = ["Endpoints" "MaxAttempts" "RetryPause" "Timeout" "UseCurl" "CacheDir" "Verbose"];
defs = strings(0, numel(names));  fn = ["roads" "addBuildings" "addLines"];
for k = 1:numel(fn)
    txt = string(splitlines(fileread(fullfile(root, 'toolbox', '+sitetwin', fn(k) + ".m"))));
    for j = 1:numel(names)
        l = txt(startsWith(strtrim(txt), "opts." + names(j) + " "));
        if isscalar(l), defs(k, j) = regexprep(strtrim(extractBefore(l + "%", "%")), '\s+', ' '); else, defs(k, j) = "MISSING or several"; end
    end
end
same = all(arrayfun(@(j) numel(unique(defs(:, j))) == 1, 1:numel(names)));
rows(end+1) = mkrow('roads, addBuildings, addLines: same network options', 'same name, type and default in all three', sprintf('%d of %d agree', nnz(arrayfun(@(j) numel(unique(defs(:, j))) == 1, 1:numel(names))), numel(names)), same);
% ---- viewshed: names or positions, same result
obs = [10.0 10.0];
va = sitetwin.viewshed(site, obs, 10, 2000);  vb = sitetwin.viewshed(site, obs, EyeHeightM=10, RangeM=2000);
rows(end+1) = mkrow('viewshed: EyeHeightM and RangeM give the same result as the positions', 'identical visible grid', sprintf('equal %d', isequal(va.visible, vb.visible)), isequal(va.visible, vb.visible) && nnz(va.visible) > 0);
rows(end+1) = errRow('viewshed: height given twice', 'sitetwin:viewshed:height', @() sitetwin.viewshed(site, obs, 10, 2000, EyeHeightM=5));
rows(end+1) = errRow('viewshed: no height', 'sitetwin:viewshed:height', @() sitetwin.viewshed(site, obs));
% ---- viewer style
fv = fullfile(tmp, 'v.html');  sitetwin.viewer(site, Mode="none", File=fv);
rows(end+1) = mkrow('viewer: default Style is realistic', 'page written', sprintf('%d', isfile(fv)), isfile(fv));
rows(end+1) = errRow('viewer: Style "standard" no longer exists', 'MATLAB:validators:mustBeMember', @() sitetwin.viewer(site, Mode="none", File=fv, Style="standard"));
% ---- imagery: every provider returns the same fields
req = ["rgb" "bbox" "provider" "attribution" "licence" "mPerPixel" "available" "fromCache" "processed" "processing" "scene" "offsetDecision" "sourceFile" "contrast"];
c0lat = 10;  ky = 111195;  kx = ky * cosd(c0lat);  dl = 40 / ky;  dn = dl * ky / kx;  latN = c0lat + 200 * dl;  lonW = 10 - 200 * dn;
R = georefcells([latN - 400 * dl, latN], [lonW, lonW + 400 * dn], [400 400], 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
f = fullfile(tmp, 'p.tif');  geotiffwrite(f, uint8(repmat(reshape(1:400, 1, [], 1) / 2 + 20, 400, 1, 3)), R);
b = sitetwin.boundary(Center=[10 10], Radius=300);
reg = struct('lat', [b.bbox(1) - 0.001; b.bbox(3) + 0.001], 'lon', [b.bbox(2) - 0.001 b.bbox(4) + 0.001], 'aoi', b.bbox);
im = sitetwin.imagery(reg, File=f, Attribution="x", Verbose=false);
rows(end+1) = mkrow('imagery (own file): the full list of fields is there', '14 fields, empty where not used', sprintf('%d of 14 present', nnz(isfield(im, req))), all(isfield(im, req)));
end

function r = errRow(name, id, fn)
try, fn(); got = 'no error'; catch e, got = e.identifier; end
r = mkrow(name, id, got, string(got) == string(id));
end
