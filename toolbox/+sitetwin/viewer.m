function out = viewer(site, opts)
%VIEWER  Interactive 3D viewer of a site: one HTML page that works offline (double click it).
%
%   Syntax:
%   out = sitetwin.viewer(site)                         opens it in a MATLAB window (uifigure + uihtml)
%   out = sitetwin.viewer(site, Mode="browser")         opens it in the default web browser
%   out = sitetwin.viewer(site, Mode="none", File="site.html")   only writes the page
%
%   Description:
%   The page contains the terrain, the boundary, the roads, the layers and the image (satellite image if it was added
%   with sitetwin.addImagery, else natural colours), plus a local copy of Three.js (MIT licence, see
%   resources/viewer/LICENSE_three.txt). No internet is needed to view it.
%   Mouse: left drag rotates, wheel zooms, right drag moves. Touch: one finger rotates, two fingers zoom and move.
%   Click or tap a point to read latitude, longitude, height and slope. Buttons: reset view, top view, image,
%   boundary and roads on/off, a layer overlay, and the vertical scale (shown as xN). The camera cannot go under the ground.
%   More detail near the site (30 m grid) and less far away (every CoarseStride-th grid point).
%   If the site has them, the page also shows streams (sitetwin.addStreams: COMPUTED from the DEM, not observed; a note says so),
%   buildings (sitetwin.addBuildings; extruded footprints, warm colour = ASSUMED height) and land cover (sitetwin.addLandcover;
%   a button swaps the image for the classes, with a legend). Each has a switch in the panel.
%   Real limit: the terrain is the 30 m Copernicus DEM; cliffs steeper than the grid are smoothed.
%
%   Online=true (PROTOTYPE): the page also streams image tiles from a tile server by level of detail, sharper
%   near the camera; the terrain stays ours. It needs the internet and is NOT an offline page. TileProvider:
%   "eox" (Sentinel-2 cloudless 2016, CC BY 4.0, no key, about 10 m per pixel so no sharper than the offline image),
%   "esri" (Esri World Imagery through the ArcGIS basemap tile service: needs your own free ArcGIS API key, asked
%   for in the page and kept only in that browser, never written in the page or the repository; read the Esri
%   terms), "custom" (TileUrl with {z}/{x}/{y}, and TileAttribution). Use Mode="browser" for online pages.
%
%   Levels of detail (offline): if the picture is larger than 2500 pixels per side (Tiles="auto"; "on"/"off" force it) the page also carries a
%   pyramid of 256 pixel image tiles (embedded, web-mercator layout, down to the picture's own resolution, MaxTileMB limits the size). The camera
%   loads sharper tiles as it comes closer, the surface mesh of each tile follows the height grid, tiles have skirts (no cracks) and the overview
%   picture stays under them (no grey gaps). Works offline and for your own files (addImagery File=...).
%
%   Options: Mode ("window" | "browser" | "none"), File (default: sitetwin_viewer.html in the temporary folder),
%   Title, Theme ("light"|"dark"), VerticalExaggeration (start value), Imagery ("auto"|"none"), CoarseStride (4),
%   DetailRadius (metres around the boundary middle in full detail; default 1.35 x boundary half-size + 500),
%   MaxLayerCells (700000), MaxTexture (8192 pixels: the picture is shrunk only above this), Process (true; false = show the image exactly as given).
%   Style="photo": a photograph look. Very weak relief shading (the picture already holds real shadows), a sky gradient, light haze, a 33 degree lens
%   (about 40 mm), a low aerial start view, boundary, roads and streams switched off at the start (the tick boxes bring them back), and zoom stops when
%   one image pixel would cover more than 2 screen pixels (the panel then says the data ends there). Use addImagery(..., SharpenAmount=0.15) for little sharpening.
%   Output: struct with file, bytes, mode, figure (the uifigure or []), grid and mesh sizes.
%
%   Inputs:
%     site  site structure.
%     Mode  "window" (default), "browser" or "none".
%     File  text: where the page is written.
%     Title, Theme, VerticalExaggeration, Imagery, Style, Tiles, MaxTileMB, MaxTexture, CoarseStride, DetailRadius, MaxLayerCells, Process: see the help text.
%     Online, TileProvider, TileUrl, TileAttribution, MaxTileZoom  default off: outside tile providers with your own key; nothing is stored.
%
%   Outputs:
%     out  structure: file, bytes, mode, figure (the window or []), grid and mesh sizes.
%
%   Example:
%       out = sitetwin.viewer(site, Mode="none", File=fullfile(tempdir, "site.html"));
%
%   Limits:
%     The page works offline (Three.js is included). Outside tile providers need the internet and their own terms.
%
%   See also: sitetwin.view3d, sitetwin.addImagery, sitetwin.export
arguments
    site (1,1) struct
    opts.Mode (1,1) string {mustBeMember(opts.Mode, ["window" "browser" "none"])} = "window"
    opts.File (1,1) string = fullfile(tempdir, 'sitetwin_viewer.html')
    opts.Title (1,1) string = "Site"
    opts.Theme (1,1) string {mustBeMember(opts.Theme, ["light" "dark"])} = "light"
    opts.VerticalExaggeration (1,1) double {mustBePositive} = 1
    opts.Imagery = "auto"
    opts.CoarseStride (1,1) double {mustBeInteger, mustBePositive} = 4
    opts.DetailRadius (1,1) double = NaN
    opts.MaxLayerCells (1,1) double = 700e3
    opts.Online (1,1) logical = false
    opts.TileProvider (1,1) string {mustBeMember(opts.TileProvider, ["eox" "esri" "custom"])} = "eox"
    opts.TileUrl (1,1) string = ""
    opts.TileAttribution (1,1) string = ""
    opts.MaxTileZoom (1,1) double = NaN
    opts.Process (1,1) logical = true
    opts.MaxTexture (1,1) double = 8192
    opts.Style (1,1) string {mustBeMember(opts.Style, ["realistic" "photo"])} = "realistic"     % "photo": see the paragraph on the photo look
    opts.Tiles (1,1) string {mustBeMember(opts.Tiles, ["auto" "on" "off"])} = "auto"
    opts.MaxTileMB (1,1) double = 60
end
res = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'resources', 'viewer');
need = ["three.min.js" "OrbitControls.js" "viewer_template.html" "LICENSE_three.txt"];
for k = need
    if ~isfile(fullfile(res, k)), error('sitetwin:viewer:resource', 'Missing file %s (expected in %s).', k, res); end
end
t = site.terrain;  L = site.layers;
lat = double(t.lat(:));  lon = double(t.lon(:)');  ny = numel(lat);  nx = numel(lon);
ring = site.boundary.ring;
lat0 = mean(ring(:,1));  lon0 = mean(ring(:,2));  ky = 111195;  kx = ky * cosd(lat0);
half = max(max(abs((ring(:,2) - lon0) * kx)), max(abs((ring(:,1) - lat0) * ky)));

if nx * ny > 6e6
    warning('sitetwin:viewer:bigGrid', ['The terrain has %.1f million cells; the page will be very large and slow. ' ...
        'Crop the site (smaller Radius) or thin the terrain before calling viewer.'], nx * ny / 1e6);
end
% ---- terrain heights, 16 bit
Z = double(t.Z);  Z(~isfinite(Z)) = min(Z(isfinite(Z)));
zmin = min(Z(:));  zr = max(max(Z(:)) - zmin, 1);
dem = b64(typecast(reshape(uint16(round((Z - zmin) / zr * 65535)).', [], 1), 'uint8'));

% ---- level of detail: full resolution near the site, coarse elsewhere (edges on coarse nodes)
cs = opts.CoarseStride;
dxm = abs(lon(2) - lon(1)) * kx;  dym = abs(lat(2) - lat(1)) * ky;
R = opts.DetailRadius;  if isnan(R), R = 1.35 * half + 500; end
xs = (lon - lon0) * kx;  ys = (lat - lat0) * ky;
ci = find(abs(xs) <= R);  cj = find(abs(ys) <= R);
if isempty(ci) || isempty(cj), ci = round(nx/2); cj = round(ny/2); end
i0 = max(0, floor((ci(1) - 1) / cs) * cs);   i1 = min(nx - 1, ceil((ci(end) - 1) / cs) * cs);
j0 = max(0, floor((cj(1) - 1) / cs) * cs);   j1 = min(ny - 1, ceil((cj(end) - 1) / cs) * cs);
if i1 - i0 < cs || j1 - j0 < cs, i0 = 0; i1 = nx - 1; j0 = 0; j1 = ny - 1; end

% ---- layers (16 bit, on a grid thinned if there are many cells)
stride = max(1, ceil(sqrt(nx * ny / opts.MaxLayerCells)));
ri = 1:stride:ny;  cj2 = 1:stride:nx;
names = string(fieldnames(L))';
lay = struct('key', {}, 'name', {}, 'unit', {}, 'min', {}, 'max', {}, 'data', {}, 'upper', {});
for nm = names
    v = double(L.(nm).values);  v = v(ri, cj2);  fin = isfinite(v);
    if ~any(fin(:)), continue, end
    lo = min(v(fin));  hi = max(v(fin));  if hi == lo, hi = lo + 1; end
    v(~fin) = lo;
    e = struct('key', char(nm), 'name', char(L.(nm).name), 'unit', char(L.(nm).unit), 'min', lo, 'max', hi, ...
        'data', b64(typecast(reshape(uint16(round((v - lo) / (hi - lo) * 65535)).', [], 1), 'uint8')), 'upper', '');
    if isfield(L.(nm), 'upper_bound') && any(L.(nm).upper_bound(:))
        e.upper = sprintf('%.1f %% of the cells are upper bounds (roads beyond the searched area).', 100 * mean(L.(nm).upper_bound(:)));
    end
    lay(end+1) = e; %#ok<AGROW>
end

% ---- texture: satellite image, else natural colours
im = [];
if isstruct(opts.Imagery), im = opts.Imagery;
elseif string(opts.Imagery) == "auto" && isfield(site, 'imagery') && ~isempty(site.imagery), im = site.imagery;
end
imgInfo = struct('provider', '', 'date', '', 'native_mpp', NaN, 'texture_mpp', NaN, 'width', 0, 'height', 0);
sun = [300 38];  useTiles = false;  rgbFull = [];
if ~isempty(im) && ~isempty(im.rgb)
    rgb = im.rgb;  ib = im.bbox;  kind = "imagery";
    isProc = isfield(im, 'processed') && im.processed;
    if opts.Process && ~isProc, rgb = uint8(255 * sitetwin.internal.enhanceImagery(double(rgb) / 255)); end
    rgbFull = rgb;
    useTiles = opts.Tiles == "on" || (opts.Tiles == "auto" && max(size(rgb, 1), size(rgb, 2)) > 2500);
    lim = opts.MaxTexture;  if useTiles, lim = min(lim, 2048); end         % with tiles the single picture is only the overview
    if max(size(rgb, 1), size(rgb, 2)) > lim
        rgb = imresize(rgb, lim / max(size(rgb, 1), size(rgb, 2)), 'bilinear', 'Antialiasing', true);
    end
    prov = "";  if isfield(im, 'provider'), prov = string(im.provider); end
    dt = "";  if isfield(im, 'scene') && ~isempty(im.scene), dt = string(im.scene.date);  if isfinite(im.scene.sun_elevation), sun = [im.scene.sun_azimuth im.scene.sun_elevation]; end, end
    imgInfo = struct('provider', char(prov), 'date', char(dt), 'native_mpp', im.mPerPixel(1), ...
        'texture_mpp', (ib(3) - ib(1)) * 111195 / size(rgbFull, 1), 'width', size(rgbFull, 2), 'height', size(rgbFull, 1));
else
    kind = "natural";
    [gx, gy] = gradient(double(t.Z), dxm, dym);
    rgb = sitetwin.internal.naturalColor(t.Z, atand(hypot(gx, gy)));
    dl = abs(lat(2) - lat(1));  dn = abs(lon(2) - lon(1));
    ib = [min(lat) - dl/2, min(lon) - dn/2, max(lat) + dl/2, max(lon) + dn/2];
    imgInfo.texture_mpp = 0.5 * (dxm + dym);  imgInfo.native_mpp = imgInfo.texture_mpp;  imgInfo.width = nx;  imgInfo.height = ny;
end
tmp = [tempname '.jpg'];  imwrite(rgb, tmp, 'Quality', 94);
fid = fopen(tmp, 'r');  jb = fread(fid, Inf, '*uint8');  fclose(fid);  delete(tmp);

% ---- lines (only the parts inside the grid)
inside = @(la, lo_) la >= min(lat) & la <= max(lat) & lo_ >= min(lon) & lo_ <= max(lon);
roads = {};
if isfield(site, 'roads') && ~isempty(site.roads.ways)
    for q = 1:numel(site.roads.ways)
        w = site.roads.ways(q);  m = inside(w.lat(:), w.lon(:));
        edges = diff([0; m; 0]);  st = find(edges == 1);  en = find(edges == -1) - 1;
        for s = 1:numel(st)
            if en(s) > st(s), roads{end+1} = round([w.lat(st(s):en(s)) w.lon(st(s):en(s))] * 1e5) / 1e5; end %#ok<AGROW>
        end
    end
end
% ---- optional: computed streams, buildings, land cover (each only if it is in the site)
streams = {};  notes = {};
if isfield(site, 'streams') && isstruct(site.streams) && ~isempty(site.streams.lines)
    for q = 1:numel(site.streams.lines)
        ln = site.streams.lines(q);  m = inside(ln.lat(:), ln.lon(:));
        if nnz(m) >= 2, streams{end+1} = round([ln.lat(m) ln.lon(m)] * 1e5) / 1e5; end %#ok<AGROW>
    end
    notes{end+1} = char(site.streams.note);
end
bld = {};  nbAssumed = 0;
if isfield(site, 'buildings') && isstruct(site.buildings) && site.buildings.count > 0
    fp = site.buildings.footprints;
    cen = [arrayfun(@(b) mean(b.lat), fp(:)), arrayfun(@(b) mean(b.lon), fp(:))];
    keepB = inside(cen(:,1), cen(:,2));  fp = fp(keepB);  cen = cen(keepB, :);
    maxB = 30000;
    if numel(fp) > maxB
        [~, ord] = sort(hypot((cen(:,1) - lat0) * ky, (cen(:,2) - lon0) * kx));  fp = fp(ord(1:maxB));
        warning('sitetwin:viewer:manyBuildings', 'Only the %d buildings nearest to the middle of the boundary are put in the page (of %d).', maxB, numel(ord));
    end
    for q = 1:numel(fp)
        p = round([fp(q).lat(:) fp(q).lon(:)] * 1e5) / 1e5;
        isA = fp(q).height_source ~= "tag";  nbAssumed = nbAssumed + isA;
        bld{end+1} = struct('h', round(fp(q).height_m * 10) / 10, 'a', double(isA), 'p', reshape(p.', 1, [])); %#ok<AGROW>
    end
    notes{end+1} = char(site.buildings.note);
end
lcS = [];
if isfield(site, 'landcover') && isstruct(site.landcover) && ~isempty(site.landcover)
    nlr = min(2048, round(8 * ny));  nlc = max(2, round(nlr * (ib(4) - ib(2)) / (ib(3) - ib(1)) * cosd(lat0)));
    [rgbLC, leg] = sitetwin.internal.landcoverImage(site.landcover, [ib(3) ib(1)], [ib(2) ib(4)], nlr, nlc);
    tmpP = [tempname '.png'];  imwrite(uint8(255 * rgbLC), tmpP);
    fid = fopen(tmpP, 'r');  pb = fread(fid, Inf, '*uint8');  fclose(fid);  delete(tmpP);
    lcS = struct('png', b64(pb), 'legend', {arrayfun(@(l) struct('label', char(l.label), 'rgb', round(255 * l.rgb)), leg, 'UniformOutput', false)});
    notes{end+1} = char(site.landcover.note);
end
att = cellstr(string(site.attribution(:)));
if isempty(lcS), att = att(~startsWith(att, 'Land cover:')); end
if isempty(bld), att = att(~startsWith(att, 'Buildings:')); end
if kind == "imagery" && isfield(im, 'attribution'), att = unique([att; cellstr(string(im.attribution))], 'stable'); end

S = struct();
S.about = aboutHtml_();  S.photo = opts.Style == "photo";  S.title = char(opts.Title);  S.theme = char(opts.Theme);  S.bench = isappdata(0, 'sitetwinViewerBenchmark');          % set only by sitetwin.internal.viewerBenchmark
S.nx = nx;  S.ny = ny;  S.kx = kx;  S.ky = ky;  S.lat0 = lat0;  S.lon0 = lon0;
S.lat_n = lat(1);  S.lat_s = lat(end);  S.lon_w = lon(1);  S.lon_e = lon(end);
S.zmin = zmin;  S.zrange = zr;  S.dem = dem;  S.half = half;
S.fine = struct('i0', i0, 'i1', i1, 'j0', j0, 'j1', j1);  S.coarseStride = cs;
S.layerGrid = struct('nx', numel(cj2), 'ny', numel(ri), 'stride', stride);
S.layers = num2cell(lay);  if isempty(lay), S.layers = {}; end
S.texture = b64(jb);  S.textureKind = char(kind);  S.imgInfo = imgInfo;  S.sun = sun;  S.hasBuildings = ~isempty(bld);
S.img = struct('w', ib(2), 'e', ib(4), 's', ib(1), 'n', ib(3));
S.boundary = round(ring * 1e5) / 1e5;
S.roads = roads;  if isempty(roads), S.roads = {}; end
S.streams = streams;  S.buildings = bld;  S.landcover = lcS;  S.notes = notes;
S.attribution = att;
rm_ = 0.5 * (dxm + dym);  S.resolution_m = ternary_(rm_ < 10, max(1, round(rm_)), 5 * round(rm_ / 5));
S.terrainMpp = 0.5 * (dxm + dym);
if opts.Online
    S.online = onlineSettings(opts, lon(end) - lon(1));
elseif useTiles
    [S.local, nTiles, mb] = localTiles(rgbFull, ib, opts.MaxTileMB);
    imgInfo.tiles = nTiles;  imgInfo.tile_mb = mb;  S.imgInfo = imgInfo;
end

% ---- assemble the page
html = fileread(fullfile(res, 'viewer_template.html'), 'Encoding', 'UTF-8');
three = fileread(fullfile(res, 'three.min.js'), 'Encoding', 'UTF-8');
orbit = fileread(fullfile(res, 'OrbitControls.js'), 'Encoding', 'UTF-8');
json = jsonencode(S, 'ConvertInfAndNaN', false);
json = strrep(json, '</', '<\/');
html = strrep(html, '@@TITLE@@', char(regexprep(opts.Title, '[<>&]', '')));
html = strrep(html, '@@THREE@@', three);
html = strrep(html, '@@ORBIT@@', orbit);
html = strrep(html, '@@DATA@@', json);
[folder, ~, ~] = fileparts(opts.File);
if folder ~= "" && ~isfolder(folder), mkdir(folder); end
writeUtf8(opts.File, html);
% the licence of Three.js goes next to the page
try, copyfile(fullfile(res, 'LICENSE_three.txt'), fullfile(folder, 'LICENSE_three.txt')); catch, end

out = struct('file', char(opts.File), 'bytes', dir(opts.File).bytes, 'mode', char(opts.Mode), 'figure', [], ...
    'grid', [ny nx], 'fine_window', [i0 i1 j0 j1], 'coarse_stride', cs, 'texture', char(kind), 'imageInfo', imgInfo, 'layers', {cellstr(names)});
switch opts.Mode
    case "browser"
        web(['file:///' strrep(char(opts.File), '\', '/')], '-browser');
    case "window"
        fig = uifigure('Name', char("sitetwin viewer - " + opts.Title), 'Position', [100 100 1200 800]);
        h = uihtml(fig, 'HTMLSource', char(opts.File), 'Position', [0 0 fig.Position(3:4)]);
        fig.SizeChangedFcn = @(~, ~) set(h, 'Position', [0 0 fig.Position(3:4)]);
        out.figure = fig;
        out.html = h;
end
end

function [loc, nT, mb] = localTiles(rgb, ib, maxMB)
% Web-mercator tile pyramid (256 px JPEG tiles) of an equirectangular picture with box ib = [S W N E]; embedded in the page.
[h, w, ~] = size(rgb);  latM = (ib(1) + ib(3)) / 2;
mpp = (ib(3) - ib(1)) * 111195 / h;
zmax = ceil(log2(40075016.686 * cosd(latM) / (256 * mpp)) - 0.25);     % finest tile pixel is between 0.6 and 1.2 x the picture pixel
mercY = @(la) 0.5 - log((1 + sind(la)) ./ (1 - sind(la))) / (4 * pi);
mercInv = @(m) atand(sinh(pi * (1 - 2 * m)));
Fr = {};  for c = 1:3, Fr{c} = griddedInterpolant({1:h, 1:w}, double(rgb(:, :, c)), 'linear', 'nearest'); end
z = zmax;  tiles = struct();  total = 0;  levels = [];
while true
    n = 2^z;
    xa = floor((ib(2) + 180) / 360 * n);  xb = floor((ib(4) + 180) / 360 * n);  ya = floor(mercY(ib(3)) * n);  yb = floor(mercY(ib(1)) * n);
    est = (xb - xa + 1) * (yb - ya + 1) * 30e3 * 1.34;                  % about 30 kB per tile, pyramid adds a third
    if est / 1e6 <= maxMB || z <= 3, break, end
    z = z - 1;
end
zmaxUsed = z;  zmin = zmaxUsed;
while true
    n = 2^zmin;  if (floor((ib(4) + 180) / 360 * n) - floor((ib(2) + 180) / 360 * n)) < 1 && (floor(mercY(ib(1)) * n) - floor(mercY(ib(3)) * n)) < 1, break, end
    if zmin <= 2, break, end
    zmin = zmin - 1;
end
tmp = [tempname '.jpg'];  c0 = onCleanup(@() delete_if(tmp));
for z = zmin:zmaxUsed
    n = 2^z;
    xa = floor((ib(2) + 180) / 360 * n);  xb = floor((ib(4) + 180) / 360 * n);  ya = floor(mercY(ib(3)) * n);  yb = floor(mercY(ib(1)) * n);
    for ty = ya:yb
        for tx = xa:xb
            px = (tx + ((1:256) - 0.5) / 256) / n;  py = (ty + ((1:256)' - 0.5) / 256) / n;
            lo = px * 360 - 180;  la = mercInv(py);
            cc = (lo - ib(2)) / (ib(4) - ib(2)) * w + 0.5;  rr = (ib(3) - la) / (ib(3) - ib(1)) * h + 0.5;
            [CC, RR] = meshgrid(cc, rr);
            T = zeros(256, 256, 3);  for c = 1:3, T(:, :, c) = Fr{c}(RR, CC); end
            imwrite(uint8(T), tmp, 'Quality', 88);
            fid = fopen(tmp, 'r');  jb = fread(fid, Inf, '*uint8');  fclose(fid);
            tiles.(sprintf('t%d_%d_%d', z, tx, ty)) = b64(jb);  total = total + numel(jb);
        end
    end
end
nT = numel(fieldnames(tiles));  mb = total / 1e6;
loc = struct('local', true, 'maxZoom', zmaxUsed, 'rootZoom', zmin, 'needsKey', false, 'provider', 'this page (embedded tiles)', 'attribution', '', 'targetPx', 512, ...
    'tiles', tiles, 'tileMpp', 40075016.686 * cosd(latM) / (256 * 2^zmaxUsed));
end

function r = ternary_(c, a, b)
if c, r = a; else, r = b; end
end

function delete_if(f)
if isfile(f), delete(f); end
end

function on = onlineSettings(opts, dLon)
% Settings of the online mode: where the image tiles come from. A key is never written into the page.
switch opts.TileProvider
    case "eox"
        url = "https://tiles.maps.eox.at/wmts/1.0.0/s2cloudless_3857/default/GoogleMapsCompatible/{z}/{y}/{x}.jpg";
        mz = 14;  needsKey = false;
        att = "Imagery: Sentinel-2 cloudless (https://s2maps.eu) by EOX IT Services GmbH, contains modified Copernicus Sentinel data 2016, CC BY 4.0.";
    case "esri"
        url = "https://ibasemaps-api.arcgis.com/arcgis/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}?token={key}";
        mz = 19;  needsKey = true;
        att = "Imagery: Esri, Vantor, Earthstar Geographics, and the GIS User Community. Powered by Esri.";
    case "custom"
        if opts.TileUrl == "" || ~contains(opts.TileUrl, ["{z}" "{x}" "{y}"]) || opts.TileAttribution == ""
            error('sitetwin:viewer:tileUrl', 'TileProvider="custom" needs TileUrl with {z}, {x} and {y} (and {key} if a key is used) and TileAttribution.');
        end
        url = opts.TileUrl;  mz = 18;  needsKey = contains(url, "{key}");  att = opts.TileAttribution;
end
if opts.TileUrl ~= "" && opts.TileProvider ~= "custom", url = opts.TileUrl; end
if opts.TileAttribution ~= "", att = opts.TileAttribution; end
if ~isnan(opts.MaxTileZoom), mz = opts.MaxTileZoom; end
on = struct('url', char(url), 'maxZoom', mz, 'rootZoom', max(3, floor(log2(360 / dLon))), 'needsKey', needsKey, ...
    'attribution', char(att), 'provider', char(opts.TileProvider));
end

function s = b64(bytes)
s = char(matlab.net.base64encode(uint8(bytes(:))));
s = s(:)';
end

function writeUtf8(file, txt)
fid = fopen(file, 'w', 'n', 'UTF-8');
if fid < 0, error('sitetwin:viewer:write', 'Cannot write %s', file); end
c = onCleanup(@() fclose(fid));
fwrite(fid, txt, 'char');
end

function h = aboutHtml_()
% resources/about_data.md as simple HTML (paragraphs, one table, bullets); the same text is in docs/explanations/full_guide.md
f = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'resources', 'about_data.md');
L = splitlines(string(fileread(f)));  h = "";  inList = false;  inTab = false;
esc = @(t) replace(replace(replace(string(t), "&", "&amp;"), "<", "&lt;"), ">", "&gt;");
for k = 1:numel(L)
    l = strtrim(L(k));
    if inList && ~startsWith(l, "- "), h = h + "</ul>";  inList = false; end
    if inTab && ~startsWith(l, "|"), h = h + "</table>";  inTab = false; end
    if l == "", continue
    elseif startsWith(l, "|")
        c = strtrim(split(extractBetween(l, 2, strlength(l) - 1), "|"));
        if all(startsWith(c, "---")), continue, end
        if ~inTab, h = h + "<table>";  inTab = true;  tag = "th"; else, tag = "td"; end
        h = h + "<tr><" + tag + ">" + strjoin(esc(c), "</" + tag + "><" + tag + ">") + "</" + tag + "></tr>";
    elseif startsWith(l, "- ")
        if ~inList, h = h + "<ul>";  inList = true; end
        h = h + "<li>" + esc(extractAfter(l, 2)) + "</li>";
    else
        h = h + "<p>" + esc(l) + "</p>";
    end
end
if inList, h = h + "</ul>"; end
if inTab, h = h + "</table>"; end
h = char(h);
end
