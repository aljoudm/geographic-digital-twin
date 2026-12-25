%MAKE_OUTLINES  Three drawn fence outlines for "Notional Site C" (a fictional facility on real terrain).
%   The vertex lists below are in km east (x) and north (y) of the centre point, drawn by hand on the slope map of
%   the terrain and checked here: no self-crossing, slope along the fence, stretches along a wadi. Each outline is
%   written to outline_<k>.csv (columns lat, lon, 4 decimals = about 10 m). Row 1 is the main gate, in the middle of
%   the side nearest to the road; the rows after it are the corners, clockwise. Not a real facility; the outlines
%   copy nothing. Needs the terrain and road downloads of the site (cached after the first run).
%   Terrain: Copernicus DEM GLO-30. Roads: OpenStreetMap contributors, ODbL.
C = [21.373 43.554];
outDir = fileparts(mfilename('fullpath'));
O = {[-2.0 -0.9; 0.3 -1.0; 0.9 -0.9; 1.22 -0.5; 1.36 0.1; 1.22 0.7; 0.9 1.15; 0.05 1.05; 0.0 2.0; -2.0 1.65]
     [-2.3 1.15; -0.5 1.25; 0.6 1.5; 1.15 1.85; 1.6 2.05; 1.65 2.6; 1.4 3.05; 0.6 3.0; -0.1 3.05; -0.3 3.2; -1.4 3.3; -2.3 3.3]
     [-1.7 -1.7; 0.7 -2.0; 1.9 -1.65; 1.9 -0.8; 0.95 -0.95; 0.2 -0.95; -0.5 -0.8; -1.2 -0.85; -1.75 -1.0]};
args = {};  if exist('cacheDir', 'var'), args = {'CacheDir', cacheDir}; end
wide = sitetwin.build('Center', C, 'Radius', 6500, 'RoadClasses', "all", 'Verbose', false, args{:});
ky = 111195;  kx = ky * cosd(C(1));
road = [];  for w = wide.roads.ways(:)', road = [road; (w.lon(:) - C(2)) * kx / 1000, (w.lat(:) - C(1)) * ky / 1000]; end %#ok<AGROW>
for k = 1:numel(O)
    V = O{k};  if polyarea(V(:,1), V(:,2)) > 0 && sum(V(:,1).*V([2:end 1],2) - V([2:end 1],1).*V(:,2)) > 0, V = flipud(V); end   % clockwise
    P = [V; V(1,:)];  m = (P(1:end-1,:) + P(2:end,:)) / 2;
    dm = arrayfun(@(i) min(hypot(road(:,1) - m(i,1), road(:,2) - m(i,2))), 1:size(m,1));
    [~, i] = min(dm);                                  % side whose middle is nearest to a road point
    R = [m(i,:); V(i+1:end,:); V(1:i,:)];              % gate first, then the corners clockwise
    T = table(round(C(1) + R(:,2) * 1000 / ky, 4), round(C(2) + R(:,1) * 1000 / kx, 4), 'VariableNames', {'lat', 'lon'});
    writetable(T, fullfile(outDir, sprintf('outline_%d.csv', k)));
    fprintf('outline %d: gate on side %d, nearest road point %.0f m from the gate\n', k, i, dm(i) * 1000);
end
