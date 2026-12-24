function r = mkrow(name, required, actual, pass, skipped)
%MKROW  One line of a test report: name, what was required, what was measured, pass/fail.
if nargin < 5, skipped = false; end
r = struct('name', string(name), 'required', string(required), 'actual', string(actual), ...
    'pass', logical(pass) && ~skipped, 'skipped', logical(skipped));
end
