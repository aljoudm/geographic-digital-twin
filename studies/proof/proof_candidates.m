%PROOF_CANDIDATES  Three candidate places for the option-2 proof (free 1 m 3DEP terrain + NAIP imagery): a natural mountain with trees, relief of at least 300 m, and
%   a 95th-percentile slope below 45 degrees. For each place: download (small box, outside the repository), measure slope and relief, one photo-style picture.
%   RULE: a candidate must not contain, or lie next to, a military, radar or security site (check the box on a map before downloading); we never use a real site of that kind.
%   SIZE: each box is 0.018 deg x 0.018 deg, about 2.0 km x 2.0 km (3DEP about 20 MB, NAIP about 42 MB per place); the slope and relief are measured on the whole terrain
%   cut from that box (about 2.0 km x 2.0 km at 1 m), not only on the 500 m circle around the centre.
%   A steep wall is stretched in any picture taken from above by 1/cos(slope): 1.4 at 45 deg, 3.9 at 75 deg, 11.5 at 85 deg; the candidates are chosen to stay away from that.
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));  addpath(fullfile(root, 'toolbox'));  addpath(here);
fig = fullfile(root, 'figures');  if ~isfolder(fig), mkdir(fig); end
if ~exist('proofDir', 'var'), proofDir = fullfile(tempdir, 'sitetwin_proof'); end
cacheDir = fullfile(tempdir, 'sitetwin_cache');
P = struct('tag', {'leconte', 'mansfield', 'kuwohi', 'mitchell'}, ...
    'name', {"Mount LeConte, Tennessee", "Mount Mansfield, Vermont", "Kuwohi (formerly Clingmans Dome), Tennessee/North Carolina", "Mount Mitchell, North Carolina"}, ...
    'c', {[35.6547 -83.4390], [44.5439 -72.8148], [35.5560 -83.4900], [35.7600 -82.2650]}, 'half', {0.0090, 0.0090, 0.0090, 0.0090});
if ~exist('only', 'var'), only = 1:numel(P); end
for k = only
    c = P(k).c;  h = P(k).half;  kx = cosd(c(1));  bb = [c(1) - h, c(2) - h / kx, c(1) + h, c(2) + h / kx];
    [demF, orthoF] = fetch_us_open_data(bb, proofDir, P(k).tag);
    s = sitetwin.build('Center', c, 'Radius', 500, 'RoadSearchM', 500, 'RoadClasses', "all", 'CacheDir', cacheDir, 'MarginDeg', 0.0035, 'Verbose', false, ...
        'TerrainOptions', {'TerrainFile', demF, 'TerrainAttribution', "Terrain: USGS 3D Elevation Program (3DEP), 1 m lidar DEM (public domain)."});
    s = sitetwin.addImagery(s, File=orthoF, Attribution="Imagery: USDA National Agriculture Imagery Program (NAIP), via the USGS National Map (public domain).", Licence="public domain (US Government work)", Verbose=false);
    sitetwin.save(s, fullfile(fig, "candidate_" + P(k).tag + "_site.mat"));
    t = s.terrain;  Z = t.Z;  [gx, gy] = gradient(Z, t.spacing_deg(2) * 111195 * kx, t.spacing_deg(1) * 111195);  sl = atand(hypot(gx, gy));      % central differences, as in sitetwin.layers
    fprintf('%s: terrain %dx%d at %.2f m, relief %.0f m (%.0f..%.0f), slope p50 %.1f p95 %.1f p99 %.1f max %.1f deg, share >45 deg %.1f %%, imagery %s %.2f m/px (%s)\n', ...
        P(k).name, size(Z, 1), size(Z, 2), t.spacing_deg(1) * 111195, max(Z(:)) - min(Z(:)), min(Z(:)), max(Z(:)), prctile(sl(:), 50), prctile(sl(:), 95), prctile(sl(:), 99), max(sl(:)), 100 * mean(sl(:) > 45), s.imagery.provider, s.imagery.mPerPixel, 'see credit');
    f = sitetwin.view3d(s, Style="photo", Visible=false, Size=[1280 960], View=[-30 24]);  exportgraphics(f, fullfile(fig, "candidate_" + P(k).tag + ".png"), Resolution=150);  close(f);
end
