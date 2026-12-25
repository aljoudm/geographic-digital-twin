function rows = check_roads_offline()
%TEST_ROADS_OFFLINE  Tests of sitetwin.roads that need no internet.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
bb = [47.28 11.38 47.32 11.42];
bad = ["https://invalid.invalid/api/interpreter" "https://invalid2.invalid/api/interpreter"];
cache = tempname;  c1 = onCleanup(@() cleanup(cache));

% Overpass not reachable and nothing cached: retries, then a warning and an EMPTY list (no crash)
lastwarn('');  t0 = tic;
try
    r = sitetwin.roads(bb, CacheDir=cache, Endpoints=bad, MaxAttempts=2, RetryPause=0.1, Verbose=false);
    thrown = "";
catch err
    thrown = string(err.identifier);  r = struct('ways', 1, 'available', true);
end
[~, wid] = lastwarn;
rows(end+1) = mkrow('roads: server unreachable -> no crash', 'no error thrown', "thrown: " + thrown, strlength(thrown) == 0);
rows(end+1) = mkrow('roads: server unreachable -> warning', 'sitetwin:roads:unavailable', string(wid), strcmp(wid, 'sitetwin:roads:unavailable'));
rows(end+1) = mkrow('roads: server unreachable -> empty list', '0 ways, available = false', sprintf('%d ways, available=%d (%.1f s)', numel(r.ways), r.available, toc(t0)), isempty(r.ways) && ~r.available);
rows(end+1) = mkrow('roads: failed query leaves nothing in the cache', 'no roads_*.json', sprintf('%d files', numel(dir(fullfile(cache, 'roads_*')))), isempty(dir(fullfile(cache, 'roads_*'))));
rows(end+1) = mkrow('roads: empty result still has the right fields', 'id, class, name, lat, lon', strjoin(string(fieldnames(r.ways))', ','), isequal(fieldnames(r.ways)', {'id', 'class', 'name', 'lat', 'lon'}));

% a cached answer is used without any internet and without warning
fake = '{"elements":[{"type":"way","id":42,"tags":{"highway":"primary"},"geometry":[{"lat":47.29,"lon":11.39},{"lat":47.30,"lon":11.40}]},{"type":"way","id":43,"tags":{"highway":"tertiary_link"},"geometry":[{"lat":47.31,"lon":11.41},{"lat":47.315,"lon":11.415},{"lat":47.31,"lon":11.419}]}]}';
bbr = round(bb * 1e5) / 1e5;
f = fullfile(cache, sprintf('roads_major_S%.5f_W%.5f_N%.5f_E%.5f.json', bbr));
fid = fopen(f, 'w');  fwrite(fid, fake);  fclose(fid);
lastwarn('');
r2 = sitetwin.roads(bb, CacheDir=cache, Endpoints=bad, MaxAttempts=1, RetryPause=0, Verbose=false);
[~, wid2] = lastwarn;
rows(end+1) = mkrow('roads: cached answer, no internet', '2 ways, fromCache, no warning', sprintf('%d ways, fromCache=%d, warning="%s"', numel(r2.ways), r2.fromCache, wid2), numel(r2.ways) == 2 && r2.fromCache && isempty(wid2));
rows(end+1) = mkrow('roads: class field kept', 'primary, tertiary_link', strjoin([r2.ways.class], ', '), isequal([r2.ways.class], ["primary" "tertiary_link"]));
rows(end+1) = mkrow('roads: lat/lon are column vectors, lat first', '[47.29;47.30], [11.39;11.40]', sprintf('%s %s', mat2str(r2.ways(1).lat', 4), mat2str(r2.ways(1).lon', 4)), ...
    isequal(r2.ways(1).lat, [47.29; 47.30]) && isequal(r2.ways(1).lon, [11.39; 11.40]));
rows(end+1) = mkrow('roads: attribution present', 'mentions OpenStreetMap', r2.attribution, contains(r2.attribution, 'OpenStreetMap'));

% wrong inputs
rows(end+1) = expectError('roads: class with quote (query injection)', @() sitetwin.roads(bb, Classes='a"]; out', CacheDir=cache, Verbose=false), 'sitetwin:roads:input');
rows(end+1) = expectError('roads: bad region', @() sitetwin.roads([1 2 3]), 'sitetwin:toBBox:region');
rows(end+1) = expectError('roads: lat/lon swapped (lat 120)', @() sitetwin.roads([120 10 121 11]), 'sitetwin:toBBox:region');

% different class selections use different cache files
r3 = sitetwin.roads(bb, Classes="all", CacheDir=cache, Endpoints=bad, MaxAttempts=1, RetryPause=0, Verbose=false); %#ok<NASGU>
rows(end+1) = mkrow('roads: "all" is not served from the "major" cache', 'a warning (nothing cached for "all")', sprintf('available=%d', r3.available), ~r3.available);

s0 = rng;  sitetwin.roads(bb, CacheDir=cache, Endpoints=bad, MaxAttempts=1, RetryPause=0, Verbose=false);  s1 = rng;
rows(end+1) = mkrow('roads: global random stream unchanged', 'identical state', sprintf('%d', isequal(s0, s1)), isequal(s0, s1));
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
