%STREAMS_VS_OSM  Computed streams (sitetwin.addStreams) against the waterways of OpenStreetMap, in both directions. Tuwaiq box.
%   RULE (written before the first run, nothing tuned afterwards, one run):
%     box        the terrain box of figures/tuwaiq_s2_site.mat (built by ex_tuwaiq.m / ex_imagery_s2.m)
%     computed   sitetwin.addStreams(site) with its default threshold (0.5 km2 upstream area)
%     OSM        every way with a waterway tag inside the box (Overpass, out geom)
%     tolerance  D = 100 m (about three grid cells); both lines are sampled every 10 m
%     A          share of the computed length that lies within D of an OSM waterway
%     B          share of the OSM waterway length that lies within D of a computed line
%     null       the same A and B with the computed lines moved 1 km east and 1 km north (what chance gives)
%   OpenStreetMap is NOT complete: in a desert the dry valleys (wadis) are mostly not mapped, so a low A does not mean the computed lines are wrong, and a high B
%   only says that the waterways that exist were found. Neither number is a measure of truth. Output: figures/streams_vs_osm.png (300 dpi), numbers printed.
here = fileparts(mfilename('fullpath'));  root = fileparts(here);  addpath(fullfile(root, 'toolbox'));
figDir = fullfile(root, 'figures');
site = sitetwin.load(fullfile(figDir, 'tuwaiq_s2_site.mat'));
site = sitetwin.addStreams(site);
bb = site.terrain.bbox;  D = 100;  ky = 111195;  kx = ky * cosd(mean(bb([1 3])));
q = sprintf('[out:json][timeout:60];way["waterway"](%.5f,%.5f,%.5f,%.5f);out geom tags;', bb(1), bb(2), bb(3), bb(4));
cacheF = fullfile(tempdir, 'sitetwin_cache', 'osm_waterways_tuwaiq.json');
if isfile(cacheF), txt = fileread(cacheF);
else
    o = struct('Endpoints', ["https://overpass.private.coffee/api/interpreter" "https://overpass-api.de/api/interpreter"], 'MaxAttempts', 3, 'RetryPause', 5, 'Timeout', 90, 'UseCurl', true, 'Verbose', false);
    txt = sitetwin.internal.overpassQuery(q, o);
    if isempty(txt), error('Overpass did not answer; try again later.'); end
    if ~isfolder(fileparts(cacheF)), mkdir(fileparts(cacheF)); end
    fid = fopen(cacheF, 'w'); fwrite(fid, txt); fclose(fid);
end
d = jsondecode(txt);  els = d.elements;  if isstruct(els), els = num2cell(els); end
W = cell(0, 1);  kinds = strings(0, 1);
for k = 1:numel(els)
    e = els{k};  if ~isfield(e, 'geometry'), continue, end
    g = e.geometry;  if iscell(g), g = [g{:}]; end
    W{end+1, 1} = [[g.lon]' [g.lat]']; %#ok<SAGROW>
    kinds(end+1, 1) = string(e.tags.waterway); %#ok<SAGROW>
end
fprintf('OSM waterways in the box: %d ways (%s)\n', numel(W), strjoin(unique(kinds)', ', '));
C = cell(0, 1);
for k = 1:numel(site.streams.lines), C{end+1, 1} = [site.streams.lines(k).lon(:) site.streams.lines(k).lat(:)]; end %#ok<SAGROW>
Pc = sampleLines(C, 10, kx, ky);  Pw = sampleLines(W, 10, kx, ky);
lenC = size(Pc, 1) * 10 / 1000;  lenW = size(Pw, 1) * 10 / 1000;
fprintf('computed length %.1f km (%d lines), OSM length %.1f km\n', lenC, numel(C), lenW);
[A, B] = measures(Pc, Pw, D);
Pn = Pc + [1000 / kx, 1000 / ky];  [An, Bn] = measures(Pn, Pw, D);
fprintf('A: computed within %d m of an OSM waterway: %.1f %%   (null, moved 1 km: %.1f %%)\n', D, A, An);
fprintf('B: OSM waterway within %d m of a computed line: %.1f %%   (null, moved 1 km: %.1f %%)\n', D, B, Bn);
outDir = fullfile(root, 'numbers');  if ~isfolder(outDir), mkdir(outDir); end
writetable(table(["A: computed within D of an OSM waterway"; "B: OSM waterway within D of a computed line"], [A; B], [An; Bn], repmat(D, 2, 1), [lenC; lenC], [lenW; lenW], [numel(C); numel(C)], [numel(W); numel(W)], ...
    'VariableNames', {'measure', 'percent', 'percent_null_one_shift_1km_east_1km_north', 'tolerance_m', 'computed_km', 'osm_km', 'computed_lines', 'osm_ways'}), fullfile(outDir, 'streams_vs_osm.csv'));
fg = figure('Visible', 'off', 'Position', [50 50 1300 1000], 'Color', 'w');  ax = axes(fg);  hold(ax, 'on');
im = site.imagery;  ib = im.bbox;  image(ax, [ib(2) ib(4)], [ib(3) ib(1)], im.rgb);  set(ax, 'YDir', 'normal');
% OpenStreetMap first, as a wide light line; the computed streams on top as a thin dark line, so that both can be seen where they agree.
% Colours: Okabe-Ito orange and blue; they differ in lightness as well, so they stay apart in greyscale.
cOsm = [0.96 0.78 0.26];  cCalc = [0.0 0.2 0.6];
for k = 1:numel(W), plot(ax, W{k}(:,1), W{k}(:,2), '-', 'Color', cOsm, 'LineWidth', 5); end
for k = 1:numel(C), plot(ax, C{k}(:,1), C{k}(:,2), '-', 'Color', cCalc, 'LineWidth', 1.1); end
h2 = plot(ax, NaN, NaN, '-', 'Color', cOsm, 'LineWidth', 5);  h1 = plot(ax, NaN, NaN, '-', 'Color', cCalc, 'LineWidth', 1.5);
legend(ax, [h1 h2], {'computed streams (not observed)', 'OpenStreetMap waterways'}, 'Location', 'northwest', 'Color', [1 1 1]);      % the handles say which line is which
axis(ax, [bb(2) bb(4) bb(1) bb(3)]);  daspect(ax, [1 cosd(mean(bb([1 3]))) 1]);  xlabel(ax, 'longitude [deg]');  ylabel(ax, 'latitude [deg]');
title(ax, 'Computed streams and OpenStreetMap waterways, Tuwaiq box', 'FontSize', 12);
annotation(fg, 'textbox', [0.01 0.005 0.98 0.06], 'String', {'OpenStreetMap is not complete: unmapped dry valleys do not mean the computed lines are wrong. Computed from the 30 m Copernicus DEM, default threshold, no tuning.', char(strjoin(string(site.attribution(:))', ' | '))}, 'EdgeColor', 'none', 'FontSize', 7, 'Interpreter', 'none', 'VerticalAlignment', 'bottom');
exportgraphics(fg, fullfile(figDir, 'streams_vs_osm.png'), 'Resolution', 300);  close(fg);

function P = sampleLines(L, step, kx, ky)
P = zeros(0, 2);
for k = 1:numel(L)
    xy = L{k};  if size(xy, 1) < 2, continue, end
    s = [0; cumsum(hypot(diff(xy(:,1)) * kx, diff(xy(:,2)) * ky))];  if s(end) == 0, continue, end
    [su, iu] = unique(s);  sq = (0:step:su(end))';
    P = [P; interp1(su, xy(iu, 1), sq) interp1(su, xy(iu, 2), sq)]; %#ok<AGROW>
end
end
function [A, B] = measures(Pc, Pw, D)
ky = 111195;  kx = ky * cosd(mean([Pc(:,2); Pw(:,2)], 'omitnan'));
A = NaN;  B = NaN;
if isempty(Pw) || isempty(Pc), return, end
[~, dc] = knnsearch([Pw(:,1) * kx, Pw(:,2) * ky], [Pc(:,1) * kx, Pc(:,2) * ky]);  A = 100 * mean(dc <= D);
[~, dw] = knnsearch([Pc(:,1) * kx, Pc(:,2) * ky], [Pw(:,1) * kx, Pw(:,2) * ky]);  B = 100 * mean(dw <= D);
end
