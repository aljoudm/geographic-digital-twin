function [demFile, orthoFile, info] = fetch_us_open_data(bbox, outDir, name)
%FETCH_US_OPEN_DATA  Small box of free US data for the "option 2" proof: 1 m terrain (USGS 3DEP) and sub-metre aerial imagery (USDA NAIP),
%   both from the public USGS National Map image services (no account, no key). Nothing is committed; files go to outDir (outside the repository).
%   [demFile, orthoFile, info] = fetch_us_open_data([S W N E], outDir, "name")
%   Licences (recorded 2026-12): NAIP imagery and 3DEP elevation are US Government data in the public domain; USGS asks for credit:
%     "Imagery: USDA National Agriculture Imagery Program (NAIP), via the USGS National Map. Terrain: USGS 3D Elevation Program (3DEP), 1 m lidar DEM."
%   (USGS: https://www.usgs.gov/faqs/are-there-any-costs-or-restrictions-usage-data-downloaded-national-map , data.gov NAIP record: public domain label.)
%   Pixels are square in DEGREES (the service keeps the aspect ratio of the box): 1 m (3DEP) and 0.6 m (NAIP) north-south, about 20 % finer east-west.
%   Terrain is a lidar bare-earth DEM resampled by the service to that geographic grid; imagery is the newest NAIP at its own 0.6 m, resampled
%   bilinearly by the service to a geographic grid. Both are asked for exactly the box given.
arguments
    bbox (1,4) double
    outDir (1,1) string
    name (1,1) string
end
if ~isfolder(outDir), mkdir(outDir); end
ky = 111195;  kx = ky * cosd(mean(bbox([1 3])));
S = bbox(1);  W = bbox(2);  N = bbox(3);  E = bbox(4);
demFile = fullfile(outDir, name + "_3dep_1m.tif");  orthoFile = fullfile(outDir, name + "_naip.tif");
wo = weboptions('Timeout', 600, 'UserAgent', 'sitetwin-example');
info = struct('dem_pixels', [], 'ortho_pixels', [], 'bytes', 0);
if ~isfile(demFile)
    ny = round((N - S) * ky / 1);  nx = round(ny * (E - W) / (N - S));         % square pixels in degrees (the service keeps the aspect ratio): 1 m north-south
    fprintf('3DEP: %d x %d pixels (1 m north-south, %.2f m east-west; float32, about %.0f MB)\n', nx, ny, (E - W) * kx / nx, nx * ny * 4 / 1e6);
    u = sprintf(['https://elevation.nationalmap.gov/arcgis/rest/services/3DEPElevation/ImageServer/exportImage?bbox=%.7f,%.7f,%.7f,%.7f&bboxSR=4326&imageSR=4326' ...
        '&size=%d,%d&format=tiff&pixelType=F32&noData=-9999&interpolation=RSP_BilinearInterpolation&f=image'], W, S, E, N, nx, ny);
    websave(demFile, u, wo);
end
if ~isfile(orthoFile)
    px = 0.6;  nyT = round((N - S) * ky / px);  nxT = round(nyT * (E - W) / (N - S));
    fprintf('NAIP: %d x %d pixels (0.6 m north-south, %.2f m east-west; RGB, 4 requests)\n', nxT, nyT, (E - W) * kx / nxT);
    cx = round(linspace(0, nxT, 3));  cy = round(linspace(0, nyT, 3));  A = zeros(nyT, nxT, 3, 'uint8');
    for a = 1:2
        for b = 1:2
            w0 = W + (E - W) * cx(a) / nxT;  w1 = W + (E - W) * cx(a + 1) / nxT;  n1 = N - (N - S) * cy(b) / nyT;  n0 = N - (N - S) * cy(b + 1) / nyT;
            tf = [tempname '.png'];
            u = sprintf(['https://imagery.nationalmap.gov/arcgis/rest/services/USGSNAIPImagery/ImageServer/exportImage?bbox=%.7f,%.7f,%.7f,%.7f&bboxSR=4326&imageSR=4326' ...
                '&size=%d,%d&format=png&bandIds=0,1,2&interpolation=RSP_BilinearInterpolation&f=image'], w0, n0, w1, n1, cx(a + 1) - cx(a), cy(b + 1) - cy(b));
            websave(tf, u, wo);
            T = imread(tf);  delete(tf);
            if size(T, 3) > 3, T = T(:, :, 1:3); end
            A(cy(b) + 1:cy(b + 1), cx(a) + 1:cx(a + 1), :) = T;
        end
    end
    R = georefcells([S N], [W E], [nyT nxT], 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');
    geotiffwrite(orthoFile, A, R);
    info.ortho_pixels = [nyT nxT];
end
info.bytes = dir(demFile).bytes + dir(orthoFile).bytes;
fprintf('files: %s (%.1f MB), %s (%.1f MB)\n', demFile, dir(demFile).bytes / 1e6, orthoFile, dir(orthoFile).bytes / 1e6);
end
