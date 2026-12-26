function select_places_new(dataDir, cacheDir)
%SELECT_PLACES_NEW  Study 1, second run: 10 new places on land above 50 degrees and 10 new places whose margin touches a missing sea tile.
%   Rules: RULES_run2.md. Writes studies/anywhere/places_new.csv. Natural Earth (public domain) in dataDir, tile lists and tiles in cacheDir (outside the repository).
arguments
    dataDir (1,1) string = fullfile(string(getenv("SITETWIN_STUDY_DATA")) + "", "anywhere")
    cacheDir (1,1) string = fullfile(string(getenv("SITETWIN_STUDY_DATA")) + "", "cache")
end
here = fileparts(mfilename('fullpath'));
land = shaperead(fullfile(dataDir, "ne_10m_land.shp"), 'UseGeoCoords', true);
ctry = shaperead(fullfile(dataDir, "ne_110m_admin_0_countries.shp"), 'UseGeoCoords', true);
opts = struct('Endpoints', ["https://overpass.private.coffee/api/interpreter" "https://overpass-api.de/api/interpreter"], 'MaxAttempts', 2, 'RetryPause', 5, ...
    'Timeout', 60, 'UseCurl', true, 'Verbose', false, 'TotalTimeout', 240);
prev = old_places(here);
rows = table('Size', [0 7], 'VariableTypes', ["string" "string" "string" "double" "double" "double" "double"], ...
    'VariableNames', ["id" "kind" "continent" "lat" "lon" "draws" "replaced_military"]);
nRepl = 0;

%% A. 10 places on land above 50 degrees (north 50..75, south -56..-50), seed 20261227
partial = fullfile(here, 'places_new_partial.csv');
if isfile(partial)
    rows = readtable(partial, 'TextType', 'string');  rows = rows(startsWith(rows.id, "hl"), :);   % part A is kept if it was done (its seed is separate from part B)
    nRepl = max([0; rows.replaced_military]);
end
rng(20261227, 'twister');
conts = ["Asia" "Europe" "North America" "Asia" "Europe" "North America" "South America" "Asia" "Europe" "North America"];
for i = height(rows) + 1:10
    ok = false;  draws = 0;
    while ~ok && draws < 3000
        draws = draws + 1;
        [lat, lon] = drawHigh(conts(i), ctry, land);
        lat = round(lat, 4);  lon = round(lon, 4);
        if tooClose([prev; table2array(rows(:, ["lat" "lon"]))], lat, lon), continue, end
        [mil, known] = militaryNear(lat, lon, opts);  pause(10);
        if known && mil, nRepl = nRepl + 1;  continue, end
        ok = true;
        rows(end+1, :) = {sprintf("hl%02d", i), "land above 50 degrees", conts(i), lat, lon, draws, nRepl}; %#ok<AGROW>
        fprintf('hl%02d %s %.4f %.4f (%d draws)\n', i, conts(i), lat, lon, draws);
        writetable(rows, fullfile(here, 'places_new_partial.csv'));
    end
    if ~ok, fprintf('hl%02d empty after %d draws\n', i, draws); end
end

%% B. 10 places whose margin touches a missing sea tile (5 on small islands, 5 on coasts), seed 20261228
t30 = tileKeys(cacheDir, "https://copernicus-dem-30m.s3.amazonaws.com/tileList.txt", "glo30_tileList.txt");
t90 = tileKeys(cacheDir, "https://copernicus-dem-90m.s3.amazonaws.com/tileList.txt", "glo90_tileList.txt");
[vLat, vLon, vIsland] = candidates(land, t30, t90);
fprintf('%d coast points qualify (%d on small islands)\n', numel(vLat), nnz(vIsland));
rng(20261228, 'twister');
for g = 1:2
    pool = find(vIsland == (g == 1));
    for i = 1:5
        ok = false;  draws = 0;
        while ~ok && draws < 500
            draws = draws + 1;
            q = pool(randi(numel(pool)));
            lat = round(vLat(q), 4);  lon = round(vLon(q), 4);
            if tooClose([prev; table2array(rows(:, ["lat" "lon"]))], lat, lon), continue, end
            [mil, known] = militaryNear(lat, lon, opts);  pause(10);
            if known && mil, nRepl = nRepl + 1;  continue, end
            ok = true;
            kind = ["small island" "coast"];
            rows(end+1, :) = {sprintf("sea%02d", (g - 1) * 5 + i), kind(g), "", lat, lon, draws, nRepl}; %#ok<AGROW>
            fprintf('sea%02d %s %.4f %.4f (%d draws)\n', (g - 1) * 5 + i, kind(g), lat, lon, draws);
            writetable(rows, fullfile(here, 'places_new_partial.csv'));
        end
    end
end
writetable(rows, fullfile(here, 'places_new.csv'));
fprintf('%d places written; replaced for military or security tags: %d\n', height(rows), nRepl);
end

function xy = old_places(here)
T = readtable(fullfile(here, 'places.csv'));
xy = [T.lat T.lon];
end

function [lat, lon] = drawHigh(cont, ctry, land)
% uniform on the sphere inside the two bands, then on land of the continent
b = [sind(50) sind(75); sind(-56) sind(-50)];
w = diff(b, 1, 2)';  w = w / sum(w);
while true
    if rand < w(1), z = b(1, :); else, z = b(2, :); end
    lat = asind(z(1) + diff(z) * rand);  lon = -180 + 360 * rand;
    if contInfo(lat, lon, ctry) == cont && onLand(lat, lon, land), return, end
end
end

function [vLat, vLon, isIsland] = candidates(land, t30, t90)
% coast points (vertices of the land polygons) between 56 S and 75 N whose circle of 2000 m plus the default margin of 0.05 degrees reaches a tile that exists in neither list
vLat = [];  vLon = [];  isIsland = false(0, 1);
margin = 2000 / 111195 + 0.05;
for k = 1:numel(land)
    LA = land(k).Lat(:);  LO = land(k).Lon(:);
    brk = [0; find(isnan(LA) | isnan(LO)); numel(LA) + 1];
    for part = 1:numel(brk) - 1
        la = LA(brk(part) + 1:brk(part + 1) - 1);  lo = LO(brk(part) + 1:brk(part + 1) - 1);        % one polygon of the record
        ok = la >= -56 & la <= 75 & abs(lo) < 179;
        if numel(la) < 4 || ~any(ok), continue, end
        area = abs(polyarea((lo - mean(lo)) * cosd(mean(la)) * 111.195, (la - mean(la)) * 111.195));
        la = la(ok);  lo = lo(ok);
        for q = 1:numel(la)
            dlon = margin / cosd(la(q));
            T = floor(la(q) - margin) : floor(la(q) + margin);
            L = floor(lo(q) - dlon) : floor(lo(q) + dlon);
            if isscalar(T) && isscalar(L), continue, end
            miss = false;
            for a = T
                for b = L
                    key = tileKey(a, b);
                    if ~any(t30 == key) && ~any(t90 == key), miss = true; end
                end
            end
            if miss && any(t30 == tileKey(floor(la(q)), floor(lo(q))))
                vLat(end+1, 1) = la(q);  vLon(end+1, 1) = lo(q);  isIsland(end+1, 1) = area < 1000; %#ok<AGROW>
            end
        end
    end
end
end

function k = tileKey(la, lo)
k = string(sprintf('%s%02d_00_%s%03d_00_DEM', char('N' + 5 * (la < 0)), abs(la), char('E' + 18 * (lo < 0)), abs(lo)));
end

function keys = tileKeys(cacheDir, url, name)
f = fullfile(cacheDir, name);
sitetwin.internal.fetchFile(url, f, Verbose=false);
txt = strtrim(splitlines(string(fileread(f))));
keys = regexprep(txt(strlength(txt) > 0), '^.*_COG_\d+_', '');
end

function c = contInfo(lat, lon, ctry)
c = "";
for k = 1:numel(ctry)
    s = ctry(k);
    if lat < s.BoundingBox(1, 2) || lat > s.BoundingBox(2, 2) || lon < s.BoundingBox(1, 1) || lon > s.BoundingBox(2, 1), continue, end
    if inpolygon(lon, lat, s.Lon, s.Lat), c = string(regexprep(char(s.CONTINENT), '[\x00\s]+$', ''));  return, end
end
end

function tf = onLand(lat, lon, land)
tf = false;
for k = 1:numel(land)
    s = land(k);
    if lat < s.BoundingBox(1, 2) || lat > s.BoundingBox(2, 2) || lon < s.BoundingBox(1, 1) || lon > s.BoundingBox(2, 1), continue, end
    if inpolygon(lon, lat, s.Lon, s.Lat), tf = true;  return, end
end
end

function tf = tooClose(xy, lat, lon)
tf = false;
for k = 1:size(xy, 1)
    if hypot((xy(k, 1) - lat) * 111195, (xy(k, 2) - lon) * 111195 * cosd(lat)) < 5000, tf = true;  return, end
end
end

function [mil, known] = militaryNear(lat, lon, opts)
q = sprintf('[out:json][timeout:25];(nwr["military"](around:3000,%.5f,%.5f);nwr["landuse"="military"](around:3000,%.5f,%.5f););out count;', lat, lon, lat, lon);
mil = false;  known = false;
txt = sitetwin.internal.overpassQuery(q, opts);
if isempty(txt), return, end
d = jsondecode(txt);
if isfield(d, 'elements') && ~isempty(d.elements)
    tot = str2double(d.elements(1).tags.total);
    mil = tot > 0;  known = true;
end
end
