%EX_NOTIONAL_LAYOUTS  "Notional Site": Layout A (outline 4) and Layout B (outline 5), same numbers for both, no judgement of which is better.
%   Fictional facility on real terrain: nothing is built, nothing is copied from any real facility. Gate, fence, roads and blocks are invented.
%   Output (figures/, ignored by git): notional_layout_A_top.png, _A_3d.png, same for B, notional_layouts_side_by_side.png (300 dpi),
%   notional_layouts_comparison.csv; the table is printed and also kept in studies/site_c/layouts_comparison.md.
%   Rules (the same for both):
%     observation points: 8 invented points on a circle of radius 1500 m around the middle of the fence, at bearings 0,45,...,315 degrees,
%       eye 2 m above the ground, range 3000 m; a point of the fence counts as seen if it is visible from at least one point (sitetwin.viewshed).
%     stream crossings: crossings of the computed stream lines (sitetwin.addStreams, 0.5 km2) with the fence line.
%     land cover along the fence: the WorldCover class of the 10 m pixel at every 20 m route point.
%     access road: ends on the first public road or track it meets (layout_contents.m).
%   Terrain: Copernicus DEM GLO-30. Roads: OpenStreetMap contributors, ODbL. Imagery: Sentinel-2. Land cover: ESA WorldCover 2021 (CC BY 4.0).
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));  addpath(fullfile(root, 'toolbox'));  addpath(here);  addpath(fullfile(root, 'studies', 'virtual_survey'));
figDir = fullfile(root, 'figures');  if ~isfolder(figDir), mkdir(figDir); end
args = {};  if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
ky = 111195;  names = ["A" "B"];  files = [4 5];
note = "Notional Site: fictional facility on real terrain";
R = struct();  Sx = cell(1, 2);  Cx = cell(1, 2);
for q = 1:2
    k = files(q);
    site = sitetwin.build('Boundary', fullfile(here, sprintf('outline_%d.csv', k)), 'RoadClasses', "all", 'Verbose', false, args{:});
    site = sitetwin.addImagery(site, 'Provider', "sentinel2", 'Verbose', false, args{:});
    site = sitetwin.addLandcover(site, 'Verbose', false, args{:});
    site = sitetwin.addStreams(site);
    ring = site.boundary.ring;  lat0 = mean(ring(:,1));  lon0 = mean(ring(:,2));  kx = ky * cosd(lat0);
    xy = @(la, lo) [(lo - lon0) * kx, (la - lat0) * ky];
    CT = readtable(fullfile(here, sprintf('outline_%d_contents.csv', k)), 'TextType', 'string');
    c = layout_contents(site, CT, xy);
    F = xy(ring(2:end-1,1), ring(2:end-1,2));  gate = xy(ring(1,1), ring(1,2));  cen = mean(F);
    % observation points
    ang = 0:45:315;  O = cen + 1500 * [sind(ang(:)) cosd(ang(:))];  obs = [lat0 + O(:,2) / ky, lon0 + O(:,1) / kx];
    v = sitetwin.viewshed(site, obs, 2, 3000);
    % numbers
    T = site.route;  L3 = sitetwin.length3d(site);
    [cx, ~, ~] = stream_crossings(site);  nx = numel(cx);          % crossings less than 60 m apart count once
    lc = site.landcover;  code = interp1(lc.lat(:), double(lc.codes(:, 1)) * 0, T.lat) ; %#ok<NASGU>
    ri = min(max(round(interp1(lc.lat(:), 1:numel(lc.lat), T.lat, 'linear', 'extrap')), 1), numel(lc.lat));
    ci = min(max(round(interp1(lc.lon(:), 1:numel(lc.lon), T.lon, 'linear', 'extrap')), 1), numel(lc.lon));
    cod = double(lc.codes(sub2ind(size(lc.codes), ri, ci)));
    cls = lc.classes;  [u, ~, g] = unique(cod);  share = accumarray(g, 1) / numel(cod) * 100;
    txt = strings(0, 1);  [~, o] = sort(share, 'descend');
    for j = o(:)'
        nmj = cls.name(cls.code == u(j));  if isempty(nmj), nmj = "code " + u(j); end
        txt(end+1) = sprintf('%s %.0f%%', nmj, share(j)); %#ok<SAGROW>
    end
    R(q).layout = names(q);  R(q).map_length_m = site.boundary.length_km * 1000;  R(q).ground_length_m = L3.length3d_m;  R(q).area_km2 = site.boundary.area_km2;
    R(q).slope_mean = mean(T.slope_deg);  R(q).slope_p95 = prctile(T.slope_deg, 95);  R(q).slope_max = max(T.slope_deg);
    R(q).gate_road_m = T.road_dist_m(1);  R(q).fence_road_mean_m = mean(T.road_dist_m);  R(q).fence_road_max_m = max(T.road_dist_m);
    R(q).stream_crossings = nx;  R(q).landcover = strjoin(txt, ', ');  R(q).seen_pct = v.route_pct;  R(q).seen_in_range_pct = v.route_in_range_pct;
    R(q).access_m = sum(hypot(diff(c.access(:,1)), diff(c.access(:,2))));  R(q).access_trimmed = c.access_trimmed;
    Sx{q} = site;  Cx{q} = c;
    save_obs{q} = obs; %#ok<SAGROW>
end
T = struct2table(R);  writetable(T, fullfile(figDir, 'notional_layouts_comparison.csv'));
rowsTxt = {
    'Map length of the fence (m)', '%.0f', 'map_length_m';  'Length over the ground (m, 30 m DEM, lower bound)', '%.0f', 'ground_length_m';  'Area inside (km2)', '%.2f', 'area_km2';
    'Slope along the fence: mean (deg)', '%.1f', 'slope_mean';  'Slope along the fence: 95th percentile (deg)', '%.1f', 'slope_p95';  'Slope along the fence: maximum (deg)', '%.1f', 'slope_max';
    'Distance gate to nearest mapped road (m)', '%.0f', 'gate_road_m';  'Distance fence to nearest mapped road: mean (m)', '%.0f', 'fence_road_mean_m';  'Distance fence to nearest mapped road: maximum (m)', '%.0f', 'fence_road_max_m';
    'Computed stream crossings of the fence (count; crossings less than 60 m apart count once)', '%d', 'stream_crossings';  'Share of the fence SEEN from the 8 points (%)', '%.0f', 'seen_pct';  'Share of the fence within 3 km of at least one point (%)', '%.0f', 'seen_in_range_pct';  'Length of the access road to the public track (m)', '%.0f', 'access_m'};
md = "| Measure | Layout A | Layout B |" + newline + "|---|---|---|" + newline;
for i = 1:size(rowsTxt, 1), md = md + sprintf('| %s | %s | %s |\n', rowsTxt{i, 1}, sprintf(rowsTxt{i, 2}, R(1).(rowsTxt{i, 3})), sprintf(rowsTxt{i, 2}, R(2).(rowsTxt{i, 3}))); end
md = md + sprintf('| Land cover along the fence (WorldCover 2021) | %s | %s |\n', R(1).landcover, R(2).landcover);
hdr = "Notional Site (fictional facility on real terrain). Same rules for both layouts; no layout is called better. Terrain: Copernicus DEM GLO-30 (30 m); roads: OpenStreetMap; land cover: ESA WorldCover 2021; streams are computed, not observed." + newline + ...
    "Observation points: 8 invented points on a circle of 1500 m radius around the middle of the fence at bearings 0, 45, ..., 315 degrees, eye 2 m, range 3 km. Access road: ends on the first public track it meets." + newline + newline;
fid = fopen(fullfile(here, 'layouts_comparison.md'), 'w');  fwrite(fid, char(hdr + md));  fclose(fid);
fprintf('%s', hdr + md);
% ---------------- pictures
hf = max(arrayfun(@(q) halfOf(Sx{q}, Cx{q}, save_obs{q}), 1:2));          % the same extent for both layouts: same scale
for q = 1:2, topView(Sx{q}, Cx{q}, save_obs{q}, names(q), note, fullfile(figDir, sprintf('notional_layout_%s_top.png', names(q))), 200, hf); end
F2 = figure('Visible', 'off', 'Position', [20 20 2400 1250], 'Color', 'w');  tl = tiledlayout(F2, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
for q = 1:2, ax = nexttile(tl);  topView(Sx{q}, Cx{q}, save_obs{q}, names(q), note, ax, 0, hf); end
tl.OuterPosition = [0 0.09 1 0.91];                                                % the credits get their own strip, below the maps
annotation(F2, 'textbox', [0.005 0.003 0.99 0.085], 'String', [cellstr(credit(Sx{1})); {'Blue dots: the 8 invented observation points.'}], 'EdgeColor', 'none', 'FontSize', 9, 'Interpreter', 'none', 'VerticalAlignment', 'bottom', 'FitBoxToText', 'off');
title(tl, note + ": Layout A and Layout B on the same ground, same scale, north up", 'FontSize', 15, 'FontWeight', 'bold');
exportgraphics(F2, fullfile(figDir, 'notional_layouts_side_by_side.png'), 'Resolution', 300);  close(F2);
% paper version: both maps with Contrast="strong" and the SAME limits (pooled over both pictures), same scale, north up, no text on the maps.
% Each map is made for 6.6 cm width at 300 dpi (about 780 x 780 pixels; the figure window rounds to a few pixels). Saved: each map alone (no axes), the two together, and the positions of the gate and the 8 points.
paperDir = fullfile(figDir, 'paper');  if ~isfolder(paperDir), mkdir(paperDir); end
Yp = [];
for q = 1:2, x_ = double(Sx{q}.imagery.rgb) / 255;  Yp = [Yp; reshape(0.2126 * x_(:,:,1) + 0.7152 * x_(:,:,2) + 0.0722 * x_(:,:,3), [], 1)]; end %#ok<AGROW>
Yp = sort(Yp);  limPaper = [Yp(ceil(0.01 * numel(Yp))), Yp(ceil(0.99 * numel(Yp)))];
posRows = strings(0, 1);  mapFiles = strings(1, 2);
for q = 1:2
    sq = sitetwin.addImagery(Sx{q}, 'Provider', "sentinel2", 'Contrast', "strong", 'ContrastLimits', limPaper, 'Verbose', false, args{:});     % the public options; the same scene comes from the cache
    mapFiles(q) = fullfile(paperDir, sprintf('layout_%s_map.png', names(q)));
    pos = paperMap(sq, Cx{q}, save_obs{q}, hf, mapFiles(q));
    posRows = [posRows; compose("%s,%s,%.4f,%.4f", names(q), pos.names(:), pos.xy(:,1), pos.xy(:,2))]; %#ok<AGROW>
    fprintf('Layout %s: contrast limits %.3f %.3f, channels limited on %.2f %% of the pixels\n', names(q), sq.imagery.contrast.limits, sq.imagery.contrast.clippedChannelPct);
end
writelines(["layout,item,x_fraction_of_width_from_left,y_fraction_of_height_from_top"; posRows], fullfile(paperDir, 'layout_marker_positions.csv'));
% the two maps side by side in a figure that is exactly as large as its content (maps at 300 dpi, no empty band between them)
wPx = size(imread(mapFiles(1)), 2);  wIn = wPx / 300;  gapIn = 0.12;  mIn = 0.05;  tIn = 0.22;
F3 = figure('Visible', 'off', 'Units', 'inches', 'Position', [1 1 2 * wIn + gapIn + 2 * mIn, wIn + tIn + 2 * mIn], 'Color', 'w');
for q = 1:2
    x = mIn + (q - 1) * (wIn + gapIn);
    ax = axes(F3, 'Units', 'inches', 'Position', [x mIn wIn wIn]);  imshow(imread(mapFiles(q)), 'Parent', ax);
    annotation(F3, 'textbox', 'Units', 'inches', 'Position', [x mIn + wIn wIn tIn], 'String', "Layout " + names(q), 'EdgeColor', 'none', 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
end
exportgraphics(F3, fullfile(paperDir, 'layouts_A_B_top.png'), 'Resolution', 300);  close(F3);
for q = 1:2, view3dPic(Sx{q}, Cx{q}, names(q), note, fullfile(figDir, sprintf('notional_layout_%s_3d.png', names(q)))); end
fprintf('pictures in %s\n', figDir);

function topView(site, c, obs, nm, note, target, dpi, halfFixed, labels)
if nargin < 9, labels = true; end                                  % labels = false: no text labels on the map (paper version)
ky = 111195;  ring = site.boundary.ring;  lat0 = mean(ring(:,1));  lon0 = mean(ring(:,2));  kx = ky * cosd(lat0);
xy = @(la, lo) [(lo - lon0) * kx, (la - lat0) * ky];
if isgraphics(target), ax = target;  fg = [];
else, fg = figure('Visible', 'off', 'Position', [50 50 1300 1100], 'Color', 'w');  ax = axes(fg, 'Position', [0.07 0.1 0.9 0.8]);
end
hold(ax, 'on');  im = site.imagery;  ib = im.bbox;
image(ax, [(ib(2) - lon0) * kx, (ib(4) - lon0) * kx], [(ib(3) - lat0) * ky, (ib(1) - lat0) * ky], im.rgb);  set(ax, 'YDir', 'normal');
F = xy(ring(2:end-1,1), ring(2:end-1,2));  gate = xy(ring(1,1), ring(1,2));
line2(ax, [F; F(1,:)], [1 0.85 0.1], 5, 2.6);  line2(ax, c.access, [1 1 1], 4, 2);  line2(ax, c.inner, [1 1 1], 4, 2);
for b = 1:numel(c.blocks), patch(ax, c.blocks{b}(:,1), c.blocks{b}(:,2), [0.96 0.96 0.96], 'EdgeColor', [0.1 0.1 0.1], 'LineWidth', 1.2); end
plot(ax, gate(1), gate(2), 'v', 'MarkerFaceColor', [0.9 0.1 0.1], 'MarkerEdgeColor', 'w', 'MarkerSize', 12);
O = xy(obs(:,1), obs(:,2));  plot(ax, O(:,1), O(:,2), 'o', 'MarkerFaceColor', [0.2 0.6 1], 'MarkerEdgeColor', 'w', 'MarkerSize', 9);
allp = [F; c.access; O];  lo = min(allp);  hi = max(allp);  cc = (lo + hi) / 2;  half = max(hi - lo) / 2 + 300;  if nargin > 7 && ~isnan(halfFixed), half = halfFixed; end
set(ax, 'XLim', cc(1) + [-half half], 'YLim', cc(2) + [-half half], 'DataAspectRatio', [1 1 1], 'FontSize', 10, 'Layer', 'top');
xlabel(ax, 'metres east of the middle');  ylabel(ax, 'metres north of the middle');  grid(ax, 'on');  ax.GridAlpha = 0.25;  ax.GridColor = 'w';
% obstacles (data units): blocks, gate, observation points, the north arrow and the scale bar
xl = xlim(ax);  yl = ylim(ax);  dx = diff(xl);  dy = diff(yl);
obst = [gate - 70, 140, 140;  O - 60 + 0 * O, 120 * ones(8,1), 120 * ones(8,1)];
for b = 1:numel(c.blocks), B = c.blocks{b};  obst(end+1, :) = [min(B) max(B) - min(B)]; end %#ok<AGROW>
obst(end+1, :) = [xl(2) - 0.14 * dx, yl(2) - 0.30 * dy, 0.14 * dx, 0.30 * dy];  obst(end+1, :) = [xl(2) - 0.04 * dx - 1100, yl(1), 1200, 0.12 * dy]; %#ok<AGROW>
am = mean(c.access);  im_ = mean(c.inner);  fp = F(1,:);
items = {gate, 'main gate'; am, 'access road'; im_, 'inner road'};
ia_ = c.inner(2,:) - c.inner(1,:);  ia_ = ia_ / norm(ia_);
placed = zeros(0, 4);
for i = 1:size(items, 1) * labels
    p = items{i, 1};  best = [];
    for r = [90 150 220 300 400]
        for a = 0:30:330
            cand = p + r * [sind(a) cosd(a)];
            t = text(ax, cand(1), cand(2), items{i, 2}, 'FontSize', 10, 'FontWeight', 'bold', 'Color', 'w', 'BackgroundColor', [0 0 0 0.6], 'Margin', 2, 'HorizontalAlignment', 'center', 'Visible', 'off');
            e = t.Extent;  delete(t);
            if e(1) < xl(1) || e(1) + e(3) > xl(2) || e(2) < yl(1) || e(2) + e(4) > yl(2), continue, end
            hit = any(overlap(e, [obst; placed]));
            if ~hit, best = e;  break, end
        end
        if ~isempty(best), break, end
    end
    if isempty(best), best = [p - 100, 200, 60]; end
    placed(end+1, :) = best; %#ok<AGROW>
    text(ax, best(1) + best(3) / 2, best(2) + best(4) / 2, items{i, 2}, 'FontSize', 10, 'FontWeight', 'bold', 'Color', 'w', 'BackgroundColor', [0 0 0 0.6], 'Margin', 2, 'HorizontalAlignment', 'center');
end
x = xl(2) - 0.07 * dx;  y0 = yl(2) - 0.17 * dy;  Lh = 0.1 * dy;
plot(ax, [x x], [y0 y0 + Lh], '-', 'Color', 'w', 'LineWidth', 4);  patch(ax, x + [-1 1 0] * 0.015 * dx, y0 + Lh + [0 0 1] * 0.035 * dy, 'w', 'EdgeColor', 'w');
text(ax, x, y0 + Lh + 0.055 * dy, 'N', 'Color', 'w', 'FontSize', 16, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'BackgroundColor', [0 0 0 0.5]);
x0 = xl(2) - 0.04 * dx - 1000;  y1 = yl(1) + 0.04 * dy;
plot(ax, [x0 x0 + 1000], [y1 y1], '-', 'Color', 'k', 'LineWidth', 7);  plot(ax, [x0 x0 + 1000], [y1 y1], '-', 'Color', 'w', 'LineWidth', 3);
text(ax, x0 + 500, y1 + 0.03 * dy, '1 km', 'Color', 'w', 'FontSize', 11, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'BackgroundColor', [0 0 0 0.5]);
title(ax, sprintf('Layout %s (%s)', nm, 'top view'), 'FontSize', 13, 'Interpreter', 'none');
if ~isempty(fg)
    sgtitle(fg, note, 'FontSize', 12, 'FontWeight', 'bold');
    annotation(fg, 'textbox', [0.01 0.005 0.98 0.06], 'String', cellstr(credit(site)), 'EdgeColor', 'none', 'FontSize', 8, 'Interpreter', 'none', 'VerticalAlignment', 'bottom');
    exportgraphics(fg, target, 'Resolution', dpi);  close(fg);
else
end
end

function out = paperMap(site, c, obs, half, file)
% One map for print at 6.6 cm width: no axes, no text. Colours separable for colour-blind readers (Okabe-Ito: yellow, vermillion, blue, plus black and white).
ky = 111195;  ring = site.boundary.ring;  lat0 = mean(ring(:,1));  lon0 = mean(ring(:,2));  kx = ky * cosd(lat0);
xy = @(la, lo) [(lo - lon0) * kx, (la - lat0) * ky];
F = xy(ring(2:end-1,1), ring(2:end-1,2));  gate = xy(ring(1,1), ring(1,2));  O = xy(obs(:,1), obs(:,2));
allp = [F; c.access; O];  cc = (min(allp) + max(allp)) / 2;
fg = figure('Visible', 'off', 'Units', 'inches', 'Position', [1 1 2.6 2.6], 'Color', 'w', 'MenuBar', 'none');
ax = axes(fg, 'Position', [0 0 1 1]);  hold(ax, 'on');  im = site.imagery;  ib = im.bbox;
image(ax, [(ib(2) - lon0) * kx, (ib(4) - lon0) * kx], [(ib(3) - lat0) * ky, (ib(1) - lat0) * ky], im.rgb);  set(ax, 'YDir', 'normal');
set(ax, 'XLim', cc(1) + [-half half], 'YLim', cc(2) + [-half half], 'DataAspectRatio', [1 1 1]);  axis(ax, 'off');
cas = [0 0 0];
plot(ax, [F(:,1); F(1,1)], [F(:,2); F(1,2)], '-', 'Color', cas, 'LineWidth', 3.4);  plot(ax, [F(:,1); F(1,1)], [F(:,2); F(1,2)], '-', 'Color', [0.94 0.89 0.26], 'LineWidth', 1.9);
for L = {c.access, c.inner}
    plot(ax, L{1}(:,1), L{1}(:,2), '-', 'Color', cas, 'LineWidth', 2.6);  plot(ax, L{1}(:,1), L{1}(:,2), '-', 'Color', 'w', 'LineWidth', 1.3);
end
for b = 1:numel(c.blocks), patch(ax, c.blocks{b}(:,1), c.blocks{b}(:,2), [1 1 1], 'EdgeColor', cas, 'LineWidth', 1.2); end
plot(ax, O(:,1), O(:,2), 'o', 'MarkerSize', 10.5, 'MarkerFaceColor', cas, 'MarkerEdgeColor', cas);
plot(ax, O(:,1), O(:,2), 'o', 'MarkerSize', 9, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'w');
plot(ax, O(:,1), O(:,2), 'o', 'MarkerSize', 6.5, 'MarkerFaceColor', [0 0.45 0.70], 'MarkerEdgeColor', [0 0.45 0.70]);
plot(ax, gate(1), gate(2), 'v', 'MarkerSize', 14, 'MarkerFaceColor', cas, 'MarkerEdgeColor', cas);
plot(ax, gate(1), gate(2), 'v', 'MarkerSize', 12, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'w');
plot(ax, gate(1), gate(2), 'v', 'MarkerSize', 9, 'MarkerFaceColor', [0.84 0.37 0], 'MarkerEdgeColor', [0.84 0.37 0]);
% north arrow and a 1 km scale bar made of black and white halves (no text; the caption gives the length)
xl = xlim(ax);  yl = ylim(ax);  dx = diff(xl);  dy = diff(yl);
x = xl(2) - 0.07 * dx;  y0 = yl(2) - 0.19 * dy;  Lh = 0.12 * dy;  w = 0.032 * dx;
patch(ax, x + [-w w 0], y0 + Lh + [0 0 0.07 * dy], 'w', 'EdgeColor', cas, 'LineWidth', 1.2);  plot(ax, [x x], [y0 y0 + Lh], '-', 'Color', cas, 'LineWidth', 4);  plot(ax, [x x], [y0 y0 + Lh], '-', 'Color', 'w', 'LineWidth', 2);
patch(ax, x + [-w w 0], y0 + Lh + [0 0 0.07 * dy], 'w', 'EdgeColor', cas, 'LineWidth', 1.2);
x0 = xl(2) - 0.05 * dx - 1000;  y1 = yl(1) + 0.05 * dy;  hh = 0.018 * dy;
patch(ax, [x0 x0 + 500 x0 + 500 x0], y1 + [0 0 hh hh], 'k', 'EdgeColor', 'k');  patch(ax, [x0 + 500 x0 + 1000 x0 + 1000 x0 + 500], y1 + [0 0 hh hh], 'w', 'EdgeColor', 'k', 'LineWidth', 1);
exportgraphics(fg, file, 'Resolution', 300, 'BackgroundColor', 'w');
A = imread(file);  if size(A, 1) ~= size(A, 2) || abs(size(A, 1) - 780) > 8, error('paperMap: the map must be square and about 780 pixels (6.6 cm at 300 dpi), got %d x %d', size(A, 2), size(A, 1)); end
close(fg);
fx = @(p) (p(:,1) - (cc(1) - half)) / (2 * half);  fy = @(p) ((cc(2) + half) - p(:,2)) / (2 * half);
P = [gate; O];  out = struct('names', ["gate"; compose("observation_point_%d", (1:size(O, 1))')], 'xy', [fx(P) fy(P)]);
end

function h = halfOf(site, c, obs)
ky = 111195;  ring = site.boundary.ring;  lat0 = mean(ring(:,1));  lon0 = mean(ring(:,2));  kx = ky * cosd(lat0);
xy = @(la, lo) [(lo - lon0) * kx, (la - lat0) * ky];
F = xy(ring(2:end-1,1), ring(2:end-1,2));  O = xy(obs(:,1), obs(:,2));  allp = [F; c.access; O];  h = max(max(allp) - min(allp)) / 2 + 300;
end

function view3dPic(site, c, nm, note, fn)
ky = 111195;  ring = site.boundary.ring;  lat0 = mean(ring(:,1));  lon0 = mean(ring(:,2));  kx = ky * cosd(lat0);
xy = @(la, lo) [(lo - lon0) * kx, (la - lat0) * ky];  t = site.terrain;
F = xy(ring(2:end-1,1), ring(2:end-1,2));  cen = mean(F);
elevAt = @(p) interp2(t.lon(:)', t.lat(:), double(t.Z), lon0 + p(:,1) / kx, lat0 + p(:,2) / ky);
ang = 0:10:350;  rm = zeros(size(ang));
for a = 1:numel(ang), d = [sind(ang(a)) cosd(ang(a))];  rm(a) = mean(elevAt(cen + (1500:100:3500)' * d), 'omitnan'); end
[~, ia] = max(rm);  mtDir = ang(ia);
VE = 1.6;  W = max(hypot(F(:,1) - cen(1), F(:,2) - cen(2))) + 1800;
Zd = imdilate(double(t.Z), ones(3));  zf = @(p) interp2(t.lon(:)', t.lat(:), Zd, lon0 + p(:,1) / kx, lat0 + p(:,2) / ky) * VE;     % highest of 3 x 3 cells: lines do not sink into ridges
fg = sitetwin.view3d(site, View=[-mtDir 22], Window=W, VerticalExaggeration=VE, Title=sprintf('Layout %s: %s', nm, note), ...
    Points=[site.boundary.ring(1,1) site.boundary.ring(1,2)], PointLabels="main gate", Note="Fictional facility: invented gate, fence, roads and blocks.", Visible=false, Size=[1600 1200]);
ax3 = fg.UserData.axes;  hold(ax3, 'on');
lift = 0.006 * W + 8;
for ln = {c.access, c.inner}
    G = densify(ln{1}, 15);  z = movmean(zf(G), 7) + lift;
    plot3(ax3, G(:,1), G(:,2), z, '-', 'Color', [0 0 0], 'LineWidth', 4.4);  plot3(ax3, G(:,1), G(:,2), z + 0.5, '-', 'Color', [1 1 1], 'LineWidth', 2.6);
end
for b = 1:numel(c.blocks)
    B = c.blocks{b}(1:4, :);  zg = max(zf(B)) + lift * 0.5;  h = 10 * VE;
    V8 = [B zg * ones(4,1); B (zg + h) * ones(4,1)];
    patch(ax3, 'Vertices', V8, 'Faces', [1 2 3 4; 5 6 7 8; 1 2 6 5; 2 3 7 6; 3 4 8 7; 4 1 5 8], 'FaceColor', [0.95 0.95 0.95], 'EdgeColor', [0.1 0.1 0.1], 'LineWidth', 0.8, 'FaceLighting', 'none');
end
exportgraphics(fg, fn, 'Resolution', 200);  close(fg);
end

function o = overlap(e, B)
o = e(1) < B(:,1) + B(:,3) & e(1) + e(3) > B(:,1) & e(2) < B(:,2) + B(:,4) & e(2) + e(4) > B(:,2);
end
function line2(ax, P, col, w1, w2)
plot(ax, P(:,1), P(:,2), '-', 'Color', [0 0 0], 'LineWidth', w1);  plot(ax, P(:,1), P(:,2), '-', 'Color', col, 'LineWidth', w2);
end
function P = densify(L, step)
P = L(1,:);
for i = 2:size(L, 1), n = max(1, ceil(norm(L(i,:) - L(i-1,:)) / step));  t = (1:n)' / n;  P = [P; L(i-1,:) + (L(i,:) - L(i-1,:)) .* t]; end %#ok<AGROW>
end
function s = credit(site)
s = string(site.attribution(:));  if isfield(site, 'imagery') && isstruct(site.imagery) && isfield(site.imagery, 'attribution'), s = [s; string(site.imagery.attribution(:))]; end
s = unique(s, 'stable');  s = s(~startsWith(s, "Buildings"));
end
