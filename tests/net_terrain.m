function rows = net_terrain(opts)
%NET_TERRAIN  Download tests for sitetwin.terrain. Needs internet; downloads several 30-40 MB tiles.
%   Uses its own cache folder (emptied at the start, so the first download really starts from nothing).
%   KeepCache=true skips the emptying (only for quick re-runs while developing; the
%   "empty cache downloads" check then fails on purpose).
arguments
    opts.KeepCache (1,1) logical = false
end
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));
cache = fullfile(tempdir, 'sitetwin_cache_test');
if isfolder(cache) && ~opts.KeepCache, rmdir(cache, 's'); end
src = getenv('SITETWIN_SOURCES');
d = 1/3600;

%% 1. Sudair: empty cache -> one tile; second run -> from cache; crop equals the stored crop
b = sitetwin.boundary(Boundary=fullfile(root, 'studies', 'sites', 'sudair.csv'));
tic;  t1 = sitetwin.terrain(b, CacheDir=cache);  s1 = toc;
rows(end+1) = mkrow('terrain: empty cache downloads the tile', '1 tile, 1 downloaded', sprintf('%d tile (%s), %d downloaded, %.0f s', numel(t1.tiles), t1.tiles(1), t1.nDownloaded, s1), ...
    numel(t1.tiles) == 1 && t1.nDownloaded == 1);
tic;  t2 = sitetwin.terrain(b, CacheDir=cache);  s2 = toc;
rows(end+1) = mkrow('terrain: second run uses the cache', '0 downloaded, same grid', sprintf('%d downloaded, %.1f s, identical=%d', t2.nDownloaded, s2, isequal(t1.Z, t2.Z)), t2.nDownloaded == 0 && isequal(t1.Z, t2.Z));
if isempty(src)
    rows(end+1) = mkrow('terrain: Sudair crop equals stored dem_aoi.mat', 'identical Z, lat, lon', 'SITETWIN_SOURCES not set', false, true);
else
    S = load(fullfile(src, 'sasg26', 'data', 'dem', 'dem_aoi.mat'));
    sameSize = isequal(size(t1.Z), size(S.Z));
    if sameSize, mx = max(abs(double(t1.Z(:)) - double(S.Z(:)))); else, mx = NaN; end
    same = sameSize && isequal(t1.Z, S.Z) && isequal(t1.lat, S.lat) && isequal(t1.lon, S.lon);
    rows(end+1) = mkrow('terrain: Sudair crop equals stored dem_aoi.mat', 'identical Z, lat, lon', ...
        sprintf('new %dx%d %s, stored %dx%d %s; max|dZ|=%.3g m; lat equal=%d lon equal=%d', size(t1.Z), class(t1.Z), size(S.Z), class(S.Z), mx, isequal(t1.lat, S.lat), isequal(t1.lon, S.lon)), same);
end
rows(end+1) = mkrow('terrain: Sudair heights are realistic', 'about 687..771 m (stored note)', sprintf('%.0f..%.0f m', min(t1.Z(:)), max(t1.Z(:))), min(t1.Z(:)) > 600 && max(t1.Z(:)) < 850);

%% 2. A small box around 26.00 N, 46.00 E: four tiles, one continuous grid
reg = [25.9803 45.9803 26.0203 46.0203];
tic;  t4 = sitetwin.terrain(reg, CacheDir=cache);  s4 = toc;
rows(end+1) = mkrow('terrain: box at 26N 46E touches four tiles', '4 tiles', sprintf('%d tiles, %d downloaded (%.0f s; N25E045 was cached)', numel(t4.tiles), t4.nDownloaded, s4), numel(t4.tiles) == 4);
kLat = [ceil(t4.aoi(1)*3600 - 1e-6), floor(t4.aoi(3)*3600 + 1e-6)];     % samples sit on whole multiples of 1/3600 degree
kLon = [ceil(t4.aoi(2)*3600 - 1e-6), floor(t4.aoi(4)*3600 + 1e-6)];
nR = diff(kLat) + 1;  nC = diff(kLon) + 1;
rows(end+1) = mkrow('terrain: 4-tile grid has no missing/extra rows or columns', sprintf('%d x %d (counted from the 1/3600 deg grid)', nR, nC), sprintf('%d x %d', size(t4.Z)), isequal(size(t4.Z), [nR nC]));
rows(end+1) = mkrow('terrain: lat step is constant (no duplicate rows)', 'all steps = -1/3600 deg +-1e-9', sprintf('worst error %.2g deg', max(abs(diff(t4.lat) + d))), all(abs(diff(t4.lat) + d) < 1e-9));
rows(end+1) = mkrow('terrain: lon step is constant (no duplicate columns)', 'all steps = +1/3600 deg +-1e-9', sprintf('worst error %.2g deg', max(abs(diff(t4.lon) - d))), all(abs(diff(t4.lon) - d) < 1e-9));
rows(end+1) = mkrow('terrain: no NaN in the 4-tile grid', '0 NaN', sprintf('%d NaN, %.0f..%.0f m', nnz(isnan(t4.Z)), min(t4.Z(:)), max(t4.Z(:))), ~any(isnan(t4.Z(:))));
% independent check: read each tile directly and compare at samples on both sides of both seams
% (tile row 1 = top = lat latT+1; tile column 1 = lon lonT; all points lie inside the test box)
pts = {25,45,1,3500; 26,45,3600,3500; 25,46,1,1; 26,46,3600,1; 26,45,3600,3600; 25,45,2,3600; 25,46,2,2; 26,45,3599,3599; 26,46,3599,2; 25,46,3,3};
nbad = 0;  worst = 0;
for k = 1:size(pts, 1)
    [lt, ln, r, c] = deal(pts{k,:});
    v = tileSample(cache, lt, ln, r, c);
    la = lt + 1 - (r - 1) * d;  lo = ln + (c - 1) * d;
    [dl, i] = min(abs(t4.lat - la));  [dn, j] = min(abs(t4.lon - lo));
    if dl > 1e-7 || dn > 1e-7 || double(t4.Z(i, j)) ~= v, nbad = nbad + 1; end
    worst = max([worst, dl, dn]);
end
rows(end+1) = mkrow('terrain: seam samples equal the source tiles', sprintf('%d of %d samples equal, position error < 1e-7', size(pts,1), size(pts,1)), ...
    sprintf('%d of %d equal, worst position error %.2g deg', size(pts,1) - nbad, size(pts,1), worst), nbad == 0);

%% 3. Missing tile (open sea): clear message
msg = '';  id = '';
try
    sitetwin.terrain([39.9 -40.1 40.1 -39.9], CacheDir=cache, Verbose=false);
catch err
    id = err.identifier;  msg = err.message;
end
rows(end+1) = mkrow('terrain: open-sea area', 'error sitetwin:terrain:allSea naming the tile (shown to be sea by the official tile lists)', id, strcmp(id, 'sitetwin:terrain:allSea') && contains(msg, 'Copernicus_DSM_COG_10_N40_00_W041_00_DEM'));
rows(end+1) = mkrow('terrain: message text (for reading)', 'plain-language explanation', strrep(msg, newline, ' '), contains(msg, 'whole area is sea'));
rows(end+1) = mkrow('terrain: sea attempt leaves no file in the cache', 'no N40/N39 W04x file', sprintf('%d files', numel(dir(fullfile(cache, '*_W04*')))), isempty(dir(fullfile(cache, '*_W04*'))));

%% 3b. Real sea cases (needs the internet; the open-sea case with a depth needs your own bathymetry file)
lastwarn('');
tc = sitetwin.terrain([-4.0 -81.04 -3.95 -80.98], CacheDir=cache, Verbose=false, MarginDeg=0.002, RoadSearchM=10);     % coast of Ecuador: the tile to the west (S04 W082) is sea
[~, wid] = lastwarn;
rows(end+1) = mkrow('terrain: real coast next to a missing sea tile', 'warning seaFilled, filled cells exactly the sea tile, land measured', sprintf('%s; %.1f %% filled', wid, 100 * mean(tc.filled(:))), ...
    strcmp(wid, 'sitetwin:terrain:seaFilled') && any(tc.filled(:)) && ~all(tc.filled(:)) && all(tc.Z(tc.filled) == 0) && any(tc.Z(~tc.filled) > 5) && isequal(tc.filled_tiles, "Copernicus_DSM_COG_10_S04_00_W082_00_DEM"));
bathy = getenv('SITETWIN_BATHYMETRY');      % e.g. ETOPO_2022_v1_15s_N30E030_surface.tif
if isfile(bathy)
    ss = sitetwin.build(Center=[20.5 38.5], Radius=2000, CacheDir=cache, Verbose=false, TerrainOptions={'AllowOpenSea', true});   % open Red Sea: tile N20 E038 does not exist
    ss = sitetwin.addBathymetry(ss, File=bathy, Attribution="NOAA NCEI ETOPO 2022");
    dpt = ss.layers.seabed_depth_m.values;
    rows(end+1) = mkrow('sea: real open sea, whole site filled, depth from your file', 'all cells filled, depth 200..2500 m on every cell', sprintf('%.0f..%.0f m, %d NaN', min(dpt(:)), max(dpt(:)), nnz(isnan(dpt))), ...
        all(ss.terrain.filled(:)) && min(dpt(:)) > 200 && max(dpt(:)) < 2500 && ~any(isnan(dpt(:))));
else
    rows(end+1) = mkrow('sea: real open sea with a bathymetry file', 'file named in SITETWIN_BATHYMETRY', 'not set: skipped. Download ETOPO_2022_v1_15s_N30E030_surface.tif (surface model, 15 arc-second, tile N30E030) from https://www.ncei.noaa.gov/products/etopo-global-relief-model and set SITETWIN_BATHYMETRY to its path', false, true);
end

%% 4. Southern / eastern and northern / western tiles, for real
rows = [rows, peakCheck(cache, 'terrain: southern-hemisphere tile', [-36.47 148.25 -36.44 148.28], [-36.4559 148.2636], 2228, 'S37_00_E148')];
rows = [rows, peakCheck(cache, 'terrain: western-hemisphere tile', [36.56 -118.31 36.60 -118.27], [36.5786 -118.2923], 4421, 'N36_00_W119')];

%% 5. A new mountainous area (Alps)
ta = sitetwin.terrain([47.28 11.38 47.32 11.42], CacheDir=cache);
rows(end+1) = mkrow('terrain: new mountainous area (Alps)', 'height range > 1000 m, 0 NaN', sprintf('%.0f..%.0f m, grid %dx%d, tile %s', min(ta.Z(:)), max(ta.Z(:)), size(ta.Z), ta.tiles(1)), ...
    range(double(ta.Z(:))) > 1000 && ~any(isnan(ta.Z(:))));
rows(end+1) = mkrow('terrain: north is up', 'top rows higher than bottom rows (valley to the south)', sprintf('lat(1)=%.4f > lat(end)=%.4f', ta.lat(1), ta.lat(end)), ta.lat(1) > ta.lat(end));
end

function rows = peakCheck(cache, name, region, summit, hSummit, tileTag)
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
tic;  t = sitetwin.terrain(region, CacheDir=cache);  s = toc;
[h, k] = max(t.Z(:));  [i, j] = ind2sub(size(t.Z), k);
R = 6371008.8;
dl = deg2rad(t.lat(i) - summit(1));  dn = deg2rad(t.lon(j) - summit(2));
dist = 2 * R * asin(sqrt(sin(dl/2)^2 + cosd(summit(1)) * cosd(t.lat(i)) * sin(dn/2)^2));
rows(end+1) = mkrow(name + ": downloaded", "tile " + tileTag, sprintf('%s (%d downloaded, %.0f s)', strjoin(extractAfter(t.tiles, "COG_10_"), ','), t.nDownloaded, s), contains(t.tiles(1), tileTag));
rows(end+1) = mkrow(name + ": summit height", sprintf('%g m +-30 m', hSummit), sprintf('%.0f m', h), abs(h - hSummit) <= 30);
rows(end+1) = mkrow(name + ": summit position (lat/lon not swapped)", 'highest sample within 500 m of the summit', sprintf('%.0f m away at %.5f, %.5f', dist, t.lat(i), t.lon(j)), dist <= 500);
end

function v = tileSample(cache, latT, lonT, r, c)
f = fullfile(cache, [sitetwin.internal.tileName(latT, lonT) '.tif']);
A = readgeoraster(f, 'OutputType', 'double');
v = A(r, c);
end
