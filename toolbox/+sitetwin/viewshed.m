function [v, site] = viewshed(site, observers, eyeH, range, opts)
%VIEWSHED  What is visible from one or several points, blocked by the terrain and, if you ask, by buildings.
%
%   Syntax:
%   v = sitetwin.viewshed(site, [lat lon], 10, 3000)                    one observer, eye 10 m above ground, range 3 km
%   v = sitetwin.viewshed(site, [lat1 lon1; lat2 lon2], 10, 5000)       several observers (the union is reported)
%   v = sitetwin.viewshed(site, T, [10; 15], 5000)                      T: table with lat, lon; one height per observer
%   v = sitetwin.viewshed(site, [lat lon], EyeHeightM=10, RangeM=3000)   the same with names
%   [v, site2] = sitetwin.viewshed(...)                                 site2 also has the layer visible_count
%   v = sitetwin.viewshed(..., TargetHeight=2, Buildings=true, Curvature=false)
%
%   Description:
%   A terrain cell (or route point) is visible from an observer if the straight line from the eye (ground + height) to the
%   point (ground + TargetHeight) stays above the terrain, sampled every Step metres (default 15, half a DEM cell) with
%   bilinear heights. With Buildings=true (needs site.buildings) it must also stay above ground + building height, on a
%   5 m raster of the footprints; the building an observer stands in is ignored (the observer is on it).
%   Curvature (default true) lowers distant ground by (1-Refraction) d^2 / (2 R), R = 6371008.8 m, Refraction = 0.13.
%   Cells farther than range from an observer are not visible from it.
%
%   Output v: visible (logical, terrain grid, any observer), count (uint8, observers that see the cell), area_pct (% of the
%   cells inside the boundary that are visible), area_in_range_pct (% of them within range of some observer: the rest cannot
%   be seen because it is too far, not because it is blocked), route_pct (% of the route LENGTH that is SEEN) and route_in_range_pct (% of the route length within range of some observer: a distance, NOT a visibility),
%   routeVisible (logical per route point), observers (table: lat, lon, ground_m, eye_m, area_pct, route_pct, visible_km2),
%   options, limits (text) and note (one line to print under a figure).
%
%   Cells with no elevation (NaN) are UNKNOWN, never visible: v.unknown marks cells that were not seen and for which the line of sight crossed a NaN cell (or
%   that are NaN themselves); they are left out of the percentages (area_pct, route_pct, observers.*_pct) and reported as v.unknown_pct and v.route_unknown_pct.
%   Without NaN in the terrain every number is as before.
%
%   LIMITS, stated honestly:
%    - The terrain is the 30 m Copernicus DEM, a surface model: walls, fences, poles, vehicles, small rocks, trees and any
%      relief narrower than about 30 m are not in it, and a cliff is smoothed into a slope. A point that is "visible" here
%      may be hidden by something the DEM does not hold, and the DEM already includes many large buildings and trees:
%      with Buildings=true those are counted twice. The result is a map of large-scale blocking, not a survey.
%    - Targets are points at TargetHeight above the ground at cell centres (30 m cells); a cell is a yes or no.
%    - Building heights without a height tag are ASSUMED (see sitetwin.addBuildings); the result changes with them.
%
%   Inputs:
%     site  site structure.
%     observers  [lat lon] rows or a table with lat and lon.
%     EyeHeightM  metres above ground, one value or one per observer (or the third positional argument).
%     RangeM  metres, positive scalar: farthest distance looked at (or the fourth positional argument).
%     TargetHeight  metres, default 0.
%     Buildings  true or false, default false.
%     Curvature  true (default); Refraction  0 to 0.5, default 0.13.
%     Step  metres, default 15; BuildingStep  metres, default 5.
%
%   Outputs:
%     v  structure: visible (logical grid), count, area_pct [%], area_in_range_pct [%], route_pct [%], route_in_range_pct [%], routeVisible, observers (table), unknown_pct, options, limits, note. [v, site2] also returns the site with the layer visible_count.
%
%   Example:
%       c = [mean(site.terrain.lat) mean(site.terrain.lon)];
%       v = sitetwin.viewshed(site, c, EyeHeightM=10, RangeM=1500);
%       disp(v)
%
%   Limits:
%     The terrain is a 30 m surface model: walls, fences, poles and small relief are not in it. Cells without height are unknown, never visible. Cells filled with sea level (terrain.filled) are a flat sea surface: the result there is the geometry of a flat surface on a round Earth, not an observation (warning sitetwin:viewshed:seaFilled). Against 1 m lidar terrain the visible area from five points agreed on 79 to 96 % of the cells, but the visible share itself differed by a factor of 2.3 to 2.8 in two of five places (studies/terrain_error): treat it as a first estimate.
%
%   See also: sitetwin.view3d, sitetwin.addBuildings, sitetwin.length3d
arguments
    site (1,1) struct
    observers
    eyeH double {mustBeNonnegative, mustBeFinite} = []
    range double {mustBePositive, mustBeScalarOrEmpty} = []
    opts.EyeHeightM double {mustBeNonnegative, mustBeFinite} = []
    opts.RangeM double {mustBePositive, mustBeScalarOrEmpty} = []
    opts.TargetHeight (1,1) double {mustBeNonnegative} = 0
    opts.Buildings (1,1) logical = false
    opts.Curvature (1,1) logical = true
    opts.Refraction (1,1) double {mustBeInRange(opts.Refraction, 0, 0.5)} = 0.13
    opts.Step (1,1) double {mustBePositive} = 15
    opts.BuildingStep (1,1) double {mustBePositive} = 5
end
if ~isempty(eyeH) && ~isempty(opts.EyeHeightM), error('sitetwin:viewshed:height', 'Give the eye height once: as the third argument or as EyeHeightM=, not both.'); end
if ~isempty(range) && ~isempty(opts.RangeM), error('sitetwin:viewshed:height', 'Give the range once: as the fourth argument or as RangeM=, not both.'); end
if isempty(eyeH), eyeH = opts.EyeHeightM; end
if isempty(range), range = opts.RangeM; end
if isempty(eyeH) || isempty(range), error('sitetwin:viewshed:height', 'Give the eye height [m] and the range [m]: sitetwin.viewshed(site, observers, 10, 3000) or EyeHeightM=10, RangeM=3000.'); end
if istable(observers)
    O = [observers.lat(:) observers.lon(:)];
else
    O = double(observers);
end
if size(O, 2) ~= 2 || isempty(O), error('sitetwin:viewshed:observers', 'observers must be an N-by-2 array [lat lon] or a table with lat and lon.'); end
n = size(O, 1);
if isscalar(eyeH), eyeH = repmat(eyeH, n, 1); end
eyeH = eyeH(:);
if numel(eyeH) ~= n, error('sitetwin:viewshed:height', 'height must be one number or one number per observer (%d), got %d.', n, numel(eyeH)); end
t = site.terrain;  Z = double(t.Z);  lat = double(t.lat(:));  lon = double(t.lon(:)');
[ny, nx] = size(Z);
if opts.Buildings && ~(isfield(site, 'buildings') && isstruct(site.buildings) && site.buildings.available)
    error('sitetwin:viewshed:buildings', 'Buildings=true needs site.buildings (run site = sitetwin.addBuildings(site) first).');
end
ky = 111195;  lat0 = mean(lat([1 end]));  kx = ky * cosd(lat0);
g = struct('Z', Z, 'lat0', lat(1), 'lon0', lon(1), 'dlat', (lat(end) - lat(1)) / (ny - 1), 'dlon', (lon(end) - lon(1)) / (nx - 1), 'ky', ky, 'kx', kx);
p = struct('R', 6371008.8, 'curv', opts.Curvature, 'k', opts.Refraction, 'step', opts.Step, 'range', range);
p.c = opts.Curvature * (1 - opts.Refraction) / (2 * p.R);
bg = [];
if opts.Buildings && site.buildings.count > 0
    bb = [min(lat) min(lon) max(lat) max(lon)];
    bg = sitetwin.internal.buildingHeightGrid(site.buildings.footprints, bb, opts.BuildingStep);
end
ring = site.boundary.ring;
[LO, LA] = meshgrid(lon, lat);
inB = inpolygon(LO, LA, ring(:, 2), ring(:, 1));
hasRoute = isfield(site, 'route') && istable(site.route) && height(site.route) > 1;
if hasRoute
    rlat = site.route.lat;  rlon = site.route.lon;  rs = site.route.s_m;
    w = zeros(size(rs));  dsx = diff(rs);  w(1:end-1) = dsx / 2;  w(2:end) = w(2:end) + dsx / 2;      % length carried by each point
    rvis = false(numel(rlat), n);  rrange = false(numel(rlat), n);  runk = false(numel(rlat), n);
end
count = zeros(ny, nx, 'uint8');  inRange = false(ny, nx);  unkC = false(ny, nx);
obsT = table('Size', [n 7], 'VariableTypes', repmat("double", 1, 7), 'VariableNames', {'lat', 'lon', 'ground_m', 'eye_m', 'area_pct', 'route_pct', 'visible_km2'});
cellKm2 = abs(g.dlat) * ky * abs(g.dlon) * kx / 1e6;
for k = 1:n
    if O(k, 1) < min(lat) || O(k, 1) > max(lat) || O(k, 2) < min(lon) || O(k, 2) > max(lon)
        error('sitetwin:viewshed:outside', 'Observer %d (%.5f, %.5f) is outside the terrain grid.', k, O(k, 1), O(k, 2));
    end
    gz = bil(g, O(k, 1), O(k, 2));
    eye = gz + eyeH(k);
    restore = [];
    if ~isempty(bg), [bg, restore] = clearOwnBuilding(bg, site.buildings.footprints, O(k, :)); end
    % cells within range
    d = hypot((LA - O(k, 1)) * ky, (LO - O(k, 2)) * kx);
    cand = d <= range;
    inRange = inRange | cand;
    idx = find(cand);
    vis = false(ny, nx);  unk = false(ny, nx);
    tz = Z(idx) + opts.TargetHeight;
    [vis(idx), unk(idx)] = visibleSet(g, p, bg, O(k, 1), O(k, 2), eye, LA(idx), LO(idx), tz);
    vis(d < 1) = true;  unk(d < 1) = false;
    if ~isempty(restore), bg.H(restore.idx) = restore.val; end
    count = count + uint8(vis);  unkC = unkC | unk;
    kn = nnz(inB & ~unk);  ap = NaN;  if kn > 0, ap = 100 * sum(vis(inB)) / kn; end
    obsT(k, :) = {O(k, 1), O(k, 2), gz, eye, ap, NaN, nnz(vis) * cellKm2};
    if hasRoute
        dr = hypot((rlat - O(k, 1)) * ky, (rlon - O(k, 2)) * kx);
        cr = dr <= range;  rrange(:, k) = cr;
        rz = bilv(g, rlat(cr), rlon(cr)) + opts.TargetHeight;
        if ~isempty(bg), [bg, restore] = clearOwnBuilding(bg, site.buildings.footprints, O(k, :)); end
        tmp = false(numel(rlat), 1);  tun = false(numel(rlat), 1);
        [tmp(cr), tun(cr)] = visibleSet(g, p, bg, O(k, 1), O(k, 2), eye, rlat(cr), rlon(cr), rz);
        tmp(dr < 1) = true;  tun(dr < 1) = false;
        if ~isempty(restore), bg.H(restore.idx) = restore.val; end
        rvis(:, k) = tmp;  runk(:, k) = tun;
        obsT.route_pct(k) = 100 * sum(w .* tmp) / sum(w .* ~tun);
    end
end
vis = count > 0;  unkC = unkC & ~vis;                           % unknown: not seen, and a cell with no elevation (or a path over such cells) was in the way
v.visible = vis;  v.count = count;  v.unknown = unkC;
knownB = inB & ~unkC;
v.unknown_pct = 100 * nnz(inB & unkC) / nnz(inB);
v.area_pct = 100 * nnz(vis(knownB)) / nnz(knownB);
v.area_in_range_pct = 100 * mean(inRange(inB));
if hasRoute
    rv = any(rvis, 2);  rr = any(rrange, 2);
    v.routeVisible = rv;
    ru = any(runk, 2) & ~rv;  v.route_unknown_pct = 100 * sum(w .* ru) / sum(w);
    v.route_pct = 100 * sum(w .* rv) / sum(w .* ~ru);
    v.route_in_range_pct = 100 * sum(w .* rr) / sum(w);
else
    v.routeVisible = false(0, 1);  v.route_pct = NaN;  v.route_in_range_pct = NaN;  v.route_unknown_pct = NaN;
end
v.observers = obsT;
v.options = struct('height', eyeH, 'range_m', range, 'TargetHeight', opts.TargetHeight, 'Buildings', opts.Buildings, ...
    'Curvature', opts.Curvature, 'Refraction', opts.Refraction, 'Step_m', opts.Step, 'cells_in_boundary', nnz(inB));
seaCells = isfield(site.terrain, 'filled') && any(site.terrain.filled(:));
if seaCells
    warning('sitetwin:viewshed:seaFilled', ['%.1f %% of the terrain cells are filled sea level (0 m, not measured). They are treated as a flat sea surface: no waves, tide, ships or islands smaller than a tile are in it, ' ...
        'so the visible area over them is the geometry of a flat surface on a round Earth, not an observation.'], 100 * mean(site.terrain.filled(:)));
end
v.limits = "30 m Copernicus DEM (surface model): objects and relief narrower than about 30 m are not resolved; with Buildings=true the DEM may already contain the same buildings.";
v.note = sprintf('Viewshed from %d point(s), eye %s m, range %g m: %.1f %% of the area and %.1f %% of the route are visible (30 m DEM limit).', ...
    n, strjoin(string(unique(eyeH')), "/"), range, v.area_pct, v.route_pct);
if seaCells, v.note = v.note + " Includes cells filled with sea level (flat surface, nothing measured)."; end
if nargout > 1
    site.layers.visible_count = struct('name', "visible_count", 'unit', "observers", 'values', double(count), 'origin', "derived", ...
        'description', sprintf('Number of the %d observer points that see the cell (see sitetwin.viewshed; eye %s m, range %g m, 30 m DEM).', n, strjoin(string(unique(eyeH')), "/"), range));
end
end

function [vis, unk] = visibleSet(g, p, bg, olat, olon, eye, tlat, tlon, tz)
% line-of-sight test from one observer to many targets, in chunks
vis = false(numel(tlat), 1);  unk = false(numel(tlat), 1);
if isempty(tlat), return, end
K = max(2, ceil(p.range / p.step));
f = (1:K-1) / K;
chunk = max(1, floor(3e6 / (K - 1)));
for a = 1:chunk:numel(tlat)
    ii = a:min(a + chunk - 1, numel(tlat));
    dla = tlat(ii) - olat;  dlo = tlon(ii) - olon;
    d = hypot(dla * g.ky, dlo * g.kx);
    la = olat + dla .* f;  lo = olon + dlo .* f;               % chunk x (K-1)
    gz = bilm(g, la, lo);
    if ~isempty(bg), gz = gz + hb(bg, la, lo); end
    s = d .* f;
    zeff = gz - p.c * s.^2;
    zt = tz(ii) - p.c * d.^2;
    zlos = eye + (zt - eye) .* f;
    blocked = any(zeff > zlos + 1e-9, 2);                      % NaN compares false: a missing height never blocks ...
    miss = any(isnan(zeff), 2) | isnan(zt);                    % ... so it is reported as unknown instead of visible
    vis(ii) = ~blocked & ~miss;  unk(ii) = ~blocked & miss;
end
end

function z = bil(g, la, lo)
z = bilm(g, la, lo);
end
function z = bilv(g, la, lo)
z = bilm(g, la(:), lo(:));
end
function z = bilm(g, la, lo)
% bilinear height; same size as la
Z = g.Z;  [ny, nx] = size(Z);
fr = (la - g.lat0) / g.dlat + 1;  fc = (lo - g.lon0) / g.dlon + 1;
out = fr < 1 | fr > ny | fc < 1 | fc > nx;
r0 = min(max(floor(fr), 1), ny - 1);  c0 = min(max(floor(fc), 1), nx - 1);
a = fr - r0;  b = fc - c0;
i0 = r0 + (c0 - 1) * ny;
z = (Z(i0) .* (1 - a) + Z(i0 + 1) .* a) .* (1 - b) + (Z(i0 + ny) .* (1 - a) + Z(i0 + ny + 1) .* a) .* b;
z(out) = NaN;
end

function h = hb(bg, la, lo)
r = round((bg.lat(1) - la) / bg.dlat) + 1;  c = round((lo - bg.lon(1)) / bg.dlon) + 1;
r = min(max(r, 1), numel(bg.lat));  c = min(max(c, 1), numel(bg.lon));
h = double(bg.H(r + (c - 1) * numel(bg.lat)));
end

function [bg, restore] = clearOwnBuilding(bg, fp, obs)
% an observer inside a footprint stands on that building: its cells are set to 0 for this observer
restore = [];
idxAll = [];
for q = 1:numel(fp)
    la = fp(q).lat;  lo = fp(q).lon;
    if obs(1) < min(la) || obs(1) > max(la) || obs(2) < min(lo) || obs(2) > max(lo), continue, end
    if ~inpolygon(obs(2), obs(1), lo, la), continue, end
    r0 = max(1, floor((bg.lat(1) - max(la)) / bg.dlat));  r1 = min(numel(bg.lat), ceil((bg.lat(1) - min(la)) / bg.dlat) + 1);
    c0 = max(1, floor((min(lo) - bg.lon(1)) / bg.dlon));  c1 = min(numel(bg.lon), ceil((max(lo) - bg.lon(1)) / bg.dlon) + 1);
    [LO, LA] = meshgrid(bg.lon(c0:c1), bg.lat(r0:r1));
    m = inpolygon(LO, LA, lo, la);
    [rr, cc] = find(m);
    idxAll = [idxAll; (r0 - 1 + rr) + (c0 - 1 + cc - 1) * numel(bg.lat)]; %#ok<AGROW>
end
if ~isempty(idxAll)
    restore = struct('idx', idxAll, 'val', bg.H(idxAll));
    bg.H(idxAll) = 0;
end
end
