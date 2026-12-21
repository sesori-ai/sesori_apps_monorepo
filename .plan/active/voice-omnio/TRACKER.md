# voice-omnio tracker

| Step | Status | PR |
| --- | --- | --- |
| 1 Raise the plan | Done; Q1 answered 2026-12-20: production SONIOX_REGION is `us` (existing key reused), step-2 production deploy approved, allowlist only | |
| 2 Auth server endpoints (sesori_auth_server) | In progress, in parallel with step 3 | |
| 3 Bridge voice summary | In review. Split into `VoiceSummaryService` (history, cache) and `VoiceSummaryRepository` (auth call, 60k newest-part clip, shutdown abort) for bridge layering | #3520 |
| 4a Dev switch and Omnio connection | Done | #3521 |
| 4b Tools, summary push, metrics | In review | |
| 5 Verify and retire | Not started | |

## Step notes

**4a (dev switch and Omnio connection)**

- Reviewer note (review 6431870042), mandatory: the client handles every server message the Omnio WebSocket API
  documents (docs.soniox.com, checked 2026-12-20), including `user_hearing`, `user_input`, `event_recorded`,
  `agent_output_audio`, `agent_output_text_end`, `tool_start`, `tool_pending`, the server `tool_result`,
  `user_text_rejected` and `ice_restart`, so ordinary speech raises no unknown-message reports. Only types Soniox adds
  later land in `unknown`, which goes to the failure reporter.
- Deviation: the primer is not handed over from the loaded chat. The voice button sits in the home header, above the
  chat that holds the loaded messages, so `OmnioVoiceCubit` reads the newest stored messages through the bridge at t0
  and reports the fetch as its own metric, `primerFetchMs`. If the read fails, the interaction starts with an empty
  primer and the failure is logged.
- The single-use `temp_api_key` is never reused: "Talk again" after an ended or failed session creates a new
  interaction.
- The client `state` and `event` messages, and the remaining metrics, come with 4b, which first uses them. ICE restart
  stays out of phase 1, as the plan says; `ice_restart` is logged.
- The auth contract follows sesori_auth_server#153; `iceServers[].urls` is always a list.

**4b (tools, summary push and metrics)**

- The summary starts on the voice tap with the primer read, through the client `VoiceSummaryRepository` over the relay
  (`POST /voice/summary`, 20 s). Any failure, including an older bridge's 404, counts as unavailable.
- The `state` entry `conversation_summary` (capped at 3,500 UTF-8 bytes) goes to Omnio once, only when the summary and
  `interaction_ready` both exist for the same live session and no stop is pending. A summary from an ended or replaced
  session is dropped.
- `get_conversation_summary` waits at most 8 s for the same summary, then answers with the plan's fallback text.
- `ask_orchestrator` sends through `SessionRepository.sendMessage` with the chat's default agent and model and a fresh
  `promptId`, and answers "sent" at once. `OmnioOrchestratorService` listens to the chat before sending; on each idle
  status (or the prompt settling) it reads the newest 50 stored messages, finds the user message with that `promptId`,
  and relays the last Orchestrator text before the next user message as a system event (capped at 3,800 bytes). A turn
  without text relays nothing; a refused send relays "could not be sent". A reply after the session ended is dropped.
- Logs carry only types, codes and HTTP statuses: summary, prompt and reply text never reach them.
- A turn counts as finished only when its last Orchestrator (agent-sent) message is complete or it failed, so an
  earlier turn's idle never relays a half-written or missing reply; Sesori's and the harness's automation messages are
  never relayed. Left for the per-conversation tool service (see PLAN later phases): an `ask_orchestrator` still
  waiting when the voice session ends keeps listening until its turn settles or 10 minutes pass; only its relay is
  dropped.

## Verification results

| Cell | Result | Date (UTC) |
| --- | --- | --- |

## Session metrics (step 5)

| Session | firstAudioMs | summaryGenerationMs | summaryInContextMs | firstSentenceBeforeSummary | Notes |
| --- | --- | --- | --- | --- | --- |
