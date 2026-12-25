function write_python_inputs(folder)
%WRITE_PYTHON_INPUTS  Write the demo site as GeoJSON and GeoTIFF (and the height at its centre) for tests/python_check.py.
if ~isfolder(folder), mkdir(folder); end
site = sitetwin.demo();
sitetwin.export(site, fullfile(folder, 'site.geojson'), Overwrite=true);
sitetwin.export(site, fullfile(folder, 'elevation_m.tif'), Layer="elevation_m", Overwrite=true);
t = site.terrain;
h = interp2(t.lon, t.lat(:), double(t.Z), 0, 0);
fid = fopen(fullfile(folder, 'expected_centre.txt'), 'w');  fprintf(fid, '%.6f\n', h);  fclose(fid);
end
