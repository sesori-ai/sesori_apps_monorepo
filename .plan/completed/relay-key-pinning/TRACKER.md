# relay-key-pinning tracker

Decisions answered on 2026-12-14; see [PLAN.md](PLAN.md#decisions). Completed 2026-12-14.

| Step | Repo | Title | Depends on | Status |
|---|---|---|---|---|
| 1 | monorepo | 🌱 [relay-key-pinning] Raise the plan [step 1/7] | — | merged (#3313) |
| 1b | monorepo | 🌱 [relay-key-pinning] Tighten the plan after review [step 1b/7] | 1 | merged (#3315) |
| 2 | auth server | 🚧 [relay-key-pinning] Auth server key directory for bridges and devices [step 2/7] | — | merged (sesori_auth_server#138, 15234d6135), deployed |
| 3 | monorepo | ⚙️ [relay-key-pinning] Shared Ed25519 helpers and handshake v2 models [step 3/7] | — | merged (#3316, 87692ffbc5) |
| 4 | monorepo | 🚧 [relay-key-pinning] Bridge identity key and verified handshake [step 4/7] | 1b, 2, 3 | merged (#3317, a1e47e29d4) |
| 5a | monorepo | 🌿 [relay-key-pinning] Desktop bridge key registration and endpoint overrides [step 5a/7] | 1b, 2, 3 | merged (#3318, 4679b56e0a) |
| 5b | monorepo | 🚧 [relay-key-pinning] Client device key, verified handshake and per-bridge room key [step 5b/7] | 5a | merged (#3320, f76f61952e) |
| 5c | monorepo | ⚙️ [relay-key-pinning] Client refusal states [step 5c/7] | 5b | merged (#3322, 73daa8aaaf) |
| 6 | monorepo | 🌱 [relay-key-pinning] Reconcile security and regression docs [step 6/7] | 4, 5c | merged (#3324, b7a52e2691) |
| 7 | monorepo | 🌱 [relay-key-pinning] Record the verification matrix and retire the plan [step 7/7] | 6 | in PR (matrix passed, no fix PRs) |

Gate: step 2 must be deployed before a release ships steps 4 and 5 (done: deployed). The later flag flip
(`legacyClientsRefused` on by default, about March 2027) is tracked outside this series.

## Verification matrix

Run on 2026-12-14 against origin/main `73daa8aaaf`, the plan's "Highest coverage level" cells. Setup:

- Headless iOS simulator `sesori-dev-1` (slot 1), driven by a throwaway Flutter integration test that signs in,
  optionally selects a computer through `SelectedComputerService.select`, and waits on `ConnectionService.status`.
- Local services only: relay from `sesori_relay_server` master `f8d4744` on `127.0.0.1:8080`; auth server from
  `sesori_auth_server` master `15234d6` (step 2) with throwaway local JWT keys and placeholder provider values, on a
  Docker MongoDB; the slot-1 email account created locally. Every bridge and relay ran under `env -i` with a sandbox
  HOME, against the local endpoints.
- New app: built with `SESORI_AUTH_BASE_URL` and `SESORI_RELAY_URL`. v1.16 app and bridge: a throwaway `v1.16.0`
  checkout with `authBaseUrl` and `relayHost` (plus the `wss` scheme) pointed at the local services; never committed
  and removed afterwards.
- `legacyClientsRefused` was set on the local dev user only for cell 3b and unset right after. Nothing deployed was
  changed.

| Cell | Result | Evidence |
|---|---|---|
| 1. New app × new CLI bridge | pass | Bridge registered its identity key before connecting; the app enrolled its device key (local `deviceKeys` row). First run: bridge logged `key exchange OK` with no legacy line, app reached `connected` and showed the bridge's harness list. Relaunch: `Relay resumed with the stored room key of <bridgeId>`. |
| 2. New app × v1.16 bridge (keyless record without the marker, pinned) | pass | Unpinned first connect was refused (`computerNeedsUpdate`, "not legacy-eligible"). After selecting the computer: `Using an unverified room key from bridge … for this session only`, `connected`. Relaunch did a fresh legacy exchange (`resumed=false`), so no room key was stored. The v1.16 bridge's re-registration by `bridgeId` kept the record keyless and unmarked. |
| 3a. v1.16 app × new bridge, flag off | pass | Bridge logged `serving a legacy (unsigned) key exchange … (v1.16 app)`; the app reached `ConnectionConnected`. |
| 3b. v1.16 app × new bridge, `legacyClientsRefused: true` (local Mongo) | pass | Bridge restarted for a fresh directory cache, then logged `rejected key exchange … legacyClientRefused` on every attempt and never served legacy. The v1.16 app stayed `ConnectionReconnecting` for 60 s and never connected, as the plan expects. |
| 4. Bridge reinstall | pass | Data dir wiped and logged in again: same `bridgeId` (hostKey match), new identity key in the directory. The app (holding a v2 record with the old key) got `rekey_required`, ran a v2 exchange, accepted the new key silently and reached `connected`. |
| 5. Two bridges on one account | pass | Second bridge with `--host-key-override` and its own `--data-dir` registered a distinct `bridgeId` and key, with no `replaced` close on the first. The app switched to it (v2 exchange, `connected`) and back to the first, which resumed with its own per-bridge room-key record. |

No cell found a bug, so there are no step 7 fix PRs. The desktop-hosted key registration stays covered by desktop unit
and integration tests (no macOS cell, as planned).
