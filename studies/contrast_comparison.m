%CONTRAST_COMPARISON  "natural" beside "strong" picture contrast for four places (display only, no number changes).
%   Needs the sites saved by the example scripts in figures/ (notional site, Tuwaiq, Jebel Shams) and, for the coast, the terrain
%   and EOX image in the cache of ex_coast. Writes figures/contrast_comparison.png (300 dpi) and figures/contrast_stats.csv.
outHere = fileparts(mfilename('fullpath'));  addpath(fullfile(fileparts(outHere), 'toolbox'));
fig = fullfile(fileparts(outHere), 'figures');  if ~isfolder(fig), mkdir(fig); end
P = struct('name', {"Notional site (fictional facility on real terrain)", "Tuwaiq escarpment", "Jebel Shams", "Red Sea coast"}, ...
    'file', {"notional_B_s2_site.mat", "tuwaiq_s2_site.mat", "jebel_shams_s2_site.mat", ""}, ...
    'imagery', {"Sentinel-2 scene, 10 m", "Sentinel-2 scene, 10 m", "Sentinel-2 scene, 10 m", "EOX cloudless mosaic, 10 m"});
sz = [800 600];  tiles = cell(numel(P), 2);  stats = strings(0, 1);
for k = 1:numel(P)
    if P(k).file ~= ""
        s = sitetwin.load(fullfile(fig, P(k).file));
    else
        cc = fullfile(tempdir, 'coast_cache');
        s = sitetwin.build(Center=[26.585 36.235], Radius=6000, CacheDir=cc, Verbose=false);
        s = sitetwin.addImagery(s, CacheDir=cc, Verbose=false);
    end
    t = s;  t.imagery = sitetwin.internal.applyContrast(s.imagery);  rgb2 = t.imagery.rgb;  ci = t.imagery.contrast;
    a = string(t.attribution(:));  a(startsWith(a, "Imagery:")) = t.imagery.attribution;  t.attribution = a;
    for j = 1:2
        if j == 1, u = s; else, u = t; end
        f = sitetwin.view3d(u, Style="photo", Visible=false, Size=sz, View=[-35 20]);
        tmp = [tempname '.png'];  exportgraphics(f, tmp, 'Resolution', 150);  tiles{k, j} = imread(tmp);  delete(tmp);  close(f);
    end
    Y = @(A) 0.2126 * double(A(:,:,1)) + 0.7152 * double(A(:,:,2)) + 0.0722 * double(A(:,:,3));
    y1 = Y(s.imagery.rgb);  y2 = Y(rgb2);  ya = sort(y1(:)) / 255;  yb = sort(y2(:)) / 255;  n = numel(ya);
    stats(end+1) = sprintf('%s,%.3f,%.3f,%.3f,%.3f,%.2f,%.2f,%.2f', P(k).name, ya(ceil(.01*n)), ya(ceil(.99*n)), yb(ceil(.01*n)), yb(ceil(.99*n)), ci.limits(1), ci.limits(2), ci.clippedChannelPct); %#ok<AGROW>
end
writelines(["place,p1_natural,p99_natural,p1_strong,p99_strong,limit_lo,limit_hi,clipped_channel_pct"; stats(:)], fullfile(fig, 'contrast_stats.csv'));
h = min(cellfun(@(c) size(c, 1), tiles(:)));  w = min(cellfun(@(c) size(c, 2), tiles(:)));
F = figure('Visible', 'off', 'Color', 'w', 'Position', [50 50 1500 1650]);
tl = tiledlayout(F, numel(P), 2, 'TileSpacing', 'compact', 'Padding', 'compact');
for k = 1:numel(P)
    for j = 1:2
        ax = nexttile(tl);  imshow(tiles{k, j}(1:h, 1:w, :), 'Parent', ax);
        lab = ["natural", "strong"];  title(ax, sprintf('%s: %s', P(k).name, lab(j)), 'FontSize', 11, 'FontWeight', 'normal');
    end
end
annotation(F, 'textbox', [0.01 0.0 0.98 0.02], 'String', ['Left: Contrast="natural" (default). Right: Contrast="strong". Imagery: Sentinel-2 L2A (scenes of 2026) and EOX Sentinel-2 cloudless 2016 (CC BY 4.0), contains modified Copernicus Sentinel data. ' ...
    'Terrain: Copernicus DEM GLO-30. Notional site: fictional facility on real terrain.'], 'EdgeColor', 'none', 'FontSize', 8);
exportgraphics(F, fullfile(fig, 'contrast_comparison.png'), 'Resolution', 300);  close(F);
fprintf('saved %s\n', fullfile(fig, 'contrast_comparison.png'));
