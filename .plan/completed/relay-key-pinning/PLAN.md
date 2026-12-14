# Relay key pinning: authenticate the phone ↔ bridge handshake

Status: completed 2026-12-14. Every step merged and the full verification matrix passed (results in
[TRACKER.md](TRACKER.md#verification-matrix)). Decided 2026-12-14 (see [Decisions](#decisions)). Code read on
`sesori_apps_monorepo` origin/main `ebe4b3ba3e`, `sesori_relay_server` origin/master, `sesori_auth_server`
origin/master, and the `v1.16.0` tag (a1a7218). Progress: [TRACKER.md](TRACKER.md).

## Decisions

Answered by the user on 2026-12-14. Where they differ from the first draft, they win, and the text below already
follows them.

- **Q1 = C. Trust rests on the auth-server key directory.** Each bridge and each app install has an Ed25519 identity
  key. Adding, replacing or deleting a key requires the account's **refresh token**, which the relay never sees. QR
  codes and short-code compares come later and are not part of this series.
- **Q2 = keep allowing v1.16 apps for now.** An updated bridge still accepts the unsigned legacy exchange from an old
  app. The refusal path is built now but sits behind a server-side flag that stays **off**; a later small PR flips it
  (target about March 2027, tracked outside this series). Updated apps always verify the bridge, updated bridges always
  verify updated apps, and an updated app never falls back to an unsigned bridge that the directory gives a key.
- **Q3 = silent.** When the directory shows a new key for a computer (usually a reinstall), the app accepts it without
  a notice.
- **Sesori decisions:** `rekey_required` stays unsigned. Replay protection for room-key frames is the next plan right
  after this series. Room-key rotation on device removal comes later.

## 1. How pairing works today

There is no pairing step. The bridge (CLI or desktop-supervised) logs in to the account through the browser (OAuth
PKCE) and registers at the auth server (`POST /auth/bridges`, access token). On the same machine the hostKey match
gives it back the same `bridgeId`, so a reinstall keeps the id. The phone logs in to the same account. Both open a WSS to
the relay and send `auth{token, role, bridgeId}` in plaintext to the relay. The terminal QR code
(`app_onboarding_formatter.dart`) is only an app-store link.

The handshake runs on every bridge run, because the room key is per run (`orchestrator.dart:722`):

1. Phone → bridge, plaintext binary JSON: `key_exchange{publicKey: E_p}` (fresh X25519).
2. Bridge (`key_exchange.dart`) → phone: `E_b || encrypt_{HKDF(DH(E_b,E_p))}(ready{publicKey, roomKey})`. It answers
   *any* key exchange. There is no identity on either side.
3. The phone stores the room key in secure storage, as a single key for every bridge (`room_key_storage.dart`). All
   later traffic, both directions and all devices, uses that one room key (XChaCha20-Poly1305).
4. On reconnect the phone sends `resume`, encrypted with the stored room key. If the bridge can't decrypt it (it
   restarted), it answers with plaintext `rekey_required` (`orchestrator.dart:3640`). The phone clears the key and goes
   back to step 1 (`relay_client.dart:335`).

The relay (`internal/relay/handler.go`) only forwards binary frames with a 2-byte connId and never looks inside them.
**The relay needs no changes for this plan.**

**The gap is bigger than MITM.** The relay sees every access token in `auth`. So whoever runs the relay, or holds any
access token, can (a) MITM a phone's handshake and (b) connect as a new "phone", get the room key, and drive the
user's agents on their computer. Pinning the bridge key only fixes (a). The bridge must also authenticate the phone.

**Out-of-band channels.** (1) The auth server reached over TLS: the relay never sees **refresh tokens**, only access
tokens. So a key write that requires a refresh token can't be forged by the relay or by an access-token thief. (2) The
terminal or desktop window can show a QR or a fingerprint. (3) The desktop app has a loopback control channel to the
bridge it hosts. Phase 1 uses (1) and, for desktop-hosted bridges, (3). (2) is a later option.

Refresh tokens are stateless JWTs checked against `users.tokenVersion` (`AuthService.refreshAuthTokens`); using one does
not rotate it. A key write verifies the refresh token the same way and takes the `userId` from it.

## 2. Design (phase 1)

**Keys.**
- Bridge: an Ed25519 identity key pair, created on first run and stored in the bridge data directory next to
  `token.json` and `bridge_id`. It is written through `writeRestrictedFile`, with mode 0600 in a 0700 directory. Today
  the bridge uses no OS keychain anywhere, and this key is no more sensitive than the refresh token beside it.
- Each app install (phone and desktop): an Ed25519 device key pair in `flutter_secure_storage`, the store that already
  holds the room key and the tokens.

**Auth server as a key directory.** New work in `sesori_auth_server`. It deploys on merge, so every change is additive
and safe for v1.16 clients and today's bridges.
- `PUT /auth/bridges/:bridgeId/identity-key` `{refreshToken, identityKey}` sets or replaces the key of a non-revoked
  bridge the refresh token's user owns. Replacing is allowed (reinstall, Q3); clearing is not.
- `POST /auth/device-keys` `{refreshToken, publicKey}` enrolls a device key (idempotent per user and key).
  `POST /auth/device-keys/delete` `{refreshToken, publicKey}` removes one; the app calls it at logout, before
  `/auth/logout`. An access token alone can never add, replace or delete a key.
- Keys travel as standard base64 with padding (44 characters for 32 bytes, one spelling per key).
- Readable with an access token (public keys are harmless to leak):
  - `BridgeSummary.identityKey` (nullable) and `BridgeSummary.legacyHandshakeAllowed`, in `GET /auth/bridges` (the
    only endpoint that returns `BridgeSummary`; `/auth/me` no longer lists bridges);
  - `GET /auth/device-keys` → `{deviceKeys: [{publicKey, createdAt}], legacyClientsRefused}`.
- `legacyHandshakeAllowed` is computed by the server: true only for a bridge record with no `identityKey` that was
  created **before** this deploy. Records created by the new server carry a marker, so a record that an access-token
  holder creates (`POST /auth/bridges`) or that replaces a revoked one is never legacy. A key, once set, is never
  cleared, so `legacyHandshakeAllowed` only ever goes true → false.
- `legacyClientsRefused` is the Q2 switch the bridge reads. It is `users.legacyClientsRefused` when set, else the
  server default `false`. No endpoint writes it; the later flip PR changes the default. The per-account field lets the
  verification step test the refusal path on a dev account.
- No new env keys and no relay changes.

**Desktop-hosted bridges.** They get only an access token over the control channel (`ControlMessage.tokenResponse`) and
have no refresh token. The bridge sends its public key to the desktop app as `identityKey` on the existing `registered`
control message (beside `bridgeId`), and the app registers it with its own refresh token.

**Handshake v2.** It keeps the same frames and round trip; the existing messages get new nullable fields, so v1.16
peers still parse them.
- `key_exchange{publicKey: E_p, deviceKey: I_p, signature: Sign_Ip("sesori-kx-v2/phone" ‖ E_p ‖ I_p)}`
- The bridge checks the signature and checks that `I_p` is in the account's directory. It refetches the list on a
  miss, and before use when the cache is older than 10 minutes. If the fetch fails, it rejects.
- Reply: `E_b ‖ enc(ready{publicKey, roomKey, bridgeId, identityKey: I_b, signature: Sign_Ib("sesori-kx-v2/bridge" ‖ E_p ‖ E_b ‖ I_p ‖ bridgeId)})`.
- The phone checks that `I_b` equals the directory key for `bridgeId` (refetching `GET /auth/bridges` once on a miss or a
  mismatch, then accepting a changed key silently, Q3) and checks the signature. Only then does it store the room key.
  It takes the target `bridgeId` from this signed field, not from the relay's `bridge_connected` notice
  (`connection_service.dart:469`).
- On rejection the bridge sends plaintext `key_exchange_rejected{reason}`, an enum with an `unknown` fallback.

Why signatures and not Noise: `package:cryptography` (already in shared, bridge and app, and already used for Ed25519
in the desktop update check) has Ed25519 and X25519 but no Noise. Two signatures over fresh ephemerals fit the existing
frames, so old peers still parse them. The room key is encrypted to `E_p`, so replaying a captured phone message gets
the attacker nothing. The bridge signature binds `E_b`, `I_p` and `bridgeId`, which stops key swaps and mis-routing.
Noise IK/XX would mean a hand-rolled state machine and a new frame format.

**Legacy rules (Q2).** The legacy allowance covers only clients that cannot speak v2.
- **Updated bridge.** A `key_exchange` that carries `deviceKey` or `signature` is v2 and must verify; a bad or unknown
  key is rejected and never falls back to legacy. A `key_exchange` with neither field is a v1.16 app: the bridge
  accepts it unless the directory says `legacyClientsRefused` (same cache rule as above; a failed fetch rejects).
- **Updated app.** It sends only v2. It accepts an unsigned `ready` only when all of these hold:
  - the connection is pinned to the app's **own** target (`config.bridgeId`, the id it sent in `auth`). An unsigned
    `ready` carries no `bridgeId`, so the check never runs on a relay-reported id (`bridge_connected`), and an unpinned
    connection never takes the legacy path or adopts a target from a legacy session. Otherwise the relay could name any
    old keyless record (say, a laptop never removed) and MITM the app through it;
  - a **fresh, uncached** directory fetch for this check succeeds and lists the target with
    `legacyHandshakeAllowed == true`. A cached list may predate the bridge's update, and the value only moves
    true → false, so only a fresh `true` counts. A failed fetch, or a target missing from the list (for example a
    revoked record), means refuse. The fetch fails closed and does not go through the fail-soft
    `RegisteredBridgesService` (which also depends on `ConnectionService` and would form a cycle). Its owner is
    named under "Ownership" below;
  - it holds no v2 room-key record for that `bridgeId`.

  A legacy room key is used for that session only and is never stored. Anything else needs a verified v2 `ready`. So
  once the directory shows a key for a bridge, or the app has completed v2 with it once, no one can downgrade that app:
  not the relay, and not an access-token holder, who can neither clear the key nor make a new record legacy.
- **Key before first connect.** An updated CLI bridge registers its key before it first connects to the relay after the
  update; a desktop-hosted bridge hands its key to its app first. A failed registration is logged and retried later
  and does not block connecting. While a bridge's record has no key, the updated bridge is still in the downgrade
  window, so this ordering keeps that window closed in practice.
- A v1.16 bridge whose record is created after the deploy (an install from an old pin, or a re-register after a
  revoke) is never legacy, so updated apps can't reach it. The app shows that as "this computer needs an update",
  not as a generic failure. Bridges auto-update, so this is rare.

**What stays open until the flag flips.** While `legacyClientsRefused` is false, anyone who holds an access token
(including whoever runs the relay) can send an unsigned `key_exchange`, pose as a v1.16 app, and get the bridge run's
room key. Because all devices share one room key per run, that reads every device's traffic for that run and can drive
the agents. This series closes MITM against updated pairs and stops a token holder from posing as an *updated* phone;
the "pose as an old app" path closes only when the flag flips. Each updated bridge logs a warning line when it serves a
legacy exchange, so the share of old apps is visible before the flip.

**Plaintext control messages, all listed.**

| Message | Direction | Verdict |
| --- | --- | --- |
| `auth`, `bridge_connection_observed`, `bridge_connection_notification_policy` | client → relay | Addressed to the relay; out of scope. |
| `bridge_connected`, `bridge_disconnected`, `bridge_presence` | relay → phone | Can only cause reconnects or wrong presence, which is the same as dropping frames. The one trust use (adopting `bridgeId`) moves to the signed `ready`. |
| `phone_connected`, `phone_disconnected` | relay → bridge | Cleanup only; denial of service at most. |
| `key_exchange`, `ready` | phone ↔ bridge | Signed, as above. |
| `resume`, `resume_ack` | phone ↔ bridge | Already authenticated by the room key (AEAD). |
| `rekey_required` | bridge → phone | **Stays unsigned (decided).** It only forces a re-handshake, and that is now authenticated; the relay can force the same by dropping frames. A signature would add no protection. |

`key_exchange_rejected` is in the same class as `rekey_required`.

**Multiple bridges, and resume.** Each bridge has its own directory key, and the phone checks per `bridgeId`.

Resume today is not tied to any bridge. `_tryResume` accepts any `resume_ack` that decrypts with the one stored key, so
anyone who knows that key could answer as any computer and skip v2 entirely. The fix:
- Store the room key under a **new** storage key as `{bridgeId, I_b, roomKey}`, written only after a verified v2
  `ready`. This record is also the app's local pin for the legacy rule above.
- Resume only when the target `bridgeId` matches.
- Delete the old `relay_room_key` once.

What remains is that every enrolled device shares the run's room key, so one device could impersonate the bridge to
another. Enrolled devices are trusted; per-device room keys are a later phase.

**Reinstall or key loss.** On the same machine the bridge keeps its `bridgeId` (hostKey match), creates a new key and
registers it with its fresh login's refresh token. The directory then holds the new key, and apps accept it silently
(Q3). A lost device key means the device enrolls a new key; the old one is deleted at logout.

**Complexity budget.**
- New persistent state:
  - the bridge identity key file;
  - the device key in secure storage;
  - the room-key record, which replaces the old one;
  - in the auth server: the `deviceKeys` collection, the bridge `identityKey` field and its creation marker, and the
    optional `users.legacyClientsRefused` field.
- New in-memory state: the bridge's cache of the device-key directory (refetched on a miss and when stale).
- The room-key record `{bridgeId, I_b}` doubles as the app's "this bridge completed v2" pin, so no separate pin map.
- Deliberately not added: bridge-side local pinning of phones, per-device room keys, signing `rekey_required`, OS
  keychains for the bridge, QR pairing, a key-change notice (Q3), an "enrolled device" account flag (dropped with Q2),
  a cap on device keys per account.

## 3. Migration and compatibility

The room key migrates by being dropped: the new app deletes the old `relay_room_key` once, so it can't resume with a
key that a legacy handshake may have leaked.

Existing logins **enroll silently**: on first start, the new app and the new CLI bridge register their key with the
refresh token they already hold (a desktop-hosted bridge through its app). No re-login and no QR.

The `v1.16.0` handshake is byte-identical to main (only `messages.dart` gained two lines since the tag). By pair:
- **New app ↔ new bridge:** v2 both ways.
- **New app ↔ v1.16 bridge:** legacy, session-only, while the directory says `legacyHandshakeAllowed` and the app holds
  no v2 record for it. Bridges auto-update, and the 2.0 home already shows the computer as outdated.
- **v1.16 app ↔ new bridge:** legacy, accepted while `legacyClientsRefused` is false (Q2). After the flip, the bridge
  answers `key_exchange_rejected`, which v1.16 treats as a failed handshake and keeps retrying; that is the flip PR's
  concern, not this series'.
- **v1.16 app ↔ v1.16 bridge:** unchanged.
- The auth server change is additive: new fields and endpoints only, `/auth/logout` and `/auth/revoke` unchanged, so it
  deploys alone before any client ships.
- 2.0-only contracts are unreleased, so no migration code is needed for them.
- Removing the legacy path entirely belongs to `sesori-1x-removal`, once the v1.16 share is low.

## 4. Platform notes (bridge)

- **macOS and Linux:** `chmod 600/700`, as for `token.json`. A Linux headless server often has no libsecret, which is
  one more reason to keep a file.
- **Windows:** `hardenPath` does nothing; the key relies on the user-profile ACL. Also, `writeRestrictedFile` on Windows
  writes the file directly, with no temp file and rename, so a crash can leave a half-written key. Write the key through
  a temp file and rename on Windows too. An unreadable key is treated as key loss: create a new key and re-register.
- **All platforms:** Ed25519 runs as pure Dart in the AOT bridge on every platform, and the cost is trivial. The desktop
  app on Linux depends on libsecret for its device key, the same as for today's room key.

## 5. Phase 1 PRs (series `relay-key-pinning`)

Steps that touch different repos or files run in parallel; a dependent step stacks on its parent's branch. A step
that grows past the soft cap splits into `4.a` / `4.b` and so on, with the tracker updated.

1. 🌱 Raise the plan in `.plan/active/relay-key-pinning/`.
2. 🚧 **auth_server** (separate repo, deploys on merge): the `deviceKeys` collection and its endpoints; the bridge
   identity-key endpoint; refresh-token verification for every key write; `identityKey` and `legacyHandshakeAllowed`
   in `BridgeSummary`; `legacyClientsRefused`; tests. Must be live before steps 4 and 5 ship in a release.
3. ⚙️ **shared**: Ed25519 key generation, sign/verify and the two transcript helpers in `RelayCryptoService`; the new
   nullable fields on `RelayKeyExchange` and `RelayReady`; `key_exchange_rejected` and its reason enum;
   `BridgeSummary.identityKey` and `legacyHandshakeAllowed`; the device-key request and reply models; `identityKey`
   on the `registered` control message for the hosted bridge's key; codegen.
4. 🚧 **bridge**: the identity key store and its registration before the first relay connect (CLI: own refresh token;
   desktop-hosted: the control message); the device directory cache; v2 in `KeyExchangeManager` and the orchestrator;
   the legacy rule; a hidden test-only host-key override for step 7; tests, including MITM. Owners as below.
5. 🚧 **client** (module_core, module_auth, app and desktop): the device key and silent enrollment; deletion at logout;
   registering the hosted bridge's key on desktop; v2 in `relay_client.dart`; the per-bridge room-key record and resume
   binding; the downgrade rule with its fresh, fail-closed directory fetch; the rejected and "computer needs an
   update" states; `--dart-define` overrides for the auth base URL and relay host (production by default) for step 7;
   tests, including MITM. Owners as below.

**Ownership (steps 4 and 5).** The transport stays independent of the directory; it receives narrow inputs.
- **Bridge.** The auth side owns registration, storage and directory policy; `KeyExchangeManager`
  (`foundation/key_exchange.dart`) only computes the exchange from the inputs it is given.
  - Storage: a bridge identity key store under `auth/`, next to the token and `bridge_id` storage.
  - Directory access and cache policy: a device-key directory repository (the 10-minute cache, refetch on a miss,
    fail closed) over the auth API.
  - Registration: one flow driven by `BridgeRegistrationService`'s registration events, which already fire for the
    initial registration and after the bridge id changes. On each event it compares the directory key with the local
    key and, if they differ, delivers it: the CLI through `PUT .../identity-key` with its own refresh token, a
    desktop-hosted bridge through the control message. The two are delivery options of the same flow.
  - Wiring: the orchestrator resolves the decision for an incoming `key_exchange` (verified device key, or legacy
    allowed/refused) from the directory repository and passes the identity key pair, `bridgeId` and that decision into
    `KeyExchangeManager`.
- **Client.** `RelayClient` (`capabilities/relay/`, foundation) never imports `BridgeRepository` (Layer 2), which would
  invert the layering. It consumes two narrow interfaces declared beside it: a device signer (the device key) and a
  bridge key lookup that returns a fresh, uncached `{identityKey, legacyHandshakeAllowed}` for one `bridgeId`, or fails.
  Their implementations, backed by secure storage and by `BridgeRepository`, are wired at composition time (DI). Both
  `ConnectionService` and `ComputerPeekClient` (which builds its own `RelayClient` with in-memory room-key storage) get
  the same two interfaces, so a peek follows the same v2 and legacy rules; with in-memory storage it simply never has
  a local record.
6. 🌱 Reconcile docs: `docs/SECURITY.md`, `docs/HOW_IT_WORKS.md`, and the regression docs `bridge-connectivity.md`,
   `multi-computer.md` and `client-persistence.md`.
7. 🌿 Verification matrix, then retire the plan to `.plan/completed/relay-key-pinning/`.

Steps 4 and 5 both stack on step 3 and run in parallel.

**Tests.**
- Unit tests:
  - auth_server: a key write with only an access token, including an access token passed in the `refreshToken`
    body field, or with a bad or revoked refresh token, gets 401 (one shared refresh-token verifier, extracted from
    `refreshAuthTokens`, checks the token type and `tokenVersion`; `TokenService.verifyRefreshToken` alone also accepts
    access tokens); a
    refresh-token write succeeds; another user's bridge gets 404; listing works with an access token;
    `legacyHandshakeAllowed` is true only for an old keyless record and false after a key is set, for a new record, and
    for a record re-created after revoke; `legacyClientsRefused` defaults to false and follows the user field.
  - shared: sign and verify; every tampered field fails; JSON round-trips of the new fields, and old JSON without them.
  - bridge (`key_exchange_test.dart`, `resume_test.dart`): a valid device gets a signed `ready`; an unknown device and
    a bad signature are rejected with no room key sent; a v2 field set never falls back to legacy; legacy works while
    the flag is off and is rejected when it is on or when the directory can't be fetched.
  - client (`relay_client_test.dart`): a bad signature, the wrong `bridgeId`, and an unsigned `ready` from a bridge that
    has a directory key or a local record all fail, and **no room key is persisted**; a changed directory key is
    accepted silently; `rekey_required` leads to a successful v2 handshake.
- **MITM tests**, with a fake relay built on `client/module_core/test/helpers/fake_relay_bridge.dart` and the bridge's
  `supervised_e2e_test.dart` wiring:
  - **key swap:** the relay swaps both ephemerals; the phone rejects, and the bridge never encrypts the room key to the
    relay's key under a v2 exchange;
  - **replayed exchange:** the relay replays a captured signed `key_exchange` and gets a `ready` it can't decrypt;
  - **token holder posing as a new updated phone:** a fresh device key it could not enroll is rejected;
  - **forged resume:** a `resume_ack` forged with the pre-upgrade room key, or with another bridge's record, is
    ignored;
  - **downgrade of an updated app:** the relay answers with an unsigned `ready` for a bridge the directory has a key
    for, or one the app holds a v2 record for; the app refuses and stores nothing. Also after an access-token holder
    revokes and re-registers the bridge record; when only a cached directory list still says legacy; and on an
    unpinned app where the relay reports an old keyless `bridgeId`;
  - a forged `rekey_required` still ends in an authenticated re-key.
- **Highest coverage level:** E2E on a headless iOS simulator (`xcrun simctl boot`, never Simulator.app), using the
  `sesori-local-testing` slots with a local relay and auth server. Cells:
  - new app × new bridge (CLI);
  - new app × v1.16 bridge;
  - v1.16 app × new bridge, with the flag off (works) and with `legacyClientsRefused` set on the dev account
    (rejected);
  - bridge reinstall (key changed, accepted silently);
  - two bridges on one account.
  - The desktop-hosted key registration is covered by desktop unit and integration tests; there is no macOS device
    cell.
- **Fixtures for the matrix.** The standard slots point at the hosted API and relay, so step 7 sets up:
  - **Local services:** the relay from `sesori_relay_server` (`make run`) and the auth server from `sesori_auth_server`
    at the step-2 head (`npm start` with a local env; there is no `start:local`) on a local MongoDB. Bridges use `--relay` and `--auth-backend`. The new
    app is built with the step-5a `--dart-define` overrides `SESORI_AUTH_BASE_URL` and `SESORI_RELAY_URL` (full URLs,
    scheme included). The v1.16 app is built from a throwaway checkout of the
    `v1.16.0` tag with `authBaseUrl` and `relayHost` edited to the local services, never committed. The simulator
    reaches the host's `localhost` directly. If the local auth server needs decrypted SOPS secrets to start, the
    step stops and asks.
  - **Distinct host identities:** two CLI bridges on one machine share the machine id, so they register the same
    bridge. The second bridge runs with the step-4 hidden host-key override and its own `--data-dir`.
  - **An eligible v1.16 bridge:** a v1.16 bridge registered now gets the new-record marker and is never legacy. So step
    7 inserts a keyless bridge record without the marker into the local MongoDB, writes its `bridgeId` into the v1.16
    bridge's data-dir `bridge_id` file (re-registration by `bridgeId` updates that record and adds no marker), and
    pins the app to it by selecting that computer before connecting.
  - **Refusal case:** `legacyClientsRefused: true` set on the dev user in the local MongoDB.

**Plan review (opus sub-agent, 2026-12-14).** It confirmed:
- the handshake is sound against replay, unknown-key-share and misbinding;
- the relay never sees refresh tokens, and its only internal endpoint (`/internal/bridge-status`) can't write keys;
- the plaintext message list is complete.

It found four gaps, all fixed in this version: resume was not bound to the bridge, an access-token holder could
re-enable legacy, desktop-hosted bridges have no refresh token, and the device cache never went stale.

**Second review (opus sub-agent, 2026-12-14, after the decisions).** It checked the legacy rules against the code and
found four more issues, all fixed above: the legacy check must run on the app's own target, never a relay-reported id;
it needs a fresh fetch that fails closed; that fetch can't reuse the fail-soft `RegisteredBridgesService`; and the
refresh-token verifier must reject access tokens. It confirmed the creation marker is safe (`BridgeRepository.register`
is the only insert and always mints a new id), that the "pose as an old app" gap is stated, and that the auth change
deploys alone.

Known
limitations stay: a refresh token covers the whole account, so any enrolled device can replace any bridge's key, and
with Q3 = silent nothing surfaces that; and Q2 leaves the "pose as an old app" path open until the flag flips, as
described above.

**Cleanup.** The single `relay_room_key` storage key and its reader go away in step 5, replaced by the per-bridge
record. The trust use of the relay's `bridge_connected` `bridgeId` goes away in step 5. The legacy handshake paths stay
until `sesori-1x-removal`; steps 4 and 5 list them in `.plan/active/sesori-1x-removal/CLEANUP.md`.

## 6. Later phases (rough)

- Replay protection for frames under the room key (the next plan after this series). Today the relay could replay an
  encrypted "send prompt" request.
- Flip `legacyClientsRefused` to true by default (about March 2027), once the v1.16 share is low.
- Rotate the room key when a device is removed or logs out. Today a removed device keeps the run's key until the
  bridge restarts.
- Optional protection against the operator: fingerprints in Settings → Computers, QR verification, short-code compare,
  and a "new device authorized" notice on the computer.
- Drop the legacy handshake through `sesori-1x-removal`.
- Per-device room keys, so one device's compromise doesn't cover the others.
