function name = tileName(latT, lonT)
%TILENAME  Copernicus GLO-30 tile name for the tile whose south-west corner is (latT, lonT) [integer degrees].
%   N/S and E/W prefixes follow the sign: latT = -35 -> S35, lonT = -119 -> W119.
if latT >= 0, ns = 'N'; else, ns = 'S'; end
if lonT >= 0, ew = 'E'; else, ew = 'W'; end
name = sprintf('Copernicus_DSM_COG_10_%s%02d_00_%s%03d_00_DEM', ns, abs(latT), ew, abs(lonT));
end
