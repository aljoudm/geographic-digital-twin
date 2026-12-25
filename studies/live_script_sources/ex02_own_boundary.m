%[text] # My own boundary
%[text] Question: how do I use the outline of my site?
%[text] A boundary is a table with the columns `lat` and `lon` in degrees, one row per corner. Here a file is written for a square of about 2 km.
csv = fullfile(tempdir, "my_boundary.csv");
writetable(table([-0.009; -0.009; 0.009; 0.009], [-0.009; 0.009; 0.009; -0.009], VariableNames=["lat" "lon"]), csv);
b = sitetwin.boundary(Boundary=csv);
fprintf("%.2f km around, %.2f km2 inside, %d corners.\n", b.length_km, b.area_km2, b.nVertices);
%%
%[text] ## Wrong input stops with a message
%[text] A ring that crosses itself, or coordinates that are out of range (for example latitude and longitude swapped), are refused:
try
    sitetwin.boundary(Boundary=[0 0; 0.01 0.01; 0 0.012; 0.01 0; 0.005 0.004]);
catch err
    disp(err.message)
end
try
    sitetwin.boundary(Center=[100 20], Radius=500);
catch err
    disp(err.message)
end
%%
%[text] ## Build the site
site = sitetwin.build(Boundary=csv);   % needs: internet
%[text] Use `sitetwin.build(Boundary=ring)` with a matrix `[lat lon]` if you have the corners in MATLAB already.
