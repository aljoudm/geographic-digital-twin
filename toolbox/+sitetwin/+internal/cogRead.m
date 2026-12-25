function A = cogRead(url, rows, cols, opts)
%COGREAD  Read a window of a tiled, deflate-compressed GeoTIFF (Cloud Optimized GeoTIFF) over HTTP, using byte ranges.
%   A = sitetwin.internal.cogRead(url, rows, cols)   rows, cols: [first last] pixel indices (1-based, inclusive, full-resolution level)
%   Only the tiles that touch the window are downloaded (a few MB instead of a 250 MB band). 16-bit integer samples, one band,
%   classic TIFF, little-endian, Compression = 8 (deflate), Predictor 1 or 2 (all that Sentinel-2 COGs on AWS use); anything else
%   is an error (sitetwin:cogRead:format). 8-bit samples (for example the Sentinel-2 scene classification) are read too.
%   Pixels outside the image are returned as 0. A file:// URL works as well (used by the tests).
arguments
    url (1,1) string
    rows (1,2) double
    cols (1,2) double
    opts.Timeout (1,1) double = 60
    opts.MaxAttempts (1,1) double = 3
    opts.Verbose (1,1) logical = false
end
head = rangeGet(url, 0, 65535, opts);
if ~(head(1) == 73 && head(2) == 73 && typecast(head(3:4), 'uint16') == 42)
    error('sitetwin:cogRead:format', 'Not a little-endian classic TIFF: %s', url);
end
ifd = double(typecast(head(5:8), 'uint32'));
if ifd + 2 + 12 * 64 + 4 <= numel(head)                      % usual for a COG: the first directory sits at the start of the file
    ib = head(ifd+1:end);
else
    ib = rangeGet(url, ifd, ifd + 2 + 12 * 64 + 3, opts);    % directory elsewhere in the file
end
n = double(typecast(ib(1:2), 'uint16'));
T = struct();
for i = 1:n
    e = ib(3 + 12*(i-1) : 14 + 12*(i-1));
    tag = double(typecast(e(1:2), 'uint16'));  typ = double(typecast(e(3:4), 'uint16'));  cnt = double(typecast(e(5:8), 'uint32'));
    T.(sprintf('t%d', tag)) = struct('type', typ, 'count', cnt, 'raw', e(9:12));
end
W = tagval(T, 256, head, url, opts);  H = tagval(T, 257, head, url, opts);
bps = tagval(T, 258, head, url, opts);  comp = tagval(T, 259, head, url, opts);
pred = 1;  if isfield(T, 't317'), pred = tagval(T, 317, head, url, opts); end
tw = tagval(T, 322, head, url, opts);  th = tagval(T, 323, head, url, opts);
spp = 1;  if isfield(T, 't277'), spp = tagval(T, 277, head, url, opts); end
if ~ismember(bps, [8 16]) || comp ~= 8 || spp ~= 1 || ~ismember(pred, [1 2]) || ~isfield(T, 't324')
    error('sitetwin:cogRead:format', 'Unsupported TIFF (bits %d, compression %d, samples %d, predictor %d) in %s', bps, comp, spp, pred, url);
end
offs = tagval(T, 324, head, url, opts);  cnts = tagval(T, 325, head, url, opts);
ntx = ceil(W / tw);
r1 = max(1, round(rows(1)));  r2 = min(H, round(rows(2)));  c1 = max(1, round(cols(1)));  c2 = min(W, round(cols(2)));
cls = "uint" + bps;  bytesPer = bps / 8;
A = zeros(round(rows(2)) - round(rows(1)) + 1, round(cols(2)) - round(cols(1)) + 1, char(cls));
if r2 < r1 || c2 < c1, return, end
ty = floor((r1-1)/th) : floor((r2-1)/th);  tx = floor((c1-1)/tw) : floor((c2-1)/tw);
for a = ty
    for b = tx
        k = a * ntx + b + 1;
        raw = rangeGet(url, offs(k), offs(k) + cnts(k) - 1, opts);
        t = inflate(raw, tw * th * bytesPer);
        if bps == 16, t = typecast(t, 'uint16'); end
        t = reshape(t, tw, th).';                     % rows x cols
        if pred == 2
            t = cast(mod(cumsum(double(t), 2), 2^bps), char(cls));
        end
        ra = a * th + 1;  ca = b * tw + 1;                                 % tile origin (image pixel indices)
        rr = max(ra, r1) : min(ra + th - 1, r2);  cc = max(ca, c1) : min(ca + tw - 1, c2);
        A(rr - round(rows(1)) + 1, cc - round(cols(1)) + 1) = t(rr - ra + 1, cc - ca + 1);
    end
end
end

function v = tagval(T, tag, head, url, opts)
f = T.(sprintf('t%d', tag));
switch f.type
    case 3, sz = 2;  cls = 'uint16';
    case 4, sz = 4;  cls = 'uint32';
    otherwise, error('sitetwin:cogRead:format', 'Unsupported TIFF tag type %d', f.type);
end
nb = sz * f.count;
if nb <= 4
    b = f.raw(1:nb);
else
    o = double(typecast(f.raw, 'uint32'));
    if o + nb <= numel(head), b = head(o+1:o+nb); else, b = rangeGet(url, o, o + nb - 1, opts); end
end
v = double(typecast(b(:).', cls));
end

function out = inflate(bytes, nOut)
% zlib stream -> bytes (Java arrays are passed by value from MATLAB, so a stream copier is used instead of Inflater.inflate(buf))
bais = java.io.ByteArrayInputStream(typecast(bytes(:), 'int8'));
iis = java.util.zip.InflaterInputStream(bais);
baos = java.io.ByteArrayOutputStream(nOut);
copier = com.mathworks.mlwidgets.io.InterruptibleStreamCopier.getInterruptibleStreamCopier();
copier.copyStream(iis, baos);
out = typecast(baos.toByteArray(), 'uint8');
if numel(out) ~= nOut, error('sitetwin:cogRead:inflate', 'A tile inflated to %d bytes, expected %d.', numel(out), nOut); end
out = out(:);
end

function b = rangeGet(url, a, z, opts)
% curl is much faster than webread for many small ranges (it is part of Windows 10/11 and macOS/Linux); webread is the fallback
if startsWith(url, "file:///")    % a local file: read the bytes directly (no curl needed)
    path = char(extractAfter(url, "file:///"));
    if isempty(regexp(path, '^[A-Za-z]:', 'once')) && ~startsWith(path, '/'), path = ['/' path]; end
    fid = fopen(path, 'r');  if fid < 0, error('sitetwin:cogRead:http', 'Cannot open the local file %s.', path); end
    c = onCleanup(@() fclose(fid));  fseek(fid, a, 'bof');  b = fread(fid, z - a + 1, '*uint8');
    return
end
last = "";
for k = 1:opts.MaxAttempts
    f = [tempname '.part'];
    try
        cmd = sprintf('curl -s -f -L -m %d -A "%s" -r %d-%d -o "%s" "%s"', opts.Timeout, sitetwin.internal.userAgent(), a, z, f, url);
        [st, msg] = system(cmd);
        if st == 0 && isfile(f)
            fid = fopen(f, 'r');  b = fread(fid, Inf, '*uint8');  fclose(fid);  delete(f);
            if numel(b) == z - a + 1 || (numel(b) <= z - a + 1 && numel(b) > 0), return, end
        end
        last = "curl: " + string(strtrim(msg));
    catch err
        last = string(err.message);
    end
    if isfile(f), delete(f); end
    try
        wo = weboptions('Timeout', opts.Timeout, 'ContentType', 'binary', 'UserAgent', sitetwin.internal.userAgent(), ...
            'HeaderFields', {'Range', sprintf('bytes=%d-%d', a, z)});
        b = uint8(webread(url, wo));  b = b(:);
        return
    catch err
        last = last + " / webread: " + string(err.message);
    end
    pause(2 * k);
end
error('sitetwin:cogRead:http', 'Range request failed for %s: %s', url, last);
end
