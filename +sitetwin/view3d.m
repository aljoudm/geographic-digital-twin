function f = view3d(site, opts)
%VIEW3D  3D view of a site. Style "realistic" (default): satellite image or natural colours draped on the terrain with
%   hillshade, perspective camera, thin boundary and roads on the ground. Style "data": terrain coloured by a layer.
%   f = sitetwin.view3d(site)                                    realistic (imagery if site.imagery exists)
%   f = sitetwin.view3d(site, Theme="dark", VerticalExaggeration=2)
%   f = sitetwin.view3d(site, Style="data", ColorBy="slope_deg")
%   exportgraphics(f, "site.png", Resolution=200)
%
%   Options (both styles): VerticalExaggeration (1; written on the figure when not 1), ShowRoads (true), Colormap,
%   CLim, Title, View ([azimuth elevation]; the camera is on the side given by azimuth: 0 south, 90 east, 180 north,
%   -90 west), Window (half-width in metres of the area shown), Visible, BoundaryColorBy ("" = plain line).
%   Realistic only: Points ([lat lon] rows: marked with a post and a label, e.g. observer points), PointLabels (default P1, P2, ...),
%   Note (one more line of text printed under the notes), ShowStreams (true; drawn if site.streams exists, see sitetwin.streams: COMPUTED lines, the figure says so),
%   ShowBuildings (true; drawn if site.buildings exists, extruded footprints; buildings with an ASSUMED height are
%   in a warmer colour and counted on the figure), Landcover (false; true tints the image with the ESA WorldCover
%   classes of site.landcover and prints a legend), Theme ("light"|"dark"), Imagery ("auto" = site.imagery | "none" | an imagery struct),
%   ColorBy ("" = none; a layer name tints the terrain), SunAzimuth (300), SunAltitude (30), FieldOfView (22),
%   Distance (camera distance in metres, automatic by default), Size (figure size in pixels).
%   Style "data": ColorBy defaults to "elevation_m"; axes are metres east and north of the middle of the grid.
%   Rotate with the left mouse button, zoom with the wheel, move with the right button or the pan tool.
%   The attribution of the data (and of the imagery) is printed on the figure.
arguments
    site (1,1) struct
    opts.Style (1,1) string {mustBeMember(opts.Style, ["realistic" "data"])} = "realistic"
    opts.Theme (1,1) string {mustBeMember(opts.Theme, ["light" "dark"])} = "light"
    opts.Imagery = "auto"
    opts.ColorBy (1,1) string = "<default>"
    opts.BoundaryColorBy (1,1) string = ""
    opts.VerticalExaggeration (1,1) double {mustBePositive} = 1
    opts.ShowRoads (1,1) logical = true
    opts.ShowStreams (1,1) logical = true
    opts.ShowBuildings (1,1) logical = true
    opts.Landcover (1,1) logical = false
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
    opts.FieldOfView (1,1) double = 22
    opts.Distance (1,1) double = NaN
    opts.Size (1,2) double = [1200 800]
    opts.Visible (1,1) logical = true
end
if opts.Style == "data"
    if opts.ColorBy == "<default>", opts.ColorBy = "elevation_m"; end
    if isempty(opts.View), opts.View = [-30 40]; end
    if isnan(opts.Window), opts.Window = Inf; end
    d = rmfield(opts, {'Style', 'Theme', 'Imagery', 'SunAzimuth', 'SunAltitude', 'FieldOfView', 'Distance', 'Size', 'ShowStreams', 'ShowBuildings', 'Landcover', 'Points', 'PointLabels', 'Note'});
    f = sitetwin.internal.dataView(site, d);
else
    if opts.ColorBy == "<default>", opts.ColorBy = ""; end
    if isempty(opts.View), opts.View = [-20 32]; end
    if isnumeric(opts.Imagery) && isempty(opts.Imagery), opts.Imagery = "none"; end
    f = sitetwin.internal.realisticView(site, rmfield(opts, 'Style'));
end
end
