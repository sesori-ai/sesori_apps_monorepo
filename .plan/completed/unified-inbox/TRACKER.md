# Unified Inbox Tracker

| Step | Title | Status | PR |
| --- | --- | --- | --- |
| 1/3 | ⚙️ [unified-inbox] One Inbox tab with To-do-style rows [step 1/3] | Merged | #3389 |
| 2/3 | 🌿 [unified-inbox] Priority sections and the leading bar [step 2/3] | Merged | #3390 |
| 3/3 | 🌿 [unified-inbox] Drop the list's one-tap answer, verify and retire [step 3/3] | In review | this PR |

## Verification results

| Cell | Result | Date (UTC) |
| --- | --- | --- |
| L2 automated: `module_core` 3206, `module_desktop_core` 490, `module_app_ui` 1979, `app` 751, `desktop` 474 tests; `flutter analyze` / `dart analyze` clean on all five | Pass | 2026-12-16 |
| Phone, headless iOS simulator (`sesori-dev-1`): a fixture Inbox in light and dark; approvals on top, Urgent above High, bar on urgent rows, a page row and a To-do row open on tap, Whenever dimmed, Answered folded, tab badge 13 | Pass | 2026-12-16 |
| Phone, headless iOS simulator (`sesori-dev-1`): in the real home shell, tapping the real answered-pages chat card that names two pages switches to the Inbox tab with Answered unfolded, and both pages are listed | Pass | 2026-12-16 |
| Phone, headless iOS simulator (`sesori-dev-1`): in the real home shell, tapping the real settled-To-dos chat card that names two To-dos switches to the Inbox tab with Closed unfolded, and both To-dos are listed | Pass | 2026-12-16 |
| Desktop panel: widget tests in `desktop_sesori_screen_test` (Inbox tab, To-do opening inside the tab, narrow-window sheet, stored `questions`/`todos` tabs restore to Inbox) plus fixture captures in #3389 and #3390 | Pass | 2026-12-16 |

Notes:
- The live-bridge simulator walks (`sesori_inbox_sim_test`, `sesori_l3_sim_test`, `sesori_home_sim_test`) were updated for the Inbox tab but not run. They need hand-seeded fixture pages on a live 2.0 bridge, and the plan's matrix asks for fixture shots, not those walks.
- Answered and Closed remain two folded sections. Merging them into one history is a phase 2 item (see Open notes in `PLAN.md`).
