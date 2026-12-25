# Use my own boundary

Write a CSV file with the columns `lat` and `lon` (degrees, one row per corner; a header is optional). The ring is closed for you.

```matlab
site = sitetwin.build(Boundary="my_site.csv");
disp(site.boundary.area_km2)
```

Or give the corners as a matrix `[lat lon]`:

```matlab
site = sitetwin.build(Boundary=[24.90 45.95; 24.90 46.00; 24.95 46.00; 24.95 45.95]);
```

Check the boundary alone, without any download: `b = sitetwin.boundary(Boundary="my_site.csv")` gives the length and the area.
