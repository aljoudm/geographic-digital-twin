function [rgb, kind] = baseTexture(t, imagery, ri, ci, maxPx)
%BASETEXTURE  Colour image (uint8, rows north to south) for rows ri and columns ci of the terrain grid t.
%   Uses the satellite image if there is one that covers the mesh, else natural terrain colours.
%   kind is "imagery" or "natural". The image is shrunk if a side is longer than maxPx.
if nargin < 5, maxPx = 3000; end
lat = t.lat(:);  lon = t.lon(:)';
kind = "natural";
if isstruct(imagery) && isfield(imagery, 'rgb') && ~isempty(imagery.rgb)
    ib = imagery.bbox;  [h, w, ~] = size(imagery.rgb);
    latr = [lat(ri(1)) lat(ri(end))];  lonr = [lon(ci(1)) lon(ci(end))];
    tol = 2e-4;
    if min(latr) >= ib(1) - tol && max(latr) <= ib(3) + tol && min(lonr) >= ib(2) - tol && max(lonr) <= ib(4) + tol
        c0 = max(1, floor((lonr(1) - ib(2)) / (ib(4) - ib(2)) * w) + 1);  c1 = min(w, ceil((lonr(2) - ib(2)) / (ib(4) - ib(2)) * w));
        r0 = max(1, floor((ib(3) - latr(1)) / (ib(3) - ib(1)) * h) + 1);  r1 = min(h, ceil((ib(3) - latr(2)) / (ib(3) - ib(1)) * h));
        rgb = imagery.rgb(r0:r1, c0:c1, :);
        if max(size(rgb, 1), size(rgb, 2)) > maxPx
            rgb = imresize(rgb, maxPx / max(size(rgb, 1), size(rgb, 2)));
        end
        kind = "imagery";
        return
    end
    warning('sitetwin:view3d:imageryExtent', 'The satellite image does not cover this part of the terrain; natural colours are used.');
end
ky = 111195;  kx = ky * cosd(mean(lat([1 end])));
Zs = double(t.Z(ri, ci));
dx = abs(lon(ci(min(2, numel(ci)))) - lon(ci(1))) * kx;  dy = abs(lat(ri(min(2, numel(ri)))) - lat(ri(1))) * ky;
[gx, gy] = gradient(Zs, dx, dy);
rgb = sitetwin.internal.naturalColor(Zs, atand(hypot(gx, gy)));
end
