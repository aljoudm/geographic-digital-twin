function out = viewerBenchmark(site, varargin)
%VIEWERBENCHMARK  Writes the viewer page so that it orbits for 4 s and reports its frame rate (for the developers; not a user option).
%   out = sitetwin.internal.viewerBenchmark(site, Name=Value, ...)    the same options as sitetwin.viewer
setappdata(0, 'sitetwinViewerBenchmark', true);
c = onCleanup(@() rmappdata(0, 'sitetwinViewerBenchmark'));
out = sitetwin.viewer(site, varargin{:});
end
