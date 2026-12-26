function select_places(dataDir, cacheDir)
%SELECT_PLACES  Study 1: draw the 60 places by the rules in RULES.md and write studies/anywhere/places.csv (with the 10 difficult places).
%   The folders default to subfolders of the folder named by the environment variable SITETWIN_STUDY_DATA (set it to a folder outside the repository).
%   Natural Earth files (public domain) go to dataDir, terrain tiles to cacheDir: both outside the repository.
%   Resumable: slots that are already in places_partial.csv are kept (the random stream is replayed so that the same draws are made).
arguments
    dataDir (1,1) string = fullfile(string(getenv("SITETWIN_STUDY_DATA")) + "", "anywhere")
    cacheDir (1,1) string = fullfile(string(getenv("SITETWIN_STUDY_DATA")) + "", "cache")
end
here = fileparts(mfilename('fullpath'));
if ~isfolder(dataDir), mkdir(dataDir); end
if ~isfolder(cacheDir), mkdir(cacheDir); end
base = "https://naciscdn.org/naturalearth/";
src = {"10m/physical/ne_10m_land", "110m/cultural/ne_110m_admin_0_countries", "10m/cultural/ne_10m_populated_places"};
for k = 1:numel(src)
    [~, nm] = fileparts(src{k});
    if ~isfile(fullfile(dataDir, nm + ".shp"))
        z = fullfile(dataDir, nm + ".zip");  websave(z, base + src{k} + ".zip");  unzip(z, dataDir);
    end
end
land = shaperead(fullfile(dataDir, "ne_10m_land.shp"), 'UseGeoCoords', true);
ctry = shaperead(fullfile(dataDir, "ne_110m_admin_0_countries.shp"), 'UseGeoCoords', true);
pops = shaperead(fullfile(dataDir, "ne_10m_populated_places.shp"), 'UseGeoCoords', true);
continents = ["Asia" "Africa" "North America" "South America" "Europe" "Oceania" "Asia" "Africa" "North America" "South America"];
popCont = strings(numel(pops), 1);
big = find([pops.POP_MAX] >= 500000);
for q = big, popCont(q) = contInfo(pops(q).Lat, pops(q).Lon, ctry); end
kinds = ["city" "coast" "mountain" "desert" "plain" "forest"];
rng(20261226, 'twister');
opts = struct('Endpoints', ["https://overpass.private.coffee/api/interpreter" "https://overpass-api.de/api/interpreter"], 'MaxAttempts', 2, 'RetryPause', 5, ...
    'Timeout', 60, 'UseCurl', true, 'Verbose', false, 'TotalTimeout', 240);
rows = table('Size', [0 14], 'VariableTypes', ["string" "string" "string" "double" "double" "double" "double" "double" "double" "double" "double" "double" "string" "double"], ...
    'VariableNames', ["id" "kind" "continent" "lat" "lon" "builtup_pct" "bare_pct" "crop_pct" "tree_pct" "relief_m" "coast_m" "draws" "source" "replaced_military"]);
nReplaced = 0;  slotLog = strings(0, 1);
partialFile = fullfile(here, 'places_partial.csv');
prev = table();  if isfile(partialFile), prev = readtable(partialFile, 'TextType', 'string'); end
for kd = 1:numel(kinds)
    kind = kinds(kd);
    for i = 1:10
        cont = continents(i);  ok = false;  draws = 0;  counted = 0;
        slot = (kd - 1) * 10 + i;
        if slot <= height(prev)
            % resume: replay the random draws of this slot without measuring (same stream, same numbers), keep the stored row
            for q = 1:prev.draws(slot)
                if kind == "city"
                    cand = pops(popCont == cont & [pops.POP_MAX]' >= 500000);  randi(numel(cand));
                else
                    drawLand(cont, ctry, land);
                end
            end
            rows(end+1, :) = prev(slot, :);  nReplaced = prev.replaced_military(slot);  %#ok<AGROW>
            fprintf('%s %s resumed\n', kind, cont);
            continue
        end
        while counted < 80 && draws < 20000 && ~ok
            draws = draws + 1;
            if kind == "city"
                cand = pops(popCont == cont & [pops.POP_MAX]' >= 500000);
                pk = cand(randi(numel(cand)));  lat = pk.Lat;  lon = pk.Lon;  srcTxt = "populated place";
            else
                [lat, lon] = drawLand(cont, ctry, land);  srcTxt = "random land";
            end
            lat = round(lat, 4);  lon = round(lon, 4);
            if kind ~= "city"
                cdp = coastDistM(lat, lon, land);                    % free test: a coast place is within 2000 m of the coast, the other kinds are not; a draw that fails it is not counted
                if (kind == "coast") ~= (cdp <= 2000), continue, end
            end
            counted = counted + 1;
            if tooClose(rows, lat, lon), continue, end
            m = measure(lat, lon, land, cacheDir, kind);
            if isempty(m), continue, end
            if classify(m) ~= kind, continue, end
            [mil, known] = militaryNear(lat, lon, opts);
            pause(10);
            if known && mil, nReplaced = nReplaced + 1;  continue, end
            ok = true;
            rows(end+1, :) = {sprintf("%s%02d", kind, i), kind, cont, lat, lon, m.builtup, m.bare, m.crop, m.tree, m.relief, m.coast, draws, srcTxt, nReplaced}; %#ok<AGROW>
            fprintf('%s %s %.4f %.4f (%d draws)\n', kind, cont, lat, lon, draws);
        end
        if ~ok, slotLog(end+1, 1) = sprintf("%s slot %d (%s) empty after 80 counted draws", kind, i, cont); fprintf('%s\n', slotLog(end)); end %#ok<AGROW>
        writetable(rows, fullfile(here, 'places_partial.csv'));
    end
end
% the difficult places
d = {"d01_antimeridian", 71.25, -179.99; "d02_above60N", 78.22, 15.63; "d03_below40S", -43.59, 170.14; "d04_small_island", -19.05, -169.87; "d05_below_sea_level", 31.50, 35.45; ...
     "d06_very_steep", 46.577, 8.005; "d07_tile_border", 39.0, -117.0; "d08_no_roads", 25.0, 13.0; "d09_dense_city", 22.32, 114.17; "d10_open_sea", 0.0, -30.0};
dt = table(string(d(:, 1)), repmat("difficult", 10, 1), repmat("", 10, 1), cell2mat(d(:, 2)), cell2mat(d(:, 3)), nan(10, 1), nan(10, 1), nan(10, 1), nan(10, 1), nan(10, 1), nan(10, 1), zeros(10, 1), repmat("chosen on purpose", 10, 1), repmat(nReplaced, 10, 1), 'VariableNames', rows.Properties.VariableNames);
all = [rows; dt];
writetable(all, fullfile(here, 'places.csv'));
fprintf('%d places written; replaced for military or security tags: %d; empty slots: %d\n', height(all), nReplaced, numel(slotLog));
if ~isempty(slotLog), writelines(slotLog, fullfile(here, 'empty_slots.txt')); end
end

function c = contInfo(lat, lon, ctry)
c = "";
for k = 1:numel(ctry)
    s = ctry(k);
    if lat < s.BoundingBox(1, 2) || lat > s.BoundingBox(2, 2) || lon < s.BoundingBox(1, 1) || lon > s.BoundingBox(2, 1), continue, end
    if inpolygon(lon, lat, s.Lon, s.Lat), c = string(regexprep(char(s.CONTINENT), '[\x00\s]+$', ''));  return, end
end
end

function [lat, lon] = drawLand(cont, ctry, land)
zr = sind([-56 75]);
while true
    lat = asind(zr(1) + diff(zr) * rand);  lon = -180 + 360 * rand;
    if contInfo(lat, lon, ctry) == cont && onLand(lat, lon, land), return, end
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

function tf = tooClose(rows, lat, lon)
tf = false;
for k = 1:height(rows)
    if hypot((rows.lat(k) - lat) * 111195, (rows.lon(k) - lon) * 111195 * cosd(lat)) < 5000, tf = true;  return, end
end
end

function m = measure(lat, lon, land, cacheDir, kind)
% shares of WorldCover classes, relief and coast distance inside the 2000 m circle; empty if the point has no terrain tile
m = [];
% cheap tests first; they cannot change the kind that the rules of RULES.md give (a point that fails them cannot be of the wanted kind)
cd_ = coastDistM(lat, lon, land);
if kind == "coast" && cd_ > 2000, return, end
if kind ~= "coast" && kind ~= "city" && cd_ <= 2000, return, end
tile = sitetwin.internal.worldcoverTiles([lat lon lat lon]);
tile = tile(1);
la0 = str2double(extractBetween(tile, 2, 3)) * sign(1 - 2 * (extractBetween(tile, 1, 1) == "S"));
lo0 = str2double(extractBetween(tile, 5, 7)) * sign(1 - 2 * (extractBetween(tile, 4, 4) == "W"));
dla = 2000 / 111195;  dlo = dla / cosd(lat);
r = [floor((la0 + 3 - (lat + dla)) * 12000) + 1, ceil((la0 + 3 - (lat - dla)) * 12000)];
c = [floor((lon - dlo - lo0) * 12000) + 1, ceil((lon + dlo - lo0) * 12000)];
url = "https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/ESA_WorldCover_10m_2021_v200_" + tile + "_Map.tif";
try
    A = sitetwin.internal.cogRead(url, r, c);
catch
    return
end
la = la0 + 3 - ((r(1):r(2)) - 0.5) / 12000;  lo = lo0 + ((c(1):c(2)) - 0.5) / 12000;
[LO2, LA2] = meshgrid(lo, la);
in2 = hypot((LA2 - lat) * 111195, (LO2 - lon) * 111195 * cosd(lat)) <= 2000;
v = A(in2);
sh = @(code) 100 * mean(v == code);
m.builtup = sh(50);  m.bare = sh(60);  m.crop = sh(40);  m.tree = sh(10);  m.coast = cd_;  m.relief = NaN;
if m.builtup >= 30 && kind ~= "city", return, end
if kind == "city" && m.builtup < 30, return, end
if kind == "desert" && m.bare < 70, return, end
if kind == "plain" && m.crop < 30, return, end
if kind == "forest" && m.tree < 50, return, end
if kind == "coast" || kind == "city", return, end          % relief is not part of the city and coast rules
try
    b = sitetwin.boundary(Center=[lat lon], Radius=2000);
    t = sitetwin.terrain(b, MarginDeg=0.002, RoadSearchM=50, CacheDir=cacheDir, Verbose=false);
catch e
    m = [];
    if startsWith(string(e.identifier), "sitetwin:"), return, else, rethrow(e), end
end
[LO, LA] = meshgrid(t.lon, t.lat);
inB = inpolygon(LO, LA, b.ring(:, 2), b.ring(:, 1));
z = double(t.Z(inB));
m.relief = max(z) - min(z);
end

function k = classify(m)
if m.builtup >= 30, k = "city";
elseif m.coast <= 2000, k = "coast";
elseif m.relief >= 500, k = "mountain";
elseif m.bare >= 70, k = "desert";
elseif m.crop >= 30 && m.relief < 150, k = "plain";
elseif m.tree >= 50 && m.relief < 500, k = "forest";
else, k = "none";
end
end

function d = coastDistM(lat, lon, land)
% shortest distance from the point to the coastline polygons (flat local frame, exact point-to-segment distance)
d = Inf;  pad = 0.5;  kx = 111195 * cosd(lat);  ky = 111195;
for k = 1:numel(land)
    s = land(k);
    if lat < s.BoundingBox(1, 2) - pad || lat > s.BoundingBox(2, 2) + pad || lon < s.BoundingBox(1, 1) - pad || lon > s.BoundingBox(2, 1) + pad, continue, end
    la = s.Lat(:);  lo = s.Lon(:);
    x1 = (lo(1:end-1) - lon) * kx;  y1 = (la(1:end-1) - lat) * ky;  x2 = (lo(2:end) - lon) * kx;  y2 = (la(2:end) - lat) * ky;
    ok = ~isnan(x1) & ~isnan(x2) & abs(x1) < 5e4 & abs(y1) < 5e4;
    x1 = x1(ok);  y1 = y1(ok);  x2 = x2(ok);  y2 = y2(ok);
    if isempty(x1), continue, end
    dx = x2 - x1;  dy = y2 - y1;  L2 = max(dx.^2 + dy.^2, eps);
    u = min(max(-(x1 .* dx + y1 .* dy) ./ L2, 0), 1);
    d = min(d, min(hypot(x1 + u .* dx, y1 + u .* dy)));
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
