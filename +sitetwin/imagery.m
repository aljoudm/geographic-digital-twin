function img = imagery(region, opts)
%IMAGERY  Satellite image of a box, downloaded in tiles, stitched and cached. Never committed to the repository.
%   img = sitetwin.imagery([S W N E])
%   img = sitetwin.imagery(site.terrain, Provider="eox")
%   img = sitetwin.imagery(bbox, Provider="esri", MetresPerPixel=3)
%
%   Providers
%     "eox"   Sentinel-2 cloudless by EOX IT Services GmbH, the 2016 mosaic (layer "s2cloudless"), 10 m per pixel,
%             licence CC BY 4.0 (free to use, also commercially, with attribution). DEFAULT: it is the open choice.
%     "esri"  Esri World Imagery, about 1 m per pixel where available. Esri requires attribution and its terms
%             restrict how the service may be used and cached; whether automated keyless requests like these are
%             allowed was NOT clear from the published terms. Opt-in only: read the terms of use of the service
%             (World Imagery item on ArcGIS Online) and use it at your own responsibility. It is much sharper
%             than the open choice.
%
%   Pixels are square in DEGREES (the image is exactly the requested box). The image is cached in CacheDir as a
%   JPEG file (a lossy copy of the provider's tiles, quality 90). If the download fails a warning is issued
%   and img.available is false: the views then use natural terrain colours.
%
%   Output: rgb (uint8, rows run north to south), bbox [S W N E], provider, attribution (string),
%   licence (string), mPerPixel (nominal), available, fromCache.
arguments
    region
    opts.Provider (1,1) string {mustBeMember(opts.Provider, ["eox" "esri"])} = "eox"
    opts.MetresPerPixel (1,1) double = NaN       % default: eox 10 m, esri 2 m (never finer than MaxPixels allows)
    opts.MaxPixels (1,1) double {mustBeInteger, mustBePositive} = 4096   % per side
    opts.Margin (1,1) double {mustBeNonnegative} = 0                        % degrees
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.TileSize (1,1) double {mustBeInteger, mustBePositive} = 1500    % pixels per request
    opts.MaxAttempts (1,1) double = 2
    opts.Timeout (1,1) double = 90
    opts.Verbose (1,1) logical = true
end
if isstruct(region) && isfield(region, 'lat') && isfield(region, 'lon') && ~isfield(region, 'ring')
    bb = [min(region.lat(:)) min(region.lon(:)) max(region.lat(:)) max(region.lon(:))];     % a terrain grid
else
    bb = sitetwin.internal.toBBox(region);
end
bb = [bb(1) - opts.Margin, bb(2) - opts.Margin, bb(3) + opts.Margin, bb(4) + opts.Margin];
bb = round(bb * 1e5) / 1e5;
switch opts.Provider
    case "eox"
        native = 10;
        att = "Imagery: Sentinel-2 cloudless (https://s2maps.eu) by EOX IT Services GmbH, contains modified Copernicus Sentinel data 2016, CC BY 4.0.";
        lic = "CC BY 4.0";
    case "esri"
        native = 2;
        att = "Imagery: Esri, Vantor, Earthstar Geographics, and the GIS User Community.";
        lic = "Esri terms of use (attribution required; check the terms before use)";
end
mpp = opts.MetresPerPixel;  if isnan(mpp), mpp = native; end
dLat = bb(3) - bb(1);  dLon = bb(4) - bb(2);
p = max(mpp / 111195, max(dLat, dLon) / opts.MaxPixels);               % degrees per pixel
w = max(round(dLon / p), 16);  h = max(round(dLat / p), 16);

img = struct('rgb', zeros(0, 0, 3, 'uint8'), 'bbox', bb, 'provider', opts.Provider, 'attribution', att, 'licence', lic, ...
    'mPerPixel', p * 111195, 'available', false, 'fromCache', false);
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
