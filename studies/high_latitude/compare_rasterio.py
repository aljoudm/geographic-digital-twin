"""Independent check of sitetwin.terrain above 50 degrees: read the same Copernicus tiles with rasterio (GDAL),
interpolate along the rows with numpy, and compare with the grid that MATLAB wrote.
Usage: python compare_rasterio.py <tile folder> <grid folder>"""
import csv, glob, os, sys
import numpy as np
import rasterio

tiles, grids = sys.argv[1], sys.argv[2]
d = 1 / 3600
def tile_path(lat_t, lon_t):
    ns = 'N' if lat_t >= 0 else 'S'; ew = 'E' if lon_t >= 0 else 'W'
    n = 'Copernicus_DSM_COG_10_%s%02d_00_%s%03d_00_DEM' % (ns, abs(lat_t), ew, abs(lon_t))
    return os.path.join(tiles, n + '.tif')
worst = {}
for csvf in sorted(glob.glob(os.path.join(grids, '*.csv'))):
    name = os.path.basename(csvf)[:-4]
    row = next(csv.DictReader(open(csvf)))
    rows, cols, lat0, lon0 = int(row['rows']), int(row['cols']), float(row['lat0']), float(row['lon0'])
    Z = np.fromfile(os.path.join(grids, name + '.bin'), dtype='<f4').reshape(rows, cols)
    ref = np.full((rows, cols), np.nan)
    for i in range(rows):
        lat = lat0 - i * d
        lat_t = int(np.floor(lat - d / 2 + 1e-9)) if abs(lat - round(lat)) > 1e-9 else int(round(lat)) - 1
        lons = lon0 + np.arange(cols) * d
        for lon_t in sorted(set(np.floor(lons + 1e-9).astype(int))):
            pass
        # posts of the row: tiles lon_t and the next one (first post)
        lt = sorted(set(np.floor(lons + 1e-9).astype(int))) 
        posts, vals = [], []
        for L in list(lt) + [lt[-1] + 1]:
            p = tile_path(lat_t, L)
            if not os.path.isfile(p): continue
            with rasterio.open(p) as s:
                r = int(round((lat_t + 1 - lat) / d))
                a = s.read(1, window=((r, r + 1), (0, s.width)))[0].astype(float)
                posts.append(L + np.arange(s.width) / s.width); vals.append(a)
        posts = np.concatenate(posts); vals = np.concatenate(vals)
        ref[i] = np.interp(lons, posts, vals)
    diff = np.abs(ref - Z)
    worst[name] = float(np.nanmax(diff))
    print('%s: %d x %d cells, largest difference %.6g m, cells compared %d' % (name, rows, cols, worst[name], np.isfinite(diff).sum()))
print('largest over all places: %.6g m' % max(worst.values()))
