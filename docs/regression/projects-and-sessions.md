# Projects And Sessions

## Capability

Each bridge keeps a durable catalog of the computer's projects and sessions in its database. Harness imports fill it
with sessions started anywhere (a terminal, an IDE, a v1.16 app), and sessions Sesori starts are committed to it
directly. In 2.0 the app does not browse the catalog. Sesori lists the sessions started outside Sesori with
`list_outside_sessions` and can hand one to an agent. The app reads the project list only as the computer's status. A
1.x session's page opens from its notification or from a link inside another session page. The bridge keeps the 1.x
project, folder, session-list and import routes so v1.16 apps keep working (compatibility).

## Required Behavior

### Catalog reads

- Catalog reads return only durable fields from the bridge database. They never start a backend, wait on an import
  in progress, or inspect the filesystem or Git, and they always return the last committed snapshot. The one
  exception is `GET /projects`' `directoryMissing`, described under the kept routes.
- Backends that own projects supply them; the bridge derives projects for backends without a project concept. Both
  list as ordinary projects. A backend-native project id does not depend on its directory, so a moved folder keeps its
  identity, sessions and overrides. For a bridge-derived project, the normalized session directory becomes the identity
  when no existing binding applies, so a moved folder is discovered as a new project and the old one is left as it
  was. An unknown catalog id is never read as a path.
- Lists hold root sessions only. Children come from `POST /session/children` and from full enumeration. Only the
  native session parent sets the hierarchy: a fork never becomes a child of its source, and lists it as an ordinary
  root titled `<origin title> (fork)` (see [session edit and fork](session-edit-and-fork.md)).
- A session's `session.updated` reports the newest instant the bridge knows: backend activity, bridge-owned metadata
  changes, live turn completion, or the live user-message marker when that is newer. A settled turn, including one
  ended by Stop, is persisted and published before idle, so a long session shows when it stopped. A refresh or an
  older backend timestamp never moves that time backward. An idle status snapshot alone is not a completed turn, and
  recording completion changes neither unseen state nor the user-message marker. A generated title arrives later
  through `session.updated` without changing unseen state or the worktree directory.
- Roots order by updated time (or a newer user-side activity marker), newest first, then by session id descending.
  Status never moves a root. Running means main-agent work, a retry or a running sub-agent; a background command
  alone does not count.
- Statuses report idle, busy or retry per session, plus unavailable plugins. A payload without plugin attribution
  means the historical OpenCode identity, never "the first enabled plugin".

### Catalog import

- Imports run per plugin and are atomic, non-destructive, cancellable and attribute their progress. They start on
  each plugin's automatic startup hydration, from `rescanAll` (Sesori's `rescan: true`) and from `POST /plugin/import`
  (v1.16 apps). An automatic hydration whose marker is already current runs no import and emits no progress. A
  rescan bypasses that marker but not project hiding. While a walk asks the backend once per parent session, it sends
  at most one enumerating event per 250 ms, only when its counts changed.
- An import writes only the project and session rows that are new or changed; a row that differs only by its import
  stamp is skipped, but still binds its children and reports its backend activity. A re-import of an unchanged
  catalog writes nothing. A completed import reports the rows it wrote and, separately, how many were new; a changed
  title counts as written but not new. The delta is an optional group, so a producer that omits it (bridges up to
  v1.10.1) is distinguishable from one that reports nothing changed. A failed or cancelled import leaves the committed
  catalog as it was.
- A scan keeps the stored visibility of existing projects. Projects it inserts at or below the host's temporary
  directory (as spelled or resolved), `/tmp` or `/private/tmp`, or whose first directory below the resolved home
  starts with `.`, start hidden; a dot directory nested under a visible home entry does not count. Hidden projects
  still import and count. A scan never reveals a project it hid. Opening the folder reveals it, and later scans keep
  that: `POST /project/open` from a v1.16 app, or Sesori's `create_agent` with that folder. A project first seen
  outside a scan (OpenCode's project list, or an OpenCode session already running at startup) is added visible.
  Upgrading to schema v20 showed, once, every hidden project except temporary and home dot-directory folders; v21 kept
  every project, session, parent link, dedicated worktree and stored branch.
- On macOS and Linux, opening a folder stores it with symbolic links resolved, the spelling harnesses report as their
  working directory (`/tmp` is `/private/tmp` on macOS); a path that is itself a link opens as its target. A path whose
  links cannot be resolved is stored as given. Opening reuses a row an earlier import stored under a link spelling and
  gives it the resolved path; a row under the resolved spelling wins when both exist. Windows stores paths as given
  and refuses a path that is itself a link.
- Harnesses that report a folder through its links (OMP over ACP) import under the resolved spelling, each distinct
  folder resolved once per import. A folder deleted since resolves through its nearest surviving parent. Sessions keep
  the working directory their harness reported.
- On macOS without Full Disk Access, nothing the bridge does on its own reads in `~/Desktop`, `~/Documents`,
  `~/Downloads`, `~/Library` or on `/Volumes`, `/Network` or `/net`, where even resolving a link raises a privacy
  prompt. That holds for a path that only reaches one of them through a link. An import keeps a session or stored
  project there as reported and the merge leaves its row as stored. OpenCode's listing lookups ask about such a folder as
  reported, while a session the user creates still opens at the real path. Pi's scan skips any settings file, session
  folder or parent session there, wherever the project lives. A home folder reached through a link is gated where it
  really is too. The first import after access is granted rechecks only those stored rows and merges them as any other
  folder.
- Until a plugin records its hydration marker at the current projection version, each import first merges projects
  that older imports stored once per spelling, in its own transaction. Sessions move to the row under the resolved
  spelling (or the lowest id among link spellings), which takes the resolved path, keeps its id, name and base branch
  (taking them from a merged row when it has none), stays visible if any merged row was, and takes each plugin's most
  recent cached session options it lacks. Only the project moves; each session keeps its folder, worktree, branch and
  parent. Rows whose links no longer resolve or cannot be read, and every row on Windows, stay as stored. The merge's
  writes count as written rows.

### Plugin imports

- OpenCode, dormant: a direct, read-only, metadata-only SQLite snapshot (OpenCode v1.18.19's `project`,
  `project_directory` and `session` shapes; additive columns allowed) in a short-lived worker isolate. It starts no
  OpenCode runtime, server, CLI or REST call, reads every root and descendant without the REST API's 100-row ceiling,
  never reads messages, prompts or credentials, and never migrates or checkpoints. Missing, incompatible or
  unidentifiable data, or a database OpenCode 2.x migrated (`session_v2` exists), falls back to the live import before
  publishing anything. `OPENCODE_DB` and `OPENCODE_DISABLE_CHANNEL_DB` are honored; a custom binary does not guess the
  default file, and attach mode keeps the server path.
- OpenCode, running: one bulk listing of every project and session, children and archived ones included. v2 follows
  every cursor page; v1 asks for every session at once and groups them like the snapshot. It walks per project and
  parent only when that listing fails (logged) or a v1 server reports more sessions than one request holds.
- Claude Code: a root is titled by its newest `/rename`, else the CLI's newest `ai-title`, else the first prompt the
  user typed, on one line and cut to 100 characters with "…"; title records count from the first 64 lines and the
  last 64 KiB. Slash commands, generated turns, compaction summaries, peer messages and task outcomes never title it.
  A transcript under `<root>/subagents/` is a child (`agent-<agentId>`, titled by its meta description); an orphan
  child and the old flat `agent-<slug>-<hex>.jsonl` layout are not sessions. Children are read-only, and deleting a
  root removes its `subagents/` directory.
- Codex: a live `subAgentActivity started` or a completed `spawnAgent` resolves the child through metadata-only
  `thread/read` and announces it under its parent with the parent's project directory. Rollouts with
  `thread_source == subagent` are children; rollouts with `attached_thread: true` (such as Codex terminal side chats)
  appear in no listing. Activity is the newest of rollout modification time, index activity and creation time, so a
  terminal turn advances an imported session on the next scan while keeping its title and creation time.
- Claude Code, Pi and Codex cache each file's scan metadata by path, size and modification time for the plugin's
  lifetime, so a rescan reads only new or changed files, off the event loop. Resolving a session by id answers from
  the last scan and rescans only on a miss.
- Pi: persisted JSONL sessions from its environment, configured storage, default per-project storage and
  bridge-known directories; headers and explicit `session_info` names only, with resolvable parent lineage, never
  transcript text as a title.
- DeepSeek: only adapter-owned headers under the isolated plugin state, projects from normalized `cwd`, never the
  normal `DSH_HOME/sessions`. Antigravity: standard ACP `session/list` from the isolated profile, with the hidden
  catalog-discovery session excluded; Sesori never reads Google's profile files; bridge tombstones keep deleted rows
  out. Conversations made with the earlier `1.5.2` pin are not migrated.
- GitHub Copilot: standard ACP `session/list` pages up to the bounded limit, attributed to `copilot`; a first-page
  failure or a cancel leaves the catalog intact, a later-page failure is logged and commits the pages gathered.
- Muse Code: the same shared ACP `session/list` import, attributed to `muse`, with bridge-derived projects. Muse's
  catalog probe sessions are unprompted, and a later process does not list them. Its `muse serve` adapter titles each
  session with Muse's generated name. Not verified with a signed-in account.
- Grok: ACP `session/list` roots, enriched from `~/.grok/sessions/<encoded cwd>/<session id>/` summary and update
  records, with persisted and live sub-agents as children. A root outside the launch directory resolves after a
  restart even when `session/list` omits `cwd`, and a bare fallback never overwrites existing attribution. It never
  reads credentials or configuration and never resumes a session to catalog it.
- ACP enumeration: OMP, DeepSeek, Hermes, Muse, Cursor, Copilot and Antigravity enumerate with one unfiltered
  `session/list`, following `nextCursor`, because their `session/list {cwd}` scans cannot add a session it lacks
  (Hermes filters `cwd` inside the same capped 1,000-row window; Copilot pages 50 rows per cursor with no overall cap;
  Antigravity ignores `cwd` and returns everything in one reply). Grok (caps rows across all directories before any
  per-directory cap) also scans each bridge-known directory with `session/list {cwd}`, and so does any harness whose
  unfiltered form is refused or stops before its last page, or that lists a session without a `cwd`.

### "No project"

- A bridge normally has one "No project" project of kind `scratch`; its id and path are the scratch root
  `~/.sesori/scratch`. Every other project is kind `folder`; the kind follows the project id, not its path. Startup
  creates the root and a visible "No project" row before the first hydration and keeps an existing row's name and
  visibility. If the root cannot be created, startup logs it and continues without the row. Hiding it is refused with
  409. An app that predates `kind` reads it as a folder.
- A project-less session runs in its own new folder `~/.sesori/scratch/<YYYY-MM-DD>-<random>`, which never becomes a
  project. Sesori's orchestrator session is one, and so is an agent `create_agent` starts without a folder; an agent
  started with a folder opens it as a catalog project without the Git prompt.
- A backend-native per-folder project inside the root is not published. Its sessions, bridge-derived sessions inside
  the root and an unbound running root found at startup bind to "No project" without inserting a project. Without the
  row they stay out of the catalog while the rest imports. Imports and connect-time activity pass the stored scratch
  folders to plugins that list sessions only by directory.

### Sessions started outside Sesori

- Sesori's `list_outside_sessions` lists the newest active root sessions that are no profile's orchestrator or agent
  (terminal, IDE and 1.x app sessions alike; the catalog has no origin column), read through the same
  `getSessionPage` the 1.x list used. `rescan: true` runs `rescanAll` first and waits up to 30 s; a session started
  since the last import is missing without it. `create_agent_from_session` makes that session a new agent's one
  conversation in place, keeping its transcript, harness, folder and model. The full contract, refusals and release
  of the harness process are in [Sesori MCP for agents](sesori-mcp.md); the agent's pages are in
  [Sesori agents and calendar](sesori-agents-and-calendar.md).

### Routes kept for v1.16 apps

These routes lost their last caller in the 2.0 app (steps 25, 26, 29 and 30) and stay for v1.16 apps. Their contracts
must hold until 1.x support ends.

- `GET /projects` lists visible projects with `kind`, `sessionCount` (top-level non-archived sessions) and
  `directoryMissing` (an asynchronous probe; a probe that fails or takes over 2 s reads as present and is logged).
  The 2.0 app still calls it for the inventory below.
- `POST /project/current` answers one project. It carries no dictation key since v2.0.0; v1.16 apps then dictate without one.
- `POST /project/open`, `/project/create`, `/project/hide` (409 for "No project"), `/project/name`, and
  `/filesystem/suggestions` and `/filesystem/directory` (with drive and volume listing) serve 1.x Add project, rename,
  hide and the folder browser.
- `POST /sessions` lists one project's roots. `POST /sessions/page` serves one page of roots across visible projects,
  "No project" included: mode (active or archived), optional project, optional query (never blank; every word in the
  title or the project's own name, ASCII case only, "No project" on title only), chip filter (all, running, unread),
  an opaque cursor and a limit of 0 to 1000 (0 answers only the counts), newest first by the order above (archived:
  most recently archived first). It answers the next cursor and the All, Running and Unread counts without the chip.
  A bad limit, blank query or invalid cursor is 400; an unknown or hidden project lists nothing, so a 404 means a
  bridge without the route. With `pinnedFirst`, active pages list pinned sessions first in pin order.
- `PATCH /session/title`, `/session/pinned` and `/session/pin-position`, `/session/seen`, `/session/update/archive`,
  `/session/delete` and the `session.unseen_changed` event serve the 1.x list's rename, pins, unread, archive and
  delete. Pins live only in the bridge (`pinOrder`), survive imports except one that stores the session under a
  parent, and never change the updated time. See [session archiving and deletion](session-archiving-and-deletion.md).
- `/plugin/import` (start, statuses and cancel) serves the 1.x pull-to-refresh. The 2.0 app never starts an import;
  it still reads the statuses on connect to adopt an import already running, so that import's completion reloads the
  inventory below.

### App: the project inventory as computer status

- The signed-in `SessionScope` owns one `ProjectInventoryService` and its `ProjectListCubit` (on the phone the
  router's signed-in shell, on desktop the cockpit); no route creates its own. Nothing shows the projects it loads.
  Its states are loading, loaded, failed, and bridge disconnected (with whether the account has any registered
  computer).
- Readers: Sesori's home on phone and desktop shows the connect-a-computer onboarding while it is bridge disconnected,
  and a pull there reconnects ([Sesori home and first run](sesori-home-and-first-run.md)); the phone's computer button
  turns its dot red; the desktop cockpit hides its bridge recovery card on Sesori's home while disconnected, since the
  home explains it ([desktop cockpit shell](desktop-cockpit-shell.md)); the onboarding analytics report through it
  ([analytics](analytics.md)).
- The first load waits up to 15 s for the connection to come up. With the bridge disconnected or offline and nothing
  loaded it turns bridge disconnected; a non-empty list stays loaded while the bridge is offline or the connection
  is lost.
- It reloads on reconnect, on stale data, and after a committed catalog import that wrote at least one row (a legacy
  zero-count completion is ignored). A read started before the commit cannot overwrite a later snapshot, another
  completion during a read gets one trailing read, and a failed snapshot leaves the change pending for the next
  reload. A `project.updated` for a project the list does not hold reads the list again. A computer switch returns it
  to loading and loads the new computer's list as a first load does ([multi-computer](multi-computer.md)).
- A failed load reloads on its own after 2, 10 and 30 seconds while the bridge stays connected, then stays failed. A
  connection change cancels the pending retry and reloads by itself, starting the waits over. Retry on Sesori's
  home's load-failed state also reloads a failed list at once.

### Reaching a session page

- The app has no session list, search, project picker or New session. Sesori's chat is a session page inside
  Sesori's home. Other session pages open from a link in a session page (a sub-agent tile, a handoff link, a fork's
  origin) or from a session's notification ([notifications](notifications.md)).
- Phone: a session page is a top-level `/sessions/:projectId/:sessionId` page over Sesori's home. A notification
  replaces the stack with Sesori's home and that page, and changes nothing when that editable session is already on
  top (unless the computer just switched). Back pops to the page below, or goes to `/sesori` when there is none.
  Android back first closes the topmost sheet over the page, one at a time.
- Desktop: the same route opens in the cockpit's main pane. A top-level session's toolbar breadcrumb reads "Sesori"
  and goes to Sesori's chat (`/sesori`), however the session was reached; a failed load shows it too. A sub-agent's
  reads "Main session" and pops to its parent when the parent is the page below, otherwise opens it. A loading page
  shows no breadcrumb until it knows whether it has a parent. Sesori's own chat has no toolbar.
- A 1.x session's page keeps its read-only archived handling, because a notification can still open an archived
  session.

## Regression Levels

| Level | Boundary | Plugins | Platforms | Added coverage |
|---|---|---|---|---|
| L1 Smoke | Headless bridge | Representative | Release-target bridge host | `GET /projects` and one project's `POST /sessions` return committed data with plugin attribution, and "No project" is listed with kind `scratch`. |
| L2 Routine | Automated | Representative, plus each plugin's catalog suite | None | Bridge: `catalog_read_handlers_test`, `project_repository_test` (symbolic links, the spelling merge, hidden scan defaults, reveal on open, migrations v20 and v21), `scratch_repository_test` and the "No project" binding cases, `catalog_import_service_test` (marker, rescan, written versus new), `catalog_import_repository_test` (a session in Documents, or behind a link into it, imported as reported with nothing there touched, across the merge pass, resolved with access, and merged on the first rescan after access), `home_folder_access_repository_test` (`mayRead`), OpenCode's `v2_path_access_test` (listing guarded, creation resolved), Pi's listing without access (primed folders, linked settings, a session folder or parent session in Documents), `get_session_page_handler_test` and `session_page_query_test` (order, keyset paging, query, Running, counts, 400 cases), `set_session_pinned_handler_test`, `move_session_pin_handler_test`, the OpenCode, Pi, Claude Code, Codex, DeepSeek, Antigravity, Copilot and Grok catalog tests, and `sesori_agent_service_test` for `list_outside_sessions` and `create_agent_from_session`. Client: `project_list_cubit_test` (headless inventory, catalog-change reloads, the 2, 10 and 30 s retries and their cancel on a connection change), `catalog_rescan_service_test`, `notification_session_route_test`, `shell_system_back_test`, `return_to_session_route_test`, `desktop_router_test` (the "Sesori" breadcrumb and "Main session") and `desktop_session_detail_screen_test`. |
| L3 Release | Live plugin; client end to end | Every supporting production plugin | Headless iOS simulator; macOS for the desktop breadcrumb | Each plugin's startup hydration imports a session started in its own terminal, with the right project and children, and an unchanged rescan writes nothing. Sesori's `list_outside_sessions` lists it (after `rescan: true` when it is newer than the last import) and leaves out Sesori's own sessions. Sesori's orchestrator and an agent without a folder run in "No project" and no scratch folder lists as a project, also after a bridge restart. On the simulator: a 1.x session's notification opens its page over Sesori's home, Back lands on Sesori's chat, and a sub-agent tile opens the child and Back returns. With the bridge stopped, Sesori's home shows the onboarding and the computer dot turns red; restarting it reloads. On macOS: the "Sesori" breadcrumb from a notification-opened page lands on Sesori's chat, and "Main session" returns to the parent. |
| L4 Extended | Relay integration; headless bridge | Every supporting production plugin | Release-target bridge host | Bridge and plugin restarts keep identity and overrides; a moved backend-native project keeps them while a moved bridge-derived one is new; a cancelled or first-page-failed import leaves the catalog; reads during an import stay consistent; an unavailable plugin is reported while others list. A v1.16 app against this bridge still lists, searches, pins, renames, archives and adds projects through the kept routes. Make the project list fail on the simulator and watch it reload on its own while connected. |
| L5 Full | Client end to end | Every supporting production plugin | Headless iOS simulator | With the 10,000-session Claude fixture (`bridge/app/tool/benchmarks/`): a second unchanged rescan writes no rows, `list_outside_sessions` answers promptly with filters, and the app's start-up and reconnect stay smooth. |

## Exploration Guidance

Vary the owning plugin, manual open (through `create_agent` with a folder) against import discovery, Git and non-Git
folders, folders reached through links, and whether a folder moved between runs. Start sessions in a terminal while
the bridge runs, then ask Sesori for them with and without a rescan, filtered by harness and by folder (a project
folder and a worktree folder). Compare a home dot directory, its descendants, the temporary directory and similarly
prefixed ordinary paths. Open 1.x session pages from notifications while Sesori's chat, an agent page or Settings is
on top, then go back, on phone and desktop. Stop and start the bridge, and switch computers, with Sesori's home open.
Delete disposable sessions and projects and restore hidden-state changes afterwards.

## Failure Signals

- A catalog read starts a backend, hangs on an import, returns a partial list, or an older read overwrites a
  post-commit snapshot.
- A moved backend-native project appears new or empty; a moved bridge-derived project mutates the old identity.
- A folder opened through a link lists a second project after an import, or two spellings of one folder still list
  as two projects after the merge; the merge loses a session, detaches a child, hides a visible project, or runs
  again once a marker is recorded.
- A scan exposes a new home dot-directory or temporary project, hides a folder the user opened, or counts hidden
  projects' sessions as new again on an unchanged rescan.
- Sessions lose attribution, land under the wrong project, or a child lists as a root; a Codex attached thread lists
  at all; a terminal turn does not advance an imported session's time; a rescan re-reads unchanged files.
- An import reads prompt, transcript, credential or private-store content it must not, or a failed or cancelled
  import changes the committed catalog.
- A scratch folder appears as a project, a scratch session lists outside "No project", "No project" is missing or
  renamed back after startup, or hiding it succeeds.
- `list_outside_sessions` lists a Sesori orchestrator or agent session, or misses a terminal session after
  `rescan: true`.
- Stop or completion shows an old prompt's time, a later update moves the time backward, or completion changes
  unseen state.
- The app shows no onboarding while the bridge is disconnected, a failed project list never reloads while connected,
  retries keep going after the third, or two inventories exist at once.
- A notification opens a session page with nothing beneath it, Back from a session page leaves the app instead of
  landing on Sesori's chat, or the desktop breadcrumb is missing or goes elsewhere.
- A v1.16 app can no longer list, page, pin, rename, archive or add projects against a current bridge.

## Known Limitations

- A 1.x session with no notification and no link from another page cannot be opened in the app; Sesori can list it
  and hand it to an agent instead.
- Sessions started since the last import reach `list_outside_sessions` only with `rescan: true`, which waits at most
  30 s; a longer import keeps running and is named in the result.
- A bridge-derived backend only rediscovers sessions in directories the bridge already knows.
- A Windows process keeps its working directory as spelled, so a folder reached through a junction or a mapped or
  `subst` drive and its target stay separate projects.
- Antigravity, Copilot and Grok discovery is limited to what their public ACP catalog reports. A Copilot failure after the first page completes the import with the pages gathered.
- User-side activity is an ordering heuristic, and markers use each backend's clock, so skew can misorder sessions
  across backends.
- The project inventory loads a list nothing shows, only to serve as the computer's status; CLEANUP.md logs replacing
  it with a lean computer-status service.
- Untested: a failed or cancelled in-flight Hermes import; only completed and unchanged re-imports were verified.

## Sources

- Bridge catalog: `bridge/app/lib/src/repositories/project_repository.dart`,
  `bridge/app/lib/src/repositories/session_repository.dart`,
  `bridge/app/lib/src/repositories/catalog_import_repository.dart`,
  `bridge/app/lib/src/repositories/scratch_repository.dart`,
  `bridge/app/lib/src/repositories/project_catalog_identity_calculator.dart`,
  `bridge/app/lib/src/services/catalog_import_service.dart`,
  `bridge/app/lib/src/services/project_activity_service.dart`,
  `bridge/app/lib/src/api/database/daos/session_dao.dart`
- Kept routes: `bridge/app/lib/src/routing/` (`get_projects_handler.dart`, `get_current_project_handler.dart`,
  `open_project_handler.dart`, `create_project_handler.dart`, `hide_project_handler.dart`,
  `rename_project_handler.dart`, `filesystem_suggestions_handler.dart`, `get_sessions_handler.dart`,
  `get_session_page_handler.dart`, `get_child_sessions_handler.dart`, `rename_session_handler.dart`,
  `set_session_pinned_handler.dart`, `move_session_pin_handler.dart`, `mark_session_seen_handler.dart`,
  `update_session_archive_status_handler.dart`, `delete_session_handler.dart`, `start_catalog_import_handler.dart`,
  `get_catalog_import_statuses_handler.dart`, `cancel_catalog_import_handler.dart`)
- Outside sessions: `bridge/app/lib/src/services/outside_session_service.dart`,
  `bridge/app/lib/src/services/sesori_agent_service.dart`,
  `bridge/app/lib/src/routing/sesori_mcp/groups/agents/agent_tool.dart`
- Plugin catalogs: `bridge/sesori_plugin_opencode/lib/src/api/open_code_catalog_database_api.dart`,
  `bridge/sesori_plugin_opencode/lib/src/v2/repositories/opencode_v2_repository.dart`,
  `bridge/sesori_plugin_claude/lib/src/repositories/claude_transcript_catalog_repository.dart`,
  `bridge/sesori_plugin_codex/lib/src/repositories/codex_catalog_repository.dart`,
  `bridge/sesori_plugin_pi/lib/src/repositories/pi_session_catalog_repository.dart`,
  `bridge/sesori_plugin_deepseek/lib/src/repositories/`, `bridge/sesori_plugin_acp/lib/src/acp_plugin.dart`,
  `bridge/sesori_plugin_copilot/`, `bridge/sesori_plugin_grok/`, `bridge/sesori_plugin_muse/`
- Shared: `shared/sesori_shared/lib/src/models/sesori/project.dart`,
  `shared/sesori_shared/lib/src/models/sesori/project_kind.dart`,
  `shared/sesori_shared/lib/src/models/sesori/session_page.dart`
- Client inventory: `client/module_core/lib/src/services/project_inventory_service.dart`,
  `client/module_core/lib/src/services/project_list_service.dart`,
  `client/module_core/lib/src/services/catalog_rescan_service.dart`,
  `client/module_core/lib/src/cubits/project_inventory/project_list_cubit.dart`,
  `client/module_core/lib/src/api/project_api.dart`, `client/module_app_ui/lib/src/widgets/session_scope.dart`,
  `client/module_app_ui/lib/src/widgets/home_computer_button.dart`,
  `client/app/lib/features/sesori/sesori_home_screen.dart`,
  `client/desktop/lib/features/sesori/desktop_sesori_screen.dart`,
  `client/desktop/lib/core/widgets/desktop_cockpit_shell.dart`
- Client routing: `client/module_core/lib/src/routing/app_routes.dart`,
  `client/module_core/lib/src/routing/notification_session_route.dart`,
  `client/app/lib/core/routing/app_router.dart`, `client/app/lib/features/session_detail/session_detail_screen.dart`,
  `client/desktop/lib/core/routing/desktop_router.dart`,
  `client/desktop/lib/features/sessions/desktop_session_detail_screen.dart`
- Tests: `bridge/app/test/bridge/routing/catalog_read_handlers_test.dart`,
  `bridge/app/test/bridge/repositories/project_repository_test.dart`,
  `bridge/app/test/repositories/scratch_repository_test.dart`,
  `bridge/app/test/services/catalog_import_service_test.dart`,
  `bridge/app/test/bridge/routing/get_session_page_handler_test.dart`,
  `bridge/app/test/bridge/persistence/session_page_query_test.dart`,
  `bridge/app/test/bridge/routing/set_session_pinned_handler_test.dart`,
  `bridge/app/test/bridge/routing/move_session_pin_handler_test.dart`,
  `bridge/app/test/bridge/services/sesori_agent_service_test.dart`,
  `bridge/sesori_plugin_pi/test/pi_session_catalog_repository_test.dart`,
  `client/module_core/test/cubits/project_list/project_list_cubit_test.dart`,
  `client/module_core/test/services/catalog_rescan_service_test.dart`,
  `client/module_core/test/routing/notification_session_route_test.dart`,
  `client/app/test/core/routing/shell_system_back_test.dart`,
  `client/app/test/core/routing/return_to_session_route_test.dart`,
  `client/desktop/test/core/routing/desktop_router_test.dart`,
  `client/desktop/test/features/sessions/desktop_session_detail_screen_test.dart`
- Plans: `.plan/completed/sesori-pivot/TRACKER.md` (rows 25, 26, 29, 30 and 31; Notes, "V1 audit real call 1"),
  `.plan/active/sesori-1x-removal/CLEANUP.md`
