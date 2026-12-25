function img = imagery(region, opts)
%IMAGERY  Satellite image of a box, downloaded in tiles, stitched and cached. Never committed to the repository.
%
%   Syntax:
%   img = sitetwin.imagery([S W N E])
%   img = sitetwin.imagery(site.terrain, Provider="eox")
%
%   Description:
%   Providers
%     "eox"   Sentinel-2 cloudless by EOX IT Services GmbH, the 2016 mosaic (layer "s2cloudless"), 10 m per pixel,
%             licence CC BY 4.0 (free to use, also commercially, with attribution). DEFAULT: it is the open choice.
%     Esri is NOT a provider (a call with Provider="esri" is refused by the argument check). Esri World Imagery without the user's own key is not clearly allowed by the published Esri terms (the legacy keyless
%             tile service is deprecated and the new basemap service needs a key and the account holder's agreement). The library therefore
%             never calls Esri by itself. With your own key you can use it in the browser only: sitetwin.viewer(site, Online=true,
%             TileProvider="esri"); the key is pasted into the page, kept in memory, never stored, and the images are not saved in site files.
%
%     "sentinel2"  ONE recent, cloud-free Sentinel-2 L2A scene at its native 10 m (bands B04, B03, B02 at 16 bit), read from the
%             public AWS Open Data archive (Earth Search catalogue, no key). Copernicus Sentinel data are free, full and open
%             (Sentinel Data Legal Notice); the credit and the scene date are in img.attribution. The pixels go through the
%             documented chain of sitetwin.internal.processImagery (colour balance, contrast-limited tone curve, halo-free
%             sharpening); img.processed is true and img.processing lists the numbers. If the scene cannot be read the function
%             warns (sitetwin:imagery:sentinel2) and uses "eox" instead. Options: SceneDays (365), MaxWindowCloud (0.5 %).
%
%     "file" (or File="ortho.tif", Attribution="...", Licence="...")  your own georeferenced image, for example a aerial orthophoto; see
%             sitetwin.internal.fileImagery. Shown as it is (no stretch). Clear errors for a missing CRS, a wrong place or partial cover.
%
%   Pixels are square in DEGREES (the image is exactly the requested box). The image is cached in CacheDir as a
%   JPEG file (a lossy copy of the provider's tiles, quality 90). If the download fails a warning is issued
%   and img.available is false: the views then use natural terrain colours.
%
%   Contrast="natural" (default: the picture as it is) or "strong": a display step after the chain above (luminance stretched between its 1st and
%   99th percentile to 0.06..0.92, colour ratios kept; see sitetwin.internal.enhanceContrast). ContrastLimits=[lo hi] fixes the luminance
%   limits (0..1) so that pictures that are compared get the same stretch. The result has img.contrast (mode, limits, share of limited pixels)
%   and "Contrast enhanced for display." in img.attribution. Works for every provider and for your own file.
%
%   Output: rgb (uint8, rows run north to south), bbox [S W N E], provider, attribution (string),
%   licence (string), mPerPixel (nominal), available, fromCache.
%
%   Inputs:
%     region  [S W N E] in degrees, or a terrain structure, or a boundary structure.
%     Provider  "eox" (default), "sentinel2" or "file".
%     File, Attribution, Licence  your own georeferenced image and its credit.
%     MetresPerPixel  metres, default 10.
%     MaxPixels  default 4096: largest side in pixels.
%     MarginDeg  degrees, default 0.
%     Contrast, ContrastLimits  display contrast, see addImagery.
%     SceneDays, MaxWindowCloud, SharpenAmount, TileSize, Timeout, CacheDir, Verbose: settings of the Sentinel-2 chain and the download.
%
%   Outputs:
%     img  structure: rgb (uint8, rows run north to south), bbox [S W N E], provider, attribution, licence, mPerPixel, available, fromCache, contrast, scene.
%
%   Example:
%       img = sitetwin.imagery(site.terrain, Provider="eox");   % needs: internet
%       imshow(img.rgb)
%
%   Limits:
%     Pictures are cached and never stored in the repository. 10 m per pixel for the open providers.
%
%   See also: sitetwin.addImagery, sitetwin.terrain, sitetwin.view3d
arguments
    region
    opts.Provider (1,1) string {mustBeMember(opts.Provider, ["eox" "sentinel2" "file"])} = "eox"
    opts.File (1,1) string = ""
    opts.Attribution (1,1) string = ""
    opts.Licence (1,1) string = "as given by the owner of the file"
    opts.MetresPerPixel (1,1) double = NaN       % default: eox 10 m (never finer than MaxPixels allows)
    opts.MaxPixels (1,1) double {mustBeInteger, mustBePositive} = 4096   % per side
    opts.MarginDeg (1,1) double {mustBeNonnegative} = 0                        % degrees
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.TileSize (1,1) double {mustBeInteger, mustBePositive} = 1500    % pixels per request
    opts.MaxAttempts (1,1) double = 2
    opts.Timeout (1,1) double = 90
    opts.Verbose (1,1) logical = true
    opts.SceneDays (1,1) double = 365
    opts.MaxWindowCloud (1,1) double = 0.5
    opts.SharpenAmount (1,1) double {mustBeNonnegative} = 0.5     % Sentinel-2 chain: strength of the halo-free sharpening (0.15 or less for the photo look)
    opts.Contrast (1,1) string {mustBeMember(opts.Contrast, ["natural" "strong"])} = "natural"
    opts.ContrastLimits (1,:) double = []
end
if opts.Contrast == "natural" && ~isempty(opts.ContrastLimits)
    error('sitetwin:imagery:contrastLimits', 'ContrastLimits is used only with Contrast="strong".');
end
if opts.Contrast == "strong"
    o = opts;  o.Contrast = "natural";  o.ContrastLimits = [];
    args = namedargs2cell(o);
    img = sitetwin.imagery(region, args{:});
    if img.available
        try, img = sitetwin.internal.applyContrast(img, opts.ContrastLimits); catch err, sitetwin.internal.asPublicError(err, 'imagery', {'enhanceContrast'}); end
    end
    return
end
img = completeFields(fetchImagery(region, opts));
end

function img = completeFields(img)
% every provider returns the same fields; a field that does not apply is empty
names = {'processing', 'scene', 'offsetDecision', 'sourceFile', 'contrast'};
for k = 1:numel(names)
    if ~isfield(img, names{k}), img.(names{k}) = []; end
end
end

function img = fetchImagery(region, opts)
if isstruct(region) && isfield(region, 'lat') && isfield(region, 'lon') && ~isfield(region, 'ring')
    bb = [min(region.lat(:)) min(region.lon(:)) max(region.lat(:)) max(region.lon(:))];     % a terrain grid
else
    bb = sitetwin.internal.toBBox(region);
end
bb = [bb(1) - opts.MarginDeg, bb(2) - opts.MarginDeg, bb(3) + opts.MarginDeg, bb(4) + opts.MarginDeg];
if opts.File ~= "" || opts.Provider == "file"
    rqd = nan(1, 4);  if isstruct(region) && isfield(region, 'aoi'), rqd = region.aoi; end
    try, img = sitetwin.internal.fileImagery(opts.File, bb, Attribution=opts.Attribution, Licence=opts.Licence, Verbose=opts.Verbose, Required=rqd); catch err, sitetwin.internal.asPublicError(err, 'imagery', {'fileImagery'}); end
    return
end
bb = round(bb * 1e5) / 1e5;
if opts.Provider == "sentinel2"
    try
        s2 = sitetwin.internal.sentinel2(bb, CacheDir=opts.CacheDir, Days=opts.SceneDays, MaxWindowCloud=opts.MaxWindowCloud, Verbose=opts.Verbose);
        [rgb, pinfo] = sitetwin.internal.processImagery(single(double(s2.DN) * s2.scale + s2.offset), Amount=opts.SharpenAmount, Sharpen=opts.SharpenAmount > 0);
        img = struct('rgb', rgb, 'bbox', bb, 'provider', 'sentinel2', 'attribution', s2.attribution, 'licence', s2.licence, ...
            'mPerPixel', 10, 'available', true, 'fromCache', s2.fromCache, 'processed', true, 'processing', pinfo, 'scene', s2.scene, 'offsetDecision', s2.offset_decision);
        return
    catch err
        warning('sitetwin:imagery:sentinel2', 'Sentinel-2 scene not available (%s). Using the EOX mosaic instead.', strtrim(strrep(err.message, newline, ' ')));
        opts.Provider = "eox";
    end
end
switch opts.Provider
    case "eox"
        native = 10;
        att = "Imagery: Sentinel-2 cloudless (https://s2maps.eu) by EOX IT Services GmbH, contains modified Copernicus Sentinel data 2016, CC BY 4.0.";
        lic = "CC BY 4.0";
end
mpp = opts.MetresPerPixel;  if isnan(mpp), mpp = native; end
dLat = bb(3) - bb(1);  dLon = bb(4) - bb(2);
p = max(mpp / 111195, max(dLat, dLon) / opts.MaxPixels);               % degrees per pixel
w = max(round(dLon / p), 16);  h = max(round(dLat / p), 16);

img = struct('rgb', zeros(0, 0, 3, 'uint8'), 'bbox', bb, 'provider', opts.Provider, 'attribution', att, 'licence', lic, ...
    'mPerPixel', p * 111195, 'available', false, 'fromCache', false, 'processed', false);
if ~isfolder(opts.CacheDir), mkdir(opts.CacheDir); end
cf = fullfile(opts.CacheDir, sprintf('imagery_%s_S%.5f_W%.5f_N%.5f_E%.5f_%dx%d.jpg', opts.Provider, bb(1), bb(2), bb(3), bb(4), w, h));
if isfile(cf) && dir(cf).bytes > 0
    try
        img.rgb = imread(cf);  img.available = true;  img.fromCache = true;
        return
    catch
        delete(cf);
    end
end
nx = ceil(w / opts.TileSize);  ny = ceil(h / opts.TileSize);
cx = round(linspace(0, w, nx + 1));  cy = round(linspace(0, h, ny + 1));      % pixel edges (rows from the north)
rgb = zeros(h, w, 3, 'uint8');
ok = true;  lastMsg = "";
for r = 1:ny
    for c = 1:nx
        tw = cx(c+1) - cx(c);  th = cy(r+1) - cy(r);
        W = bb(2) + dLon * cx(c) / w;  E = bb(2) + dLon * cx(c+1) / w;
        N = bb(3) - dLat * cy(r) / h;  S = bb(3) - dLat * cy(r+1) / h;
        if opts.Provider == "eox"
            url = sprintf(['https://tiles.maps.eox.at/wms?service=WMS&request=GetMap&version=1.1.1&layers=s2cloudless&styles=' ...
                '&format=image/jpeg&srs=EPSG:4326&bbox=%.7f,%.7f,%.7f,%.7f&width=%d&height=%d'], W, S, E, N, tw, th);
        else
            url = sprintf(['https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=%.7f,%.7f,%.7f,%.7f' ...
                '&bboxSR=4326&imageSR=4326&size=%d,%d&format=jpg&f=image'], W, S, E, N, tw, th);
        end
        [tile, lastMsg] = getTile(url, opts);
        if isempty(tile), ok = false;  break, end
        if size(tile, 1) ~= th || size(tile, 2) ~= tw, tile = imresize(tile, [th tw]); end
        rgb(cy(r)+1:cy(r+1), cx(c)+1:cx(c+1), :) = tile;
        if opts.Verbose, fprintf('sitetwin.imagery: tile %d of %d (%s)\n', (r-1)*nx + c, nx*ny, opts.Provider); end
    end
    if ~ok, break, end
end
if ~ok
    warning('sitetwin:imagery:unavailable', ['Imagery could not be downloaded from provider "%s" (%s). Views use natural terrain colours instead.'], opts.Provider, lastMsg);
    return
end
imwrite(rgb, cf, 'Quality', 90);
img.rgb = rgb;  img.available = true;
end

function [tile, msg] = getTile(url, opts)
tile = [];  msg = "";
wo = weboptions('Timeout', opts.Timeout, 'UserAgent', sitetwin.internal.userAgent());
for a = 1:opts.MaxAttempts
    tmp = [tempname '.jpg'];
    try
        websave(tmp, url, wo);
        tile = imread(tmp);                                  % an error page or JSON is not an image: imread fails
        if size(tile, 3) == 1, tile = repmat(tile, 1, 1, 3); end
        tile = tile(:, :, 1:3);
        if isfile(tmp), delete(tmp); end
        return
    catch err
        msg = string(strtrim(strrep(err.message, newline, ' ')));
        if isfile(tmp), delete(tmp); end
        if a < opts.MaxAttempts, pause(3); end
    end
end
end
