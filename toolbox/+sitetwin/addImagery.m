function site = addImagery(site, opts)
%ADDIMAGERY  Download satellite imagery for a site and store it in site.imagery (so that save/load keep it).
%
%   Syntax:
%   site = sitetwin.addImagery(site)                    open imagery (Sentinel-2 cloudless, CC BY 4.0)
%   site = sitetwin.addImagery(site, Provider="sentinel2")   one recent cloud-free Sentinel-2 scene at 10 m (falls back to EOX)
%   site = sitetwin.addImagery(site, File="ortho.tif", Attribution="Imagery: ...")   your own georeferenced image (option 2);
%        together with sitetwin.terrain(..., TerrainFile=...) the site can be 1 m or finer. Errors: no CRS, wrong place, partial cover.
%   site = sitetwin.addImagery(site, Provider="none")   remove the imagery
%   site = sitetwin.addImagery(site, Contrast="strong")   display contrast: luminance stretched between its 1st and 99th percentile, colour ratios kept
%        (default "natural" = the picture as it is). ContrastLimits=[lo hi] fixes the limits for pictures that are compared. Picture only, no number changes.
%   If the download fails a warning is given and site.imagery stays empty.
%
%   Inputs:
%     site  site structure.
%     Provider  "eox" (default), "sentinel2", "file" or "none".
%     File  text, default "": your own georeferenced image (then Provider is "file").
%     Attribution, Licence  text: credit and licence of your own file; printed on figures.
%     MetresPerPixel  metres, default: 10 for the open providers.
%     SharpenAmount  0 to 1, default 0.5: strength of the Sentinel-2 sharpening.
%     Contrast  "natural" (default) or "strong": display contrast only, no number changes.
%     ContrastLimits  [lo hi] luminance (0 to 1), default [] : fixed limits for "strong", so that pictures can be compared.
%     CacheDir, Verbose: as for the other download functions.
%
%   Outputs:
%     site  the site with site.imagery (rgb, bbox, provider, attribution, licence, mPerPixel, contrast, scene, ...). If the download fails, a warning is given and site.imagery stays empty.
%
%   Example:
%       site = sitetwin.addImagery(site, Provider="eox");   % needs: internet
%       f = sitetwin.view3d(site);
%
%   Limits:
%     10 m per pixel for the open providers: no detail below that. Pictures from above are stretched on steep walls. Your own file must have a coordinate system and cover the site.
%
%   See also: sitetwin.imagery, sitetwin.view3d, sitetwin.viewer
arguments
    site (1,1) struct
    opts.Provider (1,1) string {mustBeMember(opts.Provider, ["eox" "sentinel2" "none" "file"])} = "eox"
    opts.File (1,1) string = ""
    opts.Attribution (1,1) string = ""
    opts.Licence (1,1) string = "as given by the owner of the file"
    opts.CacheDir (1,1) string = sitetwin.internal.defaultCache()
    opts.MetresPerPixel (1,1) double = NaN
    opts.Verbose (1,1) logical = true
    opts.SharpenAmount (1,1) double {mustBeNonnegative} = 0.5
    opts.Contrast (1,1) string {mustBeMember(opts.Contrast, ["natural" "strong"])} = "natural"
    opts.ContrastLimits (1,:) double = []
end
if opts.File ~= "", opts.Provider = "file"; end
if opts.Provider == "none"
    site.imagery = [];
    a = string(site.attribution(:));  site.attribution = a(~startsWith(a, "Imagery:"));
    return
end
im = sitetwin.imagery(site.terrain, Provider=opts.Provider, File=opts.File, Attribution=opts.Attribution, Licence=opts.Licence, CacheDir=opts.CacheDir, MetresPerPixel=opts.MetresPerPixel, Verbose=opts.Verbose, SharpenAmount=opts.SharpenAmount, Contrast=opts.Contrast, ContrastLimits=opts.ContrastLimits);
if im.available
    site.imagery = im;
    a = string(site.attribution(:));
    a = a(~startsWith(a, "Imagery:"));                       % replace the attribution of any earlier imagery
    site.attribution = [a; im.attribution];
else
    site.imagery = [];
end
site = sitetwin.internal.recordStep(site, "addImagery", opts);
end
