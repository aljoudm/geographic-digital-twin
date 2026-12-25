function rows = check_view_offline()
%TEST_VIEW_OFFLINE  view3d (both styles), imagery cache/failure, save/load and the HTML viewer, with the internet blocked.
%   The helper folder tests/blocknet puts functions named websave, webwrite, webread, urlread and urlwrite first on the
%   path; each stops with an error, so any internet call made by the code under test fails at once.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'blocknet'), '-begin');
c0 = onCleanup(@() rmpath(fullfile(here, 'blocknet')));
try, websave(tempname, 'http://localhost/x'); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('network blocker works', 'sitetwin:test:networkBlocked', id, strcmp(id, 'sitetwin:test:networkBlocked'));

% ---- a synthetic site (hills, a road, a circle); the numbers belong to the test, not to the library
rng(5, 'twister');
lat = linspace(10.06, 9.94, 241)';  lon = linspace(9.94, 10.06, 241);
[LO, LA] = meshgrid(lon, lat);
Z = single(300 + 400 * exp(-((LO - 10.01).^2 + (LA - 9.99).^2) / 0.0008) + 60 * sin(40 * LA) .* cos(30 * LO));
t = struct('Z', Z, 'lat', lat, 'lon', lon, 'attribution', "test terrain", 'bbox', [min(lat) min(lon) max(lat) max(lon)]);
b = sitetwin.boundary(Center=[10 10], Radius=2000);
ways = struct('id', 1, 'class', "secondary", 'name', "x", 'lat', linspace(9.96, 10.04, 60)', 'lon', 10.02 + 0.01 * sin(linspace(0, 6, 60))');
rd = struct('ways', ways, 'bbox', [min(lat) min(lon) max(lat) max(lon)], 'classes', "major", 'available', true);
L = sitetwin.layers(t, rd);
T = sitetwin.route(b, t, L);
site = struct('boundary', b, 'terrain', t, 'roads', rd, 'layers', L, 'zones', [], 'route', T, 'attribution', ["test terrain"; "test roads"]);

% ---- view3d realistic, natural colours (no imagery)
f = sitetwin.view3d(site, Visible=false);
u = f.UserData;
rows(end+1) = mkrow('view3d realistic: default style, no imagery', 'natural colours', char(u.texture), u.texture == "natural" && u.style == "realistic");
hasVE = hasText(f, 'vertical exaggeration');
rows(end+1) = mkrow('view3d: exaggeration 1 is not written', 'no such text', sprintf('found=%d', hasVE), ~hasVE);
close(f);
f = sitetwin.view3d(site, Visible=false, VerticalExaggeration=2, Theme="dark", View=[-80 20], Window=1500);
hasVE = hasText(f, 'vertical exaggeration: x2');
rows(end+1) = mkrow('view3d: exaggeration 2 is written', 'text "x2" on the figure', sprintf('found=%d', hasVE), hasVE);
bgc = f.Color;
rows(end+1) = mkrow('view3d: dark theme', 'dark background', mat2str(bgc, 2), all(bgc < 0.2));
ax = f.UserData.axes;
rows(end+1) = mkrow('view3d: camera, no axes box', 'perspective, axes hidden', sprintf('%s, visible=%s', ax.Projection, ax.Visible), strcmp(ax.Projection, 'perspective') && strcmp(ax.Visible, 'off'));
rows(end+1) = mkrow('view3d: mouse interactions not disabled', 'default interaction set (rotate, zoom, pan) kept; actual dragging not tested', class(ax.Interactions), isa(ax.Interactions, 'matlab.graphics.interaction.interface.DefaultAxesInteractionSet'));
close(f);
f = sitetwin.view3d(site, Visible=false, ColorBy="slope_deg", Window=1800);
rows(end+1) = mkrow('view3d: layer tint in realistic style', 'a figure', class(f), isa(f, 'matlab.ui.Figure'));  close(f);
f = sitetwin.view3d(site, Style="data", ColorBy="elevation_m", Visible=false);
rows(end+1) = mkrow('view3d: Style="data" still works', 'a figure', class(f), isa(f, 'matlab.ui.Figure'));  close(f);
try, sitetwin.view3d(site, Window=1, Visible=false); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('view3d: window too small', 'sitetwin:view3d:window', id, strcmp(id, 'sitetwin:view3d:window'));

% ---- imagery: struct given by the caller, extent mismatch, and a failed download
img = struct('rgb', uint8(randi(255, 300, 300, 3)), 'bbox', [min(lat) min(lon) max(lat) max(lon)], 'provider', "test", ...
    'attribution', "Imagery: test image", 'licence', "test", 'mPerPixel', 40, 'available', true, 'fromCache', false);
s2 = site;  s2.imagery = img;
f = sitetwin.view3d(s2, Visible=false);
ok1 = f.UserData.texture == "imagery";
att = hasText(f, 'Imagery: test image');
rows(end+1) = mkrow('view3d: imagery used and its attribution printed', 'texture imagery, attribution on figure', sprintf('%s, printed=%d', f.UserData.texture, att), ok1 && att);  close(f);
img2 = img;  img2.bbox = img.bbox + [0.2 0.2 0.2 0.2];
lastwarn('');
f = sitetwin.view3d(site, Visible=false, Imagery=img2);  [~, wid] = lastwarn;
rows(end+1) = mkrow('view3d: imagery that does not cover the terrain', 'warning, natural colours', sprintf('%s, %s', wid, f.UserData.texture), strcmp(wid, 'sitetwin:view3d:imageryExtent') && f.UserData.texture == "natural");  close(f);
lastwarn('');
im = sitetwin.imagery(t, CacheDir=fullfile(tempdir, 'sitetwin_test_imgcache'), MaxAttempts=1, Timeout=2, Verbose=false);  [~, wid] = lastwarn;
rows(end+1) = mkrow('imagery: download fails with no internet', 'warning, available=false', sprintf('%s, available=%d', wid, im.available), strcmp(wid, 'sitetwin:imagery:unavailable') && ~im.available);
s3 = sitetwin.addImagery(site, CacheDir=fullfile(tempdir, 'sitetwin_test_imgcache'), Verbose=false);
rows(end+1) = mkrow('addImagery: failure leaves the site without imagery', 'imagery empty, attribution unchanged', sprintf('empty=%d, %d lines', isempty(s3.imagery), numel(s3.attribution)), isempty(s3.imagery) && isequal(s3.attribution, site.attribution));
s4 = sitetwin.addImagery(s2, Provider="none");
rows(end+1) = mkrow('addImagery: Provider none removes it', 'imagery empty', sprintf('empty=%d', isempty(s4.imagery)), isempty(s4.imagery));
% cache hit: a file with the expected name is read with no download
cdir = fullfile(tempdir, 'sitetwin_test_imgcache2');  if ~isfolder(cdir), mkdir(cdir); end
bb = round([min(lat) min(lon) max(lat) max(lon)] * 1e5) / 1e5;
w_ = max(round((bb(4) - bb(2)) / max(10 / 111195, (bb(4) - bb(2)) / 4096)), 16);  h_ = max(round((bb(3) - bb(1)) / max(10 / 111195, (bb(4) - bb(2)) / 4096)), 16);
p_ = max(10 / 111195, max(bb(3) - bb(1), bb(4) - bb(2)) / 4096);  w_ = max(round((bb(4) - bb(2)) / p_), 16);  h_ = max(round((bb(3) - bb(1)) / p_), 16);
cf = fullfile(cdir, sprintf('imagery_eox_S%.5f_W%.5f_N%.5f_E%.5f_%dx%d.jpg', bb(1), bb(2), bb(3), bb(4), w_, h_));
imwrite(uint8(randi(255, h_, w_, 3)), cf);
im = sitetwin.imagery(t, CacheDir=cdir, Verbose=false);
rows(end+1) = mkrow('imagery: cached file is used, nothing downloaded', 'available, fromCache', sprintf('available=%d, fromCache=%d, %dx%d', im.available, im.fromCache, size(im.rgb, 2), size(im.rgb, 1)), im.available && im.fromCache);
rows(end+1) = mkrow('imagery: attribution and licence stated', 'both non-empty', sprintf('%s | %s', char(im.attribution), char(im.licence)), strlength(im.attribution) > 20 && im.licence == "CC BY 4.0");
rmdir(cdir, 's');  if isfolder(fullfile(tempdir, 'sitetwin_test_imgcache')), rmdir(fullfile(tempdir, 'sitetwin_test_imgcache'), 's'); end

% ---- save and load, no internet
mf = [tempname '.mat'];  c1 = onCleanup(@() delete(mf));
sitetwin.save(s2, mf);
s5 = sitetwin.load(mf);
rows(end+1) = mkrow('save/load: round trip', 'loaded site equals the saved one', sprintf('equal=%d, %.1f MB', isequaln(s2, s5), dir(mf).bytes / 1e6), isequaln(s2, s5));
x = 1; sv = [tempname '.mat'];  c2 = onCleanup(@() delete(sv));  save(sv, 'x');
try, sitetwin.load(sv); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('load: a file that is not a site', 'sitetwin:load:notASite', id, strcmp(id, 'sitetwin:load:notASite'));
try, sitetwin.load(fullfile(tempdir, 'does_not_exist.mat')); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('load: missing file', 'sitetwin:load:missing', id, strcmp(id, 'sitetwin:load:missing'));
try, sitetwin.save(struct('a', 1), mf); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('save: not a site', 'sitetwin:save:notASite', id, strcmp(id, 'sitetwin:save:notASite'));

% ---- the viewer page
hf = [tempname '.html'];  c3 = onCleanup(@() delete(hf));
o = sitetwin.viewer(s5, Mode="none", File=hf, Title="Test site");
html = fileread(hf, 'Encoding', 'UTF-8');
rows(end+1) = mkrow('viewer: page written from the loaded site', 'file with the data in it', sprintf('%.2f MB', o.bytes / 1e6), o.bytes > 5e5 && isempty(o.figure));
k1 = strfind(html, '<script>');  k2 = strfind(html, '<script id="sitedata"');  k3 = strfind(html, '</script>');
own = [html(1:k1(1)-1) ' ' html(k3(find(k3 > k2, 1)):end)];        % the page itself, without the library text and the data
ext = regexp(own, '<script[^>]+src=|<link[^>]+href=|@import|<img[^>]+src=|fetch\(|XMLHttpRequest|https?://', 'match');
rows(end+1) = mkrow('viewer: loads nothing from the internet', 'no src/href/import/fetch/URL', sprintf('%d found', numel(ext)), isempty(ext));
rows(end+1) = mkrow('viewer: script tags balanced', '4 closing script tags', sprintf('%d', numel(strfind(html, '</script'))), numel(strfind(html, '</script')) == 4);
js = regexp(html, '<script id="sitedata" type="application/json">(.*?)</script>', 'tokens', 'once');
D = jsondecode(js{1});
rows(end+1) = mkrow('viewer: data header', 'grid size and title as in the site', sprintf('%dx%d, %s', D.ny, D.nx, D.title), D.nx == numel(lon) && D.ny == numel(lat) && strcmp(D.title, 'Test site'));
q = typecast(matlab.net.base64decode(D.dem), 'uint16');
Zr = D.zmin + double(reshape(q, D.nx, D.ny))' / 65535 * D.zrange;
err = max(abs(Zr(:) - double(s5.terrain.Z(:))));
rows(end+1) = mkrow('viewer: terrain survives the 16 bit packing', 'max error <= range/65535', sprintf('%.4f m (limit %.4f)', err, D.zrange / 65535), err <= D.zrange / 65535 + 1e-6);
rows(end+1) = mkrow('viewer: layers, boundary, roads inside', '3 layers, 73 boundary points, 1 road', sprintf('%d, %d, %d', numel(D.layers), size(D.boundary, 1), numel(D.roads)), numel(D.layers) == 3 && size(D.boundary, 1) == size(b.ring, 1) && numel(D.roads) >= 1);
rows(end+1) = mkrow('viewer: texture and its attribution', 'imagery texture, attribution text inside', sprintf('%s', D.textureKind), strcmp(D.textureKind, 'imagery') && any(contains(string(D.attribution), 'Imagery: test image')));
f0 = D.fine;
rows(end+1) = mkrow('viewer: detail window on coarse nodes', 'fine window inside the grid, edges multiples of stride', sprintf('%d..%d, %d..%d', f0.i0, f0.i1, f0.j0, f0.j1), mod(f0.i0, D.coarseStride) == 0 && mod(f0.j0, D.coarseStride) == 0 && f0.i1 <= D.nx - 1 && f0.j1 <= D.ny - 1);
rows(end+1) = mkrow('viewer: three.js licence text kept', 'MIT licence next to the page', 'checked', isfile(fullfile(fileparts(hf), 'LICENSE_three.txt')) && contains(fileread(fullfile(fileparts(hf), 'LICENSE_three.txt')), 'MIT'));
% natural-colour page (no imagery)
o2 = sitetwin.viewer(site, Mode="none", File=hf);
tk = regexp(fileread(hf, 'Encoding', 'UTF-8'), '<script id="sitedata" type="application/json">(.*?)</script>', 'tokens', 'once');
D2 = jsondecode(tk{1});
rows(end+1) = mkrow('viewer: no imagery gives natural colours', 'textureKind natural', D2.textureKind, strcmp(D2.textureKind, 'natural'));
% the page must not contain meaning words or local paths
low = lower(own);                                  % the page text itself (the base64 data could contain any letters by chance)
badWords = regexp(low, 'risk|threat|intrusion|fiber|fibre|interrogator|c:\\users', 'match');
D3 = D;  D3 = rmfield(D3, {'dem', 'texture', 'layers'});
badWords = [badWords regexp(lower(jsonencode(D3)), 'risk|threat|intrusion|fiber|fibre|interrogator|c:\\\\users', 'match')];
rows(end+1) = mkrow('viewer: no meaning words, no local path in the page', 'none', sprintf('%d found', numel(badWords)), isempty(badWords));
end

function tf = hasText(f, pat)
% true if a text object of the figure contains pat (the String can be a char or a cell array)
tx = findall(f, 'Type', 'text');
tf = false;
for k = 1:numel(tx)
    if contains(strjoin(string(tx(k).String), ' '), pat), tf = true; return, end
end
end
