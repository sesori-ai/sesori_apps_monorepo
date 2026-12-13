# Notifications rework: fewer, chosen pushes and a notify tool that says whether it landed

## Status

- **Plan slug:** `notifications-rework`
- **Created:** 2026-12-13, from origin/main `e05b907603` (monorepo) and origin/master `9204d34`
  (`sesori-ai/sesori_auth_server`).
- **State:** active, waiting on the design questions at the end before step 2 starts.
- **Review:** architecture plan review (sub-agent, 2026-12-13) approved with changes; all ten findings applied
  (cap as a To-do query, top-level `priority`, `agentId` forwarding, typed send response, named storage column,
  client switch arms in step 4, settings typing, permission read layering, single Sesori-session callback).
- **Series:** eleven PRs, titles in [TRACKER](TRACKER.md). Step 3 lands in `sesori-ai/sesori_auth_server`
  (branch `master`); every other step lands here.

## Goal

The user's words, via Sesori, with the later addition folded in:

1. Stop sending push notifications when an agent or Sesori replies.
2. New question pages and To-dos notify by priority, at or above a threshold the user sets. Default high (high and
   urgent). Today only urgent pages and To-dos notify.
3. A new MCP tool lets Sesori and agents send a notification, of two kinds with one setting each, both on by default:
   **requested** (the user asked to be told, e.g. "notify me if a flight is under €500") and **urgent** (the agent
   judges the user must know now, e.g. prod is down). Inputs: kind, title, short body, required reason (for
   requested, the reason names what the user asked for). It opens the sender's chat or agent page, and it also lands
   in the app's in-app list, so a dismissed push is not lost.
4. No junk. The tool description says these are rare: only when the user asked for exactly this, or something
   critical can't wait. Never progress, "done" or FYI. Prompt rules first; a per-agent urgent cap only if it is a few
   lines.
5. (Addition) The agent learns when a notification can't reach the user. The tool result says delivered or not, and
   why: no device registered, OS permission denied, this kind turned off in settings, push service error; "sent" where
   the server only knows the provider accepted it. The app reports its OS permission state with its push
   registration on launch and resume. A device not seen for a long time counts as unreachable. The tool description
   says what to do on a miss: never retry in a loop; urgent falls back to an urgent item the user sees in the app;
   requested gets one mention in the agent's next report. The app's notification settings show a gentle prompt when
   notifications are off at the OS level, and nowhere else.

Settings: one threshold picker for pages and To-dos and two toggles for agent notifications, all in the existing
notification settings screen.

## Current behavior (code facts)

- **Bridge push path.** `bridge/app/lib/src/push/`: `PushDispatcher` builds a `SendNotificationPayload` and fires
  `PushNotificationClient.sendNotification` unawaited (`POST <auth>/notifications/send`); the response body is
  ignored. `PushRateLimiter` keeps per-key cooldowns by category (`aiInteraction` 0, `sessionMessage` 30 s). Wired in
  `bridge/app/lib/src/orchestrator.dart` (~L607 dispatcher, ~L1253 `InboxPushListener`).
- **Reply pushes.** `CompletionPushListener` (`push/completion_push_listener.dart`) already skips Sesori agents
  (`_isSesoriAgentSession`). The orchestrator still pushes a completion when the user prompted it since its last
  turn ended (`PushSessionStateTracker.takeUserPromptedSinceTurnEnd`, `userPromptedSinceTurnEnd` field). Questions
  and permissions asked in the orchestrator session push under `aiInteraction`; agents never push them. Ordinary 1.x
  sessions push completions; their removal belongs to `.plan/active/sesori-1x-removal` phase 3.
- **Inbox pushes.** `InboxService._announce` (`bridge/app/lib/src/services/inbox_service.dart` ~L1017) emits on
  `urgentItems` only for `SesoriInboxPriority.urgent`; `InboxPushListener` → `PushDispatcher.dispatchInboxUrgent`
  sends category `aiInteraction`, event type `inbox_urgent`, collapsed per item. Priorities
  (`shared/sesori_shared/lib/src/models/sesori/sesori_inbox.dart`): `urgent`, `high`, `normal`, `whenever`. The
  `file_question_page` / `file_todo` descriptions and `_prioritySchema` in
  `bridge/app/lib/src/routing/sesori_mcp/groups/inbox/inbox_tool.dart` say "Only urgent … notify".
- **Auth server.** `src/routes/notifications.ts` `POST /notifications/send` → `NotificationService.sendToUser`
  (`src/services/notification-service.ts`): loads the user's device tokens, drops devices whose per-device toggle for
  the category is off (`NOTIFICATION_CATEGORY_SETTING_KEYS`, `src/models/notification.ts`), sends through FCM
  `sendEach`, deletes dead tokens, returns `{ devicesNotified, retryableFailures }` (the route returns
  `{ ok, devicesNotified }`). Data fields are flattened one by one into FCM `data`. Android `channelId` is the category.
- **Settings.** Per device, on the auth server: `src/models/settings.ts` (four booleans `aiInteraction`,
  `sessionMessage`, `connectionStatus`, `systemUpdate`, default true; stored sparse as `record<string, boolean>`),
  `GET/PATCH /auth/settings/:deviceId`. Client: `client/module_core/lib/src/api/notification_preferences_api.dart`,
  `repositories/notification_preferences_repository.dart`, `services/notification_preferences_service.dart`,
  `cubits/notification_preferences/`, screen `client/module_app_ui/lib/src/features/settings/notification_settings_view.dart`
  (sections "AI" and "System", one `_NotificationToggleRow` per category), shell
  `client/app/lib/features/settings/notification_settings_screen.dart`. Android channels are created from
  `NotificationCategory.values` (`client/app/lib/core/platform/flutter_local_notification_client.dart`).
- **Registration.** `NotificationRegistrationService` (`client/module_core/lib/src/services/`) sends the FID once per
  run through `POST /notifications/register-token` (`RegisterFidRequest`: fid, platform, deviceId). The server upserts
  the row and stamps `updatedAt` (`src/repositories/device-token-repo.ts`), so `updatedAt` is already a per-launch
  "last seen". `FirebasePushMessagingSource` requests OS permission at initialize and never reads it back. No
  open-system-settings helper exists. Desktop never registers for push.
- **In-app list.** There is no notification list. The inbox (question pages and To-dos) is the in-app list the app
  already has. To-dos have typed kinds (`SesoriInboxTodoKind`: ordinary, `mcpSignIn`, `issueReport`); the
  report-issue plan (`.plan/active/report-issue/`, step 4) adds an agent-filed To-do kind through the bridge, which is
  the template here.
- **Tool groups.** Inbox tools are orchestrator-only (`InboxService._orchestrator`). The Sesori MCP groups live in
  `bridge/app/lib/src/routing/sesori_mcp/groups/`; agents and Sesori both reach the `inbox` group.
- **Notification open.** `NotificationOpenTarget` (`client/module_core/lib/src/platform/notification_open_request.dart`)
  is `session` or `home`; `openNotificationTarget` (`routing/notification_session_route.dart`) routes it. Agent page
  route: `AppRouteSesoriAgent` (`/sesori/agents/:agentId`).
- **Release state.** Every Sesori 2.0 contract here (inbox pushes, `inbox_urgent`, To-do kinds) exists only in
  internal builds (`v2.0.0-internal.*`; last public release `v1.16.0`). No compatibility is owed for them.

## Design (phase 1)

### D1 — Reply pushes stop (goal 1)

The orchestrator's completion push goes: `CompletionPushListener` skips every Sesori session (agent or orchestrator)
for completions, so its `_isSesoriAgentSession` and `_isSesoriOrchestratorSession` callbacks merge into one
`_isSesoriSession` (the agent-only check for questions and permissions keeps its own role test).
`userPromptedSinceTurnEnd` and `takeUserPromptedSinceTurnEnd` lose their only reader and are removed. Questions and permissions asked in the orchestrator session keep pushing (they block on the user; they are
not replies). Agent → Sesori messages never pushed and still don't. Ordinary 1.x sessions are unchanged (see design
question Q1).

### D2 — Inbox pushes by priority (goal 2)

- New category `sesori_inbox` (shared `NotificationCategory.sesoriInbox`, auth server enum). Every filed page and
  To-do pushes under it with event type `inbox_item` (replaces `inbox_urgent`, internal only). The item priority
  travels as a new top-level, validated `priority` field on `SendNotificationPayload` and the server's send schema
  (required when the category is `sesori_inbox`, absent otherwise), not inside the free-string `NotificationData`,
  which the server deliberately never trusts for filtering. The phone does not need it. Collapse stays per item;
  cooldown 0.
- `InboxService._announce` emits every new item (stream renamed `filedItems`, payload gains `priority`). The bridge
  does not filter: the threshold is per device, so the auth server filters.
- Push copy: title `Sesori · <profile>`; body `Urgent: <title>` for urgent, `<title>` otherwise.
- Auth server: device setting `inboxThreshold` = `off | urgent | high | normal | all`, default `high`. A
  `sesori_inbox` push reaches a device only when its priority is at or above the device threshold (`all` includes
  `whenever`). The existing `#selectOptedInTokens` fallbacks (tokens with no `deviceId`, unmatched tokens, or a
  failed settings lookup) send unfiltered today. For `sesori_inbox` and the two agent categories they instead apply
  the defaults (threshold `high`, agent toggles on) to such tokens, and a settings lookup error drops the send with
  `push_error` rather than sending unfiltered. Test a `whenever` item to a legacy token and on a settings error.
- Tool text: "Only urgent pages notify the user's phone" becomes "The user picks in settings which priorities notify
  their phone; high and urgent by default." `_prioritySchema` description changes to match, keeping "use urgent only
  when work is blocked on it".

### D3 — The notify tool (goals 3, 4, 5)

- **Tool.** `notify_user` in the existing `inbox` group (no new group id, already in `SesoriToolGroupIds.pivot`), open
  to Sesori's orchestrator and its agents (resolved like `report_issue`, E6 in the report-issue plan); outside
  sessions get the existing not-Sesori refusal. Arguments: `kind` (`requested` | `urgent`), `title` (≤ 80 chars),
  `body` (≤ 200 chars), `reason` (≤ 200 chars, required).
- **Owner.** A new `UserNotificationService` (`bridge/app/lib/src/services/user_notification_service.dart`) files
  the in-app record, sends the push, awaits the server answer and returns a typed outcome. The tool group only turns
  that outcome into text.
- **In-app record: a To-do of a new kind `notification`.** Wire: `SesoriInboxTodoNotification { kind, reason }` as a
  third `SesoriInboxTodoKind` (key `notification`). Title = title, details = body, no summary (the list shows the body's first line); the app
  renders "Why: <reason>" from the kind. Priority `urgent` for urgent, `high` for requested. `forAgent` = the sending
  agent (null for Sesori). Filing it does **not** go through `_announce`'s inbox push (the notify push replaces it),
  and settling it sends no notice to Sesori or the agent (dismissing a notification is not news). Storage: one
  nullable `notification` column on `sesori_todos` with a typed drift converter holding `{kind, reason}`, the same
  shape report-issue gives its `issue_report` column. Waiting for report-issue step 4 only avoids merge conflicts.
- **Push.** Category `agent_requested` or `agent_urgent` (one per kind, so the server's per-category toggle is the
  setting), event type `agent_notification`, new `NotificationData.agentId` (null for Sesori), collapse per To-do id.
  Title `<agent name or "Sesori">: <title>`, body = body.
- **Delivery result.** The auth server answers `/notifications/send` with an `outcome` (D4), parsed into a new freezed
  `SendNotificationResponse` in `sesori_shared` beside `SendNotificationPayload` (outcome enum with an `unknown`
  parse fallback). The dispatcher gets an awaited `Future<PushSendOutcome>` path used only by `notify_user`; every
  other push stays fire-and-forget. `PushSendOutcome` mirrors the server: `sent(devices)` or `notDelivered(reason)`
  with reasons `noDevice`, `permissionDenied`, `turnedOff`, `inactiveDevices`, `pushError`. Transport and auth
  failures are logged and map to `pushError`; `unknown` maps to `sent` only when `devicesNotified > 0`, else
  `pushError`. `UserNotificationService` returns its own sealed result: `delivered(outcome)` or `rateLimited`.
- **Result text** (examples; final copy in step 8):
  - sent: "Sent to the user's phone. It is also in their To-dos in the Sesori app."
  - not delivered: "Not delivered: <reason in words>. Do not send it again." Then for urgent: "It waits as an
    urgent To-do in the Sesori app, which the user sees when they open it." For requested: "Mention it once in your
    next report to the user."
  - rate limited (urgent only): "Refused: you sent an urgent notification less than 10 minutes ago. Do not retry;
    put this in your next report." No To-do is filed.
- **Urgent cap.** `UserNotificationService` refuses an urgent call when the same sender (agent id, or null for
  Sesori, in the caller's profile) filed an urgent `notification` To-do in the last 10 minutes: one query over
  `sesori_todos`, like report-issue's E7 limits. No limiter entry, no in-memory state, survives restarts. Checked
  before the To-do is filed. Requested has no cap.
- **Tool description** (tone of the existing inbox texts: plain, imperative, one idea per sentence). Draft:
  > Notify the user's phone. Rare by design. Use `requested` only when the user asked to be told about exactly
  > this, and name their request in `reason`. Use `urgent` only when something critical can't wait for them to open
  > the app, such as production being down. Never for progress, "done", summaries or FYIs: those go in your normal
  > report. Each notification also lands in the user's To-dos. The result says whether it reached a device and, if
  > not, why. Never retry a notification that was not delivered. Agents and Sesori.
- **Opening it.** App: `NotificationOpenTarget.agent(agentId)` routes to `AppRouteSesoriAgent` over Sesori's home;
  a Sesori notification (no agent id) opens home (Sesori's chat). The To-do detail for the `notification` kind shows
  the reason, an **Open chat** button (same target) and a single **Dismiss** (settles done); it hides Refine and
  Can't do.

### D4 — Delivery knowledge on the auth server (goal 5)

- `register-token` accepts `notificationPermission`: `granted | denied | provisional | notDetermined` (optional;
  absent = unknown, treated as granted). Stored on the device-token row.
- `sendToUser` computes one `outcome`, first match wins:
  1. no device rows → `no_device`;
  2. every device filtered by its settings (category toggle, or inbox threshold) → `turned_off`;
  3. FCM accepted none → `push_error` (`no_device` if every row was deleted as stale);
  4. no accepting device is both permitted (not `denied`) and seen (`updatedAt`) in the last 30 days: if every
     accepting device is `denied` → `permission_denied`; otherwise → `inactive_devices` (this covers a mix of one
     denied fresh device and one permitted stale device);
  5. otherwise `sent` with `devicesNotified`.
  Test the mixed-device case.
  Devices with permission denied are still sent to: the state can be stale when the user flips it in OS settings
  without opening the app.
- Route reply: `{ ok: true, devicesNotified, outcome }`. Older bridges ignore the body.
- Settings: `inboxThreshold` (string enum), `agentRequested`, `agentUrgent` (booleans, default true). The stored
  sparse schema widens from `record<string, boolean>` to per-key validation against the public schema, so a string
  value is allowed only for `inboxThreshold`. The resolved `NotificationSettings` type is the booleans plus
  `inboxThreshold`. The category table becomes `Record<NotificationCategory, { toggle: BooleanSettingKey } |
  { threshold: true }>`, so it stays exhaustive: the two agent categories map to their toggles, `sesori_inbox` to the
  threshold check against the send body's `priority`.
- `CLIENT_SENDABLE_NOTIFICATION_CATEGORIES` gains the three new categories. `notificationDataSchema` and the fields
  `sendToUser` copies into FCM `data` gain `agentId`, so the phone can open the agent page.

### D5 — App: settings, permission reporting, prompt (goals 2, 3, 5)

- **Settings screen.** New section "Sesori" above "AI": a **Questions and To-dos** row that opens the existing
  settings picker pattern with Off / Urgent only / High and urgent (default) / Normal and above / All; then two
  toggles, **When you asked to be told** (`agentRequested`) and **Urgent from agents** (`agentUrgent`), reusing
  `_NotificationToggleRow`. State: `NotificationPreferencesLoaded` gains `inboxThreshold`; the patch request gains an
  `inboxThreshold` variant; the API record parses it. Foreground rendering (`ForegroundNotificationDispatcher`
  → `isEnabled`) treats `sesoriInbox` as enabled, since the server already filtered by threshold; the agent
  categories map to their toggles. The client switch arms for the three new categories land in step 4 with the
  shared enum, so the client keeps compiling.
- **Permission reporting.** `PushMessagingSource.notificationPermission()` (Firebase `getNotificationSettings()`),
  read only through `NotificationRegistrationService`, which already owns the source; the preferences cubit asks that
  service, and opens OS settings through a service method backed by the `SystemSettingsOpener` port.
  `RegisterFidRequest` gains `notificationPermission`. `NotificationRegistrationService` sends it with the FID at
  launch, and on resume (via the existing `LifecycleSource`) re-sends when the permission changed or the last send is
  over 24 hours old, which also keeps "last seen" fresh. One new field: the last sent `(fid, permission, at)`.
- **Prompt.** The notification settings screen shows one notice row at the top when the OS permission is denied:
  "Notifications are off for Sesori" with **Open settings** (new small `SystemSettingsOpener` platform port; iOS
  `app-settings:` through url_launcher, Android through the `app_settings` plugin). It re-reads the permission when
  the screen opens and on resume. No prompt anywhere else, no launch nag.

## Complexity budget

New persistent parts: three settings keys on the auth server, one `notificationPermission` field on device-token
rows, the `notification` column on `sesori_todos`. New in-memory parts: one "last registration sent" value in the
registration service. The urgent cap is a query, not state. Deliberately not added: delivery receipts
or open tracking, a bridge-side retry queue, a bridge-side settings cache, a new notification list or table, a new
MCP group, a per-agent counter table, desktop push. The awaited send path exists only for `notify_user`.

Evidence level: goal 1 and goal 4 are user-stated product rules. The cap (10 min per sender) is a cheap guard, not
for an observed failure.

## Cleanup assessment

- Removed in step 2: orchestrator completion push branch, `userPromptedSinceTurnEnd` tracking, its tests.
- Removed in step 4: `inbox_urgent` event type, `dispatchInboxUrgent`, `inboxUrgent` content builder, the
  `urgentItems` stream name (internal-only contract, no compatibility owed).
- No other cleanup found. The `aiInteraction` toggle still gates question and permission pushes.

## Steps

Each step lists the files it touches. Line estimates are authored lines plus tests; generated code is extra.

1. 🌱 **Raise the plan.** `.plan/active/notifications-rework/PLAN.md`, `TRACKER.md`.
2. 🌿 **Stop Sesori's reply pushes** (D1, ~150 lines). `bridge/app/lib/src/push/completion_push_listener.dart`,
   `push/push_session_state_tracker.dart`, `bridge/app/lib/src/orchestrator.dart` (the two role callbacks become one
   `isSesoriSession`), `bridge/app/test/push/completion_push_listener_test.dart`, `test/push/push_session_state_tracker_test.dart`,
   `docs/regression/notifications.md`. Independent of every other step.
3. 🚧 **Auth server: new categories, inbox threshold, permission state, send outcome** (D2 server half, D4; ~600
   lines; repo `sesori_auth_server`). `src/models/notification.ts`, `src/models/settings.ts`, `src/models/api.ts`
   (register-token and send schemas, notification data), `src/models/documents.ts` (device-token field),
   `src/repositories/device-token-repo.ts`, `src/services/notification-service.ts`, `src/services/settings-service.ts`,
   `src/repositories/settings-configuration-repo.ts`, `src/routes/notifications.ts`,
   `src/services/app-client-presence-service.ts` (pass the permission through), tests beside each. Covers the
   top-level `priority`, `agentId` forwarding and the split category table. Deploys before
   any monorepo step that sends a new category (4 and 8) reaches an internal build.
4. ⚙️ **Inbox items push by priority** (D2 bridge half, ~300 lines). `shared/sesori_shared/lib/src/models/sesori/notification_data.dart`
   (`sesoriInbox`, `agentRequested`, `agentUrgent` categories; `inboxItem`, `agentNotification` event types;
   `agentId` data field), `send_notification_payload.dart` (top-level `priority`), regenerated freezed/json;
   client switch arms in `client/module_core/lib/src/repositories/notification_preferences_repository.dart` and
   `api/notification_preferences_api.dart` (inbox → enabled, agent categories → their toggles);
   `bridge/app/lib/src/services/inbox_service.dart` (`_announce`), `push/inbox_push_listener.dart`,
   `push/push_dispatcher.dart`, `push/push_notification_content_builder.dart`, `orchestrator.dart` (wiring),
   `routing/sesori_mcp/groups/inbox/inbox_tool.dart` (texts), tests under `bridge/app/test/push/` and
   `test/services/inbox_service_test.dart`, `docs/regression/notifications.md`, `sesori-questions-and-todos.md`,
   `sesori-mcp.md`. Needs step 3 deployed.
5. ⚙️ **App: Sesori notification settings** (D5 settings, ~450 lines). `client/module_core/lib/src/api/notification_preferences_api.dart`,
   `repositories/notification_preferences_repository.dart`, `services/notification_preferences_service.dart`,
   `cubits/notification_preferences/notification_preferences_cubit.dart` and `_state.dart`, new
   `foundation/models/notification_inbox_threshold.dart` (enum), `client/module_app_ui/lib/src/features/settings/notification_settings_view.dart`,
   l10n ARB plus generated `app_localizations*.dart`, tests in `client/module_core/test/` and
   `client/module_app_ui/test/features/settings/`. Needs step 3 deployed and step 4's shared enum.
6. ⚙️ **App: report OS permission and prompt when off** (D5 permission and prompt, ~350 lines).
   `client/module_core/lib/src/platform/push_messaging_source.dart`, new `platform/system_settings_opener.dart`,
   `capabilities/notifications/register_fid_request.dart`, `services/notification_registration_service.dart`,
   `repositories/notification_repository.dart`, `cubits/notification_preferences/` (permission field),
   `client/app/lib/core/platform/firebase_push_messaging_source.dart`, `firebase/no_op_push_messaging_source.dart`,
   new `client/app/lib/core/platform/flutter_system_settings_opener.dart`, `client/app/lib/core/di/register_module.dart`,
   `client/app/pubspec.yaml` (`app_settings`), `notification_settings_view.dart` (notice row), l10n, tests. Needs
   step 3 deployed. Can run in parallel with step 5 after it (same view file: stack on 5).
7. ⚙️ **Notification To-do kind** (D3 in-app record, ~350 authored lines plus drift output).
   `shared/sesori_shared/lib/src/models/sesori/sesori_inbox.dart` (`SesoriInboxTodoNotification`, kind key),
   `bridge/app/lib/src/api/database/tables/sesori_todos_table.dart` (nullable `notification` column, typed
   converter) plus schema bump and generated steps,
   `repositories/models/todo.dart`, `repositories/todo_repository.dart`, `repositories/mappers/inbox_mapper.dart`,
   `services/inbox_service.dart` (`fileNotificationTodo`, no inbox push, silent settle),
   `services/inbox_answer_notice_builder.dart` if the silent settle lives there, tests. Starts after report-issue
   step 4 merges, on the column shape it sets.
8. 🚧 **`notify_user` tool with delivery result** (D3 tool, cap, outcome; ~500 lines).
   New `bridge/app/lib/src/services/user_notification_service.dart`; `push/push_dispatcher.dart` (awaited
   `sendAgentNotification`), `push/push_notification_client.dart` (parse the reply), new
   `shared/sesori_shared/lib/src/models/sesori/send_notification_response.dart` plus generated, new
   `push/push_send_outcome.dart`, `repositories/todo_repository.dart` (recent-urgent query for the cap),
   `push/push_notification_content_builder.dart`,
   `routing/sesori_mcp/groups/inbox/inbox_tool.dart` (definition and description),
   `inbox_tool_group.dart` (call and result text), `routing/sesori_mcp/models/sesori_mcp_tool_arguments.dart` plus
   generated, `orchestrator.dart` (wiring), tests, `docs/regression/sesori-mcp.md`, `notifications.md`. Needs 3, 4, 7.
9. ⚙️ **App: open the sender and show notification To-dos** (D3 app half, ~300 lines).
   `client/module_core/lib/src/platform/notification_open_request.dart` (`agent` target),
   `routing/notification_session_route.dart`, `client/app/lib/core/platform/firebase_push_messaging_source.dart`
   (`notificationOpenFromMessage` reads `agentId`), `client/app/lib/core/platform/flutter_local_notification_client.dart`
   (foreground payload keeps it), `client/module_core/lib/src/platform/local_notification_payload.dart`,
   `ForegroundNotificationDispatcher` and `LocalNotificationClient.show` (both pass `agentId` through; today they
   pick fields and drop it, so a foreground tap would open home), with a test of a foreground message through local
   display and tap routing,
   `client/module_app_ui/lib/src/features/sesori/sesori_inbox_views.dart` (`SesoriTodoDetail` notification branch),
   `client/module_core/lib/src/cubits/inbox/inbox_cubit.dart` if Dismiss needs a call, l10n, tests. Needs 7; can run
   beside 8.
10. 🌱 **Reconcile regression docs.** `docs/regression/notifications.md`, `sesori-mcp.md`,
    `sesori-questions-and-todos.md`, `docs/SECURITY.md` (push payloads now carry agent notification title, body and
    agent name in plaintext through the auth server and Apple/Google, like other pushes). Each feature step already
    updates its docs; this step only reconciles.
11. 🌱 **Record the L3 run and retire the plan.** `TRACKER.md`, move to `.plan/completed/notifications-rework/`.

Parallelism: 2 any time. 3 first among the rest. 4 after 3 deploys; 5 and 6 after 3 deploys (5 needs 4's shared
enum, 6 stacks on 5). 7 after report-issue step 4; 8 after 4 and 7; 9 after 7.

## Verification

- Per step: owning package analyze and directly relevant tests (bridge `dart test test/push test/services`,
  auth server `npm test` for the touched suites, client module tests).
- **L3 (recorded matrix, step 11):** a sandboxed local bridge (`sesori-local-testing` skill, slot allocation) against
  the dev auth server, and the app on a headless iOS simulator (`xcrun simctl boot`, fixture data):
  - an orchestrator turn the user prompted completes without a push (bridge push log, fake or dev server);
  - pages and To-dos at each priority against thresholds Off / Urgent / High / All: the server's outcome per push;
  - `notify_user` from an agent and from Sesori: result text for `no_device` (no registered device), `turned_off`
    (toggle off), `permission_denied` (simulator permission denied via `xcrun simctl privacy`), `sent`, and the urgent
    cap; the To-do appears in the app with reason, Open chat, Dismiss, and Dismiss sends no notice;
  - push tap routing with `xcrun simctl push` payloads: agent notification opens the agent page, Sesori's opens home,
    inbox item opens home;
  - settings screen: picker, two toggles persisted across relaunch, the OS-off notice row and Open settings.
- Real FCM delivery to a device is L4 (external) and not in this matrix.

## Risks

- **Deploy order.** A bridge sending `sesori_inbox` or `agent_*` to an old auth server gets 400 (strict category
  enum). Step 3 deploys before 4 and 8 reach a build. Internal builds only; no public peer affected.
- **Wire for released apps.** v1.16 apps never see Sesori pushes; new categories decode as `unknown` on any older
  internal build and open home. Android creates channels for the new categories from the enum.
- **Privacy.** Agent notification title and body travel in plaintext through the auth server and Apple/Google,
  like existing pushes; step 10 keeps `docs/SECURITY.md` and the in-app explainer accurate.
- **Conflicts.** Step 7 touches the same To-do files as report-issue step 4; it waits for that merge.

## Design questions

Open for the user; each has a recommendation the plan is written to.

- **Q1 — 1.x session completion pushes.** (a) Keep until 1.x sessions are removed (sesori-1x-removal phase 3).
  (b) Stop them now too. Recommended: (a); the request names agents and Sesori, and 1.x goes away on its own plan.
- **Q2 — In-app record.** (a) A To-do of a new `notification` kind with Open chat and Dismiss. (b) A notice line in
  Sesori's chat. (c) A new Notifications list. Recommended: (a); it is the list the app already has and it survives a
  dismissed push.
- **Q3 — Threshold options.** (a) Off / Urgent only / High and urgent / Normal and above / All. (b) Urgent only /
  High and urgent / All. Recommended: (a); Off replaces today's AI-interactions toggle for inbox pushes.
- **Q4 — Undelivered urgent fallback.** (a) The notification's own urgent To-do is the fallback; the result tells
  the agent it waits there. (b) The agent also files a separate urgent question page or To-do (through Sesori for
  agents). Recommended: (a); (b) duplicates the same item.
- **Q5 — Urgent cap.** (a) One urgent notification per sender per 10 minutes; extra calls are refused with a
  "put it in your report" result. (b) No cap, prompt rules only. Recommended: (a); it is one entry in the existing
  limiter.

## Later phases (rough)

- Desktop: show agent notifications and inbox items as desktop OS alerts while the window is hidden, from the relay
  stream like question attention today.
- Per-device delivery detail in the tool result (which device, when last seen), if agents need it.
- Quiet hours for inbox and requested notifications; urgent bypasses them.
- Remove 1.x completion pushes together with 1.x sessions (sesori-1x-removal phase 3).
- A "notifications" filter or section in the inbox if notification To-dos crowd out real To-dos.
