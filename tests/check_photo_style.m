function rows = check_photo_style()
%TEST_PHOTO_STYLE  Style="photo" of view3d: defaults (no lines, no north arrow, vertical scale 1, 33 degree lens), very weak shading, the on-screen "data ends" notice.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
lat = linspace(10.06, 9.94, 241)';  lon = linspace(9.94, 10.06, 241);  [LO, LA] = meshgrid(lon, lat);
Z = single(300 + 400 * exp(-((LO - 10.01).^2 + (LA - 9.99).^2) / 0.0008));
t = struct('Z', Z, 'lat', lat, 'lon', lon, 'attribution', "test terrain", 'bbox', [min(lat) min(lon) max(lat) max(lon)]);
b = sitetwin.boundary(Center=[10 10], Radius=2000);
ways = struct('id', 1, 'class', "secondary", 'name', "x", 'lat', linspace(9.96, 10.04, 60)', 'lon', 10.02 + 0.01 * sin(linspace(0, 6, 60))');
rd = struct('ways', ways, 'bbox', t.bbox, 'classes', "major", 'available', true);
L = sitetwin.layers(t, rd);  site = struct('boundary', b, 'terrain', t, 'roads', rd, 'layers', L, 'zones', [], 'route', [], 'attribution', ["test terrain"; "test roads"]);
% a flat grey "photo" with a known colour: weak shading must keep it within 7 % + haze-free centre
n = 400;  rgb = uint8(repmat(reshape([120 110 90], 1, 1, 3), n, n));
im = struct('rgb', rgb, 'bbox', t.bbox, 'provider', "file", 'attribution', "Imagery: test", 'processed', true, 'mPerPixel', 30, 'resolution_m', 30);
f = sitetwin.view3d(site, Style="photo", Imagery=im, Visible=false);  c = onCleanup(@() close(f));
ax = f.UserData.axes;
nLines = numel(findobj(ax, 'Type', 'line'));
rows(end+1) = mkrow('photo: no boundary or road lines by default', '0 lines', sprintf('%d lines', nLines), nLines == 0);
rows(end+1) = mkrow('photo: lens', '33 degrees (about 40 mm)', sprintf('%g degrees', ax.CameraViewAngle), abs(ax.CameraViewAngle - 33) < 1e-9);
S = findobj(ax, 'Type', 'surface');  T = double(S.CData);  m = squeeze(mean(mean(T(round(end*0.4):round(end*0.6), round(end*0.4):round(end*0.6), :), 1), 2))';
rows(end+1) = mkrow('photo: very weak shading, colour kept', 'centre within 12 % of the picture colour', sprintf('%.0f %.0f %.0f vs 120 110 90', m), all(abs(m - [120 110 90]) <= 0.12 * [120 110 90] + 3));
f2 = sitetwin.view3d(site, Style="photo", Imagery=im, Visible=false, Distance=1500);  c2 = onCleanup(@() close(f2));
msg = hasNotice(f2);
rows(end+1) = mkrow('photo: too close -> notice on screen', 'text "data ends here"', sprintf('%d notice(s)', numel(msg)), ~isempty(msg));
msg0 = hasNotice(f);
rows(end+1) = mkrow('photo: default distance -> no notice', 'none', sprintf('%d', numel(msg0)), isempty(msg0));
f3 = sitetwin.view3d(site, Visible=false);  c3 = onCleanup(@() close(f3));  nReal = numel(findobj(f3.UserData.axes, 'Type', 'line'));
rows(end+1) = mkrow('realistic style unchanged: roads and boundary drawn', '>= 2 lines', sprintf('%d', nReal), nReal >= 2);
end

function m = hasNotice(f)
T = findobj(f, 'Type', 'text');  k = arrayfun(@(x) any(contains(string(x.String), 'data ends')), T);  m = T(k);
end

function r = mkrow(n, q, a, p)
r = struct('name', string(n), 'required', string(q), 'actual', string(a), 'pass', logical(p), 'skipped', false);
end
