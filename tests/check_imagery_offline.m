function rows = check_imagery_offline()
%TEST_IMAGERY_OFFLINE  COG window reader (byte ranges on a local tiled TIFF), the Sentinel-2 processing chain, the viewer texture (no internet).
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
tmp = tempname;  mkdir(tmp);  cl = onCleanup(@() rmdir(tmp, 's'));
% ============ cogRead on a tiled, deflate + horizontal predictor TIFF written by MATLAB's own Tiff class
rng(7, 'twister');
H = 200;  W = 300;
base = uint16(round(3000 + 2000 * peaks(max(H, W))));  base = base(1:H, 1:W);
A16 = base + uint16(randi(300, H, W));                                % smooth + noise, values 16 bit
A16(5, 5) = 65535;  A16(6, 6) = 0;                                   % extremes (predictor wrap-around)
f16 = fullfile(tmp, 't16.tif');  writeTiled(f16, A16, 64);
u16 = "file:///" + strrep(string(f16), '\', '/');
B = sitetwin.internal.cogRead(u16, [10 50], [20 70]);
rows(end+1) = mkrow('cogRead: window inside one tile (16 bit)', 'identical to the array', sprintf('%dx%d, max diff %d', size(B, 1), size(B, 2), max(abs(double(B) - double(A16(10:50, 20:70))), [], 'all')), isequal(B, A16(10:50, 20:70)));
B = sitetwin.internal.cogRead(u16, [50 140], [60 200]);
rows(end+1) = mkrow('cogRead: window over 6 tiles', 'identical', sprintf('max diff %d', max(abs(double(B) - double(A16(50:140, 60:200))), [], 'all')), isequal(B, A16(50:140, 60:200)));
B = sitetwin.internal.cogRead(u16, [1 H], [1 W]);
rows(end+1) = mkrow('cogRead: whole image incl. extreme values', 'identical', sprintf('max diff %d', max(abs(double(B) - double(A16)), [], 'all')), isequal(B, A16));
B = sitetwin.internal.cogRead(u16, [195 215], [290 310]);
rows(end+1) = mkrow('cogRead: window running over the edge', 'inside part identical, outside 0', sprintf('inside ok=%d, outside max=%d', isequal(B(1:6, 1:11), A16(195:200, 290:300)), max([reshape(B(7:end, :), [], 1); reshape(B(:, 12:end), [], 1)])), isequal(B(1:6, 1:11), A16(195:200, 290:300)) && ~any(B(7:end, :), 'all') && ~any(B(:, 12:end), 'all'));
B = sitetwin.internal.cogRead(u16, [77 77], [129 129]);
rows(end+1) = mkrow('cogRead: one pixel on a tile corner', 'identical', sprintf('%d vs %d', B, A16(77, 129)), B == A16(77, 129));
A8 = uint8(randi(255, 130, 140));  f8 = fullfile(tmp, 't8.tif');  writeTiled(f8, A8, 32);
B = sitetwin.internal.cogRead("file:///" + strrep(string(f8), '\', '/'), [3 120], [7 133]);
rows(end+1) = mkrow('cogRead: 8 bit (scene classification)', 'identical', sprintf('class %s', class(B)), isequal(B, A8(3:120, 7:133)) && isa(B, 'uint8'));
fl = fullfile(tmp, 'lzw.tif');  writeTiled(fl, uint16(ones(64, 64)), 16, 5);
try, sitetwin.internal.cogRead("file:///" + strrep(string(fl), '\', '/'), [1 5], [1 5]); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('cogRead: unsupported compression is refused', 'sitetwin:cogRead:format', id, strcmp(id, 'sitetwin:cogRead:format'));

% ============ processImagery
[X, Y] = meshgrid(1:120, 1:100);
R = single(cat(3, 0.30 + 0.0006 * X, 0.24 + 0.0005 * X, 0.16 + 0.0004 * X)) .* single(0.6 + 0.4 * (Y / 100));      % orange sand with a gradient
R(40:60, 40:80, :) = 0.02;                                            % dark rock patch
R(10:20, 90:110, :) = repmat(single(cat(3, 0.55, 0.50, 0.42)), 11, 21, 1);               % very bright sand patch
[rgb, info] = sitetwin.internal.processImagery(R);
mxc = max(rgb, [], 'all');  Yl = 0.2126 * double(rgb(:,:,1)) + 0.7152 * double(rgb(:,:,2)) + 0.0722 * double(rgb(:,:,3));
rows(end+1) = mkrow('process: output is uint8 RGB of the same size', '100x120x3 uint8', sprintf('%s %s', mat2str(size(rgb)), class(rgb)), isa(rgb, 'uint8') && isequal(size(rgb), [100 120 3]));
rows(end+1) = mkrow('process: no clipping (every channel <= Ceil)', sprintf('max <= %d', round(255 * 0.96)), sprintf('max %d, clipped %.3f %%', mxc, info.clipped_pct), mxc <= round(255 * 0.96) && info.clipped_pct == 0);
rows(end+1) = mkrow('process: no near-black (luminance > 12 even for a 0.02 reflectance patch)', 'min luminance > 12', sprintf('min %.1f', min(Yl(:))), min(Yl(:)) > 12);
dk = mean(Yl(45:55, 50:70), 'all');  br = mean(Yl(12:18, 95:105), 'all');  md = mean(Yl(80:90, 10:30), 'all');
rows(end+1) = mkrow('process: tone curve keeps the order dark < mid < bright', 'dark < mid < bright, bright - mid > 8', sprintf('%.0f < %.0f < %.0f', dk, md, br), dk < md && md < br && br - md > 8);
patch = rgb(12:18, 95:105, :);  pm = squeeze(mean(double(patch), [1 2]))';
rows(end+1) = mkrow('process: bright sand keeps its hue order R > G > B and detail (not saturated flat)', 'R > G > B', mat2str(round(pm)), pm(1) > pm(2) && pm(2) > pm(3));
% halos: sharpening may not push any pixel beyond the min..max of its 3 x 3 neighbourhood of the unsharpened picture
Rs = single(0.05 * ones(60, 80, 3));  Rs(:, 41:80, :) = 0.4;                                       % a hard edge
[a, ~] = sitetwin.internal.processImagery(Rs, Sharpen=false);  [b, ~] = sitetwin.internal.processImagery(Rs, Sharpen=true);
La = srgbLum(a);  Lb = srgbLum(b);  hi = imdilate(La, ones(5));  lo = imerode(La, ones(5));
rows(end+1) = mkrow('process: sharpening makes no halo on a hard edge', 'luminance stays within the local min/max (+1 level)', sprintf('overshoot %.2f levels', max([Lb(:) - hi(:); lo(:) - Lb(:)])), max([Lb(:) - hi(:); lo(:) - Lb(:)]) <= 1.0);
Rsoft = single(0.05 + 0.35 * repmat(1 ./ (1 + exp(-((1:80) - 40.5) / 0.7)), 60, 1));  Rsoft = repmat(Rsoft, 1, 1, 3);
[a2, ~] = sitetwin.internal.processImagery(Rsoft, Sharpen=false);  [b2, ~] = sitetwin.internal.processImagery(Rsoft, Sharpen=true);
la2 = srgbLum(a2);  lb2 = srgbLum(b2);  ga = max(abs(diff(la2(30, :))));  gb = max(abs(diff(lb2(30, :))));
rows(end+1) = mkrow('process: a soft edge becomes crisper', 'steepest step larger with sharpening', sprintf('%.2f -> %.2f levels per pixel', ga, gb), gb > ga);
[c, ~] = sitetwin.internal.processImagery(R);
rows(end+1) = mkrow('process: deterministic', 'two runs identical', string(isequal(rgb, c)), isequal(rgb, c));
[z, iz] = sitetwin.internal.processImagery(single(zeros(20, 30, 3)));
rows(end+1) = mkrow('process: an all-black picture does not give NaN', 'uint8 grey at the floor', sprintf('%d', z(1, 1, 1)), ~any(isnan(double(z(:)))) && z(1, 1, 1) > 12);
[g, ~] = sitetwin.internal.processImagery(single(0.3 * ones(40, 40, 3)));
rows(end+1) = mkrow('process: a flat grey picture stays flat and neutral', 'one grey level, R = G = B', sprintf('levels %d..%d', min(g(:)), max(g(:))), isequal(g(:,:,1), g(:,:,2)) && isequal(g(:,:,2), g(:,:,3)) && min(g(:)) == max(g(:)));
vals = single(0.02:0.01:0.5);                       % gain limit: a ramp through the tone curve (no sharpening)
Rr = repmat(reshape(vals, 1, [], 1), 20, 1, 3);  [ramp, ~] = sitetwin.internal.processImagery(Rr, Sharpen=false);
Lr = srgbLum(ramp);  Lr = Lr(10, :);
rows(end+1) = mkrow('process: the ramp is monotone', 'never decreasing', sprintf('min step %.2f levels', min(diff(Lr))), all(diff(Lr) >= -0.5));

% ============ viewer texture: processed imagery is shown as it is, at its own size
site = mkSynthSite();
rgbI = uint8(zeros(300, 400, 3));  rgbI(:, :, 1) = 200;  rgbI(:, :, 2) = 160;  rgbI(:, :, 3) = 110;  rgbI(100:140, 100:300, :) = 40;
bb = site.terrain.bbox;
im = struct('rgb', rgbI, 'bbox', bb, 'provider', 'sentinel2', 'attribution', "test imagery", 'licence', "x", 'mPerPixel', 10, 'available', true, 'fromCache', false, ...
    'processed', true, 'processing', struct(), 'scene', struct('id', "x", 'datetime', "2026-12-15T07:00:00Z", 'date', "2026-12-15", 'cloud_scene', 0, 'cloud_window', 0, 'sun_azimuth', 150, 'sun_elevation', 40, 'epsg', 32638));
site.imagery = im;
fp = fullfile(tmp, 'p.html');  o = sitetwin.viewer(site, Mode="none", File=fp);
S = pageData(fp);
jb = matlab.net.base64decode(S.texture);  jf = fullfile(tmp, 'tex.jpg');  fid = fopen(jf, 'w');  fwrite(fid, jb);  fclose(fid);  T = imread(jf);
rows(end+1) = mkrow('viewer: processed picture is not stretched again, not shrunk', 'same size; mean difference < 3 levels (JPEG only)', sprintf('%dx%d; %.2f levels', size(T, 2), size(T, 1), mean(abs(double(T(:)) - double(rgbI(:))))), isequal(size(T), size(rgbI)) && mean(abs(double(T(:)) - double(rgbI(:)))) < 3);
rows(end+1) = mkrow('viewer: page carries the image resolution and the sun of the picture', 'texture_mpp = size of a pixel on the ground; sun 150/40', sprintf('%.2f m, sun %s, provider %s', S.imgInfo.texture_mpp, mat2str(S.sun'), S.imgInfo.provider), ...
    abs(S.imgInfo.texture_mpp - (bb(3) - bb(1)) * 111195 / 300) < 1e-6 && isequal(S.sun(:)', [150 40]) && strcmp(S.imgInfo.provider, 'sentinel2'));
site.imagery.processed = false;  fq = fullfile(tmp, 'q.html');  sitetwin.viewer(site, Mode="none", File=fq);
T2 = imread(writeTex(pageData(fq).texture, fullfile(tmp, 'tex2.jpg')));
rows(end+1) = mkrow('viewer: an unprocessed picture still gets the old stretch (default unchanged)', 'differs from the picture', sprintf('%.1f levels', mean(abs(double(T2(:)) - double(rgbI(:))))), mean(abs(double(T2(:)) - double(rgbI(:)))) > 3);
fs = fullfile(tmp, 's.html');  sitetwin.viewer(site, Mode="none", File=fs, MaxTexture=100);
T3 = imread(writeTex(pageData(fs).texture, fullfile(tmp, 'tex3.jpg')));
rows(end+1) = mkrow('viewer: MaxTexture shrinks only above the limit', 'longest side 100', sprintf('%dx%d', size(T3, 2), size(T3, 1)), max(size(T3, [1 2])) == 100);
end

function L = srgbLum(rgb)
rgb = double(rgb);
L = 0.2126 * rgb(:,:,1) + 0.7152 * rgb(:,:,2) + 0.0722 * rgb(:,:,3);
end

function writeTiled(file, A, tile, comp)
% a classic little-endian tiled TIFF written by hand: deflate (zlib) + horizontal predictor 2, as in the Sentinel-2 COGs
if nargin < 4, comp = 8; end
bps = 8 * numel(typecast(cast(0, class(A)), 'uint8'));
[H, W] = size(A);  nty = ceil(H / tile);  ntx = ceil(W / tile);
fid = fopen(file, 'w');  c = onCleanup(@() fclose(fid));
fwrite(fid, uint8([73 73 42 0 0 0 0 0]));
offs = zeros(1, nty * ntx);  cnts = offs;  k = 0;
for a = 0:nty - 1
    for b = 0:ntx - 1
        T = zeros(tile, tile, class(A));
        blk = A(a*tile+1 : min(H, (a+1)*tile), b*tile+1 : min(W, (b+1)*tile));
        T(1:size(blk, 1), 1:size(blk, 2)) = blk;
        D = double(T);  P = D;  P(:, 2:end) = mod(D(:, 2:end) - D(:, 1:end-1), 2^bps);      % predictor 2
        Pt = cast(P.', class(A));  raw = typecast(Pt(:), 'uint8');                                         % row by row, little endian
        baos = java.io.ByteArrayOutputStream();  dos = java.util.zip.DeflaterOutputStream(baos);
        dos.write(typecast(raw(:), 'int8'));  dos.close();
        z = typecast(baos.toByteArray(), 'uint8');
        k = k + 1;  offs(k) = ftell(fid);  fwrite(fid, z);  cnts(k) = numel(z);
    end
end
offPos = ftell(fid);  fwrite(fid, uint32(offs), 'uint32');
cntPos = ftell(fid);  fwrite(fid, uint32(cnts), 'uint32');
ifd = ftell(fid);
E = {256 3 1 W; 257 3 1 H; 258 3 1 bps; 259 3 1 comp; 262 3 1 1; 277 3 1 1; 284 3 1 1; 317 3 1 2; 322 3 1 tile; 323 3 1 tile; ...
     324 4 numel(offs) offPos; 325 4 numel(cnts) cntPos; 339 3 1 1};
fwrite(fid, uint16(size(E, 1)), 'uint16');
for i = 1:size(E, 1)
    fwrite(fid, uint16(E{i, 1}), 'uint16');  fwrite(fid, uint16(E{i, 2}), 'uint16');  fwrite(fid, uint32(E{i, 3}), 'uint32');
    if E{i, 2} == 3, fwrite(fid, uint16(E{i, 4}), 'uint16');  fwrite(fid, uint16(0), 'uint16'); else, fwrite(fid, uint32(E{i, 4}), 'uint32'); end
end
fwrite(fid, uint32(0), 'uint32');
fseek(fid, 4, 'bof');  fwrite(fid, uint32(ifd), 'uint32');
end

function S = pageData(file)
h = fileread(file);
a = strfind(h, '<script id="sitedata" type="application/json">') + numel('<script id="sitedata" type="application/json">');
b = strfind(h(a:end), '</script>');
S = jsondecode(strrep(h(a:a + b(1) - 2), '<\/', '</'));
end

function f = writeTex(b64, f)
fid = fopen(f, 'w');  fwrite(fid, matlab.net.base64decode(b64));  fclose(fid);
end
