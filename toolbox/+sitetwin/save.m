function file = save(site, file)
%SAVE  Keep a finished site (terrain, roads, layers, route, imagery if added) in one MAT file.
%   sitetwin.save(site, "mysite.mat")  and later, with no internet:  site = sitetwin.load("mysite.mat")
%   The file holds the downloaded data of OpenStreetMap and Copernicus DEM (and imagery if it was added with
%   sitetwin.addImagery), so keep the attributions with it. Imagery must never be committed to a public repository.
%
%   Example:
%       f = fullfile(tempdir, "mysite.mat");
%       sitetwin.save(site, f);
%
%   See also: sitetwin.load, sitetwin.export
arguments
    site (1,1) struct
    file (1,1) string
end
if ~all(isfield(site, ["boundary" "terrain" "layers" "attribution"]))
    error('sitetwin:save:notASite', 'The first argument is not a site made by sitetwin.build.');
end
[folder, ~, ext] = fileparts(file);
if ext == "", file = file + ".mat"; end
if folder ~= "" && ~isfolder(folder), mkdir(folder); end
S =struct('site', site, 'sitetwin_format', 2); %#ok<NASGU>
builtin('save', file, '-struct', 'S', '-v7');
end
