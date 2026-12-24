function r = roads(region, opts)
%ROADS  Roads inside a bounding box from OpenStreetMap (Overpass API), with a download cache.
%   r = sitetwin.roads([S W N E])                    main roads only (default)
%   r = sitetwin.roads(b, Margin=0.05)               b from sitetwin.boundary; Margin [deg] widens the box
%   r = sitetwin.roads(bb, Classes="all")            every highway=* way
%   r = sitetwin.roads(bb, Classes=["primary" "track"])
%
%   Classes="major" (default) means motorway, trunk, primary, secondary, tertiary and their *_link ways.
%   Ways that cross the box edge are returned whole (they are not clipped).
%
%   If the server cannot be reached (after retries on every endpoint) a warning
%   (sitetwin:roads:unavailable) is issued and the road list is EMPTY; nothing is thrown.
%
%   Output: ways (struct array with id, class, lat, lon), bbox, classes, available,
%   fromCache, endpoint, attribution.
arguments
    region
    opts.Classes (1,:) string = "major"
    opts.Margin (1,1) double {mustBeNonnegative} = 0
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.Endpoints (1,:) string = ["https://overpass-api.de/api/interpreter" "https://overpass.kumi.systems/api/interpreter"]
    opts.MaxAttempts (1,1) double = 4        % per endpoint; the public servers often answer 502/504 first
    opts.RetryPause (1,1) double = 10        % seconds; waits RetryPause*attempt (10, 20, 30 s)
    opts.Timeout (1,1) double = 200
    opts.Verbose (1,1) logical = true
end
major = ["motorway" "trunk" "primary" "secondary" "tertiary" ...
         "motorway_link" "trunk_link" "primary_link" "secondary_link" "tertiary_link"];
bb = sitetwin.internal.toBBox(region);
bb = [bb(1) - opts.Margin, bb(2) - opts.Margin, bb(3) + opts.Margin, bb(4) + opts.Margin];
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

if ~isfolder(opts.CacheDir), mkdir(opts.CacheDir); end
cacheFile = fullfile(opts.CacheDir, sprintf('roads_%s_S%.5f_W%.5f_N%.5f_E%.5f.json', tag, bb(1), bb(2), bb(3), bb(4)));

r.ways = emptyWays();
r.bbox = bb;
r.classes = tag;
r.available = false;
r.fromCache = false;
r.endpoint = "";
r.attribution = sitetwin.internal.attribution("osm");

if isfile(cacheFile) && dir(cacheFile).bytes > 0
    txt = fileread(cacheFile, 'Encoding', 'UTF-8');
    r.fromCache = true;
else
    [txt, ep, lastMsg] = queryOverpass(q, opts);
    if isempty(txt)
        warning('sitetwin:roads:unavailable', ...
            ['Roads could not be downloaded from any Overpass endpoint (%s). Continuing with an EMPTY road list; ' ...
             'the risk score will use slope only. Last error: %s'], strjoin(opts.Endpoints, ", "), lastMsg);
        return
    end
    r.endpoint = ep;
    fid = fopen(cacheFile, 'w', 'n', 'UTF-8');  fwrite(fid, txt);  fclose(fid);
end
r.ways = parseWays(txt);
r.available = true;
end

function [txt, ep, lastMsg] = queryOverpass(q, opts)
txt = '';  ep = "";  lastMsg = "";
wo = weboptions('Timeout', opts.Timeout, 'UserAgent', sitetwin.internal.userAgent(), ...
    'HeaderFields', {'Accept' '*/*'}, 'ContentType', 'text');
for e = 1:numel(opts.Endpoints)
    for a = 1:opts.MaxAttempts
        try
            if opts.Verbose
                fprintf('sitetwin: querying %s (attempt %d of %d)\n', opts.Endpoints(e), a, opts.MaxAttempts);
            end
            t = webwrite(opts.Endpoints(e), 'data', q, wo);
            dd = jsondecode(t);
            if isfield(dd, 'remark') && contains(string(dd.remark), ["runtime error" "timed out" "out of memory"], 'IgnoreCase', true)
                error('sitetwin:roads:serverRemark', 'Server remark: %s', string(dd.remark));
            end
            if ~isfield(dd, 'elements')
                error('sitetwin:roads:badReply', 'Reply has no "elements" field.');
            end
            txt = t;  ep = opts.Endpoints(e);
            return
        catch err
            lastMsg = string(err.message);
            if opts.Verbose
                fprintf('sitetwin:   attempt %d failed: %s\n', a, strtrim(strrep(err.message, newline, ' ')));
            end
            if a < opts.MaxAttempts, pause(opts.RetryPause * a); end
        end
    end
end
end

function ways = parseWays(txt)
d = jsondecode(txt);
els = d.elements;
ways = emptyWays();
n = numel(els);
if n == 0, return, end
ways = repmat(emptyWays1(), n, 1);
keep = false(n, 1);
for k = 1:n
    if iscell(els), e = els{k}; else, e = els(k); end
    if ~isfield(e, 'geometry') || ~isfield(e, 'tags') || ~isfield(e.tags, 'highway'), continue, end
    g = e.geometry;
    ways(k).id = e.id;
    ways(k).class = string(e.tags.highway);
    ways(k).lat = [g.lat]';
    ways(k).lon = [g.lon]';
    keep(k) = true;
end
ways = ways(keep);
end

function w = emptyWays()
w = repmat(emptyWays1(), 0, 1);
end

function w = emptyWays1()
w = struct('id', 0, 'class', "", 'lat', zeros(0, 1), 'lon', zeros(0, 1));
end
