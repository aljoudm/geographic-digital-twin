function rows = check_contrast()
%TEST_CONTRAST  Option Contrast="strong": display step only; "natural" unchanged; order, colour ratios, fixed limits, one colour, own file.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
rng_state = rng;  c0 = onCleanup(@() rng(rng_state));  rng(7);       %#ok<NASGU> test data only; the previous stream is restored
% a flat-looking picture: dark and bright parts in a narrow range, coloured (sand and rock)
n = 120;  base = 0.35 + 0.25 * rand(n, n);  tint = cat(3, 1.00 * ones(n), 0.88 * ones(n), 0.72 * ones(n));
A = uint8(round(255 * min(base .* tint, 1)));
[B, ci] = sitetwin.internal.enhanceContrast(A);
Ya = lum(A);  Yb = lum(B);
rows(end+1) = mkrow('contrast: output range grows', 'spread (p99 - p1) larger than before', sprintf('%.3f -> %.3f', diff(prc(Ya, [1 99])), diff(prc(Yb, [1 99]))), diff(prc(Yb, [1 99])) > 1.5 * diff(prc(Ya, [1 99])));
% order of brightness kept (use pixels where no channel was limited and rounding is small)
ok = true;  [~, ia] = sort(Ya(:));  d = diff(Yb(ia));  frac = mean(d >= -2/255);
rows(end+1) = mkrow('contrast: order of brightness kept', '>= 99.5 % of neighbours in order (within 2 levels)', sprintf('%.2f %%', 100 * frac), frac >= 0.995 && ok);
% grey ramp: exactly monotone
G = uint8(repmat(round(linspace(20, 235, 200)), 40, 1, 3));  G = reshape(G, 40, 200, 3);
G2 = sitetwin.internal.enhanceContrast(G);  gr = double(G2(1, :, 1));
rows(end+1) = mkrow('contrast: grey ramp stays non-decreasing', 'no decrease along the ramp', sprintf('min step %d', min(diff(gr))), all(diff(gr) >= 0));
% colour ratios kept where nothing is clipped and the colour is not tiny
xa = double(A) / 255;  xb = double(B) / 255;  m = ci.clippedChannelPct;  ra = xa(:,:,1) ./ xa(:,:,3);  rb = xb(:,:,1) ./ xb(:,:,3);
keep = all(xb < 0.98, 3) & all(xa > 0.1, 3) & all(xb > 0.1, 3);
rows(end+1) = mkrow('contrast: colour ratio R/B kept (no clipping)', 'max change below 3 %', sprintf('%.2f %% on %d pixels', 100 * max(abs(rb(keep) ./ ra(keep) - 1)), nnz(keep)), max(abs(rb(keep) ./ ra(keep) - 1)) < 0.03 && nnz(keep) > 1000);
% fixed limits: two different pictures, same mapping for the same input value
A2 = uint8(min(double(A) * 0.8 + 10, 255));
lim = [0.30 0.70];
Zc = uint8([120 100 80]);  A(1,1,:) = Zc;  A2(1,1,:) = Zc;                                  % the same colour in two different pictures
[C1, i1] = sitetwin.internal.enhanceContrast(A, lim);  [C2, i2] = sitetwin.internal.enhanceContrast(A2, lim);
Z1 = C1(1,1,:);  Z2 = C2(1,1,:);
rows(end+1) = mkrow('contrast: fixed limits stored and the same mapping', 'limits [0.30 0.70] in both; same colour -> same output', sprintf('%s | %s, equal %d', mat2str(i1.limits), mat2str(i2.limits), isequal(Z1, Z2)), isequal(i1.limits, lim) && isequal(i2.limits, lim) && isequal(Z1, Z2));
rows(end+1) = errRow('contrast: wrong limits are refused', 'sitetwin:enhanceContrast:contrastLimits', @() sitetwin.internal.enhanceContrast(A, [0.8 0.2]));
% one single colour: no error, picture unchanged, flagged
S = uint8(repmat(reshape([200 150 90], 1, 1, 3), 30, 30));
try, [S2, si] = sitetwin.internal.enhanceContrast(S); got = sprintf('unchanged %d, degenerate %d', isequal(S, S2), si.degenerate); ok1 = isequal(S, S2) && si.degenerate; catch e, got = e.message; ok1 = false; end
rows(end+1) = mkrow('contrast: one single colour does not fail', 'no error, picture unchanged', got, ok1);
Bk = zeros(20, 20, 3, 'uint8');  Bk(1:5, :, :) = 255;
try, B2 = sitetwin.internal.enhanceContrast(Bk); got = sprintf('range %d..%d', min(B2(:)), max(B2(:))); ok2 = true; catch e, got = e.message; ok2 = false; end
rows(end+1) = mkrow('contrast: pure black and pure white pixels', 'no error', got, ok2);
% through sitetwin.imagery with the user's own file (geographic 1 m image) and through addImagery
tmp = tempname;  mkdir(tmp);  cl = onCleanup(@() rmdir(tmp, 's'));
c0lat = 10;  c0lon = 10;  ky = 111195;  kx = ky * cosd(c0lat);  dl = 40 / ky;  nr = 400;  nc = 400;  dn = dl * ky / kx;  latN = c0lat + 200 * dl;  lonW = c0lon - 200 * dn;
R = georefcells([latN - nr * dl, latN], [lonW, lonW + nc * dn], [nr nc], 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
P = uint8(round(255 * min(0.35 + 0.25 * rand(nr, nc), 1) .* reshape([1 0.88 0.72], 1, 1, 3)));  f = fullfile(tmp, 'flat.tif');  geotiffwrite(f, P, R);
b = sitetwin.boundary(Center=[c0lat c0lon], Radius=300);
reg = struct('lat', [b.bbox(1) - 0.001; b.bbox(3) + 0.001], 'lon', [b.bbox(2) - 0.001 b.bbox(4) + 0.001], 'aoi', b.bbox);
imN = sitetwin.imagery(reg, File=f, Attribution="Imagery: test", Verbose=false);
imD = sitetwin.imagery(reg, File=f, Attribution="Imagery: test", Verbose=false, Contrast="natural");
imS = sitetwin.imagery(reg, File=f, Attribution="Imagery: test", Verbose=false, Contrast="strong");
rows(end+1) = mkrow('contrast: "natural" is the present picture, pixel by pixel', 'identical picture, same fields', sprintf('equal %d, fields equal %d', isequal(imN.rgb, imD.rgb), isequal(fieldnames(imN), fieldnames(imD))), isequal(imN.rgb, imD.rgb) && isequal(fieldnames(imN), fieldnames(imD)) && isempty(imN.contrast));
rows(end+1) = mkrow('contrast: "strong" with an own file', 'contrast stored; credit says so; same size', sprintf('%s, %s, limits %s, limited %.2f %%', imS.contrast.mode, strrep(extractAfter(imS.attribution, "Imagery: test "), newline, ' '), mat2str(imS.contrast.limits, 3), imS.contrast.clippedChannelPct), imS.contrast.mode == "strong" && contains(imS.attribution, "Contrast enhanced") && isequal(size(imS.rgb), size(imN.rgb)) && ~isequal(imS.rgb, imN.rgb));
imF = sitetwin.imagery(reg, File=f, Attribution="Imagery: test", Verbose=false, Contrast="strong", ContrastLimits=[0.3 0.7]);
rows(end+1) = mkrow('contrast: ContrastLimits stored', '[0.3 0.7]', mat2str(imF.contrast.limits), isequal(imF.contrast.limits, [0.3 0.7]));
rows(end+1) = errRow('contrast: limits without "strong" are refused', 'sitetwin:imagery:contrastLimits', @() sitetwin.imagery(reg, File=f, Attribution="x", Verbose=false, ContrastLimits=[0.3 0.7]));
% a site: addImagery only changes the picture, no number
site = mkSynthSite();
terr0 = site.terrain;  lay0 = site.layers;
s1 = sitetwin.addImagery(site, File=f, Attribution="Imagery: test", Verbose=false);
s2 = sitetwin.addImagery(site, File=f, Attribution="Imagery: test", Verbose=false, Contrast="strong");
rows(end+1) = mkrow('contrast: addImagery changes only the picture', 'terrain and layers identical; picture differs; credit line says so', sprintf('terrain %d, layers %d, picture differs %d', isequal(s2.terrain, terr0), isequal(s2.layers, lay0), ~isequal(s1.imagery.rgb, s2.imagery.rgb)), ...
    isequal(s2.terrain, terr0) && isequal(s2.layers, lay0) && ~isequal(s1.imagery.rgb, s2.imagery.rgb) && any(contains(string(s2.attribution), "Contrast enhanced")) && ~any(contains(string(s1.attribution), "Contrast enhanced")));
% view3d and export take the picture from site.imagery
try
    fig = sitetwin.view3d(s2, Visible=false);  close(fig);  okv = true;  gv = 'view3d ran';
catch e
    okv = false;  gv = e.message;
end
rows(end+1) = mkrow('contrast: view3d works with the enhanced picture', 'no error', gv, okv);
end

function y = lum(A), x = double(A) / 255;  y = 0.2126 * x(:,:,1) + 0.7152 * x(:,:,2) + 0.0722 * x(:,:,3); end
function p = prc(Y, q), s = sort(Y(:));  p = s(max(1, ceil(q / 100 * numel(s)))); end
function r = errRow(name, id, fn)
try, fn(); got = 'no error'; catch e, got = e.identifier; end
r = mkrow(name, id, got, string(got) == string(id));
end
