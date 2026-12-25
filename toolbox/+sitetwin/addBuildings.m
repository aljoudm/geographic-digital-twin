function site = addBuildings(site, opts)
%ADDBUILDINGS  Building footprints from OpenStreetMap (Overpass), with a height for each: the height tag if there is one.
%
%   Syntax:
%   site = sitetwin.addBuildings(site)                    footprints in the boundary box plus 500 m
%   site = sitetwin.addBuildings(site, MarginM=1000, DefaultHeight=8)
%   site = sitetwin.addBuildings(site, BuildingsFile="saved.json")    a saved Overpass answer instead of the internet
%
%   Description:
%   Height of each building, in this order:
%     "tag"                       the OSM height tag (a number, metres; "12", "12.5", "12 m" are read)
%     "levels [ASSUMED 3 m/level]"   building:levels x LevelHeight (default 3 m): an ASSUMPTION
%     "default [ASSUMED]"         DefaultHeight (default 6 m): an ASSUMPTION, used when neither tag exists or the tag is not a number
%   Every assumed height is marked in height_source and counted; figures and the viewer print the count.
%   MaxAreaM2 (default Inf = nothing left out): footprints larger than this are not kept (a walled compound drawn as one polygon is not one building);
%   site.buildings.leftOut lists their ids and the note says how many.
%
%   Output site.buildings: footprints (struct array: id, lat, lon, height_m, height_source, kind), count, nTag,
%   nLevels, nDefault, bbox, available, fromCache, endpoint, default_height_m, level_height_m, attribution, note.
%   Footprints that are not closed or have fewer than 3 vertices are dropped. Only buildings mapped as ways are read:
%   buildings mapped as multipolygon relations (large or complex ones) are NOT included, and parts (building:part)
%   are not read. OpenStreetMap is incomplete in many places (in a desert it may hold no building at all).
%   If the server cannot be reached a warning is given and the list is empty (available=false).
%
%   Inputs:
%     site  site structure.
%     MarginM  metres, default 500: how far beyond the boundary box buildings are read.
%     DefaultHeight  metres, default 6: height used when a building has no height and no levels (assumed).
%     LevelHeight  metres per level, default 3 (assumed).
%     BuildingsFile  text, default "": a saved Overpass answer, so that nothing is downloaded.
%     MaxAreaM2  square metres, default Inf: larger footprints are left out.
%     CacheDir [text, default: sitetwin_cache in the temporary folder], Endpoints, MaxAttempts [count, 2], RetryPause [s, 3], Timeout [s, 60], UseCurl [true], Verbose [true]: download settings and messages.
%
%   Outputs:
%     site  the site with site.buildings: footprints (id, lat, lon, height_m, height_source, kind), count, nTag, nLevels, nDefault, leftOut, attribution, note.
%
%   Example:
%       site = sitetwin.addBuildings(site, MarginM=500);   % needs: internet
%       disp(site.buildings.nTag)
%
%   Limits:
%     Buildings that are mapped as multipolygon relations are not read. Assumed heights are marked as such. OpenStreetMap is made by volunteers and is not complete.
%
%   See also: sitetwin.addLines, sitetwin.viewshed, sitetwin.view3d
arguments
    site (1,1) struct
    opts.MarginM (1,1) double {mustBeNonnegative} = 500
    opts.DefaultHeight (1,1) double {mustBePositive} = 6
    opts.LevelHeight (1,1) double {mustBePositive} = 3
    opts.BuildingsFile (1,1) string = ""
    opts.MaxAreaM2 (1,1) double {mustBePositive} = Inf     % footprints larger than this are left out (a walled compound drawn as one polygon is not one building); the note says how many
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.Endpoints (1,:) string = ["https://overpass.private.coffee/api/interpreter" "https://overpass-api.de/api/interpreter"]
    opts.MaxAttempts (1,1) double = 2
    opts.RetryPause (1,1) double = 3
    opts.Timeout (1,1) double = 60
    opts.UseCurl (1,1) logical = true
    opts.Verbose (1,1) logical = true
end
ring = site.boundary.ring;  ky = 111195;
mLat = opts.MarginM / ky;  mLon = opts.MarginM / (ky * cosd(mean(ring(:, 1))));
bb = [min(ring(:,1)) - mLat, min(ring(:,2)) - mLon, max(ring(:,1)) + mLat, max(ring(:,2)) + mLon];
bb = round(bb * 1e5) / 1e5;

B.footprints = emptyFootprints();
B.count = 0;  B.nTag = 0;  B.nLevels = 0;  B.nDefault = 0;
B.bbox = bb;  B.available = false;  B.fromCache = false;  B.endpoint = "";
B.default_height_m = opts.DefaultHeight;  B.level_height_m = opts.LevelHeight;
B.attribution = sitetwin.internal.attribution("osm_buildings");
B.note = "";

if opts.BuildingsFile ~= ""
    if ~isfile(opts.BuildingsFile), error('sitetwin:addBuildings:input', 'BuildingsFile not found: %s', opts.BuildingsFile); end
    txt = sitetwin.internal.readText(opts.BuildingsFile);
    B.endpoint = "file: " + opts.BuildingsFile;
else
    q = sprintf('[out:json][timeout:180];way["building"](%.5f,%.5f,%.5f,%.5f);out geom tags;', bb(1), bb(2), bb(3), bb(4));
    if ~isfolder(opts.CacheDir), mkdir(opts.CacheDir); end
    cacheFile = fullfile(opts.CacheDir, sprintf('buildings_S%.5f_W%.5f_N%.5f_E%.5f.json', bb(1), bb(2), bb(3), bb(4)));
    if isfile(cacheFile) && dir(cacheFile).bytes > 0
        txt = sitetwin.internal.readText(cacheFile);  B.fromCache = true;
    else
        [txt, ep, lastMsg] = sitetwin.internal.overpassQuery(q, opts);
        if isempty(txt)
            warning('sitetwin:addBuildings:unavailable', ['Buildings could not be downloaded from any Overpass endpoint (%s). ' ...
                'Continuing with an EMPTY building list. Last error: %s'], strjoin(opts.Endpoints, ", "), lastMsg);
            B.note = "Buildings: the download failed; the list is empty.";
            site.buildings = B;  return
        end
        B.endpoint = ep;
        sitetwin.internal.writeText(cacheFile, txt);
    end
end
fp = parseBuildings(txt, opts.DefaultHeight, opts.LevelHeight);
nLeft = 0;
if isfinite(opts.MaxAreaM2) && ~isempty(fp)
    arM = zeros(numel(fp), 1);
    for q = 1:numel(fp), kx_ = ky * cosd(mean(fp(q).lat));  arM(q) = polyarea((fp(q).lon - mean(fp(q).lon)) * kx_, (fp(q).lat - mean(fp(q).lat)) * ky);  end
    big = arM > opts.MaxAreaM2;  nLeft = nnz(big);  B.leftOut = [fp(big).id]';  fp = fp(~big);
end
B.footprints = fp;
B.count = numel(fp);
src = strings(1, 0);  if ~isempty(fp), src = [fp.height_source]; end
B.nTag = nnz(src == "tag");  B.nLevels = nnz(startsWith(src, "levels"));  B.nDefault = nnz(startsWith(src, "default"));
B.available = true;
if B.count == 0
    B.note = "Buildings: none in OpenStreetMap inside the area (" + sprintf('%.4f..%.4f N, %.4f..%.4f E', bb(1), bb(3), bb(2), bb(4)) + ").";
else
    B.note = sprintf('Buildings: %d from OpenStreetMap; height from the tag for %d, ASSUMED for %d (levels x %g m: %d, default %g m: %d).', ...
        B.count, B.nTag, B.nLevels + B.nDefault, opts.LevelHeight, B.nLevels, opts.DefaultHeight, B.nDefault);
end
if nLeft > 0, B.note = string(B.note) + string(sprintf(' %d footprint(s) larger than %g m2 left out (a compound, not one building).', nLeft, opts.MaxAreaM2)); end
site.buildings = B;
a = string(site.attribution(:));
site.attribution = [a(a ~= B.attribution); B.attribution];
site = sitetwin.internal.recordStep(site, "addBuildings", opts);
end

function fp = parseBuildings(txt, defH, lvlH)
fp = emptyFootprints();
if isempty(txt), return, end
d = jsondecode(txt);
if ~isfield(d, 'elements'), error('sitetwin:addBuildings:badReply', 'No "elements" field.'); end
els = d.elements;  n = numel(els);
out = repmat(emptyFootprints(1), n, 1);  keep = false(n, 1);
for k = 1:n
    if iscell(els), e = els{k}; else, e = els(k); end
    if ~isfield(e, 'geometry') || ~isfield(e, 'tags') || ~isfield(e.tags, 'building'), continue, end
    g = e.geometry;  la = [g.lat]';  lo = [g.lon]';
    if numel(la) >= 4 && la(1) == la(end) && lo(1) == lo(end)
        la(end) = [];  lo(end) = [];
    else
        continue                                           % not a closed ring
    end
    if numel(la) < 3, continue, end
    [h, src] = heightOf(e.tags, defH, lvlH);
    out(k) = struct('id', e.id, 'lat', la, 'lon', lo, 'height_m', h, 'height_source', src, 'kind', string(e.tags.building));
    keep(k) = true;
end
fp = out(keep);
end

function [h, src] = heightOf(tags, defH, lvlH)
h = NaN;
if isfield(tags, 'height')
    tok = regexp(strtrim(char(string(tags.height))), '^(\d+(?:[.,]\d+)?)\s*(?:m|meters?|metres?)?$', 'tokens', 'once');
    if ~isempty(tok)
        h = str2double(strrep(tok{1}, ',', '.'));
        if ~(h > 0 && h < 1000), h = NaN; end
    end
end
if ~isnan(h), src = "tag"; return, end
if isfield(tags, 'x_building_levels'), lv = tags.x_building_levels; elseif isfield(tags, 'building_levels'), lv = tags.building_levels; else, lv = []; end
if ~isempty(lv)
    v = str2double(strrep(char(string(lv)), ',', '.'));
    if isfinite(v) && v > 0 && v < 200
        h = v * lvlH;  src = sprintf("levels [ASSUMED %g m/level]", lvlH);  return
    end
end
h = defH;  src = "default [ASSUMED]";
end

function s = emptyFootprints(varargin)
s = struct('id', 0, 'lat', zeros(0, 1), 'lon', zeros(0, 1), 'height_m', NaN, 'height_source', "", 'kind', "");
if nargin == 0, s = s(false); end
end
