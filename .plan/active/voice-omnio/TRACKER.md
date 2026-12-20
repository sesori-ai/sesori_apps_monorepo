# voice-omnio tracker

| Step | Status | PR |
| --- | --- | --- |
| 1 Raise the plan | Done; Q1 answered 2026-12-20: production SONIOX_REGION is `us` (existing key reused), step-2 production deploy approved, allowlist only | |
| 2 Auth server endpoints (sesori_auth_server) | In progress, in parallel with step 3 | |
| 3 Bridge voice summary | In review. Split into `VoiceSummaryService` (history, cache) and `VoiceSummaryRepository` (auth call, 60k newest-part clip, shutdown abort) for bridge layering | #3520 |
| 4a Dev switch and Omnio connection | In review | #3521 |
| 4b Tools, summary push, metrics | Not started | |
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

## Verification results

| Cell | Result | Date (UTC) |
| --- | --- | --- |

## Session metrics (step 5)

| Session | firstAudioMs | summaryGenerationMs | summaryInContextMs | firstSentenceBeforeSummary | Notes |
| --- | --- | --- | --- | --- | --- |
