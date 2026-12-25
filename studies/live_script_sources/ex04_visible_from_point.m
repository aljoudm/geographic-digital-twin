%[text] # What is visible from a point?
%[text] Question: which part of the site can be seen from a point, with the eye 10 m above the ground?
site = sitetwin.demo();
v = sitetwin.viewshed(site, [0 0], EyeHeightM=10, RangeM=1200);
fprintf("%.1f %% of the site is visible; %.1f %% of the site is within range.\n", v.area_pct, v.area_in_range_pct);
%[text] The difference is hidden by the terrain, not by distance.
%%
%[text] ## Show it
[~, site2] = sitetwin.viewshed(site, [0 0], EyeHeightM=10, RangeM=1200);
f = sitetwin.view3d(site2, Style="data", ColorBy="visible_count", Points=[0 0], PointLabels="observer");
%%
%[text] ## Several points
v2 = sitetwin.viewshed(site, [0 0; 0.008 0.008], EyeHeightM=[10; 5], RangeM=1200);
fprintf("Two points together see %.1f %% of the site.\n", v2.area_pct);
%[text] The terrain is a 30 m surface model in a real site: walls, fences and small relief are not in it.
