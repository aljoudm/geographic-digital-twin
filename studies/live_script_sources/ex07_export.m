%[text] # Export to other programs
%[text] Question: how do I give the boundary and the route to QGIS, to a GIS in Python or to another simulation?
site = sitetwin.demo();
d = fullfile(tempdir, "sitetwin_export");  if ~isfolder(d), mkdir(d); end
info = sitetwin.export(site, fullfile(d, "site.geojson"), Overwrite=true);
disp(info)
sitetwin.export(site, fullfile(d, "site.kml"), Overwrite=true);
%%
%[text] ## Your own points
pts = table([0; 0.004], [0; 0.004], ["gate"; "tower"], VariableNames=["lat" "lon" "name"]);
sitetwin.export(site, fullfile(d, "site_points.geojson"), Points=pts, Overwrite=true);
%%
%[text] ## Read it back
g = readgeotable(fullfile(d, "site_points.geojson"));
disp(g.Properties.VariableNames)
disp(height(g))
%%
%[text] ## Tables
%[text] The route is a table. A CSV file opens in a spreadsheet and in every other program:
writetable(site.route, fullfile(d, "route.csv"));
%[text] The whole site, for MATLAB: `sitetwin.save(site, "site.mat")`.
