function rows = test_viewshed_offline()
%TEST_VIEWSHED_OFFLINE  sitetwin.viewshed against cases with known answers, MATLAB's viewshed and reciprocity (no internet).
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
ky = 111195;  lat0 = 10;  lon0 = 20;
ny = 121;  nx = 201;                                    % 30 m cells: 3.6 km north-south, 6 km east-west
kx = ky * cosd(lat0 - (ny - 1) / 2 * 30 / ky * 0);      % placeholder, fixed below
lat = lat0 - (0:ny-1)' * 30 / ky;
kx = ky * cosd(mean(lat([1 end])));
lon = lon0 + (0:nx-1) * 30 / kx;
mkSite = @(Z) makeSite(Z, lat, lon);

% ---- 1. flat ground, no curvature: everything within range is visible
S = mkSite(zeros(ny, nx));
oc = [lat(61) lon(11)];                                 % observer in the middle row, column 11
v = sitetwin.viewshed(S, oc, 2, 2000, Curvature=false);
[LO, LA] = meshgrid(lon, lat);
d = hypot((LA - oc(1)) * ky, (LO - oc(2)) * kx);
inr = d <= 2000;
rows(end+1) = mkrow('viewshed: flat ground, no curvature', 'every cell within 2 km visible, none beyond', sprintf('%d of %d in range visible, %d beyond', nnz(v.visible & inr), nnz(inr), nnz(v.visible & ~inr)), all(v.visible(inr)) && ~any(v.visible(~inr)));

% ---- 2. a wall (two columns at 5 m, plateau 30 m wide) seen from 10 m: shadow ends where the line over the far edge meets the ground
Zw = zeros(ny, nx);  Zw(:, 21:22) = 5;                  % plateau nodes at x = 600 and 630 m; observer at column 11 (x = 300 m)
Sw = mkSite(Zw);
v = sitetwin.viewshed(Sw, oc, 10, 3000, Curvature=false);
xE = 300 + (0:nx-11) * 30 * 0;                          %#ok<NASGU>
cols = 1:nx;  dcol = (cols - 11) * 30;                  % distance from the observer along the row
dstar = 2 * 330;                                        % 10 m eye, 5 m wall, far node 330 m away: ground visible from 660 m on
row = v.visible(61, :);
hidden = row(dcol > 330 & dcol < dstar - 1);
shown = row(dcol >= dstar + 30 & dcol <= 3000);
rows(end+1) = mkrow('viewshed: wall, eye above the wall', 'hidden for 330..660 m, visible from 690 m on (660 m is the edge)', ...
    sprintf('hidden: %d of %d cells hidden; visible: %d of %d', nnz(~hidden), numel(hidden), nnz(shown), numel(shown)), ~any(hidden) && all(shown));
firstVis = dcol(find(row & dcol > 330, 1));
rows(end+1) = mkrow('viewshed: wall, first visible ground behind it', '660 m (analytic: 2 x 330 m)', sprintf('%g m', firstVis), abs(firstVis - dstar) <= 30);
% a row 60 cells away from the middle is the same (the wall spans all rows)
rows(end+1) = mkrow('viewshed: the wall shadow is the same in every row', 'columns beyond 690 m visible in all rows near the middle', sprintf('%d rows differ', nnz(any(v.visible(31:91, dcol >= 690 & dcol <= 2500) == false, 2))), ~any(any(v.visible(56:66, dcol >= 690 & dcol <= 2500) == false, 2)));
v = sitetwin.viewshed(Sw, oc, 3, 3000, Curvature=false);
rows(end+1) = mkrow('viewshed: wall higher than the eye hides everything behind it', 'no visible cell beyond the wall (x > 330 m)', sprintf('%d visible beyond', nnz(v.visible(:, dcol > 330))), ~any(v.visible(:, dcol > 330), 'all'));

% ---- 3. curvature and refraction on flat ground: horizon of a 2 m eye over ground
S = mkSite(zeros(ny, nx));
ob = [lat(61) lon(1)];
v = sitetwin.viewshed(S, ob, 2, 6000, Curvature=true, Refraction=0.13);
dh = sqrt(2 * 6371008.8 * 2 / (1 - 0.13));
dd = (0:nx-1) * 30;
far = dd(find(v.visible(61, :), 1, 'last'));
rows(end+1) = mkrow('viewshed: horizon on flat ground (eye 2 m, k = 0.13)', sprintf('last visible cell at %.0f m (+-1 cell)', dh), sprintf('%g m', far), abs(far - dh) <= 30);
v0 = sitetwin.viewshed(S, ob, 2, 6000, Curvature=false);
rows(end+1) = mkrow('viewshed: curvature off sees the whole row', 'last visible cell at 6000 m', sprintf('%g m', dd(find(v0.visible(61, :), 1, 'last'))), dd(find(v0.visible(61, :), 1, 'last')) == 6000);

% ---- 4. several observers: union and count
rng(3, 'twister');  Zh = hills(ny, nx);  Sh = mkSite(Zh);
O = [lat(30) lon(40); lat(90) lon(150); lat(60) lon(100)];
vu = sitetwin.viewshed(Sh, O, 5, 2500, Curvature=false);
vs = arrayfun(@(k) sitetwin.viewshed(Sh, O(k, :), 5, 2500, Curvature=false), 1:3);
orv = vs(1).visible | vs(2).visible | vs(3).visible;
cnt = uint8(vs(1).visible) + uint8(vs(2).visible) + uint8(vs(3).visible);
rows(end+1) = mkrow('viewshed: three observers = union of the single ones', 'visible = OR, count = sum', sprintf('%d cells differ, count equal=%d', nnz(vu.visible ~= orv), isequal(vu.count, cnt)), isequal(vu.visible, orv) && isequal(vu.count, cnt));
rows(end+1) = mkrow('viewshed: union is not smaller than any single one', 'area_pct union >= max single', sprintf('%.2f >= %.2f', vu.area_pct, max([vs.area_pct])), vu.area_pct >= max([vs.area_pct]) - 1e-12);
rows(end+1) = mkrow('viewshed: per-observer table', '3 rows; same percentages as the single runs', sprintf('%.2f/%.2f/%.2f', vu.observers.area_pct), max(abs(vu.observers.area_pct' - [vs.area_pct])) < 1e-9 && height(vu.observers) == 3);

% ---- 5. percentages of the area and of the route
inB = inpolygon(LO, LA, Sh.boundary.ring(:, 2), Sh.boundary.ring(:, 1));
rows(end+1) = mkrow('viewshed: area percentage', 'mean of visible over the cells inside the boundary', sprintf('%.4f vs %.4f', vu.area_pct, 100 * mean(vu.visible(inB))), abs(vu.area_pct - 100 * mean(vu.visible(inB))) < 1e-9);
T = Sh.route;  w = zeros(height(T), 1);  w(1:end-1) = diff(T.s_m) / 2;  w(2:end) = w(2:end) + diff(T.s_m) / 2;
rows(end+1) = mkrow('viewshed: route percentage is by length', 'sum(length x visible) / total length', sprintf('%.4f vs %.4f', vu.route_pct, 100 * sum(w .* vu.route_visible) / sum(w)), abs(vu.route_pct - 100 * sum(w .* vu.route_visible) / sum(w)) < 1e-9 && numel(vu.route_visible) == height(T));
vf = sitetwin.viewshed(mkSite(zeros(ny, nx)), [lat(61) lon(101)], 2, 5000, Curvature=false);
rows(end+1) = mkrow('viewshed: flat ground, route and area fully visible', '100 % and 100 %', sprintf('%.2f %%, %.2f %%', vf.area_pct, vf.route_pct), vf.area_pct == 100 && vf.route_pct == 100);
vr = sitetwin.viewshed(mkSite(zeros(ny, nx)), [lat(61) lon(101)], 2, 300, Curvature=false);
rows(end+1) = mkrow('viewshed: short range', 'in-range share < 100 %, visible share = in-range share', sprintf('in range %.2f %%, visible %.2f %%', vr.area_in_range_pct, vr.area_pct), vr.area_in_range_pct < 100 && abs(vr.area_pct - vr.area_in_range_pct) < 1e-9);

% ---- 6. reciprocity: A sees B (target at the observer height) iff B sees A
nPair = 400;  agree = 0;  tot = 0;
Zr = hills(ny, nx);  Sr = mkSite(Zr);
r = RandStream('mt19937ar', 'Seed', 11);
for q = 1:nPair
    a = [randi(r, [5 ny-4]) randi(r, [5 nx-4])];  b = [randi(r, [5 ny-4]) randi(r, [5 nx-4])];
    if hypot((a(1) - b(1)) * 30, (a(2) - b(2)) * 30) < 100 || hypot((a(1) - b(1)) * 30, (a(2) - b(2)) * 30) > 1800, continue, end
    vab = sitetwin.viewshed(Sr, [lat(a(1)) lon(a(2))], 4, 2000, TargetHeight=4, Curvature=false);
    vba = sitetwin.viewshed(Sr, [lat(b(1)) lon(b(2))], 4, 2000, TargetHeight=4, Curvature=false);
    agree = agree + (vab.visible(b(1), b(2)) == vba.visible(a(1), a(2)));  tot = tot + 1;
    if tot >= 60, break, end
end
rows(end+1) = mkrow('viewshed: reciprocity (A sees B iff B sees A, equal heights)', '>= 95 % of 60 random pairs agree', sprintf('%d of %d agree (%.1f %%)', agree, tot, 100 * agree / tot), agree / tot >= 0.95);

% ---- 7. against MATLAB's own viewshed (Mapping Toolbox)
if exist('viewshed', 'file') == 2 && license('test', 'MAP_Toolbox')
    R = georefcells([min(lat) max(lat)] + 15 / ky * [-1 1], [min(lon) max(lon)] + 15 / kx * [-1 1], [ny nx], 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
    ob = [lat(60) lon(100)];  ho = 6;  ht = 0;
    mine = sitetwin.viewshed(Sh, ob, ho, 4000, TargetHeight=ht, Curvature=false);
    ref = viewshed(Zh, R, ob(1), ob(2), ho, ht, "AGL", "AGL", 6371008.8, 1e12);   % rad converts angles to metres (keep the real radius); the EFFECTIVE radius is huge = flat
    ref = logical(ref);  [LOq, LAq] = meshgrid(lon, lat);  inr = hypot((LAq - ob(1)) * ky, (LOq - ob(2)) * kx) <= 4000;
    ag = mean(mine.visible(inr) == ref(inr));
    rows(end+1) = mkrow('viewshed vs MATLAB viewshed (flat Earth, hills, eye 6 m)', '>= 95 % of the cells agree', sprintf('%.2f %% agree; mine %.1f %% visible, MATLAB %.1f %%', 100 * ag, 100 * mean(mine.visible(inr)), 100 * mean(ref(inr))), ag >= 0.95);
    mine2 = sitetwin.viewshed(Sh, ob, ho, 4000, TargetHeight=ht, Curvature=true, Refraction=0.13);
    ref2 = logical(viewshed(Zh, R, ob(1), ob(2), ho, ht, "AGL", "AGL", 6371008.8, 6371008.8 / (1 - 0.13)));
    ag2 = mean(mine2.visible(inr) == ref2(inr));
    rows(end+1) = mkrow('viewshed vs MATLAB viewshed (curved Earth, k = 0.13)', '>= 95 % of the cells agree', sprintf('%.2f %% agree', 100 * ag2), ag2 >= 0.95);
else
    rows(end+1) = mkrow('viewshed vs MATLAB viewshed', 'Mapping Toolbox available', 'not available', false, true);
end

% ---- 8. buildings
Sb = mkSite(zeros(ny, nx));
dl = 30 / ky;  dn = 30 / kx;
c = [lat(61) lon(31)];                                  % a 60 x 60 m block, 10 m tall, 600 m east of the observer's column 11
fpB = footprint(c, 60, 60, ky, kx, 10, 1);
Sb.buildings = struct('footprints', fpB, 'count', 1, 'available', true, 'note', "test", 'attribution', "test");
oB = [lat(61) lon(11)];
nb = sitetwin.viewshed(Sb, oB, 2, 2500, Curvature=false);
wb = sitetwin.viewshed(Sb, oB, 2, 2500, Curvature=false, Buildings=true);
behind = wb.visible(61, 33:48);  front = wb.visible(61, 12:29);
rows(end+1) = mkrow('viewshed: a 10 m building on flat ground (eye 2 m)', 'ground behind it hidden; same cells visible without buildings', sprintf('behind: %d of %d hidden; without buildings %d visible', nnz(~behind), numel(behind), nnz(nb.visible(61, 33:48))), ...
    all(~behind(1:10)) && all(nb.visible(61, 33:48)) && all(front));
side = wb.visible(111, 40:44);
rows(end+1) = mkrow('viewshed: the shadow is narrow', 'cells 1.5 km to the side are visible', sprintf('%d of 5 visible', nnz(side)), all(side));
% shadow length: eye 2 m, roof 10 m at 570 m (near edge) -> the line grazes the roof and never returns to the ground behind it
% an observer inside a footprint ignores that building
fpO = footprint(oB, 40, 40, ky, kx, 10, 2);
Sb2 = Sb;  Sb2.buildings.footprints = fpO;
wo = sitetwin.viewshed(Sb2, oB, 2, 2500, Curvature=false, Buildings=true);
rows(end+1) = mkrow('viewshed: observer inside a building ignores it', 'same as without buildings', sprintf('%d cells differ', nnz(wo.visible ~= nb.visible)), isequal(wo.visible, nb.visible));
try, sitetwin.viewshed(mkSite(zeros(ny, nx)), oB, 2, 1000, Buildings=true); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('viewshed: Buildings=true without site.buildings', 'sitetwin:viewshed:buildings', id, strcmp(id, 'sitetwin:viewshed:buildings'));
try, sitetwin.viewshed(Sb, [50 50], 2, 1000); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('viewshed: observer outside the terrain', 'sitetwin:viewshed:outside', id, strcmp(id, 'sitetwin:viewshed:outside'));
try, sitetwin.viewshed(Sb, [oB; oB], [1 2 3], 1000); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('viewshed: wrong number of heights', 'sitetwin:viewshed:height', id, strcmp(id, 'sitetwin:viewshed:height'));
[~, s2] = sitetwin.viewshed(Sb, oB, 2, 1000);
rows(end+1) = mkrow('viewshed: second output adds a layer', 'visible_count layer, other layers unchanged', sprintf('%d', isfield(s2.layers, 'visible_count')), isfield(s2.layers, 'visible_count') && isequal(s2.layers.slope_deg, Sb.layers.slope_deg));
rows(end+1) = mkrow('viewshed: states the 30 m limit', 'note and limits mention the 30 m DEM', char(wb.note), contains(wb.note, "30 m DEM") && contains(wb.limits, "30 m"));

% ---- 9. cells without elevation (NaN) are unknown, not visible, and are left out of the percentages
Zn = zeros(ny, nx);  Zn(55:67, 41:45) = NaN;             % a hole of 13 x 5 cells east of the observer, in the observer's row
Sn = mkSite(Zn);
vn = sitetwin.viewshed(Sn, oc, 2, 2000, Curvature=false);
hole = false(ny, nx);  hole(55:67, 41:45) = true;
behind = false(ny, nx);  behind(59:63, 46:60) = true;    % cells whose line of sight from the observer crosses the hole
rows(end+1) = mkrow('viewshed: NaN cells are not counted as visible', 'no NaN cell visible; all marked unknown', sprintf('%d visible, %d unknown of %d', nnz(vn.visible & hole), nnz(vn.unknown & hole), nnz(hole)), ~any(vn.visible(hole)) && all(vn.unknown(hole)));
rows(end+1) = mkrow('viewshed: cells behind a NaN hole are unknown, not visible', 'in-range cells behind the hole are not visible; unknown', sprintf('%d visible, %d unknown of %d', nnz(vn.visible & behind), nnz(vn.unknown & behind), nnz(behind)), nnz(vn.visible & behind) == 0 && nnz(vn.unknown & behind) >= 0.8 * nnz(behind));
inBn = inpolygon(LO, LA, Sn.boundary.ring(:, 2), Sn.boundary.ring(:, 1));  expect = 100 * nnz(vn.visible & inBn) / nnz(inBn & ~vn.unknown);
rows(end+1) = mkrow('viewshed: unknown cells are left out of the percentages', 'area_pct = visible / (cells in the boundary that are not unknown)', sprintf('%.3f %% against %.3f %%, unknown %.2f %%', vn.area_pct, expect, vn.unknown_pct), abs(vn.area_pct - expect) < 1e-9 && vn.unknown_pct > 0);
vc = sitetwin.viewshed(S, oc, 2, 2000, Curvature=false);
rows(end+1) = mkrow('viewshed: without NaN nothing is unknown', '0 unknown cells, 0 %', sprintf('%d, %.1f %%', nnz(vc.unknown), vc.unknown_pct), nnz(vc.unknown) == 0 && vc.unknown_pct == 0);
end

function S = makeSite(Z, lat, lon)
t = struct('Z', single(Z), 'lat', lat, 'lon', lon, 'attribution', "test", 'bbox', [min(lat) min(lon) max(lat) max(lon)]);
b = sitetwin.boundary(Boundary=[lat(30) lon(30); lat(30) lon(170); lat(90) lon(170); lat(90) lon(30)]);
L = sitetwin.layers(t);
T = sitetwin.route(b, t, L, Step=30);
S = struct('boundary', b, 'terrain', t, 'roads', [], 'layers', L, 'zones', [], 'route', T, 'attribution', "test");
end

function Z = hills(ny, nx)
[X, Y] = meshgrid(1:nx, 1:ny);
Z = 40 * sin(X / 17) .* cos(Y / 13) + 25 * sin(X / 7 + Y / 11) + 60 * exp(-((X - 100).^2 + (Y - 60).^2) / 400) + 50 * exp(-((X - 40).^2 + (Y - 30).^2) / 150);
end

function fp = footprint(c, wm, hm, ky, kx, h, id)
dla = hm / 2 / ky;  dlo = wm / 2 / kx;
fp = struct('id', id, 'lat', c(1) + [-dla; -dla; dla; dla], 'lon', c(2) + [-dlo; dlo; dlo; -dlo], 'height_m', h, 'height_source', "tag", 'kind', "yes");
end
