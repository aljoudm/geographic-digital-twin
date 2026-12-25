function ix = withinRange(P, tol)
%WITHINRANGE  For every row of P the indices of all rows of P at a distance of at most tol (itself included); a cell array. Replaces rangesearch(P, P, tol).
n = size(P, 1);  ix = cell(n, 1);
for a = 1:1000:n
    b = min(a + 999, n);
    D = (P(a:b, 1) - P(:, 1)').^2 + (P(a:b, 2) - P(:, 2)').^2 <= tol^2;
    for i = a:b, ix{i} = find(D(i - a + 1, :)); end
end
end
