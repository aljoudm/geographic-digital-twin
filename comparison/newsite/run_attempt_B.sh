#!/bin/bash
# needs WORK=<folder holding siteC/edited and siteC/st> (Windows path with /)
# usage: run_attempt.sh original|sitetwin N   -> runs the driver in a fresh MATLAB, full output to attemptsB/<side>_attempt_<N>.txt
side=$1; n=$2
here="$(cd "$(dirname "$0")" && pwd -W)"; out="$here/attemptsB/${side}_attempt_${n}.txt"
if [ "$side" = original ]; then
  code="cd('$WORK/siteC/edited'); eval(fileread('$here/driver_original_siteC_B.m'));"
else
  code="cd('$WORK/siteC/st'); repoRoot='$here/../..'; cacheDir=fullfile(tempdir,'sitetwin_cache_siteC_B'); eval(fileread('$here/driver_sitetwin_siteC_B.m'));"
fi
"/c/Program Files/MATLAB/R2026a/bin/matlab.exe" -batch "$code" > "$out" 2>&1
echo "exit code $?" >> "$out"
tail -n 25 "$out"
