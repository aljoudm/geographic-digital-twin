"""Open the files written by sitetwin.export with ordinary Python tools and check the position.
Usage: python python_check.py <folder with site.geojson, elevation_m.tif>
The site is the artificial site made by sitetwin.demo (latitude 0, longitude 0)."""
import json, sys, math
from pathlib import Path

folder = Path(sys.argv[1])
g = json.loads((folder / "site.geojson").read_text(encoding="utf-8"))
assert g["type"] == "FeatureCollection", g["type"]
route = [f for f in g["features"] if f["properties"]["kind"] == "route"][0]["geometry"]["coordinates"]
lons = [c[0] for c in route]; lats = [c[1] for c in route]
# the boundary is a circle of 1500 m radius around (0, 0): every route point lies within 1500 m of it
r = max(math.hypot(lo * 111195.0, la * 111195.0) for lo, la in zip(lons, lats))
assert 1400 < r < 1520, f"route radius {r:.0f} m (expected about 1500 m): longitude and latitude in the wrong order or wrong place"
print(f"GeoJSON ok: {len(route)} route points, farthest {r:.0f} m from the centre")

import rasterio
with rasterio.open(folder / "elevation_m.tif") as src:
    assert src.crs is not None and src.crs.to_epsg() == 4326, src.crs
    b = src.bounds
    assert abs(b.left + 0.0406) < 1e-3 and abs(b.right - 0.0406) < 1e-3 and abs(b.bottom + 0.0406) < 1e-3 and abs(b.top - 0.0406) < 1e-3, b
    a = src.read(1)
    # height at the centre of the site, read through the position: compare with the value MATLAB wrote in expected_centre.txt
    row, col = src.index(0.0, 0.0)
    h = float(a[row, col])
exp = float((folder / "expected_centre.txt").read_text().strip())
assert abs(h - exp) < 1e-3, f"height at (0,0): {h} against {exp}"
print(f"GeoTIFF ok: EPSG 4326, bounds {tuple(round(v, 4) for v in b)}, height at the centre {h:.2f} m")
