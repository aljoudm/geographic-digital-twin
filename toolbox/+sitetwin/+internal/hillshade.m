function hs = hillshade(Z, dx, dy, sunAz, sunAlt)
%HILLSHADE  Relief shading of a height grid (rows run north to south). 1 on flat ground, 0 in full shadow.
%   hs = hillshade(Z, dx, dy, sunAz, sunAlt)   Z in the same unit as dx, dy (metres); sunAz compass bearing
%   of the sun [deg] (300 = north-west), sunAlt height of the sun above the horizon [deg].
[gx, gyr] = gradient(Z, dx, dy);                 % gyr: per metre towards the south (rows increase southwards)
gy = -gyr;                                       % per metre towards the north
sl = atan(hypot(gx, gy));
asp = atan2(-gx, -gy);                           % compass bearing the slope faces (downhill direction)
zen = deg2rad(90 - sunAlt);  az = deg2rad(sunAz);
hs = cos(zen) .* cos(sl) + sin(zen) .* sin(sl) .* cos(az - asp);
hs = min(max(hs, 0), 1) ./ max(cos(zen), 0.2);
hs = min(hs, 1.4);
end
