function L = layers(terrain, roads, opts)
%LAYERS  Built-in layers on the terrain grid: elevation, slope and distance to the nearest road.
%
%   Syntax:
%   L = sitetwin.layers(terrain, roads)
%   L = sitetwin.layers(terrain, roads, MaxRoadDistM=3000, Step=5)
%
%   Description:
%   L is a struct; each field is one layer with the fields
%     name, unit, values (same size as terrain.Z), origin ("derived"), description.
%   Layers: elevation_m [m], slope_deg [deg], road_dist_m [m] (only if there are roads), sea_filled [1] (only if terrain tiles were filled with sea level: 1 where the
%   height is not measured but set to 0 m).
%   These are facts about the place: no weights, no scaling, no smoothing.
%
%   slope_deg    atand(hypot(dz/dx, dz/dy)) from central differences. The grid spacing in metres is
%                111195 m per degree of latitude and 111195*cosd(lat0) per degree of longitude, lat0 = middle
%                of the grid (a flat local frame on a sphere, the same constants as the original code).
%   road_dist_m  distance in metres from every grid cell to the nearest road, in the same flat frame.
%                Roads are sampled every Step metres (default 5), so the distance is exact to within Step/2.
%                Roads outside the grid are used as they are (a road just outside the grid is the nearest
%                road for the cells next to it); nothing is clamped to the grid edge. The distance is only as
%                complete as the road list: a cell whose nearest road lies outside the downloaded area gets
%                a distance that is too large. Such cells are flagged: L.road_dist_m.upper_bound is a logical grid,
%                true where the value is larger than the distance to the edge of the searched road area (a closer
%                road may exist outside, the value is an upper bound). MaxRoadDistM (default Inf = no cap) limits the value.
%                If roads is empty or missing, the layer is not made (a warning is given if roads was passed).
%
%   Inputs:
%     terrain  terrain structure (from sitetwin.terrain).
%     roads  road structure from sitetwin.roads, default none.
%     MaxRoadDistM  metres, default Inf: cap of the road distance.
%     Step  default 5.
%
%   Outputs:
%     L  structure with one field per layer: name, unit, values (same size as terrain.Z), origin, description. Layers: elevation_m [m], slope_deg [deg], road_dist_m [m] (only with roads), sea_filled [1] (only with filled sea tiles).
%
%   Example:
%       L = sitetwin.layers(site.terrain, site.roads);
%       disp(fieldnames(L))
%
%   Limits:
%     Facts about the place: no weights, no scaling, no smoothing. The road distance is the distance to the nearest mapped road; a road that is not mapped is not counted.
%
%   See also: sitetwin.addLayer, sitetwin.route, sitetwin.roads
arguments
    terrain (1,1) struct
    roads = []
    opts.MaxRoadDistM (1,1) double {mustBePositive} = Inf
    opts.Step (1,1) double {mustBePositive} = 5
end
ky = 111195;
Z = double(terrain.Z);  lat = terrain.lat(:);  lon = terrain.lon(:)';
[nr, nc] = size(Z);
if nr < 3 || nc < 3
    error('sitetwin:layers:input', 'The terrain grid is too small (%dx%d); at least 3x3 is needed for a slope.', nr, nc);
end
lat0 = mean([lat(1) lat(end)]);  lon0 = mean([lon(1) lon(end)]);
kx = ky * cosd(lat0);
dLat = abs(lat(1) - lat(end)) / (nr - 1);  dLon = abs(lon(end) - lon(1)) / (nc - 1);
dyM = dLat * ky;  dxM = dLon * kx;

L.elevation_m = mkLayer('elevation_m', 'm', terrain.Z, ...
    'Terrain height from the Copernicus DEM GLO-30 (a surface model: it includes buildings and trees).');

[gx, gy] = gradient(Z, dxM, dyM);
L.slope_deg = mkLayer('slope_deg', 'deg', atand(hypot(gx, gy)), ...
    sprintf(['Slope from central differences on the %.0f m x %.0f m grid (flat local frame: %d m per degree of latitude, ' ...
             'x cos(lat0) per degree of longitude, lat0 = %.4f).'], dxM, dyM, ky, lat0));

if isfield(terrain, 'filled')
    L.sea_filled = mkLayer('sea_filled', '1', double(terrain.filled), ...
        'Cells whose height is not measured: the tile is entirely sea and the height was set to 0 m (sea level). 1 = filled, 0 = measured. Slope and visible area there describe a flat sea surface, not terrain.');
end

hasRoadsArg = ~isempty(roads);
if hasRoadsArg && isstruct(roads) && isfield(roads, 'ways') && ~isempty(roads.ways)
    D = roadDistance(roads.ways, lat, lon, lat0, lon0, kx, ky, opts.Step, opts.MaxRoadDistM);
    if isinf(opts.MaxRoadDistM), capTxt = 'no cap'; else, capTxt = sprintf('capped at %g m', opts.MaxRoadDistM); end
    present = strjoin(unique([roads.ways.class]), ',');
    L.road_dist_m = mkLayer('road_dist_m', 'm', D, ...
        sprintf(['Distance to the nearest road, %s. Road classes requested: %s; present: %s. Roads taken from the area ' ...
                 'lat %.4f..%.4f, lon %.4f..%.4f (%d ways). Flat local frame as for the slope; roads sampled every %g m ' ...
                 '(exact to within %g m). Cells whose nearest road is outside that area get too large a value.'], ...
                 capTxt, string(roads.classes), present, roads.bbox(1), roads.bbox(3), roads.bbox(2), roads.bbox(4), ...
                 numel(roads.ways), opts.Step, opts.Step / 2));
    % A road outside the searched area may be closer: where the value is larger than the distance to the edge of
    % that area it is only an UPPER BOUND of the true distance. Those cells are flagged.
    [LOg, LAg] = meshgrid(lon, lat);
    ub = D > sitetwin.internal.edgeDist(LAg, LOg, roads.bbox, lat0) & D < opts.MaxRoadDistM;
    L.road_dist_m.upper_bound = ub;
    L.road_dist_m.search_bbox = roads.bbox;
    L.road_dist_m.max_dist = opts.MaxRoadDistM;
    L.road_dist_m.description = L.road_dist_m.description + sprintf([' Cells where the value exceeds the distance to the edge of ' ...
        'that area (%d of %d cells) are flagged in upper_bound: a closer road may lie outside, so the value is an upper bound there.'], nnz(ub), numel(ub));
elseif hasRoadsArg
    if isstruct(roads) && isfield(roads, 'available') && ~roads.available
        why = 'the road download failed';
    else
        why = 'there are no roads of the requested classes in the downloaded area';
    end
    warning('sitetwin:layers:noRoads', 'No road_dist_m layer: %s. All other layers were made.', why);
end
end

function s = mkLayer(name, unit, values, description)
s = struct('name', string(name), 'unit', string(unit), 'values', values, 'origin', "derived", 'description', string(description));
end

function D = roadDistance(ways, lat, lon, lat0, lon0, kx, ky, step, maxDist)
% points of all roads, every `step` metres, in the local frame (x east, y north, metres)
parts = cell(numel(ways), 1);
for k = 1:numel(ways)
    x = (ways(k).lon - lon0) * kx;  y = (ways(k).lat - lat0) * ky;
    s = [0; cumsum(hypot(diff(x), diff(y)))];
    if s(end) <= 0
        parts{k} = [x(1) y(1)];
        continue
    end
    sq = unique([(0:step:s(end))'; s(end)]);
    [su, iu] = unique(s);
    parts{k} = [interp1(su, x(iu), sq), interp1(su, y(iu), sq)];
end
P = vertcat(parts{:});
[LO, LA] = meshgrid(lon, lat);
Q = [(LO(:) - lon0) * kx, (LA(:) - lat0) * ky];
if isfinite(maxDist)           % roads further than maxDist from the whole grid cannot matter
    lo = min(Q) - maxDist;  hi = max(Q) + maxDist;
    P = P(all(P >= lo & P <= hi, 2), :);
end
if isempty(P)
    D = repmat(maxDist, size(LO));
    if isinf(maxDist), D(:) = Inf; end
    return
end
[~, d] = sitetwin.internal.nearestPoint(P, Q);
D = min(reshape(d, size(LO)), maxDist);
end
