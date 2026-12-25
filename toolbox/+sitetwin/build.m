function site = build(opts)
%BUILD  Build the geographic model of a place from its location.
%   site = sitetwin.build(Center=[lat lon], Radius=3000)     circle of Radius metres
%   site = sitetwin.build(Boundary="my_site.csv")             columns lat, lon (header optional)
%   site = sitetwin.build(Boundary=ringNx2)
%
%   Steps: boundary -> terrain (Copernicus GLO-30) -> roads (OpenStreetMap) -> layers -> route.
%   Everything downloaded is cached in CacheDir (default: a folder in tempdir).
%
%   Options
%     MarginDeg     terrain context around the boundary box [deg] (default 0.05)
%     RoadSearchM   roads are taken this far [m] beyond the terrain grid, and the terrain margin is at least
%                   this wide (default 3000)
%     RoadClasses   "major" (default), "all", or a list of highway values
%     RoadsFile     a saved Overpass JSON to use instead of the internet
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
%   Example:
%       site = sitetwin.build(Center=[24.94 45.99], Radius=3000);   % needs: internet
%       f = sitetwin.view3d(site);
%
%   See also: sitetwin.boundary, sitetwin.terrain, sitetwin.save, sitetwin.view3d
arguments
    opts.Boundary = []
    opts.Center (1,:) double = []
    opts.Radius double = []
    opts.NPoints (1,1) double = 72
    opts.MarginDeg (1,1) double {mustBeNonnegative} = 0.05
    opts.RoadSearchM (1,1) double {mustBePositive} = 3000
    opts.RoadClasses (1,:) string = "major"
    opts.RoadsFile (1,1) string = ""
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
rd = sitetwin.roads(rbb, 'Classes', opts.RoadClasses, 'RoadsFile', opts.RoadsFile, 'CacheDir', opts.CacheDir, 'Verbose', v, opts.RoadsOptions{:});
say(v, t0, 'roads: %d ways, available=%d, classes=%s', numel(rd.ways), rd.available, rd.classes);

L = sitetwin.layers(t, rd, MaxRoadDistM=opts.MaxRoadDistM);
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

