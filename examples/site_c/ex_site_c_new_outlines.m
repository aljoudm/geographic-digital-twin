%EX_SITE_C_NEW_OUTLINES  "Notional Site C": the three NEW outlines (4, 5, 6), each with its fictional contents, as one north-up top view and
%   one 3D view from the plain towards the mountain. Fictional facility on real terrain: nothing is built, nothing is copied from any real facility.
%   Needs the outline files (make_outlines_v2.m). Pictures go to figures/review (ignored by git); cacheDir may be defined before running.
%   Terrain: Copernicus DEM GLO-30. Roads: OpenStreetMap contributors, ODbL. Imagery: one Sentinel-2 scene (Copernicus Sentinel data), see the credit on each picture.
here = fileparts(mfilename('fullpath'));  outDir = fullfile(here, '..', '..', 'figures', 'review');
if ~isfolder(outDir), mkdir(outDir); end
args = {};  if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
note = "Notional Site C: fictional facility on real terrain";
ky = 111195;
if ~exist('which_', 'var'), which_ = 4:6; end
for k = which_
    isNew = k >= 4;  tag = ternary(isNew, 'new', 'old');
    f = fullfile(here, sprintf('outline_%d.csv', k));
    site = sitetwin.build('Boundary', f, 'RoadClasses', "all", 'Verbose', false, args{:});
    site = sitetwin.addImagery(site, 'Provider', "sentinel2", 'Verbose', false, args{:});
    if isNew, sitetwin.save(site, fullfile(here, '..', '..', 'figures', sprintf('siteC_outline%d_s2_site.mat', k))); end
    if isNew, CT = readtable(fullfile(here, sprintf('outline_%d_contents.csv', k)), 'TextType', 'string');
    else, CT = table(strings(0,1), strings(0,1), zeros(0,1), zeros(0,1), zeros(0,1), 'VariableNames', {'kind','name','seq','lat','lon'}); end
    ring = site.boundary.ring;  lat0 = mean(ring(:,1));  lon0 = mean(ring(:,2));  kx = ky * cosd(lat0);
    xy = @(la, lo) [(lo - lon0) * kx, (la - lat0) * ky];
    t = site.terrain;  [LO, LA] = meshgrid(t.lon(:)', t.lat(:));  XX = (LO - lon0) * kx;  YY = (LA - lat0) * ky;
    elevAt = @(p) interp2(t.lon(:)', t.lat(:), double(t.Z), lon0 + p(:,1) / kx, lat0 + p(:,2) / ky);
    F = xy(ring(1:end-1,1), ring(1:end-1,2));  F = F(2:end, :);                 % corners (row 1 of the file is the gate)
    gate = xy(ring(1,1), ring(1,2));
    cen = mean(F);
    % ---- numbers: slope along the fence, nothing steep inside, mountain behind
    T = site.route;  inP = inpolygon(XX, YY, F(:,1), F(:,2));  S = double(site.layers.slope_deg.values);
    ang = 0:10:350;  rm = zeros(size(ang));
    for a = 1:numel(ang), d = [sind(ang(a)) cosd(ang(a))];  P = cen + (1500:100:3500)' * d;  rm(a) = mean(elevAt(P), 'omitnan'); end
    [~, ia] = max(rm);  mtDir = ang(ia);                                      % compass bearing of the mountain
    [zi, ii] = max(double(t.Z(inP)));  xi = XX(inP);  yi = YY(inP);
    fprintf('\noutline %d: %s\n  length %.2f km, area %.2f km2, slope along fence max %.1f p95 %.1f share>5deg %.2f\n', k, note, site.boundary.length_km, site.boundary.area_km2, max(T.slope_deg), prctile(T.slope_deg, 95), mean(T.slope_deg > 5));
    Fd = densify([F; F(1,:)], 20);  dHigh = min(hypot(xi(ii) - Fd(:,1), yi(ii) - Fd(:,2)));
    fprintf('  inside: slope p95 %.1f, highest point inside %.0f m, %.0f m from the fence (fence max %.0f m); mountain at bearing %d deg, mean height 1.5-3.5 km there %.0f m vs inside %.0f m\n', ...
        prctile(S(inP), 95), zi, dHigh, max(T.elev_m), mtDir, max(rm), mean(double(t.Z(inP))));
    c = contents(CT, xy);
    % ================= top view, north up
    ext = [min(F(:,1)) max(F(:,1)) min(F(:,2)) max(F(:,2))];  pad = 800;
    fg = figure('Visible', 'off', 'Position', [50 50 1400 1100], 'Color', 'w');
    ax = axes(fg, 'Position', [0.06 0.09 0.9 0.82]);  hold(ax, 'on');
    im = site.imagery;  ib = im.bbox;
    image(ax, [(ib(2) - lon0) * kx, (ib(4) - lon0) * kx], [(ib(3) - lat0) * ky, (ib(1) - lat0) * ky], im.rgb);  set(ax, 'YDir', 'normal');
    fillLine(ax, [F; F(1,:)], [0 0 0], [1 0.85 0.1], 5, 2.6);
    if isNew, fillLine(ax, c.access, [0 0 0], [1 1 1], 4, 2);  fillLine(ax, c.inner, [0 0 0], [1 1 1], 4, 2); end
    for b = 1:numel(c.blocks), patch(ax, c.blocks{b}(:,1), c.blocks{b}(:,2), [0.96 0.96 0.96], 'EdgeColor', [0.1 0.1 0.1], 'LineWidth', 1.2); end
    plot(ax, gate(1), gate(2), 'v', 'MarkerFaceColor', [0.9 0.1 0.1], 'MarkerEdgeColor', 'w', 'MarkerSize', 13);
    lab = @(p, s, dx, dy, ha) text(ax, p(1) + dx, p(2) + dy, s, 'FontSize', 13, 'FontWeight', 'bold', 'Color', 'w', 'BackgroundColor', [0 0 0 0.55], 'Margin', 3, 'HorizontalAlignment', ha);
    dirM = [sind(mtDir) cosd(mtDir)];  [~, farIdx] = max(F * dirM');  fp = F(farIdx,:);
    if ~isNew, c.inner = [gate; cen];  c.access = [gate; gate]; end
    ia_ = c.inner(2,:) - c.inner(1,:);  ia_ = ia_ / norm(ia_);  perp = [-ia_(2) ia_(1)];  if perp * dirM' < 0, perp = -perp; end    % the side of the inner road that faces the mountain
    lab(gate, 'main gate', 0, 0, 'center');  set(findobj(ax, 'Type', 'text', 'String', 'main gate'), 'Position', [gate(1) - 90 gate(2) + 170 0], 'HorizontalAlignment', 'right');
    lab(fp - 0.5 * [0 0], 'fence', 0, 0, 'center');  set(findobj(ax, 'Type', 'text', 'String', 'fence'), 'Position', [fp(1) - 160 * dirM(1) - 330 * perp(1) * 0 , fp(2) - 130 * dirM(2) - 0, 0], 'HorizontalAlignment', 'center');
    if isNew
    am = mean(c.access);  lab(am, 'access road', 0, 0, 'center');  set(findobj(ax, 'Type', 'text', 'String', 'access road'), 'Position', [am(1) + 0 - 250 * perp(1), am(2) - 250 * perp(2), 0]);
    im_ = mean(c.inner);  lab(im_, 'inner road', 0, 0, 'center');  set(findobj(ax, 'Type', 'text', 'String', 'inner road'), 'Position', [im_(1) - 300 * perp(1), im_(2) - 300 * perp(2), 0]);
    end
    pm = fp + 1500 * dirM;  pa = fp + 150 * dirM;
    quiver(ax, pa(1), pa(2), pm(1) - pa(1), pm(2) - pa(2), 0, 'Color', 'w', 'LineWidth', 2.5, 'MaxHeadSize', 1.2);
    lab(pm, 'mountain (behind the fence)', 0, 120, 'center');
    allp = [F; c.access; pm];  lo = min(allp);  hi = max(allp);  cc = (lo + hi) / 2;  half = max(hi - lo) / 2 + 500;
    set(ax, 'XLim', cc(1) + [-half half], 'YLim', cc(2) + [-half half], 'DataAspectRatio', [1 1 1], 'FontSize', 11, 'Layer', 'top');
    xlabel(ax, 'metres east of the middle');  ylabel(ax, 'metres north of the middle');  grid(ax, 'on');  ax.GridAlpha = 0.25;  ax.GridColor = 'w';
    northArrow(ax);  scaleBar(ax);
    title(ax, sprintf('Outline %d (%s), top view, north up. %s', k, tag, note), 'FontSize', 12.5, 'Interpreter', 'none');
    annotation(fg, 'textbox', [0.01 0.005 0.98 0.075], 'String', cellstr(credit(site)), 'EdgeColor', 'none', 'FontSize', 8.5, 'Interpreter', 'none', 'VerticalAlignment', 'bottom');
    exportgraphics(fg, fullfile(outDir, sprintf('outline%d_top.png', k)), 'Resolution', 200);  close(fg);
    % ================= 3D view from the plain towards the mountain
    VE = 1.6;  W = max(hypot(F(:,1) - cen(1), F(:,2) - cen(2))) + 1800;
    gp = [site.boundary.ring(1,1) site.boundary.ring(1,2)];
    fg = sitetwin.view3d(site, View=[-mtDir 22], Window=W, VerticalExaggeration=VE, Title=sprintf('Outline %d (%s): %s', k, tag, note), ...
        Points=gp, PointLabels="main gate", Note="Fictional facility: invented gate and fence. Vertical exaggeration " + VE + ".", Visible=false);
    ax3 = findobj(fg, 'Type', 'axes');  ax3 = ax3(arrayfun(@(a) ~isempty(findobj(a, 'Type', 'surface')), ax3));  ax3 = ax3(1);  hold(ax3, 'on');
    lift = 0.004 * W + 6;
    z = @(p) elevAt(p) * VE;
    ground = @(L, h) [L, z(L) + h];
    for ln = ternary(isNew, {c.access, c.inner}, {})
        G = ground(densify(ln{1}, 40), lift * 0.6);  plot3(ax3, G(:,1), G(:,2), G(:,3), '-', 'Color', [0 0 0], 'LineWidth', 3.6);  plot3(ax3, G(:,1), G(:,2), G(:,3), '-', 'Color', [1 1 1], 'LineWidth', 2.2);
    end
    for b = 1:numel(c.blocks)
        B = c.blocks{b};  B = B(1:4, :);  zg = max(z(B)) + lift * 0.4;  h = 10 * VE;
        V8 = [B zg * ones(4,1); B (zg + h) * ones(4,1)];
        Fc = [1 2 3 4; 5 6 7 8; 1 2 6 5; 2 3 7 6; 3 4 8 7; 4 1 5 8];
        patch(ax3, 'Vertices', V8, 'Faces', Fc, 'FaceColor', [0.95 0.95 0.95], 'EdgeColor', [0.1 0.1 0.1], 'LineWidth', 0.8, 'FaceLighting', 'none');
    end
    Gf = ground(densify([F; F(1,:)], 40), lift * 0.8);  plot3(ax3, Gf(:,1), Gf(:,2), Gf(:,3), '-', 'Color', [0 0 0], 'LineWidth', 6);  plot3(ax3, Gf(:,1), Gf(:,2), Gf(:,3), '-', 'Color', [1 0.85 0.1], 'LineWidth', 3);
    tl = @(p, s, dz) text(ax3, p(1), p(2), z(p) + dz, s, 'FontSize', 13, 'FontWeight', 'bold', 'Color', 'w', 'BackgroundColor', [0 0 0 0.6], 'Margin', 3, 'HorizontalAlignment', 'center');
    mid = F(1,:) + 0.5 * (F(2,:) - F(1,:));
    tl(fp, 'fence', 120 * VE);
    pm3 = cen + 2300 * [sind(mtDir) cosd(mtDir)];  tl(pm3, 'mountain', 260 * VE);
    exportgraphics(fg, fullfile(outDir, sprintf('outline%d_3d.png', k)), 'Resolution', 200);  close(fg);
    fprintf('  pictures: %s and %s\n', fullfile(outDir, sprintf('outline%d_top.png', k)), fullfile(outDir, sprintf('outline%d_3d.png', k)));
end

function c = contents(CT, xy)
c = struct('access', [], 'inner', [], 'blocks', {{}});
a = CT(CT.kind == "access_road", :);  c.access = xy(a.lat, a.lon);
a = CT(CT.kind == "inner_road", :);  c.inner = xy(a.lat, a.lon);
nm = unique(CT.name(CT.kind == "block"), 'stable');
for i = 1:numel(nm), a = CT(CT.name == nm(i), :);  q = xy(a.lat, a.lon);  c.blocks{end+1} = [q; q(1,:)]; end
end
function x = site_ring_x(ring, lon0, kx), x = (ring(:,2) - lon0) * kx; end
function y = site_ring_y(ring, lat0), y = (ring(:,1) - lat0) * 111195; end
function P = densify(L, step)
P = L(1,:);
for i = 2:size(L, 1), n = max(1, ceil(norm(L(i,:) - L(i-1,:)) / step));  t = (1:n)' / n;  P = [P; L(i-1,:) + (L(i,:) - L(i-1,:)) .* t]; end %#ok<AGROW>
end
function fillLine(ax, P, ~, col, w1, w2)
plot(ax, P(:,1), P(:,2), '-', 'Color', [0 0 0], 'LineWidth', w1);  plot(ax, P(:,1), P(:,2), '-', 'Color', col, 'LineWidth', w2);
end
function northArrow(ax)
xl = xlim(ax);  yl = ylim(ax);  x = xl(2) - 0.07 * diff(xl);  y0 = yl(2) - 0.17 * diff(yl);  L = 0.1 * diff(yl);
plot(ax, [x x], [y0 y0 + L], '-', 'Color', 'w', 'LineWidth', 4);
patch(ax, x + [-1 1 0] * 0.015 * diff(xl), y0 + L + [0 0 1] * 0.035 * diff(yl), 'w', 'EdgeColor', 'w');
text(ax, x, y0 + L + 0.055 * diff(yl), 'N', 'Color', 'w', 'FontSize', 20, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'BackgroundColor', [0 0 0 0.5]);
end
function scaleBar(ax)
xl = xlim(ax);  yl = ylim(ax);  x0 = xl(1) + 0.05 * diff(xl);  y0 = yl(1) + 0.05 * diff(yl);
plot(ax, [x0 x0 + 1000], [y0 y0], '-', 'Color', 'k', 'LineWidth', 7);  plot(ax, [x0 x0 + 1000], [y0 y0], '-', 'Color', 'w', 'LineWidth', 3);
text(ax, x0 + 500, y0 + 0.03 * diff(yl), '1 km', 'Color', 'w', 'FontSize', 13, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'BackgroundColor', [0 0 0 0.5]);
end
function s = credit(site)
s = unique(string(site.attribution(:)), 'stable');  s = s(~startsWith(s, "Land cover") & ~startsWith(s, "Buildings"));
end

function r = ternary(c, a, b)
if c, r = a; else, r = b; end
end
