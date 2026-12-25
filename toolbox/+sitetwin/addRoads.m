function site = addRoads(site, opts)
%ADDROADS  Add the roads (OpenStreetMap) to a site that was built without them, and make the road distance layer.
%
%   Syntax:
%   site = sitetwin.addRoads(site)
%   site = sitetwin.addRoads(site, RoadsFile="roads.json")     a saved Overpass answer, no internet
%
%   Description:
%   Use it after sitetwin.build(..., Roads=false), which is quick because it does not wait for the road server. The result is
%   the same as a build with roads: the same road list, the same road_dist_m layer and the same route table (with the column
%   road_dist_m). It also works on a site that has roads already: they are replaced. Run it before sitetwin.addZones: zones are
%   made from the layers and the route, and a site with zones is refused.
%
%   Inputs:
%     site  site structure made by sitetwin.build.
%     Classes  "major" (default: the classes the site was built with), "all" or a list of OpenStreetMap highway classes.
%     RoadsFile  text, default "": a saved Overpass answer (no download).
%     MaxRoadDistM  metres, default: the value the site was built with: upper limit of the road distance layer.
%     MarginM  metres, default: RoadSearchM of the build: roads are read this far beyond the terrain grid.
%     CacheDir, Endpoints, MaxAttempts, RetryPause, Timeout, UseCurl, Verbose: as for sitetwin.roads.
%
%   Outputs:
%     site  the site with site.roads, the layer road_dist_m [m], the column road_dist_m of site.route and the credit of OpenStreetMap.
%
%   Example:
%       site = sitetwin.build(Center=[24.94 45.99], Radius=3000, Roads=false);   % needs: internet
%       site = sitetwin.addRoads(site);                                           % needs: internet
%
%   Limits:
%     If no server answers, a warning is given and the site keeps no roads. OpenStreetMap is made by volunteers and is not complete.
%
%   See also: sitetwin.build, sitetwin.roads, sitetwin.layers
arguments
    site (1,1) struct
    opts.Classes (1,:) string = string.empty
    opts.RoadsFile (1,1) string = ""
    opts.MaxRoadDistM (1,1) double = NaN
    opts.MarginM (1,1) double = NaN
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.Endpoints (1,:) string = ["https://overpass.private.coffee/api/interpreter" "https://overpass-api.de/api/interpreter"]
    opts.MaxAttempts (1,1) double = 2
    opts.RetryPause (1,1) double = 3
    opts.Timeout (1,1) double = 60
    opts.UseCurl (1,1) logical = true
    opts.Verbose (1,1) logical = true
end
if ~isempty(site.zones)
    error('sitetwin:addRoads:zones', 'The site has zones. Add the roads before sitetwin.addZones (zones are made from the layers and the route).');
end
so = site.options;
cls = opts.Classes;       if isempty(cls), cls = so.RoadClasses; end
cap = opts.MaxRoadDistM;  if isnan(cap), cap = so.MaxRoadDistM; end
mar = opts.MarginM;       if isnan(mar), mar = so.RoadSearchM; end
t = site.terrain;
ky = 111195;
mLat = mar / ky;
mLon = mar / (ky * cosd(min(max(abs(t.bbox([1 3]))), 89.9)));
rbb = [t.bbox(1) - mLat, t.bbox(2) - mLon, t.bbox(3) + mLat, t.bbox(4) + mLon];
rd = sitetwin.roads(rbb, 'Classes', cls, 'RoadsFile', opts.RoadsFile, 'CacheDir', opts.CacheDir, 'Endpoints', opts.Endpoints, ...
    'MaxAttempts', opts.MaxAttempts, 'RetryPause', opts.RetryPause, 'Timeout', opts.Timeout, 'UseCurl', opts.UseCurl, 'Verbose', opts.Verbose);
if ~rd.available, return, end                                    % the warning came from sitetwin.roads; the site stays as it was
L = sitetwin.layers(t, rd, MaxRoadDistM=cap);
if isfield(L, 'road_dist_m')
    site.layers.road_dist_m = L.road_dist_m;
elseif isfield(site.layers, 'road_dist_m')
    site.layers = rmfield(site.layers, 'road_dist_m');
end
site.roads = rd;
keep = struct('elevation_m', site.layers.elevation_m, 'slope_deg', site.layers.slope_deg);
if isfield(site.layers, 'road_dist_m'), keep.road_dist_m = site.layers.road_dist_m; end
site.route = sitetwin.route(site.boundary, t, keep, Step=so.RouteStep);
att = string(site.attribution(:));
a = string(rd.attribution(:));
if ~isempty(rd.ways) && ~all(ismember(a, att)), att = [att; a]; end
site.attribution = att;
site.provenance.roads = struct('source', string(rd.endpoint), 'osmDataDate', string(rd.dataDate), 'fromCache', rd.fromCache);
site = sitetwin.internal.recordStep(site, "addRoads", struct('Classes', cls, 'RoadsFile', opts.RoadsFile, 'MaxRoadDistM', cap, 'MarginM', mar));
end
