function img = applyContrast(img, limits)
%APPLYCONTRAST  "strong" display contrast for an imagery struct: new picture, img.contrast, and the credit line says so.
%   img = sitetwin.internal.applyContrast(img)            limits from the picture
%   img = sitetwin.internal.applyContrast(img, [lo hi])   fixed limits
%   Only img.rgb, img.contrast and the end of img.attribution change. See sitetwin.internal.enhanceContrast for the rule.
arguments
    img (1,1) struct
    limits (1,:) double = []
end
[img.rgb, ci] = sitetwin.internal.enhanceContrast(img.rgb, limits);
img.contrast = struct('mode', "strong", 'limits', ci.limits, 'clippedChannelPct', ci.clippedChannelPct, 'saturatedLumaPct', ci.saturatedLumaPct, 'degenerate', ci.degenerate);
if ~ci.degenerate && ~contains(string(img.attribution), "Contrast enhanced")
    img.attribution = string(img.attribution) + " Contrast enhanced for display.";
end
end
