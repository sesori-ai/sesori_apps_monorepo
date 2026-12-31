# Local bridge without live servers

Runs a real Sesori bridge with the real Claude Code and the real relay, on one Mac, with no account and no model
costs. Two parts are stand-ins: the login server and the Anthropic API. Use it to reproduce a bridge bug, watch the
exact Claude Code frames, or test a restart.

It never contacts `api.sesori.com` or `relay.sesori.com`: the bridge gets both addresses from `up.sh`, and everything
listens on `127.0.0.1` only.

## Start and stop

Needs macOS, Python 3.10+, Go and npm. Build the bridge and the relay once:

```bash
(cd bridge && dart pub get) && make -C bridge/app build
git clone https://github.com/sesori-ai/sesori_relay_server.git /private/tmp/sesori-relay
go build -C /private/tmp/sesori-relay -o /private/tmp/sesori-relay/relay-bin ./cmd/relay
```

Download a copy of Claude Code too. An installed one can update itself in the middle of a test, so `up.sh` doesn't take
it. npm checks the download against the published checksum (on an Intel Mac, use `darwin-x64`):

```bash
mkdir -p /private/tmp/claude-copy && cd /private/tmp/claude-copy
npm pack @anthropic-ai/claude-code-darwin-arm64@2.1.332 && tar -xzf *.tgz
```

Then, from this folder:

```bash
export CLAUDE_BIN=/private/tmp/claude-copy/package/claude
./up.sh /private/tmp/my-test ../../bridge/app/build/cli/bundle/bin/bridge /private/tmp/sesori-relay/relay-bin
./drv.py /private/tmp/my-test GET /projects
python3 -c 'from drv import *; print(create("/private/tmp/my-test", "/private/tmp/my-test/work", "SAY hello"))'
./restart.sh /private/tmp/my-test KILL      # or TERM; same data afterwards
./down.sh /private/tmp/my-test ~/my-logs    # the second argument keeps the logs
```

`up.sh` refuses a bridge file named `sesori-bridge`: a Sesori app or bridge you use on this Mac would take it for a
second copy of itself. Copy the file under another name first.

Never send requests to a bridge you didn't start. `up.sh` stops when a port is taken, and `drv.py` stops before sending
anything when the process on the sandbox's debug port isn't the sandbox's own. In a script, use `set -e` and `drv.py`,
not `curl` with a port, so a failed start ends the script.

Always run `down.sh`, also after a failed `up.sh`: it stops the processes and deletes the sandbox with its keychain.
If `up.sh` already failed while creating the sandbox, `down.sh` refuses; run `./sandbox.sh destroy <dir>` instead.

| Setting | Meaning |
|---|---|
| `PORT` | First of four ports: login, relay, model, debug server. Default 9940; pick another range for a parallel run. |
| `TAP=1` | Logs Claude Code's stream-json frames to `log/frames-<session>.jsonl`. |
| `CLAUDE_BIN` | Required: the downloaded copy of Claude Code. `up.sh` stops without it, or when it is the installed one. The sandbox turns its updater off. |

`fake_anthropic.py` explains the prompt markers (`SAY`, `CALL`, `PLAN`) that script a turn. All logs are in
`<dir>/log`.

## The phone app

A debug build of the app works with it too, on an iOS simulator you created for the test. The app signs in at the
stand-in and talks to the bridge through the local relay, end-to-end encrypted as always. Any email and password work.

After booting, an iOS 27.1 simulator's notification service can stay stuck for 10 minutes or more. Opening a session
clears its notifications, so the app then freezes until the simulator recovers. Wait until this prints 0:

```bash
pid=$(xcrun simctl spawn <simulator-udid> launchctl list | awk '/com.apple.SpringBoard$/ { print $1 }')
sample "$pid" 1 -file /private/tmp/springboard.txt > /dev/null; grep -c "UNSUserNotificationServer init" /private/tmp/springboard.txt
```

Start a session whose first answer the test expects, and copy the `id` it prints:

```bash
python3 -c 'from drv import *; print(create("/private/tmp/my-test", "/private/tmp/my-test/work", "SAY Ready for the phone")[1]["id"])'
```

Then, from `client/app`:

```bash
flutter test integration_test/local_bridge_sim_test.dart -d <simulator-udid> \
  --dart-define=SESORI_TEST_MODE=true \
  --dart-define=SESORI_AUTH_BASE_URL=http://127.0.0.1:9940 --dart-define=SESORI_RELAY_URL=ws://127.0.0.1:9941 \
  --dart-define=SESORI_TEST_PROJECT=/private/tmp/my-test/work --dart-define=SESORI_TEST_SESSION=<id>
```

Always pass both address settings. Without them the test uses the live servers.

It signs in, opens the session, sends a prompt and waits for the answer. The app still contacts Google for Firebase,
as every debug build does. Notifications, voice and settings stored on the login server don't work here.

## What keeps it apart from your own setup

- `sandbox.sh` gives the bridge its own HOME and keychain under `/private/tmp`, with `env -i`. `up.sh` stops when its
  self-check fails.
- Inside, `gh` and `pgrep` are stand-ins: there is no GitHub sign-in, and the bridge cannot find your own bridge.
- The login stand-in's signing key exists only in its memory. The made-up user's tokens are worth nothing elsewhere.
- The bridge itself stores its own identity key in `<dir>/data/identity_key`, as every bridge does. It is new for each
  sandbox and `down.sh` deletes it.
- `down.sh` stops only processes that name the sandbox in their command line. Don't keep a `tail` on its logs open.

## Limits

- macOS only, and Claude Code is the only harness.
- The model is a script: it shows how the bridge and Claude Code behave, not how a model answers.
- The stand-in answers only the login server routes that the bridge and the app's sign-in need. Others get a 404, listed
  in `log/login.log`.
