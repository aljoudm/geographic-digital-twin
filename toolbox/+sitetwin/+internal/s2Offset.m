function dec = s2Offset(DN, flag, listed)
%S2OFFSET  Is the Sentinel-2 offset (-0.1, from processing baseline 04.00) already applied to the stored values?
%   The catalogue lists the offset in raster:bands and says in earthsearch:boa_offset_applied whether it is already inside the numbers (the flag is
%   sometimes wrong, Element84/earth-search issue 71). So the pixels decide too: where the offset is NOT applied, the darkest pixels sit near 1000
%   (reflectance 0 + 0.1); where it is applied they go far below 1000. Rule: p0.1 of the non-zero values in the three bands below 900 = applied.
%   If flag and pixels disagree the pixels win and a warning is given. Offset used: 0 when applied, the listed offset when not.
v = double(DN(DN > 0));  if isempty(v), v = 0; end
v = v(1:max(1, floor(numel(v) / 2e6)):end);  p = sitetwin.internal.percentile(v, 0.1);
byPix = p < 900;  dec = struct('applied', byPix, 'flag', flag, 'p01_dn', p, 'disagree', false, 'source', "pixels");
if ~isnan(flag) && logical(flag) ~= byPix
    dec.disagree = true;
    dec.reason = sprintf('The catalogue flag earthsearch:boa_offset_applied is %d but the darkest 0.1 %% of pixels are at DN %.0f, which means the offset is %sapplied. Using the pixels.', flag, p, ternary(byPix, '', 'NOT '));
elseif isnan(flag)
    dec.reason = sprintf('No catalogue flag; the darkest 0.1 %% of pixels are at DN %.0f (offset %sapplied).', p, ternary(byPix, '', 'not '));
else
    dec.source = "flag and pixels";
    dec.reason = sprintf('Catalogue flag earthsearch:boa_offset_applied = %d agrees with the pixels (darkest 0.1 %% at DN %.0f).', flag, p);
end
dec.reason = string(dec.reason);
if byPix, dec.offset = 0; else, dec.offset = listed; end
end

function r = ternary(c, a, b)
if c, r = a; else, r = b; end
end

