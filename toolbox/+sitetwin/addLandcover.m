function site = addLandcover(site, opts)
%ADDLANDCOVER  Land cover of the site from ESA WorldCover (10 m, 11 classes, open data, CC BY 4.0).
%
%   Syntax:
%   site = sitetwin.addLandcover(site)                       downloads the 3 x 3 degree tile(s) (about 3 to 15 MB each, cached)
%   site = sitetwin.addLandcover(site, File="tile.tif")      a WorldCover GeoTIFF you already have (no download); a list of files is allowed
%
%   Description:
%   Source: ESA WorldCover 2021 v200, https://esa-worldcover.org, DOI 10.5281/zenodo.7254221. Licence CC BY 4.0 (checked on the
%   Zenodo record of the dataset); the credit "(c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data
%   (2021) processed by ESA WorldCover consortium" is added to site.attribution and printed on figures and in the viewer.
%   Tiles: s3://esa-worldcover/v200/2021/map/ESA_WorldCover_10m_2021_v200_<N|S><lat>_<E|W><lon>_Map.tif (public, no key).
%
%   Output site.landcover: codes (uint8, the 10 m raster cut to the terrain box), lat, lon (vectors of the pixel centres),
%   classes (table: code, name, colour, area_km2_in_grid, percent_in_grid, percent_in_boundary), source, year, version,
%   attribution, note. And the layer site.layers.landcover_class on the terrain grid (the class of the 10 m pixel that is
%   nearest to the middle of each terrain cell; unit "class code"; origin "derived"). The layer is a code, not a quantity: do
%   not interpolate it.
%
%   LIMITS: WorldCover is a classification made by a model from Sentinel-1 and Sentinel-2 images of 2021; its global
%   overall accuracy is about 77 %% (about 74 %% for the 2020 version, see the product validation report) and it is less
%   accurate for bare/sparse ground, shrubland and in arid regions. "Built-up" means the class of the map, not a
%   building survey. The 10 m pixels are not aligned with the 30 m DEM cells.
%
%   Inputs:
%     site  site structure.
%     File  text or list of texts, default: none: WorldCover GeoTIFF files that you already have (then nothing is downloaded).
%     CacheDir [text], Verbose [true]: as for the other download functions.
%
%   Outputs:
%     site  the site with site.landcover (codes of 10 m pixels, lat, lon, classes table with areas in km2 and percent, source, year, version, attribution) and the layer landcover_class.
%
%   Example:
%       site = sitetwin.addLandcover(site);   % needs: internet
%       disp(site.landcover.classes(:, ["name" "percent_in_boundary"]))
%
%   Limits:
%     A classification made by a model (overall accuracy about 77 %); weaker for bare ground, shrubland and arid regions. "Built-up" is a map class, not a building survey. The layer is a class code: do not interpolate it.
%
%   See also: sitetwin.addStreams, sitetwin.view3d, sitetwin.layers
arguments
    site (1,1) struct
    opts.File (1,:) string = string.empty
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.Verbose (1,1) logical = true
end
t = site.terrain;
lat = double(t.lat(:));  lon = double(t.lon(:)');
bb = [min(lat) min(lon) max(lat) max(lon)];
files = opts.File;
if isempty(files)
    tiles = sitetwin.internal.worldcoverTiles(bb);
    files = strings(1, numel(tiles));
    for k = 1:numel(tiles)
        url = "https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/ESA_WorldCover_10m_2021_v200_" + tiles(k) + "_Map.tif";
        dest = fullfile(opts.CacheDir, "ESA_WorldCover_10m_2021_v200_" + tiles(k) + "_Map.tif");
        if ~isfolder(opts.CacheDir), mkdir(opts.CacheDir); end
        files(k) = sitetwin.internal.fetchFile(url, dest, Verbose=opts.Verbose);
    end
end
dpx = 1 / 12000;                                           % WorldCover pixel: 3 arc-seconds / 3 = 0.000083333 deg
codes = [];  clat = [];  clon = [];
for k = 1:numel(files)
    f = files(k);
    if ~isfile(f), error('sitetwin:addLandcover:file', 'File not found: %s', f); end
    [A, la, lo] = readWindow(f, bb);
    if isempty(A), continue, end
    if isempty(codes)
        codes = A;  clat = la;  clon = lo;
    else
        [codes, clat, clon] = paste(codes, clat, clon, A, la, lo);
    end
end
if isempty(codes)
    error('sitetwin:addLandcover:coverage', 'The land-cover file(s) do not cover the terrain box %.4f..%.4f N, %.4f..%.4f E.', bb(1), bb(3), bb(2), bb(4));
end
% the terrain box must be covered
if min(clat) - dpx > bb(1) || max(clat) + dpx < bb(3) || min(clon) - dpx > bb(2) || max(clon) + dpx < bb(4)
    warning('sitetwin:addLandcover:partial', 'The land-cover files cover only part of the terrain box; the rest is class 0 (no data).');
end
% classes
names = ["Tree cover" "Shrubland" "Grassland" "Cropland" "Built-up" "Bare / sparse vegetation" "Snow and ice" ...
         "Permanent water bodies" "Herbaceous wetland" "Mangroves" "Moss and lichen"];
cc = [10 20 30 40 50 60 70 80 90 95 100];
col = [0 100 0; 255 187 34; 255 255 76; 240 150 255; 250 0 0; 180 180 180; 240 240 240; 0 100 200; 0 150 160; 0 207 117; 250 230 160] / 255;
% layer on the terrain grid: nearest 10 m pixel
[~, ri] = min(abs(clat(:) - lat(:)'), [], 1);              % pixel row for every terrain row
[~, ci] = min(abs(clon(:) - lon(:)'), [], 1);
V = double(codes(ri, ci));
% areas inside the grid, from the 10 m pixels: pixel area at its latitude
ky = 111195;  kx = ky * cosd(mean(lat));
pixKm2 = (dpx * ky) * (dpx * kx) / 1e6;
inGrid = clat >= min(lat) & clat <= max(lat);
inGridC = clon >= min(lon) & clon <= max(lon);
sub = codes(inGrid, inGridC);
ring = site.boundary.ring;
[LOc, LAc] = meshgrid(clon(inGridC), clat(inGrid));
inB = inpolygon(LOc, LAc, ring(:, 2), ring(:, 1));
n = zeros(numel(cc), 1);  nb = n;
for k = 1:numel(cc)
    m = sub == cc(k);
    n(k) = nnz(m);  nb(k) = nnz(m & inB);
end
classes = table(cc', names', col, n * pixKm2, 100 * n / max(sum(n), 1), 100 * nb / max(sum(nb), 1), ...
    'VariableNames', {'code', 'name', 'colour', 'area_km2_in_grid', 'percent_in_grid', 'percent_in_boundary'});
unknown = nnz(~ismember(sub(:), [cc 0]));
S.codes = codes;  S.lat = clat(:);  S.lon = clon(:)';
S.classes = classes;
S.source = "ESA WorldCover 10 m 2021 v200";
S.year = 2021;  S.version = "v200";
S.files = files;
S.attribution = sitetwin.internal.attribution("worldcover");
S.note = "Land cover: ESA WorldCover 2021 (10 m classification by a model, not a survey; overall accuracy about 77 %).";
S.unknownCodes = unknown;
site.landcover = S;
site.layers.landcover_class = struct('name', "landcover_class", 'unit', "class code", 'values', V, 'origin', "derived", ...
    'description', "ESA WorldCover 2021 class code (10 = tree cover, 20 shrubland, 30 grassland, 40 cropland, 50 built-up, 60 bare/sparse, 70 snow/ice, 80 water, 90 wetland, 95 mangroves, 100 moss/lichen) of the 10 m pixel nearest to the middle of each terrain cell. A code: do not average or interpolate.");
a = string(site.attribution(:));
site.attribution = [a(a ~= S.attribution); S.attribution];
if opts.Verbose
    fprintf('sitetwin.addLandcover: %dx%d pixels of 10 m, %d classes present, %d unknown codes\n', size(codes, 1), size(codes, 2), nnz(n > 0), unknown);
end
site = sitetwin.internal.recordStep(site, "addLandcover", opts);
end

function [A, la, lo] = readWindow(f, bb)
% read only the pixels inside the box bb = [S W N E] from a geographic GeoTIFF (north-up)
info = georasterinfo(f);
R = info.RasterReference;
if ~isa(R, 'map.rasterref.GeographicCellsReference')
    error('sitetwin:addLandcover:crs', 'The file %s is not on a geographic (lat/lon) grid.', f);
end
if string(R.ColumnsStartFrom) ~= "north" || string(R.RowsStartFrom) ~= "west"
    error('sitetwin:addLandcover:orientation', 'The file %s is not stored north-up (row 1 = north, column 1 = west).', f);
end
pad = 2;
[rN, cW] = geographicToDiscrete(R, min(bb(3) + 1e-4, R.LatitudeLimits(2) - 1e-9), max(bb(2) - 1e-4, R.LongitudeLimits(1) + 1e-9));
[rS, cE] = geographicToDiscrete(R, max(bb(1) - 1e-4, R.LatitudeLimits(1) + 1e-9), min(bb(4) + 1e-4, R.LongitudeLimits(2) - 1e-9));
if bb(3) < R.LatitudeLimits(1) || bb(1) > R.LatitudeLimits(2) || bb(4) < R.LongitudeLimits(1) || bb(2) > R.LongitudeLimits(2)
    A = [];  la = [];  lo = [];  return
end
r0 = max(1, min(rN, rS) - pad);  r1 = min(R.RasterSize(1), max(rN, rS) + pad);
c0 = max(1, min(cW, cE) - pad);  c1 = min(R.RasterSize(2), max(cW, cE) + pad);
A = imread(f, 'PixelRegion', {[r0 r1], [c0 c1]});
A = uint8(A);
la = (R.LatitudeLimits(2) - ((r0:r1)' - 0.5) * R.CellExtentInLatitude);
lo = (R.LongitudeLimits(1) + ((c0:c1) - 0.5) * R.CellExtentInLongitude);
end

function [C, la, lo] = paste(C, la, lo, A, la2, lo2)
% put two windows on one grid (same pixel size); the second overwrites where both have data and the first is 0
dla = abs(la(2) - la(1));  dlo = abs(lo(2) - lo(1));
la3 = (max([la; la2]):-dla:min([la; la2]))';  lo3 = min([lo lo2]):dlo:max([lo lo2]);
C3 = zeros(numel(la3), numel(lo3), 'uint8');
put = @(X, lx, ox) deal(round((max(la3) - lx(1)) / dla) + 1, round((ox(1) - min(lo3)) / dlo) + 1);
[r, c] = put(C, la, lo);  C3(r:r + size(C, 1) - 1, c:c + size(C, 2) - 1) = C;
[r, c] = put(A, la2, lo2);
blk = C3(r:r + size(A, 1) - 1, c:c + size(A, 2) - 1);
blk(blk == 0) = A(blk == 0);
C3(r:r + size(A, 1) - 1, c:c + size(A, 2) - 1) = blk;
C = C3;  la = la3;  lo = lo3;
end
