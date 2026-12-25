function bb = toBBox(region)
%TOBBOX  Bounding box [S W N E] (degrees) from a struct with a .bbox field or a 1x4 vector.
if isstruct(region) && isscalar(region) && isfield(region, 'bbox')
    bb = region.bbox;
elseif isnumeric(region) && numel(region) == 4
    bb = region;
else
    error('sitetwin:toBBox:region', ...
        'Region must be a struct with a bbox field (e.g. from sitetwin.boundary) or a 1x4 vector [south west north east] in degrees.');
end
bb = double(bb(:)');
if any(~isfinite(bb)) || bb(1) >= bb(3) || bb(2) >= bb(4)
    error('sitetwin:toBBox:region', 'Bounding box [S W N E] = %s is not valid: need south < north and west < east, all finite.', mat2str(bb));
end
if any(abs(bb([1 3])) > 90) || any(abs(bb([2 4])) > 180)
    error('sitetwin:toBBox:region', 'Bounding box [S W N E] = %s is outside lat +-90 / lon +-180. Order is [south west north east].', mat2str(bb));
end
end
