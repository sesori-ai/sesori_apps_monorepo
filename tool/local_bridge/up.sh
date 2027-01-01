#!/bin/bash
# Starts a whole local Sesori: login server stand-in, relay, scripted model and bridge. See README.md.
# Usage: up.sh <new dir under /private/tmp> <bridge binary> <relay binary>
#   PORT        first of four free ports (default 9940): login, relay, model, the bridge's debug server
#   TAP=1       log Claude Code's stream-json frames to log/frames-<session>.jsonl
#   CLAUDE_BIN  required: a downloaded copy of Claude Code, not the installed one (see README.md)
set -eu
[ $# -eq 3 ] || { echo "usage: up.sh <new dir under /private/tmp> <bridge binary> <relay binary>" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
D=${1%/} BRIDGE=$(readlink -f "$2") RELAY=$(readlink -f "$3") PORT=${PORT:-9940}
case $(basename "$BRIDGE" | tr '[:upper:]' '[:lower:]') in
  sesori-bridge | sesori-bridge.exe)
    echo "copy the bridge under another name first: your own Sesori takes a sesori-bridge for a second copy of itself" >&2
    exit 1
    ;;
esac
# An installed Claude Code can update itself in the middle of a test, so only a separate copy is accepted.
[ -n "${CLAUDE_BIN:-}" ] || { echo "set CLAUDE_BIN to a downloaded copy of Claude Code, see README.md" >&2; exit 2; }
claude=$(readlink -f "$CLAUDE_BIN") && [ -f "$claude" ] && [ -x "$claude" ] ||
  { echo "CLAUDE_BIN is not a program: $CLAUDE_BIN" >&2; exit 2; }
while read -r installed; do
  [ "$claude" != "$(readlink -f "$installed")" ] || claude=
done < <(type -aP claude)
case $claude in
  "" | "$HOME"/.local/bin/* | "$HOME"/.local/share/claude/* | "$HOME"/.claude/*)
    echo "CLAUDE_BIN is the installed Claude Code; use a downloaded copy, see README.md" >&2
    exit 2
    ;;
esac
python=$(python3 -c 'import sys; print(sys.executable)')
login=http://127.0.0.1:$PORT relay=127.0.0.1:$((PORT + 1)) model=http://127.0.0.1:$((PORT + 2))
debug=http://127.0.0.1:$((PORT + 3))
if lsof -nP -iTCP:"$PORT-$((PORT + 3))" -sTCP:LISTEN; then echo "ports in use, set PORT" >&2; exit 1; fi

"$here/sandbox.sh" init "$D"
: > "$D/pids" # from here on, down.sh can clean up
echo "$((PORT + 3))" > "$D/debug-port" # drv.py reads it
"$here/sandbox.sh" check "$D"
bin=$D/home/bin
# Only Claude Code is on the bridge's PATH, so no other harness of this Mac starts.
if [ -n "${TAP:-}" ]; then
  ln -s "$here/claude_tap.py" "$bin/claude"
  ln -s "$python" "$bin/python3"
else
  ln -s "$claude" "$bin/claude"
fi
echo '{"permissions":{"allow":["Bash","Agent"]}}' > "$D/home/.claude/settings.json"
# Every process started here names the sandbox in its command line; down.sh recognises them by it.
cp "$RELAY" "$D/relay"

run() {
  local name=$1
  shift
  "$@" >> "$D/log/$name.log" 2>&1 < /dev/null &
  echo "$name $!" >> "$D/pids"
}
# Whether the process listening on a port is one of this sandbox's.
own_listener() {
  local pid
  pid=$(lsof -nP -t -iTCP:"$1" -sTCP:LISTEN) && ps -ww -o command= -p "$pid" | grep -qF "$D/"
}
wait_for() {
  local port=${2##*:}
  for _ in $(seq 120); do
    if own_listener "${port%%/*}" && curl -s -m 2 -o /dev/null "$2"; then return; fi
    sleep 0.5
  done
  echo "$1 did not answer in time: see $D/log/$1.log, then run down.sh $D" >&2
  exit 1
}

# It writes the made-up user's sign-in for the bridge before it answers.
run login "$python" "$here/auth_stub.py" "$PORT" "$D/data/token.json"
wait_for login "$login/health"
run relay env -i "$D/relay" -addr "$relay" -log-level debug -auth-backend-url "$login"
wait_for relay "http://$relay/health"
run model "$python" "$here/fake_anthropic.py" "$((PORT + 2))" "$D/log/requests.jsonl"
wait_for model "$model/health"

# The bridge's start command, kept so restart.sh can start it again on the same data.
{
  # In the empty work folder, because the bridge lists the folder it starts in as a project.
  printf '#!/bin/bash\ncd %q\nexec env -i' "$D/work"
  # shellcheck disable=SC2046 # one word per assignment is the point
  printf ' %q' $("$here/sandbox.sh" env "$D") SESORI_NO_UPDATE=1 REAL_CLAUDE="$claude" TAP_DIR="$D/log" \
    ANTHROPIC_BASE_URL="$model" ANTHROPIC_API_KEY=dummy ANTHROPIC_MODEL=scripted \
    ANTHROPIC_DEFAULT_OPUS_MODEL=scripted ANTHROPIC_DEFAULT_SONNET_MODEL=scripted \
    ANTHROPIC_DEFAULT_HAIKU_MODEL=scripted CLAUDE_CODE_SUBAGENT_MODEL=scripted \
    CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 DISABLE_AUTOUPDATER=1 ENABLE_TOOL_SEARCH=false \
    "$BRIDGE" --auth-backend "$login" --relay "ws://$relay" --data-dir "$D/data" \
    --debug-port "$((PORT + 3))" --log-level verbose --host-key-override local-test-host
  echo
} > "$D/start-bridge.sh"
run bridge bash "$D/start-bridge.sh"
wait_for bridge "$debug/sesori"
echo "bridge up: $debug"
