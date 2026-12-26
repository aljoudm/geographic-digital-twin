function site = addBathymetry(site, opts)
%ADDBATHYMETRY  Optional: sea-floor depth from a bathymetry file YOU provide (GEBCO or ETOPO, NetCDF or GeoTIFF).
%
%   Syntax:
%   site = sitetwin.addBathymetry(site, File="gebco_2023_n24_s23_w37_e39.nc", Attribution="<text required by the provider>")
%   site = sitetwin.addBathymetry(site, File="ETOPO_2022_v1_15s_N30E030_surface.tif", Attribution="...", Datum="mean sea level")
%
%   Description:
%   Nothing is downloaded. The library does not ship bathymetry; the file is yours, and so is the attribution text
%   (GEBCO and ETOPO ask for credit; give the wording from the product page).
%
%   File formats: NetCDF with a 2-D height variable (GEBCO: "elevation" with lon and lat; Variable= picks another one) or
%   a GeoTIFF in a geographic CRS. Heights are metres, positive up, negative below the sea surface.
%
%   Layers added (all on the terrain grid):
%     seabed_depth_m        [m]  depth of the sea floor below the datum, on cells that the Copernicus terrain shows as sea
%                                (height <= 0); NaN on land.
%     elevation_with_sea_m  [m]  Copernicus height on land, the file's height on sea cells (negative below the datum).
%     bathymetry_file_m     [m]  the file's own heights resampled to the grid (land and sea).
%     coast_join_approx     [1]  1 where the join of the two sources is APPROXIMATE: within CoastBand metres (default: 3 cells of the file, the size of the file's coastline error measured on a real coast, see examples/ex_coast.m)
%                                of the coastline of the terrain (measured from the coastline cells: uncertain by about
%                                one terrain cell), and wherever the two sources disagree about land and sea;
%                                0 elsewhere.
%   site.bathymetry: file, source resolution in metres (cell size of the file, from its own grid), vertical datum text,
%   CoastBand, attribution, fractions. The terrain itself (site.terrain.Z) is not changed.
%
%   Vertical datum: taken from the file itself (NetCDF attribute vertical_datum; GeoTIFF description such as
%   "Topography-Bathymetry; EGM2008 height") when it states one; otherwise
%   from Datum=. If neither exists the text says "not stated in the file". Copernicus GLO-30 heights are above the
%   EGM2008 geoid; the sea-floor heights are relative to the datum of your file (normally mean sea level), so the two
%   differ slightly and the join is approximate by that amount as well as by the different resolutions
%   (30 m terrain, hundreds of metres for the bathymetry).
%
%   Inputs:
%     site  site structure.
%     File  text: GEBCO or ETOPO file (NetCDF or GeoTIFF) that you provide. Required.
%     Attribution  text, default "": the credit the provider asks for; printed on figures.
%     Datum  text, default "": vertical datum of the file, kept as a note.
%     Variable  text, default "": name of the height variable in a NetCDF file.
%     CoastBand  metres, default: two cells of the file: width of the band where the coast join is marked approximate.
%
%   Outputs:
%     site  the site with site.bathymetry (file, cell_m, grid, datum, coastBand_m, attribution, seaFraction and approxFraction [0 to 1], coverage) and the layers seabed_depth_m [m], elevation_with_sea_m [m], bathymetry_file_m [m] and coast_join_approx [1].
%
%   Example:
%       site = sitetwin.addBathymetry(site, File="gebco_tile.nc", Attribution="GEBCO Compilation Group (2023) GEBCO 2023 Grid");   % needs: your own bathymetry file
%
%   Limits:
%     Works on a site with no land: terrain tiles that are entirely sea are filled with 0 m (sitetwin.terrain, option AllowOpenSea), and the depth comes from your file; nothing in those cells is measured by the terrain. Tides and waves are not modelled, and the depth is only as fine as your file (hundreds of metres). The library ships no bathymetry. Coarse files (about 400 m or 15 arc seconds) give a coarse coast. The join of terrain and bathymetry is marked approximate within CoastBand.
%
%   See also: sitetwin.view3d, sitetwin.addImagery, sitetwin.build
arguments
    site (1,1) struct
    opts.File (1,1) string
    opts.Attribution (1,1) string = ""
    opts.Datum (1,1) string = ""
    opts.Variable (1,1) string = ""
    opts.CoastBand (1,1) double = NaN
end
if ~isfield(opts, 'File') || ~isfile(opts.File)
    error('sitetwin:addBathymetry:file', 'File not found: %s. Give a GEBCO or ETOPO NetCDF/GeoTIFF file that you have downloaded.', string(opts.File));
end
if strlength(strtrim(opts.Attribution)) == 0
    error('sitetwin:addBathymetry:attribution', 'Attribution is required: give the credit text that the provider of your file asks for.');
end
t = site.terrain;
[S, meta] = readFile(opts.File, opts.Variable, t.bbox);
band = opts.CoastBand;  if isnan(band), band = 3 * max(meta.cell_m); end
% resample onto the terrain grid with addLayer (bilinear, NaN outside the file), then take the layer out again
tmp = sitetwin.addLayer(struct('layers', struct(), 'terrain', t), "seafile_", Source=S, Unit="m", Description="Bathymetry file.");
B = tmp.layers.seafile_.values;
cover = mean(isfinite(B(:)));
if cover < 0.999
    warning('sitetwin:addBathymetry:coverage', 'The file covers only %.1f%% of the site grid; cells outside it have no sea-floor value.', 100 * cover);
end
Z = double(t.Z);
seaCop = Z <= 0;
ky = 111195;  lat = t.lat(:);  lon = t.lon(:)';
kx = ky * cosd(mean(lat([1 end])));
dy = abs(lat(1) - lat(end)) / (numel(lat) - 1) * ky;  dx = abs(lon(end) - lon(1)) / (numel(lon) - 1) * kx;
% coastline of the terrain: sea cells next to land cells and the reverse
land = ~seaCop;
edge = (seaCop & imdilate(land, ones(3))) | (land & imdilate(seaCop, ones(3)));
dCoast = bwdist(edge) * mean([dx dy]);
disagree = (seaCop & B >= 0) | (land & B < 0);
approx = double((dCoast <= band) | disagree);
approx(~isfinite(B)) = 1;
depth = NaN(size(Z));
sea = seaCop & isfinite(B);
depth(sea) = max(-B(sea), 0);
withSea = Z;  withSea(sea) = min(B(sea), 0);

res = meta.cell_m;
dtxt = opts.Datum;
if meta.datum ~= "", dtxt = meta.datum; end
if dtxt == "", dtxt = "not stated in the file (GEBCO and ETOPO give heights relative to mean sea level; check the product guide of your file)"; end
src = sprintf('File %s; cell size %.0f m x %.0f m (%s); vertical datum: %s.', fileNameOnly(opts.File), res(1), res(2), meta.grid, dtxt);
mk = @(nm, un, v, d) struct('name', nm, 'unit', un, 'values', v, 'origin', "user", 'description', d);
site.layers.seabed_depth_m = mk('seabed_depth_m', 'm', depth, "Depth of the sea floor below the datum, on cells that the terrain shows as sea (height <= 0). " + src);
site.layers.elevation_with_sea_m = mk('elevation_with_sea_m', 'm', withSea, "Terrain height on land (Copernicus GLO-30), sea-floor height on sea cells (negative below the datum). " + src);
site.layers.bathymetry_file_m = mk('bathymetry_file_m', 'm', B, "The heights of the bathymetry file resampled bilinearly to the terrain grid (land and sea, as in the file). " + src);
site.layers.coast_join_approx = mk('coast_join_approx', '1', approx, sprintf('1 where the join of terrain and bathymetry is approximate: within %g m of the coastline, or where the two sources disagree on land/sea. %s', band, src));
site.bathymetry = struct('file', fileNameOnly(opts.File), 'cell_m', res, 'grid', meta.grid, 'datum', dtxt, 'coastBand_m', band, ...
    'attribution', opts.Attribution, 'seaFraction', mean(seaCop(:)), 'approxFraction', mean(approx(:)), 'coverage', cover);
site.attribution = [site.attribution(:); "Bathymetry: " + opts.Attribution];
site = sitetwin.internal.recordStep(site, "addBathymetry", opts);
end

function [S, meta] = readFile(f, variable, bb)
[~, ~, ext] = fileparts(f);
meta = struct('cell_m', [NaN NaN], 'datum', "", 'grid', "");
switch lower(ext)
    case {'.nc', '.nc4', '.cdf'}
        info = ncinfo(f);
        vars = string({info.Variables.Name});
        dimsOf = @(v) string({info.Variables(vars == v).Dimensions.Name});
        if variable == ""
            for c = ["elevation" "z" "Band1" "height" "topo" "bathymetry"]
                if any(vars == c), variable = c; break, end
            end
        end
        if variable == "" || ~any(vars == variable)
            error('sitetwin:addBathymetry:variable', 'No height variable found in %s (variables: %s). Use Variable=.', f, strjoin(vars, ', '));
        end
        latN = firstOf(vars, ["lat" "latitude" "y"]);  lonN = firstOf(vars, ["lon" "longitude" "x"]);
        if latN == "" || lonN == "", error('sitetwin:addBathymetry:variable', 'The file has no lat/lon variables (variables: %s).', strjoin(vars, ', ')); end
        la = double(ncread(f, latN));  lo = double(ncread(f, lonN));
        i0 = find(la >= bb(1), 1) - 1;  i1 = find(la <= bb(3), 1, 'last') + 1;
        j0 = find(lo >= bb(2), 1) - 1;  j1 = find(lo <= bb(4), 1, 'last') + 1;
        if isempty(i0) || isempty(i1) || isempty(j0) || isempty(j1), error('sitetwin:addLayer:outside', 'The file does not cover the site (lat %.3f..%.3f, lon %.3f..%.3f).', bb(1), bb(3), bb(2), bb(4)); end
        i0 = max(i0, 1);  i1 = min(i1, numel(la));  j0 = max(j0, 1);  j1 = min(j1, numel(lo));
        dn = dimsOf(variable);
        iLat = find(dn == latN, 1);  iLon = find(dn == lonN, 1);
        start = ones(1, numel(dn));  count = Inf(1, numel(dn));
        start(iLat) = i0;  count(iLat) = i1 - i0 + 1;  start(iLon) = j0;  count(iLon) = j1 - j0 + 1;
        A = double(squeeze(ncread(f, variable, start, count)));
        if iLon < iLat, A = A'; end                      % the file stores (lon, lat); rows must be latitude
        S = struct('Z', A, 'lat', la(i0:i1), 'lon', lo(j0:j1));
        for k = 1:numel(info.Attributes)
            if contains(lower(string(info.Attributes(k).Name)), ["vertical_datum" "vertical datum"]) && ischar(info.Attributes(k).Value) | isstring(info.Attributes(k).Value)
                meta.datum = string(info.Attributes(k).Value);
            end
        end
        ny = numel(S.lat);  nx = numel(S.lon);
    case {'.tif', '.tiff'}
        [A, R] = readgeoraster(f, 'OutputType', 'double');
        if ~isa(R, 'map.rasterref.GeographicCellsReference') && ~isa(R, 'map.rasterref.GeographicPostingsReference')
            error('sitetwin:addLayer:crs', 'The GeoTIFF is not in a geographic CRS (lat/lon degrees).');
        end
        [nr, nc] = size(A(:, :, 1));  A = A(:, :, 1);
        la = linspace(R.LatitudeLimits(1), R.LatitudeLimits(2), nr)';  lo = linspace(R.LongitudeLimits(1), R.LongitudeLimits(2), nc)';
        if isa(R, 'map.rasterref.GeographicCellsReference')
            la = R.LatitudeLimits(1) + diff(R.LatitudeLimits) / nr * ((1:nr)' - 0.5);  lo = R.LongitudeLimits(1) + diff(R.LongitudeLimits) / nc * ((1:nc)' - 0.5);
        end
        if R.ColumnsStartFrom == "north", la = flipud(la); end
        if R.RowsStartFrom == "east", lo = flipud(lo); end
        A(abs(A) > 1e5) = NaN;
        try                                              % a datum statement in the file's own description, if there is one
            tf = Tiff(f, 'r');  d = string(tf.getTag('ImageDescription'));  close(tf);
            if contains(d, ["datum" "EGM" "geoid" "mean sea level" "MSL"], 'IgnoreCase', true), meta.datum = "as written in the file: " + d; end
        catch
        end
        S = struct('Z', A, 'lat', la, 'lon', lo);
        ny = nr;  nx = nc;
    otherwise
        error('sitetwin:addBathymetry:file', 'Unsupported file type "%s" (use .nc or .tif).', ext);
end
ky = 111195;  cl = mean(S.lat);
meta.cell_m = [abs(S.lat(end) - S.lat(1)) / max(ny - 1, 1) * ky, abs(S.lon(end) - S.lon(1)) / max(nx - 1, 1) * ky * cosd(cl)];
meta.grid = sprintf('%d x %d values in the used window', ny, nx);
end

function n = firstOf(vars, cands)
n = "";
for c = cands, if any(vars == c), n = c; return, end, end
end

function n = fileNameOnly(f)
[~, a, b] = fileparts(f);  n = char(string(a) + string(b));
end
