function rows = check_terrain_offline()
%TEST_TERRAIN_OFFLINE  Tests of sitetwin.terrain that need no internet.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
ti = @sitetwin.internal.tileName;

% tile names: N/S and E/W
cases = {47, 11, 'N47_00_E011'; -35, 148, 'S35_00_E148'; 36, -119, 'N36_00_W119'; 0, 0, 'N00_00_E000'; -1, -1, 'S01_00_W001'; 25, 45, 'N25_00_E045'};
% (the cases above are pure name checks; the real download of N/S/E/W tiles is in net_terrain)
for k = 1:size(cases, 1)
    nm = ti(cases{k,1}, cases{k,2});
    want = ['Copernicus_DSM_COG_10_' cases{k,3} '_00_DEM'];   % e.g. ..._N47_00_E011_00_DEM (the name that downloads)
    rows(end+1) = mkrow(sprintf('terrain: tile name for corner (%d,%d)', cases{k,1}, cases{k,2}), want, nm, strcmp(nm, want)); %#ok<AGROW>
end

% which tiles are needed
[la, lo] = sitetwin.internal.tilesFor([25.93 45.93 26.07 46.07]);
rows(end+1) = mkrow('terrain: box around 26N 46E needs four tiles', 'lat {26,25}, lon {45,46}', sprintf('lat %s, lon %s', mat2str(la), mat2str(lo)), isequal(la, [26 25]) && isequal(lo, [45 46]));
[la, lo] = sitetwin.internal.tilesFor([25.90 45.20 26.00 45.80]);
rows(end+1) = mkrow('terrain: box ending exactly on 26.0N needs one lat tile', 'lat {25}', sprintf('lat %s, lon %s', mat2str(la), mat2str(lo)), isequal(la, 25) && isequal(lo, 45));
[la, lo] = sitetwin.internal.tilesFor([-36.5 148.2 -36.4 148.3]);
rows(end+1) = mkrow('terrain: southern/eastern box', 'lat {-37}, lon {148}', sprintf('lat %s, lon %s', mat2str(la), mat2str(lo)), isequal(la, -37) && isequal(lo, 148));
[la, lo] = sitetwin.internal.tilesFor([36.52 -118.35 36.63 -118.24]);
rows(end+1) = mkrow('terrain: northern/western box', 'lat {36}, lon {-119}', sprintf('lat %s, lon %s', mat2str(la), mat2str(lo)), isequal(la, 36) && isequal(lo, -119));

% margin rule: default 0.05 deg, never less than RoadSearchM
bb = [25.73 45.54 25.80 45.63];
[~, mLat, mLon] = sitetwin.internal.aoiFor(bb, 0.05, 3000);
rows(end+1) = mkrow('terrain: default margin', '0.05 deg both ways', sprintf('%.5f, %.5f', mLat, mLon), abs(mLat - 0.05) < 1e-12 && abs(mLon - 0.05) < 1e-12);
[~, mLat, mLon] = sitetwin.internal.aoiFor(bb, 0.001, 3000);
rows(end+1) = mkrow('terrain: margin 0.001 is raised to RoadSearchM (3 km)', 'lat 3000/111195, lon 3000/(111195 cos lat)', sprintf('%.5f, %.5f deg', mLat, mLon), ...
    abs(mLat - 3000/111195) < 1e-12 && mLon >= 3000/111195 && abs(mLon - 3000/(111195*cosd(25.9))) < 1e-4);
[~, mLat, ~] = sitetwin.internal.aoiFor(bb, 0.05, 10000);
rows(end+1) = mkrow('terrain: RoadSearchM = 10 km widens the margin', '10000/111195 = 0.08993 deg', sprintf('%.5f', mLat), abs(mLat - 10000/111195) < 1e-12);

% beyond 50 degrees: clear message, no download attempted (bad URL proves it)
rows(end+1) = expectError('terrain: area beyond 50 N', @() sitetwin.terrain([51 10 51.1 10.1], BaseUrl="https://invalid.invalid", Verbose=false), 'sitetwin:terrain:highLatitude');
rows(end+1) = expectError('terrain: area beyond 50 S', @() sitetwin.terrain([-52 10 -51.9 10.1], BaseUrl="https://invalid.invalid", Verbose=false), 'sitetwin:terrain:highLatitude');
rows(end+1) = expectError('terrain: box at 49.98 N whose margin crosses 50 N', @() sitetwin.terrain([49.95 10 49.98 10.1], BaseUrl="https://invalid.invalid", Verbose=false, MaxAttempts=1, RetryPause=0), 'sitetwin:terrain:highLatitude');
rows(end+1) = expectError('terrain: antimeridian', @() sitetwin.terrain([10 179.99 10.1 180], BaseUrl="https://invalid.invalid", Verbose=false), 'sitetwin:terrain:antimeridian');
rows(end+1) = expectError('terrain: bad region (south > north)', @() sitetwin.terrain([10 20 9 21]), 'sitetwin:toBBox:region');
rows(end+1) = expectError('terrain: bad region (lat/lon swapped, lat 120)', @() sitetwin.terrain([120 10 121 11]), 'sitetwin:toBBox:region');

% no internet: clear failure that names the file to place by hand
cache = tempname;  c1 = onCleanup(@() cleanup(cache));
t0 = tic;
msg = '';  id = '';
try
    sitetwin.terrain([25.7 45.5 25.8 45.6], CacheDir=cache, BaseUrl="https://invalid.invalid", MaxAttempts=2, RetryPause=0.1, Verbose=false);
catch err
    id = err.identifier;  msg = err.message;
end
rows(end+1) = mkrow('terrain: no internet', 'error sitetwin:fetchFile:failed + hint', sprintf('%s in %.1f s', id, toc(t0)), ...
    strcmp(id, 'sitetwin:fetchFile:failed') && contains(msg, 'N25_00_E045') && contains(msg, 'place the file'));
rows(end+1) = mkrow('terrain: failed download leaves no partial file', 'no .tif/.part in cache', sprintf('%d files', numel(dir(fullfile(cache, '*.*'))) - 2), numel(dir(fullfile(cache, 'Copernicus*'))) == 0);

% corrupt cached tile: clear error and the bad file is removed
bad = fullfile(cache, [ti(25, 45) '.tif']);
fid = fopen(bad, 'w');  fwrite(fid, 'this is not a tiff');  fclose(fid);
id = '';
try
    sitetwin.terrain([25.7 45.5 25.8 45.6], CacheDir=cache, BaseUrl="https://invalid.invalid", Verbose=false);
catch err
    id = err.identifier;
end
rows(end+1) = mkrow('terrain: corrupt cached tile', 'error sitetwin:terrain:badTile, file deleted', sprintf('%s, file exists=%d', id, isfile(bad)), strcmp(id, 'sitetwin:terrain:badTile') && ~isfile(bad));

% the global random stream is left alone
s0 = rng;  try, sitetwin.terrain([51 10 51.1 10.1]); catch, end;  s1 = rng;
rows(end+1) = mkrow('terrain: global random stream unchanged', 'identical state', sprintf('%d', isequal(s0, s1)), isequal(s0, s1));
end

function cleanup(d)
if isfolder(d), rmdir(d, 's'); end
end

function r = expectError(name, fn, id)
try
    fn();
    r = mkrow(name, "error " + id, "no error", false);
catch err
    r = mkrow(name, "error " + id, err.identifier, strcmp(err.identifier, id));
end
end
