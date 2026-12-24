function t = terrain(region, opts)
%TERRAIN  Height grid from Copernicus DEM GLO-30 tiles for a bounding box plus margin.
%   t = sitetwin.terrain(b)                     b from sitetwin.boundary, or a vector [S W N E]
%   t = sitetwin.terrain(b, Margin=0.05, CacheDir="...")
%
%   Any number of 1x1 degree tiles is downloaded (once; cached) and joined into one grid.
%   N/S and E/W tile names are handled. Between 50 N and 50 S only, because beyond that the
%   tiles have fewer columns; the function stops with a message there.
%
%   Margin [deg] is the context kept around the box. It is never smaller than RoadMaxDistM metres
%   (default 3000), so that a distance-to-road layer has terrain cells up to that distance from the box.
%
%   Output: Z (single, rows north to south), lat (column, descending), lon (row, ascending),
%   bbox of the grid [S W N E], aoi (requested area), margin [dLat dLon], tiles (names),
%   nDownloaded, spacing_deg, cacheDir, attribution.
arguments
    region
    opts.Margin (1,1) double {mustBeNonnegative} = 0.05
    opts.RoadMaxDistM (1,1) double {mustBePositive} = 3000
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.BaseUrl (1,1) string = "https://copernicus-dem-30m.s3.amazonaws.com"
    opts.Timeout (1,1) double = 300
    opts.MaxAttempts (1,1) double = 3
    opts.RetryPause (1,1) double = 5
    opts.Verbose (1,1) logical = true
end
d = 1/3600;
bb = sitetwin.internal.toBBox(region);
[aoi, mLat, mLon] = sitetwin.internal.aoiFor(bb, opts.Margin, opts.RoadMaxDistM);
if aoi(1) < -50 || aoi(3) > 50
    error('sitetwin:terrain:highLatitude', ...
        ['The area (lat %.3f..%.3f including margin) goes beyond 50 degrees latitude. Copernicus GLO-30 tiles have fewer columns there ' ...
         '(the tile width changes), which this version does not handle.'], aoi(1), aoi(3));
end
if aoi(2) < -180 || aoi(4) > 180
    error('sitetwin:terrain:antimeridian', 'The area (lon %.3f..%.3f including margin) crosses the antimeridian, which is not supported.', aoi(2), aoi(4));
end
[latT, lonT] = sitetwin.internal.tilesFor(aoi);
if ~isfolder(opts.CacheDir), mkdir(opts.CacheDir); end

Z = [];  lat = [];  lonAll = [];  tiles = strings(0, 1);  nDown = 0;
for i = 1:numel(latT)
    Zrow = [];  lonRow = [];  latRow = [];
    for j = 1:numel(lonT)
        name = sitetwin.internal.tileName(latT(i), lonT(j));
        f = fullfile(opts.CacheDir, name + ".tif");
        url = opts.BaseUrl + "/" + name + "/" + name + ".tif";
        try
            [~, got] = sitetwin.internal.fetchFile(url, f, Timeout=opts.Timeout, MaxAttempts=opts.MaxAttempts, ...
                RetryPause=opts.RetryPause, Verbose=opts.Verbose);
        catch err
            if err.identifier == "sitetwin:download:notFound"
                error('sitetwin:terrain:noTile', ...
                    ['No terrain tile %s exists. Copernicus GLO-30 has no tile where the land is entirely sea, so this area ' ...
                     '(or part of it) is outside coverage: lat %.3f..%.3f, lon %.3f..%.3f.'], name, aoi(1), aoi(3), aoi(2), aoi(4));
            end
            rethrow(err);
        end
        nDown = nDown + got;
        tiles(end+1, 1) = name; %#ok<AGROW>
        [Zc, latc, lonc] = readTile(f, name, latT(i), lonT(j), aoi);
        if j == 1, latRow = latc; elseif ~isequal(latRow, latc)
            error('sitetwin:terrain:grid', 'Tile %s has different latitude rows than its neighbour in the same row.', name);
        end
        Zrow = [Zrow, Zc]; %#ok<AGROW>
        lonRow = [lonRow, lonc]; %#ok<AGROW>
    end
    if i == 1, lonAll = lonRow; elseif ~isequal(lonAll, lonRow)
        error('sitetwin:terrain:grid', 'Tile rows have different longitude columns.');
    end
    Z = [Z; Zrow]; %#ok<AGROW>
    lat = [lat; latRow]; %#ok<AGROW>
end
lon = lonAll;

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
t.cacheDir = opts.CacheDir;
t.attribution = sitetwin.internal.attribution("dem");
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
