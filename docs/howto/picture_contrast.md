# Change the picture contrast

The picture on a figure is natural by default. For a flat, hazy picture you can stretch the contrast. This changes the picture only; no number changes.

```matlab
site = sitetwin.addImagery(site, Contrast="strong");
```

To compare several places with the same stretch, fix the limits (luminance, 0 to 1):

```matlab
site = sitetwin.addImagery(site, Contrast="strong", ContrastLimits=[0.278 0.927]);
```

The credit then says "Contrast enhanced for display". `site.imagery.contrast` holds the limits and the share of clipped values. Strong contrast can make dark places (sea, shadow) look black; look at the picture before you use it.
