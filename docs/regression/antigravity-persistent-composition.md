# Antigravity Persistent ACP Composition

## Status and supported behavior

Registered local-runtime behavior over the Step 8.b composition. Inputs are an already-validated official runtime binary
and prepared isolated profile, not ambient credentials. Activation adds no database/wire migration, analytics event,
managed installation, OAuth attempt or Google history deletion.

- One existing ACP lifecycle owns live processes, turn lanes, pending input and replay clients. Composition injects
  required peers; one connection-scoped catalog repository wraps standard list/new/resume requests. The options service
  owns coalescing, reserved-session identity, catalog state and reset fencing; the plugin owns live-client composition
  and final session filtering. No second process or parallel API/service stack is used.
- Fresh options create or recover one retained no-prompt native discovery session in the reserved
  `<stateDir>/profile/discovery` cwd. Reuse is inert and refresh resumes its exact ID. Every matching reserved-cwd
  session is hidden from enumeration and import; native files remain because deletion is unavailable. Exact paired High/Medium/Low entries become
  one model with variants; ambiguous shapes remain raw. Selection writes the exact native ID, then mode `default`, while
  normalized model/variant metadata is stamped live and on replay. Reset clears picker state and fences late discovery;
  failed or malformed refresh retains last-good state.
- No session metadata is read from profile files. Live residency prefers advertised resume, otherwise load; replay
  always uses load.
- Cancellation/deletion settle the target's pending input without altering other sessions. Local deletion never removes
  Google metadata/history. Existing bridge tombstones, not plugin-side history deletion, own reimport exclusion.
- Live/replay receive fresh pre-decoding policies and the same normalizer. Stdout is not intercepted; stderr lines (up
  to 64KiB) pass through the plugin's OAuth mapper. Default ACP whole-line interception is unchanged.
- Images keep existing limits: 20MiB individually, 50MiB collection, four candidates.
- Connecting never calls `authenticate`. A signed-out CLI refuses `session/new` with `-32000`, which surfaces before
  dispatch without a browser launch or secret URL logging. Ordinary errors keep their identity. Existing client cleanup forwards cancellation and reaps late spawn results;
  this does not claim that uninterruptible OS spawning can be cancelled instantly.

## Failure signals and coverage

Wrong discovery cwd, duplicate routine discovery artifacts, a prompt sent to the reserved session, reserved-session
catalog/recovery leakage, replay leaking into live state, normalized native dispatch, stale model/variant acceptance,
invented approvals, lost original failure stacks, secret log output, or deletion touching Google files are regressions.

- **L1/L2:** `antigravity_session_options_service_test.dart` covers grouping ambiguity, exact variant dispatch,
  coalescing/reuse/refresh/recovery, failure retention and reset fencing. `antigravity_plugin_test.dart` covers hidden
  no-prompt cold discovery, exact refresh reuse, new/mode/model writes, normalized live/replay metadata, both residency
  paths, and 121-message replay/two sessions.
- **L3/L4:** same composed tests cover exact questions, active cancellation/delete isolation, crash/reset/reconnect,
  global interruption, idempotent dispose and late-spawn reaping. `acp_output_interceptor_test.dart` covers
  EOF/CRLF/UTF-8, bounded matched lines, cancellation and 25MiB streaming before newline.
  `ndjson_process_client_test.dart` verifies caught-stack and explicit-reset-stack behavior.
- **L5 Full:** native supported targets, real authorized authentication and bridge import/tombstone end-to-end remain
  later gates. Missing infrastructure is Blocked, not replaced by these synthetic tests.
