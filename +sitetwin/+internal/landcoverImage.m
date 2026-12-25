function [rgb, legend] = landcoverImage(lc, qlat, qlon, h, w)
% colour image (h x w, rows north to south) of the land-cover classes on the texture pixels, plus the legend
qla = linspace(max(qlat), min(qlat), h)';  qlo = linspace(min(qlon), max(qlon), w);
dla = abs(lc.lat(2) - lc.lat(1));  dlo = abs(lc.lon(2) - lc.lon(1));
ir = min(max(round((lc.lat(1) - qla) / dla) + 1, 1), size(lc.codes, 1));
ic = min(max(round((qlo - lc.lon(1)) / dlo) + 1, 1), size(lc.codes, 2));
cls = double(lc.codes(ir, ic));
lut = repmat([0.5 0.5 0.5], 256, 1);
cl = lc.classes;
for k = 1:height(cl), lut(cl.code(k) + 1, :) = cl.colour(k, :); end
rgb = reshape(lut(cls(:) + 1, :), h, w, 3);
legend = struct('label', {}, 'rgb', {});
for k = 1:height(cl)
    if cl.percent_in_grid(k) >= 0.5
        legend(end+1) = struct('label', sprintf('%s (%.0f %%)', cl.name(k), cl.percent_in_grid(k)), 'rgb', cl.colour(k, :)); %#ok<AGROW>
    end
end
end
