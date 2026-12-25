function rows = check_boundary()
%TEST_BOUNDARY  Offline tests of sitetwin.boundary.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));
csv = fullfile(root, 'studies', 'sites', 'sudair.csv');

b = sitetwin.boundary(Boundary=csv);
rows(end+1) = mkrow('boundary: haversine length of the example polygon', '32.304 km +-0.5 %', sprintf('%.4f km (%+.3f %%)', b.length_km, 100*(b.length_km/32.304-1)), abs(b.length_km/32.304-1) <= 0.005);
rows(end+1) = mkrow('boundary: planar area of the example polygon', '29.08 km2 +-0.5 %', sprintf('%.4f km2 (%+.3f %%)', b.area_km2, 100*(b.area_km2/29.08-1)), abs(b.area_km2/29.08-1) <= 0.005);
rows(end+1) = mkrow('boundary: ring is closed', 'first row = last row', sprintf('%d', isequal(b.ring(1,:), b.ring(end,:))), isequal(b.ring(1,:), b.ring(end,:)));
rows(end+1) = mkrow('boundary: lat/lon not swapped (bbox)', 'lat in 25..26, lon in 45..46', sprintf('lat %.3f..%.3f lon %.3f..%.3f', b.bbox(1), b.bbox(3), b.bbox(2), b.bbox(4)), ...
    b.bbox(1) > 25 && b.bbox(3) < 26 && b.bbox(2) > 45 && b.bbox(4) < 46);

% same ring from header / no header / swapped header order / matrix
tmp = tempname;  mkdir(tmp);  cleaner = onCleanup(@() rmdir(tmp, 's'));
M = readmatrix(csv);
f1 = fullfile(tmp, 'noheader.csv');  writematrix(M, f1);
f2 = fullfile(tmp, 'lonlat.csv');    writetable(array2table(M(:, [2 1]), 'VariableNames', {'lon', 'lat'}), f2);
f3 = fullfile(tmp, 'Latitude.csv');  writetable(array2table(M, 'VariableNames', {'Latitude', 'Longitude'}), f3);
same = @(x) isequal(x.ring, b.ring);
rows(end+1) = mkrow('boundary: CSV without header', 'same ring as with header', sprintf('%d', same(sitetwin.boundary(Boundary=f1))), same(sitetwin.boundary(Boundary=f1)));
rows(end+1) = mkrow('boundary: header "lon,lat" (swapped order)', 'same ring (columns by name)', sprintf('%d', same(sitetwin.boundary(Boundary=f2))), same(sitetwin.boundary(Boundary=f2)));
rows(end+1) = mkrow('boundary: header "Latitude,Longitude"', 'same ring', sprintf('%d', same(sitetwin.boundary(Boundary=f3))), same(sitetwin.boundary(Boundary=f3)));
rows(end+1) = mkrow('boundary: Nx2 matrix input', 'same ring', sprintf('%d', same(sitetwin.boundary(Boundary=M))), same(sitetwin.boundary(Boundary=M)));

% an open ring is closed
sq = [10 20; 10 20.1; 10.1 20.1; 10.1 20];
bs = sitetwin.boundary(Boundary=sq);
rows(end+1) = mkrow('boundary: open ring gets closed', '5 rows, 4 vertices', sprintf('%d rows, %d vertices', size(bs.ring,1), bs.nVertices), size(bs.ring,1) == 5 && bs.nVertices == 4);

% centre + radius
c = sitetwin.boundary(Center=[47.30 11.40], Radius=3000);
dists = haversineFrom(c.ring, [47.30 11.40]);
rows(end+1) = mkrow('boundary: circle vertices at Radius from Center', '3000 m +-0.01 m', sprintf('%.4f..%.4f m', min(dists), max(dists)), all(abs(dists - 3000) < 0.01));
rows(end+1) = mkrow('boundary: circle perimeter (72 vertices)', '2*pi*r within 0.1 %', sprintf('%.4f vs %.4f km', c.length_km, 2*pi*3), abs(c.length_km / (2*pi*3) - 1) < 0.001);
rows(end+1) = mkrow('boundary: circle first vertex is north', 'lat > centre lat, same lon', sprintf('%.5f, %.5f', c.ring(1,1), c.ring(1,2)), c.ring(1,1) > 47.30 && abs(c.ring(1,2) - 11.40) < 1e-9);

% wrong inputs
rows(end+1) = expectError('boundary: swapped columns (lat > 90)', @() sitetwin.boundary(Boundary=[100 45; 100 46; 101 46]), 'sitetwin:boundary:badCoordinates');
rows(end+1) = expectError('boundary: only two points', @() sitetwin.boundary(Boundary=[10 20; 10 21]), 'sitetwin:boundary:degenerate');
rows(end+1) = expectError('boundary: points on one line', @() sitetwin.boundary(Boundary=[10 20; 10 20.1; 10 20.2]), 'sitetwin:boundary:degenerate');
rows(end+1) = expectError('boundary: NaN in ring', @() sitetwin.boundary(Boundary=[10 20; NaN 21; 11 21]), 'sitetwin:boundary:badCoordinates');
rows(end+1) = expectError('boundary: both Boundary and Center', @() sitetwin.boundary(Boundary=sq, Center=[1 2], Radius=10), 'sitetwin:boundary:input');
rows(end+1) = expectError('boundary: neither given', @() sitetwin.boundary(), 'sitetwin:boundary:input');
rows(end+1) = expectError('boundary: Center without Radius', @() sitetwin.boundary(Center=[10 20]), 'sitetwin:boundary:input');
rows(end+1) = expectError('boundary: missing file', @() sitetwin.boundary(Boundary=fullfile(tmp, 'nope.csv')), 'sitetwin:boundary:input');
fh = fullfile(tmp, 'badheader.csv');  fid = fopen(fh, 'w');  fprintf(fid, 'x,y\n1,2\n3,4\n5,6\n');  fclose(fid);
rows(end+1) = expectError('boundary: header without lat/lon names', @() sitetwin.boundary(Boundary=fh), 'sitetwin:boundary:input');
rows(end+1) = expectError('boundary: antimeridian crossing', @() sitetwin.boundary(Boundary=[10 170; 10 -170; 11 -170; 11 170]), 'sitetwin:boundary:badCoordinates');

% the global random stream is left alone
s0 = rng;  sitetwin.boundary(Boundary=csv);  s1 = rng;
rows(end+1) = mkrow('boundary: global random stream unchanged', 'identical state', sprintf('%d', isequal(s0, s1)), isequal(s0, s1));

% comparison with the original function
src = getenv('SITETWIN_SOURCES');
if isempty(src)
    rows(end+1) = mkrow('boundary: equals original ring_lengths', 'diff = 0', 'SITETWIN_SOURCES not set', false, true);
else
    oldPath = addpath(fullfile(src, 'sasg26', 'src', 'boundary'));  restore = onCleanup(@() path(oldPath));
    [Lh, Lp, A] = ring_lengths(readmatrix(csv));
    dd = [b.length_km - Lh, b.planar_length_km - Lp, b.area_km2 - A];
    rows(end+1) = mkrow('boundary: equals original ring_lengths', 'diff = 0 (all three)', sprintf('%.2g %.2g %.2g', dd), all(abs(dd) < 1e-9));
    clear restore
end
end

function d = haversineFrom(ring, p)
R = 6371008.8;
dlat = deg2rad(ring(:,1) - p(1));  dlon = deg2rad(ring(:,2) - p(2));
h = sin(dlat/2).^2 + cosd(p(1)) .* cosd(ring(:,1)) .* sin(dlon/2).^2;
d = 2 * R * asin(sqrt(h));
end

function r = expectError(name, fn, id)
try
    fn();
    r = mkrow(name, "error " + id, "no error", false);
catch err
    r = mkrow(name, "error " + id, err.identifier, strcmp(err.identifier, id));
end
end
