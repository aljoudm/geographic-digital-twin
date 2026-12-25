function site = recordStep(site, name, opts)
%RECORDSTEP  Append one line to site.provenance.steps: the name of the function that changed the site and all its options (large values by size only).
%   Used by the add* functions, so that a saved site tells how it was made. Nothing else in the site changes.
rec = struct('function', string(name), 'options', summarise(opts));
if ~isfield(site, 'provenance') || ~isstruct(site.provenance)
    site.provenance = struct('toolboxVersion', string(sitetwin.about().version), 'matlabRelease', string(matlabRelease.Release), 'steps', {{}});
end
site.provenance.steps{end+1} = rec;
end

function s = summarise(o)
s = struct();
f = fieldnames(o);
for k = 1:numel(f)
    v = o.(f{k});
    if (isnumeric(v) || islogical(v) || isstring(v) || ischar(v)) && numel(v) <= 100
        s.(f{k}) = v;
    elseif iscell(v) && numel(v) <= 20
        s.(f{k}) = string(cellfun(@(c) string(c), v));
    else
        s.(f{k}) = sprintf('<%s %s>', class(v), mat2str(size(v)));
    end
end
end
