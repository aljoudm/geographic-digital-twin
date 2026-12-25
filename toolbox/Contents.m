% Geographic Digital Twin Toolbox
% Version 0.1.0 (unreleased)
%
% Turns a location (centre and radius, or your own boundary) into a simulation-ready geographic model.
%
% Build and save
%   sitetwin.demo          - an artificial site made by code (no internet, not a real place)
%   sitetwin.build         - terrain, boundary, roads and layers for a place
%   sitetwin.save          - write a site to a MAT file
%   sitetwin.load          - read a site from a MAT file
%   sitetwin.about         - name and version of the toolbox
%   sitetwin.boundary      - boundary polygon from a file, an OpenStreetMap object or a circle
%   sitetwin.terrain       - terrain grid (Copernicus DEM or your own file)
%   sitetwin.roads         - roads from OpenStreetMap
%   sitetwin.layers        - layers computed from terrain and roads
%   sitetwin.route         - a route over the terrain
%
% Add data
%   sitetwin.imagery       - satellite or aerial picture as a result
%   sitetwin.addImagery    - satellite or aerial picture
%   sitetwin.addLayer      - your own layer
%   sitetwin.addLandcover  - land cover
%   sitetwin.addStreams    - computed streams
%   sitetwin.addBuildings  - buildings
%   sitetwin.addRoads      - add roads to a site built with Roads=false
%   sitetwin.addLines      - railways and other lines
%   sitetwin.addBathymetry - sea floor
%   sitetwin.addZones      - zone numbers
%
% Look, measure, export
%   sitetwin.view3d        - 3D picture
%   sitetwin.viewer        - interactive page
%   sitetwin.viewshed      - what is seen from a point
%   sitetwin.length3d      - length over the ground
%   sitetwin.export        - files for other programs
