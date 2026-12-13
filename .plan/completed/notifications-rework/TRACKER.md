# notifications-rework tracker

Completed 2026-12-13. The design questions were settled before step 2.

| Step | Repo | Title | Needs | Status |
|---|---|---|---|---|
| 1 | monorepo | 🌱 [notifications-rework] Plan: notifications rework [step 1/11] | — | merged |
| 2 | monorepo | 🌿 [notifications-rework] Stop Sesori's reply pushes [step 2/11] | — | merged (#3290) |
| 3 | auth server | 🚧 [notifications-rework] Inbox threshold, agent categories, permission state and send outcome [step 3/11] | — | merged and deployed (auth server `4af52a4`) |
| 4 | monorepo | ⚙️ [notifications-rework] Pages and To-dos push at every priority, filtered per device [step 4/11] | 3 deployed | merged (#3291). Stays fire and forget (the reply's `outcome` is read in step 8). |
| 5 | monorepo | ⚙️ [notifications-rework] Notification settings: priority threshold and agent alerts [step 5/11] | 3 deployed, 4 | merged (#3292). Toggle labels: "Alerts you asked for", "Urgent alerts". The threshold row opens a sheet; a new `NotificationPreferences` model (toggles plus threshold) replaces the bare map the repository cached. |
| 6 | monorepo | ⚙️ [notifications-rework] Report OS notification permission and prompt when off [step 6/11] | 3 deployed, 5 | merged (#3296). A separate `NotificationPermissionCubit` drives the notice; `app_settings` opens the OS notification page on both platforms, so no `url_launcher` branch. |
| 7 | monorepo | ⚙️ [notifications-rework] Notification To-do kind [step 7/11] | report-issue step 4 | merged (#3295). Schema v50. The answers notice skips notification To-dos (`SesoriTodoDao._unnotified`), so no `inbox_answer_notice_builder.dart` change. `fileNotificationTodo` takes the shared `SesoriNotificationKind` (requested, urgent, unknown), which step 8 can reuse for the tool argument. |
| 8 | monorepo | 🚧 [notifications-rework] notify_user tool with delivery result [step 8/11] | 3 deployed, 4, 7 | merged (#3297). The cap is a DB count of the sender's urgent notification To-dos in the last 10 minutes, under a per-profile lock; a refused one files nothing. Limits: title 80, body and reason 200. The push is `<sender>: <title>`, collapsed per To-do; an unknown outcome counts as sent only when devices were notified. |
| 9 | monorepo | ⚙️ [notifications-rework] Open the sender and show notification To-dos [step 9/11] | 7 | merged (#3299) |
| 10 | monorepo | 🌱 [notifications-rework] Reconcile regression docs [step 10/11] | 2–9 | merged (#3301) |
| 11 | monorepo | 🌱 [notifications-rework] Record the L3 run and retire the plan [step 11/11] | 10 | in PR. [L3 run (2026-12-13)](#l3-run-2026-12-13) |

## L3 run (2026-12-13)

Main `81e8018b98` (step 9) plus the step 10 docs. Slot 1: a source bridge under `env -i` in an `l3-sandbox.sh` HOME
(`check` all PASS, gh shim on the dummy token), Claude Code pinned to 9router `test-oai`, against the production auth
server (step 3 deployed at `4af52a4`). The app ran on the headless iOS simulator `sesori-dev-1` under a throwaway
integration test that was not committed. A local pass-through in front of the auth server (`--auth-backend`) logged
each `/notifications/send` body and answer, never headers or tokens. Account 1 already had 14 registered devices
that FCM still accepts, and the simulator became the 15th.

| Cell | Result | Evidence |
|---|---|---|
| An orchestrator turn the user prompted completes without a push | PASS | Reply "L3 OK"; no `/notifications/send` |
| Pages and To-dos at each priority, default threshold (High) | PASS | urgent and high: `sent`, 14 devices; normal and whenever (To-do and page): `turned_off`, 0 |
| The same with the simulator set to All | PASS | normal and whenever: `sent` to exactly 1 device (the simulator) |
| `notify_user` from Sesori: `sent` | PASS | `agent_requested`, title `Sesori: <title>`, no `agentId`; "Sent to the user's phone. It is also in their To-dos…" |
| `notify_user` from an agent: `sent` | PASS | `L3 Notifier: <title>`, `agentId` set, requested and urgent; To-do `forAgent` is the agent |
| Urgent cap | PASS | Sesori's second urgent within 10 minutes: "Refused: you sent an urgent notification less than 10 minutes ago. Nothing was sent or filed…", no push; the agent's urgent passed, since the cap is per sender |
| Urgent agent alerts off on the simulator | PASS | The agent's next urgent went to 14 of 15 devices |
| `no_device` (second pass) | PASS | After `POST /auth/logout` with the slot account's own JWT cleared its registrations: `no_device`, 0 devices; "Not delivered: the user has no phone registered for notifications. Do not send it again…" |
| Threshold Off (second pass, the simulator the only device) | PASS | urgent and high To-dos: `turned_off`, 0; a requested `notify_user` right after: `sent`, 1 |
| Threshold Urgent only (second pass) | PASS | urgent: `sent`, 1; high and normal: `turned_off`, 0 |
| Account-wide `turned_off` (second pass, "Alerts you asked for" off) | PASS | requested `notify_user`: `turned_off`; "Not delivered: the user turned this kind of notification off in Sesori's settings. Do not send it again…" |
| `permission_denied` | BLOCKED | Needs the app to report a denied OS permission. `xcrun simctl privacy … notifications` is refused on the iOS 27.1 runtime, and `SESORI_TEST_MODE` skips the native prompt; unit tests cover it |
| The To-do in the app: reason, Open chat, Dismiss; Dismiss sends no notice | PASS | "from L3 Notifier" tag, "Why: …", Open chat opened that agent's page; Dismiss settled the To-do `done` and the orchestrator got no new message |
| Push tap routing with `xcrun simctl push` | BLOCKED | A headless simulator takes no taps (see the local-testing skill); routing is covered by the dispatcher and route tests |
| Settings: picker, both toggles persisted across relaunch | PASS | Threshold sheet, All and urgent off kept after relaunch, then restored to High and on |
| Settings: OS-off notice row and Open settings | BLOCKED | `xcrun simctl privacy … notifications` is refused on the iOS 27.1 runtime ("Failed to create TCC authorization record"), so the permission can't be denied; widget tests cover the row |

Second pass (same day, same setup): all 15 registrations belonged to the slot account itself (`/notifications/send`
sends only to the JWT's user). `POST /auth/logout`, the account-scoped route, removed them with that account's own
JWT. The first relaunch after it re-registered the uninstalled install: the app's access token outlives the logout, and
FCM's failure on it surfaced as `push_error`. A second logout and one clean launch left the simulator as the only
device. The defaults were restored afterwards.

Screenshots: [To-dos](https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/7ff121727c5673760283a8f1d85656b43a9f1c69/notifications-rework/step11-l3/todo-todos-list.png), [agent To-do](https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/7ff121727c5673760283a8f1d85656b43a9f1c69/notifications-rework/step11-l3/todo-agent-todo-detail.png),
[Open chat](https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/7ff121727c5673760283a8f1d85656b43a9f1c69/notifications-rework/step11-l3/todo-open-chat-agent-page.png), [dismissed](https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/7ff121727c5673760283a8f1d85656b43a9f1c69/notifications-rework/step11-l3/todo-dismissed.png),
[settings before](https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/7ff121727c5673760283a8f1d85656b43a9f1c69/notifications-rework/step11-l3/settings-settings-before.png), [threshold sheet](https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/7ff121727c5673760283a8f1d85656b43a9f1c69/notifications-rework/step11-l3/settings-threshold-sheet.png),
[settings after](https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/7ff121727c5673760283a8f1d85656b43a9f1c69/notifications-rework/step11-l3/settings-settings-after.png), [after relaunch](https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/7ff121727c5673760283a8f1d85656b43a9f1c69/notifications-rework/step11-l3/verify-settings-relaunched.png),
[threshold Off](https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/ac8fa06bfac38c1c8e238a296f7201afb3b3337b/notifications-rework/step11-l3/off-threshold-off.png), [Urgent only](https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/ac8fa06bfac38c1c8e238a296f7201afb3b3337b/notifications-rework/step11-l3/urgent-urgent-only.png).
