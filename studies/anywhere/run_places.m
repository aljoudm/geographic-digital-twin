function run_places(label, cacheDir, figDir, placesFile)
%RUN_PLACES  Study 1: build every place of places.csv, apply the checks of RULES.md and append one row per place to results_<label>.csv.
%   Resumable: places that are in the file are skipped. Roads are asked one place at a time with a pause of 10 s; a server that answers with
%   a refusal (429, 403, too many requests, rate) is not used again in this run and the run waits.
arguments
    label (1,1) string = "run1"
    cacheDir (1,1) string = fullfile(string(getenv("SITETWIN_STUDY_DATA")) + "", "cache")
    figDir (1,1) string = ""
    placesFile (1,1) string = ""
end
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));
if figDir == "", figDir = fullfile(root, 'figures', 'anywhere', label); end
if ~isfolder(figDir), mkdir(figDir); end
work = fullfile(tempdir, 'anywhere_work_' + label);  if ~isfolder(work), mkdir(work); end
if placesFile == "", placesFile = fullfile(here, 'places.csv'); end
P = readtable(placesFile, 'TextType', 'string');
outFile = fullfile(here, "results_" + label + ".csv");
done = strings(0, 1);
if isfile(outFile), done = readtable(outFile, 'TextType', 'string').id; end
endpoints = ["https://overpass.private.coffee/api/interpreter" "https://overpass-api.de/api/interpreter"];
refusals = 0;
noData = ["sitetwin:terrain:noTile" "sitetwin:terrain:antimeridian" "sitetwin:terrain:highLatitude" "sitetwin:terrain:allSea"];
for k = 1:height(P)
    id = P.id(k);
    if any(done == id), continue, end
    R = struct('id', id, 'kind', P.kind(k), 'lat', P.lat(k), 'lon', P.lon(k), 'outcome', "", 'errorId', "", 'errorMessage', "", ...
        'c1', NaN, 'c2', NaN, 'c3', NaN, 'c4', NaN, 'c5', NaN, 'c6', NaN, 'c7', NaN, 'c8', NaN, 'c9', NaN, 'c10', NaN, ...
        'nNaN', NaN, 'zmin', NaN, 'zmax', NaN, 'slopeMedian', NaN, 'slopeMax', NaN, 'mapLen', NaN, 'theoryLen', NaN, 'groundLen', NaN, 'routeLen', NaN, ...
        'viewPct', NaN, 'nWays', NaN, 'roadsAvailable', NaN, 'geojsonDiff', NaN, 'csvDiff', NaN, 'tifDiff', NaN, 'warnings', "", 'detail', "", 'filledPct', NaN);
    lastwarn('');
    log = "";
    terrOpts = {};
    if ismember('allowSea', P.Properties.VariableNames) && string(P.allowSea(k)) == "true", terrOpts = {'AllowOpenSea', true}; end
    try
        log = evalc("site = sitetwin.build(Center=[P.lat(k) P.lon(k)], Radius=2000, CacheDir=cacheDir, Verbose=true, RoadsOptions={'Endpoints', endpoints}, TerrainOptions=terrOpts);");
    catch err
        R.errorId = string(err.identifier);  R.errorMessage = string(strrep(err.message, newline, ' '));
        if any(R.errorId == noData) || (R.errorId == "sitetwin:boundary:badCoordinates" && contains(R.errorMessage, "antimeridian")), R.outcome = "no data, clear message"; else, R.outcome = "failure"; end
        appendRow(outFile, R);  fprintf('%s: %s (%s)\n', id, R.outcome, R.errorId);  pause(10);  continue
    end
    [~, wid] = lastwarn;  R.warnings = string(wid);
    R.filledPct = 0;  if isfield(site.terrain, 'filled'), R.filledPct = 100 * mean(site.terrain.filled(:)); end
    % refusals by a server
    lines = splitlines(string(log));
    cur = "";  ref = false;
    for q = 1:numel(lines)
        m = regexp(lines(q), 'querying (\S+)', 'tokens', 'once');
        if ~isempty(m), cur = string(m{1}); end
        if contains(lines(q), "failed") && contains(lines(q), ["429" "403" "Too Many" "too many" "rate" "Rate"])
            endpoints(endpoints == cur) = [];  ref = true;
            if isempty(endpoints), endpoints = ["https://overpass.private.coffee/api/interpreter" "https://overpass-api.de/api/interpreter"]; end
        end
    end
    if ref, refusals = refusals + 1;  pause(120);  if refusals >= 3, pause(1800);  refusals = 0; end, else, refusals = 0; end
    try
        R = checks(R, site, work, figDir, id);
    catch err
        R.outcome = "failure";  R.errorId = string(err.identifier);  R.errorMessage = "in checks: " + string(strrep(err.message, newline, ' '));
    end
    if R.outcome == "", R.outcome = ternary(all([R.c1 R.c2 R.c3 R.c4 R.c5 R.c6 R.c7 R.c8 R.c9] == 1), "success", "failure"); end
    appendRow(outFile, R);  fprintf('%s: %s\n', id, R.outcome);
    pause(10);
end
end

function R = checks(R, site, work, figDir, id)
b = site.boundary;  t = site.terrain;  L = site.layers;
[LO, LA] = meshgrid(t.lon, t.lat);
inB = inpolygon(LO, LA, b.ring(:, 2), b.ring(:, 1));
z = double(t.Z);  s = double(L.slope_deg.values);
R.nNaN = nnz(isnan(z(inB)) | isnan(s(inB)));  R.c1 = double(R.nNaN == 0);
R.zmin = min(z(inB));  R.zmax = max(z(inB));
R.c2 = double(R.zmin >= -450 && R.zmax <= 9000);
R.slopeMedian = median(s(inB), 'omitnan');  R.slopeMax = max(s(inB));
R.c3 = double(~any(isnan(s(inB))) && R.slopeMax < 90 && R.slopeMedian < 60);
r = sitetwin.length3d(site);
n = b.nVertices;  R.theoryLen = 2 * n * 2000 * sin(pi / n);  R.mapLen = r.map_length_m;
R.c4 = double(abs(R.mapLen - R.theoryLen) <= 1e-3 * R.theoryLen);
R.groundLen = r.length3d_m;  R.c5 = double(R.groundLen - R.mapLen >= 0);
T = site.route;  R.routeLen = T.s_m(end);
R.c6 = double(height(T) > 1 && abs(R.routeLen - R.mapLen) <= 1e-3 * R.mapLen);
v = sitetwin.viewshed(site, [R.lat R.lon], EyeHeightM=2, RangeM=1500);
R.viewPct = v.area_pct;  R.c7 = double(isfinite(v.area_pct) && v.area_pct >= 0 && v.area_pct <= 100);
R.nWays = numel(site.roads.ways);  R.roadsAvailable = double(site.roads.available);
R.c10 = 1;
% export and reading back
gj = fullfile(work, id + ".geojson");  cs = fullfile(work, id + ".csv");  tf = fullfile(work, id + "_elev.tif");
sitetwin.export(site, gj, Overwrite=true);  sitetwin.export(site, cs, Overwrite=true);  sitetwin.export(site, tf, Layer="elevation_m", Overwrite=true);
J = jsondecode(fileread(gj));
kinds = arrayfun(@(q) string(q.properties.kind), J.features);
cr = J.features(kinds == "route").geometry.coordinates;
cb = J.features(kinds == "boundary").geometry.coordinates;  cb = reshape(cb, [], size(cb, ndims(cb)));
dRoute = max(max(abs(cr(:, 1) - T.lon)), max(abs(cr(:, 2) - T.lat)));
dB = max(max(abs(sort(cb(:, 1)) - sort(b.ring(:, 2)))), max(abs(sort(cb(:, 2)) - sort(b.ring(:, 1)))));
R.geojsonDiff = max(dRoute, dB);
C = readtable(cs);  R.csvDiff = max(max(abs(C.lat - T.lat)), max(abs(C.lon - T.lon)));
A = readgeoraster(tf);  R.tifDiff = max(abs(double(A) - double(single(L.elevation_m.values))), [], 'all', 'omitnan');
R.c8 = double(R.geojsonDiff <= 1e-6 && R.csvDiff <= 1e-9 && R.tifDiff == 0 && size(A, 1) == size(z, 1));
% figure
f = sitetwin.view3d(site, Visible=false);
exportgraphics(f, fullfile(figDir, id + ".png"), 'Resolution', 100);  close(f);
R.c9 = double(isfile(fullfile(figDir, id + ".png")));
end

function appendRow(file, R)
T = struct2table(R);
if isfile(file), writetable(T, file, 'WriteMode', 'append', 'WriteVariableNames', false); else, writetable(T, file); end
end

function s = ternary(c, a, b)
if c, s = a; else, s = b; end
end
