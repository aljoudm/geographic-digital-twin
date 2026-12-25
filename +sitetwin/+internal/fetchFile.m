function [dest, downloaded] = fetchFile(url, dest, opts)
%FETCHFILE  Download url to dest unless dest already exists (cache). Retries; never leaves a partial file.
%   Throws sitetwin:fetchFile:notFound for HTTP 403/404 (no retry) and sitetwin:fetchFile:failed
%   after MaxAttempts other failures.
arguments
    url (1,1) string
    dest (1,1) string
    opts.Timeout (1,1) double = 300
    opts.MaxAttempts (1,1) double = 3
    opts.RetryPause (1,1) double = 5
    opts.Verbose (1,1) logical = true
end
downloaded = false;
if isfile(dest) && dir(dest).bytes > 0
    return
end
part = dest + ".part";
wo = weboptions('Timeout', opts.Timeout, 'UserAgent', sitetwin.internal.userAgent());
lastMsg = "";
for a = 1:opts.MaxAttempts
    try
        if opts.Verbose
            fprintf('sitetwin: downloading %s (attempt %d of %d)\n', url, a, opts.MaxAttempts);
        end
        websave(part, url, wo);
        movefile(part, dest);
        downloaded = true;
        return
    catch err
        if isfile(part), delete(part); end
        lastMsg = string(err.message);
        if contains(err.identifier, ["404" "403"]) || ~isempty(regexp(err.message, 'status (403|404)', 'once'))
            error('sitetwin:fetchFile:notFound', 'Not found (HTTP 403/404): %s', url);
        end
        if a < opts.MaxAttempts, pause(opts.RetryPause * a); end
    end
end
error('sitetwin:fetchFile:failed', ...
    'Could not download %s after %d attempts. Last error: %s\nCheck the internet connection, or place the file at %s to work offline.', ...
    url, opts.MaxAttempts, lastMsg, dest);
end
