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
if o.Photo && isnan(o.Window), W = min([max(abs(Xall)) max(abs(Yall))]);  end    % photo: use ALL the terrain, the camera decides what is in the picture
ri = find(abs(Yall) <= W);  ci = find(abs(Xall) <= W);
if numel(ri) < 3 || numel(ci) < 3
    error('sitetwin:realisticView:window', 'The window (%g m) leaves fewer than 3 terrain rows or columns.', W);
end
ph = o.Photo;
stride = max(1, ceil(sqrt(numel(ri) * numel(ci) / (ph * 2.5e6 + ~ph * 8e5))));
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
[img, kind] = sitetwin.internal.baseTexture(t, imagery, ri, ci, 4096);
base = double(img) / 255;
processed = kind == "imagery" && isfield(imagery, 'processed') && imagery.processed;      % Sentinel-2 chain: already toned, never stretched again
if kind == "imagery" && ~processed           % pale scenes: one common contrast stretch (1 % to 99 % of brightness), colours keep their balance
    base = sitetwin.internal.enhanceImagery(base);
end
[h, w, ~] = size(base);
lcLegend = [];
if o.Landcover
    if ~isfield(site, 'landcover') || isempty(site.landcover)
        error('sitetwin:realisticView:landcover', 'Landcover=true needs site.landcover (run site = sitetwin.addLandcover(site) first).');
    end
    [lcRGB, lcLegend] = sitetwin.internal.landcoverImage(site.landcover, lat(ri), lon(ci), h, w);
    base = 0.40 * base + 0.60 * lcRGB;
end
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
sunAz = o.SunAzimuth;  sunAlt = o.SunAltitude;
if processed && isfield(imagery, 'scene') && ~isempty(imagery.scene) && isfinite(imagery.scene.sun_elevation) && sunAz == 300 && sunAlt == 30
    sunAz = imagery.scene.sun_azimuth;  sunAlt = imagery.scene.sun_elevation;      % light from where the picture was lit
end
hs = sitetwin.internal.hillshade(Z, dxm, dym, sunAz, sunAlt);
hs = imresize(hs, [h w], 'bilinear');
if ph, k = 0.93 + 0.07 * hs;                     % photo: the picture already has real shadows; only a very weak relief shading
elseif processed, k = 0.60 + 0.40 * hs;            % flat ground keeps the image colour (factor 1.0)
elseif kind == "imagery", k = 0.62 + 0.48 * hs; else, k = 0.40 + 0.72 * hs; end
tex = min(max(base .* k, 0), 1);

% ---- camera distance (computed early: the haze depends on it)
fov = o.FieldOfView;  A = o.Size(1) / (0.95 * o.Size(2));  d = o.Distance;
if isnan(d), d = 1.15 * W / (tand(fov / 2) * A);  if o.Photo, d = 0.5 * d; end, end     % photo: close enough that the ground fills the lower part of the picture
texelM = 0;  dSharp = 0;
if kind == "imagery"
    texelM = max(abs(diff(imagery.bbox([1 3]))) * ky / size(imagery.rgb, 1), abs(diff(imagery.bbox([2 4]))) * kx / size(imagery.rgb, 2));
    dSharp = texelM * (0.95 * o.Size(2)) / (4 * tand(fov / 2));       % one image pixel covers at most 2 screen pixels from this distance on
end
if ph && isnan(o.Distance) && kind == "imagery", d = max(d, dSharp); end
az = o.View(1);  el = o.View(2);
tgt0 = [0 0 median(Z(:))];
if ph && o.Haze
    cam = tgt0 + d * [sind(az) * cosd(el), -cosd(az) * cosd(el), sind(el)];
    Xi = repmat(linspace(X(1, 1), X(1, end), w), h, 1);  Yi = repmat(linspace(Y(1, 1), Y(end, 1), h)', 1, w);  Zi = imresize(Z, [h w], 'bilinear');
    dist = sqrt((Xi - cam(1)).^2 + (Yi - cam(2)).^2 + (Zi - cam(3)).^2);
    hz = 0.60 * (1 - exp(-dist / (7 * d)));                              % light haze: 8 % at the target distance, about 20 % at three times that
    ed = min(min(Xi - min(Xi(:)), max(Xi(:)) - Xi), min(Yi - min(Yi(:)), max(Yi(:)) - Yi));     % distance to the nearest terrain edge
    hz = max(hz, 0.85 * max(0, 1 - ed / (0.06 * (max(Xi(:)) - min(Xi(:))))) .^ 2);             % the last 6 % fade into the haze: no hard cut edge against the sky
    hazeC = reshape([0.78 0.84 0.92], 1, 1, 3);
    tex = tex .* (1 - hz) + hazeC .* hz;
end
tex = uint8(255 * min(max(tex, 0), 1));
if o.Visible, vis = 'on'; else, vis = 'off'; end
att = cellstr(site.attribution(:));
if kind == "imagery" && isfield(imagery, 'attribution'), att = unique([att; cellstr(imagery.attribution)], 'stable'); end
if ~o.Landcover, att = att(~startsWith(att, 'Land cover:')); end           % credit only what is shown
if isfield(site, 'buildings') && isstruct(site.buildings) && ~o.ShowBuildings, att = att(~startsWith(att, 'Buildings:')); end
if isfield(site, 'buildings') && isstruct(site.buildings) && o.ShowBuildings && site.buildings.count > 0 && ~any(contains(att, 'Buildings:'))
    att = [att; cellstr(site.buildings.attribution)];
end
% credits: wrapped lines in a strip at the bottom of the picture (not on the terrain); the scale bar sits in the same strip
chPerLine = max(40, floor(0.66 * o.Size(1) / 3.6));  attW = {};
for q = 1:numel(att), wq = wrapText(att{q}, chPerLine);  attW = [attW; wq(:)]; end %#ok<AGROW>
fb = min(0.30, (numel(attW) * 8.5 + 8) / o.Size(2) + 0.012);                                    % height of the strip as a fraction of the picture
f = figure('Visible', vis, 'Color', bg, 'Position', [100 100 o.Size], 'InvertHardcopy', 'off', 'Name', 'sitetwin view', 'NumberTitle', 'off');
if ph
    sk = axes(f, 'Position', [0 0 1 1], 'HitTest', 'off', 'PickableParts', 'none');
    g = linspace(0, 1, 256)' .^ 0.8;  top = [0.30 0.52 0.83];  hor = [0.80 0.87 0.95];       % row 1 (top of the picture) = zenith, last row = horizon colour
    image(sk, [0.5 1.5], [1 256], reshape(top .* (1 - g) + hor .* g, [256 1 3]));  set(sk, 'XLim', [0.5 1.5], 'YLim', [0.5 256.5]);  axis(sk, 'off');
    ax = axes(f, 'Position', [0 fb 1 1 - fb], 'Color', 'none');  hold(ax, 'on');
else
    ax = axes(f, 'Position', [0 fb 1 1 - fb], 'Color', bg);  hold(ax, 'on');
end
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
notes = strings(0, 1);
if o.ShowStreams && isfield(site, 'streams') && isstruct(site.streams) && ~isempty(site.streams.lines)
    sx = [];  sy = [];
    for q = 1:numel(site.streams.lines)
        ln = site.streams.lines(q);
        xq = (ln.lon(:) - lon0) * kx;  yq = (ln.lat(:) - lat0) * ky;
        out = abs(xq) > W | abs(yq) > W;  xq(out) = NaN;  yq(out) = NaN;
        sx = [sx; xq; NaN]; sy = [sy; yq; NaN]; %#ok<AGROW>
    end
    szz = Fz(sy, sx) + 0.5 * lift;
    plot3(ax, sx, sy, szz - 0.2 * lift, '-', 'Color', halo, 'LineWidth', 2.2);
    plot3(ax, sx, sy, szz, '-', 'Color', [0.25 0.62 1], 'LineWidth', 1.0);
    notes(end+1, 1) = site.streams.note;
end
if o.ShowBuildings && isfield(site, 'buildings') && isstruct(site.buildings) && site.buildings.count > 0
    [bvv, bff, bcc] = buildingMesh(site.buildings.footprints, lat0, lon0, kx, ky, W, Fz, VE, o.SunAzimuth);
    if ~isempty(bff)
        patch(ax, 'Vertices', bvv, 'Faces', bff, 'FaceVertexCData', bcc, 'FaceColor', 'flat', 'EdgeColor', 'none', 'FaceLighting', 'none');
    end
    notes(end+1, 1) = site.buildings.note + " Warm colour = ASSUMED height.";
elseif o.ShowBuildings && isfield(site, 'buildings') && isstruct(site.buildings) && site.buildings.available
    notes(end+1, 1) = site.buildings.note;
end
if o.Note ~= "", notes(end+1, 1) = o.Note; end
if ~isempty(lcLegend) && isfield(site.landcover, 'note'), notes(end+1, 1) = site.landcover.note; end
if ~o.ShowBoundary
    % no boundary line (photo style)
elseif o.BoundaryColorBy == ""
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

if ~isempty(o.Points)
    qx = (o.Points(:, 2) - lon0) * kx;  qy = (o.Points(:, 1) - lat0) * ky;
    keepP = abs(qx) <= W & abs(qy) <= W;
    lab = o.PointLabels;  if isempty(lab), lab = "P" + (1:size(o.Points, 1)); end
    qz = Fz(qy, qx);  top = qz + 0.07 * W;
    for q = find(keepP)'
        plot3(ax, [qx(q) qx(q)], [qy(q) qy(q)], [qz(q) top(q)], '-', 'Color', [1 0.1 0.1], 'LineWidth', 2.2);
        plot3(ax, qx(q), qy(q), top(q), 'o', 'MarkerFaceColor', [1 0.1 0.1], 'MarkerEdgeColor', [1 1 1], 'MarkerSize', 9);
        text(ax, qx(q), qy(q), top(q) + 0.02 * W, char(lab(min(q, numel(lab)))), 'Color', tc, 'FontWeight', 'bold', 'FontSize', 11, ...
            'BackgroundColor', bg, 'Margin', 1, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Interpreter', 'none');
    end
end

% ---- camera: perspective, aimed at the middle of the boundary
inC = inpolygon(X, Y, bxr, byr);
if any(inC(:)), zc = median(Z(inC)); else, zc = median(Z(:)); end
tgt = [0 0 zc];
set(ax, 'XLim', [-W W], 'YLim', [-W W], 'ZLim', [min(Z(:)) max(max(Z(:)), zc + 0.2 * W)], 'Projection', 'perspective', 'CameraUpVector', [0 0 1], 'Clipping', 'off');
daspect(ax, [1 1 1]);  axis(ax, 'off');
set(ax, 'CameraTarget', tgt, 'CameraPosition', tgt + d * [sind(az) * cosd(el), -cosd(az) * cosd(el), sind(el)], 'CameraViewAngle', fov);

% ---- overlay (north arrow, scale bar, texts) in figure coordinates; redrawn when the camera moves
ov = axes(f, 'Position', [0 0 1 1], 'Visible', 'off', 'XLim', [0 1], 'YLim', [0 1], 'HitTest', 'off', 'PickableParts', 'none');
hold(ov, 'on');
patch(ov, [0 1 1 0], [0 0 fb fb], bg, 'EdgeColor', 'none');
txt = text(ov, 0.006, 0.006, attW, 'FontSize', 6, 'Margin', 1.5, 'Color', tc, 'Interpreter', 'none', 'VerticalAlignment', 'bottom', 'HorizontalAlignment', 'left');
if VE ~= 1
    text(ov, 0.012, 0.96, sprintf('vertical exaggeration: x%g', VE), 'FontSize', 10, 'FontWeight', 'bold', 'Color', tc, 'VerticalAlignment', 'top');
end
if o.Title ~= ""
    text(ov, 0.5, 0.96, char(o.Title), 'FontSize', 12, 'FontWeight', 'bold', 'Color', tc, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'Interpreter', 'none');
end
yy = 0.90;
for q = 1:numel(notes)
    wl = wrapText(char(notes(q)), 120);
    text(ov, 0.012, yy, wl, 'FontSize', 8, 'Color', tc, 'VerticalAlignment', 'top', 'Interpreter', 'none', 'BackgroundColor', bg, 'Margin', 1);
    yy = yy - 0.016 * numel(wl) - 0.014;
end
for q = 1:numel(lcLegend)
    patch(ov, [0.012 0.026 0.026 0.012], yy - [0 0 0.02 0.02], lcLegend(q).rgb, 'EdgeColor', tc, 'LineWidth', 0.5);
    text(ov, 0.031, yy - 0.01, char(lcLegend(q).label), 'FontSize', 8, 'Color', tc, 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    yy = yy - 0.026;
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
        if ph
            if dSharp > 0 && dd < 0.98 * dSharp
                state.bar = text(ov, 0.5, 0.93, sprintf('Closer than the data allows: one image pixel (%.2g m) now covers more than 2 screen pixels. The data ends here; no detail is invented.', texelM), 'FontSize', 10, 'FontWeight', 'bold', 'Color', [0.1 0.1 0.1], 'BackgroundColor', [1 1 1 0.85], 'Margin', 3, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'Interpreter', 'none');
            else, state.bar = gobjects(0); end
            return
        end
        b = atan2d(vv(1), vv(2));                               % compass bearing the camera looks towards
        elv = asind(-vv(3) / dd);
        fpx = f.Position(3:4);  apx = [fpx(1), (1 - fb) * fpx(2)];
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
        bw = Lm * fracPerM;  x0 = 0.74;  y0 = 0.40 * fb;                 % in the strip at the bottom right
        b1 = plot(ov, [x0 x0 + bw], [y0 y0], '-', 'Color', tc, 'LineWidth', 4);
        b2 = plot(ov, [x0 x0 + bw], [y0 y0], '-', 'Color', bg, 'LineWidth', 1.6);
        if Lm >= 1000, lab = sprintf('%g km', Lm / 1000); else, lab = sprintf('%g m', Lm); end
        b3 = text(ov, x0 + bw / 2, y0 + 0.012, [lab ' (at the site)'], 'FontSize', 8, 'FontWeight', 'bold', 'Color', tc, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
        state.bar = [b1 b2 b3];
    end
end

function [V, F, C] = buildingMesh(fp, lat0, lon0, kx, ky, W, Fz, VE, sunAz)
% extruded footprints as flat-shaded triangles; the roof is a fan from the centroid (right for the usual convex or L shapes)
sun = [sind(sunAz) cosd(sunAz)];
Vc = {};  Fc = {};  Cc = {};  nv = 0;
cTag = [0.93 0.93 0.90];  cAss = [0.88 0.76 0.58];
for q = 1:numel(fp)
    x = (fp(q).lon(:) - lon0) * kx;  y = (fp(q).lat(:) - lat0) * ky;
    if abs(mean(x)) > W || abs(mean(y)) > W, continue, end
    n = numel(x);
    g = Fz(y, x);  g(isnan(g)) = min(g(~isnan(g)));
    if all(isnan(g)), continue, end
    top = max(g) + fp(q).height_m * VE;
    if fp(q).height_source == "tag", c0 = cTag; else, c0 = cAss; end
    ar = sum(x .* circshift(y, -1) - circshift(x, -1) .* y) / 2;      % > 0 counter-clockwise
    sgn = sign(ar);  if sgn == 0, sgn = 1; end
    v = zeros(2 * n + 1, 3);
    v(1:n, :) = [x y g];  v(n+1:2*n, :) = [x y top * ones(n, 1)];  v(2*n+1, :) = [mean(x) mean(y) top];
    f = zeros(3 * n, 3);  col = zeros(3 * n, 3);
    for k = 1:n
        k2 = mod(k, n) + 1;
        f(2*k-1, :) = [k k2 n+k2];  f(2*k, :) = [k n+k2 n+k];          % wall k -> k2 (two triangles)
        e = [x(k2) - x(k), y(k2) - y(k)];  e = e / max(norm(e), eps);
        nrm = sgn * [e(2) -e(1)];                                           % outward normal
        lam = max(0, nrm * sun');
        col(2*k-1:2*k, :) = repmat(c0 * (0.55 + 0.45 * lam), 2, 1);
        f(2*n+k, :) = [n+k n+k2 2*n+1];  col(2*n+k, :) = c0;                % roof
    end
    Vc{end+1} = v; Fc{end+1} = f + nv; Cc{end+1} = col; nv = nv + size(v, 1); %#ok<AGROW>
end
if isempty(Vc), V = zeros(0, 3);  F = zeros(0, 3);  C = zeros(0, 3);  return, end
V = vertcat(Vc{:});  F = vertcat(Fc{:});  C = vertcat(Cc{:});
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
    error('sitetwin:realisticView:layer', 'No layer named "%s". Layers available: %s.', name, strjoin(string(fieldnames(L))', ', '));
end
end

function len = niceLength(target)
e = 10 ^ floor(log10(target));
m = target / e;
if m >= 5, len = 5 * e; elseif m >= 2, len = 2 * e; else, len = e; end
end

function L = wrapText(t, n)
% break a long line at spaces into lines of at most n characters (a cell array of lines)
w = strsplit(t, ' ');  L = {};  cur = '';
for i = 1:numel(w)
    if isempty(cur), cur = w{i};
    elseif numel(cur) + 1 + numel(w{i}) <= n, cur = [cur ' ' w{i}]; %#ok<AGROW>
    else, L{end+1} = cur;  cur = w{i}; end %#ok<AGROW>
end
L{end+1} = cur;
end
