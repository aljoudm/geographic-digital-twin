function rows = check_terrain_sea()
%CHECK_TERRAIN_SEA  Tiles that are sea (no tile in Copernicus GLO-30): filling, marking, refusing, and a site with no land. Offline: tiles and tile lists are made up.
%   The official rule (GLO-90 has worldwide coverage; a tile missing in GLO-30 and in GLO-90 is sea; missing in GLO-30 only is unreleased land) is tested with
%   made-up copies of the two tile lists kept in the cache folder.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
cache = tempname;  mkdir(cache);  out = tempname;  mkdir(out);  c1 = onCleanup(@() cleanup(cache, out));
bad = "https://invalid.invalid";
d = 1/3600;
key = @(la, lo) sprintf('%s%02d_00_%s%03d_00_DEM', char('N' + 5 * (la < 0)), abs(la), char('E' + 18 * (lo < 0)), abs(lo));   % N/S, E/W letters
l30 = ["N25_00_E045_00_DEM"; "N55_00_E010_00_DEM"; "N40_00_E046_00_DEM"];
l90 = [l30; "N40_00_E045_00_DEM"; "N66_00_E030_00_DEM"];
writelines("Copernicus_DSM_COG_10_" + l30, fullfile(cache, "glo30_tileList.txt"));
writelines("Copernicus_DSM_COG_30_" + l90, fullfile(cache, "glo90_tileList.txt"));
fun = @(lat, lon) 100 + 300 * (lon - 45) + 200 * (lat - 25);
mkTile(cache, 25, 45, fun);
mkTile(cache, 55, 10, @(lat, lon) 50 + 100 * (lon - 10) + 400 * (lat - 55));

% 1 a site on land whose margin crosses into a sea tile (N25 E046 is in neither list)
lastwarn('');
t = sitetwin.terrain([25.5 45.9985 25.51 46.0015], BaseUrl=bad, CacheDir=cache, Verbose=false, MarginDeg=0.0005, RoadSearchM=1);
[~, wid] = lastwarn;
[LO, LA] = meshgrid(t.lon, t.lat);
want = LO >= 46 - 1e-9;
rows(end+1) = mkrow('sea: land site next to a sea tile gives a warning', 'sitetwin:terrain:seaFilled', wid, strcmp(wid, 'sitetwin:terrain:seaFilled'));
rows(end+1) = mkrow('sea: filled cells are exactly the cells in the sea tile', 'filled = (lon >= 46)', sprintf('%d of %d cells differ', nnz(t.filled ~= want), numel(want)), islogical(t.filled) && isequal(t.filled, want));
rows(end+1) = mkrow('sea: filled cells are 0 m, measured cells keep the tile values', '0 on filled, tile samples elsewhere', sprintf('%g', max(abs(double(t.Z(~want)) - fun(LA(~want), LO(~want))))), ...
    all(t.Z(want) == 0) && max(abs(double(t.Z(~want)) - fun(LA(~want), LO(~want)))) < 0.01);
rows(end+1) = mkrow('sea: filled tile is named in filled_tiles and not in tiles', 'N25 E046 filled; N25 E045 used', strjoin([t.filled_tiles; "|"; t.tiles], ' '), ...
    isequal(t.filled_tiles, "Copernicus_DSM_COG_10_N25_00_E046_00_DEM") && isequal(t.tiles, "Copernicus_DSM_COG_10_N25_00_E045_00_DEM") && t.nDownloaded == 0);
L = sitetwin.layers(t, []);
rows(end+1) = mkrow('sea: layer sea_filled marks the filled cells (unit 1)', 'layer equals the mask', sprintf('%s', strjoin(fieldnames(L)', ',')), isfield(L, 'sea_filled') && isequal(L.sea_filled.values, double(want)) && L.sea_filled.unit == "1");

% 2 the same in a zone with 2400 columns (resampled): the cell between the last land sample and the sea tile counts as filled
mkTile(cache, 55, 10, @(lat, lon) 50 + 100 * (lon - 10) + 400 * (lat - 55));
lastwarn('');
t2 = sitetwin.terrain([55.5 10.9985 55.51 11.0015], BaseUrl=bad, CacheDir=cache, Verbose=false, MarginDeg=0.0005, RoadSearchM=1);
[LO2, ~] = meshgrid(t2.lon, t2.lat);
st = 1 / 2400;
rows(end+1) = mkrow('sea: zone with 2400 columns, sea tile to the east', 'cells from the last land sample (lon >= 11 - 1/2400) are filled; land cells are not', sprintf('%d filled, %d cells with lon >= 11', nnz(t2.filled), nnz(LO2 >= 11 - st)), ...
    all(t2.filled(LO2 >= 11 - 1e-9)) && ~any(t2.filled(LO2 < 11 - st - 1e-9)) && all(t2.Z(LO2 >= 11 - 1e-9) == 0));

% 3 an area that is entirely sea (N10 E020 is in neither list)
rows(end+1) = expectError('sea: whole area is sea stops without the option', @() sitetwin.terrain([10.5 20.5 10.51 20.51], BaseUrl=bad, CacheDir=cache, Verbose=false), 'sitetwin:terrain:allSea');
t3 = sitetwin.terrain([10.5 20.5 10.51 20.51], BaseUrl=bad, CacheDir=cache, Verbose=false, AllowOpenSea=true);
rows(end+1) = mkrow('sea: AllowOpenSea gives a flat model at 0 m, every cell marked as filled', 'Z = 0, filled all true, no tile used', sprintf('%d cells, max |Z| %g, filled %d', numel(t3.Z), max(abs(t3.Z(:))), nnz(t3.filled)), ...
    all(t3.Z(:) == 0) && all(t3.filled(:)) && isempty(t3.tiles) && isscalar(t3.filled_tiles) && all(abs(diff(t3.lon) - d) < 1e-9));

% 4 a missing tile that is NOT sea: listed in GLO-90 (N40 E045), must stop
[msgId, msg] = errOf(@() sitetwin.terrain([40.5 45.5 40.51 45.51], BaseUrl=bad, CacheDir=cache, Verbose=false, AllowOpenSea=true));
rows(end+1) = mkrow('sea: a missing tile that is land (exists in GLO-90) is never filled, even with AllowOpenSea', 'error sitetwin:terrain:noTile saying it is land', msgId, strcmp(msgId, 'sitetwin:terrain:noTile') && contains(msg, 'does not release'));
% a land tile next to a sea tile in the same site must stop as well
msgId = errOf(@() sitetwin.terrain([40.5 45.995 40.51 46.005], BaseUrl=bad, CacheDir=cache, Verbose=false));
rows(end+1) = mkrow('sea: land site with one unreleased tile and one tile present stops', 'error sitetwin:terrain:noTile', msgId, strcmp(msgId, 'sitetwin:terrain:noTile'));
% 5 without the worldwide list it cannot be shown that the tile is sea: stop with the old message
delete(fullfile(cache, "glo90_tileList.txt"));
[msgId, msg] = errOf(@() sitetwin.terrain([10.5 20.5 10.51 20.51], BaseUrl=bad, CacheDir=cache, Verbose=false, AllowOpenSea=true));
rows(end+1) = mkrow('sea: sea cannot be shown (worldwide list unreadable): no filling', 'error sitetwin:terrain:noTile "could not be shown"', msgId, strcmp(msgId, 'sitetwin:terrain:noTile') && contains(msg, 'could not be shown'));
writelines("Copernicus_DSM_COG_30_" + l90, fullfile(cache, "glo90_tileList.txt"));

% 6 sites without sea are unchanged: no filled field, no sea_filled layer
t4 = sitetwin.terrain([25.5 45.5 25.51 45.51], BaseUrl=bad, CacheDir=cache, Verbose=false, MarginDeg=0.0005, RoadSearchM=1);
L4 = sitetwin.layers(t4, []);
rows(end+1) = mkrow('sea: a site with no filled tile has no filled field and no sea_filled layer', 'neither', sprintf('%d %d', isfield(t4, 'filled'), isfield(L4, 'sea_filled')), ~isfield(t4, 'filled') && ~isfield(L4, 'sea_filled') && ~isfield(t4, 'filled_tiles'));

% 7 the whole pipeline on a site with no land and no roads
s = sitetwin.build(Center=[10.5 20.5], Radius=500, CacheDir=cache, Verbose=false, Roads=false, TerrainOptions={'BaseUrl', bad, 'AllowOpenSea', true});
rows(end+1) = mkrow('sea: build with no land and no roads', 'boundary, terrain, layers (elevation_m, slope_deg, sea_filled), route', strjoin(fieldnames(s.layers)', ','), ...
    isequal(fieldnames(s.layers)', {'elevation_m', 'slope_deg', 'sea_filled'}) && height(s.route) > 10 && s.boundary.nVertices > 10);
rows(end+1) = mkrow('sea: slope of a flat sea surface is 0', 'slope_deg = 0 everywhere', sprintf('%g', max(s.layers.slope_deg.values(:))), all(s.layers.slope_deg.values(:) == 0));
r = sitetwin.length3d(s);
rows(end+1) = mkrow('sea: length over the ground follows the sea surface (equals the map length)', 'ratio 1', sprintf('%.12f', r.ratio), abs(r.ratio - 1) < 1e-12);
lastwarn('');
v = sitetwin.viewshed(s, [10.5 20.5], 2, 1000);
[~, wid] = lastwarn;
rows(end+1) = mkrow('sea: viewshed warns that filled cells are a flat sea surface', 'warning sitetwin:viewshed:seaFilled, note mentions it', wid, strcmp(wid, 'sitetwin:viewshed:seaFilled') && contains(v.note, 'sea level') && v.area_pct > 99);
lastwarn('');
s2 = sitetwin.addStreams(s);
[~, wid] = lastwarn;
rows(end+1) = mkrow('sea: streams are not drawn on filled cells', 'warning sitetwin:addStreams:seaFilled, NaN upstream area, no stream', wid, ...
    strcmp(wid, 'sitetwin:addStreams:seaFilled') && all(isnan(s2.layers.upstream_area_km2.values(:))) && s2.streams.nChannelCells == 0);
f1 = fullfile(out, 'sea.geojson');  f2 = fullfile(out, 'sea.csv');  f3 = fullfile(out, 'sea_filled.tif');
sitetwin.export(s, f1);  sitetwin.export(s, f2);  sitetwin.export(s, f3, Layer="sea_filled");
A = readgeoraster(f3);
rows(end+1) = mkrow('sea: exports work with no land (GeoJSON, CSV, GeoTIFF of the sea_filled layer)', 'files written, tif all 1', sprintf('%d %d tif %g', isfile(f1), isfile(f2), min(A(:))), isfile(f1) && isfile(f2) && all(A(:) == 1));
fig = sitetwin.view3d(s, Visible=false);
rows(end+1) = mkrow('sea: 3D figure of a flat sea', 'a figure is made', class(fig), ~isempty(fig));
if ishghandle(fig), close(fig); end
vo = sitetwin.viewer(s, Mode="none", File=fullfile(out, 'v.html'));
rows(end+1) = mkrow('sea: viewer page written', 'file exists', sprintf('%d', isfile(fullfile(out, 'v.html'))), isfile(fullfile(out, 'v.html')));
s3 = sitetwin.load(sitetwin.save(s, fullfile(out, 's.mat')));
rows(end+1) = mkrow('sea: save and load keep the filled mask', 'identical mask', sprintf('%d', isequal(s3.terrain.filled, s.terrain.filled)), isequal(s3.terrain.filled, s.terrain.filled));

% 8 depth from a user's file on a site with no land (made-up file: depth 100 m at lon 20.4 growing 1000 m per degree east)
lat = linspace(10.6, 10.4, 21)';  lon = linspace(20.4, 20.6, 21);
[LOb, ~] = meshgrid(lon, lat);
Zb = single(-(100 + 1000 * (LOb - 20.4)));
Rb = georefpostings([10.4 10.6], [20.4 20.6], size(Zb), 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
Rb.GeographicCRS = geocrs(4326);
fb = fullfile(out, 'bathy.tif');  geotiffwrite(fb, Zb, Rb);
lastwarn('');
sb = sitetwin.addBathymetry(s, File=fb, Attribution="made-up test file");
[LOs, ~] = meshgrid(sb.terrain.lon, sb.terrain.lat);
dep = sb.layers.seabed_depth_m.values;
rows(end+1) = mkrow('sea: addBathymetry on a site with no land gives the depth of the file on every cell', 'depth = 100 + 1000*(lon - 20.4) within 1 m, no NaN', sprintf('max difference %.3g m, %d NaN', max(abs(dep(:) - (100 + 1000 * (LOs(:) - 20.4)))), nnz(isnan(dep))), ...
    ~any(isnan(dep(:))) && max(abs(dep(:) - (100 + 1000 * (LOs(:) - 20.4)))) < 1);
rows(end+1) = mkrow('sea: sea_filled stays in the layers after addBathymetry; terrain is not changed', 'Z still 0', sprintf('%d', all(sb.terrain.Z(:) == 0)), isfield(sb.layers, 'sea_filled') && all(sb.terrain.Z(:) == 0));
end

function [id, msg] = errOf(fn)
id = '';  msg = '';
try, fn(); catch err, id = err.identifier;  msg = err.message; end
end

function cleanup(varargin)
for k = 1:numel(varargin), if isfolder(varargin{k}), rmdir(varargin{k}, 's'); end, end
end

function r = expectError(name, fn, id)
try
    fn();
    r = mkrow(name, "error " + id, "no error", false);
catch err
    r = mkrow(name, "error " + id, err.identifier, strcmp(err.identifier, id));
end
end
