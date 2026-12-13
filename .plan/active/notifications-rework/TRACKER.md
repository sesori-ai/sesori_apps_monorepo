# notifications-rework tracker

Design questions are open (see [PLAN.md](PLAN.md#design-questions)); steps 2 and 3 do not depend on them.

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
| 10 | monorepo | 🌱 [notifications-rework] Reconcile regression docs [step 10/11] | 2–9 | in PR |
| 11 | monorepo | 🌱 [notifications-rework] Record the L3 run and retire the plan [step 11/11] | 10 | not started |
