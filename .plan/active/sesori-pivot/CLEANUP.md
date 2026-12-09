# Sesori pivot — 1.x cleanup ledger

Code and contracts kept only so v1.16 apps and pre-pivot state keep working.
Every pivot step appends what it leaves behind here. A separate plan removes
these once few v1.16 apps remain; nothing here is removed during phase 1.

Each entry: what it is, where it lives, and why it is still needed.

## Bridge

- Project routes, catalog import and the project glossary: v1.16 apps list and
  open projects through them. Keep `CatalogImportService` (with `rescanAll`),
  the session catalog and `SessionRepository.getSessionPage` itself:
  `list_outside_sessions` reads them. Removable with 1.x: the project routes,
  the import routes, the project glossary and the `POST /sessions/page`
  route.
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
  every `ScheduledTaskService.changes` event; the `reassignDuties` notice, `sesori_duties.needsReassignment`,
  `ScheduledTaskService.announceRemoved`, and `WorkTemplate.command` with `DutyService`'s command runner, which only
  adopted duties use): goes with the 1.x runner at 1.x end of support (70), once no 1.x app can create tasks. Feature 40 is done by step 27.
- `send_page` and marker pages (`interactionKind: page`) in `agent_pages`:
  non-pivot sessions still ask through them on computers with no profile. The `pages` group switches off for a
  computer at Sesori setup (Q2 and 73, PLAN.md Later phases) and goes at 1.x end of support (70).
- `marksOfSessions`: still marks 1.x scheduled-task sessions.
- The toggle-based grant for non-pivot sessions (the `agent-tools` master
  switch and per-group toggles narrowing `SesoriMcpAccessService.groupsFor`,
  and `mint` adding the groups that are on to every launch): 1.x sessions
  still get their tools from the settings toggles. `SesoriToolGroupIds.toggled`
  (the groups with a switch, unlike `agents`) goes with them. Q2 and 58 (PLAN.md, Later phases) switch this off
  for a computer at Sesori setup; the code goes at 1.x end of support (70).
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
  projects through them. The app still calls `/projects` and `/project/current`
  through `ProjectApi` (the inventory below); the project session list
  (`POST /sessions`) lost its last caller in this app in step 29, with the
  session window.
- `SessionMetadataRepository` and `SesoriServerApi.generateSessionMetadata`
  (`POST /sessions/generate-metadata`): only `SessionCreationService` calls
  them, for 1.x New-session and for scheduled-task runs with a text prompt.
  2.0 records the first-session milestone through `FirstSessionTurnListener`
  instead; the auth server keeps the 1.x recording until 1.x bridges are gone.
- Push paths that only serve user-visible sessions (`CompletionPushListener`'s
  per-session completion and immediate question/permission pushes, gated by role
  for Sesori's sessions): 1.x sessions the user drives directly still push.

## Client

- Client `COMPATIBILITY` defaults and fallbacks for bridges older than 2.0:
  the defaults on response models the app decodes (`shared/sesori_shared`
  models whose marker names an older *bridge*) and the marked branches in
  `client/module_core` and `client/module_app_ui` (for example `SessionApi`,
  `SessionRepository`, `PluginRepository` and `SessionDetailLoadService`). The gate in `SesoriProfileService` covers only the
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
  bridge" result. (The add-project dialog's update hint went with step 26, and
  the pull-request watch list's unsupported-bridge state with step 30.) Under the gate a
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
  for the computer's status. Step 26 removed the project screens but kept
  `ProjectListCubit` and `ProjectInventoryService` for this status, because the
  session page, the desktop palette's search and the pull request list still
  read the inventory. Step 29 removed the palette's search and the session
  window (the session page's only tie to the inventory), and step 30 the pull
  request list, but the desktop sidebar footer's recovery card
  (`DesktopSidebar` watches `ProjectListCubit`, step 31) still reads it, so the
  move still waits. Once it goes, move them to whatever then reports the
  computer's status.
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
- The duty formatter's l10n keys keep their 1.x names (`scheduledTaskDaily`,
  `scheduledTaskWeekly`, `scheduledTaskInZone`, `scheduledTaskNewerApp` and
  the other `scheduledTask*` keys `DutyScheduleFormatter` and
  `sesori_agent_parts.dart` read). Rename them to `duty*` when convenient.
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
  `handoff_session_link.dart`), and the session row's "Merging into …" state
  from the bridge's `sending` (`SessionSending`, `SseEventTracker`'s
  `ActiveSessionSending` mapping, `AllSessionsRow.sending`, `sessionListSending`).
  Those go with the 1.x session screens unless the transcript view reuses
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
  still left, because each piece sits in a shared service: `CatalogRescanService`'s
  manual scan, which lost its only button with the sidebar's scan row, and
  `SessionUnseenTracker.seedSessions`, whose only production caller was the
  window (the inventory still reads the tracker). Remove them when the
  remaining session screens go (step 31). (Step 30 removed `SessionActionService`,
  `SessionCleanupService` with its outcome and refusal models, and the
  `SessionRepository`/`SessionApi` archive, delete and mark-seen calls.)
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
- The project inventory (`ProjectInventoryService`, `ProjectListService`,
  `ProjectListCubit`, `ProjectRepository`/`ProjectApi`'s list and get calls,
  `ProjectListState`): step 26 removed every project screen, and step 29 the
  session window and desktop search it fed, and step 30 the pull request list,
  but the inventory still feeds the desktop sidebar (step 31) and the computer
  status above, and voice transcription still looks a project up through
  `ProjectRepository` directly. Remove them when those go. (`projectDisplayName`
  and its "No project" and "Default project" strings went with step 30, their
  last reader.)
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
  (feature 6, approved). Cmd/Ctrl+K and the 1.x sidebar's Search row still open
  the palette, which lists the app-wide commands and the other computers; the
  Search row goes with the 1.x sidebar (step 31), and the palette's agents,
  profiles and panel tabs come with feature 48. Nothing 1.x-only is left in the
  palette. Since step 30 removed the pull request list and its session rows, a
  1.x session's page is reached only from its notification, on desktop and
  phone (accepted 2026-12-09: 1.x sessions go away with the pivot); step 31
  and the cleanup plan must not count on any other way back to one.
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
