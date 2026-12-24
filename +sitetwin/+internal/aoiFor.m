function [aoi, mLat, mLon] = aoiFor(bb, margin, roadFullM)
%AOIFOR  Terrain area of interest [S W N E] around a bounding box.
%   The margin [deg] is never smaller than roadFullM metres, so that the distance-to-road
%   term stays correct up to the edge of the boundary's cells (roads further than roadFullM
%   no longer change the score).
ky = 111195;                                   % m per degree of latitude
mLat = max(margin, roadFullM / ky);
phi = min(max(abs(bb([1 3]))) + mLat, 89.9);   % widest longitude degree = highest latitude
mLon = max(margin, roadFullM / (ky * cosd(phi)));
aoi = [bb(1) - mLat, bb(2) - mLon, bb(3) + mLat, bb(4) + mLon];
end
