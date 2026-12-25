function [site, info] = mkSynthSite(tmp)
%MKSYNTHSITE  A made-up site for the offline tests: two hills and a valley, a circle boundary, no internet needed.
%   The numbers belong to the tests, not to the library. If tmp (a folder) is given, a synthetic Overpass answer with
%   buildings and a synthetic WorldCover-like GeoTIFF are written there and their paths returned in info.
if nargin < 1, tmp = ""; end
lat = linspace(10.06, 9.94, 241)';  lon = linspace(9.94, 10.06, 241);
[LO, LA] = meshgrid(lon, lat);
Z = single(300 + 400 * exp(-((LO - 10.01).^2 + (LA - 9.99).^2) / 0.0008) + 150 * exp(-((LO - 9.97).^2 + (LA - 10.03).^2) / 0.0004) + 20 * sin(40 * LA) .* cos(30 * LO));
t = struct('Z', Z, 'lat', lat, 'lon', lon, 'attribution', "test terrain", 'bbox', [min(lat) min(lon) max(lat) max(lon)]);
b = sitetwin.boundary(Center=[10 10], Radius=2000);
L = sitetwin.layers(t);
T = sitetwin.route(b, t, L);
rd = struct('ways', sitetwin.internal.parseWays(''), 'bbox', t.bbox, 'classes', "major", 'available', true);
site = struct('boundary', b, 'terrain', t, 'roads', rd, 'layers', L, 'zones', [], 'route', T, 'attribution', ["test terrain"]);
info = struct();
if strlength(tmp) > 0
    % ---- buildings: a 10 x 10 grid of 20 m squares east of the centre; 30 with a height tag, 30 with levels, 40 with nothing
    els = {};  k = 0;
    for a = 1:10
        for c = 1:10
            k = k + 1;
            la0 = 9.9990 + (a - 1) * 0.00040;  lo0 = 10.0030 + (c - 1) * 0.00040;  dl = 20 / 111195;  dn = 20 / (111195 * cosd(10));
            g = struct('lat', {la0, la0, la0 + dl, la0 + dl, la0}, 'lon', {lo0, lo0 + dn, lo0 + dn, lo0, lo0});
            tags = struct('building', 'yes');
            if k <= 30, tags.height = sprintf('%d', 4 + mod(k, 5)); elseif k <= 60, tags.x_building_levels = '2'; end
            if k == 1, tags.height = '12.5 m'; end
            if k == 2, tags.height = 'tall'; end
            els{end+1} = struct('type', 'way', 'id', 1000 + k, 'tags', tags, 'geometry', g); %#ok<AGROW>
        end
    end
    % an open way (not closed) and an element without geometry: both must be dropped
    els{end+1} = struct('type', 'way', 'id', 9001, 'tags', struct('building', 'yes'), 'geometry', struct('lat', {10.01, 10.011, 10.012}, 'lon', {10.01, 10.011, 10.01}));
    els{end+1} = struct('type', 'relation', 'id', 9002, 'tags', struct('building', 'yes'));
    info.buildingsFile = fullfile(tmp, 'buildings.json');
    fid = fopen(info.buildingsFile, 'w');  fwrite(fid, jsonencode(struct('elements', {els}))); fclose(fid);
    info.nBuildings = 100;
    % ---- land cover: classes in bands of latitude, 10 m pixels (3 arc-second tile / 3), cut from a 3 degree tile origin
    la = (10.20:-1/12000:9.80)';  lo = 9.80:1/12000:10.20;
    A = uint8(30 * ones(numel(la), numel(lo)));                    % grassland
    A(la < 9.995, :) = 60;                                         % bare below 9.995
    A(la >= 10.01, :) = 10;                                        % tree cover above 10.01
    A(:, lo > 10.04) = 80;                                         % water east of 10.04
    R = georefcells([min(la) - 1/24000, max(la) + 1/24000], [min(lo) - 1/24000, max(lo) + 1/24000], size(A), 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
    info.landcoverFile = fullfile(tmp, 'worldcover_like.tif');
    geotiffwrite(info.landcoverFile, A, R);
    info.landcover = struct('A', A, 'lat', la, 'lon', lo);
end
end
