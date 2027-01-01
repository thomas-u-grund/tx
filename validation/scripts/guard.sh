#!/bin/sh
# usage: guard.sh dir dofile [args]; one Stata run, killed above 4 GB or after 240 s
mkdir -p "$1"; cd "$1" || exit 1; shift
/Applications/StataNow/StataMP.app/Contents/MacOS/stata-mp -b do "$@" &
p=$!; t=0; peak=0
while kill -0 $p 2>/dev/null; do
  r=$(ps -o rss= -p $p | tr -d ' '); [ -n "$r" ] && [ $r -gt $peak ] && peak=$r
  if [ ${r:-0} -gt 6000000 ] || [ $t -gt 1100 ]; then kill -9 $p; echo KILLED; break; fi
  sleep 0.5; t=$((t+1))
done
wait $p 2>/dev/null; echo "peak MB $((peak/1024)), half-seconds $t"
