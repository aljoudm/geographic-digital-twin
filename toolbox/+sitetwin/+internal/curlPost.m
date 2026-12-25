function txt = curlPost(url, query, timeout)
%CURLPOST  POST data=<query> with the system curl (second way to reach a server that refuses webwrite).
%   Throws if curl is missing, fails, or the HTTP status is not 200.
arguments
    url (1,1) string
    query (1,1) string
    timeout (1,1) double = 200
end
if ispc, exe = 'curl.exe'; else, exe = 'curl'; end
tmp = tempname;  mkdir(tmp);
cleaner = onCleanup(@() rmdir(tmp, 's'));
qf = fullfile(tmp, 'q.txt');  of = fullfile(tmp, 'out.json');
sitetwin.internal.writeText(qf, char(query));
cmd = sprintf('%s -sS --max-time %d -A "%s" --data-urlencode "data@%s" -o "%s" -w "%%{http_code}" "%s"', ...
    exe, round(timeout), sitetwin.internal.userAgent(), qf, of, url);
[status, out] = system(cmd);
if status ~= 0
    error('sitetwin:curlPost:failed', 'curl failed (exit %d): %s', status, strtrim(out));
end
code = str2double(regexp(strtrim(out), '\d{3}$', 'match', 'once'));
if code ~= 200
    error('sitetwin:curlPost:http', 'curl: the server returned HTTP %g.', code);
end
txt = sitetwin.internal.readText(of);
end
