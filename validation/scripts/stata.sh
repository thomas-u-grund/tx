#!/bin/sh
# Stata stand-in for the reference scripts: stata.sh -b do file.do [args], run from the work folder.
# Takes the shared lock (one Stata at a time), runs under the memory watchdog guard.sh, releases the lock.
LOCK=${STATA_LOCK:-${TMPDIR:-/tmp}/tx-stata.lock}   # set STATA_LOCK to share the lock with other work
here=$(cd "$(dirname "$0")" && pwd)
shift 2
i=0
until mkdir "$LOCK" 2>/dev/null; do
  sleep 2; i=$((i+1)); [ $i -gt 900 ] && { echo "stata.lock held for 30 minutes: giving up"; exit 1; }
done
echo $$ > "$LOCK/pid"
trap 'rm -f "$LOCK/pid"; rmdir "$LOCK"' EXIT INT TERM
sh "$here/guard.sh" "$PWD" "$@"
