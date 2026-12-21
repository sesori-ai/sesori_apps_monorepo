# Token Growth Metric Tracker

No secrets, raw identifiers or production values here. Aggregate evidence only.

| Step | Repo | Status | PR | Deployed / evidence |
| --- | --- | --- | --- | --- |
| 1 Raise the plan | monorepo | In review | | n/a |
| 2 Contract test accepts count params | monorepo | Not started | | n/a |
| 3 Accept and export `harness_turn_usage` | auth | Not started | | |
| 4 Token columns, daily sums and view | analytics platform | Waits for decision 1 | | |
| 5 Privacy notice | auth | Waits for decision 3 | | |
| 6 Bridge turn-usage event, repository, service and sender | monorepo | Not started; reviewer note: add `tool/release` to `_reusable-bridge-build.yml`'s `.ci-workflow` sparse checkout, and verify the checker runs from the workflow revision against the product source | | |
| 7 Claude Code, Codex and OpenCode v2 report usage | monorepo | Not started | | |
| 8 Tokens on /internal/ and the traction sync | website | Waits for decision 2 | | |
| 9 Reconcile docs | monorepo | Not started | | n/a |
| 10 Verify and retire | monorepo | Not started | | |

## Decisions

| # | Question | Answer |
| --- | --- | --- |
| 1 | Token definition | Open |
| 2 | What the /traction/ usage section shows (headline is accounts, approved 2026-12-21) | Open |
| 3 | Privacy wording | Open |
