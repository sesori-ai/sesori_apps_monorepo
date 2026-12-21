# Token Growth Metric Tracker

No secrets, raw identifiers or production values here. Aggregate evidence only.

| Step | Repo | Status | PR | Deployed / evidence |
| --- | --- | --- | --- | --- |
| 1 Raise the plan | monorepo | Merged | #3530 | n/a |
| 2 Contract test accepts count params | monorepo | In review | #3536 | n/a |
| 3 Accept and export `harness_turn_usage` | auth | Not started | | |
| 4 Token columns, daily sums and `daily_tokens` view | analytics platform | Not started | | |
| 5 Privacy notice for token counts | auth | Merged; must be live before step 7 merges | #156 | |
| 6 Bridge turn-usage event, repository, service and sender | monorepo | Not started; reviewer note: add `tool/release` to `_reusable-bridge-build.yml`'s `.ci-workflow` sparse checkout, and verify the checker runs from the workflow revision against the product source. The bridge reads the analytics preference before each send and drops the count unless it is `enabled`; the opt-out tests are required to merge | | |
| 7 Claude Code, Codex and OpenCode v2 report turn usage | monorepo | Not started; waits for step 5 live | | |
| 8 Sync tokens and show them on /internal/ | website | Not started | | |
| 9 Reconcile `docs/regression/analytics.md` and `docs/HARNESS_CAPABILITIES.md` | monorepo | Not started | | n/a |
| 10 Tokens replace messages on /traction/ | website | Waits for 60 days in `daily_tokens`. The first 30-day comparison will look high, because people are still updating to 2.0 in the first window; decide then whether to show it. | | |
| 11 Verify and retire | monorepo | Not started | | |

## Decisions

| # | Question | Answer (decided 2026-12-22) |
| --- | --- | --- |
| 1 | Token definition | All tokens: input + cache reads + cache writes + output |
| 2 | What the /traction/ usage section shows (headline is accounts, approved 2026-12-21) | Tokens replace messages after 60 days of data; unchanged until then |
| 3 | Privacy wording | Small policy edits, live before step 7 merges; in-app text unchanged |
