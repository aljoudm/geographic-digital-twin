# Data sources, licences and limits

- Land cover (optional): ESA WorldCover 2021 v200, CC BY 4.0, credit printed on figures and in the viewer.
- Buildings (optional): OpenStreetMap contributors, ODbL.
| Data | Source | Licence / condition |
|---|---|---|
| Terrain | Copernicus DEM GLO-30, AWS Open Data | free, keep the Copernicus attribution (printed on every figure) |
| Roads | OpenStreetMap contributors | ODbL, keep the attribution |
| Imagery (what a call without `Provider` gives) | Sentinel-2 cloudless 2016 by EOX IT Services GmbH, contains modified Copernicus Sentinel data 2016 | CC BY 4.0 |
| Imagery (`Provider="sentinel2"`: the recent scene, used where the default image source paragraph says so) | One Sentinel-2 L2A scene (bands B04, B03, B02) read from the AWS Open Data archive through the Earth Search catalogue; the scene date is printed in the credit: "Contains modified Copernicus Sentinel data <year>" | free, full and open (Sentinel Data Legal Notice) |
| Imagery (optional, own key, browser only) | Online viewer tile providers, for example Esri with the user's own key | the provider's terms and prices apply; not stored in site files |
| Viewer | Three.js r147 | MIT (`resources/viewer/LICENSE_three.txt`) |

Satellite imagery and terrain tiles are never committed to this repository. The toolbox itself is MIT licensed
(see `license.txt`).


## What it can and cannot do

Everything works by default with free, open data and no account or key. Your own files and an outside provider are options.

| | 1. Open data (default) | 2. Your own files | 3. Outside provider (your own key, viewer only) |
|---|---|---|---|
| What you need | nothing (internet to download once) | a georeferenced image (for example an aerial orthophoto) and, if you have one, a terrain GeoTIFF | your own key from the provider, pasted into the page |
| Detail | image 10 m per pixel (Sentinel-2; see the line below the table), terrain 30 m (Copernicus DEM) | whatever your files have, down to 1 m or finer | what the provider serves |
| Internet | to download once, then offline | offline | needed every time the page is used |
| Licence | open licences, credit is printed on every picture (Sentinel-2, Copernicus DEM, OpenStreetMap ODbL, ESA WorldCover CC BY 4.0) | yours: you give the credit text and it is printed | the provider's terms and prices apply; these images are not saved in site files or exports |
| Limits | smooth cliffs, coarse pixels | covers only the place of your files; clear errors if the place, the coordinate system or the coverage do not fit | off by default; without a key the page says what is missing and shows the open imagery |

**Default image source.** The image is Sentinel-2 at 10 m. A call without `Provider` uses the EOX cloudless Sentinel-2 mosaic (made from 2016 data); `Provider="sentinel2"` fetches one recent Sentinel-2 scene instead (its date is printed in the credit), and the examples `ex_imagery_s2`, `ex_proof_option2`, `site_c/ex_notional_layouts` and `site_c/ex_site_c_new_outlines` and the saved sites behind the review pictures and `NUMBERS.md` use that recent scene. The examples `ex_surface`, `ex_tuwaiq` (unless `provider="sentinel2"` is set before running it), `ex_coast`, `site_c/ex_site_c` and `site_c/ex_site_c_outlines` use the EOX mosaic.

What it cannot do:

- 30 m terrain smooths cliffs: a vertical wall becomes a steep slope over one or two cells, so its height and steepness are wrong.
- Satellites and aircraft look straight down: they do not see a cliff face. A picture taken from above is stretched on a steep wall by 1/cos(slope): 1.4 times at 45 degrees, 3.9 at 75 degrees, 11.5 at 85 degrees. Even with 0.5 m imagery and 1 m terrain (El Capitan, California: 0.6 m NAIP and 3DEP lidar) a granite wall shows stretched ground colour, and no blur or invented texture is added. On a place whose 95th-percentile slope is under 45 degrees the stretching stays below 1.4 times on at least 95 % of the ground.
- Buildings often have an assumed height (a warm colour marks them); OpenStreetMap only has a height where someone entered it.
- Streams are computed from the terrain (flow over the surface), not observed; small or man-made channels can be missing or wrong.
- Road data can be incomplete: OpenStreetMap is made by volunteers and some roads and tracks are missing.
- Fine open data (sub-metre images, 1 m terrain) exist only in some countries, for example the United States (NAIP and 3DEP); elsewhere use your own files.

The same text is in the viewer under the button "About the data" (it is read from `resources/about_data.md`).

## Copernicus DEM tile layout and latitude

Source: the data description of the public AWS copy of the Copernicus DEM (`readme.html` in the bucket `copernicus-dem-30m`), the Copernicus DEM Product Handbook (GEO1988-CopDEM-SPE-002) and the headers of real tiles read with rasterio and MATLAB.

| Latitude zone (degrees) | Longitude spacing | Columns | Rows |
|---|---|---|---|
| 0 to 50 | 1 arc-second | 3600 | 3600 |
| 50 to 60 | 1.5 arc-seconds | 2400 | 3600 |
| 60 to 70 | 2 arc-seconds | 1800 | 3600 |
| 70 to 80 | 3 arc-seconds | 1200 | 3600 |
| 80 to 85 | 5 arc-seconds | 720 | 3600 |
| 85 to 90 | 10 arc-seconds | 360 | 3600 |

Every tile is 1 by 1 degree, with samples at the tile's west edge and north edge and one sample step short of the east and south sides. The zone of a tile is the zone of its edge nearest to the equator. The toolbox reads each tile's real size and checks it against this table. Rows of a site that lie in a zone with wider columns are interpolated linearly along the row onto the 1 arc-second grid (linear: a tilted plane is returned exactly, and a cliff gets no overshoot, which a spline would give). Resampling does not add detail. The tested range is 86 degrees south to 86 degrees north; tiles exist only where there is land.

### Tiles that do not exist: sea, and land that is not released

Source: the same data description. Ocean areas have no tile in GLO-30 and GLO-90 ("one can assume height values equal to zero"). GLO-30 Public also lacks a small subset of land tiles that the programme has not released; GLO-90 has worldwide coverage. So the toolbox reads `tileList.txt` of both public buckets (kept in the cache folder, fetched again after 30 days): a tile missing in both lists is sea and is filled with 0 m (marked in `terrain.filled` and the layer `sea_filled`); a tile missing in GLO-30 but listed in GLO-90 is land and is never filled. In the lists of one day, 25 tiles were in GLO-90 only (all around 38 to 41 degrees north, 43 to 49 degrees east). If the lists cannot be read, the tile is not filled. See [Build a place at sea](../howto/place_at_sea.md).

## Other limits

(The limits of terrain, images, buildings, streams and roads are in the table above, "What it cannot do".)

- Road distance is exact for the roads that were downloaded. A road beyond the searched area is not seen, so
  such cells are flagged as upper bounds (`upper_bound`).
- Buildings and trees are part of the surface model. For finer terrain pass your own GeoTIFF (geographic CRS, north-up, no gaps):
  `sitetwin.terrain(..., TerrainFile="file.tif", TerrainAttribution="...")`.
- DEM tiles are supported from 86 degrees south to 86 degrees north, and not across the antimeridian (180th meridian). Above 50 degrees the east-west spacing of the source is 1.5 to 10 arc-seconds and the toolbox resamples it linearly onto the 1 arc-second grid: this does not add detail (`terrain.native_dlon_deg` keeps the real spacing). See [Copernicus tiles](data_sources.md#copernicus-dem-tile-layout-and-latitude).
- OpenStreetMap servers (Overpass) are sometimes busy; the toolbox retries, then builds the site without roads and
  warns. `RoadsFile` loads a saved Overpass answer for offline use.


## The three pictures in `images/`

`images/tuwaiq_cliff.jpg`, `images/red_sea_coast.jpg` and `images/fictional_layout.jpg` are finished pictures (below 300 KB each) made only from Sentinel-2 (a recent scene, not a mosaic of another provider) and Copernicus DEM GLO-30, with the layout, fence, roads and buildings of the third picture invented. The full credit is printed on each picture. Roads, where drawn, are OpenStreetMap (ODbL); no raw tiles and no data files are stored. The script is `studies/readme_pictures.m`.

Terms checked (the texts of the two documents were read on 2026-12-26):

- **Copernicus DEM GLO-30**, "Licence for Copernicus DEM instance COP-DEM-GLO-30-F Global 30m Full, Free & Open" (https://documentation.dataspace.copernicus.eu/APIs/SentinelHub/Data/DEM/resources/license/License-COPDEM-30.pdf). Article 4 grants worldwide, free rights of "reproduction", "distribution", "communication to the General Public" and "adaptation, modification and combination with other data and information". Article 6 asks for the notice "© DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA; all rights reserved", the form "produced using Copernicus WorldDEM-30 ..." for modified data, and the sentence "The organisations in charge of the Copernicus programme by law or by delegation do not incur any liability for any use of the Copernicus WorldDEM-30". The three pictures carry the first notice, and this page carries the disclaimer. A picture rendered from the heights is a modified use, so the notice in the pictures should be read together with this page.
- **Sentinel-2**, "Legal notice on the use of Copernicus Sentinel Data and Service Information" (https://sentinels.copernicus.eu/documents/247904/690755/Sentinel_Data_Legal_Notice). Users have "free, full and open access", including reproduction, distribution, communication to the public and adaptation. The notice for modified data is "Contain(s) modified Copernicus Sentinel data [year]"; the pictures print "Contains modified Copernicus Sentinel data 2026".

Disclaimer required by the DEM licence: The organisations in charge of the Copernicus programme by law or by delegation do not incur any liability for any use of the Copernicus WorldDEM-30. The same holds for the Sentinel data: they are provided without any express or implied warranty.

No picture in the repository comes from Esri, EOX or any other provider.
