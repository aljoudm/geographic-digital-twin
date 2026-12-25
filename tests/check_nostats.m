function rows = check_nostats()
%CHECK_NOSTATS  The base-MATLAB replacements of prctile, knnsearch and rangesearch give the same numbers as the Statistics and Machine Learning Toolbox.
%   Where that toolbox is not installed the comparison is skipped with a message (the replacements themselves are tested by their other uses).
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
have = license('test', 'Statistics_Toolbox') && ~isempty(which('prctile')) && ~isempty(which('knnsearch'));
rs = RandStream('twister', 'Seed', 7);          % own stream: the global one is not touched
% ---- percentile
x = randn(rs, 1001, 1);  x(5:9) = NaN;  xs = single(randn(rs, 400, 1));
ps = [0 0.1 1 2 25 50 75 98 99 99.5 100];
mine = sitetwin.internal.percentile(x, ps);
rows(end+1) = mkrow('percentile: same class and size as the input rules', 'class double, size of p', sprintf('%s %s', class(mine), mat2str(size(mine))), isa(mine, 'double') && isequal(size(mine), size(ps)));
rows(end+1) = mkrow('percentile: one value of 5 is the median', '3', sprintf('%g', sitetwin.internal.percentile([1 2 3 4 5], 50)), sitetwin.internal.percentile([1 2 3 4 5], 50) == 3);
rows(end+1) = mkrow('percentile: single stays single', 'single', class(sitetwin.internal.percentile(xs, 99)), isa(sitetwin.internal.percentile(xs, 99), 'single'));
if have
    ref = prctile(x, ps);
    rows(end+1) = mkrow('percentile equals prctile (double, NaN inside)', 'max difference < 1e-12', sprintf('%.2e', max(abs(mine - ref))), max(abs(mine - ref)) < 1e-12);
    d = abs(sitetwin.internal.percentile(xs, [1 99]) - prctile(xs, [1 99]));
    rows(end+1) = mkrow('percentile equals prctile (single)', 'max difference < 1e-6', sprintf('%.2e', max(d)), max(d) < 1e-6);
    for n = [1 2 3 7]
        v = randn(rs, n, 1);
        d = max(abs(sitetwin.internal.percentile(v, [1 50 99]) - prctile(v, [1 50 99])));
        rows(end+1) = mkrow(sprintf('percentile equals prctile (%d values)', n), '< 1e-12', sprintf('%.2e', d), d < 1e-12); %#ok<AGROW>
    end
else
    rows(end+1) = mkrow('percentile equals prctile', 'compared', 'Statistics and Machine Learning Toolbox not installed', false, true);
end
% ---- nearest point
P = rand(rs, 3000, 2) * 5000;  Q = rand(rs, 40000, 2) * 5000;
tic; [ix, d] = sitetwin.internal.nearestPoint(P, Q); tMine = toc;
rows(end+1) = mkrow('nearestPoint: index and distance agree with each other', 'd = distance to P(ix)', 'checked', max(abs(d - hypot(Q(:, 1) - P(ix, 1), Q(:, 2) - P(ix, 2)))) < 1e-9);
D = (Q(1:300, 1) - P(:, 1)').^2 + (Q(1:300, 2) - P(:, 2)').^2;
rows(end+1) = mkrow('nearestPoint: equals a full search (300 queries)', 'distance difference < 1e-9', sprintf('%.2e', max(abs(d(1:300) - sqrt(min(D, [], 2))))), max(abs(d(1:300) - sqrt(min(D, [], 2)))) < 1e-9);
Pd = [P; P(1:10, :)];  [~, dd] = sitetwin.internal.nearestPoint(Pd, Q(1:500, :));
rows(end+1) = mkrow('nearestPoint: repeated points are fine', 'same distances', sprintf('%.2e', max(abs(dd - d(1:500)))), max(abs(dd - d(1:500))) < 1e-9);
[~, d2] = sitetwin.internal.nearestPoint([0 0; 1 1], [3 3; 0 1]);
rows(end+1) = mkrow('nearestPoint: two points (no triangulation)', '[2.828 1]', mat2str(round(d2', 3)), max(abs(d2 - [sqrt(8); 1])) < 1e-9);
if have
    tic; [~, dk] = knnsearch(P, Q); tK = toc;
    rows(end+1) = mkrow('nearestPoint equals knnsearch (40000 queries, 3000 points)', 'max distance difference < 1e-9', sprintf('%.2e', max(abs(d - dk))), max(abs(d - dk)) < 1e-9);
    rows(end+1) = mkrow('nearestPoint is not much slower than knnsearch', 'less than 3 times', sprintf('%.2f s against %.2f s', tMine, tK), tMine < 3 * tK + 0.5);
else
    rows(end+1) = mkrow('nearestPoint equals knnsearch', 'compared', 'Statistics and Machine Learning Toolbox not installed', false, true);
end
% ---- range search
R = rand(rs, 500, 2) * 300;  ix = sitetwin.internal.withinRange(R, 25);
okSelf = all(arrayfun(@(i) ismember(i, ix{i}), 1:500));
rows(end+1) = mkrow('withinRange: every point finds itself', 'all', sprintf('%d', okSelf), okSelf);
if have
    ixr = rangesearch(R, R, 25);
    same = all(arrayfun(@(i) isequal(sort(ix{i}(:)), sort(ixr{i}(:))), 1:500));
    rows(end+1) = mkrow('withinRange equals rangesearch', 'the same neighbours for all 500 points', sprintf('%d', same), same);
else
    rows(end+1) = mkrow('withinRange equals rangesearch', 'compared', 'Statistics and Machine Learning Toolbox not installed', false, true);
end
end
