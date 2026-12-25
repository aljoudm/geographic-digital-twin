Everything works by default with free, open data and no account or key. Your own files and an outside provider are options.

| | 1. Open data (default) | 2. Your own files | 3. Outside provider (your own key, viewer only) |
|---|---|---|---|
| What you need | nothing (internet to download once) | a georeferenced image (for example an aerial orthophoto) and, if you have one, a terrain GeoTIFF | your own key from the provider, pasted into the page |
| Detail | image 10 m per pixel (Sentinel-2; see the line below the table), terrain 30 m (Copernicus DEM) | whatever your files have, down to 1 m or finer | what the provider serves |
| Internet | to download once, then offline | offline | needed every time the page is used |
| Licence | open licences, credit is printed on every picture (Sentinel-2, Copernicus DEM, OpenStreetMap ODbL, ESA WorldCover CC BY 4.0) | yours: you give the credit text and it is printed | the provider's terms and prices apply; these images are not saved in site files or exports |
| Limits | smooth cliffs, coarse pixels | covers only the place of your files; clear errors if the place, the coordinate system or the coverage do not fit | off by default; without a key the page says what is missing and shows the open imagery |

**Default image source.** The image is Sentinel-2 at 10 m. A call without `Provider` uses the EOX cloudless Sentinel-2 mosaic (made from 2016 data); `Provider="sentinel2"` fetches one recent Sentinel-2 scene instead (its date is printed in the credit), and every example and figure in this repository uses that recent scene.

What it cannot do:

- 30 m terrain smooths cliffs: a vertical wall becomes a steep slope over one or two cells, so its height and steepness are wrong.
- Satellites and aircraft look straight down: they do not see a cliff face. A picture taken from above is stretched on a steep wall by 1/cos(slope): 1.4 times at 45 degrees, 3.9 at 75 degrees, 11.5 at 85 degrees. Even with 0.5 m imagery and 1 m terrain (El Capitan, California: 0.6 m NAIP and 3DEP lidar) a granite wall shows stretched ground colour, and no blur or invented texture is added. Places with a 95th-percentile slope under 45 degrees look right.
- Buildings often have an assumed height (a warm colour marks them); OpenStreetMap only has a height where someone entered it.
- Streams are computed from the terrain (flow over the surface), not observed; small or man-made channels can be missing or wrong.
- Road data can be incomplete: OpenStreetMap is made by volunteers and some roads and tracks are missing.
- Fine open data (sub-metre images, 1 m terrain) exist only in some countries, for example the United States (NAIP and 3DEP); elsewhere use your own files.
