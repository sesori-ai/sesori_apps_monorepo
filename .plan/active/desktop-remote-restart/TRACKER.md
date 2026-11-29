# Desktop Remote Restart Tracker

| Step | Status | PR |
| --- | --- | --- |
| 1 Raise the plan | Merged | #2960 |
| 2 Bridge | In this PR | |
| 3 Desktop | In review, stacked on step 2 | |
| 4 Phone | In progress | |
| 5 Regression docs | Not started | |
| 6 Verify and retire | Not started | |

## Verification results

| Cell | Result | Date (UTC) |
| --- | --- | --- |
| Bridge automated | | |
| Desktop automated | | |
| Client automated | | |
| iOS simulator end to end | | |

## Decisions log

- Plan review, 2026-11-29: `architecture-plan-review` rejected the first draft with six findings, all applied without
  another review:
  - Desktop's outbound push moved to `ControlCommandRepository` and a small notifier.
  - The fired timer always returns to `ready`.
  - 409 and 503 mapping is specified.
  - The cubit's in-flight state and live running count are modelled.
  - The repository returns sealed results, and the analytics owner is named.
  - The footer file location is corrected.
- Step 2 is 1,678 changed lines, 898 of them generated Freezed and JSON output; the authored part is about 780 lines, so it
  stays one PR. Desktop moved to its own step 3 PR.
- Implementation review, 2026-11-29: `architecture-implementation-review` approved steps 2 and 3 with no findings.
- Bridge choices made during implementation:
  - The seeded `none` emits no SSE, because clients fetch on connect.
  - A failed "now" send keeps the offer and any timer.
  - A repeated "when idle" request keeps the running clock.
