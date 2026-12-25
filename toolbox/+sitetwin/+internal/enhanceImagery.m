function base = enhanceImagery(base)
%ENHANCEIMAGERY  Brightness stretch for pale scenes. base: double RGB in [0 1]; returns the same size.
%   Over bright desert the open mosaic is pale and yellow: the brightness is stretched (1 % to 99 %) and the colour
%   is toned down (55 % saturation), so that the relief shading shows.
g = mean(base, 3);
if mean(g(:)) < 0.45, return, end            % already dark enough (for example high resolution imagery): unchanged
lo = sitetwin.internal.percentile(g(:), 1);  hi = sitetwin.internal.percentile(g(:), 99);
g2 = min(max((g - lo) / max(hi - lo, eps), 0), 1) .^ 1.2;
sat = 0.55;
base = min(max((g2 ./ max(g, 1e-3)) .* (g + sat * (base - g)), 0), 1);
end
