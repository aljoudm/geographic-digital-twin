function rows = online_sentinel2()
%ONLINE_SENTINEL2  Needs the internet (not part of run_tests). Reads one Sentinel-2 window with sitetwin.internal.sentinel2 and checks
%   the geolocation and orientation of the result against the independent EOX Sentinel-2 cloudless mosaic: the gradient images of both
%   are cross-correlated over shifts of -5..5 pixels (10 m each); the best shift must be 0 +- 1 pixel and mirrored copies must correlate far less.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
cache = fullfile(tempdir, 'sitetwin_cache');
bb = [24.9026 45.9483 24.9781 46.0317];            % the Tuwaiq example box
s = sitetwin.internal.sentinel2(bb, CacheDir=cache);
R = double(s.DN) * s.scale + s.offset;
[h, w, ~] = size(s.DN);
rows(end+1) = mkrow('s2: pixel size', '10 m +- 0.5 m both ways', sprintf('%.2f m north-south, %.2f m east-west', (bb(3) - bb(1)) * 111195 / h, (bb(4) - bb(2)) * 111195 * cosd(mean(bb([1 3]))) / w), ...
    abs((bb(3) - bb(1)) * 111195 / h - 10) < 0.5 && abs((bb(4) - bb(2)) * 111195 * cosd(mean(bb([1 3]))) / w - 10) < 0.5);
rows(end+1) = mkrow('s2: reflectance plausible for desert', 'red 0.1 .. 0.6, red > blue (median)', sprintf('red median %.3f, blue median %.3f', median(R(:,:,1), 'all'), median(R(:,:,3), 'all')), ...
    median(R(:,:,1), 'all') > 0.1 && median(R(:,:,1), 'all') < 0.6 && median(R(:,:,1), 'all') > median(R(:,:,3), 'all'));
rows(end+1) = mkrow('s2: scene is clean and recent', 'window cloud <= 0.5 %, no more than 365 days old', sprintf('%s, %.2f %%', s.scene.date, s.scene.cloud_window), s.scene.cloud_window <= 0.5 && days(datetime('now') - datetime(s.scene.date)) <= 365);
eox = sitetwin.imagery(bb, Provider="eox", CacheDir=cache, Verbose=false);
E = imresize(double(rgb2gray(eox.rgb)), [h w]);
S2 = double(rgb2gray(uint8(255 * min(1, R / 0.5))));
g = @(I) imgradient(imgaussfilt(I, 1));
GE = g(E);  GS = g(S2);
best = [NaN NaN];  bv = -Inf;  c0 = NaN;
for dy = -5:5
    for dx = -5:5
        A = GS(8:end-7, 8:end-7);  B = GE(8+dy:end-7+dy, 8+dx:end-7+dx);
        c = corr2(A, B);
        if dx == 0 && dy == 0, c0 = c; end
        if c > bv, bv = c;  best = [dx dy]; end
    end
end
rows(end+1) = mkrow('s2: geolocation against EOX (gradient cross-correlation)', 'best shift 0 +- 1 pixel in x and y', sprintf('best shift (%d, %d) px, r = %.3f; at (0,0) r = %.3f', best, bv, c0), all(abs(best) <= 1));
cF = corr2(GS(8:end-7, 8:end-7), flipud(GE(8:end-7, 8:end-7)));  cM = corr2(GS(8:end-7, 8:end-7), fliplr(GE(8:end-7, 8:end-7)));
rows(end+1) = mkrow('s2: orientation (north-up, west-left)', 'mirrored copies correlate much less than the true one', sprintf('true %.3f, flipped N-S %.3f, flipped E-W %.3f', c0, cF, cM), c0 > 3 * max(cF, cM));
for k = 1:numel(rows), fprintf('%s | %s | req: %s | act: %s\n', ternary(rows(k).pass, 'PASS', 'FAIL'), rows(k).name, rows(k).required, rows(k).actual); end
end
function s = ternary(c, a, b), if c, s = a; else, s = b; end, end
