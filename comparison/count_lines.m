function n = count_lines(files)
%COUNT_LINES  Lines of code: not empty and not starting with % after blanks. files: string array. n: per file.
files = string(files);  n = zeros(size(files));
for k = 1:numel(files)
    L = splitlines(string(fileread(files(k))));
    L = strtrim(L);
    n(k) = nnz(L ~= "" & ~startsWith(L, "%"));
end
end
