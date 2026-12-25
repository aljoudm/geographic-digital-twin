function [rgb, info] = enhanceContrast(rgb, limits)
%ENHANCECONTRAST  Optional "strong" display contrast for a picture. Changes the picture only, never a number.
%   [rgb2, info] = sitetwin.internal.enhanceContrast(rgb)             limits from the picture itself
%   [rgb2, info] = sitetwin.internal.enhanceContrast(rgb, [lo hi])    fixed limits (so that two pictures get the same stretch)
%   rgb: uint8, h x w x 3. Steps (nothing is invented: no added detail, no texture, no upscaling):
%     Y  = 0.2126 R + 0.7152 G + 0.0722 B of the picture (values 0..1)
%     lo, hi = 1st and 99th percentile of Y over the picture, or the limits given
%     Y2 = 0.06 + 0.86 * clip((Y - lo) / (hi - lo), 0, 1)
%     R, G, B are multiplied by Y2 / Y (the colour ratios are kept) and limited to 0..1.
%   info: limits, clippedChannelPct (share of pixels where a channel had to be limited to 1), saturatedLumaPct (share of pixels with Y
%   outside lo..hi), degenerate (true if hi <= lo, for example one single colour: the picture is then returned unchanged).
arguments
    rgb (:,:,3) uint8
    limits (1,:) double = []
end
x = double(rgb) / 255;
Y = 0.2126 * x(:,:,1) + 0.7152 * x(:,:,2) + 0.0722 * x(:,:,3);
if isempty(limits)
    s = sort(Y(:));  n = numel(s);
    lo = s(max(1, ceil(0.01 * n)));  hi = s(max(1, ceil(0.99 * n)));
else
    if numel(limits) ~= 2 || ~all(isfinite(limits)) || limits(2) <= limits(1) || limits(1) < 0 || limits(2) > 1
        error('sitetwin:enhanceContrast:contrastLimits', 'ContrastLimits must be [lo hi] with 0 <= lo < hi <= 1 (luminance of the picture, 0..1).');
    end
    lo = limits(1);  hi = limits(2);
end
info = struct('limits', [lo hi], 'clippedChannelPct', 0, 'saturatedLumaPct', 0, 'degenerate', false);
if ~(hi > lo + 1e-6)
    info.degenerate = true;  info.limits = [lo hi];
    return
end
Y2 = 0.06 + 0.86 * min(max((Y - lo) / (hi - lo), 0), 1);
r = Y2 ./ max(Y, eps);
y0 = Y <= eps;                                         % pure black pixel: no colour ratio exists, it becomes neutral grey
y = x .* r;
y(repmat(y0, 1, 1, 3)) = repmat(Y2(y0), 3, 1);
info.clippedChannelPct = 100 * mean(any(y > 1, 3), 'all');
info.saturatedLumaPct = 100 * mean(Y < lo | Y > hi, 'all');
rgb = uint8(round(255 * min(max(y, 0), 1)));
end
