function s = attribution(which)
%ATTRIBUTION  Attribution lines required for the data sources used by sitetwin.
%   s = sitetwin.internal.attribution()            all lines
%   s = sitetwin.internal.attribution("dem")       terrain only
%   s = sitetwin.internal.attribution("osm")       OpenStreetMap roads only
%   s = sitetwin.internal.attribution("osm_buildings")   OpenStreetMap buildings
%   s = sitetwin.internal.attribution("worldcover")      ESA WorldCover land cover (CC BY 4.0)
arguments
    which (1,:) string = ["dem" "osm"]
end
c = char(169);   % copyright sign
lines = struct( ...
    'dem', "Terrain: Copernicus DEM GLO-30, " + c + " DLR e.V. 2010-2014 and " + c + ...
           " Airbus Defence and Space GmbH 2014-2018, provided under COPERNICUS by the European Union and ESA.", ...
    'osm', "Roads: " + c + " OpenStreetMap contributors, ODbL (openstreetmap.org/copyright).", ...
    'osm_buildings', "Buildings: " + c + " OpenStreetMap contributors, ODbL (openstreetmap.org/copyright).", ...
    'worldcover', "Land cover: " + c + " ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0 (doi 10.5281/zenodo.7254221).");
s = strings(0, 1);
for k = 1:numel(which)
    s(end+1, 1) = lines.(which(k)); %#ok<AGROW>
end
end
