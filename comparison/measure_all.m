%MEASURE_ALL  Run both drivers in fresh MATLAB processes: cold and cached, N runs each; log to comparison/results/times.csv
%   Variables: srcRoot (folder with the clones, read only), workRoot (scratch folder), N (default 5).
here = fileparts(mfilename('fullpath'));  repoRoot = fileparts(here);
if ~exist('N', 'var'), N = 5; end
outDir = fullfile(here, 'results');  if ~isfolder(outDir), mkdir(outDir); end
logf = fullfile(outDir, 'times.csv');  fid = fopen(logf, 'w');  fprintf(fid, 'side,kind,run,seconds,ok,message\n');  fclose(fid);
mexe = fullfile(matlabroot, 'bin', 'matlab.exe');
for side = ["original" "sitetwin"]
    for kind = ["cold" "cached"]
        for r = 1:N
            wdir = fullfile(workRoot, char(side));  cdir = fullfile(workRoot, 'st_cache');
            if kind == "cold"
                if isfolder(wdir), rmdir(wdir, 's'); end
                if isfolder(cdir), rmdir(cdir, 's'); end
            end
            if side == "original" && ~isfolder(wdir)
                mkdir(wdir);
                for d = ["config" "src" "third_party\dasmap"]
                    mkdir(fullfile(wdir, d));  copyfile(fullfile(srcRoot, 'sasg26', d), fullfile(wdir, d));
                end
            end
            resf = fullfile(outDir, sprintf('res_%s.mat', side));
            if side == "original"
                code = sprintf('cd(''%s''); tt = tic; eval(fileread(''%s'')); sec = toc(tt); save(''%s'', ''res'', ''sec'');', wdir, fullfile(here, 'driver_original.m'), resf);
            else
                code = sprintf('repoRoot = ''%s''; cacheDir = ''%s''; tt = tic; eval(fileread(''%s'')); sec = toc(tt); save(''%s'', ''res'', ''sec'');', repoRoot, cdir, fullfile(here, 'driver_sitetwin.m'), resf);
            end
            for attempt = 1:3
                if kind == "cold" && attempt > 1 && side == "original" && isfolder(fullfile(wdir, 'data'))
                    rmdir(fullfile(wdir, 'data'), 's');                  % a failed cold run is repeated from an empty cache
                end
                if kind == "cold" && attempt > 1 && side == "sitetwin" && isfolder(cdir), rmdir(cdir, 's'); end
                if isfile(resf), delete(resf); end
                [st, msg] = system(sprintf('"%s" -batch "%s"', mexe, code));
                ok = isfile(resf);  secs = NaN;
                if ok, q = load(resf, 'sec'); secs = q.sec; end
                msg = regexprep(strtrim(msg), '\s+', ' ');  msg = msg(max(1, end-200):end);
                fid = fopen(logf, 'a');  fprintf(fid, '%s,%s,%d,%.2f,%d,"%s"\n', side, kind, r, secs, ok, strrep(msg, '"', ' '));  fclose(fid);
                fprintf('%s %s %d (attempt %d): %.1f s ok=%d\n', side, kind, r, attempt, secs, ok);
                if ok, break, end
            end
        end
    end
end
