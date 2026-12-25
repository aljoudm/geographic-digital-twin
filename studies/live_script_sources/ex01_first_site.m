%[text] # My first site
%[text] Question: how do I get a site that I can look at, measure and export in one minute?
%[text] The first step needs no internet and no download. `sitetwin.demo` makes an artificial site by code. It is not a real place.
site = sitetwin.demo();
disp(fieldnames(site)')
%%
%[text] ## Look at it
f = sitetwin.view3d(site);
%%
%[text] ## Measure it
r = sitetwin.length3d(site);
fprintf("Boundary: %.0f m on the map, %.0f m over the ground.\n", r.map_length_m, r.length3d_m);
%%
%[text] ## A real place
%[text] Give a point as [latitude longitude] in degrees and a radius in metres. The terrain tiles and the roads are downloaded once. The first build can take a few minutes; the next one takes seconds.
site = sitetwin.build(Center=[24.94 45.99], Radius=3000);   % needs: internet
f = sitetwin.view3d(site, Style="data", ColorBy="slope_deg");   % needs: internet
%[text] Everything that works on the demo site works on the real site.
