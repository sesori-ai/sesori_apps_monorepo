# Sesori pivot — 1.x cleanup ledger

Code and contracts kept only so v1.16 apps and pre-pivot state keep working.
Every pivot step appends what it leaves behind here. A separate plan removes
these once few v1.16 apps remain; nothing here is removed during phase 1.

Each entry: what it is, where it lives, and why it is still needed.

## Bridge

- Project routes, catalog import and the project glossary: v1.16 apps list and
  open projects through them.
- Fork, send-to-session, pins, new-session defaults, session search and the
  prompt index: v1.16 session list and composer features.
- The `tasks` Sesori tool group and `ScheduledTaskAgentService`: non-pivot
  sessions and v1.16 apps still create and run 1.x scheduled tasks.
- `ScheduledTaskTimerListener`'s 1.x task pass (`ScheduledTaskRunService.runDue`):
  duties share the timer, so only that pass goes with the scheduled tasks; the
  timer and `ScheduledTaskOccurrenceCalculator` stay for duties.
- The 1.x task runner (`ScheduledTaskRunService`, `ScheduledTaskService`, the `scheduled_tasks` and
  `scheduled_task_runs` tables) and its bridge routes: the update deletes every 1.x task once (step 27), but v1.16
  apps can still create and run new ones. They go with the MCP `tasks` group (feature 72).
- The one-time 1.x task removal (step 27): the `legacy_task_removals` table, `LegacyTaskRemovalDao`,
  `LegacyTaskRemovalRepository`, `RemovedLegacyTask` and `LegacyTaskRemovalService` with its `resumePending()` call
  at start. It goes once every computer has sent its removal notices, or with the 1.x tables.
- The `reassignDuties` notice kind in `sesori_shared` and the client's card for it: nothing sends it since step 27,
  but older transcripts still hold it.
- `WorkTemplate.command` and the command-duty path in `DutyService`: only duties adopted from 1.x tasks before
  step 27 carry a command, and step 27 stopped adopting. Script duties (`script`) are separate and stay.
- `send_page` and marker pages (`interactionKind: page`) in `agent_pages`:
  non-pivot sessions still ask through them.
- `marksOfSessions`: still marks 1.x scheduled-task sessions.
- The toggle-based grant for non-pivot sessions (the `agent-tools` master
  switch and per-group toggles narrowing `SesoriMcpAccessService.groupsFor`,
  and `mint` adding the groups that are on to every launch): 1.x sessions
  still get their tools from the settings toggles. `SesoriToolGroupIds.toggled`
  (the groups with a switch, unlike `agents`) goes with them.
- Bridge routes that lost their last caller in the new app (step 27): the
  scheduled-task routes `GET /scheduled-tasks` and `POST /scheduled-task/runs`,
  `/scheduled-task/create`, `/scheduled-task/update`, `/scheduled-task/enabled`,
  `/scheduled-task/delete` and `/scheduled-task/run-now`. v1.16 apps still list,
  edit and run 1.x tasks through them. The scheduled-task can't-start push
  (`scheduled_task_run_failed`, with its `taskId`) also has no target in the new
  app, which ignores the id and opens Sesori's home.
- Push paths that only serve user-visible sessions (`CompletionPushListener`'s
  per-session completion and immediate question/permission pushes, gated by role
  for Sesori's sessions): 1.x sessions the user drives directly still push.

## Client

- Client `COMPATIBILITY` defaults and fallbacks for bridges older than 2.0:
  the defaults on response models the app decodes (`shared/sesori_shared`
  models whose marker names an older *bridge*) and the marked branches in
  `client/module_core` and `client/module_app_ui` (for example `SessionApi`,
  `SessionRepository`, `PluginRepository`, `SessionDetailLoadService`,
  `SessionWindowService`). The gate in `SesoriProfileService` covers only the
  Sesori screens; the 1.x screens still reach pre-2.0 bridges through these
  paths. They become removable once steps 25–31 have removed the 1.x screens,
  so that every remaining client path to a computer passes the 2.0.0 gate.
  Check each marker then rather than removing them wholesale. Defaults that let
  a *newer bridge* read requests from v1.16 apps stay until those apps are
  gone.
- `HealthResponse.bridgeKind`'s `@Default(BridgeKind.cli)` (bridges before
  v1.9.1): the gate reads health from every bridge, however old, to say how to
  update it, so the default stays while pre-1.9.1 bridges still need that.
- The per-feature older-bridge results and notices, and their l10n strings.
  This list is not exhaustive; search for the bridge-too-old variants when the
  removal plan starts. Known ones: `SideChatMergeSupport.bridgeUpdateRequired`,
  `SideQuestionAvailability.bridgeUpdateRequired`, the file-preview "update the
  bridge" result, the add-project dialog's update hint, the pull-request
  watch list's unsupported-bridge state, and `SendToSessionResult`'s
  older-bridge outcome. Under the gate a
  2.0 screen never meets a pre-2.0 bridge, so only the 1.x screens show them,
  and they go once steps 25–31 remove those screens. The shared
  `bridge_update_sheet.dart` stays: the gate's "Update Sesori on this
  computer" opens it.
- The phone's way from Sesori's home to the 1.x session list ("Open sessions"
  on the waiting, update and failure states of `SesoriHomeScreen`, in
  `client/app/lib/features/sesori/`): it is how a phone with no computer yet
  reaches the connect-a-computer onboarding, which still lives on the 1.x home,
  and how a pre-2.0 bridge stays usable. It goes when step 25 replaces the 1.x
  home and the onboarding moves to Sesori's home.
- The phone's "nothing below" fallbacks still go to the 1.x home
  (`AppRoute.home()`): closing the harness or archive flow, a deleted
  session's route, notification settings, the Scheduled pages and session
  detail's back button when opened with no page beneath. Computer switches
  and notification opens already start from the shell's home
  (`RouteDispatcher.homePath`). The fallbacks move to Sesori's home when step
  25 replaces the 1.x home.
- `SessionDetailScreen`'s `auditView` and the 1.x routes it serves stay beside
  `SesoriChatSession`, which reuses the same body for Sesori's chat.
- `BridgeSettingsResponse.checkIns` is nullable only because 1.x bridges omit
  it. Once no client reads `/settings` from a pre-2.0 bridge, make it required
  and drop the `checkIns: null` arguments in the client settings tests.
- `HomeComputerButton` and `homeComputerSubtitle`
  (`client/module_app_ui/lib/src/widgets/home_computer_button.dart`) serve
  both the 1.x home and Sesori's home header. They read `ProjectListCubit`
  for the computer's status, so they stay when step 25 removes the 1.x home,
  moving to whatever then reports the computer's status.
- `AgentQuestionPageSource` and `DismissibleQuestionPageSource`
  (`client/module_core/lib/src/services/`) feed an agent's 1.x session page
  (`send_page`) to the shared question page. They go with session pages,
  together with `PendingPageCubit`'s dismiss and `showQuestionPage`. The
  shared `requiresAnswers` gate stays for `InboxQuestionPageSource` and
  `showInboxQuestionPage`.
- The `scheduledTask*` session marks on the 1.x list (`SessionScheduledMark.legacyTask` and the tile's task mark) go
  with the 1.x session list (step 25). Step 27 already removed the list's recurring-task fold, so every run is its own
  row.
- The duty formatter's l10n keys keep their 1.x names (`scheduledTaskDaily`,
  `scheduledTaskWeekly`, `scheduledTaskInZone`, `scheduledTaskNewerApp` and
  the other `scheduledTask*` keys `DutyScheduleFormatter` and
  `sesori_agent_parts.dart` read). Rename them to `duty*` when convenient.
- Desktop step 23 leaves 1.x ways in and out of Sesori's page: the 1.x
  sidebar's "Sesori" row (`desktop-sidebar-sesori`, `onOpenSesori` on
  `DesktopSidebar` and `DesktopCockpitShell`), which goes with the 1.x
  sidebar (step 31), and the Sesori page's "Open sessions" link to the 1.x
  sessions home (`AppRoute.home()`, `/sessions`), which goes with that home
  (step 25). `/sesori/new-profile` is a flat cockpit route
  beside them; fold it under `/sesori` if the shell's routes are regrouped.
- `DesktopSessionDetailScreen` gained `hasToolbar` and `expectedDetailRoute`
  only so Sesori's chat can reuse it without the 1.x breadcrumb toolbar.
  Once the 1.x session pages go, the screen serves only Sesori's chat and
  both parameters can collapse into it.
- `desktop_sidebar_expansion.dart` (`DesktopExpansionAnimator`,
  `DesktopSidebarExpansionBuilder`, `DesktopSidebarExpansionSelector`) now
  also drives Sesori's panel, and `DesktopSidePanelCubit` repeats
  `DesktopSidebarCubit`'s restore, resize and hide-from-drag logic. When the
  1.x sidebar goes (step 31), rename the file and helpers to
  `desktop_expansion*` and drop whichever cubit no longer has a panel.
