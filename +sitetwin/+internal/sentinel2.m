function s = sentinel2(bbox, opts)
%SENTINEL2  One recent, cloud-free Sentinel-2 L2A scene at its native 10 m (bands B04, B03, B02, 16 bit) for a box.
%   s = sitetwin.internal.sentinel2([S W N E])
%   The scene is searched in the public Earth Search STAC catalogue (AWS Open Data, collection sentinel-2-l2a, no key, no account)
%   and only the pixels of the box are read from the Cloud Optimized GeoTIFFs (HTTP byte ranges: a few MB, not 250 MB per band).
%   Choice: the newest scene of the last Days days that (1) covers the whole box in one granule, (2) has no no-data pixel in the box
%   and (3) has at most MaxWindowCloud percent cloud, cloud shadow or cirrus in the box (scene classification layer, 20 m).
%   The box is resampled from UTM to a latitude/longitude grid with 10 m pixels (bicubic; no pixel is made smaller than the data).
%   The result is cached (CacheDir) under the box, so the same scene is used again offline.
%   Licence: Copernicus Sentinel data are free, full and open (Sentinel Data Legal Notice); credit: "Contains modified Copernicus
%   Sentinel data <year>". Output: DN (uint16, h x w x 3, order R G B), scale, offset (reflectance = DN*scale+offset), bbox, mPerPixel,
%   scene (id, datetime, cloud_scene, cloud_window, sun_azimuth, sun_elevation, epsg), attribution, licence, bands, fromCache.
arguments
    bbox (1,4) double
    opts.Days (1,1) double = 365
    opts.MaxSceneCloud (1,1) double = 20
    opts.MaxWindowCloud (1,1) double = 0.5
    opts.Scene (1,1) string = ""
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.Endpoint (1,1) string = "https://earth-search.aws.element84.com/v1"
    opts.MaxCandidates (1,1) double = 40
    opts.Verbose (1,1) logical = true
end
bbox = round(bbox * 1e5) / 1e5;
if ~isfolder(opts.CacheDir), mkdir(opts.CacheDir); end
tag = sprintf('S%.5f_W%.5f_N%.5f_E%.5f', bbox);
hit = dir(fullfile(opts.CacheDir, "s2_*_" + tag + ".mat"));
if opts.Scene == "" && ~isempty(hit)
    [~, i] = sort([hit.datenum], 'descend');
    L = load(fullfile(hit(i(1)).folder, hit(i(1)).name), 's');
    s = L.s;  s.fromCache = true;
    if ~isfield(s, 'offset_decision')                               % older cache: made before the offset was checked, fix it now
        s.DN(s.DN == 0) = 1;                                        % the old code clipped dark pixels to 0, which means no data
        dec = sitetwin.internal.s2Offset(s.DN, NaN, s.offset);
        s.offset = dec.offset;  s.offset_decision = dec;  s.offset_decision.reason = "corrected an old cached scene: " + dec.reason;
        save(fullfile(hit(i(1)).folder, hit(i(1)).name), 's', '-v7.3');
    end
    return
end
S = bbox(1);  W = bbox(2);  N = bbox(3);  E = bbox(4);
lat0 = (S + N) / 2;
t1 = datetime('now', 'TimeZone', 'UTC');  t0 = t1 - days(opts.Days);
fmt = 'yyyy-MM-dd''T''HH:mm:ss''Z''';
body = struct('collections', {{'sentinel-2-l2a'}}, 'bbox', [W S E N], 'datetime', [char(string(t0, fmt)) '/' char(string(t1, fmt))], ...
    'query', struct('eo_cloud_cover', struct('lt', opts.MaxSceneCloud)), 'sort_dummy', 0, 'limit', 200);
js = jsonencode(body);
js = strrep(js, 'eo_cloud_cover', 'eo:cloud_cover');
js = strrep(js, ',"sort_dummy":0', ',"sortby":[{"field":"properties.datetime","direction":"desc"}]');
if opts.Scene ~= ""
    js = jsonencode(struct('collections', {{'sentinel-2-l2a'}}, 'ids', {{char(opts.Scene)}}));
end
resp = httpPostJson(opts.Endpoint + "/search", js);
feats = resp.features;
if isempty(feats)
    error('sitetwin:sentinel2:none', 'No Sentinel-2 L2A scene with less than %g %% cloud in the last %g days for this box.', opts.MaxSceneCloud, opts.Days);
end
if ~iscell(feats), feats = num2cell(feats); end
% window corners in each candidate's UTM zone
chosen = [];  reject = strings(0, 1);
for k = 1:min(numel(feats), opts.MaxCandidates)
    f = feats{k};
    if isfield(f.properties, 'proj_epsg'), ep = double(f.properties.proj_epsg);
    else, ep = double(extractAfter(string(f.properties.proj_code), "EPSG:")); end
    A = f.assets;
    tr = double(A.red.proj_transform);  shp = double(A.red.proj_shape);     % [rows cols]
    pc = projcrs(ep);
    [la, lo] = ndgrid(linspace(S, N, 9), linspace(W, E, 9));
    [x, y] = projfwd(pc, la(:), lo(:));
    cmin = floor((min(x) - tr(3)) / tr(1)) - 3;  cmax = ceil((max(x) - tr(3)) / tr(1)) + 3;
    rmin = floor((tr(6) - max(y)) / abs(tr(5))) - 3;  rmax = ceil((tr(6) - min(y)) / abs(tr(5))) + 3;
    if cmin < 1 || rmin < 1 || cmax > shp(2) || rmax > shp(1)
        reject(end+1) = string(f.id) + ": box not inside the granule"; %#ok<AGROW>
        continue
    end
    % scene classification (20 m): clouds, shadows, cirrus, no data
    c20 = [floor((cmin-1)/2)+1, ceil(cmax/2)];  r20 = [floor((rmin-1)/2)+1, ceil(rmax/2)];
    scl = sitetwin.internal.cogRead(string(A.scl.href), r20, c20);
    bad = mean(ismember(scl(:), [3 8 9 10]), 'all') * 100;  nod = mean(scl(:) == 0, 'all') * 100;
    if opts.Verbose, fprintf('sitetwin: %s  scene cloud %.1f %%  window cloud/shadow %.2f %%  no data %.2f %%\n', f.id, f.properties.eo_cloud_cover, bad, nod); end
    if nod > 0 || bad > opts.MaxWindowCloud
        reject(end+1) = sprintf('%s: window cloud %.2f %%, no data %.2f %%', f.id, bad, nod); %#ok<AGROW>
        continue
    end
    chosen = struct('f', f, 'ep', ep, 'tr', tr, 'rows', [rmin rmax], 'cols', [cmin cmax], 'cloud_window', bad);
    break
end
if isempty(chosen)
    error('sitetwin:sentinel2:none', 'No clean Sentinel-2 scene found for this box (tried %d). First reasons: %s', min(numel(feats), opts.MaxCandidates), strjoin(reject(1:min(3, end)), '; '));
end
f = chosen.f;  A = f.assets;
% 10 m bands R, G, B at full bit depth
names = ["red" "green" "blue"];
raw = zeros(diff(chosen.rows) + 1, diff(chosen.cols) + 1, 3, 'uint16');
for b = 1:3
    if opts.Verbose, fprintf('sitetwin: reading %s window %d x %d from %s\n', names(b), size(raw, 1), size(raw, 2), f.id); end
    raw(:, :, b) = sitetwin.internal.cogRead(string(A.(names(b)).href), chosen.rows, chosen.cols);
end
if any(raw(:, :, 1) == 0, 'all') && mean(raw(:, :, 1) == 0, 'all') > 0.001
    error('sitetwin:sentinel2:nodata', 'The chosen window contains no-data pixels.');
end
rb = A.red.raster_bands;  if iscell(rb), rb = rb{1}; end
if isstruct(rb) && isfield(rb, 'scale'), sc = double(rb.scale);  of = double(rb.offset); else, sc = 1e-4;  of = -0.1; end
flag = NaN;  if isfield(f.properties, 'earthsearch_boa_offset_applied'), flag = double(f.properties.earthsearch_boa_offset_applied); end
% resample to a latitude/longitude grid with 10 m pixels
nLat = round((N - S) * 111195 / 10);  nLon = round((E - W) * 111195 * cosd(lat0) / 10);
lat = linspace(N - (N - S) / nLat / 2, S + (N - S) / nLat / 2, nLat)';
lon = linspace(W + (E - W) / nLon / 2, E - (E - W) / nLon / 2, nLon);
[LO, LA] = meshgrid(lon, lat);
[x, y] = projfwd(projcrs(chosen.ep), LA, LO);
cc = (x - chosen.tr(3)) / chosen.tr(1) + 0.5 - chosen.cols(1) + 1;
rr = (chosen.tr(6) - y) / abs(chosen.tr(5)) + 0.5 - chosen.rows(1) + 1;
DN = zeros(nLat, nLon, 3, 'uint16');
for b = 1:3
    DN(:, :, b) = uint16(max(1, interp2(double(raw(:, :, b)), cc, rr, 'cubic')));      % 0 means no data, so valid pixels are never below 1
end
dec = sitetwin.internal.s2Offset(DN, flag, of);  of = dec.offset;
if dec.disagree, warning('sitetwin:sentinel2:offsetFlag', '%s', char(dec.reason)); end
dt = string(f.properties.datetime);
yr = extractBefore(dt, 5);
s = struct('DN', DN, 'scale', sc, 'offset', of, 'bbox', bbox, 'mPerPixel', [10 10], 'bands', ["B04" "B03" "B02"], 'offset_decision', dec, ...
    'scene', struct('id', string(f.id), 'datetime', dt, 'date', extractBefore(dt, 11), 'cloud_scene', double(f.properties.eo_cloud_cover), ...
        'cloud_window', chosen.cloud_window, 'sun_azimuth', optnum(f.properties, 'view_sun_azimuth'), 'sun_elevation', optnum(f.properties, 'view_sun_elevation'), 'epsg', chosen.ep), ...
    'attribution', "Imagery: Contains modified Copernicus Sentinel data " + yr + " (Sentinel-2 L2A, scene " + extractBefore(dt, 11) + "), read from AWS Open Data (Earth Search); free, full and open licence (Sentinel Data Legal Notice).", ...
    'licence', "Copernicus Sentinel data: free, full and open (Sentinel Data Legal Notice)", 'fromCache', false);
save(fullfile(opts.CacheDir, "s2_" + string(f.id) + "_" + tag + ".mat"), 's', '-v7.3');
end

function v = optnum(p, name)
if isfield(p, name), v = double(p.(name)); else, v = NaN; end
end

function r = httpPostJson(url, js)
f = [tempname '.json'];  fid = fopen(f, 'w');  fwrite(fid, js);  fclose(fid);  o = [tempname '.out'];
c = onCleanup(@() cellfun(@(q) delete_if(q), {f, o}));
cmd = sprintf('curl -s -f -m 90 -A "%s" -X POST -H "Content-Type: application/json" -d @"%s" -o "%s" "%s"', sitetwin.internal.userAgent(), f, o, url);
for k = 1:3
    [st, msg] = system(cmd);
    if st == 0 && isfile(o) && dir(o).bytes > 0, break, end
    pause(2 * k);
end
if st ~= 0, error('sitetwin:sentinel2:http', 'The catalogue %s did not answer (%s).', url, strtrim(msg)); end
r = jsondecode(fileread(o));
end

function delete_if(f)
if isfile(f), delete(f); end
end
