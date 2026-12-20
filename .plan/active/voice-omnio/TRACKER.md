# voice-omnio tracker

| Step | Status | PR |
| --- | --- | --- |
| 1 Raise the plan | Done; Q1 answered 2026-12-20: production SONIOX_REGION is `us` (existing key reused), step-2 production deploy approved, allowlist only | |
| 2 Auth server endpoints (sesori_auth_server) | In progress, in parallel with step 3 | |
| 3 Bridge voice summary | In review. Split into `VoiceSummaryService` (history, cache) and `VoiceSummaryRepository` (auth call, 60k newest-part clip, shutdown abort) for bridge layering | #3520 |
| 4a Dev switch and Omnio connection | Not started | |
| 4b Tools, summary push, metrics | Not started | |
| 5 Verify and retire | Not started | |

## Verification results

| Cell | Result | Date (UTC) |
| --- | --- | --- |

## Session metrics (step 5)

| Session | firstAudioMs | summaryGenerationMs | summaryInContextMs | firstSentenceBeforeSummary | Notes |
| --- | --- | --- | --- | --- | --- |
