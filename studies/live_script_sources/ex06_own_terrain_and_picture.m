%[text] # Use my own terrain and my own picture
%[text] Question: I have a height grid and an aerial picture of my site as files. How do I use them instead of the open data?
%[text] Both must be GeoTIFF files with a coordinate system. Here two files are written from the demo site, so that the example runs without internet. Use your own files in the same way.
demo = sitetwin.demo();  t = demo.terrain;
d = fullfile(tempdir, "sitetwin_own_files");  if ~isfolder(d), mkdir(d); end
R = georefcells([min(t.lat) max(t.lat)] + [-1 1] * 7.5e-5, [min(t.lon) max(t.lon)] + [-1 1] * 7.5e-5, size(t.Z), ColumnsStartFrom="north", RowsStartFrom="west");
terrainFile = fullfile(d, "terrain.tif");  geotiffwrite(terrainFile, flipud(t.Z), R);
g = double(t.Z);  g = (g - min(g(:))) / (max(g(:)) - min(g(:)));
pic = uint8(255 * cat(3, 0.4 + 0.4 * g, 0.5 + 0.3 * g, 0.3 + 0.2 * g));
pictureFile = fullfile(d, "picture.tif");  geotiffwrite(pictureFile, flipud(pic), R);
roadsFile = fullfile(d, "no_roads.json");  fid = fopen(roadsFile, "w");  fwrite(fid, '{"elements":[]}');  fclose(fid);
%%
%[text] ## Build with your terrain
site = sitetwin.build(Center=[0 0], Radius=1500, RoadsFile=roadsFile, Verbose=false, ...
    TerrainOptions={'TerrainFile', terrainFile, 'MarginDeg', 0.002, 'TerrainAttribution', "Terrain: made-up file"});
%[text] The terrain grid is the grid of your file. `RoadsFile` gives roads from a saved OpenStreetMap answer; an empty answer means no roads.
%%
%[text] ## Add your picture
site = sitetwin.addImagery(site, File=pictureFile, Attribution="Imagery: made-up picture", Licence="made up for this example");
f = sitetwin.view3d(site);
%[text] A file without a coordinate system, at the wrong place or covering only part of the site is refused with a message. Your credit text is printed on every figure.
