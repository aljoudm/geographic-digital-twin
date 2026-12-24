function f = view3d(site, opts)
%VIEW3D  3D view of a site: terrain surface coloured by a layer, boundary, roads, scale bar, north arrow.
%   f = sitetwin.view3d(site)                                   terrain coloured by elevation
%   f = sitetwin.view3d(site, ColorBy="slope_deg")              any layer in site.layers
%   f = sitetwin.view3d(site, BoundaryColorBy="slope_deg")      boundary coloured by a layer
%   exportgraphics(f, "site.png", Resolution=200)
%
%   Options: ColorBy, BoundaryColorBy ("" = plain black line), VerticalExaggeration (default 1),
%   ShowRoads (true), Colormap ("parula"), CLim ([] = automatic), Title, View ([azimuth elevation]),
%   Window (half-width in metres of a zoom square around the middle of the boundary, default Inf = whole grid),
%   Visible (true). The vertical exaggeration is written on the figure.
%   View: the camera is on the side given by azimuth: 0 = south, 90 = east, 180 = north, -90 = west.
%   Axes are metres east and north of the middle of the grid. The attribution of the data sources
%   is printed on the figure.
arguments
    site (1,1) struct
    opts.ColorBy (1,1) string = "elevation_m"
    opts.BoundaryColorBy (1,1) string = ""
    opts.VerticalExaggeration (1,1) double {mustBePositive} = 1
    opts.ShowRoads (1,1) logical = true
    opts.Colormap (1,1) string = "parula"
    opts.CLim (1,:) double = []
    opts.Title (1,1) string = ""
    opts.View (1,2) double = [-30 40]
    opts.Window (1,1) double {mustBePositive} = Inf       % half-width [m] of a zoom window around the boundary middle
    opts.Visible (1,1) logical = true
end
t = site.terrain;  L = site.layers;
checkLayer(L, opts.ColorBy);
if opts.BoundaryColorBy ~= "", checkLayer(L, opts.BoundaryColorBy); end

ky = 111195;
lat0 = mean(t.lat([1 end]));  lon0 = mean(t.lon([1 end]));  kx = ky * cosd(lat0);
X = (t.lon(:)' - lon0) * kx;  Y = (t.lat(:) - lat0) * ky;
Zs = double(t.Z);
C = double(L.(opts.ColorBy).values);
relief = max(Zs(:)) - min(Zs(:));  lift = max(0.01 * relief, 3);

if opts.Visible, vis = 'on'; else, vis = 'off'; end
f = figure('Visible', vis, 'Color', 'w', 'Position', [100 100 1100 800]);
ax = axes(f);  hold(ax, 'on');
surface(ax, X, Y, Zs, C, 'EdgeColor', 'none', 'FaceColor', 'interp', 'FaceLighting', 'gouraud', ...
    'AmbientStrength', 0.55, 'DiffuseStrength', 0.6, 'SpecularStrength', 0);
colormap(ax, opts.Colormap);
if ~isempty(opts.CLim), clim(ax, opts.CLim); end
cb = colorbar(ax);
cb.Label.String = sprintf('%s [%s]', L.(opts.ColorBy).name, L.(opts.ColorBy).unit);
cb.Label.Interpreter = 'none';

% roads (only the parts inside the grid)
if opts.ShowRoads && isfield(site, 'roads') && ~isempty(site.roads.ways)
    rx = [];  ry = [];  rlat = [];  rlon = [];
    for k = 1:numel(site.roads.ways)
        w = site.roads.ways(k);
        rlat = [rlat; w.lat; NaN]; %#ok<AGROW>
        rlon = [rlon; w.lon; NaN]; %#ok<AGROW>
    end
    rz = sitetwin.internal.sampleGrid(t, L.elevation_m.values, rlat, rlon) + lift;
    rx = (rlon - lon0) * kx;  ry = (rlat - lat0) * ky;
    plot3(ax, rx, ry, rz, '-', 'Color', [0.9 0.15 0.15], 'LineWidth', 2);
end

% boundary
bl = site.boundary.ring;
bz = sitetwin.internal.sampleGrid(t, L.elevation_m.values, bl(:,1), bl(:,2)) + lift;
bx = (bl(:,2) - lon0) * kx;  by = (bl(:,1) - lat0) * ky;
if opts.BoundaryColorBy == ""
    plot3(ax, bx, by, bz, 'k-', 'LineWidth', 2);
else
    % coloured line: sample the route points (dense) so the colour changes smoothly
    rt = site.route;
    cz = sitetwin.internal.sampleGrid(t, L.elevation_m.values, rt.lat, rt.lon) + lift;
    cv = sitetwin.internal.sampleGrid(t, L.(opts.BoundaryColorBy).values, rt.lat, rt.lon);
    px = (rt.lon - lon0) * kx;  py = (rt.lat - lat0) * ky;
    if opts.BoundaryColorBy == opts.ColorBy
        cd = [cv; NaN];                                   % same colours and colour bar as the terrain
    else                                                  % own colours (turbo) and own limits, stated on the figure
        lo = min(cv);  hi = max(cv);
        idx = 1 + floor(255 * (cv - lo) / max(hi - lo, eps));
        cm = turbo(256);
        cd = reshape([cm(idx, :); NaN NaN NaN], [], 1, 3);
        text(ax, 0.02, 0.97, sprintf('boundary colour (turbo): %s [%s], blue = %.4g, red = %.4g', L.(opts.BoundaryColorBy).name, ...
            L.(opts.BoundaryColorBy).unit, lo, hi), 'Units', 'normalized', 'Interpreter', 'none', 'FontSize', 8, 'BackgroundColor', 'w');
    end
    patch(ax, 'XData', [px; NaN], 'YData', [py; NaN], 'ZData', [cz; NaN], 'CData', cd, ...
        'FaceColor', 'none', 'EdgeColor', 'interp', 'LineWidth', 3);
end

axis(ax, 'tight');
if isfinite(opts.Window)             % zoom: a square of side 2*Window metres around the middle of the boundary
    cx = (mean(site.boundary.ring(:,2)) - lon0) * kx;  cy = (mean(site.boundary.ring(:,1)) - lat0) * ky;
    xlim(ax, cx + opts.Window * [-1 1]);  ylim(ax, cy + opts.Window * [-1 1]);
    inWin = abs(X - cx) <= opts.Window & abs(Y - cy) <= opts.Window;
    zs = Zs(inWin);  zlim(ax, [min(zs) max(zs)] + 0.02 * (max(zs) - min(zs)) * [-1 1]);
end
daspect(ax, [1 1 1 / opts.VerticalExaggeration]);
view(ax, opts.View);
light(ax, 'Position', [-1 -1 1], 'Style', 'infinite');
grid(ax, 'on');  box(ax, 'on');
xlabel(ax, 'east [m]');  ylabel(ax, 'north [m]');  zlabel(ax, 'height [m]');

% scale bar (a round length, about a fifth of the width) and north arrow on the ground at the south edge
yl0 = ylim(ax);  zl0 = zlim(ax);
ylim(ax, [yl0(1) - 0.12 * diff(yl0), yl0(2)]);                   % free strip south of the terrain for the scale bar and north arrow
zlim(ax, [zl0(1) - 0.05 * diff(zl0), zl0(2)]);
xl = xlim(ax);  yl = ylim(ax);  zb = zl0(1) - 0.05 * diff(zl0);  % on the floor of the axes box
len = niceLength(0.2 * diff(xl));
x1 = xl(1) + 0.05 * diff(xl);  y1 = yl(1) + 0.03 * diff(yl);
plot3(ax, [x1 x1 + len], [y1 y1], [zb zb] + lift, 'k-', 'LineWidth', 4);
if len >= 1000, lab = sprintf('%g km', len / 1000); else, lab = sprintf('%g m', len); end
text(ax, x1, y1, zb + 3 * lift, lab, 'FontWeight', 'bold', 'BackgroundColor', 'w', 'Margin', 1);
% north arrow: it and its "N" must stay inside the free strip south of the terrain (the strip is 12 % of the
% terrain depth, about 10.7 % of the axis), otherwise the label ends up under the terrain surface
xa = xl(2) - 0.06 * diff(xl);  ya = yl(1) + 0.012 * diff(yl);  la = 0.04 * diff(yl);
plot3(ax, [xa xa], [ya ya + la], [zb zb] + lift, 'k-', 'LineWidth', 3);
plot3(ax, xa + [-0.35 0 0.35] * la, ya + la + [-0.4 0 -0.4] * la, repmat(zb + lift, 1, 3), 'k-', 'LineWidth', 3);
text(ax, xa, ya + 1.15 * la, zb + lift, 'N', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
    'FontWeight', 'bold', 'FontSize', 14, 'BackgroundColor', 'w', 'Margin', 1, 'Clipping', 'off');
if opts.VerticalExaggeration == 1
    exTxt = 'vertical exaggeration: none (x1)';
else
    exTxt = sprintf('vertical exaggeration: x%g', opts.VerticalExaggeration);
end
annotation(f, 'textbox', [0.01 0.935 0.4 0.05], 'String', exTxt, 'EdgeColor', 'none', 'FontSize', 10, 'FontWeight', 'bold', 'Interpreter', 'none', 'VerticalAlignment', 'top');

if opts.Title ~= "", title(ax, opts.Title, 'Interpreter', 'none'); end
annotation(f, 'textbox', [0.01 0.005 0.98 0.07], 'String', cellstr(site.attribution), 'EdgeColor', 'none', 'FontSize', 8, 'Interpreter', 'none', 'VerticalAlignment', 'bottom');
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
