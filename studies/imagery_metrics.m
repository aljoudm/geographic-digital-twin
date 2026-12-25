function m = imagery_metrics(rgb, mpp)
%IMAGERY_METRICS  Numbers for a picture: share of clipped pixels (any channel >= 254), share of near-black pixels
%   (luminance <= 12 of 255), sharpness (mean gradient magnitude of the luminance per pixel, and variance of its Laplacian)
%   and the size of a pixel on the ground (mpp, metres).
rgb = double(rgb);
Y = 0.2126 * rgb(:,:,1) + 0.7152 * rgb(:,:,2) + 0.0722 * rgb(:,:,3);
[gx, gy] = gradient(Y);
lap = del2(Y) * 4;
m = struct('clipped_pct', 100 * mean(any(rgb >= 254, 3), 'all'), 'near_black_pct', 100 * mean(Y <= 12, 'all'), ...
    'sharp_grad', mean(hypot(gx, gy), 'all'), 'sharp_lap_var', var(lap(:)), 'mean_lum', mean(Y, 'all'), 'mpp', mpp, 'size', size(rgb, [1 2]));
end
