# Compute streams

```matlab
site = sitetwin.addStreams(site);
f = sitetwin.view3d(site);
```

Streams are computed from the 30 m terrain by flow accumulation. They are not observed. Small or man-made channels can be missing and a dry valley that OpenStreetMap does not map can still be a real stream. `site.streams.nChannelCells` is the number of channel cells. See `help sitetwin.addStreams` for the threshold options.
