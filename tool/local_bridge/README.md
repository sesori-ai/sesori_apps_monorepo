# Local bridge without live servers

Runs a real Sesori bridge with the real Claude Code and the real relay, on one Mac, with no account and no model
costs. Two parts are stand-ins: the login server and the Anthropic API. Use it to reproduce a bridge bug, watch the
exact Claude Code frames, or test a restart.

It never contacts `api.sesori.com` or `relay.sesori.com`: the bridge gets both addresses from `up.sh`, and everything
listens on `127.0.0.1` only.

## Start and stop

Needs macOS, Python 3.10+, Go and Claude Code. Build the bridge and the relay once:

```bash
(cd bridge && dart pub get) && make -C bridge/app build
git clone https://github.com/sesori-ai/sesori_relay_server.git /private/tmp/sesori-relay
go build -C /private/tmp/sesori-relay -o /private/tmp/sesori-relay/relay-bin ./cmd/relay
```

Then, from this folder:

```bash
./up.sh /private/tmp/my-test ../../bridge/app/build/cli/bundle/bin/bridge /private/tmp/sesori-relay/relay-bin
./drv.py 9943 GET /projects
python3 -c 'from drv import *; print(create(9943, "/private/tmp/my-test/work", "SAY hello"))'
./restart.sh /private/tmp/my-test KILL      # or TERM; same data afterwards
./down.sh /private/tmp/my-test ~/my-logs    # the second argument keeps the logs
```

Always run `down.sh`, also after a failed `up.sh`: it stops the processes and deletes the sandbox with its keychain.
If `up.sh` already failed while creating the sandbox, `down.sh` refuses; run `./sandbox.sh destroy <dir>` instead.

| Setting | Meaning |
|---|---|
| `PORT` | First of four ports: login, relay, model, debug server. Default 9940; pick another range for a parallel run. |
| `TAP=1` | Logs Claude Code's stream-json frames to `log/frames-<session>.jsonl`. |
| `CLAUDE_BIN` | Another Claude Code binary. |

`fake_anthropic.py` explains the prompt markers (`SAY`, `CALL`, `PLAN`) that script a turn. All logs are in
`<dir>/log`.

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
- The stand-in answers only the login server routes the bridge needs. Others get a 404, listed in `log/login.log`.
