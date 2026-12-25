function site = demo()
%DEMO  An artificial site made by code: no internet, no key, no download. It is NOT a real place.
%
%   Syntax:
%   site = sitetwin.demo()
%
%   Description:
%   The terrain is a made-up surface (a valley with a ridge and two hills, heights 0 to about 190 m, 301 x 301 cells of about 15 m) at
%   latitude 0, longitude 0. The boundary is a circle of 1500 m radius, with two made-up roads. The site has the same fields as a site from
%   sitetwin.build, so every function of the toolbox accepts it. Use it to learn the toolbox before you build a real place, and in tests.
%   Everything in it is the same on every call and on every computer.
%
%   The attribution says that the data are artificial; it is printed on the figures.
%
%   Inputs:
%     (none)
%
%   Outputs:
%     site  structure with boundary, terrain, roads, layers, zones (empty), route, attribution, options.
%
%   Example:
%       site = sitetwin.demo();
%       f = sitetwin.view3d(site);
%       r = sitetwin.length3d(site);
%       fprintf("map %.1f m, over the ground %.1f m\n", r.map_length_m, r.length3d_m);
%
%   Limits:
%     Artificial: not a real place. 301 x 301 cells of about 15 m, heights 0 to about 190 m.
%
%   See also: sitetwin.build, sitetwin.view3d, sitetwin.viewer, sitetwin.length3d, sitetwin.viewshed, sitetwin.export.
lat = linspace(0.0405, -0.0405, 301)';  lon = linspace(-0.0405, 0.0405, 301);      % about 15 m cells
[LO, LA] = meshgrid(lon, lat);
x = LO / 0.01;  y = LA / 0.01;                                                         % hundredths of a degree
Z = 120 + 90 * exp(-((x - 1.4).^2 + (y - 0.6).^2) / 1.2) + 130 * exp(-((x + 1.6).^2 + (y + 1.5).^2) / 1.6) ...
    + 60 * exp(-(y - 0.3 * x).^2 / 0.5) .* (1 - 0.1 * x) - 40 * exp(-((x + 0.2).^2) / 2) + 8 * sin(2.3 * x) .* cos(1.7 * y);
Z = single(Z - min(Z(:)));
att = "Artificial terrain made by sitetwin.demo. It is not a real place.";
t = struct('Z', Z, 'lat', lat, 'lon', lon, 'attribution', att, 'bbox', [min(lat) min(lon) max(lat) max(lon)]);
b = sitetwin.boundary(Center=[0 0], Radius=1500);
s = linspace(0, 1, 80)';
ways = struct('id', {1; 2}, 'class', {"secondary"; "track"}, 'name', {"Demo road"; "Demo track"}, ...
    'lat', {-0.03 + 0.06 * s; 0.012 * ones(80, 1)}, 'lon', {0.006 * sin(5 * s); -0.03 + 0.06 * s});
rd = struct('ways', ways, 'bbox', t.bbox, 'classes', "major", 'available', true, 'attribution', "Artificial roads made by sitetwin.demo.");
L = sitetwin.layers(t, rd);
T = sitetwin.route(b, t, L);
site = struct('boundary', b, 'terrain', t, 'roads', rd, 'layers', L, 'zones', [], 'route', T, 'attribution', att);
site.options = struct('Source', "sitetwin.demo", 'Boundary', "circle, centre [0 0], radius 1500 m");
end
