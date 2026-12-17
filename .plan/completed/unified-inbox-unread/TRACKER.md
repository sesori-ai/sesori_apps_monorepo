# Unified Inbox Unread Tracker

| Step | Title | Status | PR |
| --- | --- | --- | --- |
| 1/3 | 🚧 [unified-inbox-unread] Bridge read and snooze state for inbox items [step 1/3] | Merged | #3393 |
| 2/3 | ⚙️ [unified-inbox-unread] Unread dot, bold title and unread badge [step 2/3] | Merged | #3394 |
| 3/3 | ⚙️ [unified-inbox-unread] Remind me menu and the Snoozed group, verify and retire [step 3/3] | In review | this PR |

## Verification results

| Cell | Result | Date (UTC) |
| --- | --- | --- |
| L2 automated: bridge inbox service, migrations; client cubit, repository, views, menu label, home, desktop | Pass (module_core 3228, module_app_ui 1994, desktop 475, app 751) | 2026-12-17 |
| L4 iOS simulator (headless, slot bridge, fixture data): unread dots and badge, To-do read on open, menu by long-press, Mark as unread, the same row's menu opened a second time, snooze a page In 1 hour, Snoozed group, back unread within 12 s of its time passing (`sesori_inbox_read_sim_test`) | Pass | 2026-12-17 |
| L4 second client: the bridge's `GET /inbox` showed the same read state the app set | Pass | 2026-12-17 |
| Second client on desktop: a real `InboxCubit` in the pointer-mode panel shows the dot after another device's change arrives as a counts event and reload, and its right-click Mark as unread goes to the bridge (`sesori_inbox_read_sync_test`) | Pass (widget test) | 2026-12-17 |
| Desktop right-click menu and Snoozed group, light and dark | Captured from the panel at desktop width (widget-rendered, in the PR) | 2026-12-17 |
| Second long-press on the same row after its menu was used | Fixed in the test harness: the live binding dropped the menu route's pointer cancel (`shouldPropagateDevicePointerEvents`); passes on the simulator | 2026-12-17 |
