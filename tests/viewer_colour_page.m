function info = viewer_colour_page(file)
%VIEWER_COLOUR_PAGE  Write a viewer page of a FLAT made-up site whose image is a grid of known colour patches.
%   Used to check the colours the viewer really shows (open the page in a browser with WebGL, see tests/viewer_colour_check.js).
%   The image is shown unprocessed (Process=false), so each patch must come out as it is.
here = fileparts(mfilename('fullpath'));  addpath(fullfile(fileparts(here), 'toolbox'));
site = mkSynthSite();
t = site.terrain;  t.Z = single(500 * ones(size(t.Z)));  site.terrain = t;
site.layers = sitetwin.layers(t);
cols = uint8([225 200 155; 40 35 30; 128 128 128; 200 60 40; 60 140 70; 70 90 180; 250 250 250; 10 10 10; 180 160 120; 90 80 70; 150 190 220; 20 60 30]);
nr = 3;  nc = 4;  px = 120;
img = zeros(nr * px, nc * px, 3, 'uint8');
for k = 1:12
    r = ceil(k / nc);  c = mod(k - 1, nc) + 1;
    for q = 1:3, img((r-1)*px+1:r*px, (c-1)*px+1:c*px, q) = cols(k, q); end
end
bb = t.bbox;
site.imagery = struct('rgb', img, 'bbox', bb, 'attribution', "test colours");
sitetwin.viewer(site, Mode="none", File=file, Process=false, Title="colour patches");
info = struct('cols', cols, 'nr', nr, 'nc', nc, 'bbox', bb);
end
