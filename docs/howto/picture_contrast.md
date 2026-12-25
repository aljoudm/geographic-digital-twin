# Change the picture contrast

**You need:** a site with a picture and the internet (for the picture). **You get:** a flat, hazy picture stretched for display. This changes the picture only; no number changes.

```matlab
% needs: internet
site = sitetwin.addImagery(site, Contrast="strong");
```

To compare several places with the same stretch, fix the limits (luminance, 0 to 1):

```matlab
% needs: internet
site = sitetwin.addImagery(site, Contrast="strong", ContrastLimits=[0.278 0.927]);
```

The credit then says "Contrast enhanced for display". `site.imagery.contrast` holds the limits and the share of clipped values. Strong contrast can make dark places (sea, shadow) look black; look at the picture before you use it.

See `help sitetwin.addImagery`.
