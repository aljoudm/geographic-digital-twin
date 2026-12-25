function r = roads(region, opts)
%ROADS  Roads inside a bounding box from OpenStreetMap (Overpass API), with a download cache.
%
%   Syntax:
%   r = sitetwin.roads([S W N E])                    main roads only (default)
%   r = sitetwin.roads(b, MarginDeg=0.05)               b from sitetwin.boundary; MarginDeg [deg] widens the box
%   r = sitetwin.roads(bb, Classes="all")            every highway=* way
%   r = sitetwin.roads(bb, Classes=["primary" "track"])
%   r = sitetwin.roads(bb, RoadsFile="saved.json")   read a saved Overpass JSON instead of the internet
%
%   Description:
%   Classes="major" (default) means motorway, trunk, primary, secondary, tertiary and their *_link ways.
%   Ways that cross the box edge are returned whole (they are not clipped).
%
%   RoadsFile: a JSON file saved from an Overpass "out geom tags;" answer (for example a file in the
%   cache folder). Nothing is downloaded. The ways are not clipped to the box, but the Classes filter is
%   applied (use Classes="all" to keep everything in the file).
%
%   Endpoints are tried in order (default: overpass.private.coffee, then overpass-api.de); each attempt that
%   fails with an error answer is repeated at once with the system curl. If the server cannot be reached
%   (default 2 attempts per endpoint, 60 s timeout) a warning (sitetwin:roads:unavailable) is issued and the road list is EMPTY; nothing is
%   thrown.
%
%   Output: ways (struct array with id, class, name, lat, lon), bbox, classes, available,
%   fromCache, endpoint, attribution.
%
%   Inputs:
%     region  [S W N E] in degrees, or a boundary or terrain structure.
%     Classes  "major" (default), "all" or a list of highway classes.
%     MarginDeg  degrees, default 0.
%     RoadsFile  text, default "": a saved Overpass answer.
%     CacheDir [text, default: sitetwin_cache in the temporary folder], Endpoints, MaxAttempts [count, 2], RetryPause [s, 3], Timeout [s, 60], TotalTimeout [s, 240], UseCurl [true], Verbose [true]: download settings and messages.
%
%   Outputs:
%     r  structure: ways (id, class, name, lat, lon), bbox, classes, available, fromCache, endpoint, dataDate (date of the OpenStreetMap data), attribution.
%
%   Example:
%       r = sitetwin.roads(site.terrain.bbox);   % needs: internet
%       disp(height(r.ways))
%
%   Limits:
%     If no server answers, a warning is given and the road list is empty (available = false). OpenStreetMap is not complete.
%
%   See also: sitetwin.layers, sitetwin.addLines, sitetwin.build
arguments
    region
    opts.Classes (1,:) string = "major"
    opts.MarginDeg (1,1) double {mustBeNonnegative} = 0
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.RoadsFile (1,1) string = ""
    % Public instances from the OpenStreetMap wiki (Overpass_API, checked 24 Dec 2026): private.coffee states
    % "no rate limit, no key"; overpass-api.de is the main server (fair use). A dead server costs seconds:
    % an error answer is immediate, a silent one costs Timeout.
    opts.Endpoints (1,:) string = ["https://overpass.private.coffee/api/interpreter" "https://overpass-api.de/api/interpreter"]
    opts.MaxAttempts (1,1) double = 2        % per endpoint
    opts.RetryPause (1,1) double = 3         % seconds; waits RetryPause*attempt
    opts.Timeout (1,1) double = 60
    opts.TotalTimeout (1,1) double = 240      % seconds for all attempts together; then the roads are given up with a message (the old worst case was about 250 s)
    opts.UseCurl (1,1) logical = true        % after a failed attempt, retry the same query with the system curl
    opts.Verbose (1,1) logical = true
end
major = ["motorway" "trunk" "primary" "secondary" "tertiary" ...
         "motorway_link" "trunk_link" "primary_link" "secondary_link" "tertiary_link"];
bb = sitetwin.internal.toBBox(region);
bb = [bb(1) - opts.MarginDeg, bb(2) - opts.MarginDeg, bb(3) + opts.MarginDeg, bb(4) + opts.MarginDeg];
bb = [max(bb(1), -90) max(bb(2), -180) min(bb(3), 90) min(bb(4), 180)];
bb = round(bb * 1e5) / 1e5;                                  % same numbers in the query and in the cache name

cls = lower(opts.Classes);
if isscalar(cls) && cls == "major"
    list = major;  tag = "major";
elseif isscalar(cls) && cls == "all"
    list = strings(1, 0);  tag = "all";
else
    if any(cellfun(@(s) isempty(regexp(s, '^[a-z_]+$', 'once')), cellstr(cls)))
        error('sitetwin:roads:input', 'Classes must be "major", "all" or highway values such as "primary" or "service" (letters and underscores).');
    end
    list = unique(cls);  tag = "c" + string(sitetwin.internal.djb2(strjoin(list, ",")));
end
if isempty(list)
    filt = '["highway"]';
else
    filt = ['["highway"~"^(' char(strjoin(list, "|")) ')$"]'];
end
q = sprintf('[out:json][timeout:180];way%s(%.5f,%.5f,%.5f,%.5f);out geom tags;', filt, bb(1), bb(2), bb(3), bb(4));

r.ways = sitetwin.internal.parseWays('');
r.bbox = bb;
r.classes = tag;
r.available = false;
r.fromCache = false;
r.endpoint = "";
r.attribution = sitetwin.internal.attribution("osm");
r.dataDate = "";

if opts.RoadsFile ~= ""
    if ~isfile(opts.RoadsFile)
        error('sitetwin:roads:input', 'RoadsFile not found: %s', opts.RoadsFile);
    end
    txt = sitetwin.internal.readText(opts.RoadsFile);
    r.endpoint = "file: " + opts.RoadsFile;
    try
        r.ways = sitetwin.internal.parseWays(txt);
    catch err
        error('sitetwin:roads:input', 'RoadsFile %s is not an Overpass JSON answer with elements (%s).', opts.RoadsFile, err.message);
    end
    if ~isempty(list) && ~isempty(r.ways)
        r.ways = r.ways(ismember([r.ways.class], list));
    end
    r.dataDate = sitetwin.internal.osmTimestamp(txt);
    r.available = true;
    return
end

if ~isfolder(opts.CacheDir), mkdir(opts.CacheDir); end
cacheFile = fullfile(opts.CacheDir, sprintf('roads_%s_S%.5f_W%.5f_N%.5f_E%.5f.json', tag, bb(1), bb(2), bb(3), bb(4)));
if isfile(cacheFile) && dir(cacheFile).bytes > 0
    txt = sitetwin.internal.readText(cacheFile);
    r.fromCache = true;
else
    [txt, ep, lastMsg] = sitetwin.internal.overpassQuery(q, opts);
    if isempty(txt)
        warning('sitetwin:roads:unavailable', ...
            ['Roads could not be downloaded from any Overpass endpoint (%s). Continuing with an EMPTY road list: ' ...
             'no road-distance layer can be made. Last error: %s. Build without roads with Roads=false and add them later with sitetwin.addRoads, or give a saved answer with RoadsFile.'], strjoin(opts.Endpoints, ", "), lastMsg);
        return
    end
    r.endpoint = ep;
    sitetwin.internal.writeText(cacheFile, txt);
end
r.ways = sitetwin.internal.parseWays(txt);
r.dataDate = sitetwin.internal.osmTimestamp(txt);
r.available = true;
end
