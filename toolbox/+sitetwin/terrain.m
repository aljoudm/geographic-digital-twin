function t = terrain(region, opts)
%TERRAIN  Height grid from Copernicus DEM GLO-30 tiles for a bounding box plus margin.
%
%   Syntax:
%   t = sitetwin.terrain(b)                     b from sitetwin.boundary, or a vector [S W N E]
%   t = sitetwin.terrain(b, MarginDeg=0.05, CacheDir="...")
%
%   Description:
%   Any number of 1x1 degree tiles is downloaded (once; cached) and joined into one grid.
%   N/S and E/W tile names are handled. Above 50 degrees north or south the tiles have fewer columns (1.5 to 10 arc-seconds
%   between samples east-west, 1 arc-second north-south). They are resampled linearly along each row onto the same 1 arc-second grid that the
%   rest of the toolbox uses; this does not add detail, and t.native_dlon_deg keeps the real east-west spacing of each row. Supported: 86 degrees
%   south to 86 degrees north; beyond that the function stops with sitetwin:terrain:highLatitude.
%
%   TerrainFile="finer.tif" uses your own finer height grid (GeoTIFF, geographic coordinates, north up, no
%   no-data cells inside the area) instead of the download. 30 m is the limit of the free global data; a local
%   survey or lidar grid can be much finer. Give its attribution with TerrainAttribution. Very fine grids are big:
%   17 km x 17 km at 1 m is 290 million cells.
%
%   Sea: Copernicus GLO-30 has no tile where a 1 x 1 degree square is entirely sea. A missing tile is not always sea, though: a few land tiles are not
%   released in GLO-30 Public. The toolbox therefore checks the official tile lists of the public Copernicus DEM copy (GLO-30 and the worldwide GLO-90): a tile
%   missing in both is sea. Such a tile is filled with 0 m (sea level), with a warning (sitetwin:terrain:seaFilled), and the filled cells are marked in
%   t.filled and in the layer sea_filled of sitetwin.layers. A tile that is land, or that cannot be shown to be sea (the lists cannot be read), is never filled: the
%   function stops with sitetwin:terrain:noTile. If the whole area is sea the function stops with sitetwin:terrain:allSea unless you give AllowOpenSea=true;
%   the result is then a flat model at 0 m with no measured value in it. Tides and waves are not modelled.
%
%   MarginDeg [deg] is the context kept around the box. It is never smaller than RoadSearchM metres
%   (default 3000), so that a distance-to-road layer has terrain cells up to that distance from the box.
%
%   Output: Z (single, rows north to south), lat (column, descending), lon (row, ascending),
%   bbox of the grid [S W N E], aoi (requested area), margin [dLat dLon], tiles (names),
%   nDownloaded, spacing_deg, native_dlon_deg, cacheDir, attribution;
%   only if tiles were filled with sea: filled (logical, same size as Z) and filled_tiles (names).
%
%   Inputs:
%     region  boundary structure or [S W N E] in degrees.
%     MarginDeg  degrees, default 0.05.
%     RoadSearchM  metres, default 3000: the margin is at least this wide.
%     CacheDir, BaseUrl, Timeout, Verbose: download settings.
%     AllowOpenSea  logical, default false: accept an area that is entirely sea (flat 0 m, nothing measured).
%     TerrainFile  text, default "": your own height grid (GeoTIFF, geographic coordinates, north up).
%     TerrainAttribution  text: credit of your own file.
%
%   Outputs:
%     t  structure: Z (single, metres, rows north to south), lat (column, descending), lon (row, ascending), bbox [S W N E], aoi, margin, tiles, nDownloaded, spacing_deg, native_dlon_deg, cacheDir, attribution.
%
%   Example:
%       b = sitetwin.boundary(Center=[24.94 45.99], Radius=3000);
%       t = sitetwin.terrain(b);   % needs: internet
%       surf(t.lon, t.lat, double(t.Z), EdgeColor="none")
%
%   Limits:
%     Copernicus DEM GLO-30 is a surface model with 30 m cells and is used from 86 degrees south to 86 degrees north. Above 50 degrees the east-west spacing of the source is 1.5 to 10 arc-seconds: the grid is interpolated, so it is smoother than 30 m cells suggest and has no more detail. Your own file must cover the area.
%
%   See also: sitetwin.boundary, sitetwin.layers, sitetwin.build
arguments
    region
    opts.MarginDeg (1,1) double {mustBeNonnegative} = 0.05
    opts.RoadSearchM (1,1) double {mustBePositive} = 3000
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.BaseUrl (1,1) string = "https://copernicus-dem-30m.s3.amazonaws.com"
    opts.Timeout (1,1) double = 300
    opts.MaxAttempts (1,1) double = 3
    opts.RetryPause (1,1) double = 5
    opts.Verbose (1,1) logical = true
    opts.AllowOpenSea (1,1) logical = false
    opts.TerrainFile (1,1) string = ""
    opts.TerrainAttribution (1,1) string = "Terrain: local file supplied by the user (add its own attribution)"
end
d = 1/3600;
bb = sitetwin.internal.toBBox(region);
[aoi, mLat, mLon] = sitetwin.internal.aoiFor(bb, opts.MarginDeg, opts.RoadSearchM);
if opts.TerrainFile ~= ""
    t = fromFile(opts.TerrainFile, aoi, mLat, mLon, opts.TerrainAttribution);
    return
end
if aoi(1) < -86 || aoi(3) > 86
    error('sitetwin:terrain:highLatitude', ...
        ['The area (lat %.3f..%.3f including margin) goes beyond 86 degrees latitude. The terrain is supported from 86 degrees south to 86 degrees north ' ...
         '(tiles above 50 degrees have fewer columns and are resampled; the range was tested with real tiles up to that latitude).'], aoi(1), aoi(3));
end
if aoi(2) < -180 || aoi(4) > 180
    error('sitetwin:terrain:antimeridian', 'The area (lon %.3f..%.3f including margin) crosses the antimeridian, which is not supported.', aoi(2), aoi(4));
end
[latT, lonT] = sitetwin.internal.tilesFor(aoi);
if ~isfolder(opts.CacheDir), mkdir(opts.CacheDir); end
if opts.Verbose
    fprintf('sitetwin.terrain: %d terrain tile(s) needed (about 25 MB each; tiles that are in %s are not downloaded again).\n', numel(latT) * numel(lonT), opts.CacheDir);
end

Z = [];  lat = [];  lonAll = [];  tiles = strings(0, 1);  nDown = 0;  nativeStep = [];  seaNames = strings(0, 1);  F = logical([]);
for i = 1:numel(latT)
    Zrow = [];  lonRow = [];  latRow = [];  Frow = false(0, 0);
    nCol = sitetwin.internal.tileColumns(latT(i));
    lonSrc = lonT;
    if nCol ~= 3600
        % samples to the east of the last tile edge may be needed to interpolate the last columns: the first column of the next tile
        lonSrc = [lonT, lonT(end) + 1];
        lonTarget = sitetwin.internal.targetLon(lonT, aoi);
        if max(lonTarget) <= lonT(end) + 1 - 1 / nCol + 1e-12, lonSrc = lonT; end
    end
    Zsrc = [];  lonPost = [];  Fsrc = [];
    for j = 1:numel(lonSrc)
        name = sitetwin.internal.tileName(latT(i), lonSrc(j));
        f = fullfile(opts.CacheDir, name + ".tif");
        url = opts.BaseUrl + "/" + name + "/" + name + ".tif";
        isSea = false;  got = false;
        if ~(isfile(f) && dir(f).bytes > 0)
            % a fresh cached list that does not contain the tile says "missing" without a request
            known = sitetwin.internal.tileListed(name, opts.CacheDir);
            try
                if known == "missing", error('sitetwin:fetchFile:notFound', 'not in the tile list'); end
                [~, got] = sitetwin.internal.fetchFile(url, f, Timeout=opts.Timeout, MaxAttempts=opts.MaxAttempts, ...
                    RetryPause=opts.RetryPause, Verbose=opts.Verbose);
            catch err
                if err.identifier ~= "sitetwin:fetchFile:notFound", rethrow(err); end
                kind = sitetwin.internal.missingTileKind(name, opts.CacheDir, opts.BaseUrl);
                if kind == "sea"
                    isSea = true;
                else
                    if kind == "unreleased"
                        why = 'The tile is land that Copernicus GLO-30 Public does not release (it exists in the worldwide GLO-90 data), so it cannot be filled; use TerrainFile with your own height grid.';
                    else
                        why = 'It could not be shown that the tile is sea (the official tile lists could not be read), so it is not filled with 0 m.';
                    end
                    error('sitetwin:terrain:noTile', 'No terrain tile %s is available (lat %.3f..%.3f, lon %.3f..%.3f). %s', name, aoi(1), aoi(3), aoi(2), aoi(4), why);
                end
            end
        end
        nDown = nDown + got;
        if isSea
            seaNames(end+1, 1) = name; %#ok<AGROW>
        else
            tiles(end+1, 1) = name; %#ok<AGROW>
        end
        if nCol == 3600
            if isSea, [Zc, latc, lonc] = seaTile(latT(i), lonSrc(j), 3600, aoi, true);
            else, [Zc, latc, lonc] = readTile(f, name, latT(i), lonSrc(j), aoi); end
            Fc = repmat(isSea, size(Zc));
            if j == 1, latRow = latc; elseif ~isequal(latRow, latc)
                error('sitetwin:terrain:grid', 'Tile %s has different latitude rows than its neighbour in the same row.', name);
            end
            Zrow = [Zrow, Zc]; %#ok<AGROW>
            Frow = [Frow, Fc]; %#ok<AGROW>
            lonRow = [lonRow, lonc]; %#ok<AGROW>
        else
            if isSea, [Zc, latc, lonc] = seaTile(latT(i), lonSrc(j), nCol, aoi, false);
            else, [Zc, latc, lonc] = readTileNarrow(f, name, latT(i), lonSrc(j), nCol, aoi); end
            Fc = repmat(double(isSea), size(Zc));
            if j == 1, latRow = latc; elseif ~isequal(latRow, latc)
                error('sitetwin:terrain:grid', 'Tile %s has different latitude rows than its neighbour in the same row.', name);
            end
            Zsrc = [Zsrc, Zc]; %#ok<AGROW>
            Fsrc = [Fsrc, Fc]; %#ok<AGROW>
            lonPost = [lonPost, lonc]; %#ok<AGROW>
        end
    end
    if nCol ~= 3600
        % resample along the rows onto the 1 arc-second longitude grid (linear: exact for a tilted plane, no overshoot at cliffs)
        lonRow = sitetwin.internal.targetLon(lonT, aoi);
        Zrow = interp1(lonPost(:), Zsrc.', lonRow(:), 'linear').';
        if any(isnan(Zrow(:))), error('sitetwin:terrain:grid', 'Resampling left cells without a value (tile selection error).'); end
        Frow = interp1(lonPost(:), Fsrc.', lonRow(:), 'linear').' > 0;      % a cell touching a filled sample counts as filled
    end
    if i == 1, lonAll = lonRow; elseif max(abs(lonAll - lonRow)) > 1e-9 || numel(lonAll) ~= numel(lonRow)
        error('sitetwin:terrain:grid', 'Tile rows have different longitude columns.');
    end
    Z = [Z; Zrow]; %#ok<AGROW>
    F = [F; logical(Frow)]; %#ok<AGROW>
    lat = [lat; latRow]; %#ok<AGROW>
    nativeStep = [nativeStep; repmat(1 / nCol, numel(latRow), 1)]; %#ok<AGROW>
end
lon = lonAll;
if ~isempty(seaNames)
    if isempty(tiles) && ~opts.AllowOpenSea
        error('sitetwin:terrain:allSea', ['The whole area is sea: Copernicus GLO-30 has no tile for it (checked against the official tile lists: %s). ' ...
            'Nothing is measured there. To get a flat model at sea level (0 m) on purpose, give AllowOpenSea=true; add the sea floor afterwards with sitetwin.addBathymetry.'], strjoin(seaNames', ', '));
    end
    if ~isempty(tiles)
        warning('sitetwin:terrain:seaFilled', ['%d tile(s) of the area do not exist in Copernicus GLO-30 because they are entirely sea (checked against the official tile lists): %s. ' ...
            'Their cells are set to 0 m (sea level), not measured; they are marked in terrain.filled and in the layer sea_filled.'], numel(seaNames), strjoin(seaNames', ', '));
    end
end

% the mosaic must be one regular grid: no duplicated rows/columns, none missing
if numel(lat) > 1 && any(abs(diff(lat) + d) > 1e-7)
    error('sitetwin:terrain:grid', 'Latitude grid is not regular after joining tiles (duplicate or missing rows). Worst step error %.3g deg.', max(abs(diff(lat) + d)));
end
if numel(lon) > 1 && any(abs(diff(lon) - d) > 1e-7)
    error('sitetwin:terrain:grid', 'Longitude grid is not regular after joining tiles (duplicate or missing columns). Worst step error %.3g deg.', max(abs(diff(lon) - d)));
end
if lat(1) < aoi(3) - 1.5*d || lat(end) > aoi(1) + 1.5*d || lon(1) > aoi(2) + 1.5*d || lon(end) < aoi(4) - 1.5*d
    error('sitetwin:terrain:grid', 'Tiles do not cover the requested area: grid lat %.5f..%.5f lon %.5f..%.5f, requested %s.', ...
        lat(end), lat(1), lon(1), lon(end), mat2str(aoi, 7));
end

t.Z = single(Z);
t.lat = lat;
t.lon = lon;
t.bbox = [lat(end) lon(1) lat(1) lon(end)];
t.aoi = aoi;
t.margin = [mLat mLon];
t.tiles = tiles;
t.nDownloaded = nDown;
t.spacing_deg = d;
if ~isempty(seaNames)
    t.filled = F;                  % true where the height is not measured but set to 0 m (sea): the tile is entirely sea
    t.filled_tiles = seaNames;
end
t.native_dlon_deg = nativeStep;     % east-west spacing of the downloaded samples, one value per grid row; larger than spacing_deg above 50 degrees, where the grid is resampled
t.cacheDir = opts.CacheDir;
t.attribution = sitetwin.internal.attribution("dem");
end

function t = fromFile(file, aoi, mLat, mLon, att)
% A finer local terrain file (GeoTIFF in a geographic coordinate system, north up), cropped to the area.
if ~isfile(file), error('sitetwin:terrain:fileMissing', 'Terrain file not found: %s', file); end
[A, R] = readgeoraster(file, 'OutputType', 'single');
if ~isa(R, 'map.rasterref.GeographicCellsReference') && ~isa(R, 'map.rasterref.GeographicPostingsReference')
    error('sitetwin:terrain:fileCrs', 'The terrain file must be in a geographic coordinate system (latitude and longitude), for example EPSG:4326. Reproject it first.');
end
if R.ColumnsStartFrom ~= "north" || R.RowsStartFrom ~= "west"       % MATLAB's names: first row at the north, first column at the west
    error('sitetwin:terrain:fileOrientation', 'The terrain file must start at the north-west corner (north-up image).');
end
A = A(:, :, 1);
bad = ~isfinite(A) | A <= -1e4;                  % NaN and the usual no-data values (-32768, -9999)
A(bad) = NaN;
[nr, nc] = size(A);
if R.RasterInterpretation == "cells"
    dlat = diff(R.LatitudeLimits) / nr;  dlon = diff(R.LongitudeLimits) / nc;
    lat = (R.LatitudeLimits(2) - ((1:nr)' - 0.5) * dlat);  lon = R.LongitudeLimits(1) + ((1:nc) - 0.5) * dlon;
else
    dlat = diff(R.LatitudeLimits) / (nr - 1);  dlon = diff(R.LongitudeLimits) / (nc - 1);
    lat = linspace(R.LatitudeLimits(2), R.LatitudeLimits(1), nr)';  lon = linspace(R.LongitudeLimits(1), R.LongitudeLimits(2), nc);
end
ri = lat >= aoi(1) & lat <= aoi(3);  ci = lon >= aoi(2) & lon <= aoi(4);
if nnz(ri) < 3 || nnz(ci) < 3 || lat(find(ri, 1)) < aoi(3) - 2 * dlat || lat(find(ri, 1, 'last')) > aoi(1) + 2 * dlat ...
        || lon(find(ci, 1)) > aoi(2) + 2 * dlon || lon(find(ci, 1, 'last')) < aoi(4) - 2 * dlon
    error('sitetwin:terrain:fileCoverage', 'The terrain file does not cover the requested area (lat %.5f..%.5f, lon %.5f..%.5f including margin).', aoi(1), aoi(3), aoi(2), aoi(4));
end
Z = A(ri, ci);  lat = lat(ri);  lon = lon(ci);
if any(isnan(Z(:)))
    error('sitetwin:terrain:fileNoData', 'The terrain file has %d no-data cells inside the area. Fill them first, because heights cannot be invented.', nnz(isnan(Z)));
end
[~, nm, ex] = fileparts(file);
t.Z = single(Z);  t.lat = lat;  t.lon = lon;
t.bbox = [lat(end) lon(1) lat(1) lon(end)];
t.aoi = aoi;  t.margin = [mLat mLon];
t.tiles = string(nm + ex);  t.nDownloaded = 0;
t.spacing_deg = [dlat dlon];
t.native_dlon_deg = repmat(dlon, numel(lat), 1);
t.cacheDir = "";
t.attribution = att;
end

function [Zc, latc, lonc] = readTile(f, name, latT, lonT, aoi)
d = 1/3600;
try
    [A, R] = readgeoraster(f, 'OutputType', 'double');
catch err
    delete(f);
    error('sitetwin:terrain:badTile', 'Tile file %s could not be read (%s). It was deleted; run again to download it anew.', name, err.message);
end
% the grid logic below assumes a 3600x3600 posting grid whose limits are the sample positions
ok = isequal(size(A), [3600 3600]) && R.RasterInterpretation == "postings" ...
    && all(abs(R.LatitudeLimits - [latT + d, latT + 1]) < 1e-6) && all(abs(R.LongitudeLimits - [lonT, lonT + 1 - d]) < 1e-6);
if ~ok
    error('sitetwin:terrain:badTile', ['Tile %s has an unexpected geometry (size %s, %s, lat limits %s, lon limits %s). ' ...
        'Expected 3600x3600 postings with lat [%.6f %.6f], lon [%.6f %.6f].'], name, mat2str(size(A)), string(R.RasterInterpretation), ...
        mat2str(R.LatitudeLimits, 8), mat2str(R.LongitudeLimits, 8), latT + d, latT + 1, lonT, lonT + 1 - d);
end
lat = linspace(R.LatitudeLimits(2), R.LatitudeLimits(1), size(A, 1))';
lon = linspace(R.LongitudeLimits(1), R.LongitudeLimits(2), size(A, 2));
ri = lat >= aoi(1) & lat <= aoi(3);
ci = lon >= aoi(2) & lon <= aoi(4);
if ~any(ri) || ~any(ci)
    error('sitetwin:terrain:grid', 'Tile %s has no samples inside the requested area (tile selection error).', name);
end
Zc = A(ri, ci);  latc = lat(ri);  lonc = lon(ci);
end

function [Zc, latc, lonc] = readTileNarrow(f, name, latT, lonT, nCol, aoi)
% A tile above 50 degrees: 3600 rows of 1 arc-second, nCol columns of 3600/nCol arc-seconds. Returns the rows inside aoi and the columns that
% bracket aoi (the interpolation needs one sample on each side).
d = 1/3600;  st = 1 / nCol;
try
    [A, R] = readgeoraster(f, 'OutputType', 'double');
catch err
    delete(f);
    error('sitetwin:terrain:badTile', 'Tile file %s could not be read (%s). It was deleted; run again to download it anew.', name, err.message);
end
ok = isequal(size(A), [3600 nCol]) && R.RasterInterpretation == "postings" ...
    && all(abs(R.LatitudeLimits - sort([latT + d, latT + 1])) < 1e-6) && all(abs(R.LongitudeLimits - [lonT, lonT + 1 - st]) < 1e-6);
if ~ok
    error('sitetwin:terrain:badTile', ['Tile %s has an unexpected geometry (size %s, %s, lat limits %s, lon limits %s). ' ...
        'Expected 3600x%d postings with lat [%.6f %.6f], lon [%.6f %.6f].'], name, mat2str(size(A)), string(R.RasterInterpretation), ...
        mat2str(R.LatitudeLimits, 8), mat2str(R.LongitudeLimits, 8), nCol, latT + d, latT + 1, lonT, lonT + 1 - st);
end
lat = linspace(latT + 1, latT + d, 3600)';
lon = lonT + (0:nCol-1) * st;
ri = lat >= aoi(1) & lat <= aoi(3);
ci = lon >= aoi(2) - st & lon <= aoi(4) + st;
if ~any(ri)
    error('sitetwin:terrain:grid', 'Tile %s has no samples inside the requested area (tile selection error).', name);
end
Zc = A(ri, ci);  latc = lat(ri);  lonc = lon(ci);
end

function [Zc, latc, lonc] = seaTile(latT, lonT, nCol, aoi, legacy)
% A tile that is entirely sea: zeros on the sample positions of a real tile, cut like readTile (legacy 3600 columns) or readTileNarrow.
d = 1/3600;  st = 1 / nCol;
lat = linspace(latT + 1, latT + d, 3600)';
if legacy
    lon = linspace(lonT, lonT + 1 - d, 3600);
    ci = lon >= aoi(2) & lon <= aoi(4);
else
    lon = lonT + (0:nCol-1) * st;
    ci = lon >= aoi(2) - st & lon <= aoi(4) + st;
end
ri = lat >= aoi(1) & lat <= aoi(3);
if ~any(ri) || ~any(ci)
    error('sitetwin:terrain:grid', 'Tile %s has no samples inside the requested area (tile selection error).', sitetwin.internal.tileName(latT, lonT));
end
Zc = zeros(nnz(ri), nnz(ci));  latc = lat(ri);  lonc = lon(ci);
end
