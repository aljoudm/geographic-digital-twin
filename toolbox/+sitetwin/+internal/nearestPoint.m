function [ix, d] = nearestPoint(P, Q)
%NEARESTPOINT  For every row of Q the nearest row of P (Euclidean): its index and the distance. Same distances as knnsearch (Statistics and Machine Learning Toolbox).
%   P is n x 2, Q is m x 2 (flat coordinates, for example metres). Uses a Delaunay triangulation (base MATLAB); falls back to a plain search when
%   the points do not span an area. On an exact tie the index may differ from knnsearch; the distance is the same.
[Pu, ia, ic] = unique(P, 'rows', 'stable');
m = size(Q, 1);
ok = false;
if size(Pu, 1) >= 3
    try
        DT = delaunayTriangulation(Pu(:, 1), Pu(:, 2));
        j = nearestNeighbor(DT, Q);
        j = j(:);  P2 = DT.Points;
        % the triangulation may reorder or drop points: map back by position
        [~, loc] = ismember(P2, Pu, 'rows');
        ix = ia(loc(j));
        ok = true;
    catch
        ok = false;
    end
end
if ~ok
    ix = zeros(m, 1);
    for a = 1:2000:m
        b = min(a + 1999, m);
        D = (Q(a:b, 1) - P(:, 1)').^2 + (Q(a:b, 2) - P(:, 2)').^2;
        [~, ix(a:b)] = min(D, [], 2);
    end
end
d = hypot(Q(:, 1) - P(ix, 1), Q(:, 2) - P(ix, 2));
end
