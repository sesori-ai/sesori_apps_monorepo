# Desktop Remote Restart Tracker

| Step | Status | PR |
| --- | --- | --- |
| 1 Raise the plan | Merged | #2960 |
| 2 Bridge | Merged | #2961 |
| 3 Desktop | Merged | #2962 |
| 4 Phone | Merged | #2963 |
| 5 Regression docs | Merged | #2965 |
| 6 Verify and retire | In this PR | |

## Verification results

| Cell | Result | Date (UTC) |
| --- | --- | --- |
| Bridge automated | Pass: service (`fake_async`), handler, orchestrator and shared model tests in #2961 CI | 2026-11-29 |
| Desktop automated | Pass: dispatcher, notifier and update service tests in #2962 CI | 2026-11-29 |
| Client automated | Pass: repository, cubit and widget tests in #2963 CI, including the sheet-dismiss regression test | 2026-11-29 |
| iOS simulator end to end | Pass, see below | 2026-11-29 |

iOS simulator run: headless slot simulator, main at the #2965 merge, a source bridge built from main and run with
`--control-url` under `env -i` with an isolated HOME and data dir, and a fake Desktop control peer. The peer checked the
Bearer secret, served the slot account's token, pushed `update_availability` 1.11.0 and recorded control messages. A
local, uncommitted integration test drove the phone app:

- The Settings gear showed the update dot.
- Settings showed "Restart to update · Sesori Desktop 1.11.0 is ready".
- The sheet showed "No sessions are running." with Restart now, Restart when idle and Cancel.
- Restart when idle showed "Restarts after 15 quiet minutes" with a Cancel button. Cancel returned the row to ready. The
  peer received no `restart_to_update` for either.
- Restart now closed the sheet, left Settings open, and showed "Restarting Sesori Desktop…". The peer received exactly
  one `restart_to_update`.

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
- Step 4 is about 1,968 lines (about 1,451 authored, about 515 generated localizations). It stays one PR because
  splitting module_core from the UI would leave the cubit unused.
- `architecture-implementation-review` approved step 4 with no findings.
- Codex on step 4: the sheet's auto-dismiss could pop Settings while the sheet animated out. Fixed by popping only
  while the sheet's route is current, with a widget test.
- The gear dot is 7px `fgQuaternary` inside the glass circle. The first version was invisible: a subtle grey outside
  the circle.
