#!/bin/sh
# bench.sh repo data n what [model]: one Stata run under the lock, maximum resident memory from /usr/bin/time, killed above 6 GB or 550 s
LOCK=${STATA_LOCK:-${TMPDIR:-/tmp}/tx-stata.lock}   # set STATA_LOCK to share the lock with other work
here=$(cd "$(dirname "$0")" && pwd)
i=0
until mkdir "$LOCK" 2>/dev/null; do sleep 2; i=$((i+1)); [ $i -gt 900 ] && { echo "lock held: giving up"; exit 1; }; done
echo $$ > "$LOCK/pid"
trap 'rm -f "$LOCK/pid"; rmdir "$LOCK"' EXIT INT TERM
/usr/bin/time -l /Applications/StataNow/StataMP.app/Contents/MacOS/stata-mp -b do "$here/bench.do" "$@" > stata.out 2> time.out &
p=$!; t=0
while kill -0 $p 2>/dev/null; do
  c=$(pgrep -P $p); r=$([ -n "$c" ] && ps -o rss= -p $c | tr -d ' ')
  if [ ${r:-0} -gt 6000000 ] || [ $t -gt 1100 ]; then [ -n "$c" ] && kill -9 $c; echo KILLED; break; fi
  sleep 0.5; t=$((t+1))
done
wait $p 2>/dev/null
b=$(cat *.log | grep '^BENCH' || echo "BENCH failed $4 $3")
echo "$b peakMB $(awk '/maximum resident set size/ {printf "%d", $1/1048576}' time.out)"
