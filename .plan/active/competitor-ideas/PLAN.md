# Competitor ideas: Muse Code, event compression, harness switch, devices list

## Status and scope

- Date: 2026-12-11. Planning base: `origin/main` at `4ecc461bca`.
- Source: the owner picked four ideas seen in competing products:
  1. Meta's Muse Code as a harness.
  2. Switching agent or model mid-chat while keeping the context.
  3. Relay compression. Paseo claims 80%.
  4. A connected-devices list in Settings.
- Phase 1 is detailed below and is this plan's PR series. Later phases are what-and-why bullets only. Each becomes its own
  plan when it starts.
- Repositories: phase 1 touches only this monorepo. The relay (`sesori_relay_server`) and the auth server
  (`sesori_auth_server`) don't change in phase 1.

## Findings

### 1. Muse Code: available, and it speaks ACP

- **What it is.** Meta's terminal coding agent. It shipped as a beta on 2026-08-05 with the Muse Spark 1.2 model.
  - The binary is `muse`, installed with `curl -fsSL https://dev.meta.ai/install.sh | bash`.
  - Sources: Meta's [launch post](https://developer.meta.com/ai/resources/blog/build-with-muse-code/) and its
    [Zed ACP page](https://zed.dev/acp/agent/muse-code).
- **Registry entry (checked 2026-12-11).** The ACP registry (`cdn.agentclientprotocol.com/registry/v1/latest/registry.json`)
  lists `muse-code` 1.4.28, with these fields:
  - `distribution.binary`, with one raw executable and its sha256 for each of the six targets: darwin, linux and
    windows, each on aarch64 and x86_64. The downloads are served from `lookaside.facebook.com`.
  - Launch with `./muse acp` and the environment variable `MUSE_EXPERIMENTAL_ACP=on`.
  - License: proprietary.
- **Live probe (2026-12-11).** On darwin-aarch64 the binary's sha256 matched the registry. I ran it under `env -i` with
  a throwaway HOME, sent `initialize` and `session/new`, then deleted the binary and the HOME.
  - **Download size.** 463 MB for this one binary.
  - **Version.** `muse --version` reports `Muse Code 1.4.28 (1.4.28-R10562.1)`.
  - **Capabilities.** The `initialize` result lists:
    - `loadSession: true`;
    - `sessionCapabilities` `list`, `resume` and `additionalDirectories`;
    - image and embedded-context prompts, but no audio;
    - MCP over `http`, but not `sse`.
  - **Authentication.** `authMethods` has one entry, `muse-login`: "Sign in with a device code shown in your browser."
  - **Without a login.** `session/new` fails with "log in to Muse before opening a session".
  - **Other commands.** The CLI also has `login`, `exec` (headless), `sessions`, `usage` and `serve`. `serve` is
    Muse's own MSP protocol over stdio.
- **Comparison with the existing plugins.** Muse Code is an ordinary ACP harness, like Copilot, Grok, Cursor,
  Antigravity, DeepSeek, Hermes and Oh My Pi.
  - All of those build on `bridge/sesori_plugin_acp`.
  - The closest template is `bridge/sesori_plugin_copilot`, about 1,400 lines. Its plan was
    `.plan/completed/github-copilot-harness/`. Copilot also requires a local login (`copilot login`) and has a
    six-target managed manifest with digests.
  - Antigravity is much larger, about 6,600 lines, because its seams are specific to that harness. Muse Code needs none
    of that.
  - Neither the TS SDK nor `muse exec --json` is needed, because ACP covers live turns, history (`session/load`),
    listing and resume.

### 2. Switching agent or model mid-chat

- **Models already switch mid-chat.** Within one harness, the composer's model, effort and fast-mode picker
  (`AgentModelButtons`, from `.plan/completed/composer-model-effort/`) applies to the next prompt. That covers Sesori's
  chat too, because it reuses the session detail composer. No work is planned for model switching.
- **The gap is changing the harness.** In `sesori_agents`, each agent and orchestrator row has one `sessionId` and one
  `pluginId` for life (`bridge/app/lib/src/api/database/tables/sesori_agents_table.dart`).
- **This is the sesori-pivot "harness change through a compressed handoff" design.** It is in
  `.plan/completed/sesori-pivot/PLAN.md`, under later phases:
  - The history shows "Harness changed to X", and earlier history stays visible.
  - It works when the old harness is down.
  - The summary is written in a one-off compress session on the new harness, from `chat_history.db` from the last
    compaction onward. The old plugin's history only fills gaps (rows whose `syncedAt` is null).
  - A per-agent session chain is persisted (`agentId → sessionId, pluginId, startedAt, reason`), and its history rows
    are kept from being pruned.
- **It is not the send-to-session backend.** `SessionSendService` (`bridge/app/lib/src/services/session_send_service.dart`)
  asks the source session's own agent to write the summary in a normal turn, so the old harness must be running. The
  pivot design reuses only its transcript saving and delivery. The send-to-session UI went in pivot step 28. Its merge
  backend stays for `merge_agent`, and the handoff leftovers are listed in `.plan/active/sesori-1x-removal/CLEANUP.md`.
- **Verdict.** The same design, still unbuilt. It's the largest of the four ideas, because it needs a new persisted
  chain, a compress job and history UI, so it comes later.

### 3. Relay compression: measured

**What is compressed today:**

- **WebSocket `permessage-deflate`: off.** The relay calls `websocket.Accept(w, r, &websocket.AcceptOptions{})` with
  `coder/websocket` v1.8.12, whose zero `CompressionMode` is `CompressionDisabled`. Turning it on would gain nothing:
  every frame is XChaCha20 ciphertext, which doesn't compress.
- **App-level deflate: responses only.** Since transcript-history step 3 (#1876), compression happens before
  encryption:
  - A `RelayRequest` sets `acceptsDeflatedResponse`. The bridge answers with marker byte `0x00` followed by raw
    deflate, inside the AEAD (`bridge/app/lib/src/foundation/relay_plaintext_codec.dart`).
  - The app asks on every request except the attachment fetch.
  - That plan measured about 4.5× smaller transcript pages on dev data.
- **Not compressed: SSE events and app-to-bridge requests.**
  - Transcript-history decision P7 kept SSE plain because "events are small and deflate poorly one by one".
  - `SseManager` (`bridge/app/lib/src/sse/sse_manager.dart`) JSON-encodes each event twice: the event, then the
  `sse_event` envelope with the event as an escaped string. That result is what gets encrypted.
- **The app can already decode deflated events.** It inflates every decrypted plaintext that starts with `0x00`,
  whatever the message type, through `_decodeRelayPlaintext` in
  `client/module_core/lib/src/capabilities/relay/relay_client.dart`. So the decoder ships today, and only the bridge's
  send side and a negotiation flag are missing.

**How I measured.** A throwaway Python script, not committed, built the exact `sse_event` envelope for 20 synthetic
agent turns (7,269 events).

- **Turn shape.** Each turn has a prompt, then 6–14 steps.
- **Each step:**
  - streamed text as `message.part.delta` events of 4–40 characters;
  - zero to three tool parts, each sent as pending, then running, then completed with output;
  - `message.updated` at the start and end of the step;
  - status and session updates around the turn.
- **Content is real repository text:**
  - Dart sources for file reads;
  - `git show` patches for edits;
  - `git log` output;
  - plan prose for the text the assistant writes.
- **Method.** I compressed each message on its own, then counted the 41-byte AEAD overhead per frame. The dictionary
  rows used a dictionary built from 30 other synthetic turns, so they are optimistic.

| SSE, 20 turns: 3,104 KiB of plaintext, 3,395 KiB on the wire | Saved on the wire |
|---|---|
| Raw deflate per message, no shared state | **33.5%** |
| zstd per message, no dictionary | 29.0% |
| Raw deflate per message with a 32 KiB preset dictionary | 60.2% |
| zstd per message with a 16 KiB trained dictionary | 59.5% |
| One deflate stream per connection with a sync flush per message, like `permessage-deflate` with context takeover | 77.5% |
| *For comparison: one transcript page response, already deflated in production* | *87.7%* |

**Where the SSE bytes go:**

| Event type | Share of bytes | Average size | Saved by deflate per message |
|---|---|---|---|
| `message.part.delta` | 48.5% | 294 B for about 22 characters of text | 24.6% |
| `message.part.updated` for tools | 36.2% | 1,240 B | 53.8% |
| `message.part.updated` for other parts | 9.5% | 496 B | 34.5% |
| `message.updated` | 5.4% | 393 B | 34.2% |

94% of events are under 512 B and carry 68% of the bytes. A streamed delta is mostly envelope: ids, field names and
the escaped inner JSON.

**What the numbers mean:**

- **Responses already beat Paseo's claim.** Transcript pages, lists and every routed response already save about 80–88%.
- **The SSE stream is the uncompressed part.**
  - Deflating each message on its own recovers about a third. It needs no new state and reuses the shipped codec and
    decoder.
  - Only a stateful per-connection stream reaches Paseo's 80%.
- **The real ratios may differ.** The synthetic turn mix and delta sizes are estimates, because I couldn't capture real
  user traffic without reading private data. Delta granularity varies by harness.

### 4. Connected devices

- **Computers are already listed.** Settings › Computers is in `client/module_app_ui/lib/src/features/settings/computers_view.dart`,
  from `.plan/completed/computer-management/`. It lists every bridge on the account with:
  - platform, online status and last seen;
  - Switch, Rename and Remove.
  The data comes from auth `GET /auth/bridges` (`BridgeSummary`) and the relay's `bridge_presence` notices.
- **Phones and desktop apps are not listed anywhere. What each part of the system knows:**
  - **Auth server.** It has `deviceTokens`, one row per push registration: `platform` (ios, android, macos, windows,
    linux), the client-generated `deviceId`, `createdAt` and `updatedAt`. It also has one `settingsConfiguration` per
    `(userId, deviceId)`.
    - Missing: a device name, a real last-active time (`updatedAt` moves only when the token changes), and any list
      route. Today `GET /auth/app-clients/status` answers only whether any app client is registered.
    - Refresh tokens are stateless JWTs with a per-user `tokenVersion`. So "sign out everywhere" is possible, but
      signing out one device isn't, without per-device refresh sessions.
  - **Relay.** It holds live phone connections in memory, but has no phone identity beyond the plaintext
    `bridge_connection_observed {deviceId}` that the app sends for notification dedupe. It reports bridge status to
    auth (`/internal/bridge-status`), but nothing about phones.
  - **Bridge.** It sees `phone_connected {connId}` for its own live connections, without device identity.
- **What the UI needs:** a list route on auth for the account's app clients, a device name sent at registration, a
  last-active time, and a section on the Computers page. Both apps already depend on `device_info_plus`. All of it
  needs the auth server, so none of it fits a client-only phase 1.

## Phase order

- **Phase 1 (this plan):**
  - **Muse Code as a harness.** It's the highest value: a new harness Meta is marketing, built from a proven template.
    Its only wire change is one new `Harness` enum value. The rest stays inside its own plugin and the app's plugin
    registry.
  - **Deflate SSE events for apps that ask.** About 33% less event traffic for one small, negotiated wire field, with
    a codec and decoder that already ship.
- **Phase 2: the app-clients list in Settings.** Needs the auth server, plus client changes.
- **Phase 3: changing the harness through a compressed handoff.** The pivot design. It's the largest and touches
  persistence.
- **Later: stronger event compression**, only if real traffic shows the SSE stream matters after phase 1.

## Phase 1 decisions

| # | Decision | Why |
|---|---|---|
| D1 | Muse Code is a new `bridge/sesori_plugin_muse` package on `sesori_plugin_acp`, modelled step for step on `sesori_plugin_copilot`. Its stable plugin id is `muse` and its display name is "Muse Code". | Same seam and lifecycle as Copilot, so no new framework. |
| D2 | Launch with `muse acp` and `MUSE_EXPERIMENTAL_ACP=on`, exactly as the registry entry does. | It's the vendor's own published launch contract. |
| D3 | Login is local in phase 1: the user runs `muse login` on the computer, and setup reports that when Muse isn't logged in, as Copilot does with `copilot login`. The stock ACP `initialize` authenticates with the first non-terminal method whenever `authMethods` is non-empty (`acp_protocol.dart` `requiresAuth`, `acp_agent_api.dart` `_firstNonTerminalAuthMethod`). Muse lists only `muse-login`, a browser device-code flow, so step 3 first records `authenticate muse-login` fixtures for both states: logged in and logged out. It then chooses the `authMethodId` override, as Copilot, Cursor and Oh My Pi do. The override either skips `authenticate` and maps the `session/new` refusal to the local-login state, or keeps it only if a logged-in `authenticate` returns at once and a logged-out one fails fast. Logging in from the phone through `muse-login` is a later bullet. **Chosen in step 3:** skip `authenticate` (`authenticatesOnConnect` off) and map the `session/new` `auth_required` refusal; see TRACKER. | Keeps phase 1 to the Copilot pattern. A device-code `authenticate` on every start must not open a browser or hang the bridge. |
| D4 | The runtime is resolved in this order: an explicit path, then `muse` on PATH, then a managed install. The managed install uses an exact pinned six-target manifest copied from the registry entry (raw executables with sha256), through the existing managed-runtime installer. | Parity with Copilot and with installing a harness from the phone. The 463 MB download is the vendor's. The install progress UI already exists. |
| D5 | The model, mode and effort options are only those Muse advertises through ACP session config. None are invented. | Matches every other ACP harness. |
| D6 | SSE deflate reuses `encodeRelayPlaintext` and the `0x00` marker. `RelayMessage.sseSubscribe` gains `@Default(false) bool acceptsDeflatedEvents`. The app sets it to true, and the bridge deflates every event of a subscription that asked. There is no size threshold. | Stateless, one field, and the decoder already ships. Older apps omit the field and get plain events. Older bridges ignore it. This replaces transcript-history P7 on the evidence above. |
| D7 | No preset dictionary and no per-connection stream in phase 1. | A dictionary must be versioned across app and bridge releases. A stream adds per-connection compressor state that every resume, rekey and dropped frame must reset correctly. Both wait for real traffic numbers. |

## Phase 1 steps

| Step | Title | Scope |
|---|---|---|
| 1/7 | `🌱 [competitor-ideas] Plan Muse Code, event compression, harness switch and devices [step 1/7]` | This plan. No user-visible or database change. |
| 2/7 | `🌿 [competitor-ideas] Deflate SSE events for apps that ask [step 2/7]` | `shared/sesori_shared` `messages.dart`: add `acceptsDeflatedEvents`, with a `// COMPATIBILITY 2026-12-11 (v2.0.0)` marker, and regenerate. `constants.dart`: reword the `deflatedPlaintextMarker` doc so it no longer says "only a response". Bridge: the orchestrator's `RelaySseSubscribe` case passes the flag to `SseManager.subscribePath`, and `_createSendFunction` runs `encodeRelayPlaintext(json:, deflate:)` before `frame`. `_onBytesSent` counts the plaintext after deflate, as responses do (`orchestrator.dart` `_encryptRelayMessage`), so the bandwidth figures stay comparable. Client: `relay_client.dart` sends `acceptsDeflatedEvents: true` and rewords the `_inflateIfDeflated` doc. Tests: bridge SSE send deflates only when asked, the client round-trips a deflated event, and an old subscribe JSON decodes to false. About 200–300 lines. |
| 3/7 | `⚙️ [competitor-ideas] Add the Muse Code ACP harness package [step 3/7]` | New `bridge/sesori_plugin_muse`, mirroring the Copilot package: identity, binary and launch (D2), plugin impl over `sesori_plugin_acp`, approval registry, catalog probe and repository (ACP `session/list`), and the session options service (D5). Unit tests with recorded `initialize`, `authenticate` and `session/new` fixtures, logged in and logged out, for D3's override. Add the package to the `bridge/pubspec.yaml` workspace and to `MODULES` in `bridge/Makefile`. No app wiring yet. |
| 4/7 | `⚙️ [competitor-ideas] Add Muse Code runtime setup and managed install [step 4/7]` | Descriptor, version validator (minimum 1.4.28), runtime manifest for the six registry targets with sha256 (D4): `DirectBinaryRuntimeAsset`, as Oh My Pi uses, with a `downloadUrlFor` override returning the pinned lookaside URL. Check how the installer names assets such as `muse-aarch64-macos` against the canonical `muse`/`muse.exe`. the local-login-required setup state (D3), and enable, disable and restart through the existing lifecycle. |
| 5/7 | `⚙️ [competitor-ideas] Activate and brand Muse Code [step 5/7]` | `shared/sesori_shared` `plugin_identity.dart`: add `Harness.muse`, a new wire value that older apps already read through the unknown-id fallback. The new arm goes in the exhaustive `AnalyticsHarness.fromPluginId` (`product_analytics_event.dart`), with `prego_brand_logo.dart` name and artwork. `bridge/app`: package dependency and registry entry. Client: the built-in name and artwork in both themes, plus an unknown-id fallback check. `docs/HARNESS_CAPABILITIES.md`: Muse rows for skills (none, as for ACP), MCP (http only), images (yes), resume and load (yes), and phone login (not yet). |
| 6/7 | `🌱 [competitor-ideas] Document Muse Code and event deflate regression coverage [step 6/7]` | `docs/regression/`: add Muse to the harness rows of `plugin-runtime-installation.md`, `plugin-setup-and-lifecycle.md`, `session-creation-and-options.md`, `session-turns.md`, `session-history-and-recovery.md`, `questions-and-permissions.md`, `attachments-and-images.md`, `projects-and-sessions.md`, `tools-and-file-changes.md` and `analytics.md` (the new `AnalyticsHarness` value). Add SSE deflate negotiation to `bridge-connectivity.md`. |
| 7/7 | `🌱 [competitor-ideas] Verify and retire the competitor-ideas plan [step 7/7]` | Run the matrix below, record the results here, and move the plan to `.plan/completed/competitor-ideas/`. |

Steps 2 and 3 don't share files and can run in parallel. Steps 3 to 5 stack.

## Verification matrix (step 7)

The highest level is **L3 Release**, for the new selectable harness and for a change on the live event path. Client
checks run only on a headless iOS simulator.

| Area | Evidence | Boundary |
|---|---|---|
| Muse runtime | PATH, explicit and managed resolution; a too-old version is refused; a digest mismatch fails the install | Automated tests, plus a live managed install on the bridge host |
| Muse setup | The not-logged-in state shows the `muse login` instruction; after a local login the harness turns ready; enable, disable and restart | Headless bridge with an isolated HOME and a Muse account |
| Muse sessions | Create with the advertised model; text, tools, an approval and an abort; an image prompt; history after a bridge restart (`session/load`); import of an existing Muse session | iOS simulator client E2E against a live bridge |
| SSE deflate | A current app gets deflated events (log the byte counts before and after on one real turn and record the ratio here); a v2.0.0 app build without the flag still gets plain events and renders them | Headless bridge plus the iOS simulator |

Step 7 records versions, platform, account type without identifiers, the measured real-turn SSE ratio, and
Pass/Partial/Fail/Blocked for each row. Prompts, transcripts, paths and ids stay out of the repository.

## Complexity budget

- **New persistent state:** none.
- **New in-memory state:** one `acceptsDeflatedEvents` bool held with each existing SSE subscription.
- **Deliberately not added:**
  - compression state per connection;
  - a dictionary asset;
  - a size threshold;
  - phone login for Muse;
  - Muse's MSP or SDK paths.

## Cleanup assessment

- **Step 2:** rewords two doc comments that say only responses are deflated. Transcript-history P7 is superseded
  through this plan, and since that plan is completed, its file stays as it is.
- **Muse:** no cleanup found.

## Plan review

An architecture review on 2026-12-11 approved the plan with fixes. The skill file was missing, so a sub-agent ran a
standard architecture review. All six findings are applied above:

- D3 now covers the auto-authenticate path.
- Step 5 adds `Harness.muse` and the analytics arm.
- Step 3 adds the workspace and Makefile wiring.
- Step 4 names `DirectBinaryRuntimeAsset`.
- Step 2 counts bytes after deflate.
- Step 6 lists three more regression docs.

## Risks

- **Muse ACP is flagged experimental** (`MUSE_EXPERIMENTAL_ACP`). Pin the version, and let the existing
  runtime-refresh duty move the pin.
- **The live L3 rows need a Muse account** logged in on the test bridge's isolated HOME. If none is available, those
  rows are recorded as Blocked, not Pass.
- **Deflate on the event path costs some CPU per event.** That is negligible at these sizes, but measure it once
  during the step 7 real turn.

## Later phases (rough)

- **Phase 2: app clients in Settings.**
  - An auth route that lists the account's app clients (platform, name, added, last active, and "this device"),
    with a device name sent at push registration.
  - A section on the Computers page.
  - A "sign out of all other devices" action through `tokenVersion`. Bumping it also voids this device's refresh
    token, so the same call must hand the current client fresh tokens; otherwise label it "sign out everywhere".
  - Why: users can see where their account is signed in. Signing out one device would need per-device refresh
    sessions, so it's not in phase 2.
- **Phase 3: change an agent's or Sesori's harness through a compressed handoff,** as the sesori-pivot plan describes
  (summary on the new harness from `chat_history.db`, a persisted session chain, and "Harness changed to X" in the
  history). Why: keep an agent's context while moving it to a better or available harness.
- **Muse phone login** through the ACP `muse-login` device-code method, like the Codex and Claude Code phone logins. Muse asks for ACP URL elicitation to show the link, and without it returns the verification URL and user code in the `authenticate` error's `data`.
- **Stronger event compression,** only if the real traffic measured in step 7 justifies it: a versioned preset
  dictionary (about 60% on the synthetic mix), or a per-connection stream (about 77%).
