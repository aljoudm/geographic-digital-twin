function rows = check_file_imagery()
%TEST_FILE_IMAGERY  Option 2: your own georeferenced image (and finer terrain file) at 1 m, offline with synthetic GeoTIFFs; clear errors.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'blocknet'), '-begin');  c0 = onCleanup(@() rmpath(fullfile(here, 'blocknet')));
tmp = tempname;  mkdir(tmp);  cl = onCleanup(@() rmdir(tmp, 's'));
c0lat = 10;  c0lon = 10;  ky = 111195;  kx = ky * cosd(c0lat);
col = @(la, lo) uint8(cat(3, 60 + 150 * mod((lo - 9.99) * kx / 100, 1), 40 + 180 * mod((la - 9.99) * ky / 70, 1), 100 + 0 * la));      % a colour that depends on position
% ---- (1) geographic 1 m orthophoto, 1000 m x 1000 m around the centre
dl = 1 / ky;  nr = 1000;  nc = 1000;  latN = c0lat + 500 * dl;  lonW = c0lon - 500 * dl * ky / kx;  dn = dl * ky / kx;
Rg = georefcells([latN - nr * dl, latN], [lonW, lonW + nc * dn], [nr nc], 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
la = latN - ((1:nr)' - 0.5) * dl;  lo = lonW + ((1:nc) - 0.5) * dn;  [LO, LA] = meshgrid(lo, la);
Ag = col(LA, LO);  fg = fullfile(tmp, 'geo.tif');  geotiffwrite(fg, Ag, Rg);
b = sitetwin.boundary(Center=[c0lat c0lon], Radius=300);
bb = [b.bbox(1) - 0.001, b.bbox(2) - 0.001, b.bbox(3) + 0.001, b.bbox(4) + 0.001];
im = sitetwin.imagery(struct('lat', [bb(1); bb(3)], 'lon', [bb(2) bb(4)], 'aoi', b.bbox), File=fg, Attribution="Imagery: test ortho", Verbose=false);
rows(end+1) = mkrow('file imagery (geographic): pixel size', 'about 1 m', sprintf('%.2f m, %dx%d', im.mPerPixel, size(im.rgb, 2), size(im.rgb, 1)), abs(im.mPerPixel - 1) < 0.05);
rows(end+1) = mkrow('file imagery: provider, attribution, no stretch flag', 'file, text given, processed = true', sprintf('%s, "%s", %d', im.provider, im.attribution, im.processed), im.provider == "file" && im.attribution == "Imagery: test ortho" && im.processed);
[e, nm] = sampleErr(im, col);
rows(end+1) = mkrow('file imagery (geographic): colour at 25 known places', 'within 6 levels of the truth', sprintf('max %.1f, mean %.2f', e, nm), e <= 6);
% ---- (2) projected (UTM 32N) version of the same ground
[xa, ya] = projfwd(projcrs(32632), [c0lat - 0.006; c0lat + 0.006], [c0lon - 0.008; c0lon + 0.008]);
x0 = floor(min(xa));  y1 = ceil(max(ya));  nr2 = 1200;  nc2 = 1200;
Ru = maprefcells([x0, x0 + nc2], [y1 - nr2, y1], [nr2 nc2], 'ColumnsStartFrom', 'north');
xs = x0 + ((1:nc2) - 0.5);  ys = y1 - ((1:nr2)' - 0.5);  [XX, YY] = meshgrid(xs, ys);  [la2, lo2] = projinv(projcrs(32632), XX, YY);
Au = col(la2, lo2);  fu = fullfile(tmp, 'utm.tif');  geotiffwrite(fu, Au, Ru, 'CoordRefSysCode', 32632);
im2 = sitetwin.imagery(struct('lat', [bb(1); bb(3)], 'lon', [bb(2) bb(4)], 'aoi', b.bbox), File=fu, Attribution="Imagery: test utm", Verbose=false);
[e2, nm2] = sampleErr(im2, col);
rows(end+1) = mkrow('file imagery (UTM projected): colour at 25 known places', 'within 6 levels of the truth', sprintf('max %.1f, mean %.2f, pixel %.2f m', e2, nm2, im2.mPerPixel), e2 <= 6 && abs(im2.mPerPixel - 1) < 0.05);
% ---- (3) errors
rows(end+1) = errRow('file imagery: no attribution', 'sitetwin:imagery:attribution', @() sitetwin.imagery(bb, File=fg, Verbose=false));
rows(end+1) = errRow('file imagery: file missing', 'sitetwin:imagery:fileMissing', @() sitetwin.imagery(bb, File=fullfile(tmp, 'nope.tif'), Attribution="x", Verbose=false));
t8 = Tiff(fullfile(tmp, 'nocrs.tif'), 'w');  tg.ImageLength = 50;  tg.ImageWidth = 50;  tg.Photometric = Tiff.Photometric.RGB;  tg.BitsPerSample = 8;  tg.SamplesPerPixel = 3;
tg.PlanarConfiguration = Tiff.PlanarConfiguration.Chunky;  t8.setTag(tg);  t8.write(uint8(randi(255, 50, 50, 3)));  t8.close();
rows(end+1) = errRow('file imagery: file without coordinate system', 'sitetwin:imagery:fileCrs', @() sitetwin.imagery(bb, File=fullfile(tmp, 'nocrs.tif'), Attribution="x", Verbose=false));
rows(end+1) = errRow('file imagery: wrong place', 'sitetwin:imagery:fileWrongPlace', @() sitetwin.imagery([20 20 20.01 20.01], File=fg, Attribution="x", Verbose=false));
rows(end+1) = errRow('file imagery: partial cover', 'sitetwin:imagery:fileCoverage', @() sitetwin.imagery([c0lat - 0.002, c0lon - 0.002, c0lat + 0.012, c0lon + 0.002], File=fg, Attribution="x", Verbose=false));
try, sitetwin.imagery([c0lat - 0.002, c0lon - 0.002, c0lat + 0.012, c0lon + 0.002], File=fg, Attribution="x", Verbose=false); msg = ''; catch ee, msg = ee.message; end
rows(end+1) = mkrow('file imagery: the partial-cover message gives the percentage and both extents', 'contains "%" and "file:" and "site:"', extractBefore(string(msg) + "   ", 100), contains(msg, '%') && contains(msg, 'file:') && contains(msg, 'site:'));
% ---- (4) the whole thing at 1 m: finer terrain file + own image, then the viewer page
Zf = single(300 + 40 * sin(2 * pi * (LA - 9.99) * ky / 400) + 30 * cos(2 * pi * (LO - 9.99) * kx / 500));
ft = fullfile(tmp, 'dem1m.tif');  geotiffwrite(ft, Zf, Rg);
t = sitetwin.terrain(b, TerrainFile=ft, MarginDeg=0.001, RoadSearchM=100, TerrainAttribution="Terrain: test 1 m");
rows(end+1) = mkrow('1 m terrain file and 1 m image together: terrain spacing', 'about 1 m', sprintf('%.2f m', t.spacing_deg(1) * ky), abs(t.spacing_deg(1) * ky - 1) < 0.05);
L = sitetwin.layers(t);  T = sitetwin.route(b, t, L);
rd = struct('ways', sitetwin.internal.parseWays(''), 'bbox', t.bbox, 'classes', "major", 'available', true);
site = struct('boundary', b, 'terrain', t, 'roads', rd, 'layers', L, 'zones', [], 'route', T, 'attribution', ["Terrain: test 1 m"]);
site = sitetwin.addImagery(site, File=fg, Attribution="Imagery: test ortho", Verbose=false);
rows(end+1) = mkrow('addImagery(File=...): stored in the site with its credit', 'imagery.provider = file, credit in site.attribution', sprintf('%s, %d credits', site.imagery.provider, nnz(contains(site.attribution, "test ortho"))), site.imagery.provider == "file" && any(contains(site.attribution, "test ortho")));
pg = fullfile(tmp, 'p.html');  o = sitetwin.viewer(site, Mode="none", File=pg);
rows(end+1) = mkrow('viewer page at 1 m', 'texture about 1 m per pixel, provider file', sprintf('%.2f m, %s, %dx%d', o.imageInfo.texture_mpp, o.imageInfo.provider, o.imageInfo.width, o.imageInfo.height), abs(o.imageInfo.texture_mpp - 1) < 0.1 && o.imageInfo.provider == "file");
pt = fullfile(tmp, 'pt.html');  ot = sitetwin.viewer(site, Mode="none", File=pt, Tiles="on");
pg2 = fileread(pt);  m = regexp(pg2, '"tileMpp":([0-9.eE+-]+)', 'tokens', 'once');
rows(end+1) = mkrow('viewer levels of detail: embedded tile pyramid reaches the picture''s own resolution', 'finest tile 0.55 to 1.25 m per pixel, size under the limit', sprintf('%.2f m, %d tiles, %.1f MB', str2double(m{1}), ot.imageInfo.tiles, ot.imageInfo.tile_mb), str2double(m{1}) > 0.55 && str2double(m{1}) < 1.25 && ot.imageInfo.tile_mb <= 60 && ot.imageInfo.tiles > 20);
po = fullfile(tmp, 'po.html');  oo = sitetwin.viewer(site, Mode="none", File=po, Tiles="off");
rows(end+1) = mkrow('viewer levels of detail: Tiles="off" and small pictures keep the single texture', 'no tiles in the page', sprintf('%d', contains(fileread(po), '"tileMpp"')), ~contains(fileread(po), '"tileMpp"'));
end

function [mx, mn] = sampleErr(im, col)
rng(5);  bb = im.bbox;  n = 25;  e = zeros(n, 1);
la = bb(1) + (bb(3) - bb(1)) * (0.15 + 0.7 * rand(n, 1));  lo = bb(2) + (bb(4) - bb(2)) * (0.15 + 0.7 * rand(n, 1));
[nr, nc, ~] = size(im.rgb);
for i = 1:n
    r = (bb(3) - la(i)) / (bb(3) - bb(1)) * nr + 0.5;  c = (lo(i) - bb(2)) / (bb(4) - bb(2)) * nc + 0.5;
    v = squeeze(double(im.rgb(max(1, min(nr, round(r))), max(1, min(nc, round(c))), :)))';
    e(i) = max(abs(v - double(squeeze(col(la(i), lo(i)))')));
end
mx = max(e);  mn = mean(e);
end

function r = errRow(name, id, fn)
try, fn(); got = 'no error'; catch e, got = e.identifier; end
r = mkrow(name, id, got, strcmp(got, id));
end
