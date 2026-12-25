function rows = check_s2_offset()
%TEST_S2_OFFSET  Sentinel-2 offset decision (already applied or not) and its effect on colour: rock, sand and vegetation keep their band ratios.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
rng(3, 'twister');
% reflectance (R G B) of three ground types
rock = [0.10 0.075 0.05];  sand = [0.45 0.36 0.25];  veg = [0.04 0.075 0.03];  shadow = [0.012 0.010 0.008];
n = 90;  ref = zeros(n, n, 3);
ref(:, 1:30, :) = repmat(reshape(sand, 1, 1, 3), n, 30);  ref(:, 31:60, :) = repmat(reshape(rock, 1, 1, 3), n, 30);  ref(1:60, 61:90, :) = repmat(reshape(veg, 1, 1, 3), 60, 30);
ref(61:90, 61:90, :) = repmat(reshape(shadow, 1, 1, 3), 30, 30);
ref = ref .* (1 + 0.03 * randn(n, n, 1));
% (a) the offset is already applied: DN = 10000 * reflectance (the way the Earth Search files are)
DNa = uint16(max(1, round(ref * 1e4)));
d = sitetwin.internal.s2Offset(DNa, 1, -0.1);
rows(end+1) = mkrow('s2 offset: applied values, flag says applied', 'offset 0, no disagreement', sprintf('offset %g, p0.1 DN %.0f, disagree %d', d.offset, d.p01_dn, d.disagree), d.offset == 0 && ~d.disagree);
Rf = double(DNa) * 1e-4 + d.offset;
rows(end+1) = mkrow('s2 offset: reflectance recovered', 'within 1 % of the truth on average', sprintf('%.2f %%', 100 * mean(abs(Rf - ref), 'all') / mean(ref, 'all')), mean(abs(Rf - ref), 'all') / mean(ref, 'all') < 0.01);
% band ratios of the three patches survive (before any stretch)
okr = true;  txt = '';
P = {sand, 1:30, 1:90; rock, 31:60, 1:90; veg, 61:90, 1:60};
for i = 1:3
    m = squeeze(mean(Rf(P{i,3}, P{i,2}, :), [1 2]))';  rr = m ./ P{i,1};  rr = rr / rr(1);
    okr = okr && all(abs(rr - 1) < 0.03);  txt = [txt sprintf('%s ', mat2str(round(m ./ m(1), 2)))]; %#ok<AGROW>
end
rows(end+1) = mkrow('s2 offset: sand, rock and vegetation keep their band ratios', 'within 3 %', strtrim(txt), okr);
% (b) after the whole chain: no zero blue or green while red is above zero
[rgb, ~] = sitetwin.internal.processImagery(single(Rf));
zb = mean(rgb(:,:,3) == 0 & rgb(:,:,1) > 0, 'all');  zg = mean(rgb(:,:,2) == 0 & rgb(:,:,1) > 0, 'all');
rows(end+1) = mkrow('s2 offset: processed picture has no zero blue or green where red is above zero', '< 1 % of the pixels', sprintf('blue %.3f %%, green %.3f %%', 100 * zb, 100 * zg), zb < 0.01 && zg < 0.01);
rr = double(squeeze(mean(rgb(1:60, 31:60, :), [1 2])))';  rs = double(squeeze(mean(rgb(:, 1:30, :), [1 2])))';  rv = double(squeeze(mean(rgb(1:60, 61:90, :), [1 2])))';
rows(end+1) = mkrow('s2 offset: colours make sense (sand lighter than rock, rock reddish not red, plants greener than rock)', 'sand > rock; rock R/B < 2.5; vegetation G/R > rock G/R', sprintf('sand %s, rock %s, veg %s', mat2str(round(rs)), mat2str(round(rr)), mat2str(round(rv))), ...
    mean(rs) > mean(rr) && rr(1) / rr(3) < 2.5 && rv(2) / rv(1) > rr(2) / rr(1));
% what the old double subtraction did to the same data (shows the test would have caught it)
Rbad = double(DNa) * 1e-4 - 0.1;
rows(end+1) = mkrow('s2 offset: the old double subtraction would give many zero/negative blue pixels', '> 30 % of the pixels have blue <= 0', sprintf('%.0f %%', 100 * mean(Rbad(:,:,3) <= 0, 'all')), mean(Rbad(:,:,3) <= 0, 'all') > 0.3);
% (c) offset NOT applied: DN = 10000 * reflectance + 1000
DNn = uint16(round(ref * 1e4 + 1000));
d2 = sitetwin.internal.s2Offset(DNn, 0, -0.1);
rows(end+1) = mkrow('s2 offset: not-applied values, flag says not applied', 'offset -0.1', sprintf('offset %g, p0.1 DN %.0f', d2.offset, d2.p01_dn), d2.offset == -0.1 && ~d2.disagree);
Rn = double(DNn) * 1e-4 + d2.offset;
rows(end+1) = mkrow('s2 offset: reflectance recovered when the offset really is missing', 'within 1 %', sprintf('%.2f %%', 100 * mean(abs(Rn - ref), 'all') / mean(ref, 'all')), mean(abs(Rn - ref), 'all') / mean(ref, 'all') < 0.01);
% (d) flag and pixels disagree: pixels win, decision records it
d3 = sitetwin.internal.s2Offset(DNn, 1, -0.1);
rows(end+1) = mkrow('s2 offset: flag says applied but pixels say not', 'pixels win (offset -0.1), disagree = true', sprintf('offset %g, disagree %d', d3.offset, d3.disagree), d3.offset == -0.1 && d3.disagree && contains(d3.reason, 'Using the pixels'));
d4 = sitetwin.internal.s2Offset(DNa, 0, -0.1);
rows(end+1) = mkrow('s2 offset: flag says not applied but pixels say applied', 'pixels win (offset 0), disagree = true', sprintf('offset %g, disagree %d', d4.offset, d4.disagree), d4.offset == 0 && d4.disagree);
d5 = sitetwin.internal.s2Offset(DNa, NaN, -0.1);
rows(end+1) = mkrow('s2 offset: no flag at all', 'pixels decide, reason stored', char(d5.reason), d5.offset == 0 && strlength(d5.reason) > 20);
end
