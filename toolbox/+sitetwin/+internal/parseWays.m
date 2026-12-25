function ways = parseWays(txt)
%PARSEWAYS  Ways from an Overpass JSON answer (out geom tags). parseWays('') gives the empty list.
%   Fields: id, class (highway value), name (OSM name tag or ""), lat, lon (column vectors).
ways = repmat(oneWay(), 0, 1);
if isempty(txt), return, end
d = jsondecode(txt);
if ~isfield(d, 'elements'), error('sitetwin:parseWays:badReply', 'No "elements" field.'); end
els = d.elements;
n = numel(els);
if n == 0, return, end
ways = repmat(oneWay(), n, 1);
keep = false(n, 1);
for k = 1:n
    if iscell(els), e = els{k}; else, e = els(k); end
    if ~isfield(e, 'geometry') || ~isfield(e, 'tags') || ~isfield(e.tags, 'highway'), continue, end
    g = e.geometry;
    ways(k).id = e.id;
    ways(k).class = string(e.tags.highway);
    if isfield(e.tags, 'name'), ways(k).name = string(e.tags.name); end
    ways(k).lat = [g.lat]';
    ways(k).lon = [g.lon]';
    keep(k) = true;
end
ways = ways(keep);
end

function w = oneWay()
w = struct('id', 0, 'class', "", 'name', "", 'lat', zeros(0, 1), 'lon', zeros(0, 1));
end
