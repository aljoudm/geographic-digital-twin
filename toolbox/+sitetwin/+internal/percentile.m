function q = percentile(x, p)
%PERCENTILE  Percentile p (0 to 100) of the values of x, NaN ignored; the same rule and the same numbers as prctile (Statistics and Machine Learning Toolbox).
%   The sorted values x(1) <= ... <= x(n) are taken to stand at the percentages 100*(i - 0.5)/n; between them the value is linear, outside them it is the
%   first or the last value. x is any array (all of it is used); p is a scalar or a vector; the result has the class of x (single or double).
x = x(:);  x = x(~isnan(x));  n = numel(x);
if n == 0, q = nan(size(p), 'like', x); return, end
x = sort(x);
pos = p(:) / 100 * n + 0.5;
lo = min(max(floor(pos), 1), n);  hi = min(lo + 1, n);
w = min(max(pos - lo, 0), 1);
q = reshape(x(lo) .* (1 - w) + x(hi) .* w, size(p));
q(pos <= 1) = x(1);  q(pos >= n) = x(n);
end
