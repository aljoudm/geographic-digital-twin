function rows = net_roads(opts)
%NET_ROADS  Download tests for sitetwin.roads (Overpass API). Needs internet; each query can take about a minute
%   because the public servers sometimes answer 502/504 first (the library retries and falls back to a mirror).
%   KeepCache=true skips emptying the cache (quick re-runs while developing).
arguments
    opts.KeepCache (1,1) logical = false
end
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));
cache = fullfile(tempdir, 'sitetwin_cache_test_roads');
if isfolder(cache) && ~opts.KeepCache, rmdir(cache, 's'); end
src = getenv('SITETWIN_SOURCES');
major = ["motorway" "trunk" "primary" "secondary" "tertiary" "motorway_link" "trunk_link" "primary_link" "secondary_link" "tertiary_link"];
bb = [47.28 11.38 47.32 11.42];                       % a mountainous area (Alps), not a site used elsewhere

%% default (main roads), empty cache
tic;  r1 = sitetwin.roads(bb, CacheDir=cache);  s1 = toc;
rows(end+1) = mkrow('roads: empty cache downloads', 'available, not from cache, > 0 ways', sprintf('%d ways, available=%d, fromCache=%d, %.0f s, %s', numel(r1.ways), r1.available, r1.fromCache, s1, r1.endpoint), ...
    r1.available && ~r1.fromCache && numel(r1.ways) > 0);
if r1.available && ~isempty(r1.ways)
    cl = [r1.ways.class];
    rows(end+1) = mkrow('roads: default returns main road classes only', 'every class in motorway..tertiary + links', strjoin(unique(cl), ','), all(ismember(cl, major)));
    v = [vertcat(r1.ways.lat), vertcat(r1.ways.lon)];
    rows(end+1) = mkrow('roads: positions are where the box is (lat/lon order)', 'vertices within 0.1 deg of the box', sprintf('lat %.3f..%.3f lon %.3f..%.3f', min(v(:,1)), max(v(:,1)), min(v(:,2)), max(v(:,2))), ...
        all(v(:,1) > bb(1) - 0.1 & v(:,1) < bb(3) + 0.1 & v(:,2) > bb(2) - 0.1 & v(:,2) < bb(4) + 0.1));
    tic;  r2 = sitetwin.roads(bb, CacheDir=cache);  s2 = toc;
    rows(end+1) = mkrow('roads: second run uses the cache', 'fromCache, same ways', sprintf('fromCache=%d, identical=%d, %.2f s', r2.fromCache, isequal(r1.ways, r2.ways), s2), r2.fromCache && isequal(r1.ways, r2.ways));
else
    cl = strings(1, 0);
end

%% options
r3 = sitetwin.roads(bb, Classes="all", CacheDir=cache);
rows(end+1) = mkrow('roads: Classes="all" returns more', 'more ways and more classes than default', sprintf('available=%d: %d ways / %d classes vs %d ways / %d classes', r3.available, numel(r3.ways), numel(unique([r3.ways.class])), numel(r1.ways), numel(unique(cl))), ...
    r3.available && numel(r3.ways) > numel(r1.ways) && numel(unique([r3.ways.class])) > numel(unique(cl)));
r4 = sitetwin.roads(bb, Classes=["track" "path"], CacheDir=cache);
rows(end+1) = mkrow('roads: Classes=["track" "path"] only those', 'available, classes subset of {track, path}', sprintf('available=%d: %d ways, %s', r4.available, numel(r4.ways), strjoin(unique([strings(1, 0), [r4.ways.class]]), ',')), ...
    r4.available && numel(r4.ways) > 0 && all(ismember([r4.ways.class], ["track" "path"])));

%% Sudair: same box and classes as the original download; compare with the stored data
if isempty(src)
    rows(end+1) = mkrow('roads: Sudair equals stored roads_osm.mat (counts per class)', 'equal counts', 'SITETWIN_SOURCES not set', false, true);
else
    ring = readmatrix(fullfile(root, 'examples', 'sites', 'sudair.csv'));
    rb = round([min(ring(:,1))-0.08, min(ring(:,2))-0.08, max(ring(:,1))+0.08, max(ring(:,2))+0.08], 4);   % the box the original used
    rs = sitetwin.roads(rb, CacheDir=cache);
    if ~rs.available
        % the large query got no answer from any server: reported as NOT RUN (neither passed nor failed)
        rows(end+1) = mkrow('roads: Sudair available', 'download worked', 'not run: server did not answer', false, true);
        rows(end+1) = mkrow('roads: Sudair comparison with stored data', 'needs the download above', 'not run: server did not answer', false, true);
        return
    end
    rows(end+1) = mkrow('roads: Sudair available', 'download worked', sprintf('available=%d, %d ways', rs.available, numel(rs.ways)), ~isempty(rs.ways));
    if isempty(rs.ways)
        rows(end+1) = mkrow('roads: Sudair comparison with stored data', 'needs the download above', 'answer had no ways', false);
        return
    end
    % The original download asked for these 8 main classes only (no secondary_link / tertiary_link), so the stored
    % file can only be compared on them. The two extra link classes the new default also returns are shown separately.
    orig8 = ["motorway" "trunk" "primary" "secondary" "tertiary" "motorway_link" "trunk_link" "primary_link"];
    S = load(fullfile(src, 'sasg26', 'data', 'roads_osm.mat'));  old = S.roads(ismember([S.roads.class], orig8));
    new8 = rs.ways(ismember([rs.ways.class], orig8));  extra = rs.ways(~ismember([rs.ways.class], orig8));
    cn = unique([[new8.class], [old.class]]);
    nNew = arrayfun(@(c) nnz([new8.class] == c), cn);  nOld = arrayfun(@(c) nnz([old.class] == c), cn);
    Lnew = totalLen(new8);  Lold = totalLen(old);
    rows(end+1) = mkrow('roads: Sudair ways per class (8 original classes), new vs stored', 'equal for every class', ...
        strjoin(arrayfun(@(k) sprintf('%s %d/%d', cn(k), nNew(k), nOld(k)), 1:numel(cn), 'UniformOutput', false), '; '), isequal(nNew, nOld));
    rows(end+1) = mkrow('roads: Sudair total length (km), 8 classes, new vs stored', 'equal within 0.5 %', sprintf('%.2f vs %.2f km (%+.2f %%)', Lnew, Lold, 100*(Lnew/Lold-1)), abs(Lnew/Lold - 1) <= 0.005);
    rows(end+1) = mkrow('roads: Sudair extra classes in the new default (info)', 'only secondary_link / tertiary_link', sprintf('%d ways: %s, %.2f km', numel(extra), strjoin(unique([strings(1, 0), [extra.class]]), ','), totalLen(extra)), ...
        all(ismember([extra.class], ["secondary_link" "tertiary_link"])));
end
end

function L = totalLen(w)
R = 6371008.8;  L = 0;
for k = 1:numel(w)
    a = w(k).lat(1:end-1); b = w(k).lat(2:end); dl = deg2rad(diff(w(k).lon));
    h = sin(deg2rad(b - a)/2).^2 + cosd(a) .* cosd(b) .* sin(dl/2).^2;
    L = L + sum(2 * R * asin(min(1, sqrt(h))));
end
L = L / 1e3;
end
