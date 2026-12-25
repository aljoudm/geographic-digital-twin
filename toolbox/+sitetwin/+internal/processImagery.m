function [rgb, info] = processImagery(R, opts)
%PROCESSIMAGERY  The one documented processing chain for Sentinel-2 reflectance, the same for every site.
%   [rgb, info] = sitetwin.internal.processImagery(R)     R: h x w x 3 reflectance (R, G, B bands, about 0..0.6); rgb: uint8 sRGB.
%   Steps (nothing is invented: no resampling, no upscaling, no painted texture). Step 0: every band is limited from below to a reflectance of 0.004
%   (the noise level), so that a dark pixel never has a band at exactly zero.
%     1. Colour balance. The three bands keep their measured ratios (one common gain for all three; no per-band gain, no
%        saturation change), so sand stays sand-coloured and rock stays rock-coloured. The common gain puts the 99.5th
%        percentile of the luminance (Rec. 709 weights) at 0.95 of the sRGB range.
%     2. Tone curve. The sRGB-coded luminance L goes through a contrast-limited curve: the cumulative histogram of L, with every
%        bin clipped at ClipFactor (2.5) times the mean bin height, so the gain of the curve can never exceed 2.5; the result is
%        blended 60/40 with L itself (so the gain is at most 0.4 + 0.6*2.5 = 1.9 and at least 0.4) and then limited to the range
%        [Floor 0.08, Ceil 0.96]. Dark rock is lifted and bright sand is held back, both keep their detail.
%     3. Colour follows the luminance (ratio R/G/B kept). A channel that would pass Ceil is pulled back towards the luminance.
%     4. Sharpening. Unsharp mask (Gaussian sigma 1 pixel, amount 0.5) on the luminance, then the result is clamped to the
%        smallest and largest luminance of the 5 x 5 neighbourhood of the unsharpened image, so there is no overshoot and no halo.
%   info lists the numbers used (gain, percentiles, share of clipped and near-black pixels, steps).
arguments
    R (:,:,3) single
    opts.ClipFactor (1,1) double = 2.5
    opts.Blend (1,1) double = 0.6
    opts.Floor (1,1) double = 0.08
    opts.Ceil (1,1) double = 0.96
    opts.Sigma (1,1) double = 1
    opts.Amount (1,1) double = 0.5
    opts.Sharpen (1,1) logical = true
    opts.BandFloor (1,1) double = 0.004
end
R = max(R, opts.BandFloor);                          % dark pixels: atmospheric correction can leave 0 or negative values in one band (blue first); below the sensor noise (0.4 %) no band is trusted
w = reshape(single([0.2126 0.7152 0.0722]), 1, 1, 3);
Y = sum(R .* w, 3);
y995 = sitetwin.internal.percentile(Y(:), 99.5);
g = 0.95^2.2 / max(y995, eps('single'));              % p99.5 -> 0.95 after sRGB coding (approximately; the curve refines it)
Y1 = Y * g;
L = srgbEnc(min(Y1, 1));
% contrast-limited cumulative histogram
nb = 256;
edges = linspace(0, 1, nb + 1);
cnt = histcounts(L(:), edges);
lim = opts.ClipFactor * numel(L) / nb;
ex = sum(max(cnt - lim, 0));
cnt = min(cnt, lim) + ex / nb;
cdf = cumsum(cnt) / sum(cnt);
xc = (edges(1:end-1) + edges(2:end)) / 2;
f = interp1([0 xc 1], [0 cdf 1], L, 'linear');
L2 = (1 - opts.Blend) * L + opts.Blend * f;
L2 = opts.Floor + (opts.Ceil - opts.Floor) * L2;
% colour follows the luminance: scale the linear colour so that its luminance becomes L2
Ytarget = srgbDec(L2);
ratio = Ytarget ./ max(Y1, 1e-6);
ratio(Y1 <= 1e-6) = 1;
C = R * g .* ratio;
z3 = repmat(Y1 <= 1e-6, 1, 1, 3);  Cg = repmat(Ytarget, 1, 1, 3);  C(z3) = Cg(z3);     % pure black pixels become neutral grey
Ct = srgbEnc(min(C, 4));
% pull channels above Ceil back towards the luminance (keeps the luminance)
mx = max(Ct, [], 3);
Lc = srgbEnc(min(sum(C .* w, 3), 1));
k = ones(size(mx), 'single');
over = mx > opts.Ceil;
den = max(mx - Lc, 1e-6);
k(over) = max(0, (opts.Ceil - Lc(over)) ./ den(over));
Ct = Lc + (Ct - Lc) .* k;
Ct = min(max(Ct, 0), 1);
if opts.Sharpen
    Lw = sum(srgbDec(Ct) .* w, 3);  Le = srgbEnc(Lw);
    bl = imgaussfilt(Le, opts.Sigma);
    sh = Le + opts.Amount * (Le - bl);
    lo = imerode(Le, ones(5));  hi = imdilate(Le, ones(5));
    sh = min(max(sh, lo), hi);
    d = sh - Le;
    Ct = min(max(Ct + d, 0), 1);
    Ct = min(Ct, max(opts.Ceil, 0));  Ct = max(Ct, 0);
end
rgb = uint8(round(255 * Ct));
if nargout > 1
    Yl = 0.2126 * double(rgb(:,:,1)) + 0.7152 * double(rgb(:,:,2)) + 0.0722 * double(rgb(:,:,3));
    info = struct('gain', double(g), 'p995_luminance', double(y995), 'ClipFactor', opts.ClipFactor, 'Blend', opts.Blend, ...
        'Floor', opts.Floor, 'Ceil', opts.Ceil, 'Sigma', opts.Sigma, 'Amount', opts.Amount, ...
        'clipped_pct', 100 * mean(any(rgb >= 254, 3), 'all'), 'near_black_pct', 100 * mean(Yl <= 12, 'all'), ...
        'steps', "1 common gain (band ratios kept); 2 contrast-limited tone curve (gain <= 1.9), range 0.08..0.96; 3 colour follows luminance; 4 unsharp mask sigma 1 px amount 0.5 clamped to the 5 x 5 local min/max (no halo)");
end
end

function e = srgbEnc(x)
e = 1.055 * max(x, 0) .^ (1/2.4) - 0.055;
e(x <= 0.0031308) = 12.92 * x(x <= 0.0031308);
end

function x = srgbDec(e)
x = ((e + 0.055) / 1.055) .^ 2.4;
x(e <= 0.04045) = e(e <= 0.04045) / 12.92;
end
