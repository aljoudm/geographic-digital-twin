function writeText(file, txt)
%WRITETEXT  Write text as UTF-8 without damaging non-Latin characters.
%   fwrite with the default 'uint8' precision would write each character code modulo 256;
%   with a UTF-8 file and precision 'char' the characters are encoded properly.
fid = fopen(file, 'w', 'n', 'UTF-8');
if fid < 0
    error('sitetwin:writeText:write', 'Cannot write %s', file);
end
c = onCleanup(@() fclose(fid));
fwrite(fid, txt, 'char');
end
