function h = djb2(str)
%DJB2  Small string hash (8 hex digits) for cache file names. Not cryptographic.
c = double(char(str));
h = 5381;
for k = 1:numel(c)
    h = mod(h * 33 + c(k), 2^32);
end
h = sprintf('%08x', h);
end
