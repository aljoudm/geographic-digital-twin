%EX_PROOF_OPTION2  Proof for option 2 (your own, finer files) on a public natural landmark with a cliff where BOTH free sub-metre aerial imagery (NAIP) and a
%   1 m terrain model (USGS 3DEP lidar) exist: El Capitan, Yosemite National Park, California (granite wall, about 900 m high).
%   Option 1 = the free global data (Sentinel-2 10 m, Copernicus DEM 30 m). Option 2 = NAIP 0.6 m + 3DEP 1 m through addImagery(File=...) and TerrainFile.
%   Downloads about 100 MB once into proofDir (outside the repository, nothing is committed). Output: figures/proof_option1_site.mat, proof_option2_site.mat.
%   Credits: "Imagery: USDA National Agriculture Imagery Program (NAIP), via the USGS National Map. Terrain: USGS 3D Elevation Program (3DEP), lidar DEM."
%   Both datasets are US Government works in the public domain (USGS asks for credit). A satellite or aerial picture looks straight down: the cliff FACE itself is
%   not in it (the texture on a near-vertical wall is stretched ground colour), and the lidar DEM resolves the wall only as far as its 1 m grid allows.
here = fileparts(mfilename('fullpath'));  root = fileparts(fileparts(here));  addpath(fullfile(root, 'toolbox'));  addpath(here);
fig = fullfile(root, 'figures');  if ~isfolder(fig), mkdir(fig); end
if ~exist('proofDir', 'var'), proofDir = fullfile(tempdir, 'sitetwin_proof'); end
cacheDir = fullfile(tempdir, 'sitetwin_cache');
C = [37.7310 -119.6370];  Rad = 600;
[demF, orthoF] = fetch_us_open_data([37.7195 -119.6510 37.7425 -119.6230], proofDir, "el_capitan");
credit = "Imagery: USDA National Agriculture Imagery Program (NAIP), 2022, via the USGS National Map (public domain). Terrain: USGS 3D Elevation Program (3DEP), 1 m lidar DEM (public domain).";
% ---- option 1: free global data
s1 = sitetwin.build('Center', C, 'Radius', Rad, 'RoadSearchM', 500, 'RoadClasses', "all", 'CacheDir', cacheDir, 'MarginDeg', 0.0045);
s1 = sitetwin.addImagery(s1, Provider="sentinel2", CacheDir=cacheDir, Verbose=false);
sitetwin.save(s1, fullfile(fig, 'proof_option1_site.mat'));
% ---- option 2: your own files, same boundary
s2 = sitetwin.build('Center', C, 'Radius', Rad, 'RoadSearchM', 500, 'RoadClasses', "all", 'CacheDir', cacheDir, 'MarginDeg', 0.0045, ...
    'TerrainOptions', {'TerrainFile', demF, 'TerrainAttribution', "Terrain: USGS 3D Elevation Program (3DEP), 1 m lidar DEM (public domain)."});
s2 = sitetwin.addImagery(s2, File=orthoF, Attribution="Imagery: USDA National Agriculture Imagery Program (NAIP), 2022, via the USGS National Map (public domain).", Licence="public domain (US Government work)");
sitetwin.save(s2, fullfile(fig, 'proof_option2_site.mat'));
for k = 1:2
    s = {s1, s2};  s = s{k};  t = s.terrain;
    fprintf('option %d: terrain %dx%d, spacing %.2f m N-S, imagery %s %.2f m/pixel, height range %.0f..%.0f m\n', k, size(t.Z, 1), size(t.Z, 2), t.spacing_deg(1) * 111195, s.imagery.provider, s.imagery.mPerPixel, min(t.Z(:)), max(t.Z(:)));
end
