function run_terrain_error(dataDir, cacheDir)
%RUN_TERRAIN_ERROR  Study 2: free 30 m terrain against USGS 3DEP 1 m lidar terrain, five places, by the rules in RULES.md.
%   Writes numbers/terrain_error.csv (long table: place, group, measure, value) and studies/terrain_error/log.txt. Data go outside the repository.
arguments
    dataDir (1,1) string = fullfile(string(getenv("SITETWIN_STUDY_DATA")) + "", "terrain_error")
    cacheDir (1,1) string = fullfile(string(getenv("SITETWIN_STUDY_DATA")) + "", "cache")
end
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));
if ~isfolder(dataDir), mkdir(dataDir); end
P = {"mitchell", "mountain, forest", 35.7649, -82.2652, [];
     "arches", "desert", 38.7436, -109.4993, [33.9 -115.8];
     "iowa", "rolling farmland", 41.95, -93.75, [40.9 -96.7];
     "hatteras", "coast", 35.2508, -75.5288, [38.0 -122.97];
     "zion", "canyon", 37.2692, -112.9475, [37.734 -119.6377]};
logf = fullfile(here, 'log.txt');  fid = fopen(logf, 'w');  c0 = onCleanup(@() fclose(fid));
rows = table('Size', [0 5], 'VariableTypes', ["string" "string" "string" "double" "string"], 'VariableNames', ["place" "group" "measure" "value" "unit"]);
for k = 1:size(P, 1)
    name = P{k, 1};  lat = P{k, 3};  lon = P{k, 4};  alt = P{k, 5};
    [S1, S30, f1, used] = prepare(name, lat, lon, alt, dataDir, cacheDir, fid);
    if isempty(S1), continue, end
    rows = [rows; analyse(name, P{k, 2}, S1, S30, used, fid)]; %#ok<AGROW>
    writetable(rows, fullfile(root, 'numbers', 'terrain_error.csv'));
end
end

function [S1, S30, f1, used] = prepare(name, lat, lon, alt, dataDir, cacheDir, fid)
S1 = [];  S30 = [];  f1 = "";  used = [lat lon];
cands = [lat lon];  if ~isempty(alt), cands(2, :) = alt; end
for c = 1:size(cands, 1)
    la = cands(c, 1);  lo = cands(c, 2);
    f1 = fullfile(dataDir, name + "_" + c + "_3dep_1m.tif");
    ky = 111195;  kx = ky * cosd(la);  m = 0.004;
    bb = [la - 1000 / ky - m, lo - 1000 / kx - m, la + 1000 / ky + m, lo + 1000 / kx + m];
    if ~isfile(f1)
        ny = round((bb(3) - bb(1)) * ky);  nx = round(ny * (bb(4) - bb(2)) / (bb(3) - bb(1)));
        % the service refuses more than about 8 million pixels in one answer: 2 x 2 pieces, joined into one file
        cx = round(linspace(0, nx, 3));  cy = round(linspace(0, ny, 3));  Zall = zeros(ny, nx, 'single');  ok = true;
        for ia = 1:2
            for ib = 1:2
                w0 = bb(2) + (bb(4) - bb(2)) * cx(ia) / nx;  w1 = bb(2) + (bb(4) - bb(2)) * cx(ia + 1) / nx;
                n1 = bb(3) - (bb(3) - bb(1)) * cy(ib) / ny;  n0 = bb(3) - (bb(3) - bb(1)) * cy(ib + 1) / ny;
                u = sprintf(['https://elevation.nationalmap.gov/arcgis/rest/services/3DEPElevation/ImageServer/exportImage?bbox=%.7f,%.7f,%.7f,%.7f&bboxSR=4326&imageSR=4326' ...
                    '&size=%d,%d&format=tiff&pixelType=F32&noData=-9999&interpolation=RSP_BilinearInterpolation&f=image'], w0, n0, w1, n1, cx(ia + 1) - cx(ia), cy(ib + 1) - cy(ib));
                tf = [tempname '.tif'];  got = false;
                for a = 1:4
                    try, websave(tf, u, weboptions('Timeout', 600, 'UserAgent', 'sitetwin-study')); got = true; break
                    catch e, fprintf(fid, '%s: piece %d%d attempt %d failed: %s\n', name, ia, ib, a, extractBefore(string(e.message) + " in", " in")); pause(30 * a); end
                end
                if ~got, ok = false; break, end
                Zp = readgeoraster(tf, 'OutputType', 'single');  delete(tf);
                Zall(cy(ib) + 1:cy(ib + 1), cx(ia) + 1:cx(ia + 1)) = Zp(1:cy(ib + 1) - cy(ib), 1:cx(ia + 1) - cx(ia));
            end
            if ~ok, break, end
        end
        if ok
            Rr = georefcells([bb(1) bb(3)], [bb(2) bb(4)], [ny nx], 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
            geotiffwrite(f1, Zall, Rr);
        end
        if ~ok, continue, end
    end
    [Z, ~] = readgeoraster(f1, 'OutputType', 'double');
    bad = mean(Z(:) < -9000 | isnan(Z(:)));
    fprintf(fid, '%s candidate %d (%.4f, %.4f): file %s, %d x %d, no-data share %.3f %%\n', name, c, la, lo, f1, size(Z, 1), size(Z, 2), 100 * bad);
    if bad > 0.02, fprintf(fid, '%s candidate %d rejected: more than 2 %% no-data\n', name, c);  continue, end
    used = [la lo];
    try
        S1 = sitetwin.build(Center=[la lo], Radius=1000, Roads=false, MarginDeg=0.002, RoadSearchM=100, CacheDir=cacheDir, Verbose=false, ...
            TerrainOptions={'TerrainFile', f1, 'TerrainAttribution', "Terrain: USGS 3D Elevation Program (3DEP) 1 m"});
        S30 = sitetwin.build(Center=[la lo], Radius=1000, Roads=false, MarginDeg=0.002, RoadSearchM=100, CacheDir=cacheDir, Verbose=false);
        S30 = sitetwin.addLandcover(S30, CacheDir=cacheDir, Verbose=false);
    catch e
        fprintf(fid, '%s candidate %d: build failed: %s %s\n', name, c, e.identifier, e.message);  S1 = [];  continue
    end
    return
end
fprintf(fid, '%s: no candidate worked\n', name);
end

function R = analyse(name, kind, S1, S30, used, fid)
R = table('Size', [0 5], 'VariableTypes', ["string" "string" "string" "double" "string"], 'VariableNames', ["place" "group" "measure" "value" "unit"]);
add = @(g, m, v, u) table(string(name), string(g), string(m), double(v), string(u), 'VariableNames', R.Properties.VariableNames);
t1 = S1.terrain;  t30 = S30.terrain;  b = S1.boundary;
R = [R; add("all", "centre_lat", used(1), "deg"); add("all", "centre_lon", used(2), "deg")];
% ---- height error on the 1 m cells inside the circle
[LO, LA] = meshgrid(t1.lon, t1.lat);
inB = inpolygon(LO, LA, b.ring(:, 2), b.ring(:, 1)) & isfinite(t1.Z) & t1.Z > -9000;
la = LA(inB);  lo = LO(inB);  z1 = double(t1.Z(inB));
z30 = sitetwin.internal.sampleGrid(t30, t30.Z, la, lo);
ok = isfinite(z30);  la = la(ok);  lo = lo(ok);  z1 = z1(ok);  z30 = z30(ok);
off = median(z30 - z1);  err = z30 - z1 - off;
cls = lcAt(S30, la, lo);
grp = groups(cls);
R = [R; add("all", "offset_m", off, "m"); add("all", "cells_1m", numel(err), "count")];
for g = ["all" "open" "forest"]
    sel = pick(grp, g);
    if nnz(sel) == 0, continue, end
    e = abs(err(sel));
    R = [R; add(g, "height_err_median", median(e), "m"); add(g, "height_err_p95", sitetwin.internal.percentile(e, 95), "m"); ...
        add(g, "height_err_gt5m", 100 * mean(e > 5), "%"); add(g, "height_err_signed_median", median(err(sel)), "m"); add(g, "cells_share", 100 * mean(sel), "%")];
end
R = [R; add("built_water", "cells_share", 100 * mean(grp == "other"), "%")];
fprintf(fid, '%s: height error done (offset %.2f m)\n', name, off);
% ---- slope along the route
T1 = S1.route;  T30 = S30.route;
same = max(abs(T1.lat - T30.lat)) < 1e-12 && max(abs(T1.lon - T30.lon)) < 1e-12;
R = [R; add("all", "route_points_equal", same, "1")];
d = abs(T30.slope_deg - T1.slope_deg);  rc = groups(lcAt(S30, T30.lat, T30.lon));
for g = ["all" "open" "forest"]
    sel = pick(rc, g);
    if nnz(sel) == 0, continue, end
    R = [R; add(g, "route_slope_mean_30m", mean(T30.slope_deg(sel)), "deg"); add(g, "route_slope_mean_1m", mean(T1.slope_deg(sel)), "deg"); ...
        add(g, "route_slope_absdiff_median", median(d(sel)), "deg"); add(g, "route_slope_absdiff_p95", sitetwin.internal.percentile(d(sel), 95), "deg"); add(g, "route_points", nnz(sel), "count")];
end
fprintf(fid, '%s: slope done\n', name);
% ---- length over the ground
for st = [1 5 10 30]
    r30 = sitetwin.length3d(S30, Step=st);  r1 = sitetwin.length3d(S1, Step=st);
    R = [R; add("all", sprintf("length_step%d_30m", st), r30.length3d_m, "m"); add("all", sprintf("length_step%d_1m", st), r1.length3d_m, "m"); ...
        add("all", sprintf("ratio_step%d_30m", st), r30.ratio, "1"); add("all", sprintf("ratio_step%d_1m", st), r1.ratio, "1"); ...
        add("all", sprintf("length_step%d_diff_pct", st), 100 * (r30.length3d_m / r1.length3d_m - 1), "%")];
end
R = [R; add("all", "map_length", r1.map_length_m, "m")];
fprintf(fid, '%s: length done\n', name);
% ---- visible area from five points
c = b.centre;  ky = 111195;  kx = ky * cosd(c(1));
pts = [c; c + [500 / ky 0]; c + [0 500 / kx]; c - [500 / ky 0]; c - [0 500 / kx]];
[L30o, L30a] = meshgrid(t30.lon, t30.lat);
in30 = inpolygon(L30o, L30a, b.ring(:, 2), b.ring(:, 1));
cl30 = double(S30.layers.landcover_class.values);
g30 = groups(cl30(in30));
ri = interp1(t1.lat(:), 1:numel(t1.lat), L30a(in30), 'nearest', 'extrap');
ci = interp1(t1.lon(:), 1:numel(t1.lon), L30o(in30), 'nearest', 'extrap');
lin = sub2ind(size(t1.Z), round(ri), round(ci));
S1v = S1;  note = "1 m grid";
agree = zeros(5, 1);  vis30 = agree;  vis1 = agree;  aG = zeros(5, 2);
for q = 1:5
    v30 = sitetwin.viewshed(S30, pts(q, :), EyeHeightM=2, RangeM=1000);
    v1 = sitetwin.viewshed(S1v, pts(q, :), EyeHeightM=2, RangeM=1000);
    a30 = v30.visible(in30);  a1 = v1.visible(lin);
    agree(q) = 100 * mean(a30 == a1);  vis30(q) = 100 * mean(a30);  vis1(q) = 100 * mean(a1);
    for gi = 1:2
        gn = ["open" "forest"];  sel = g30 == gn(gi);
        if any(sel), aG(q, gi) = 100 * mean(a30(sel) == a1(sel)); else, aG(q, gi) = NaN; end
    end
    R = [R; add("all", sprintf("view_agree_point%d", q), agree(q), "%"); add("all", sprintf("view_visible_30m_point%d", q), vis30(q), "%"); add("all", sprintf("view_visible_1m_point%d", q), vis1(q), "%")];
    fprintf(fid, '%s: viewshed point %d done\n', name, q);
end
R = [R; add("all", "view_agree_mean", mean(agree), "%"); add("open", "view_agree_mean", mean(aG(:, 1), 'omitnan'), "%"); add("forest", "view_agree_mean", mean(aG(:, 2), 'omitnan'), "%")];
R = [R; add("all", "view_note_" + strrep(note, " ", "_"), 1, "1")];
end

function cls = lcAt(S, lat, lon)
t = S.terrain;  V = double(S.layers.landcover_class.values);
ri = round(interp1(t.lat(:), 1:numel(t.lat), lat, 'nearest', 'extrap'));
ci = round(interp1(t.lon(:), 1:numel(t.lon), lon, 'nearest', 'extrap'));
cls = V(sub2ind(size(V), ri, ci));
end

function g = groups(cls)
g = repmat("open", size(cls));  g(cls == 10) = "forest";  g(ismember(cls, [50 80])) = "other";
end

function sel = pick(grp, g)
if g == "all", sel = grp ~= "other"; else, sel = grp == g; end
end
