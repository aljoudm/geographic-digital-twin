# Use my own boundary

**You need:** the corners of your site as latitude and longitude in degrees (WGS84), in the order along the edge. **You get:** a site whose boundary, route and layers follow your outline.

1. Write a CSV file with the columns `lat` and `lon`, one row per corner. A header is optional. The ring is closed for you.

```matlab
csv = fullfile(tempdir, "my_site.csv");
writetable(table([-0.009; -0.009; 0.009; 0.009], [-0.009; 0.009; 0.009; -0.009], VariableNames=["lat" "lon"]), csv);
```

2. Check the boundary alone. This needs no download.

```matlab
b = sitetwin.boundary(Boundary=csv);
fprintf("%.2f km around, %.2f km2 inside, %d corners\n", b.length_km, b.area_km2, b.nVertices);
```

3. Build the site. This downloads terrain and roads the first time.

```matlab
% needs: internet
site = sitetwin.build(Boundary=csv);
```

You can also give the corners as a matrix `[lat lon]`: `sitetwin.build(Boundary=[24.90 45.95; 24.90 46.00; 24.95 46.00; 24.95 45.95])`.

**If it stops with a message.** A boundary with fewer than three corners, a missing value, coordinates out of range (often latitude and longitude swapped: the message says so) or a ring that crosses itself is refused. If the corners are in order, the ring does not cross itself. The toolbox cannot tell swapped coordinates when both values are in range, so look at the area it prints.

See `help sitetwin.boundary`.
