function site = build(opts)
%BUILD  Build the geographic model of a place from its location.
%
%   Syntax:
%   site = sitetwin.build(Center=[lat lon], Radius=3000)     circle of Radius metres
%   site = sitetwin.build(Boundary="my_site.csv")             columns lat, lon (header optional)
%   site = sitetwin.build(Boundary=ringNx2)
%
%   Description:
%   Steps: boundary -> terrain (Copernicus GLO-30) -> roads (OpenStreetMap) -> layers -> route.
%   Everything downloaded is cached in CacheDir (default: a folder in tempdir).
%
%   Options
%     MarginDeg     terrain context around the boundary box [deg] (default 0.05)
%     RoadSearchM   roads are taken this far [m] beyond the terrain grid, and the terrain margin is at least
%                   this wide (default 3000)
%     RoadClasses   "major" (default), "all", or a list of highway values
%     RoadsFile     a saved Overpass JSON to use instead of the internet
%     Roads         false: build without roads (no road download, no road_dist_m layer); add them later with sitetwin.addRoads
%     MaxRoadDistM cap [m] for the road_dist_m layer (default Inf: none)
%     RouteStep     distance between route points [m] (default 20)
%     NPoints       vertices of a Center/Radius circle (default 72)
%     CacheDir      download cache
%     TerrainOptions, RoadsOptions   cell arrays of extra name-value pairs for terrain and roads
%     Verbose       print progress (default true)
%
%   site fields: boundary, terrain, roads, layers, zones (empty: zones are optional and not computed here),
%   route (table), attribution, options.
%
%   Inputs:
%     Center, Radius, NPoints  as for sitetwin.boundary: a circle ...
%     Boundary  ... or your own boundary (file or matrix).
%     MarginDeg  degrees, default 0.05: margin of the terrain around the boundary.
%     RoadSearchM  metres, default 3000: roads are read this far outside the terrain.
%     RoadClasses  "major" (default), "all" or a list of OpenStreetMap highway classes.
%     RoadsFile  text, default "": a saved Overpass answer (no download).
%     Roads  true (default) or false: false builds without roads, which are then added later with sitetwin.addRoads.
%     MaxRoadDistM  metres, default Inf: upper limit of the road distance layer.
%     RouteStep  metres, default 20: spacing of the route points.
%     TerrainOptions, RoadsOptions  cell arrays of name-value pairs for sitetwin.terrain and sitetwin.roads (for example your own TerrainFile).
%     CacheDir, Verbose: as for the other download functions.
%
%   Outputs:
%     site  structure: boundary, terrain, roads, layers (elevation_m [m], slope_deg [deg], road_dist_m [m]), zones (empty), route (table), attribution, options, provenance.
%
%   Example:
%       site = sitetwin.build(Center=[24.94 45.99], Radius=3000);   % needs: internet
%       f = sitetwin.view3d(site);
%
%   Limits:
%     Needs the internet the first time (terrain tiles, roads) unless you give TerrainOptions with a file and RoadsFile. The first build can take minutes. Terrain from 86 degrees south to 86 degrees north for the Copernicus tiles; above 50 degrees the east-west spacing of the source is coarser and is resampled (no added detail, see sitetwin.terrain); beyond 86 degrees the build stops with sitetwin:terrain:highLatitude. It also stops, with a clear message, over open sea (no tile) and where the circle crosses the 180th meridian. Roads may be missing where OpenStreetMap has none (12 of 65 places); the build says so. Sea: a terrain tile that is entirely sea (shown by the official tile lists) is filled with 0 m with a warning; an area that is entirely sea needs TerrainOptions={'AllowOpenSea',true} (see sitetwin.terrain, docs/howto/place_at_sea.md).
%
%   See also: sitetwin.addRoads, sitetwin.boundary, sitetwin.terrain, sitetwin.save, sitetwin.view3d
arguments
    opts.Boundary = []
    opts.Center (1,:) double = []
    opts.Radius double = []
    opts.NPoints (1,1) double = 72
    opts.MarginDeg (1,1) double {mustBeNonnegative} = 0.05
    opts.RoadSearchM (1,1) double {mustBePositive} = 3000
    opts.RoadClasses (1,:) string = "major"
    opts.RoadsFile (1,1) string = ""
    opts.Roads (1,1) logical = true
    opts.MaxRoadDistM (1,1) double {mustBePositive} = Inf
    opts.RouteStep (1,1) double {mustBePositive} = 20
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.TerrainOptions (1,:) cell = {}
    opts.RoadsOptions (1,:) cell = {}
    opts.Verbose (1,1) logical = true
end
v = opts.Verbose;
t0 = tic;
if ~isempty(opts.Center)
    b = sitetwin.boundary(Center=opts.Center, Radius=opts.Radius, NPoints=opts.NPoints);
else
    b = sitetwin.boundary(Boundary=opts.Boundary);
end
say(v, t0, 'boundary: %d vertices, %.3f km, %.3f km2', b.nVertices, b.length_km, b.area_km2);

t = sitetwin.terrain(b, 'MarginDeg', opts.MarginDeg, 'RoadSearchM', opts.RoadSearchM, 'CacheDir', opts.CacheDir, 'Verbose', v, opts.TerrainOptions{:});
say(v, t0, 'terrain: %dx%d cells, %.0f..%.0f m, %d tile(s), %d downloaded', size(t.Z), min(t.Z(:)), max(t.Z(:)), numel(t.tiles), t.nDownloaded);

ky = 111195;
mLat = opts.RoadSearchM / ky;
mLon = opts.RoadSearchM / (ky * cosd(min(max(abs(t.bbox([1 3]))), 89.9)));
rbb = [t.bbox(1) - mLat, t.bbox(2) - mLon, t.bbox(3) + mLat, t.bbox(4) + mLon];
if opts.Roads
    say(v, t0, 'roads: asking OpenStreetMap (a busy server can take a minute; Roads=false builds without roads, sitetwin.addRoads adds them later)');
    rd = sitetwin.roads(rbb, 'Classes', opts.RoadClasses, 'RoadsFile', opts.RoadsFile, 'CacheDir', opts.CacheDir, 'Verbose', v, opts.RoadsOptions{:});
    say(v, t0, 'roads: %d ways, available=%d, classes=%s', numel(rd.ways), rd.available, rd.classes);
    L = sitetwin.layers(t, rd, MaxRoadDistM=opts.MaxRoadDistM);
else
    rd = struct('ways', sitetwin.internal.parseWays(''), 'bbox', rbb, 'classes', "not requested", 'available', false, 'fromCache', false, ...
        'endpoint', "not requested (Roads=false)", 'attribution', sitetwin.internal.attribution("osm"), 'dataDate', "");
    say(v, t0, 'roads: left out (Roads=false); use sitetwin.addRoads to add them');
    L = sitetwin.layers(t, [], MaxRoadDistM=opts.MaxRoadDistM);
end
say(v, t0, 'layers: %s', strjoin(string(fieldnames(L))', ', '));

T = sitetwin.route(b, t, L, Step=opts.RouteStep);
say(v, t0, 'route: %d points, %.3f km', height(T), T.s_m(end) / 1e3);

site.boundary = b;
site.terrain = t;
site.roads = rd;
site.layers = L;
site.zones = [];
site.route = T;
att = t.attribution;
if rd.available && ~isempty(rd.ways), att = [att; rd.attribution]; end
site.attribution = att;
site.options = rmfield(opts, intersect(fieldnames(opts), {'Boundary'}));
site.options.Boundary = opts.Boundary;      % the matrix or the file name, so that the build can be repeated from the options
site.provenance = struct('toolboxVersion', string(sitetwin.about().version), 'matlabRelease', string(matlabRelease.Release), ...
    'terrain', struct('source', t.attribution, 'tiles', string(t.tiles)), ...
    'roads', struct('source', string(rd.endpoint), 'osmDataDate', string(rd.dataDate), 'fromCache', rd.fromCache), 'steps', {{}});
end

function say(v, t0, fmt, varargin)
if v, fprintf('sitetwin.build [%5.1f s] %s\n', toc(t0), sprintf(fmt, varargin{:})); end
end

