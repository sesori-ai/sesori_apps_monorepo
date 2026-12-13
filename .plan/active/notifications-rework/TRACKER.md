# notifications-rework tracker

Design questions are open (see [PLAN.md](PLAN.md#design-questions)); steps 2 and 3 do not depend on them.

| Step | Repo | Title | Needs | Status |
|---|---|---|---|---|
| 1 | monorepo | 🌱 [notifications-rework] Plan: notifications rework [step 1/11] | — | merged |
| 2 | monorepo | 🌿 [notifications-rework] Stop Sesori's reply pushes [step 2/11] | — | merged (#3290) |
| 3 | auth server | 🚧 [notifications-rework] Inbox threshold, agent categories, permission state and send outcome [step 3/11] | — | merged and deployed (auth server `4af52a4`) |
| 4 | monorepo | ⚙️ [notifications-rework] Pages and To-dos push at every priority, filtered per device [step 4/11] | 3 deployed | in PR. Stays fire and forget (the reply's `outcome` is read in step 8). Adds the agent toggles to the client's preferences record and patch now, so step 5 only adds the threshold. |
| 5 | monorepo | ⚙️ [notifications-rework] Notification settings: priority threshold and agent alerts [step 5/11] | 3 deployed, 4 | in PR, stacked on step 4. Toggle labels: "Alerts you asked for", "Urgent alerts". The threshold row opens a sheet; a new `NotificationPreferences` model (toggles plus threshold) replaces the bare map the repository cached. |
| 6 | monorepo | ⚙️ [notifications-rework] Report OS notification permission and prompt when off [step 6/11] | 3 deployed, 5 | not started |
| 7 | monorepo | ⚙️ [notifications-rework] Notification To-do kind [step 7/11] | report-issue step 4 | in PR. Schema v50. Settling marks the To-do notified at once, so no `inbox_answer_notice_builder.dart` change. `fileNotificationTodo` takes the shared `SesoriNotificationKind` (requested, urgent, unknown), which step 8 can reuse for the tool argument. |
| 8 | monorepo | 🚧 [notifications-rework] notify_user tool with delivery result [step 8/11] | 3 deployed, 4, 7 | not started |
| 9 | monorepo | ⚙️ [notifications-rework] Open the sender and show notification To-dos [step 9/11] | 7 | not started |
| 10 | monorepo | 🌱 [notifications-rework] Reconcile regression docs [step 10/11] | 2–9 | not started |
| 11 | monorepo | 🌱 [notifications-rework] Record the L3 run and retire the plan [step 11/11] | 10 | not started |
