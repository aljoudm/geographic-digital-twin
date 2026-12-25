# Compute streams

**You need:** a site. No internet. **You get:** `site.streams` with the channel lines and the layer `upstream_area_km2`.

```matlab
site = sitetwin.addStreams(site);
fprintf("%d channel cells, %.1f km of channel\n", site.streams.nChannelCells, site.streams.length_km);
f = sitetwin.view3d(site);
```

Streams are computed from the terrain by flow accumulation. They are not observed. Small or man-made channels can be missing, and a dry valley that OpenStreetMap does not map can still be a real stream. A cell is a channel when more than `Threshold` square kilometres drain through it (default 0.5; `sitetwin.addStreams(site, Threshold=0.2)`).

See `help sitetwin.addStreams`.
