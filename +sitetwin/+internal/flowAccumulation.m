function acc = flowAccumulation(tgt)
%FLOWACCUMULATION  Number of cells draining through every cell (the cell itself included), from the receiver list tgt
%   (tgt(i) = cell that cell i drains to, 0 = none). Processed layer by layer from the cells nothing drains into, so
%   flat areas and any order of cells are handled; tgt must have no cycles (flowDirections gives none).
N = numel(tgt);
acc = ones(N, 1);
has = tgt > 0;
indeg = accumarray(tgt(has), 1, [N 1]);
front = find(indeg == 0);
done = 0;
while ~isempty(front)
    done = done + numel(front);
    f = front(tgt(front) > 0);
    if isempty(f), break, end
    [u, ~, ic] = unique(tgt(f));
    acc(u) = acc(u) + accumarray(ic, acc(f));
    indeg(u) = indeg(u) - accumarray(ic, 1);
    front = u(indeg(u) == 0);
end
if done < N
    error('sitetwin:flowAccumulation:cycle', 'The flow directions contain a cycle (%d of %d cells could not be processed).', N - done, N);
end
end
