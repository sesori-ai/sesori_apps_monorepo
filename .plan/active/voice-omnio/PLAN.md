# Voice mode test with Soniox Omnio (dev switch only), phase 1

## Goal

In the Orchestrator chat, a developer taps a voice button and talks to a Soniox Omnio realtime voice agent. It should
feel like talking to the Orchestrator:

- it knows the recent chat;
- it can fetch a summary of the whole conversation;
- it can send messages to the Orchestrator and relay the replies.

The user can interrupt it at any time. The test also measures how fast the agent gets context and starts speaking.
Nothing ships to regular users; everything sits behind a dev switch and a server allowlist.

## Status

The plan and its decisions are approved, and Q1 is answered (2026-12-20): production runs in the US region and the
step-2 routes may ship to production, allowlist only. Step 2 is being built in sesori_auth_server in parallel with
step 3.

## Open questions

None.

- **Q1 (answered 2026-12-20). Soniox region and production deploy.** Production `SONIOX_REGION` is `us`, so step 2
  reuses the existing key and needs no new config entry. The user approved merging and deploying the step-2 auth
  server routes to production, allowlist only.

## API facts this plan relies on (docs.soniox.com, checked 2026-12-20)

- Omnio v1 (`omnio-v1`) is a full speech-to-speech voice agent with tools. It is available **only in the US region**
  (`api.soniox.com`, `interactions-rt.soniox.com`); other regions answer 403. [data-residency]
- **Client-side connection.** The backend calls `POST /v1/interactions` with the project key and the full config
  (instructions, voice, tools, history, initial_state, transport). It gets back:
  - `interaction_id`;
  - `ws_url`, plus `webrtc_url` and `ice_servers` for WebRTC;
  - a single-use `temp_api_key` that admits one connection to this interaction only;
  - `expires_at`, from `connect_timeout_ms` (default 60 s).

  The phone never sees the project key, instructions or tool config. [connecting]
- **WebRTC transport:**
  - Opus audio tracks plus a data channel labelled `interactions` that carries the JSON messages.
  - Soniox plays the agent's speech, and echo cancellation comes from WebRTC. No `position` messages.
  - Formats are fixed at 16 kHz in and 48 kHz out.
  - ICE is relay-only (`iceTransportPolicy: relay`) and there is **no trickle**: wait until ICE gathering is
    complete, then `POST` the full offer to `webrtc_url` with `Authorization: Bearer <temp_api_key>` and
    `Content-Type: application/sdp`. The answer comes back as `201`.
  - The key is checked only when the data channel opens, so key and interaction failures arrive as an `error` message
    on the data channel.

  [webrtc]
- **Function tools** run on the client that holds the connection: `tool_call` → `tool_result`, as text up to 64 KB,
  with `timeout_seconds` defaulting to 60. A running tool doesn't pause the conversation, and Soniox may send
  `tool_cancel`. Outcomes known later go in as system events. [tools]
- **Mid-session context:**
  - `state` messages: named text up to 4,000 bytes each, at most 32 names. They don't trigger a response, and a
    rejected one comes back as `state_rejected`.
  - `event` messages: from the user or the system, up to 4,000 bytes, 20 per minute. A rejected one comes back as
    `event_rejected`.
  - Instructions and tools cannot change after creation.

  [state] [events]
- **Seeding at creation:**
  - `history`: up to 500 items and 50,000 characters of `user_input` (with `typed`), `agent_output` and other items.
  - `initial_state`.
  - Instructions and tool definitions share a 32,000-character limit.
  - With `opening: user`, the user's next speech is appended to a trailing `user_input` item. So the primer should
    end on an Orchestrator (`agent_output`) item.

  [resume] [limits]
- **Interruptions are built in.** Omnio tells "mhm" from a real interruption and sends `agent_output_cancel`
  (`cause: user`) plus `agent_output_heard`. [playback-and-interruptions]
- **Limits:**
  - An interaction lasts 1 h by default, 2 h at most.
  - A dropped connection ends the interaction; resuming creates a new one.
  - Interactions and their transcripts are stored for 30 days.
- **Price:** $2.40 per connected hour, audio included. Each hour includes 200k input and 20k output text tokens;
  beyond that, $5 per 1M tokens. Silence and tool time count as connected time. [pricing]
- **Latency:** Soniox publishes no time-to-first-audio figure for Omnio, so this test measures it.
- **SDKs:** Python, Node, Web and React only. There is no Flutter, iOS or Android SDK, so the app speaks the protocol
  itself.

## Decisions

**User decisions:**

- **D1.** Instant primer: a fixed instructions block plus the last few Orchestrator messages, verbatim, so the
  session starts at once.
- **D2.** The summary is generated early on a cheap, fast model run by the bridge, and cached.
- **D3.** A `get_conversation_summary` tool, answered by the bridge. It waits for the summary with a timeout and falls
  back to the primer.
- **D4.** The summary is pushed into the session mid-session. Omnio allows this through `state`.
- **D5.** An ask-the-Orchestrator tool that sends a message to the Orchestrator and returns its reply.
- **D6.** Measure:
  - summary generation time;
  - time until the summary is in context;
  - how often the first spoken sentence comes before the summary;
  - time to first audio.
- **D7.** The real key stays on the auth server and the phone gets a short-lived key. A dev switch gates the feature,
  and testing uses a headless iOS simulator only.

**Approved with the plan:**

- **D8. WebRTC through `flutter_webrtc`, phone only.** It gives echo cancellation, which barge-in on a loudspeaker
  needs, and Soniox plays the audio. The WebSocket path would need a new PCM player, separate `record` and player
  plugins (with unreliable echo cancellation on iOS), position reports and fade-outs. The dependency goes in
  `client/app` only, behind a platform interface. `module_app_ui` is shared with `client/desktop`, which must not
  pick up the plugin.
- **D9. The auth server owns the Omnio config:** instructions, tools, voice and limits. The phone sends only the
  primer. A leaked app build then can't use our key for arbitrary agents.
- **D10. The short-lived key is Omnio's own `temp_api_key`** from Create interaction, not the generic temporary-key
  endpoint.
- **D11. Server-side gate.** A required env `OMNIO_ALLOWED_USER_IDS` holds a comma list; empty means nobody. It gates
  **both** new auth routes, and `max_duration_ms` is capped at 10 min. The client dev switch alone is not a security
  boundary.
- **D12. Opening: the user speaks first** (`opening: {mode: "user"}`). Time to first audio then measures real reply
  latency.
- **D13. The primer goes in `history`.**
  - User chat messages become `user_input` items with `typed: true`.
  - Orchestrator messages become `agent_output` items.
  - The phone trims the list so it ends on an Orchestrator message.
- **D14. The dev switch is a settings row shown only to allowlisted accounts.** It works on TestFlight builds. The
  phone learns that it is allowlisted from a `GET /voice/omnio/access` call.
- **D15. Metrics go to an on-screen card after each session, plus one log line.** No analytics event.
- **D16. Summary generation starts when the voice button is tapped.** It runs once per voice session, and the client
  holds the summary future, which both the state push and the tool await. The bridge keeps a cache of one completed
  summary per session, keyed by the newest message id, so a second voice session on an unchanged chat is instant.
  This dropped an earlier "on chat open" trigger: the Sesori home screen *is* the Orchestrator chat, so that would
  fire on nearly every visit.
- **D17. `ask_orchestrator` needs no new bridge endpoint.**
  - The phone sends through the existing client `SessionRepository.sendMessage` with a fresh `promptId`. The message
    shows in the chat as usual.
  - The tool returns at once ("sent").
  - The reply is matched by `promptId`: once the turn holding the user message with that `promptId` is idle, the
    phone relays the last assistant message after it as a `system` event, truncated to about 3,800 bytes.
  - Matching by `promptId` avoids relaying an unrelated Orchestrator turn, such as one for an agent notice or a duty.
- **D18. The summary goes into context as `state` entry `conversation_summary`.** The summary is capped at about
  3,500 bytes, and the tool returns the same text.

## Current behavior and code to build on

All paths are as of `origin/main` ac4ee3979e (monorepo) and `origin/master` 07fe11f (auth server).

**Orchestrator chat**

- Screen: `client/app/lib/features/sesori/sesori_home_screen.dart` reads `profile.orchestrator.sessionId` and
  `projectId` and builds the session screen.
- Cubit: `client/module_core/lib/src/cubits/session_detail/session_detail_cubit.dart`.
- Replies arrive as SSE through `client/module_core/lib/src/capabilities/server_connection/connection_service.dart`
  (`message.part.delta`, `session.status` idle, `session.prompt-settled`).
- `Message` carries `promptId` (`shared/sesori_shared/lib/src/models/sesori/message.dart`).

**Sending a message**

- Client `SessionRepository.sendMessage(sessionId, promptId, text, …)` in
  `client/module_core/lib/src/repositories/session_repository.dart` calls `POST /session/prompt_async`.

**Phone to auth server**

- `client/module_auth/lib/src/client/authenticated_http_api_client.dart`.
- Example caller: `client/module_core/lib/src/api/notification_preferences_api.dart`.
- The existing voice stack lives in `client/module_core/lib/src/capabilities/voice/`.

**Phone to bridge**

- Client: `client/module_core/lib/src/api/client/relay_http_client.dart` (`postWithTimeout`).
- Bridge handlers live in `bridge/app/lib/src/routing/` and are registered in the `RequestRouter(handlers: [...])`
  list in `bridge/app/lib/src/orchestrator.dart`.
- Relay models live in `shared/sesori_shared/lib/src/models/sesori/`. Auth wire models live in
  `shared/sesori_shared/lib/src/models/auth/`, for example `generate_session_metadata_request.dart`.

**Bridge to auth server**

- `bridge/app/lib/src/api/sesori_server_api.dart`: `generateSessionMetadata` is the pattern to follow, including the
  401 refresh.
- `bridge/app/lib/src/repositories/session_metadata_repository.dart` covers abort signals and `beginShutdown`.

**Bridge transcript**

- `ChatHistoryService.getSessionMessages(window: HistoryWindowAll())`; `HistoryWindowNewest(limit: 1)` gives the
  newest id. See `bridge/app/lib/src/services/session_send_service.dart`.
- `bridge/app/lib/src/repositories/mappers/session_transcript_markdown_builder.dart` already formats transcripts.
- Orchestrator lookup: `SesoriAgentRepository.orchestratorOf(profileId)`.

**Client settings and dev switch**

- There is no developer-settings screen today.
- Local preferences: `BoolPreferenceKey` in `client/module_core/lib/src/foundation/persistence/persistence_keys.dart`,
  following the pattern in `client/module_core/lib/src/repositories/chat_input_mode_store.dart`.
- Settings UI: `client/module_app_ui/lib/src/features/settings/settings_view.dart`.
- Platform interfaces: `client/module_core/lib/src/platform/`, implemented in `client/app/lib/core/platform/`.

**Audio today**

- `record` handles dictation, and `client/app/ios/Runner/RecorderPrewarmService.swift` sets up AVAudioSession.
- The mic permission is in `client/app/ios/Runner/Info.plist`.
- There is no playback package and no WebRTC.

**Auth server**

- Routes are registered in `src/server.ts`; `requireAuth` comes from `src/middleware/auth.ts`.
- `src/config.ts` validates env with zod: `SONIOX_API_KEY`, `SONIOX_REGION`, `OPENAI_*`.
- The Soniox base URL is pinned in `src/index.ts`, and Soniox responses are validated in `src/api/soniox-*-api.ts`.
- Titles run through `src/services/session-metadata-service.ts` (`gpt-5-nano`, with a `DailyUsageRepository` cap).
- Auth `AGENTS.md` Soniox invariant 1: `SONIOX_REGION` must match the key's project.

## Flow (phase 1)

1. **Voice tap (t0).** The voice sheet's widget hands the cubit the primer from the already-loaded chat state: the
   last ≤ 6 messages, text parts only, each capped at 2,000 characters, ending on an Orchestrator message. The cubit
   then does two things in parallel:
   - Starts the summary future: bridge `POST /voice/summary {sessionId}` with a 20 s timeout.
   - Calls auth `POST /voice/omnio/interactions {primer}`.
2. **The auth server creates the interaction.** It checks the allowlist and builds the request:
   - fixed instructions;
   - tools `get_conversation_summary` and `ask_orchestrator`;
   - `history` (D13), `opening: user`, `transport: webrtc`;
   - `system_events_enabled: true`, `max_duration_ms: 600000`, `client_reference_id: userId`.

   It calls Soniox and returns `{interactionId, webrtcUrl, iceServers, tempApiKey, expiresAt}`.
3. **The phone connects.** `OmnioTransport` creates the peer connection (relay-only ICE, mic track, `interactions`
   data channel), waits for ICE gathering to finish, POSTs the SDP offer and sets the answer. When the data channel
   opens, `interaction_ready` arrives.
4. **The summary arrives.** When the summary future completes, the phone sends
   `{"type":"state","name":"conversation_summary","content":…}`.
5. **`get_conversation_summary`.** The tool awaits the same future for at most 8 s. The result is the summary text.
   On timeout or failure it is "Summary not ready; rely on the recent messages you already have."
6. **`ask_orchestrator {message}`.** The tool returns "Sent to the Orchestrator; its reply will follow as a system
   event." The phone then:
   - sends the message through `SessionRepository.sendMessage` with a new `promptId`;
   - waits for that turn to go idle and reads the last assistant message after the matching user message;
   - sends it as `event` (system) "Orchestrator replied: …".
7. **End.** The user taps stop, or the sheet closes. The phone sends `stop`, waits for `interaction_ended`, closes the
   peer connection, and shows and logs the metrics.

**Compatibility:**

- An older bridge lacks `/voice/summary` and answers 404. The summary then counts as "not ready", and voice still
  works on the primer.
- An older app never shows the switch.

## Steps (PR series `voice-omnio`)

### Step 1 🌱 `[voice-omnio] Plan: voice mode test with Soniox Omnio [step 1/5]`

Raise this plan and TRACKER.md.

### Step 2 ⚙️ `[voice-omnio] Omnio interaction and voice summary endpoints [step 2/5]` (sesori_auth_server, Server Eng)

**Config**

- `OMNIO_ALLOWED_USER_IDS` (required; may be empty).
- `OMNIO_VOICE`, with a default taken from `GET /v1/interaction-models`.
- `OPENAI_VOICE_SUMMARY_MODEL` (default `gpt-5-nano`, minimal reasoning).
- Omnio needs the US region. Per invariant 1, the Omnio routes refuse to register at startup unless
  `SONIOX_REGION === us`. Q1 decides whether that holds in production.

**Routes**

- `GET /voice/omnio/access` (`requireAuth`) returns `{allowed}`. The phone uses it to show the dev switch.
- `POST /voice/omnio/interactions` (`requireAuth` + allowlist, rate limit about 6/min/user):
  - Body: zod `primer: {role: "user" | "assistant", text}[]`, ≤ 8 items, each ≤ 2,000 characters.
  - `src/api/soniox-interactions-api.ts` defines the zod-validated Soniox request and response.
  - `src/clients/soniox-interactions-client.ts` calls Soniox using the base URL pinned in `src/index.ts`.
  - The fixed instructions live in `src/services/omnio-instructions.ts`:
    - you are the voice of Sesori, the user's orchestrator;
    - keep replies short and spoken-style;
    - use `ask_orchestrator` for anything that needs work done or knowledge you lack, and tell the user you asked;
    - call `get_conversation_summary` when unsure what was discussed;
    - treat `conversation_summary` state as authoritative.
- `POST /sessions/voice-summary` (`requireAuth` + the same allowlist + its own `DailyUsageRepository` counter):
  - Body: `{transcript: string}`, capped at about 60k characters by keeping the newest part.
  - It runs an OpenAI completion with a prompt targeting ≤ 3,000 characters and returns `{summary, generationMs}`.

**Shared Freezed wire models** in `shared/sesori_shared/lib/src/models/auth/`:

- `OmnioAccessResponse`
- `OmnioInteractionRequest` / `OmnioInteractionResponse`
- `GenerateVoiceSummaryRequest` / `GenerateVoiceSummaryResponse`

These go in a small monorepo PR, or ride with step 3 (the bridge models) and step 4a (the client models).

**Tests**

- route validation;
- allowlist denial on all three routes;
- the Soniox request shape against a fixture, and its response validation;
- the summary cap;
- region refusal.

### Step 3 🌿 `[voice-omnio] Bridge voice summary endpoint [step 3/5]` (monorepo: bridge + shared)

**Shared models**

- `VoiceSummaryRequest {sessionId}`.
- A sealed `VoiceSummaryResponse`, `Ready {summary, generationMs} | Unavailable`.

**`VoiceSummaryRepository`** (bridge, modelled on `SessionMetadataRepository`)

- Reads the newest message id with `HistoryWindowNewest(limit: 1)`.
- Returns the cached summary if that id matches its single completed entry for the session.
- Otherwise it:
  1. reads the transcript with `ChatHistoryService.getSessionMessages(window: HistoryWindowAll())`;
  2. formats it with `session_transcript_markdown_builder`;
  3. calls the new `SesoriServerApi.generateVoiceSummary`;
  4. caches the result.
- A failure is not cached.
- It honours abort and `beginShutdown`.

As built, this is split by bridge layer: `VoiceSummaryService` (layer 3) reads the history, formats it and keeps the
cache, because a repository may not depend on `ChatHistoryService`; `VoiceSummaryRepository` (layer 2) calls the auth
server, clips the transcript to its newest 60,000 characters and aborts on `beginShutdown`. Tool calls are one line
each in the transcript (no output, errors or attachments, even from a running tool; `SessionTranscriptMarkdownBuilder`
with `TranscriptToolDetail.callOnly`), which leaves more of the conversation within the cap. The cache key is the newest message id plus its completion time, so a reply that was still being written
when it was summarized gets a new summary once it finishes; only the newest request may fill the cache. A request that finds a summary
for the same newest message still being written waits for it (the voice tap and the agent's tool call overlap), and a
failed one is not shared with later requests.

**`VoiceSummaryHandler`** (`POST /voice/summary`)

- Registered in `orchestrator.dart`.
- Logs the generation time with `Log.i`.

**Tests**

- cache hit;
- a new message invalidates the cache;
- a failure is not cached;
- shutdown aborts.

### Step 4a 🚧 `[voice-omnio] Dev switch and Omnio voice connection [step 4/5]` (monorepo: client)

**Dev switch**

- Add `BoolPreferenceKey.voiceOmnioEnabled`.
- Add a settings row, shown only when `GET /voice/omnio/access` says `allowed`.

**Transport**

- `OmnioTransport` platform interface in `client/module_core/lib/src/platform/`: `connect(webrtcUrl, iceServers,
  tempApiKey)`, a stream of incoming JSON, `send(json)` and `close()`.
- `FlutterWebRtcOmnioTransport` in `client/app/lib/core/platform/` implements it, with `flutter_webrtc` added to
  `client/app/pubspec.yaml` only. It follows the WebRTC rules in the API facts: relay-only ICE, wait for gathering to
  finish, `application/sdp`, expect `201`.
- The desktop app registers no implementation, and the button is hidden there.

**Data and protocol** (in `client/module_core/lib/src/capabilities/voice/`)

- `OmnioApi`: the auth server calls `access` and `createInteraction`.
- `OmnioRepository`.
- `OmnioProtocol`: Freezed sealed server messages for the types used:
  - `interaction_ready`, `tool_call`, `tool_cancel`;
  - `agent_output_start`, `agent_output_text`, `agent_output_end`, `agent_output_cancel`, `agent_output_heard`;
  - `playback_position`;
  - `state_rejected`, `event_rejected`, `message_rejected`;
  - `interaction_ended`, `error`;
  - `unknown`, reported through the app's failure reporter.

  Client messages: `tool_result`, `state`, `event`, `stop`.

**Cubit**

- `OmnioVoiceCubit` with state `idle | connecting | live(caption) | ended(metrics, endReason)`.
- In this step it handles connect, captions (`agent_output_text`, replaced by `heard` on a cancel) and stop. It
  answers every `tool_call` with an error "not available yet".

**UI**

- A voice button in the Sesori home chat app bar, shown only with the switch on and on the phone.
- A full-screen sheet with the live caption and a stop button.

**iOS audio**

- Use play-and-record / voiceChat while the sheet is open, via flutter_webrtc's audio session helper.
- Restore the dictation prewarm category afterwards.
- Reuse the existing mic permission text.

**Tests**

- protocol parsing, including `unknown`;
- the cubit with a fake transport: connect, caption, cancel, stop, error.

### Step 4b ⚙️ `[voice-omnio] Omnio tools, summary push and metrics [step 4/5]` (monorepo: client; needs step 3)

**Repositories**

- `VoiceSummaryRepository` (client) wraps the relay `VoiceSummaryApi`.

**Cubit**

- `OmnioVoiceCubit` gets the summary future (D16) and the summary push (D18).
- `get_conversation_summary` works as in Flow 5.
- `ask_orchestrator` works as in D17 and Flow 6.

**Metrics**

All metrics are measured from t0. They feed one `logi` line plus the metrics card shown in `ended`:

- `interactionCreatedMs` and `readyMs` (`interaction_ready`);
- `firstAgentOutputMs` (`agent_output_start`);
- `firstAudioMs`: the first `playback_position` with `played_s > 0`, which is Soniox's estimate of first heard audio;
- `summaryGenerationMs` (from the bridge) and `summaryInContextMs` (when the `state` is sent);
- `summaryRejected` (a `state_rejected` arrived);
- `firstSentenceBeforeSummary`: the first `agent_output_start` came before the summary state was sent;
- `summaryToolCalls` and `summaryToolTimedOut`;
- `askOrchestratorCalls`;
- `interruptions` (`agent_output_cancel` with cause `user`);
- `endReason`.

**Tests** (the cubit with a fake transport and repositories)

- tool routing;
- the summary pushed exactly once;
- tool timeout fallback;
- `ask_orchestrator` relays only the reply that matches its `promptId`;
- metrics fields.

### Step 5 🌱 `[voice-omnio] Verify and retire the voice Omnio plan [step 5/5]`

Run the matrix below, record the results in TRACKER.md, and move the plan to `.plan/completed/voice-omnio/`.

### Order and dependencies

- Step 2's production deploy is approved (Q1).
- Steps 2, 3 and 4a can be built in parallel.
- Step 4b needs step 3 merged.
- The live test (step 5) needs step 2 deployed with the test account allowlisted in the SOPS env, or a local auth
  server.

### Regression docs

None are affected. This is a dev-switch-only experiment with no supported user behavior. If the test leads to a
real feature, that feature's plan creates the `docs/regression/` document.

## Verification

**Automated:** the unit and route tests listed in each step; CI runs the full matrix.

**Live (step 5):** headless iOS simulator only (`xcrun simctl boot`, never Simulator.app).

- Setup:
  - a sandbox bridge (`sesori-local-testing` slot rules) and an allowlisted dev fixture account;
  - grant the mic up front with `xcrun simctl privacy booted grant microphone <bundle id>`;
  - drive speech with `say` routed to the Mac's input;
  - assert on the logged data-channel messages, not by ear.
- Cells:
  1. The switch row is hidden for a non-allowlisted account and shown for an allowlisted one. The voice button
     follows the switch.
  2. The session reaches `interaction_ready`. Asked about the last messages, the agent answers from the primer.
  3. `state conversation_summary` is sent and not rejected. `get_conversation_summary` returns the summary.
  4. `ask_orchestrator` puts the message in the chat, and the matching reply comes back as a system event.
  5. Speaking over the agent produces `agent_output_cancel` with `cause: "user"`.
  6. Stop produces `interaction_ended`.
  7. A non-allowlisted account gets 403 on all three auth routes.
  8. The metrics card shows every field.
- Record five sessions' metrics in TRACKER.md.
- Real-device feel (echo cancellation on a phone speaker) is the user's own check after merge. It is not an agent
  cell.

## Complexity budget

**New mutable parts:**

- The bridge keeps one completed summary per orchestrator session in memory, keyed by the newest message id. This is
  the "cached" in D2.
- Each voice session has client cubit state: one summary future, a few metric timestamps, and pending
  `ask_orchestrator` prompt ids.
- The auth server gets one env allowlist and one daily counter key.
- Nothing new is persisted.

**Deliberately not added:**

- a WebSocket transport or fallback;
- ICE restart or resume on a network change (the session ends and the user taps again);
- interaction deletion (Soniox deletes after 30 days);
- writing voice turns into the Orchestrator chat;
- Android and desktop;
- a per-user concurrency counter (the allowlist, rate limit and 10-minute cap suffice);
- summary persistence across bridge restarts;
- a summary started on chat open.

**Evidence level:** none of the excluded items has an observed failure. All are accepted risks for a dev test.

## Risks

- Omnio launched on 2026-12-15, so expect API churn and unknown latency.
- On the simulator, WebRTC uses the Mac's audio devices, so echo cancellation differs from a phone.
- **Privacy:**
  - The primer and Orchestrator replies go to Soniox, which stores them for 30 days.
  - The transcript goes to OpenAI for the summary.

  This is acceptable for a dev-only test; revisit it before any rollout.
- `flutter_webrtc` adds a sizeable native dependency to the phone app.

## Cleanup assessment

Nothing becomes obsolete. Dictation (`voice_input_cubit`, the `/voice/realtime` STT proxy) is unrelated and stays. If
the test is dropped, removal is the whole feature:

- the switch;
- the client voice files;
- the bridge handler and repository;
- the three auth routes and their config.

## Later phases (rough)

- **Go / no-go** from the metrics: is time to first audio good enough, and does the summary land before it matters?
- **Robustness on real devices:** ICE restart or resume, a WebSocket fallback, Android.
- **Voice turns written back into the Orchestrator chat**, so voice and text stay one conversation.
- **A product gate** instead of the allowlist: Remote Config or an entitlement, with usage caps and billing.
- **More direct tools** (agent status, answering questions) instead of routing everything through
  `ask_orchestrator`.
- **Before wider rollout:** one owner for the audio session across calls (an old teardown can restore the mode during
  a new call), and a per-conversation tool/deadline service (r4995754249).

## Plan review

An architecture review sub-agent reviewed the first draft on 2026-12-20. It found 3 blockers, 6 major issues and 5
minor ones, and all were applied:

- client layering through repositories;
- `flutter_webrtc` only in `client/app`, behind a platform interface;
- `promptId` matching for `ask_orchestrator`;
- a bridge repository using `ChatHistoryService`;
- the allowlist on the summary route;
- shared auth wire models and zod validation of Soniox responses;
- a summary started once per voice session, held as a client future, with a one-entry bridge cache;
- the WebRTC handshake rules;
- step 4 split into 4a and 4b;
- the region invariant;
- the `event_rejected` and `tool_cancel` messages;
- no 2 s rejection timer;
- the primer ends on an Orchestrator message;
- an agent-checkable verification setup.

## Sources

- [data-residency] https://docs.soniox.com/data-residency
- [connecting] https://soniox.com/docs/omnio/connecting
- [webrtc] https://soniox.com/docs/omnio/webrtc
- [audio-formats] https://soniox.com/docs/omnio/audio-formats
- [tools] https://soniox.com/docs/omnio/tools
- [state] https://soniox.com/docs/omnio/state
- [events] https://soniox.com/docs/omnio/events
- [resume] https://soniox.com/docs/omnio/resume
- [limits] https://soniox.com/docs/omnio/limits-and-quotas
- [playback-and-interruptions] https://soniox.com/docs/omnio/playback-and-interruptions
- [pricing] https://soniox.com/pricing and https://soniox.com/blog/introducing-soniox-omnio
