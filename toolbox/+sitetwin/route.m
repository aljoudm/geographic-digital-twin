function T = route(boundary, terrain, layers, opts)
%ROUTE  A line along the boundary, with distance along it and the layer values at every point.
%
%   Syntax:
%   T = sitetwin.route(b, terrain, layers)              step 20 m
%   T = sitetwin.route(b, terrain, layers, Step=10)
%   writetable(T, "route.csv")
%
%   Description:
%   The closed boundary ring is cut into points a fixed distance apart (default 20 m, linear in lat/lon),
%   the first and last point are the same place. s_m is the distance along the line [m], measured with the
%   haversine formula (sphere of radius 6371008.8 m); there is no slack factor, so the last s_m is the
%   boundary length. Closed=false treats the line as open (used for lines such as a railway). Layer values are bilinear samples of the layer grids.
%
%   Columns: s_m [m], lat [deg], lon [deg], elev_m [m], slope_deg [deg], road_dist_m [m] and
%   road_dist_upper_bound (logical; true where road_dist_m is only an upper bound because a closer road may lie
%   outside the searched road area). The last two exist only if the road layer exists.
%   s3d_m [m] (last of these columns): the distance along the same line measured over the terrain surface (the map length
%   s_m plus the height changes, sqrt(piece^2 + dz^2) summed over pieces of at most 5 m on the bilinear DEM), at the same
%   points. s_m is NOT changed. s3d_m >= s_m. It is the length on the 30 m DEM surface: real ground has more relief than
%   the DEM, so the true ground length is at least this large. Length3D=false leaves the column out.
%   Units are in T.Properties.VariableUnits.
%
%   Inputs:
%     boundary  boundary structure.
%     terrain  terrain structure.
%     layers  layer structure from sitetwin.layers.
%     Step  metres, default 20.
%     Closed  true (default): the ring is closed.
%     Length3D  true (default): add the column s3d_m.
%
%   Outputs:
%     T  table: one row per point with s_m [m, distance along the line], lat, lon [degrees], elev_m [m], slope_deg [deg], road_dist_m [m] (if there are roads), s3d_m [m] if requested, and zone after addZones.
%
%   Example:
%       T = sitetwin.route(site.boundary, site.terrain, site.layers, Step=50);
%       disp(T(1:3, :))
%
%   Limits:
%     Distances use a sphere of radius 6371008.8 m. Layer values are sampled from a 30 m grid.
%
%   See also: sitetwin.boundary, sitetwin.length3d, sitetwin.layers
arguments
    boundary (1,1) struct
    terrain (1,1) struct
    layers (1,1) struct
    opts.Step (1,1) double {mustBePositive} = 20
    opts.Closed (1,1) logical = true      % false: the ring is an open line (not closed back to its first point)
    opts.Length3D (1,1) logical = true    % add the column s3d_m (length over the terrain surface)
end
ring = boundary.ring;
if opts.Closed && norm(ring(1,:) - ring(end,:)) > 1e-9, ring(end+1, :) = ring(1, :); end
R = 6371008.8;
seg = hav(ring(1:end-1, :), ring(2:end, :), R);
s0 = [0; cumsum(seg)];
Lgeo = s0(end);
n = max(ceil(Lgeo / opts.Step), 2);
s = linspace(0, Lgeo, n + 1)';
[s0u, iu] = unique(s0);
lat = interp1(s0u, ring(iu, 1), s);
lon = interp1(s0u, ring(iu, 2), s);

names = ["s_m" "lat" "lon"];  units = ["m" "deg" "deg"];  cols = {s, lat, lon};
map = {'elevation_m', 'elev_m'; 'slope_deg', 'slope_deg'; 'road_dist_m', 'road_dist_m'};
for k = 1:size(map, 1)
    if isfield(layers, map{k, 1})
        v = sitetwin.internal.sampleGrid(terrain, layers.(map{k, 1}).values, lat, lon);
        if any(isnan(v))
            warning('sitetwin:route:outside', '%d of %d route points are outside the terrain grid; their %s is NaN.', nnz(isnan(v)), numel(v), map{k, 2});
        end
        names(end+1) = map{k, 2}; %#ok<AGROW>
        units(end+1) = layers.(map{k, 1}).unit; %#ok<AGROW>
        cols{end+1} = v; %#ok<AGROW>
        if map{k, 1} == "road_dist_m" && isfield(layers.road_dist_m, 'upper_bound')
            lat0 = mean(terrain.lat([1 end]));
            ub = v > sitetwin.internal.edgeDist(lat, lon, layers.road_dist_m.search_bbox, lat0) & v < layers.road_dist_m.max_dist;
            names(end+1) = "road_dist_upper_bound"; units(end+1) = "1"; cols{end+1} = ub; %#ok<AGROW>
        end
    end
end
if opts.Length3D && isfield(layers, 'elevation_m')
    [sH, s3, ~, nBad] = sitetwin.internal.profile3d(terrain, layers.elevation_m.values, ring, min(5, opts.Step));
    if nBad > 0
        warning('sitetwin:route:length3d', '%d points of the fine line used for s3d_m are outside the terrain grid; those pieces count as flat, so s3d_m is too small.', nBad);
    end
    names(end+1) = "s3d_m";  units(end+1) = "m";
    cols{end+1} = interp1(sH * (Lgeo / sH(end)), s3, s, 'linear'); %#ok<AGROW>
end
T = table(cols{:}, 'VariableNames', cellstr(names));
T.Properties.VariableUnits = cellstr(units);
T.Properties.Description = sprintf('Route along the boundary, step %g m, length %.3f km.', opts.Step, Lgeo / 1e3);
end

function d = hav(a, b, R)
dlat = deg2rad(b(:,1) - a(:,1));  dlon = deg2rad(b(:,2) - a(:,2));
h = sin(dlat/2).^2 + cosd(a(:,1)) .* cosd(b(:,1)) .* sin(dlon/2).^2;
d = 2 * R * asin(min(1, sqrt(h)));
end
