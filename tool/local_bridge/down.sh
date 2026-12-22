#!/bin/bash
# Stops what up.sh started in <dir> and deletes the sandbox. Usage: down.sh <dir> [folder to keep the logs in]
set -u
here=$(cd "$(dirname "$0")" && pwd) D=${1%/}
case $D in /private/tmp/?*) ;; *) echo "not a sandbox: $D" >&2; exit 2 ;; esac
[ -f "$D/pids" ] || { echo "not started by up.sh: $D" >&2; exit 2; }

# Everything up.sh and its bridge started names the sandbox in its command line. Checking that also skips a reused pid.
# shellcheck disable=SC2009 # pgrep -f would treat the path as a regular expression
ours() { ps -axww -o pid=,command= | grep -F "$D/" | grep -v -e grep -e down.sh | awk '{ print $1 }'; }
stop() {
  ours | grep -qx "$1" || return
  kill "$1" 2> /dev/null
  for _ in $(seq 60); do
    kill -0 "$1" 2> /dev/null || return
    sleep 0.5
  done
}
for name in bridge model relay login; do
  pid=$(awk -v n="$name" '$1 == n { print $2 }' "$D/pids")
  [ -z "$pid" ] || stop "$pid"
done
# A killed bridge leaves its Claude Code processes behind.
for pid in $(ours); do stop "$pid"; done
left=$(ours)
[ -z "$left" ] || { echo "still running, sandbox kept: ${left//$'\n'/ }" >&2; exit 1; }

if [ -n "${2:-}" ]; then mkdir -p "$2" && cp -R "$D/log/." "$2/"; fi
"$here/sandbox.sh" destroy "$D"
