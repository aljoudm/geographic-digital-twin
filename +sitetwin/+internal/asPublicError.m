function asPublicError(err, publicName, helperNames)
%ASPUBLICERROR  Rethrow an error of a helper under the name of the public function that the user called.
%   Error identifiers have the form sitetwin:<function>:<problem>. A helper in +internal uses its own function name; a public function that
%   calls the helper passes the error on with its own name, so that the user (and a try/catch) sees the function that was called.
%   Any other error is rethrown unchanged.
p = split(string(err.identifier), ":");
if numel(p) == 3 && p(1) == "sitetwin" && any(p(2) == string(helperNames))
    error(sprintf('sitetwin:%s:%s', publicName, p(3)), '%s', err.message);      %#ok<SPERR>
end
rethrow(err);
end
