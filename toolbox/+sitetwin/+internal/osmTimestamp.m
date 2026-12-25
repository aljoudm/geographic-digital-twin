function d = osmTimestamp(txt)
%OSMTIMESTAMP  The date of the OpenStreetMap data in an Overpass answer (timestamp_osm_base), or "" if the answer has none.
t = regexp(char(txt), '"timestamp_osm_base"\s*:\s*"([^"]+)"', 'tokens', 'once');
if isempty(t), d = ""; else, d = string(t{1}); end
end
