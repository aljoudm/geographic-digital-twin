function [aoi, mLat, mLon] = aoiFor(bb, margin, roadMaxDistM)
%AOIFOR  Terrain area of interest [S W N E] around a bounding box.
%   The margin [deg] is never smaller than roadMaxDistM metres, so that terrain exists at least that
%   far around the box (a distance-to-road layer is then meaningful up to that distance).
ky = 111195;                                   % m per degree of latitude
mLat = max(margin, roadMaxDistM / ky);
phi = min(max(abs(bb([1 3]))) + mLat, 89.9);   % widest longitude degree = highest latitude
mLon = max(margin, roadMaxDistM / (ky * cosd(phi)));
aoi = [bb(1) - mLat, bb(2) - mLon, bb(3) + mLat, bb(4) + mLon];
end
