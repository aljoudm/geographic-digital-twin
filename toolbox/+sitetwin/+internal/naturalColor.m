function rgb = naturalColor(Z, slopeDeg)
%NATURALCOLOR  Natural terrain colours (no imagery): earth tones by relative height, darker on steep ground.
%   rgb = naturalColor(Z, slopeDeg) gives a uint8 image the size of Z. Not a land-cover map: it is only a
%   neutral look (sand, ochre, brown, rock, pale summits) when no satellite image is available.
Z = double(Z);
lo = sitetwin.internal.percentile(Z(:), 2);  hi = sitetwin.internal.percentile(Z(:), 98);
e = min(max((Z - lo) / max(hi - lo, eps), 0), 1);
stops = [0.78 0.70 0.53; 0.70 0.58 0.40; 0.58 0.49 0.37; 0.48 0.43 0.38; 0.82 0.80 0.76];
x = linspace(0, 1, size(stops, 1));
C = zeros([size(Z) 3]);
for k = 1:3
    C(:, :, k) = reshape(interp1(x, stops(:, k), e(:)), size(Z));
end
dark = 1 - 0.38 * min(double(slopeDeg) / 45, 1);
rgb = uint8(255 * min(max(C .* dark, 0), 1));
end
