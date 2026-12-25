function rows = check_lines_offline()
%TEST_LINES_OFFLINE  sitetwin.addLines on a saved real answer (railway, Saudi Arabia) and on made-up lines with known answers.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
root = fileparts(fileparts(mfilename('fullpath')));
ky = 111195;  R = 6371008.8;
hav = @(a, b, c, d) 2 * R * asin(sqrt(sind((c - a) / 2).^2 + cosd(a) .* cosd(c) .* sind((d - b) / 2).^2));
tmp = tempname;  mkdir(tmp);  cl = onCleanup(@() rmdir(tmp, 's'));
% ---- a made-up site: plane terrain around 30 N, 50 E (only the terrain box and layers are used)
lat = linspace(30.10, 29.90, 201)';  lon = linspace(49.90, 50.10, 201);
t = struct('Z', single(100 + 0 * lat * lon), 'lat', lat, 'lon', lon, 'bbox', [29.90 49.90 30.10 50.10], 'attribution', "test terrain");
L0 = sitetwin.layers(t);
ring = [30.05 49.95; 30.05 50.05; 29.95 50.05; 29.95 49.95; 30.05 49.95];
b = struct('ring', ring, 'length_km', 0);
site = struct('boundary', b, 'terrain', t, 'roads', [], 'layers', L0, 'zones', [], 'route', sitetwin.route(b, t, L0), 'attribution', "test terrain");
kx = ky * cosd(30);
% ---- made-up ways (Overpass JSON): A-B-C in a row along lat 30.00, a 5 m offset join, a 150 m gap, then D
mk = @(id, la, lo, tags) struct('type', "way", 'id', id, 'tags', tags, 'geometry', struct('lat', num2cell(la(:)), 'lon', num2cell(lo(:))));
rail = struct('railway', "rail");
x = @(m) 50.00 + m / kx;                                % metres east of 50.00 E
A = mk(1, [30 30], [x(0) x(1000)], rail);
B = mk(2, [30 30], [x(1000) x(2000)], rail);              % shares the end with A exactly
C = mk(3, [30.00002 30.00002], [x(2000) + 0 x(3000)], rail);   % starts 2.2 m north of B's end: still joined (JoinTol 3)
Dw = mk(4, [30 30], [x(3150) x(4000)], rail);             % 150 m after C's end (C ends at x(3000)): a gap
Sd = mk(5, [30.001 30.001], [x(500) x(900)], struct('railway', "rail", 'service', "siding"));   % a siding: left out
fj = @(els) jsonencode(struct('elements', els));
f1 = fullfile(tmp, 'a.json');  fid = fopen(f1, 'w');  fwrite(fid, fj([A; B; C; Dw; Sd]));  fclose(fid);
lastwarn('');
s1 = sitetwin.addLines(site, Type="railway", LinesFile=f1, Verbose=false);
[~, wid] = lastwarn;
Ln = s1.lines.railway;
exLen = 3000 + hav(30.00002, x(3000), 30, x(3150)) * 0 + 150 + 850;
sumWays = Ln.ways.length_m;
rows(end+1) = mkrow('lines: siding left out, 4 ways kept', '4 ways, no service', sprintf('%d ways', height(Ln.ways)), height(Ln.ways) == 4 && all(Ln.ways.service == ""));
rows(end+1) = mkrow('lines: ends 2.2 m apart are joined, 150 m is a gap', '2 chains, 1 gap of 150 m (+-1)', sprintf('%d chains, %d gap(s), %.1f m', numel(Ln.chains), height(Ln.gaps), Ln.gaps.gap_m(1)), ...
    numel(Ln.chains) == 2 && height(Ln.gaps) == 1 && abs(Ln.gaps.gap_m(1) - 150) < 1);
rows(end+1) = mkrow('lines: gap is reported with a warning', 'sitetwin:addLines:gaps', wid, strcmp(wid, 'sitetwin:addLines:gaps'));
rows(end+1) = mkrow('lines: line length = chains + gap', '|diff| < 0.01 m', sprintf('%.3f m', abs(Ln.line.length_m - (sum([Ln.chains.length_m]) + Ln.gaps.gap_m))), abs(Ln.line.length_m - (sum([Ln.chains.length_m]) + Ln.gaps.gap_m)) < 0.01);
rows(end+1) = mkrow('lines: chain length equals the sum of its ways', '|diff| < 0.01 m', sprintf('%.4f m', abs(Ln.chains(1).length_m - sum(Ln.ways.length_m(ismember(Ln.ways.id, Ln.chains(1).ways))))), ...
    abs(Ln.chains(1).length_m - sum(Ln.ways.length_m(ismember(Ln.ways.id, Ln.chains(1).ways)))) < 0.01);
rows(end+1) = mkrow('lines: s_m increases and ends at the line length', 'increasing, last = length', sprintf('%.1f m', Ln.line.s_m(end)), all(diff(Ln.line.s_m) > 0) && Ln.line.s_m(end) == Ln.line.length_m);
rows(end+1) = mkrow('lines: gapAfter marks one segment', '1 segment', sprintf('%d', nnz(Ln.line.gapAfter)), nnz(Ln.line.gapAfter) == 1);
% ---- as a route: the longest chain only (with a warning), or bridged
lastwarn('');
s2 = sitetwin.addLines(site, Type="railway", LinesFile=f1, AsRoute=true, Verbose=false);
T = s2.route;  [~, wid2] = lastwarn;
rows(end+1) = mkrow('lines AsRoute: longest chain only, with a warning', 'last s_m = longest chain; warning', sprintf('%.1f of %.1f m; %s', T.s_m(end), Ln.chains(1).length_m, wid2), abs(T.s_m(end) - Ln.chains(1).length_m) < 1e-6 && strcmp(wid2, 'sitetwin:addLines:partial'));
rows(end+1) = mkrow('lines AsRoute: open line, columns, no gap points', 'first~=last point, on_gap all false, layers sampled', sprintf('end-to-end %.0f m; %d on_gap', hav(T.lat(1), T.lon(1), T.lat(end), T.lon(end)), nnz(T.on_gap)), ...
    hav(T.lat(1), T.lon(1), T.lat(end), T.lon(end)) > 1000 && ~any(T.on_gap) && all(isfinite(T.elev_m)) && ismember('on_gap', T.Properties.VariableNames) && numel(T.Properties.VariableUnits) == width(T));
s3 = sitetwin.addLines(site, Type="railway", LinesFile=f1, AsRoute=true, BridgeGaps=true, Verbose=false);
T3 = s3.route;
inGap = T3.s_m >= Ln.chains(1).length_m - 1e-6 & T3.s_m <= Ln.chains(1).length_m + Ln.gaps.gap_m(1) + 1e-6;
rows(end+1) = mkrow('lines AsRoute BridgeGaps: gap points flagged', 'on_gap exactly in the gap; length = line length', sprintf('%d flagged; %.1f m', nnz(T3.on_gap), T3.s_m(end)), isequal(T3.on_gap, inGap) && abs(T3.s_m(end) - Ln.line.length_m) < 1e-6 && nnz(T3.on_gap) >= 7);
% ---- a Y junction and a parallel track
Y1 = mk(11, [30.01 30.01], [x(0) x(1000)], rail);
Y2 = mk(12, [30.01 30.01], [x(1000) x(2000)], rail);              % main line, 2000 m
Y3 = mk(13, [30.01 30.0105], [x(1000) x(1300)], rail);            % short branch (~ 330 m) at x = 1000
P1 = mk(14, [30.012 30.012], [x(0) x(2000)], rail);               % parallel track 220 m north, same length
f2 = fullfile(tmp, 'b.json');  fid = fopen(f2, 'w');  fwrite(fid, fj([Y1; Y2; Y3; P1]));  fclose(fid);
s4 = sitetwin.addLines(site, Type="railway", LinesFile=f2, Verbose=false);
U = s4.lines.railway;
rows(end+1) = mkrow('lines: branch dropped, parallel track not linked', 'line 2000 m, 1 unused (branch), 1 unlinked (parallel)', sprintf('%.0f m, %d unused, %d unlinked (parallel=%d)', U.line.length_m, numel(U.unused), numel(U.unlinked), U.unlinked(1).parallel), ...
    abs(U.line.length_m - 2000) < 1 && numel(U.unused) == 1 && U.unused == 13 && numel(U.unlinked) == 1 && U.unlinked(1).parallel && height(U.gaps) == 0);
% ---- types and name filter
Pw = mk(21, [30.02 30.02], [x(0) x(800)], struct('power', "line", 'name', "North feed"));
Hw = mk(22, [30.03 30.03], [x(0) x(800)], struct('highway', "primary", 'name', "Main road"));
f3 = fullfile(tmp, 'c.json');  fid = fopen(f3, 'w');  fwrite(fid, fj([Pw; Hw; A]));  fclose(fid);
sp = sitetwin.addLines(site, Type="powerline", LinesFile=f3, Verbose=false);
sr = sitetwin.addLines(site, Type="road", LinesFile=f3, Verbose=false);
sn = sitetwin.addLines(site, Type="powerline", Name="north", LinesFile=f3, Verbose=false);
rows(end+1) = mkrow('lines: Type selects power, road; Name filter ignores case', '1 power way, 1 road way, name match', sprintf('%d, %d, %d', height(sp.lines.powerline.ways), height(sr.lines.road.ways), height(sn.lines.powerline.ways)), ...
    height(sp.lines.powerline.ways) == 1 && height(sr.lines.road.ways) == 1 && height(sn.lines.powerline.ways) == 1 && abs(sp.lines.powerline.line.length_m - hav(30.02, x(0), 30.02, x(800))) < 0.01);
lastwarn('');
sx = sitetwin.addLines(site, Type="powerline", Name="zzz", LinesFile=f3, Verbose=false);
[~, widn] = lastwarn;
rows(end+1) = mkrow('lines: no match gives a warning and no change', 'sitetwin:addLines:none, no lines field', widn + " " + string(isfield(sx, 'lines')), strcmp(widn, 'sitetwin:addLines:none') && ~isfield(sx, 'lines'));
try, sitetwin.addLines(site, Type="railway", LinesFile=fullfile(tmp, 'none.json')); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('lines: missing file', 'sitetwin:addLines:input', id, strcmp(id, 'sitetwin:addLines:input'));
rows(end+1) = mkrow('lines: attribution added', 'OpenStreetMap in site.attribution', char(strjoin(string(s1.attribution), " | ")), any(contains(string(s1.attribution), "OpenStreetMap")));

% ---- the saved real answer: a double-track railway in Saudi Arabia
sample = fullfile(root, 'tests', 'data', 'rail_sample.json');
tr = struct('Z', single(zeros(5, 5)), 'lat', linspace(23.88, 23.56, 5)', 'lon', linspace(39.65, 39.98, 5), 'bbox', [23.56 39.65 23.88 39.98], 'attribution', "t");
sr0 = struct('terrain', tr, 'attribution', "t");
lastwarn('');
sv = sitetwin.addLines(sr0, Type="railway", LinesFile=sample, Verbose=false);
V = sv.lines.railway;
rows(end+1) = mkrow('lines real: saved answer parses', '30 ways, 2 chains of about 47.7 km', sprintf('%d ways, %d chains %s km', height(V.ways), numel(V.chains), mat2str(round([V.chains.length_m] / 1e3, 2))), ...
    height(V.ways) == 30 && numel(V.chains) == 2 && all(abs([V.chains.length_m] / 1e3 - 47.74) < 0.2));
rows(end+1) = mkrow('lines real: one line, second track not linked, no gap', 'line = chain 1; 1 unlinked parallel; 0 gaps', sprintf('%.3f km; unlinked parallel=%d; gaps %d', V.line.length_m / 1e3, V.unlinked(1).parallel, height(V.gaps)), ...
    abs(V.line.length_m - V.chains(1).length_m) < 1e-6 && V.unlinked(1).parallel && height(V.gaps) == 0);
sumW = sum(V.ways.length_m(ismember(V.ways.id, V.chains(1).ways)));
rows(end+1) = mkrow('lines real: chain length = sum of its ways', '|diff| < 0.01 m', sprintf('%.4f m of %.0f m', abs(V.chains(1).length_m - sumW), sumW), abs(V.chains(1).length_m - sumW) < 0.01);
% cut both tracks at one place (every way that touches a window is removed): the gap must appear, not be hidden
J = jsondecode(fileread(sample));  els = J.elements;
inWin = arrayfun(@(e) min([e.geometry.lat]) <= 23.710 & max([e.geometry.lat]) >= 23.700, els);   % ways whose extent overlaps the window
remLat = [arrayfun(@(e) min([e.geometry.lat]), els(inWin)); arrayfun(@(e) max([e.geometry.lat]), els(inWin))];
f4 = fullfile(tmp, 'd.json');  fid = fopen(f4, 'w');  fwrite(fid, jsonencode(struct('elements', {els(~inWin)})));  fclose(fid);
warning('off', 'sitetwin:addLines:gaps');
sg = sitetwin.addLines(sr0, Type="railway", LinesFile=f4, GapMax=20000, Verbose=false);
warning('on', 'sitetwin:addLines:gaps');
G = sg.lines.railway;
rows(end+1) = mkrow('lines real: a cut in both tracks shows up as a gap, in the right place', '0 gaps before; after: a gap starting inside the cut', sprintf('%d gap(s) %s m at lat %s; %d way(s) removed (lat %.3f..%.3f)', height(G.gaps), mat2str(round(G.gaps.gap_m')), mat2str(round(G.gaps.lat', 3)), nnz(inWin), min(remLat(:)), max(remLat(:))), ...
    height(V.gaps) == 0 && height(G.gaps) >= 1 && all(G.gaps.gap_m > 0) && any(G.gaps.lat >= min(remLat(:)) - 0.002 & G.gaps.lat <= max(remLat(:)) + 0.002));
end
