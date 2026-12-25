function [txt, ep, lastMsg] = overpassQuery(q, opts)
%OVERPASSQUERY  Send an Overpass query to the endpoints in turn (webwrite, then system curl). txt is empty if all fail.
%   opts needs: Endpoints, MaxAttempts, RetryPause, Timeout, UseCurl, Verbose.
txt = '';  ep = "";  lastMsg = "";
clock = tic;  limit = Inf;  if isfield(opts, 'TotalTimeout'), limit = opts.TotalTimeout; end
wo = weboptions('Timeout', opts.Timeout, 'UserAgent', sitetwin.internal.userAgent(), ...
    'HeaderFields', {'Accept' '*/*'}, 'ContentType', 'text');
for e = 1:numel(opts.Endpoints)
    for a = 1:opts.MaxAttempts
        if toc(clock) > limit
            lastMsg = sprintf('stopped after %.0f s (TotalTimeout)', toc(clock));  return
        end
        skipCurl = false;
        for method = ["webwrite" "curl"]
            if method == "curl" && (~opts.UseCurl || skipCurl), continue, end
            try
                if opts.Verbose
                    fprintf('sitetwin: querying %s (attempt %d of %d, %s)\n', opts.Endpoints(e), a, opts.MaxAttempts, method);
                end
                if method == "webwrite"
                    t = webwrite(opts.Endpoints(e), 'data', q, wo);
                else
                    t = sitetwin.internal.curlPost(opts.Endpoints(e), q, opts.Timeout);
                end
                dd = jsondecode(t);
                if isfield(dd, 'remark') && contains(string(dd.remark), ["runtime error" "timed out" "out of memory"], 'IgnoreCase', true)
                    error('sitetwin:overpassQuery:serverRemark', 'Server remark: %s', string(dd.remark));
                end
                if ~isfield(dd, 'elements')
                    error('sitetwin:overpassQuery:badReply', 'Reply has no "elements" field.');
                end
                txt = t;  ep = opts.Endpoints(e) + " (" + method + ")";
                return
            catch err
                lastMsg = string(err.message);
                timedOut = method == "webwrite" && contains(lastMsg, ["timed out" "Timeout" "timeout"]);
                if timedOut, skipCurl = true; end      % same server, same silence: do not wait again with curl
                if opts.Verbose
                    fprintf('sitetwin:   %s failed: %s\n', method, strtrim(strrep(err.message, newline, ' ')));
                end
            end
        end
        if a < opts.MaxAttempts, pause(opts.RetryPause * a); end
    end
end
end
