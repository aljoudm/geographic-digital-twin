function check_other_functions(cacheDir, outFile)
%CHECK_OTHER_FUNCTIONS  Run the functions that may assume low latitudes on real sites above 50 degrees and report what each gave (needs internet).
%   Places: three in the north (58, 59.5 and 72 degrees) and one in the south (52 degrees). Uses the places of Study 1 (second run).
arguments
    cacheDir (1,1) string
    outFile (1,1) string = ""
end
P = {"hl03", 58.0045, -97.5473; "coast05", 59.4999, 24.9287; "coast03", 72.1117, -89.7964; "hl07", -52.1092, -70.7014};
steps = ["build" "layers" "length3d" "viewshed" "addStreams" "addLandcover" "addImagery eox" "addImagery sentinel2" "view3d" "viewer" "export"];
R = strings(0, 4);
for k = 1:size(P, 1)
    id = P{k,1};  site = [];
    for s = steps
        msg = "ok";
        try
            switch s
                case "build", site = sitetwin.build(Center=[P{k,2} P{k,3}], Radius=1500, CacheDir=cacheDir, Verbose=false);
                case "layers", sitetwin.layers(site.terrain, site.roads);
                case "length3d", r = sitetwin.length3d(site, "route");  msg = sprintf("ratio %.4f", r.ratio);
                case "viewshed", v = sitetwin.viewshed(site, [P{k,2} P{k,3}], 2, 1000);  msg = sprintf("%.1f %% visible", v.area_pct);
                case "addStreams", site = sitetwin.addStreams(site);
                case "addLandcover", site = sitetwin.addLandcover(site, CacheDir=cacheDir, Verbose=false);  msg = strjoin(fieldnames(site.layers)', ',');
                case "addImagery eox", s1 = sitetwin.addImagery(site, Provider="eox", CacheDir=cacheDir, Verbose=false);  msg = "picture " + mat2str(size(s1.imagery.rgb, 1:2));
                case "addImagery sentinel2", s2 = sitetwin.addImagery(site, Provider="sentinel2", CacheDir=cacheDir, Verbose=false);  msg = "picture " + mat2str(size(s2.imagery.rgb, 1:2));
                case "view3d", f = sitetwin.view3d(site, Visible=false);  close(f);
                case "viewer", sitetwin.viewer(site, Mode="none", File=fullfile(tempdir, "hl_viewer.html"));
                case "export", sitetwin.export(site, fullfile(tempdir, "hl.geojson"));  sitetwin.export(site, fullfile(tempdir, "hl.tif"), Layer="elevation_m");
            end
        catch err
            msg = "ERROR " + string(err.identifier) + ": " + strtok(string(err.message), newline);
        end
        R(end+1, :) = [id, string(P{k,2}), s, msg]; %#ok<AGROW>
        fprintf('%s %s: %s\n', id, s, msg);
        pause(5);
    end
end
if outFile ~= "", writetable(array2table(R, 'VariableNames', ["place" "lat" "function" "result"]), outFile); end
end
