function f = realisticView(site, o)
%REALISTICVIEW  The "realistic" style of sitetwin.view3d: satellite image (or natural colours) draped on the terrain,
%   hillshade, perspective camera, thin boundary and roads lying on the ground, no axes box. Mouse rotate and zoom work.
t = site.terrain;  L = site.layers;
if o.ColorBy ~= "", checkLayer(L, o.ColorBy); end
if o.BoundaryColorBy ~= "", checkLayer(L, o.BoundaryColorBy); end
if o.Theme == "dark"
    bg = [0.035 0.045 0.06];  tc = [0.93 0.95 0.97];  halo = [0 0 0];
else
    bg = [1 1 1];  tc = [0.08 0.10 0.13];  halo = [0 0 0];
end
ky = 111195;
ring = site.boundary.ring;
lat0 = mean(ring(:,1));  lon0 = mean(ring(:,2));  kx = ky * cosd(lat0);       % origin: middle of the boundary
lat = t.lat(:);  lon = t.lon(:)';
Xall = (lon - lon0) * kx;  Yall = (lat - lat0) * ky;
bxr = (ring(:,2) - lon0) * kx;  byr = (ring(:,1) - lat0) * ky;
half = max([abs(bxr); abs(byr)]);
W = o.Window;
if isnan(W), W = max(1.5 * half, 1500); end
ri = find(abs(Yall) <= W);  ci = find(abs(Xall) <= W);
if numel(ri) < 3 || numel(ci) < 3
    error('sitetwin:view3d:window', 'The window (%g m) leaves fewer than 3 terrain rows or columns.', W);
end
stride = max(1, ceil(sqrt(numel(ri) * numel(ci) / 8e5)));
ri = ri(1:stride:end);  ci = ci(1:stride:end);
VE = o.VerticalExaggeration;
Zr = double(t.Z(ri, ci));  Z = Zr * VE;
X = repmat(Xall(ci), numel(ri), 1);  Y = repmat(Yall(ri), 1, numel(ci));

% ---- colour: imagery or natural colours, optional layer tint, hillshade
imagery = [];
if isstruct(o.Imagery)
    imagery = o.Imagery;
elseif o.Imagery == "auto" && isfield(site, 'imagery') && ~isempty(site.imagery)
    imagery = site.imagery;
end
[img, kind] = sitetwin.internal.baseTexture(t, imagery, ri, ci, 3000);
base = double(img) / 255;
if kind == "imagery"                         % pale scenes: one common contrast stretch (1 % to 99 % of brightness), colours keep their balance
    base = sitetwin.internal.enhanceImagery(base);
end
[h, w, ~] = size(base);
if o.ColorBy ~= ""
    v = double(L.(o.ColorBy).values(ri, ci));
    if isempty(o.CLim), cl = [min(v(:)) max(v(:))]; else, cl = o.CLim; end
    cm = feval(char(o.Colormap), 256);
    idx = 1 + floor(255 * min(max((v - cl(1)) / max(diff(cl), eps), 0), 1));
    tint = reshape(cm(idx(:), :), [size(v) 3]);
    tint = imresize(tint, [h w], 'bilinear');
    base = 0.35 * base + 0.65 * tint;
end
dxm = abs(mean(diff(Xall(ci))));  dym = abs(mean(diff(Yall(ri))));
hs = sitetwin.internal.hillshade(Z, dxm, dym, o.SunAzimuth, o.SunAltitude);
hs = imresize(hs, [h w], 'bilinear');
if kind == "imagery", k = 0.62 + 0.48 * hs; else, k = 0.40 + 0.72 * hs; end
tex = uint8(255 * min(max(base .* k, 0), 1));

if o.Visible, vis = 'on'; else, vis = 'off'; end
f = figure('Visible', vis, 'Color', bg, 'Position', [100 100 o.Size], 'InvertHardcopy', 'off', 'Name', 'sitetwin view', 'NumberTitle', 'off');
ax = axes(f, 'Position', [0 0.05 1 0.95], 'Color', bg);  hold(ax, 'on');
surface(ax, X, Y, Z, tex, 'FaceColor', 'texturemap', 'EdgeColor', 'none', 'FaceLighting', 'none');

% ---- boundary and roads lying on the ground (a slightly dilated copy of the terrain keeps them from hiding in ridges)
Zd = imdilate(Zr, strel('disk', 1)) * VE;
Fz = griddedInterpolant({flipud(Yall(ri)), Xall(ci)}, flipud(Zd), 'linear', 'nearest');
lift = (0.004 * W + 1.5) * max(VE, 1);
bTxt = "";
% boundary: the ring densified to about 25 m, height smoothed along the line so it stays clean
[rlat, rlon] = densify(ring(:,1), ring(:,2), 25, ky, kx);
px = (rlon - lon0) * kx;  py = (rlat - lat0) * ky;  pz = movmean(Fz(py, px), 9) + lift;
outB = abs(px) > W | abs(py) > W;  px(outB) = NaN;  py(outB) = NaN;       % only the part inside the window
if o.ShowRoads && isfield(site, 'roads') && ~isempty(site.roads.ways)
    rx = [];  ry = [];
    for q = 1:numel(site.roads.ways)
        wq = site.roads.ways(q);
        xq = (wq.lon - lon0) * kx;  yq = (wq.lat - lat0) * ky;
        out = abs(xq) > W | abs(yq) > W;  xq(out) = NaN;  yq(out) = NaN;
        rx = [rx; xq; NaN]; ry = [ry; yq; NaN]; %#ok<AGROW>
    end
    rz = Fz(ry, rx) + 0.8 * lift;
    plot3(ax, rx, ry, rz - 0.3 * lift, '-', 'Color', halo, 'LineWidth', 2.6);
    plot3(ax, rx, ry, rz, '-', 'Color', [1 1 1], 'LineWidth', 1.1);
end
if o.BoundaryColorBy == ""
    plot3(ax, px, py, pz - 0.3 * lift, '-', 'Color', halo, 'LineWidth', 3.2);
    plot3(ax, px, py, pz, '-', 'Color', [1 0.78 0.1], 'LineWidth', 1.6);
else
    cv = sitetwin.internal.sampleGrid(t, L.(o.BoundaryColorBy).values, rlat, rlon);
    cv = cv(:);
    lo = min(cv);  hi = max(cv);
    ix = 1 + floor(255 * (cv - lo) / max(hi - lo, eps));  cmb = turbo(256);
    plot3(ax, px, py, pz - 0.3 * lift, '-', 'Color', halo, 'LineWidth', 4);
    patch(ax, 'XData', [px; NaN], 'YData', [py; NaN], 'ZData', [pz; NaN], 'CData', reshape([cmb(ix, :); NaN NaN NaN], [], 1, 3), ...
        'FaceColor', 'none', 'EdgeColor', 'interp', 'LineWidth', 2.2);
    bTxt = sprintf('boundary colour (turbo): %s [%s], blue = %.4g, red = %.4g', L.(o.BoundaryColorBy).name, L.(o.BoundaryColorBy).unit, lo, hi);
end

% ---- camera: perspective, aimed at the middle of the boundary
inC = inpolygon(X, Y, bxr, byr);
if any(inC(:)), zc = median(Z(inC)); else, zc = median(Z(:)); end
tgt = [0 0 zc];
set(ax, 'XLim', [-W W], 'YLim', [-W W], 'ZLim', [min(Z(:)) max(max(Z(:)), zc + 0.2 * W)], 'Projection', 'perspective', 'CameraUpVector', [0 0 1], 'Clipping', 'off');
daspect(ax, [1 1 1]);  axis(ax, 'off');
fov = o.FieldOfView;
A = o.Size(1) / (0.95 * o.Size(2));
d = o.Distance;
if isnan(d), d = 1.15 * W / (tand(fov / 2) * A); end
az = o.View(1);  el = o.View(2);
set(ax, 'CameraTarget', tgt, 'CameraPosition', tgt + d * [sind(az) * cosd(el), -cosd(az) * cosd(el), sind(el)], 'CameraViewAngle', fov);

% ---- overlay (north arrow, scale bar, texts) in figure coordinates; redrawn when the camera moves
ov = axes(f, 'Position', [0 0 1 1], 'Visible', 'off', 'XLim', [0 1], 'YLim', [0 1], 'HitTest', 'off', 'PickableParts', 'none');
hold(ov, 'on');
att = cellstr(site.attribution(:));
if kind == "imagery" && isfield(imagery, 'attribution'), att = unique([att; cellstr(imagery.attribution)], 'stable'); end
txt = text(ov, 0.006, 0.008, att, 'FontSize', 6, 'BackgroundColor', bg, 'Margin', 1.5, 'Color', tc, 'Interpreter', 'none', 'VerticalAlignment', 'bottom', 'HorizontalAlignment', 'left');
if VE ~= 1
    text(ov, 0.012, 0.975, sprintf('vertical exaggeration: x%g', VE), 'FontSize', 10, 'FontWeight', 'bold', 'Color', tc, 'VerticalAlignment', 'top');
end
if o.Title ~= ""
    text(ov, 0.5, 0.975, char(o.Title), 'FontSize', 12, 'FontWeight', 'bold', 'Color', tc, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'Interpreter', 'none');
end
if bTxt ~= ""
    text(ov, 0.012, 0.93, char(bTxt), 'FontSize', 8, 'Color', tc, 'VerticalAlignment', 'top', 'Interpreter', 'none');
end
if o.ColorBy ~= ""
    cbx = axes(f, 'Position', [0.955 0.22 0.012 0.5], 'HitTest', 'off');
    image(cbx, [0 1], cl, reshape(cm, [256 1 3]));
    set(cbx, 'YDir', 'normal', 'XTick', [], 'FontSize', 8, 'Color', bg, 'XColor', tc, 'YColor', tc, 'Box', 'on');
    ylabel(cbx, sprintf('%s [%s]', L.(o.ColorBy).name, L.(o.ColorBy).unit), 'Interpreter', 'none', 'Color', tc, 'FontSize', 8);
end
state = struct('arrow', gobjects(0), 'bar', gobjects(0));
update = @(~, ~) redrawOverlay();
redrawOverlay();
try
    addlistener(ax, 'CameraPosition', 'PostSet', update);
    addlistener(ax, 'CameraViewAngle', 'PostSet', update);
    addlistener(ax, 'CameraTarget', 'PostSet', update);
catch
end
f.SizeChangedFcn = @(~, ~) redrawOverlay();
% mouse: the default interaction set of 3-D axes is kept (left drag rotates, wheel zooms, the toolbar pans)
f.UserData = struct('axes', ax, 'overlay', ov, 'origin', [lat0 lon0], 'window', W, 'style', 'realistic', 'texture', kind);

    function redrawOverlay()
        if ~isvalid(ax) || ~isvalid(ov), return, end
        delete(state.arrow);  delete(state.bar);
        pos = ax.CameraPosition;  tg = ax.CameraTarget;  vv = tg - pos;  dd = norm(vv);
        b = atan2d(vv(1), vv(2));                               % compass bearing the camera looks towards
        elv = asind(-vv(3) / dd);
        fpx = f.Position(3:4);  apx = [fpx(1), 0.95 * fpx(2)];
        Aax = apx(1) / apx(2);
        % north arrow: screen direction of north for this camera (foreshortened vertically by sin(elevation))
        sx = -sind(b);  sy = cosd(b) * sind(max(elv, 5));
        u = [sx sy] / hypot(sx, sy);
        Lp = 46;  c = [0.94 0.86];
        tip = c + 0.5 * Lp * u ./ fpx;  tail = c - 0.5 * Lp * u ./ fpx;
        nrm = [-u(2) u(1)];  hw = 0.17 * Lp;
        pts = [tip; tail + hw * nrm ./ fpx; tail - hw * nrm ./ fpx];
        a1 = patch(ov, pts(:, 1), pts(:, 2), bg, 'EdgeColor', tc, 'LineWidth', 1.2);
        a2 = text(ov, tip(1) + 0.4 * Lp * u(1) / fpx(1), tip(2) + 0.4 * Lp * u(2) / fpx(2), 'N', 'FontWeight', 'bold', 'FontSize', 13, 'Color', tc, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
        state.arrow = [a1 a2];
        % scale bar: valid at the depth of the camera target (a horizontal segment across the view)
        fracPerM = 1 / (2 * dd * tand(ax.CameraViewAngle / 2) * Aax);
        target = 0.16;
        Lm = niceLength(target / fracPerM);
        bw = Lm * fracPerM;  x0 = 0.035;  y0 = 0.115;
        b1 = plot(ov, [x0 x0 + bw], [y0 y0], '-', 'Color', tc, 'LineWidth', 4);
        b2 = plot(ov, [x0 x0 + bw], [y0 y0], '-', 'Color', bg, 'LineWidth', 1.6);
        if Lm >= 1000, lab = sprintf('%g km', Lm / 1000); else, lab = sprintf('%g m', Lm); end
        b3 = text(ov, x0 + bw / 2, y0 + 0.012, [lab ' (at the site)'], 'FontSize', 8, 'FontWeight', 'bold', 'Color', tc, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
        state.bar = [b1 b2 b3];
    end
end

function [la, lo] = densify(lat, lon, step, ky, kx)
la = lat(1);  lo = lon(1);
for q = 1:numel(lat) - 1
    n = max(1, ceil(hypot((lat(q+1) - lat(q)) * ky, (lon(q+1) - lon(q)) * kx) / step));
    la = [la; lat(q) + (lat(q+1) - lat(q)) * (1:n)' / n]; %#ok<AGROW>
    lo = [lo; lon(q) + (lon(q+1) - lon(q)) * (1:n)' / n]; %#ok<AGROW>
end
end

function checkLayer(L, name)
if ~isfield(L, name)
    error('sitetwin:view3d:layer', 'No layer named "%s". Layers available: %s.', name, strjoin(string(fieldnames(L))', ', '));
end
end

function len = niceLength(target)
e = 10 ^ floor(log10(target));
m = target / e;
if m >= 5, len = 5 * e; elseif m >= 2, len = 2 * e; else, len = e; end
end
