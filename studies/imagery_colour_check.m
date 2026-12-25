%IMAGERY_COLOUR_CHECK  Re-adds the Sentinel-2 imagery of the five example sites (with the offset decision of sentinel2.m) and compares rock, sand and vegetation
%   colours with the open EOX mosaic of the same ground, as a sanity check. Classes come from the Sentinel-2 picture (vegetation = G/R > 0.96 and G >= 1.12 B,
%   rock = darkest quarter of the rest, sand = brightest 40 % of the rest); the EOX colour is read at the same ground pixels. The two pictures are different dates and different processing, so the check is on
%   chromaticity (r = R/(R+G+B), b = B/(R+G+B)) and on the order of the classes, not on exact values. Also prints: share of zero blue/green with red > 0.
here = fileparts(mfilename('fullpath'));  root = fileparts(here);  addpath(fullfile(root, 'toolbox'));  addpath(here);
fig = fullfile(root, 'figures');  cacheDir = fullfile(tempdir, 'sitetwin_cache');
tags = {'tuwaiq', 'siteC', 'sudair', 'jebel_shams', 'diriyah'};
src = {'tuwaiq_site.mat', 'siteC_outline1_site.mat', 'sudair_site.mat', 'jebel_shams_site.mat', 'diriyah_site.mat'};
out = struct();
for k = 1:numel(tags)
    site = sitetwin.load(fullfile(fig, src{k}));
    site = sitetwin.addImagery(site, Provider="sentinel2", CacheDir=cacheDir, Verbose=false);
    sitetwin.save(site, fullfile(fig, tags{k} + "_s2_site.mat"));
    im = site.imagery;  rgb = double(im.rgb) / 255;
    old = sitetwin.imagery(site.terrain, Provider="eox", CacheDir=cacheDir, Verbose=false);
    ib = im.bbox;  ob = old.bbox;
    la = linspace(ib(3), ib(1), size(rgb, 1))';  lo = linspace(ib(2), ib(4), size(rgb, 2));
    oLa = linspace(ob(3), ob(1), size(old.rgb, 1))';  oLo = linspace(ob(2), ob(4), size(old.rgb, 2));
    E = zeros(size(rgb));  for c = 1:3, E(:,:,c) = interp2(oLo, oLa, double(old.rgb(:,:,c)) / 255, lo, la, 'linear', NaN); end
    ok = ~any(isnan(E), 3);
    Y = 0.2126 * rgb(:,:,1) + 0.7152 * rgb(:,:,2) + 0.0722 * rgb(:,:,3);
    veg = ok & rgb(:,:,2) ./ max(rgb(:,:,1), 1/255) > 0.96 & rgb(:,:,2) >= 1.12 * rgb(:,:,3);  rest = ok & ~veg;
    cls = struct('rock', rest & Y < prctile(Y(rest), 25), 'sand', rest & Y > prctile(Y(rest), 60), 'vegetation', veg);
    dec = im.scene;  
    fprintf('\n%s  (scene %s)\n', tags{k}, im.scene.id);
    zb = mean(im.rgb(:,:,3) == 0 & im.rgb(:,:,1) > 0, 'all');  zg = mean(im.rgb(:,:,2) == 0 & im.rgb(:,:,1) > 0, 'all');
    fprintf('  zero blue with red>0: %.3f %%, zero green: %.3f %%\n', 100 * zb, 100 * zg);
    fprintf('  %-11s %7s | %-22s | %-22s | d(r)   d(b)\n', 'class', 'share', 'Sentinel-2 R G B', 'EOX R G B');
    for nm = string(fieldnames(cls))'
        m = cls.(nm);  if nnz(m) < 200, fprintf('  %-11s too few pixels (%d)\n', nm, nnz(m)); continue, end
        r3 = reshape(rgb, [], 3);  e3 = reshape(E, [], 3);  a = mean(r3(m(:), :), 1);  b = mean(e3(m(:), :), 1);
        ca = a / sum(a);  cb = b / sum(b);
        fprintf('  %-11s %6.1f%% | %5.0f %5.0f %5.0f        | %5.0f %5.0f %5.0f        | %+.3f %+.3f\n', nm, 100 * nnz(m) / numel(m), 255 * a, 255 * b, ca(1) - cb(1), ca(3) - cb(3));
        out.(tags{k}).(nm) = struct('s2', a, 'eox', b, 'dr', ca(1) - cb(1), 'db', ca(3) - cb(3), 'share', nnz(m) / numel(m));
    end
end
save(fullfile(fig, 'imagery_colour_check.mat'), 'out');
