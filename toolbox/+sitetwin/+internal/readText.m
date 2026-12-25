function txt = readText(file)
%READTEXT  Read a UTF-8 text file.
txt = fileread(file, 'Encoding', 'UTF-8');
end
