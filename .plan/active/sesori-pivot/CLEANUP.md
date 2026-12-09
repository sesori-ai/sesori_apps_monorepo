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
- Adopting pre-pivot tasks (`LegacyTaskAdoptionService`, its `resumePending()` call in `_recoverSesori()`, the
  `reassignDuties` notice, `sesori_duties.needsReassignment`, `ScheduledTaskService.announceTurnedOff`, and
  `WorkTemplate.command`, which only adopted duties carry): setup turns every 1.x task that still has runs left into
  a duty, so this goes once no computer still sets Sesori up with 1.x tasks left. Tasks a v1.16 app creates after setup stay 1.x tasks run by `ScheduledTaskRunService` and are never adopted;
  a v1.16 app can also resume an adopted task, which then runs as a task beside its duty.
- `send_page` and marker pages (`interactionKind: page`) in `agent_pages`:
  non-pivot sessions still ask through them.
- `marksOfSessions`: still marks 1.x scheduled-task sessions.
- The toggle-based grant for non-pivot sessions (the `agent-tools` master
  switch and per-group toggles narrowing `SesoriMcpAccessService.groupsFor`,
  and `mint` adding the groups that are on to every launch): 1.x sessions
  still get their tools from the settings toggles. `SesoriToolGroupIds.toggled`
  (the groups with a switch, unlike `agents`) goes with them.
- Session routes whose last caller in the new app went with step 25 (the
  session list, its archived list, rename, pin and pin order, unarchive,
  delete, mark seen/unread, catalog import and rescan): v1.16 apps still call
  them. Archive stays in use (send-to-session archives its source), and
  new-session launch and its defaults keep a caller in the 1.x scheduled-task
  editor until step 27 removes it.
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
  watch list's unsupported-bridge state, the scheduled-task older-bridge
  results, and `SendToSessionResult`'s older-bridge outcome. Under the gate a
  2.0 screen never meets a pre-2.0 bridge, so only the 1.x screens show them,
  and they go once steps 25–31 remove those screens. The shared
  `bridge_update_sheet.dart` stays: the gate's "Update Sesori on this
  computer" opens it.
- `BridgeSettingsResponse.checkIns` is nullable only because 1.x bridges omit
  it. Once no client reads `/settings` from a pre-2.0 bridge, make it required
  and drop the `checkIns: null` arguments in the client settings tests.
- `HomeComputerButton` and `homeComputerSubtitle`
  (`client/module_app_ui/lib/src/widgets/home_computer_button.dart`) serve
  Sesori's home header and its disconnected state. They read `ProjectListCubit`
  for the computer's status; when step 26 removes projects, move them to
  whatever then reports the computer's status.
- Sesori's home picks its disconnected page in the widget
  (`_ when <ProjectListCubit is disconnected>` in
  `client/app/lib/features/sesori/sesori_home_screen.dart` and
  `client/desktop/lib/features/sesori/desktop_sesori_screen.dart`). When step
  26 takes computer status off `ProjectListCubit`, make it a
  `SesoriHomeState` variant.
- `AgentQuestionPageSource` and `DismissibleQuestionPageSource`
  (`client/module_core/lib/src/services/`) feed an agent's 1.x session page
  (`send_page`) to the shared question page. They go with session pages,
  together with `PendingPageCubit`'s dismiss and `showQuestionPage`. The
  shared `requiresAnswers` gate stays for `InboxQuestionPageSource` and
  `showInboxQuestionPage`.
- `ScheduledTaskFormatter` (`client/module_app_ui/lib/src/features/scheduled_tasks/`)
  serves the 1.x scheduled-task screens, and also the Agents page and
  Calendar (`sesori_agent_parts.dart`), whose duty cadences reuse its
  `draftSchedule`. When step 27 removes the 1.x scheduled-task screens,
  keep the formatter or move it next to `sesori_agent_parts.dart`.
- Desktop step 23 leaves 1.x ways in and out of Sesori's page: the 1.x
  sidebar's "Sesori" row (`desktop-sidebar-sesori`, `onOpenSesori` on
  `DesktopSidebar` and `DesktopCockpitShell`), which goes with the 1.x
  sidebar (step 31). `/sesori/new-profile` is a flat cockpit route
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
- The 1.x session screens' fork entry points: the transcript's "Fork from
  here" (`UserMessageCard`'s menu and agent replies, through
  `SessionDetailMessageList.onForkMessage` and `SessionDetailLoadedView`'s
  `runSessionFork` call), the edit-unavailable dialog's "Fork from here"
  (`showEditUnavailableDialog`), the session menu's "Fork"
  (`SessionListActionDispatcher.forkMenuEntry`/`sessionMenuEntries` and its
  `runSessionFork` call, offered by the 1.x session list, the phone's session
  page header and `DesktopSessionDetailScreen`'s toolbar), and
  `session_fork_flow.dart` itself. Behind them in `client/module_core`:
  `SessionActionsCubit.canFork`/`forkSession`, `SessionActionService`'s fork
  capability refresh and `forkSession`, `SessionDetailCubit.forkSession`,
  `SessionDetailState.supportsFork` (filled from the load snapshot) and its
  `forksMessages` getter, the
  repository/API fork call and `SessionForkResult`. They are 1.x-only: in 2.0
  each agent has one conversation, so nothing in the Sesori screens or the
  Sesori MCP tools forks. Sesori's own chat (`SesoriChatSession` on the phone,
  the D1 Sesori page's `DesktopSessionDetailScreen` with `hasToolbar: false`)
  reuses the 1.x transcript, so it passes `SessionDetailBody.offersFork: false`
  to hide "Fork from here" and the edit dialog's fork button; the session
  menu's Fork stays hidden there because neither shows a header menu. They go,
  with the `offersFork` flag, with the 1.x session screens in steps 25–31. The
  bridge fork route is listed under Bridge.
- Step 25 left session-list plumbing that no screen calls any more, because
  each piece also sits in a shared service and trimming it is larger than the
  removal: `SessionWindowService`'s `renameSession`, `setPinned`, `movePin`,
  their optimistic rename and pin trackers, `AllSessionsMode.archived` and the
  window's list paging and filters; `SessionActionService`'s `deleteSession`
  and `markSessionSeen`; `SessionCleanupService`'s delete; and the
  `SessionRepository`/`SessionApi` rename, pin, pin-order, delete and
  mark-seen calls (`client/module_core/lib/src/`). `CatalogRescanService`'s
  manual scan lost its only button with the sidebar's scan row. Remove them
  with the session window when the remaining session screens go (steps
  28–31).
- `NewSessionView`, `NewSessionCubit`, `ProjectPicker`, `SessionLaunchService`,
  `SessionLaunchCubit` and `SessionLaunchFailureAlerts` (`client/module_app_ui`
  `features/new_session` and `features/project_picker`, `client/module_core`
  `cubits/new_session` and `cubits/session_launch`): step 25 removed New
  session, but the 1.x scheduled-task editor still embeds `NewSessionView`.
  They go once step 27 (PR #3102) removes that editor.
- `AnalyticsScreen.newSession` and the `new_session` screen wire value stay in
  the analytics enum so the warehouse keeps decoding past events; no route
  reports it any more.
- `session_list_headings.dart`, `session_date_label.dart` and the
  `session_list` folder name in `client/module_app_ui` now hold only what the
  session page, send-to-session and the desktop palette share; rename or fold
  them with step 28's send-to-session work.
- `runSessionSendFlow`'s `alongside` (archive folded task runs with the sent
  source) has no caller passing runs since the session list went;
  `SessionListActionDispatcher` passes none. It goes with step 28's
  send-to-session work.
- The desktop command palette's cross-project session search is the only
  desktop way left to reopen an older 1.x session after step 25. It goes, or
  becomes an agent search, with the 1.x sidebar (step 31).
