function site = addImagery(site, opts)
%ADDIMAGERY  Download satellite imagery for a site and store it in site.imagery (so that save/load keep it).
%   site = sitetwin.addImagery(site)                    open imagery (Sentinel-2 cloudless, CC BY 4.0)
%   site = sitetwin.addImagery(site, Provider="sentinel2")   one recent cloud-free Sentinel-2 scene at 10 m (falls back to EOX)
%   site = sitetwin.addImagery(site, Provider="esri")   see the notes in sitetwin.imagery
%   site = sitetwin.addImagery(site, Provider="none")   remove the imagery
%   If the download fails a warning is given and site.imagery stays empty.
arguments
    site (1,1) struct
    opts.Provider (1,1) string {mustBeMember(opts.Provider, ["eox" "esri" "sentinel2" "none"])} = "eox"
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.MetresPerPixel (1,1) double = NaN
    opts.Verbose (1,1) logical = true
end
if opts.Provider == "none"
    site.imagery = [];
    a = string(site.attribution(:));  site.attribution = a(~startsWith(a, "Imagery:"));
    return
end
im = sitetwin.imagery(site.terrain, Provider=opts.Provider, CacheDir=opts.CacheDir, MetresPerPixel=opts.MetresPerPixel, Verbose=opts.Verbose);
if im.available
    site.imagery = im;
    a = string(site.attribution(:));
    a = a(~startsWith(a, "Imagery:"));                       % replace the attribution of any earlier imagery
    site.attribution = [a; im.attribution];
else
    site.imagery = [];
end
end
