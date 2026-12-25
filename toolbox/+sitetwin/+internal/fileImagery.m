function img = fileImagery(file, bb, opts)
%FILEIMAGERY  Your own georeferenced image (for example a aerial orthophoto) as site imagery, cut to the box bb = [S W N E].
%   img = sitetwin.internal.fileImagery("ortho.tif", bb, Attribution="Imagery: ...", Licence="...")
%   Any GeoTIFF that MATLAB can georeference (geographic or projected CRS, north up or not, 8 or 16 bit, 1, 3 or 4 bands; a 4th band is
%   dropped). The picture is NOT stretched or sharpened (shown as it is); 16 bit values are divided by 257. It is resampled by bilinear
%   interpolation to a latitude/longitude grid whose pixels are as small as the file's own pixels (never finer), cut to the box, and at most
%   MaxPixels per side (a factor is applied, and a warning given, if the file is finer than that).
%   Errors: fileMissing, fileCrs (no coordinate system in the file), fileRead, fileWrongPlace (does not overlap the box at all),
%   fileCoverage (covers less than the whole box: the file's extent and the share covered are given), attribution (none given).
arguments
    file (1,1) string
    bb (1,4) double
    opts.Attribution (1,1) string = ""
    opts.Licence (1,1) string = "as given by the owner of the file"
    opts.MaxPixels (1,1) double = 8192
    opts.Verbose (1,1) logical = true
    opts.Required (1,4) double = nan(1, 4)      % the part that MUST be covered (the site's own box); default: all of bb
end
if any(isnan(opts.Required)), opts.Required = bb; end
if strlength(strtrim(opts.Attribution)) == 0
    error('sitetwin:fileImagery:attribution', 'Give the credit for the image with Attribution="..." (it is always shown with the picture).');
end
if ~isfile(file), error('sitetwin:fileImagery:fileMissing', 'Image file not found: %s', file); end
try
    info = georasterinfo(file);  %#ok<NASGU>
    [A, R] = readgeoraster(file);
catch err
    if contains(err.message, ["geo" "Geo" "coordinate" "reference" "CRS"])
        error('sitetwin:fileImagery:fileCrs', ['The image file has no usable coordinate system (%s). Write the CRS into the file (a GeoTIFF with EPSG code) ' ...
            'or give it a world file and projection; the library will not guess a position.'], strtrim(strrep(err.message, newline, ' ')));
    end
    error('sitetwin:fileImagery:fileRead', 'The image file could not be read (%s).', strtrim(strrep(err.message, newline, ' ')));
end
isGeo = isa(R, 'map.rasterref.GeographicCellsReference') || isa(R, 'map.rasterref.GeographicPostingsReference');
isMap = isa(R, 'map.rasterref.MapCellsReference') || isa(R, 'map.rasterref.MapPostingsReference');
if ~isGeo && (~isMap || isempty(R.ProjectedCRS))
    error('sitetwin:fileImagery:fileCrs', 'The image file has coordinates but no coordinate system (CRS), so its place on Earth is unknown. Write the CRS into the file (EPSG code).');
end
nb = size(A, 3);
if nb == 1, A = repmat(A, 1, 1, 3); elseif nb >= 4, A = A(:, :, 1:3); elseif nb == 2, error('sitetwin:fileImagery:fileRead', 'The image has 2 bands; expected 1, 3 or 4.'); end
if isa(A, 'uint16'), A = uint8(double(A) / 257); elseif ~isa(A, 'uint8'), A = uint8(255 * mat2gray(double(A))); end
[nr, nc, ~] = size(A);
% file extent and pixel size in metres, then the output grid
if isGeo
    latL = R.LatitudeLimits;  lonL = R.LongitudeLimits;
    pxLat = diff(latL) / nr * 111195;  pxLon = diff(lonL) / nc * 111195 * cosd(mean(latL));  px = mean([pxLat pxLon]);
else
    xl = R.XWorldLimits;  yl = R.YWorldLimits;  px = mean([diff(xl) / nc, diff(yl) / nr]) * metresPerUnit(R.ProjectedCRS);
    cx = [xl(1) xl(2) xl(2) xl(1)];  cy = [yl(1) yl(1) yl(2) yl(2)];
    [la, lo] = projinv(R.ProjectedCRS, cx, cy);  latL = [min(la) max(la)];  lonL = [min(lo) max(lo)];
end
ext = [latL(1) lonL(1) latL(2) lonL(2)];
oS = max(bb(1), ext(1));  oW = max(bb(2), ext(2));  oN = min(bb(3), ext(3));  oE = min(bb(4), ext(4));
if oS >= oN || oW >= oE || cover0(opts.Required, ext) == 0
    error('sitetwin:fileImagery:fileWrongPlace', 'The image file does not overlap the site. File covers lat %.5f..%.5f, lon %.5f..%.5f; the site is lat %.5f..%.5f, lon %.5f..%.5f.', ext(1), ext(3), ext(2), ext(4), bb(1), bb(3), bb(2), bb(4));
end
rq = opts.Required;  cover = max(0, min(rq(3), ext(3)) - max(rq(1), ext(1))) * max(0, min(rq(4), ext(4)) - max(rq(2), ext(2))) / ((rq(3) - rq(1)) * (rq(4) - rq(2)));
if cover < 0.999
    error('sitetwin:fileImagery:fileCoverage', ['The image file covers only %.0f %% of the part of the site that must be covered (file: lat %.5f..%.5f, lon %.5f..%.5f; site: lat %.5f..%.5f, lon %.5f..%.5f). ' ...
        'Pictures cannot be invented for the rest: give a larger file or a smaller site.'], 100 * cover, ext(1), ext(3), ext(2), ext(4), rq(1), rq(3), rq(2), rq(4));
end
lat0 = (oS + oN) / 2;
mLat = (oN - oS) * 111195;  mLon = (oE - oW) * 111195 * cosd(lat0);
nLat = max(2, round(mLat / px));  nLon = max(2, round(mLon / px));
f = max(1, max(nLat, nLon) / opts.MaxPixels);
if f > 1
    nLat = round(nLat / f);  nLon = round(nLon / f);
    warning('sitetwin:fileImagery:fileFiner', 'The image is finer than %d pixels per side for this site; it is reduced by a factor %.2f (pixel %.2f m -> %.2f m). Use a smaller site for full detail.', opts.MaxPixels, f, px, px * f);
end
lat = linspace(oN - (oN - oS) / nLat / 2, oS + (oN - oS) / nLat / 2, nLat)';
lon = linspace(oW + (oE - oW) / nLon / 2, oE - (oE - oW) / nLon / 2, nLon);
[LO, LA] = meshgrid(lon, lat);
if isGeo
    cc = (LO - lonL(1)) / diff(lonL) * nc + 0.5;  rr = (latL(2) - LA) / diff(latL) * nr + 0.5;
    if R.ColumnsStartFrom == "south", rr = nr + 1 - rr; end
else
    [x, y] = projfwd(R.ProjectedCRS, LA, LO);
    cc = (x - xl(1)) / diff(xl) * nc + 0.5;  rr = (yl(2) - y) / diff(yl) * nr + 0.5;
    if R.ColumnsStartFrom == "south", rr = nr + 1 - rr; end
end
rgb = zeros(nLat, nLon, 3, 'uint8');
for b = 1:3, rgb(:, :, b) = uint8(interp2(double(A(:, :, b)), cc, rr, 'linear', 0)); end
img = struct('rgb', rgb, 'bbox', [oS oW oN oE], 'provider', 'file', 'attribution', opts.Attribution, 'licence', opts.Licence, ...
    'mPerPixel', px * max(1, f), 'available', true, 'fromCache', false, 'processed', true, ...
    'processing', struct('steps', "none: shown as given (16 bit values divided by 257); resampled bilinearly to latitude/longitude"), 'sourceFile', char(file));
if opts.Verbose, fprintf('sitetwin: image file %s: %d x %d pixels of %.2f m, covers the site box (%.0f %%); used as %d x %d.\n', file, nc, nr, px, 100 * cover, nLon, nLat); end
end

function c = cover0(rq, ext)
c = max(0, min(rq(3), ext(3)) - max(rq(1), ext(1))) * max(0, min(rq(4), ext(4)) - max(rq(2), ext(2)));
end

function m = metresPerUnit(crs)
if isprop(crs, 'LengthUnit') && ~isempty(crs.LengthUnit), m = unitsratio('meter', crs.LengthUnit); else, m = 1; end
end
