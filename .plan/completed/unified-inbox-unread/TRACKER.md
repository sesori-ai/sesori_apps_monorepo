# Unified Inbox Unread Tracker

| Step | Title | Status | PR |
| --- | --- | --- | --- |
| 1/3 | 🚧 [unified-inbox-unread] Bridge read and snooze state for inbox items [step 1/3] | Merged | #3393 |
| 2/3 | ⚙️ [unified-inbox-unread] Unread dot, bold title and unread badge [step 2/3] | Merged | #3394 |
| 3/3 | ⚙️ [unified-inbox-unread] Remind me menu and the Snoozed group, verify and retire [step 3/3] | In review | this PR |

## Verification results

| Cell | Result | Date (UTC) |
| --- | --- | --- |
| L2 automated: bridge inbox service, migrations; client cubit, repository, views, menu label, home, desktop | Pass (module_core 3223, module_app_ui 1989) | 2026-12-17 |
| L4 iOS simulator (headless, slot bridge, fixture data): unread dots and badge, To-do read on open, menu by long-press, Mark as unread, snooze a page In 1 hour, Snoozed group, back unread within 12 s of its time passing (`sesori_inbox_read_sim_test`) | Pass | 2026-12-17 |
| L4 second client: the bridge's `GET /inbox` showed the same read state the app set | Pass | 2026-12-17 |
| Desktop right-click menu, Snoozed group | Widget tests only (no desktop run) | 2026-12-17 |
| Second long-press on the same row after its menu was used | Opened no menu on the simulator, 3 of 3 runs; widget tests (Android and iOS, with a state change) open it. The sim test snoozes another row | Open finding | 2026-12-17 |
