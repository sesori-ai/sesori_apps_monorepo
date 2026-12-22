#!/bin/bash
# Ends the sandbox's bridge with a signal and starts it again on the same data. Usage: restart.sh <dir> TERM|KILL
set -eu
D=${1%/} signal=$2
pid=$(awk '$1 == "bridge" { print $2 }' "$D/pids")
ps -o command= -p "$pid" | grep -qF "$D/" || { echo "pid $pid is not this sandbox's bridge" >&2; exit 1; }
kill "-$signal" "$pid"
for _ in $(seq 60); do kill -0 "$pid" 2> /dev/null || break; sleep 0.5; done
if kill -0 "$pid" 2> /dev/null; then echo "the bridge did not end" >&2; exit 1; fi
sed -i '' '/^bridge /d' "$D/pids"
bash "$D/start-bridge.sh" >> "$D/log/bridge.log" 2>&1 < /dev/null &
echo "bridge $!" >> "$D/pids"
