# Sesori 1.x removal — source ledger

Code and contracts kept only so v1.16 apps and pre-pivot state keep working.
The Sesori pivot (`.plan/completed/sesori-pivot/`) appended what each of its
steps left behind; this plan ([PLAN.md](PLAN.md)) now owns the ledger. Work
that finds another 1.x leftover adds it here.

Each entry: what it is, where it lives, and why it is still needed.

## Bridge

- Project routes and catalog import: v1.16 apps list and open projects through
  them. Keep `CatalogImportService` (with `rescanAll`),
  the session catalog and `SessionRepository.getSessionPage` itself:
  `list_outside_sessions` reads them. Removable with 1.x: the project routes,
  the import routes and the `POST /sessions/page` route.
- Fork, send-to-session, pins, new-session defaults and session search: v1.16
  session list and composer features. (The prompt index, `/session/prompts`
  and `/session/prompts/search`, is not 1.x-only: the user kept the prompts
  sheet in Sesori's chat, so step 29 kept it.) Session search's
  `POST /sessions/page` query lost its last caller in this app in step 29,
  with the session window. Fork lost its last
  caller in this app in step 28 but v1.16 apps still call it: the
  `/session/fork` route, `SessionForkService`, the plugins' fork APIs and
  `SessionBranchingOperation.fork`, and the shared `ForkSessionRequest`,
  `ForkPoint` and the fork-only `SessionBranchErrorCode` values (the enum itself
  also serves edit and resend).
- Send-to-session's summary-and-merge backend, kept for merge_agent/move_agent
  (the planned tools that merge agent A into agent B and move an agent to
  another profile), and for v1.16 apps, which still send. Step 28 removed its
  last caller in this app. Kept: `POST /session/send-to-session`
  (`send_to_session_handler.dart`), `SessionSendService`, the transcript
  Markdown builder and `~/.sesori/transcripts/`, the handoff prompt stamps,
  the projects summary's `sending`, and the shared `SendToSessionRequest`,
  `SendToSessionErrorResponse` and `MessageHandoff`. When the agent tools land,
  reuse this backend instead of the route; delete the route once no supported
  app calls it.
- The `tasks` Sesori tool group and `ScheduledTaskAgentService`: non-pivot
  sessions and v1.16 apps still create and run 1.x scheduled tasks on computers with no profile. It switches
  off for a computer at Sesori setup (Q2 and 72, PLAN.md Later phases) and goes at 1.x end of support (70).
- `ScheduledTaskTimerListener`'s 1.x task pass (`ScheduledTaskRunService.runDue`):
  duties share the timer, so only that pass goes with the scheduled tasks; the
  timer and `ScheduledTaskOccurrenceCalculator` stay for duties.
- The 1.x task runner (`ScheduledTaskRunService`, `ScheduledTaskService`, the `scheduled_tasks` and
  `scheduled_task_runs` tables) and its bridge routes: a computer still on the 1.x app has no profile, and its tasks
  keep running as 1.x tasks until 1.x end of support (70).
- Adopting 1.x tasks (`LegacyTaskAdoptionService`, called by setup, at every start from `_recoverSesori()` and on
  every `ScheduledTaskService.changes` event; the `reassignDuties` notice, `sesori_duties.needsReassignment` and
  `ScheduledTaskService.announceRemoved`): goes with the 1.x runner at 1.x end of support (70), once no 1.x app can
  create tasks. `WorkTemplate.command` and `DutyService`'s command runner stay: `create_duty`'s `command` uses them
  since duties-replace-wakeups step 3. Feature 40 is done by step 27.
- `send_page` and marker pages (`interactionKind: page`) in `agent_pages`:
  non-pivot sessions still ask through them on computers with no profile. The `pages` group switches off for a
  computer at Sesori setup (Q2 and 73, PLAN.md Later phases) and goes at 1.x end of support (70).
- `marksOfSessions`: still marks 1.x scheduled-task sessions.
- The switches for Sesori's tools, dead since 2.0 (the tools are always on, and nothing reads or shows the switches):
  `BridgeSettings.agentTools`, `agentToolGroups` and `BridgeAgentToolGroupSettings`, `ToolGroupSettingsService`,
  `updateAgentTools` and `updateToolGroup`, the `agentTools` and `toolGroup` updates of `PATCH /settings`,
  `BridgeSettingsResponse.agentToolsEnabled` and `toolGroups`, and in the client the agent-tools parts of
  `BridgeSettingsCubit`, its state, service and repository. The app side can go right after 2.0; the wire fields
  stay while v1.16 apps or bridges are supported.
- The grant for non-pivot sessions (`SesoriToolGroupIds.toggled` narrowing `SesoriMcpAccessService.groupsFor`, and
  `mint` adding those groups to every launch): 1.x sessions still get their tools this way. Q2 and 58 (PLAN.md, Later
  phases) switch this off for a computer at Sesori setup; the code goes at 1.x end of support (70).
- Bridge routes that lost their last caller in the new app (step 27): the
  scheduled-task routes `GET /scheduled-tasks` and `POST /scheduled-task/runs`,
  `/scheduled-task/create`, `/scheduled-task/update`, `/scheduled-task/enabled`,
  `/scheduled-task/delete` and `/scheduled-task/run-now`. v1.16 apps still list,
  edit and run 1.x tasks through them. The scheduled-task can't-start push
  (`scheduled_task_run_failed`, with its `taskId`) also has no target in the new
  app, which ignores the id and opens Sesori's home.
- Session routes whose last caller in the new app went with step 25 (the
  session list, its archived list, rename, pin and pin order, archive,
  unarchive, delete, mark seen/unread, catalog import and rescan): v1.16 apps
  still call them. New-session launch and its defaults lost their last caller
  when step 27 removed the 1.x scheduled-task editor. Step 30 removed the
  app's last archive, delete and mark-seen client calls
  (`/session/update/archive`, `/session/delete`, `/session/seen`), which no
  screen had called since step 25.
- `GET /pull-request-watches` without `?profile=` (every watch on the computer,
  with its session's title and project) lost its last caller in the new app
  when step 30 removed the computer-wide Pull requests list; Sesori's PRs tab
  and agent pages read the profile-scoped form. v1.16 apps still list watches
  through it. The per-session stop and auto-merge routes
  (`/session/pull-request-watch/stop` and `/auto-merge`) keep a caller: the PRs
  tab's detail card.
- Gap (accepted 2026-12-09): a PR watched by a session outside a Sesori profile
  (a 1.x session, or anything watched before Sesori was set up) no longer
  shows anywhere in the new app, so it can't be stopped or have auto-merge
  changed from there. A 1.x session's new watch starts with auto-merge on when
  the bridge-wide or repository setting turns it on (off out of the box, on
  where the owner set it) or the agent asks, and nobody can switch it off in
  the app afterward.
  Checked the live store at merge time: no open watch had auto-merge on. The
  cleanup plan should end or migrate outside-profile watches when it removes
  1.x sessions, and v1.16 apps can still manage them meanwhile.
- Project and folder routes whose last caller in the new app went with step 26
  (Add project, rename, hide and the folder browser): `/project/open`,
  `/project/hide`, `/project/name`, `/filesystem/suggestions` and
  `/filesystem/directory`, with the shared `OpenProjectRequest`,
  `RenameProjectRequest`, `ProjectIdRequest`, `FilesystemSuggestionsRequest` and
  `FilesystemCreateDirectoryRequest`. v1.16 apps still add, rename and hide
  projects through them. `/project/current` lost its last caller in this app
  with the dictation key (2026-12-27); v1.16 apps still load it for their
  composer. The app still calls `/projects` through `ProjectApi` (the inventory
  below); the project session list
  (`POST /sessions`) lost its last caller in this app in step 29, with the
  session window.
- The `session.unseen_changed` SSE event (`SesoriSessionUnseenChanged`) lost its
  last reader in the new app when step 31 removed `SessionUnseenTracker`; the
  client still decodes it and ignores it. v1.16 apps still show unread
  sessions from it, so the bridge keeps sending it. Step 31 removed no client
  API call: the inventory still reads `/projects`.
- `SessionMetadataRepository` and `SesoriServerApi.generateSessionMetadata`
  (`POST /sessions/generate-metadata`): only `SessionCreationService` calls
  them, for 1.x New-session and for scheduled-task runs with a text prompt.
  2.0 records the first-session milestone through `FirstSessionTurnListener`
  instead; the auth server keeps the 1.x recording until 1.x bridges are gone.
- Push paths that only serve user-visible sessions (`InteractionPushListener`'s
  immediate question/permission pushes, gated by role for Sesori's sessions):
  1.x sessions the user drives directly still push questions and permissions.
  Completion pushes are gone (notifications-rework step 2). The scheduled-task
  can't-start push (`dispatchScheduledTaskFailure`, now under `aiInteraction`)
  is 1.x-only too.

- Session-open warm-up's wire (audit 57, toggle removed in phase 2): the
  bridge no longer stores or reads the switch and always warms the viewed
  session's harness, but `BridgeSettingsResponse.warmUpPluginsOnSessionOpen`
  (always `true`) and the `warmUpPluginsOnSessionOpen` `BridgeSettingUpdate`
  variant (answered with `true`, nothing stored) stay: v1.16 apps show the
  switch and read a missing value as an outdated bridge. No 2.0 client reads
  or sends either. Both go with phase 3.
- Session worktrees: `WorktreeRepository`'s create methods (`addWorktreeOnBranch`,
  `addWorktreeOnNewBranch`, `resolveBaseBranchAndCommit`), its safety check
  (`checkWorktreeSafety`), `GitCliApi.removeWorktree` and `worktreePathFor` are
  shared with agent worktrees (`AgentWorktreeService`, `.plan/completed/agent-worktrees/`).
  Removing 1.x session worktrees must keep them. `WorktreeRepository.removeWorktree`
  itself (with its repo-wide prune) serves only 1.x sessions.
- Unsigned (v1.16) key exchanges (relay-key-pinning step 4): `LegacyKeyExchangeClaim`
  and `AcceptLegacyKeyExchange` in `foundation/key_exchange.dart`, the legacy branch of
  `Orchestrator._decideKeyExchange`, and `DeviceKeyDirectoryRepository.legacyClientsRefused`.
  v1.16 apps send `key_exchange` without `deviceKey`/`signature`; the bridge serves them an
  unsigned `ready` until the account refuses legacy clients. Once no supported app sends an
  unsigned exchange, reject every exchange without both fields as `invalidSignature`.
- Duty categories (formerly labels): no app shows them since the calendar filters by owner
  agent instead (calendar-agent-filter). Still stored and served: `sesori_duties.category`,
  `SesoriDuty.category`, `DutyService`'s `categoryTooLong` check, the `category` argument of
  `create_duty`/`update_duty`, `list_duties`' category lines and categories list, the playbook's
  "Tag each duty with its category" line, and `SesoriCalendarDuty.category` on `GET /calendar`.
  Remove them together, after checking that every supported app decodes a missing `category` as null.
- The 1.x `wake_ups` group (`WakeUpToolGroup`: `schedule_wakeup`, `list_wakeups`, `cancel_wakeup`),
  `SessionWakeUpService` with its command approval path (`ScheduleCommandWakeUp`, `ConfirmByModeCommand`),
  `SessionWakeUpRepository` and the `session_wake_ups` table, `SessionWakeUpTimerListener`, `Session.wakeUps` and
  the wake-up arming in `SessionViewService`, and `POST /session/wake-up/cancel` (`CancelSessionWakeUpHandler`):
  since duties-replace-wakeups step 4 they serve only sessions outside a Sesori profile, which get the group
  through the settings toggles. They go at 1.x end of support (70).
- Wake-ups now serve only sessions outside a profile (duties-replace-wakeups step 4): Sesori's
  sessions use one-off duties. Removable with the 1.x `wake_ups` group: `WakeUpAdoptionService`
  (startup and takeover adoption of Sesori's sessions' wake-ups), `WakeUpRefusal.sesoriSession`,
  the pivot skip in `SessionWakeUpService.runDue` and its adopt-on-finish (`_finish`), `WakeUpInFlightTracker`'s
  sharing with the adoption, `WakeUpScheduledAsDuty`, `adoptedOutcome` in
  `WakeUpCommandDescriptionBuilder`, and `SesoriAgentDao.moveSession`'s move of
  `session_wake_ups` rows.
- Known 1.x gap, declined on 2026-12-19 (not worth fixing before removal): a command wake-up still waiting for
  Allow is dropped if the bridge restarts, because approvals live only in memory. Duties need no approval, so this
  only affects outside sessions; it goes away with the `wake_ups` group above.
- A 1.x session can still work after setup, for example on a wake-up of its own (outside sessions' wake-ups stay), and
  ask for a permission. Only its notification leads to its page. With that missed or turned off, the session waits
  unseen; turning on Settings' YOLO mode frees it. Settle this when that page or the YOLO setting goes.
- Known 1.x gap, left unfixed: a running 1.x task whose project is gone and which ran a command first is taken over as
  a duty that is switched off (`commandLost` in `LegacyTaskAdoptionService`). The chat line doesn't mention it, and the
  notice's guidance only repeats the duty's summary, without telling Sesori to raise it. Goes away with that adoption.

## Client

- Client `COMPATIBILITY` defaults and fallbacks for bridges older than 2.0:
  the defaults on response models the app decodes (`shared/sesori_shared`
  models whose marker names an older *bridge*) and the marked branches in
  `client/module_core` and `client/module_app_ui` (for example `SessionApi`,
  `SessionRepository`, `PluginRepository` and `SessionDetailLoadService`). The gate in `SesoriProfileService` covers only the
  Sesori screens; the 1.x screens still reach pre-2.0 bridges through these
  paths. Steps 25–31 removed every 1.x screen except the 1.x session page,
  which still opens from its notification (accepted, see below), so they
  become removable once that page goes and every remaining client path to a
  computer passes the 2.0.0 gate.
  Check each marker then rather than removing them wholesale. Defaults that let
  a *newer bridge* read requests from v1.16 apps stay until those apps are
  gone.
- The relay handshake's legacy path (relay-key-pinning step 5b): `RelayClient`
  accepts an unsigned `ready` (v1.16 bridge) for one session, never stored,
  only when the connection is pinned, the app holds no room-key record for the
  bridge and a fresh key-directory lookup lists it keyless with
  `legacyHandshakeAllowed`. A signed `ready` whose key the directory does not
  list yet follows the same rule. Remove `_isLegacyEligible`, the `_SessionOnly`
  branch and the unsigned-`ready` case once v1.16 bridges are gone, and refuse
  both outright. The old single `relay_room_key` secret, deleted once per launch
  by `RoomKeyRecordStorage` and still listed in `CoreSecretKey` for the native
  importer, goes at the same time.
- `HealthResponse.bridgeKind`'s `@Default(BridgeKind.cli)` (bridges before
  v1.9.1): the gate reads health from every bridge, however old, to say how to
  update it, so the default stays while pre-1.9.1 bridges still need that.
- The per-feature older-bridge results and notices, and their l10n strings.
  This list is not exhaustive; search for the bridge-too-old variants when the
  removal plan starts. Known ones: `SideChatMergeSupport.bridgeUpdateRequired`,
  `SideQuestionAvailability.bridgeUpdateRequired`, the file-preview "update the
  bridge" result. (The add-project dialog's update hint went with step 26, and
  the pull-request watch list's unsupported-bridge state with step 30.) Under the gate a
  2.0 screen never meets a pre-2.0 bridge, so only the 1.x screens show them,
  and they go with the last of them, the 1.x session page that still opens from
  its notification (steps 25–31 removed the rest). The shared
  `bridge_update_sheet.dart` stays: the gate's "Update Sesori on this
  computer" opens it.
- `BridgeSettingsResponse.checkIns` is nullable only because 1.x bridges omit
  it. Once no client reads `/settings` from a pre-2.0 bridge, make it required
  and drop the `checkIns: null` arguments in the client settings tests.
- `HomeComputerButton` and `homeComputerSubtitle`
  (`client/module_app_ui/lib/src/widgets/home_computer_button.dart`) serve
  Sesori's home header and its disconnected state. They read `ProjectListCubit`
  for the computer's status. Step 26 removed the project screens but kept
  `ProjectListCubit` and `ProjectInventoryService` for this status. Steps 29–31
  removed every other reader of the inventory (the palette's search, the session
  window, the pull request list and the desktop sidebar). What still reads
  `ProjectListCubit` is the computer status itself: these two, Sesori's home on
  phone and desktop, the onboarding view's analytics, and the desktop shell,
  which hides its recovery card on Sesori's home while the bridge is
  disconnected (`DesktopCockpitShell.showsRecovery`). Step 31's desktop computer
  button on the title line (`DesktopTitleLineControls`) reads `BridgeControlCubit`
  and `ComputerSwitcherCubit`, not the inventory. Move these readers to a lean
  computer-status source (see the inventory entry below) when the inventory goes.
- Sesori's home picks its disconnected page in the widget
  (`_ when <ProjectListCubit is disconnected>` in
  `client/app/lib/features/sesori/sesori_home_screen.dart` and
  `client/desktop/lib/features/sesori/desktop_sesori_screen.dart`). When
  computer status comes off `ProjectListCubit` (deferred past step 26, see
  above), make it a `SesoriHomeState` variant. The onboarding analytics reports
  on `ProjectListCubit` (`reportOnboarding*`) move with it.
- `AgentQuestionPageSource` and `DismissibleQuestionPageSource`
  (`client/module_core/lib/src/services/`) feed an agent's 1.x session page
  (`send_page`) to the shared question page. They go with session pages,
  together with `PendingPageCubit`'s dismiss and `showQuestionPage`. The
  shared `requiresAnswers` gate stays for `InboxQuestionPageSource` and
  `showInboxQuestionPage`.
- `SessionScheduledMark` (with its `fromTask` and `legacyTask` task marks) and `SessionScheduledMarkCalculator`
  (`client/module_core/lib/src/services/`) lost their last reader when step 25 removed the 1.x session list's tiles;
  only their own test still uses them. Remove them.
- The agent page's "Wake-ups" section (`_WakeUpSection` in `sesori_agent_view.dart`) and its plumbing
  (`AgentDetailCubit.cancelWakeUp` and `_wakeUpLoads`, `AgentDetailLoaded.wakeUps`, `SesoriAgentPageFound.wakeUps`
  and `SesoriAgentsService`'s wake-up load and `cancelWakeUp`): since duties-replace-wakeups step 4 a bridge gives
  agents no wake-ups, so the section shows only against older bridges. Remove it once the minimum supported bridge includes
  that step. The session composer's `SessionWakeUpChip` still serves sessions outside a profile and goes with the
  1.x `wake_ups` group (bridge section).
- The duty formatter's l10n keys keep their 1.x names (`scheduledTaskDaily`,
  `scheduledTaskWeekly`, `scheduledTaskInZone`, `scheduledTaskNewerApp` and
  the other `scheduledTask*` keys `DutyScheduleFormatter` and
  `sesori_agent_parts.dart` read). Rename them to `duty*` when convenient.
- `/sesori/new-profile` is a flat desktop cockpit route beside `/sesori`; fold
  it under `/sesori` if the shell's routes are regrouped. (Step 31 removed the
  1.x sidebar's "Sesori" row and the shell's `onOpenSesori`.)
- `DesktopSessionDetailScreen` gained `hasToolbar` and `expectedDetailRoute`
  only so Sesori's chat can reuse it without the 1.x breadcrumb toolbar, and
  `onOpenSesori` (step 31) only so a 1.x session page, reached from its
  notification, leads back to Sesori from its toolbar's breadcrumb now that the
  sidebar is gone. Once the 1.x session pages go, the screen serves only
  Sesori's chat and all three parameters can collapse into it, with the
  desktop router's `sessionDetail` route.
- Step 31 removed the desktop sidebar's persisted layout (`DesktopSidebarLayout`,
  `DesktopInstanceStorage`/`DesktopInstanceRepository`'s read and write). Its
  file, `desktop-instance/sidebar-layout`, stays on disk unread on upgraded
  installs; delete it with the other 1.x storage.
- Step 28 removed the client's fork (the user approved it on 2026-12-09):
  "Fork from here", the session menu's Fork, the edit-unavailable dialog's
  fork button, their cubit, service, repository and API calls, the `session_forked`
  event, `SessionDetailState.supportsFork`/`forksMessages` and
  `SessionDetailBody.offersFork`. What it kept, because v1.16 apps still fork
  through the bridge and their forks still show here: the transcript's
  "Forked from" line (`ForkedFromRow`, `SessionDetailMessageList.forkedFrom`
  and `onOpenForkOrigin`, `openForkOrigin`, the `transcriptForkedFrom*`
  strings), going back to a fork's origin (`onReturnToSession` on the phone
  and desktop session pages, `SessionDetailPresentationScope`, the routers'
  return-to-origin branches), and cutting titles before
  `sessionForkTitleSuffix` (`PregoKeptSuffixText` in `SessionTile`, the
  desktop toolbar and command palette).
  Sesori's chat is never a fork, so these go with the 1.x session screens
  (steps 25–31) once nothing lists forked sessions. The auth server keeps
  accepting `session_forked` from v1.16 apps until they are gone.
- Step 28 also removed the client's send-to-session (the user approved it on
  2026-12-09): the menu's "Merge into…", the merge sheet and session picker,
  the busy-source Stop alert, the sent and refusal alerts, the
  archive-after-merge switch (`ArchiveAfterSendPreferenceStorage`,
  `BoolPreferenceKey.archiveAfterSend`), `SessionSendTracker`, the cubit,
  service, repository and API calls, `SendToSessionResult` and the
  `session_sent_to_session` event. What it kept, because the full agent
  transcript view (deferred) and the bridge's merges still need them: the
  handoff marker and card in transcripts (`transcript_handoffs.dart`,
  `HandoffMarkerRow`, `HandoffCard`, the "Handoff summary" sheet,
  `handoff_session_link.dart`), and the bridge's `sending` data path
  (`SessionSending`, `SessionActivityInfo.sending`, `SseEventTracker`'s
  `ActiveSessionSending` mapping). The session row's "Merging into …" itself
  (`AllSessionsRow.sending`, `sessionListSending`) went with the list in step 25,
  so nothing in this app reads the `sending` data path any more; it is kept only
  in case the deferred transcript view shows a merge in progress, and the bridge
  still sends it for v1.16 apps. The handoff pieces are still read by transcripts.
  All of them go with the 1.x session screens unless the transcript view reuses
  them. (`SessionSearchCubit`'s merge-only `excludedSessionId`, `RunningTarget`
  and plugin listing went with the cubit in step 29.) The saved `send_session_archive_after_v1` preference stays on
  disk unread. The auth server keeps accepting `session_sent_to_session` from
  v1.16 apps until they are gone.
- Step 25 left session-list plumbing that no screen calls any more. Step 29
  removed the session window (`SessionWindowService`, its state, keys and
  quick filters, `AllSessionsMode`, `OptimisticRenameTracker`, the session
  page's rename-title follow-up), together with the client calls only it made:
  `SessionRepository`/`SessionApi`'s session page, rename, pin and pin-order
  calls and `ProjectRepository`/`ProjectApi`'s project session list. What is
  still left: `CatalogRescanService`, whose manual scan (`startAll`) lost its
  only button with the sidebar's scan row, so nothing starts a scan; it is still
  constructed for the inventory, which reloads the project list on its
  `catalogChanged`. Remove it with the inventory. (Step 30 removed
  `SessionActionService`, `SessionCleanupService` with its outcome and refusal
  models, and the `SessionRepository`/`SessionApi` archive, delete and
  mark-seen calls. Step 31 removed `SessionUnseenTracker` with its
  `seedSessions`, see the inventory entry.)
- `SessionLaunchService`, `SessionLaunchCubit` and `SessionLaunchFailureAlerts`
  (`client/module_core` `services/session_launch_service.dart` and
  `cubits/session_launch`, `client/module_app_ui`
  `widgets/session_launch_failure_alerts.dart`, with `NewSessionSelectionTracker`,
  `NewSessionBackendScope` and `NewSessionSubmissionSnapshot`, whose writers
  `recordAgent`, `recordFastMode`, `recordModel`, `recordPlugin`,
  `recordVariant`, `applyBackendScopeTransition`,
  `NewSessionBackendScope.transitionToDiscovered` and
  `NewSessionSubmissionSnapshot.withFollowUps` now have only tests): step 26 removed
  New session's view and cubit, the project picker and their options and
  plugin services, so no caller starts a new launch any more. They still have
  production callers: `SessionScope` provides the cubit and the alerts, and
  `SessionDetailCubit` still reads the service's launch handoff and follow-ups
  for its session page. They go with the 1.x session pages.
  `handOverComposer` on `SessionLaunchService` and `SessionLaunchRepository`
  has no production caller any more, only tests.
- The project inventory (`ProjectInventoryService`, `ProjectListService`,
  `ProjectListCubit`, `ProjectRepository`/`ProjectApi`'s list and get calls,
  `ProjectListState`): step 26 removed every project screen, step 29 the
  session window and desktop search it fed, step 30 the pull request list and
  step 31 the desktop sidebar. It now serves only as the computer status above
  (whether the bridge is reachable, and whether the account has any computer),
  plus the onboarding analytics it reports; nobody reads the projects it
  loads. Step 31 dropped its project ordering (`SessionUnseenTracker` and its
  fake, `SessionListItemState`, `ProjectListService.orderProjects`,
  `mergeTimestampUpdates` and `listedProjects`, the inventory's session-activity
  and timestamp-merge handlers), so the list is sorted only by updated time,
  then name, then ID. Its re-read on activity from an unlisted project
  (`_onProjectTimestampsAdvanced`, fed by `SseEventTracker`'s
  `projectTimestampUpdates`) now only lets the analytics see an empty inventory
  turn non-empty; remove it, and the tracker's project-timestamp streams that
  nothing else reads, with the inventory. Replace
  it with a computer-status service that reads the connection and the account's
  computers, then make Sesori's home disconnected state a `SesoriHomeState`
  variant (entry above). Voice transcription still looks a project up through
  `ProjectRepository` directly. (`projectDisplayName` and its "No project" and
  "Default project" strings went with step 30, their last reader.)
- The persisted `BoolPreferenceKey.dedicatedWorktree`
  (`new_session_dedicated_worktree_v1`) and `PluginPreferenceKey` (New
  session's last harness per computer) lost their readers and writers in step 26
  (`DedicatedWorktreePreferenceStore`, `PluginPreferenceRepository` and
  `PluginPreferenceApi` went). The keys stay because the 1.x storage migration
  (`legacy_native_storage_migration_repository.dart`) still matches old entries
  against them; the values stay on disk unread. Drop the keys and their
  migration branch with the other 1.x storage.
- The `projects_onboarding` images (`client/app/assets/images/`) keep their 1.x
  folder name but were never project-screen assets: the connection graphic
  still shows them. Rename the folder when convenient.
- `AnalyticsScreen.newSession` and the `new_session` screen wire value stay in
  the analytics enum so the warehouse keeps decoding past events; no route
  reports it any more. The same holds for `ProductAnalyticsEvent.sessionPinChanged`
  (`session_pin_changed`), whose only emitter, the session window, went with
  step 29.
- `session_list_headings.dart`, `session_date_label.dart` and the
  `session_list` folder name in `client/module_app_ui` outlive the session
  list: the headings and date labels serve Sesori's agent, inbox, calendar and
  pull-request views. (`SessionListActionDispatcher`
  went with step 27, which took its last entry, Past runs.) Move them to a shared home and rename the
  folder; they are not removed with the 1.x session screens.
- Step 29 removed the desktop command palette's cross-project session search
  (feature 6, approved). Cmd/Ctrl+K still opens the palette, which lists the
  app-wide commands (Settings, Go back) and the other computers; step 31
  removed the 1.x sidebar's Search row and its Toggle sidebar command, and the
  palette's agents, profiles and panel tabs come with feature 48. Nothing
  1.x-only is left in the palette. Since step 30 removed the pull request list
  and its session rows, a 1.x session's page is reached only from its
  notification or a link inside a transcript (handoffs, sub-agents), on
  desktop and phone (accepted 2026-12-09: 1.x sessions go away
  with the pivot); the cleanup plan must not count on any other way back to one.
- Step 30 removed the computer-wide Pull requests list (audit 13: the phone
  home button and sheet, desktop's sidebar row, `/pull-requests` page and
  palette command, `PullRequestWatchListCubit` with its sections and refresh
  queue, and the repository's computer-wide `listWatches`) and the session
  header's pull-request button on phone and desktop (audit 38). Audit 45's
  detail actions moved onto Sesori's PRs tab: a row opens a card with Open on
  GitHub, the Auto-merge switch and Stop watching (`showSesoriPullRequestDetail`,
  `SesoriPullRequestsCubit.setAutoMerge` and `stop`). What it kept: the
  archived session page's read-only handling (`SessionDetailState`'s archived
  flag, the archived notice and read-only side chats), because 1.x session
  pages still open from notifications and v1.16 apps still archive sessions;
  it goes with the 1.x session pages. The card reuses the 1.x
  `pullRequestWatch*` and `sessionPullRequestWatchStopFailed` strings; rename
  them to `sesoriPullRequest*` when convenient.
- `session_message_sent` and `session_created_with_message` stopped being
  activation in step 24b; they and their `harness` parameter go with the 1.x
  session screens. The old Singular claim marker `first_session_run_v1` stays
  in app-support storage on upgraded installs, unread; drop the
  `first_session_run` mapping in reporting once 1.x support ends.
- Found by step 32's regression-doc sweep, not listed above:
  - `PluginRepository.startCatalogImport` and `PluginApi.startCatalogImport`,
    whose only caller is the uncalled `CatalogRescanService.startAll`; the
    service's `_recoverInFlight` still reads `/plugin/import` statuses on every
    connect only to reload an inventory nothing lists. They go with the
    inventory (see the lean computer-status entry).
  - New session's launch hand-off in the session page:
    `LaunchSessionComposerSource` and its branch in
    `SessionDetailComposerControls`, `session_launch_submission_view.dart`, and
    the `newSessionCreationDuplicateWarning`, `newSessionFailedAfterLeaving*`
    and `newSessionLoadingMessage1-3` strings. They go with
    `SessionLaunchService`, whose `launch` has no caller since step 26; with it
    go its `session_created_with_message`/`session_creation_failed` emitters.
  - Unread-session display with no source left: `DesktopSessionSignals.isUnseen`
    (always false) and the 1.x-named `sessionListAwaitingInput`,
    `projectListRunning` and `projectListNewActivity` strings it still uses.
  - The `autoMerged` flag on a pull request watch: still on the wire, read by
    no 2.0 screen since the Pull requests list went (v1.16 apps show it).
- Known 1.x gap, left unfixed: a new session's first message can be lost if the
  bridge stops right as the session is created. The fix was closed unmerged
  (#3585). Its branch `feat/keep-accepted-first-message` stays until 2.0 ships;
  delete it then.

## Approved feature removals (phase 2)

- Audit 30, approval mode for Sesori sessions: done. Sesori's chat shows no
  approval chip (neither the per-session shield menu nor the older bridge's
  read-only YOLO chip) on phone or desktop; `SessionDetailComposerControls`
  skips it under `SesoriChatActions`. The chip itself (`SessionApprovalChip`,
  `YoloChip`, `SessionApprovalCalculator`, `SessionApprovalService`,
  `SessionDetailCubit.setApprovalMode`) and the bridge's
  `/session/approval-override` route stay: the 1.x session page, which still
  opens from a notification, shows and changes the mode, and v1.16 apps call the
  route. They go with that page and with phase 3. The bridge treats Sesori's
  and every agent's sessions as YOLO whatever override is stored
  (`PermissionAutoApprovalService.isAlwaysYolo`) and refuses override changes
  to them with a 409, so a v1.16 app cannot leave one asking.
- Audit 56, the YOLO setting: stays until the change that lands its
  replacement (auto mode for Claude Code and equivalents, auto-approve for the
  other harnesses, refusals routed to the phone), as PLAN.md says. Sesori and
  its agents always run in YOLO whatever the setting says, and its description
  now says it covers only sessions started outside Sesori.
- Audit 57, the warm-harness toggle: done. The app's Bridge settings row, its
  cubit and repository paths and strings, the bridge's stored
  `warmUpPluginsOnSessionOpen` setting, `PluginWarmupSettingsService`,
  `PluginWarmupSettingListener` and the `config warmup` CLI command are gone.
  Warm-up always runs for each session a client views, so Sesori's chat keeps
  the open profile's orchestrator harness warm. Only the wire kept for v1.16
  apps remains (see Bridge).
