# Token Growth Metric Tracker

No secrets, raw identifiers or production values here. Aggregate evidence only.

| Step | Repo | Status | PR | Deployed / evidence |
| --- | --- | --- | --- | --- |
| 1 Raise the plan | monorepo | Merged | #3530 | n/a |
| 2 Contract test accepts count params | monorepo | Merged | #3536 | n/a |
| 3 Accept and export `harness_turn_usage` | auth | Merged | auth #157 | |
| 4 Token columns, daily sums and `daily_tokens` view | analytics platform | In review; its rollout rolls the export image and the rebuilt privacy cleanup image | analytics #39 | |
| 5 Privacy notice for token counts | auth | Live | auth #156 | Merged as `9c14d8dc34`; live 2026-12-21 23:25 UTC |
| 6 Bridge turn-usage event, repository, service and sender | monorepo | In review; merges only once the step 4 rollout is live. | #3537 | Inert: no plugin emits the event yet. The release workflows were checked with local tests and `actionlint`, not dispatched |
| 7 Claude Code, Codex and OpenCode v2 report turn usage | monorepo | In review; stacked on step 6, and merges only after it. | #3540 | Completed, failed, interrupted, resumed and sub-agent turns captured live per harness. One full run through an isolated bridge with a local auth stub sent one event per turn with each harness's own counts. Cache writes were always 0 through the test model; an injected Claude Code value was sent unchanged |
| 8 Sync tokens and show them on /internal/ | website | In review; merges only once `daily_tokens` is live and the sync account can read it. | landingpage #181 | |
| 9 Reconcile `docs/regression/analytics.md` and `docs/HARNESS_CAPABILITIES.md` | monorepo | In review; stacked on step 7, and merges only after it. | #PR_NUM | n/a |
| 10 Tokens replace messages on /traction/ | website | Waits for 60 days in `daily_tokens`. The first 30-day comparison will look high, because people are still updating to 2.0 in the first window; decide then whether to show it. | | |
| 11 Verify and retire | monorepo | Not started | | |

## Decisions

| # | Question | Answer (decided 2026-12-22) |
| --- | --- | --- |
| 1 | Token definition | All tokens: input + cache reads + cache writes + output |
| 2 | What the /traction/ usage section shows (headline is accounts, approved 2026-12-21) | Tokens replace messages after 60 days of data; unchanged until then |
| 3 | Privacy wording | Small policy edits, live before step 7 merges; in-app text unchanged |
| 4 | Unknown preference or plugin id | Caught by CI tests. At runtime nothing is sent and one `Log.e` line is written; no Sentry report, because an unknown preference doesn't say analytics is allowed |
| 5 | Exhaustive switches over our own enums | No `default` and no Dart `_` catch-all, in new and touched code |
