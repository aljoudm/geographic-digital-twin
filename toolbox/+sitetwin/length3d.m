function r = length3d(site, line, opts)
%LENGTH3D  True length along the ground of any line: the map length and the length over the terrain surface, side by side.
%
%   Syntax:
%   r = sitetwin.length3d(site)                         the boundary of the site (closed)
%   r = sitetwin.length3d(site, "route")                 the route of the site
%   r = sitetwin.length3d(site, [lat lon; lat lon; ...]) any polyline (open); Closed=true closes it
%   r = sitetwin.length3d(site, T)                       a table with columns lat and lon
%
%   Description:
%   The line is cut into pieces of at most Step metres (default 5), the height of each point is the bilinear sample of the
%   DEM, and the length is the sum of sqrt(piece^2 + dz^2). The map length uses the same pieces without dz (haversine, sphere of
%   radius 6371008.8 m, as s_m of the route).
%
%   Output: map_length_m, length3d_m, excess_m, ratio (length3d / map), mean_abs_slope_deg (atand of the sum of |dz| over the
%   map length), s_m, s3d_m, elev_m (profile at the pieces), step_m, pointsOutsideGrid, limit (text).
%   LIMIT: the DEM is a 30 m grid (a surface model): relief smaller than the grid is smoothed, so the true length over the
%   real ground is at least length3d_m (a lower bound). A steep cliff face is a gentle slope in the grid.
%
%   Inputs:
%     site  site structure.
%     line  "boundary" (default), "route", a matrix [lat lon] or a table with lat and lon.
%     Step  metres, default 5: length of the pieces the line is cut into.
%     Closed  true or false, default false: close an open line.
%
%   Outputs:
%     r  structure: map_length_m [m], length3d_m [m], excess_m [m], ratio, mean_abs_slope_deg [deg], s_m, s3d_m, elev_m (profile), step_m, pointsOutsideGrid, limit.
%
%   Example:
%       r = sitetwin.length3d(site);
%       fprintf("map %.1f m, over the ground %.1f m\n", r.map_length_m, r.length3d_m);
%
%   Limits:
%     The 30 m surface smooths relief: the true length over the ground is at least length3d_m. In five places compared with 1 m lidar the 30 m result was too short by 0.06 % (flat farmland), 1.8 %, 2.8 % and 18.6 % (canyon); see studies/terrain_error. The step (1 to 30 m) changes the length by less than 0.02 %. On sea cells filled with 0 m (terrain.filled) the length follows the sea surface; for the length along the sea floor use a copy of the site with site.terrain.Z = single(site.layers.elevation_with_sea_m.values) after sitetwin.addBathymetry. A line entirely outside the site is refused; points partly outside count as flat and are counted.
%
%   See also: sitetwin.route, sitetwin.boundary, sitetwin.viewshed
arguments
    site (1,1) struct
    line = "boundary"
    opts.Step (1,1) double {mustBePositive} = 5
    opts.Closed (1,1) logical = false
end
if isstring(line) || ischar(line)
    switch string(line)
        case "boundary", ll = site.boundary.ring;  closed = true;
        case "route",    ll = [site.route.lat site.route.lon];  closed = false;
        otherwise, error('sitetwin:length3d:input', 'line must be "boundary", "route", an N-by-2 [lat lon] array or a table with lat and lon.');
    end
elseif istable(line)
    ll = [line.lat line.lon];  closed = opts.Closed;
else
    ll = double(line);  closed = opts.Closed;
    if size(ll, 2) ~= 2 || size(ll, 1) < 2, error('sitetwin:length3d:input', 'line must have at least 2 rows and 2 columns [lat lon].'); end
end
if closed && norm(ll(1, :) - ll(end, :)) > 1e-9, ll(end+1, :) = ll(1, :); end
[sH, s3, z, nBad] = sitetwin.internal.profile3d(site.terrain, site.layers.elevation_m.values, ll, opts.Step);
r.map_length_m = sH(end);
r.length3d_m = s3(end);
r.excess_m = r.length3d_m - r.map_length_m;
r.ratio = r.length3d_m / r.map_length_m;
dz = abs(diff(z));  dz(isnan(dz)) = 0;
r.mean_abs_slope_deg = atand(sum(dz) / r.map_length_m);
r.s_m = sH;  r.s3d_m = s3;  r.elev_m = z;
r.step_m = opts.Step;
r.pointsOutsideGrid = nBad;
r.limit = "Length over the 30 m DEM surface: relief smaller than the grid is smoothed, so the real ground length is at least this large.";
if nBad == numel(sH)
    error('sitetwin:length3d:outside', 'The whole line is outside the terrain grid of the site, so no length over the ground can be made. Check that the points are [lat lon] and lie inside the site.');
end
if nBad > 0
    warning('sitetwin:length3d:outside', '%d points of the line are outside the terrain grid; those pieces count as flat.', nBad);
end
end
