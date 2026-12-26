function export_grids(cacheDir, outDir)
%EXPORT_GRIDS  Study of terrain above 50 degrees: write the grids made by sitetwin.terrain for three places so that compare_rasterio.py can read the same tiles independently.
%   cacheDir: folder with the Copernicus tiles (downloaded if missing). outDir: folder for the grid files (outside the repository).
arguments
    cacheDir (1,1) string
    outDir (1,1) string
end
if ~isfolder(outDir), mkdir(outDir); end
P = {"band50_60", [55.20 10.20 55.23 10.23]; "band70_80", [78.50 15.50 78.53 15.53]; "band80_85_south", [-80.60 40.50 -80.57 40.53]; "band85_90_south", [-85.60 40.50 -85.57 40.53]; "join_49_50", [49.98 10.98 50.02 11.02]};
for k = 1:size(P, 1)
    t = sitetwin.terrain(P{k,2}, CacheDir=cacheDir, Verbose=false, MarginDeg=0.002, RoadSearchM=10);
    f = fopen(fullfile(outDir, P{k,1} + ".bin"), 'w');  fwrite(f, t.Z.', 'single');  fclose(f);
    writetable(table(size(t.Z, 1), size(t.Z, 2), t.lat(1), t.lon(1), 'VariableNames', ["rows" "cols" "lat0" "lon0"]), fullfile(outDir, P{k,1} + ".csv"));
    fprintf('%s: %d x %d, native east-west step %s arc-seconds\n', P{k,1}, size(t.Z, 1), size(t.Z, 2), mat2str(unique(t.native_dlon_deg)' * 3600));
end
end
