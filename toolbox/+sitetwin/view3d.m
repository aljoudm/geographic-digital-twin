function f = view3d(site, opts)
%VIEW3D  3D view of a site. Style "realistic" (default): satellite image or natural colours draped on the terrain with
%
%   Syntax:
%   hillshade, perspective camera, thin boundary and roads on the ground. Style "data": terrain coloured by a layer.
%   f = sitetwin.view3d(site)                                    realistic (imagery if site.imagery exists)
%   f = sitetwin.view3d(site, Theme="dark", VerticalExaggeration=2)
%   f = sitetwin.view3d(site, Style="data", ColorBy="slope_deg")
%   exportgraphics(f, "site.png", Resolution=200)
%
%   Description:
%   Options (both styles): VerticalExaggeration (1; written on the figure when not 1), ShowRoads (true), Colormap,
%   CLim, Title, View ([azimuth elevation]; the camera is on the side given by azimuth: 0 south, 90 east, 180 north,
%   -90 west), Window (half-width in metres of the area shown), Visible, BoundaryColorBy ("" = plain line).
%   Realistic only: Points ([lat lon] rows: marked with a post and a label, e.g. observer points), PointLabels (default P1, P2, ...),
%   Note (one more line of text printed under the notes), ShowStreams (true; drawn if site.streams exists, see sitetwin.addStreams: COMPUTED lines, the figure says so),
%   ShowBuildings (true; drawn if site.buildings exists, extruded footprints; buildings with an ASSUMED height are
%   in a warmer colour and counted on the figure), Landcover (false; true tints the image with the ESA WorldCover
%   classes of site.landcover and prints a legend), Theme ("light"|"dark"), Imagery ("auto" = site.imagery | "none" | an imagery struct),
%   ColorBy ("" = none; a layer name tints the terrain), SunAzimuth (300), SunAltitude (30), FieldOfView (22),
%   Distance (camera distance in metres, automatic by default), Size (figure size in pixels).
%   Style "photo" (a photograph look of the same data): the satellite or aerial picture is NOT shaded again (it already contains real shadows; only a very weak
%   relief shading, 7 %), no extra sharpening, a sky gradient, light blue haze growing with distance, a normal lens (33 degrees, about 40 mm), a low aerial viewpoint
%   (View default [-20 22]), vertical scale 1, no boundary line, roads, labels, north arrow or scale bar unless you ask for them (ShowRoads, ShowBoundary=true, Points).
%   The camera distance is chosen so that one image pixel is not stretched over more than 2 screen pixels (Distance overrides it); if you move closer the
%   figure says on screen that the data ends there. No detail is invented.
%   Style "data": ColorBy defaults to "elevation_m"; axes are metres east and north of the middle of the grid.
%   Rotate with the left mouse button, zoom with the wheel, move with the right button or the pan tool.
%   The attribution of the data (and of the imagery) is printed on the figure.
%
%   Inputs:
%     site  site structure.
%     Style  "realistic" (default), "photo" or "data".
%     Theme  "light" (default) or "dark".
%     Imagery  "auto" (default), or an imagery structure.
%     ColorBy  text: layer name for Style="data".
%     VerticalExaggeration  default 1 (written on the figure when not 1).
%     ShowRoads, ShowBoundary, ShowStreams, ShowBuildings, Landcover  true or false.
%     Points, PointLabels  your own points [lat lon] and their labels.
%     Note, Title  text printed on the figure.
%     View [azimuth elevation] degrees, Window metres, Distance metres, FieldOfView degrees: camera.
%     SunAzimuth, SunAltitude  degrees, default 300 and 30.
%     Size  [width height] pixels, default [1200 800].
%     Colormap, CLim, Haze, Visible: see the help text.
%
%   Outputs:
%     f  figure handle. Credits are printed on the figure.
%
%   Example:
%       f = sitetwin.view3d(site, Style="data", ColorBy="slope_deg");
%       exportgraphics(f, fullfile(tempdir, "site.png"), Resolution=100);
%
%   Limits:
%     30 m terrain: cliffs are smoothed. Pictures are stretched on steep walls. Assumed building heights are marked.
%
%   See also: sitetwin.viewer, sitetwin.addImagery, sitetwin.viewshed
arguments
    site (1,1) struct
    opts.Style (1,1) string {mustBeMember(opts.Style, ["realistic" "photo" "data"])} = "realistic"
    opts.Theme (1,1) string {mustBeMember(opts.Theme, ["light" "dark"])} = "light"
    opts.Imagery = "auto"
    opts.ColorBy (1,1) string = "<default>"
    opts.BoundaryColorBy (1,1) string = ""
    opts.VerticalExaggeration (1,1) double {mustBePositive} = 1
    opts.ShowRoads = []                          % default: true, false for Style="photo"
    opts.ShowBoundary = []                       % default: true, false for Style="photo"
    opts.ShowStreams (1,1) logical = true
    opts.ShowBuildings (1,1) logical = true
    opts.Landcover (1,1) logical = false
    opts.Haze (1,1) logical = true               % Style="photo" only: light distance haze
    opts.Points (:,2) double = zeros(0, 2)
    opts.PointLabels (1,:) string = string.empty
    opts.Note (1,1) string = ""
    opts.Colormap (1,1) string = "parula"
    opts.CLim (1,:) double = []
    opts.Title (1,1) string = ""
    opts.View (1,:) double = []
    opts.Window (1,1) double = NaN
    opts.SunAzimuth (1,1) double = 300
    opts.SunAltitude (1,1) double = 30
    opts.FieldOfView (1,1) double = NaN          % degrees (vertical); default 22, for Style="photo" 33 (a 40 mm lens on a 36 x 24 mm sensor)
    opts.Distance (1,1) double = NaN
    opts.Size (1,2) double = [1200 800]
    opts.Visible (1,1) logical = true
end
if opts.Style == "data"
    if opts.ColorBy == "<default>", opts.ColorBy = "elevation_m"; end
    if isempty(opts.View), opts.View = [-30 40]; end
    if isnan(opts.Window), opts.Window = Inf; end
    opts.ShowRoads = ~isequal(opts.ShowRoads, false);
    d = rmfield(opts, {'Style', 'ShowBoundary', 'Haze', 'Theme', 'Imagery', 'SunAzimuth', 'SunAltitude', 'FieldOfView', 'Distance', 'Size', 'ShowStreams', 'ShowBuildings', 'Landcover', 'Points', 'PointLabels', 'Note'});
    try, f = sitetwin.internal.dataView(site, d); catch err, sitetwin.internal.asPublicError(err, 'view3d', {'dataView' 'realisticView' 'baseTexture'}); end
else
    if opts.ColorBy == "<default>", opts.ColorBy = ""; end
    ph = opts.Style == "photo";
    if isempty(opts.View), if ph, opts.View = [-20 22]; else, opts.View = [-20 32]; end, end
    if isempty(opts.ShowRoads), opts.ShowRoads = ~ph; end
    if isempty(opts.ShowBoundary), opts.ShowBoundary = ~ph; end
    if isnan(opts.FieldOfView), if ph, opts.FieldOfView = 33; else, opts.FieldOfView = 22; end, end
    if isnumeric(opts.Imagery) && isempty(opts.Imagery), opts.Imagery = "none"; end
    o2 = rmfield(opts, 'Style');  o2.Photo = ph;  o2.ShowRoads = logical(o2.ShowRoads);  o2.ShowBoundary = logical(o2.ShowBoundary);
    try, f = sitetwin.internal.realisticView(site, o2); catch err, sitetwin.internal.asPublicError(err, 'view3d', {'dataView' 'realisticView' 'baseTexture'}); end
end
end
