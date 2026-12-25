function tiles = worldcoverTiles(bb)
%WORLDCOVERTILES  Names (N24E045 ...) of the 3 x 3 degree ESA WorldCover tiles that cover the box bb = [S W N E].
% WorldCover tiles are 3 x 3 degrees; the name holds the south-west corner (multiples of 3)
la = floor(bb(1) / 3) * 3 : 3 : floor(bb(3) / 3) * 3;
lo = floor(bb(2) / 3) * 3 : 3 : floor(bb(4) / 3) * 3;
tiles = strings(1, 0);
for a = la
    for b = lo
        if a >= 0, ns = "N"; else, ns = "S"; end
        if b >= 0, ew = "E"; else, ew = "W"; end
        tiles(end+1) = sprintf('%s%02d%s%03d', ns, abs(a), ew, abs(b)); %#ok<AGROW>
    end
end
end
