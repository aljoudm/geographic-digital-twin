%[text] # How long is the fence over the ground?
%[text] Question: a map gives the length of a fence as if the ground were flat. How much longer is it over the hills?
site = sitetwin.demo();
r = sitetwin.length3d(site);
fprintf("Map: %.1f m. Over the ground: %.1f m. Ratio %.4f.\n", r.map_length_m, r.length3d_m, r.ratio);
%[text] The ground length is at least as long as the map length. The terrain has 30 m cells in a real site, so small relief is smoothed and the true length is at least this value.
%%
%[text] ## A finer step
%[text] The line is cut into pieces of `Step` metres. A finer step never makes the ground length shorter.
for step = [40 20 10 5]
    fprintf("Step %2d m: %.2f m\n", step, sitetwin.length3d(site, Step=step).length3d_m);
end
%%
%[text] ## Any line
%[text] A line of your own, as `[lat lon]` rows:
line = [-0.01 -0.01; 0 0; 0.01 0.012];
r2 = sitetwin.length3d(site, line);
fprintf("Your line: %.1f m on the map, %.1f m over the ground.\n", r2.map_length_m, r2.length3d_m);
plot(r2.s_m, r2.elev_m); xlabel("distance along the line [m]"); ylabel("height [m]"); title("Profile of the line");
