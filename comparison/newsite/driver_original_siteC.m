% Driver, ORIGINAL code, Notional Site C. Run with the edited copy as current folder.
addpath('config');  c = sasg_config();
if ~isfolder(c.dataDir), mkdir(c.dataDir); end
out = fetch_boundary_sudair();
ring = out.ring;
cfg = prepare_terrain_sudair();
D = load(cfg.demMat);  Z = double(D.Z);  lat = D.lat(:);  lon = D.lon(:)';
[nr, nc] = size(Z);
ky = 111195;  kx = ky * cosd(mean(lat([1 end])));
dLat = abs(lat(1) - lat(end)) / (nr - 1);  dLon = abs(lon(end) - lon(1)) / (nc - 1);
[gx, gy] = gradient(Z, dLon * kx, -dLat * ky);
slope = atand(hypot(gx, gy));
R = load(fullfile(c.dataDir, 'roads_osm.mat'));
bw = false(nr, nc);
for k = 1:numel(R.roads)
    la = R.roads(k).lat;  lo = R.roads(k).lon;
    s = [0; cumsum(hypot(diff(la) * ky, diff(lo) * kx))];
    if s(end) < 1, continue, end
    [su, iu] = unique(s);  sq = (0:20:s(end))';
    r = min(max(round((lat(1) - interp1(su, la(iu), sq)) / dLat) + 1, 1), nr);
    q = min(max(round((interp1(su, lo(iu), sq) - lon(1)) / dLon) + 1, 1), nc);
    bw(sub2ind([nr nc], r, q)) = true;
end
roadDist = bwdist(bw) * mean([dLon * kx, dLat * ky]);
[L, ~, A] = ring_lengths(ring);
seg = hypot(diff(ring(:,1)) * ky, diff(ring(:,2)) * kx);
s0 = [0; cumsum(seg)];  s = (0:20:s0(end))';
rl = interp1(s0, ring(:,1), s);  ro = interp1(s0, ring(:,2), s);
F = @(G) interp2(lon, flipud(lat), flipud(G), ro, rl, 'linear');
T = table(s, rl, ro, F(Z), F(slope), F(roadDist), 'VariableNames', {'s_m', 'lat', 'lon', 'elev_m', 'slope_deg', 'road_dist_m'});
writetable(T, 'route.csv');
res = struct('length_km', L, 'area_km2', A, 'Z', Z, 'lat', lat, 'lon', lon, 'slope', slope, 'roadDist', roadDist, 'nRoads', numel(R.roads), 'route', T);
save('res_original_siteC.mat', 'res');
