# Projects And Sessions

## Capability

Browsing the durable project catalog and its sessions on mobile and desktop:
opening, renaming, and hiding projects, importing a plugin's existing sessions,
and listing root and child sessions with titles, activity, statuses, and unseen
state.

## Required Behavior

- Catalog list summaries contain only durable fields from the bridge database:
  no backend start, no blocking on an in-progress import, no filesystem or Git
  inspection, always the last committed snapshot. A selected project receives
  real capability checks, bounded across concurrent requests. A failed check
  blocks creation with an explicit retry instead of being treated as
  unsupported, and dedicated-worktree support is revalidated when a dedicated
  session is created.
- Backends that own projects supply the list; the bridge derives it for backends
  without a project concept. Both appear as ordinary projects.
- A backend-native project identifier is stable and independent of its directory,
  so a moved folder keeps identity, sessions, and overrides. For bridge-derived
  project ownership, a normalized session directory becomes the identity when no
  existing binding applies; discovery after a move therefore creates a new project
  rather than mutating the old one. An unknown catalog identifier is never
  interpreted as a path.
- Opening or creating a project on macOS or Linux stores its folder with
  symbolic links resolved, the spelling harnesses report for their working
  directory there, so a folder opened through a link (`/tmp` is `/private/tmp`
  on macOS) stays one project with the sessions a later import or active-session
  hydration reports. This includes a path that is itself a link to a folder: it
  opens as the folder it resolves to, the same project as opening that folder
  directly. A path whose links cannot be resolved is stored as given and the
  open still succeeds. Windows stores the path as given and still refuses a
  path that is itself a link as not a directory. On macOS and Linux, opening
  reuses a row an earlier import stored under a spelling through a link: one under the
  spelling given, or one with the same folder name whose links resolve to the
  opened folder, and stores the resolved folder on it. A row under the resolved
  spelling wins when both exist, and the other row is left unchanged.
- Some harnesses (OMP over ACP) report a working directory as spelled, through
  its links. A catalog import on macOS or Linux resolves each distinct project
  folder a harness reports once per import and publishes under the resolved
  spelling, so `/tmp/x/demo-app` joins the project stored as
  `/private/tmp/x/demo-app`. Once the one-time merge below has recorded its
  marker, a row stored under the reported spelling still matches; with rows
  under both spellings, new sessions join the resolved one and neither row
  changes. Until then, that merge first folds such rows into one under the
  resolved spelling. A folder deleted
  since, common in old history, resolves through its nearest surviving parent
  (`/tmp/x/gone` imports as `/private/tmp/x/gone`); a folder that cannot be
  resolved for another reason imports under the spelling reported, and
  scratch folders are matched as spelled. Sessions keep
  the working directory their harness reported.
- Imports before link resolution could store one folder as two or more
  projects, one per spelling. Each import first merges those, in its own
  transaction, until a plugin records a hydration marker at the current
  projection version, which every plugin's next start does once. A row stored through a link moves its sessions to the row stored under
  the resolved spelling, or, with only link spellings stored, to the lowest id
  among them, and is removed. A surviving or lone link-spelled row takes the
  resolved spelling as its path, keeping its id, so later imports that report
  the folder join it; its cached session options captured under the old
  spelling follow the new path. Only the project moves: each session keeps its
  folder, worktree, branch, parent and other state. The surviving row keeps its
  own name and base branch, takes them from a merged row when it has none, is
  visible when any of the rows was, and spans their activity. For each plugin
  whose cached session options (agents, models, commands) it lacks, it takes the
  most recently captured one among the merged rows. Within the same import,
  sessions reported through a removed spelling or the folder itself join the
  surviving row. Folders resolve as
  imports resolve them, so a deleted folder merges through its surviving
  parents. A row whose links no longer resolve, one whose links cannot be read,
  and every row on Windows stay as stored. The merge's
  writes count as written rows, so the app reloads its lists. A failed or
  cancelled import leaves the split as it was, and a split that appears after
  the marker is not merged.
- Opening validates the path and surfaces the git-initialization choice. The
  add-project folder browser is titled "Add project" and keeps a tappable
  breadcrumb above the folder rows: the host root first, the folders inside the
  host user's home directory under one Home segment, and the browsed folder
  last in bold. Every tappable segment, even a short one such as "/", has a
  tap target of at least 44×44 on touch and 32×32 under a pointer without
  changing how it looks. An up-arrow button labelled "Parent folder" leads the
  breadcrumb, stays put while the path scrolls, and opens the parent folder
  (from Home, its real parent); at the host root or a drive root it is shown
  disabled. On touch it draws at 40 px but keeps a 44×44 tap area that
  screen readers hear as one "Parent folder" button; under a pointer it is
  36 px.
  A row of small buttons above the breadcrumb jumps to Home and
  Root on every host; on a Windows host it lists Home and each mounted drive
  (`C:\`, `D:\`) instead of Root, so another drive is one tap away. On a macOS
  host it adds a button per writable, Finder-visible volume in `/Volumes`
  (installer disk images and Recovery are left out), and on a Linux host one
  per writable mount in `/media`, `/run/media`, or `/mnt` that is not nested
  in another mount there (mounted ISOs and
  WSL's own `/mnt/wsl*` mounts are left out; a WSL host's `/mnt/c` is kept),
  each labelled with its folder name. The button for the place being browsed
  is disabled. A drive that does not answer the bridge's probe within two
  seconds is left out, an unreadable mount table lists no drives, and a bridge
  that predates drive listing shows Home and Root. It remains available while a navigated directory loads or
  reports an access failure. A row too long for the dialog scrolls sideways,
  and a macOS trackpad overscroll of it stretches steadily even as a button
  slides under the resting cursor. A folder without subfolders reads "No folders
  here", with a line saying files are not listed, and the add button names the
  browsed folder ("Add my-app"). Hiding delists
  without destroying sessions or history. Every catalog scan preserves the stored
  visibility of existing projects. Newly discovered ordinary projects appear
  immediately; projects at or below the host's system temporary directory
  (as spelled or with its links resolved), `/tmp`, or `/private/tmp`, or
  whose first directory entry below the resolved
  user home starts with `.`, start hidden.
  Both `~/.tool` and its descendants qualify; a dot directory nested below a
  visible home entry does not. Automatic hydration and the import every manual
  refresh starts share these defaults. They still import and count
  every project and session, including hidden temporary projects; rescanning an
  unchanged catalog reports nothing new. A scan never reveals a project it
  hid; deliberately selecting a folder through Add/Open Project reveals it, and
  later scans preserve that choice.
  These scan defaults cover only projects a scan inserts. A project first seen
  outside a scan, through OpenCode's project list or an OpenCode session already
  running at startup, is added visible whatever its folder, and later scans
  preserve that. Upgrading to schema v20 shows, once, every hidden project
  except temporary and home dot-directory folders (#1834); a project the user
  had removed reappears and can be removed again. Upgrading to schema v21 keeps
  every project, session, parent link, dedicated worktree and stored branch
  name. Catalog scans are per plugin,
  atomic, non-destructive, cancellable, and attribute progress. While a walk asks the backend once per parent
  session, it sends at most one enumerating event per 250 ms, and only when its counts changed; the snapshots
  at the start, after the project list and after the walk are not throttled. Backend activity an
  import observes is checked against stored history with one read, so sessions without history cost nothing.
- A bridge normally has one "No project" project of kind `scratch`; its id and path are the scratch root
  `~/.sesori/scratch`, and every other project is kind `folder`. The kind follows the project id, not its path.
  Startup creates the root and a visible "No project" row before the first catalog hydration, and keeps an existing
  row's name and visibility. When the root cannot be created, startup logs it and continues without the row. Hiding
  "No project" is refused with 409 and changes nothing. An app that predates `kind` lists it as an ordinary project.
- A scratch session's folder `~/.sesori/scratch/<YYYY-MM-DD>-<random>` never becomes a project. A backend-native
  per-folder project inside the root is not published; its sessions, a bridge-derived session inside the root, and
  an unbound running root found by active-session hydration bind to "No project" without inserting a project.
  Without the "No project" row these sessions stay out of the catalog while the rest imports. Bridge-derived imports
  and connect-time activity pass the stored scratch session folders to the plugin with its other known directories,
  so a plugin that lists sessions only by directory still finds them. Bridge-derived connect-time activity credits
  them to "No project"; native connect-time activity skips a scratch folder's project and never inserts or reports
  it.
- An import writes only the project and session rows that are new or changed;
  a row whose merge differs from the stored row only by its import stamp is
  skipped, keeps its older stamp, and still binds its children and reports its
  backend activity. A re-import of an unchanged catalog writes nothing.
- A completed import reports both the rows it wrote and, separately, how many
  of those were new. The two are not interchangeable: a changed title counts as
  written but not new. Bridges up to v1.10.1 report the totals published
  instead of the rows written. The delta is one optional group, so a
  producer that does not report it is distinguishable from one reporting that
  nothing changed; a consumer that cannot tell them apart would announce
  "nothing new" after an import that added everything. A headless completion
  line therefore states the delta, or `Nothing new.`, or the totals alone when
  the producer omits the delta. An automatic hydration request whose completion
  marker is already current runs no import and emits no progress or completion
  line.
- A user rescans the catalog by refreshing. Every manual refresh also imports
  from every routable harness: a pull on the phone home, full screen or in the
  wide sidebar, however far it travels, and the desktop
  sidebar's Refresh all start the
  same all-harness import beside their reload, once the pull is let go, reported
  by the same scan card. Routable is not the same as enabled: a blocked or failed
  harness is refused by the bridge and is left out. Automatic reloads
  (reconnect, staleness, committed catalog changes) never import.
- A refresh reloads the lists at once, and at most once more when its scan
  closes, only if one of the scan's harnesses wrote rows. An older bridge
  reports totals, so it takes that second reload whenever a total is above
  zero, but still only once per scan. A completion that wrote rows from
  outside the scan, such as startup hydration or a harness that is not a
  member, reloads at once, even while the scan is live. The project and
  session lists decode off the UI thread.
- A dormant OpenCode import first attempts a direct metadata-only SQLite snapshot. A
  successful snapshot must not resolve or start an OpenCode runtime, server, health
  probe, CLI session listing, or REST API. It reads projects, project-directory
  aliases, every root, and every descendant without the REST API's 100-row ceiling,
  and does not read messages, parts, prompts, transcript content, or credentials.
  The consumed schema is OpenCode v1.18.19's `project`, `project_directory`, and
  `session` table shapes: additive columns are allowed, while incompatible required
  columns, types, or values trigger the live-import fallback.
  Complete discovery includes real global roots stored in ancestor directories and
  retains non-global roots under their validated `project_id` when no recorded
  directory alias matches; unlike the old project-list API, it does not exclude
  global roots from their best matching project family.
  The complete read-only transaction runs in a short-lived worker isolate so the
  bridge isolate remains responsive to cancellation and bounded force-stop while
  native SQLite finishes. The connection uses the live database and WAL normally
  (never immutable mode or checkpointing), and performs no migration or mutation. Missing,
  unreadable, malformed, incompatible, or unidentifiable data fails closed to the
  existing live server import before any partial catalog publication. A database
  that OpenCode 2.x has migrated (it has a `session_v2` table) is not read
  directly: its v1 tables are stale copies, so importing them would surface
  outdated sessions. It falls back to the live server import. Explicit
  `OPENCODE_DB` paths and `OPENCODE_DISABLE_CHANNEL_DB` are honored. Ordinary
  non-overridden OpenCode installs use the public-channel `opencode.db`; an explicit
  custom binary does not guess that default or a channel-specific filename. OpenCode
  attach/no-auto-start mode always retains its existing server path.
- A running OpenCode imports from one bulk listing of every project and session,
  children and archived sessions included, never one backend call per project,
  parent or session. OpenCode v2 follows every cursor page of its global session
  list. OpenCode v1 requests every session at once from its experimental global
  list and groups them exactly like the dormant SQLite snapshot (without
  project-directory aliases, which its API does not list). The import walks
  projects and each parent's children only when that listing fails (logged) or
  a v1 server reports more sessions than one request holds; the v1 cursor is not
  followed because it skips sessions that share an update millisecond. Bridge
  project identity stays the canonical project directory;
  a session's actual worktree location is not replaced by that directory. Only
  the native session parent establishes hierarchy: fork provenance must never
  turn a standalone fork into a child of its source.
- One scan is one card floating over the list, however many harnesses take part. The
  service chooses the first unfinished harness in the operation's fixed
  membership order, including members with no progress event yet, and keeps
  later harness progress in stored state without letting it steal focus. Focus
  advances only when the selected harness completes, fails, is cancelled, or
  is removed by an unavailable/not-found start outcome. The card names that
  harness while preparing, distinguishes confirmed harness startup from
  catalog reading, reports found-session counts during enumeration, and says
  when results are being saved. Every live phase also reports finished
  harnesses out of the current membership; completed, failed, and cancelled
  members count as finished, while unavailable/not-found members removed from
  membership do not. Startup
  wording is driven only by a fresh management snapshot for the same bridge;
  unknown or older metadata does not infer it. After the same harness remains
  confirmed as starting for three seconds, the card explains that scanning is
  waiting for startup and that the user can keep browsing. This one-shot
  presentation timer resets on any phase or harness change and never polls or
  changes bridge work. The card has no controls. Every live
  phase shares the same Deep Scan loading-card treatment. The card floats over
  the bottom of the list instead of taking a place in it — on the phone home
  just above the floating New session button, in the wide sidebar and the
  desktop sidebar at the list's bottom edge — so its arrival, its result and
  its exit never move the search field, the chips or any row: a tap aimed at a
  chip while a scan finishes still lands on the chip. It never covers the
  chips, the margin around it passes taps through to the list, and a card
  that is leaving takes no taps at all. Every list that hosts it always
  reserves the card's room after its last row, scan or not, so the last row
  scrolls fully clear of the card. A list opened mid-scan shows it over
  the loading skeleton from the first frame. The phone's disconnected pages
  show no card, even while a pull to reconnect is still loading the list. The
  card rises in with a short fade, and the entrance animation plays once when a
  pull first reveals the card; later updates do not replay it, and the scan
  indicator keeps animating until a terminal outcome replaces it. Android
  Remove Animations and iOS Reduce Motion both hold the intentional first
  frame without the entrance bounce. Finished outcomes use the shared PREGO
  result-card geometry, expanding rather than clipping at accessibility text
  sizes: a success, warning, or error glow rises from the lower edge until the
  result clears.
  Loading and every result state use a vertically centered 20px leading mark
  with identical edge inset and icon-to-text gap. Titles do not shift
  horizontally between states; at standard text size, icon and title
  positions stay fixed vertically too. Enlarged text may grow the card without
  changing those horizontal insets.
- A finished scan says what it found, sessions first, and clears itself about
  four seconds later, as does one that some or all harnesses failed (the alert
  below keeps a failure readable). The card then fades and sinks away where it
  floats, keeping its size, and nothing under it moves. A refresh made without a
  live bridge connection, with no routable harness on a connected bridge, or on
  a bridge that cannot import (no import route at all, or no harness list to fan
  out over) shows no card, so the refresh is an ordinary reload there; a harness
  list that could not be read is logged locally. Losing or regaining the
  connection clears any card, as does the connected bridge turning out to be a
  different machine — none of those cards describes a run this bridge is still
  party to.
- An import that some or all harnesses failed also raises one error alert on
  every surface, naming them: "Couldn't import from Codex", or "Couldn't import
  from 2 harnesses: Codex, Claude Code". The bridge's message for each failed
  harness is logged locally.
- What a scan reports is what was new, not what was published. When any harness
  in the run omits its delta the whole card falls back to naming published
  totals instead, because a delta missing one harness's contribution would
  understate the result while still reading as authoritative. A clause counting
  nothing is dropped rather than joined.
- A scan that the client did not start, or did not see the whole of, settles
  without claiming a summary. Reconnecting seeds only from imports still in
  flight: the bridge retains terminal statuses indefinitely, so reading them
  back would announce a stale success on every connect.
- Every observed `CatalogImportCompleted` that publishes at least one project
  or session invalidates mounted project and session lists only after the
  bridge's atomic catalog transaction completed. An automatic hydration request
  already satisfied by its marker publishes no progress and never interrupts an
  ordinary list read. Current clients still ignore the synthetic zero-count
  completion published by older bridges. A pre-commit list response cannot
  overwrite a later snapshot; another completion while it
  is loading produces one trailing read. If the snapshot fails, the committed
  change remains pending for the next ordinary, reconnect, or staleness refresh
  rather than being discarded. A failed forced snapshot replaces a full-screen
  load it superseded instead of leaving a spinner, and a superseded pull waits
  for the winning snapshot's result. A stale
  superseded read cannot rearm a failed change. A run that another client
  cancels settles its row quietly, without a failure.
- Project inventory reads, mutations, live projection and catalog/reconnect behavior run in a scoped
  `ProjectInventoryService`, without a mounted Cubit. Its thin adapter preserves immediate optimistic state and
  completed-read visibility. The signed-in `SessionScope` owns one factory instance of each inventory: on mobile the
  router's signed-in shell around every signed-in route, on desktop the cockpit; no route creates its own. The same
  scope owns the active all-projects list (its sessions window), the archive Undo window and launch failures, so all
  three survive navigation and end with sign-out. The Archived route owns its own archived window and disposes it
  on leaving.
  Replacing a consumer replays retained data, while exiting the owning scope disposes the inventory and
  fences late state application/unseen seeding. Onboarding and loaded-inventory analytics retain their existing policy.
  Explicit refresh follows the latest owning read after each result, even when an awaited successor applied before
  another read started. `SessionListRefreshService` reloads the project inventory and then the list's sessions
  window for the phone home's pull, the desktop sidebar's Refresh and Archived's pull, without presentation
  dependencies, and reports a failure of either despite retained rows.
- A project opened, created or unhidden on another surface, or directly through the bridge API, appears on every
  connected surface without a refresh, with its sessions and the switcher's counts. The bridge's `project.updated`
  for a project the list does not hold makes the inventory read the list again, and the session list then reloads
  with the new project's sessions. Activity in a project that stays hidden repeats that read whenever its
  time advances and changes nothing; an update for another project does not repeat it. A project hidden on another
  surface still leaves this one only on its next refresh, because the bridge sends no event for a hide.
- Project and session inventory presentation is shared by the mobile and
  desktop shells, while each shell owns its routes and recovery policy. Mobile
  keeps CLI bridge installation, command sharing, and relay reconnect guidance.
  Desktop never offers CLI installation from these surfaces: while it views
  this computer, both an account with no registered bridge and a
  registered-but-disconnected bridge offer the same supervised **Start the
  bridge** action, which persists desired On, starts or retries the local
  helper, and establishes an authenticated desktop relay connection; another
  computer that is offline shows the offline body described below, without
  Start. Desktop session rows open the typed session-detail route,
  preserve nullable titles, and let child-session links push another typed
  detail route. Desktop session detail exposes the shared effective text-first
  composer with declared image attachments while omitting unavailable voice.
  Root, non-archived sessions expose the typed shared diff route, while the
  session list opens a typed new-session route with shared plugin/model/command
  and dedicated-workspace options. The desktop shell supplies its native image
  picker and text-first composer policy without constructing voice capture. Its
  persistent sidebar lists every project's active sessions, filterable to one
  project, and keeps This computer and Settings reachable; its Archived row under Search opens
  Archived. One main pane hosts home, Archived, new session, detail, or diffs at every desktop
  width. Archived rows open read-only. Mobile retains its adaptive session sidebar.
  Desktop contextual shortcuts and local controls follow the
  [cockpit contract](desktop-cockpit-shell.md).
- The phone opens signed in on the home (`/sessions`): one list of every listed project's active sessions in the
  shared session-row timeline below, with search and the All, Running and Unread chips. Each row names its
  project; a "No project" session's row names none and leaves no separator behind. The large title reads "All projects"
  with a chevron, and a tap opens the project picker in filter mode: the folder projects, with "All projects" pinned
  below them, beside "No project" when the bridge has it. Picking a project, or "No project", narrows the list to it:
  the title takes its name ("No project" for "No project"), rows stop naming the project, and an empty result names
  the project. "All projects" restores the whole list; while it is already shown, the button carries the check and
  only closes. This is the filter Archived shares; it resets on restart, on a computer switch, on sign-out, so signing
  in again opens on "All projects" like a launch, and when its project leaves the list. The bar holds the computer
  button and Settings, with the pull-request button left of them while PRs are watched
  ([pull request monitor](pull-request-monitor.md)), and a round glass + for New session floats at the bottom
  right, above the home indicator, holding still while the list scrolls under it. New session grows out of the + as a
  circle over the still home and shrinks back into it on Back ([navigation transitions](navigation-transitions.md)).
  It opens in the filtered project, else "No project", else the project of the newest session, else asks for a project,
  its picker rising once the circle has settled
  ([session creation](session-creation-and-options.md)). Settings' Bridge section lists Archived after Projects
  (dimmed and disabled offline); it pushes like the other Settings pages and opens under the current filter. A pull
  refreshes every project and imports, as above. Until the project list loads the home shows a skeleton, a failed
  project list shows its error with Retry, a computer with no projects at all, "No project" included, shows the
  add-project call to action, and the disconnected pages below replace the list. Sessions that fail to load with
  none on screen show one "Couldn’t load sessions" row with Retry in place of the empty state; a failed reload with
  rows already on screen keeps them, and the next reload or reconnect loads them again. A load asked for while the
  connection is still coming up (signing in, launching, reconnecting) waits under the skeleton, or the narrowed
  rows, with no Retry row, and is sent once the connection comes up, is lost or finds the bridge offline, or after
  15 s. The Retry row shows as soon as the load fails: one failing while
  the skeleton shows opens over it, easing the skeleton down, one failing once the list shows opens over the rows,
  easing them down, and one arriving with the first rows only fades in with them. Once the sessions no longer fail,
  as once Retry succeeds, the row fades and folds away where it stands, easing what is below up. Every session list
  loads the same way: the phone home, the wide
  phone sidebar, the desktop sidebar and Archived. The search field shows from a load's first frame, in its final
  place and usable: a query typed while loading filters the rows as they arrive and keeps the field. Until the
  counts arrive, a pill skeleton stands for each status chip of the active list at its size and place, and the list
  skeleton is date groups (a start-aligned heading bar over 3, then 2, then 4 row bars, each row a logo dot and a
  title bar over a details bar, sized and placed like real headings and rows) repeated to the bottom of the screen
  and cut off there, so the skeleton itself never adds anything to scroll; all of them fade in on one frame. The
  first rows or the empty state fade in where the skeleton stood, each chip over its pill and each start-aligned
  date heading over its bar, as the skeletons fade out over them from wherever their own fade-in had reached (a load
  that ends before they show just fades them in). The header, search field and Retry row never move as a load
  hands off, with one exception: a load that ends with no sessions and no query folds the search field and chips
  away as the empty state fades in. A list shown with no query whose last session or launch leaves, as when it is
  archived, deleted or restored, folds them away, and the empty state fades in under them once they have gone, while
  a filter chip that leaves no rows keeps them. When a session or launch returns, as on an archive's Undo or a first
  session, the empty state fades out where it stands, then they open again, easing what is below down; it fades out
  the same way before the Retry row opens. With nothing loading or failed, a query that
  matches nothing fades in "No matches", and on an unsearched list with sessions a Running or Unread chip that leaves
  no rows fades in "No sessions match this filter", once the rows have left; the note fades out where it stands
  before rows return, the empty state and a note each wait for the other to fade out, a note whose text changes, as
  when a query is cleared, cross-fades where it stands, and neither moves the field or chips. Neither the empty state nor a note moves while it shows,
  and a load that starts as one fades out fades it out with the rest of the list. Reduced motion swaps them at once,
  and a later refresh, search or filter never repeats a fade on what is already shown: chips showing their counts
  while the load runs, as when Running or Unread leaves no rows while the sessions still load, stay as they are
  through its hand-off, and chips whose counts arrive while it runs fade in over their pills, once the list it
  replaced has faded out. Tapped while the sessions load, or as the chips fade in over their pills, such a chip shows as selected
  at once, and the chips hold still, going on fading in over their pills if they still were, as the rows it leaves
  fade into the skeleton. A load that replaces what the list shows, as a computer switch's, never blanks it: the
  rows, Retry row or empty state on screen fade out where they stand as the skeleton fades in over them
  ([multi-computer](multi-computer.md)).
- Every session list across projects (the phone home, the wide phone sidebar, the desktop sidebar and Archived)
  reads root sessions of visible projects from the bridge's `POST /sessions/page`, 200 at a time, newest first by
  the displayed updated time (Archived: most recently archived first), ties broken by session id descending. While
  older sessions follow, a loader row ends the list: the AI sparkle, heard as "Loading more sessions". A row built
  within about 30 rows of the end asks for the next page, which lands above the loader without moving anything above
  it; a page that fails turns the sparkle into Retry in the same room, and Retry asks again. A page, or a search,
  asked for while the connection is coming back keeps its sparkle or searching state and is sent once the
  connection comes up; if it is lost, finds the bridge offline or is still coming back after 15 s, the page shows
  Retry and the search fails, as while the bridge is away. While the bridge is
  away the loader shows Retry at once instead of asking, and a page on its way when it leaves turns into Retry at
  once; the reconnect then asks for that page once, with no tap. A refresh, a committed
  import or stale data reloads the whole loaded range and swaps it in at once, so a reader far down keeps their
  place; a computer switch starts again from the first page, and a change to the visible project set reloads.
  Live session events add, move or remove a loaded row, and a session sorting below the last loaded row waits for
  its page.
- On a bridge without `/sessions/page` (v1.10.1 and older answer 404), the app lists every visible project's root
  sessions through the per-project `/sessions` route for that connection and answers search, chips and counts
  locally with the same rules; no loader row shows. A project whose read fails is logged and left out, and the
  "Couldn’t load sessions" row with Retry shows beside the rows that did load; Retry reads every project again. A
  reconnect checks for the route again.
- From 700 pt the home is a fixed-width sidebar beside a content pane, and below 700 pt each page is its own page
  over the home. The sidebar is a floating panel (rounded, with a hairline edge and a shadow, and no
  divider) kept clear of the notch, the status bar and the home indicator by the same margin it keeps from the pane.
  The sidebar leads with New session, then search, then the project switcher heading the list, and
  its footer holds the computer switcher, Settings and collapse. With no session open the pane is a new
  session in the list's default project ([session creation](session-creation-and-options.md)), which holds once
  chosen so another session turning newest never moves the draft; a session started from it leaves a fresh draft
  in the default again. Without a filter, "No project" lands on a bridge that has it; otherwise the default lands
  only once the unsearched list on All has answered, so a guess never takes the draft; until then the pane waits
  blank.
  With no
  default it asks for a project with nothing selected, and its picker opens on a tap rather than by itself.
  Another filter moves the draft to the filter's default, and New session in the sidebar returns the pane to it. The
  open page (a session, new session or File Changes) fills the pane and the list marks the open session; archiving or
  deleting it empties the pane.
  Collapse hides the sidebar completely until the pane's restore button brings it back; the collapse lasts until
  the app restarts and survives rotation. In iPhone landscape the pane keeps its page clear of the side insets: the
  far side's always, and the notch side's once collapsing brings the pane there, the page gliding with the pane
  and stopping at the inset, so neither the transcript nor the composer runs under the Dynamic Island.
- However a phone session is reached, from the home or a notification, Android back (edge gesture or
  button) first closes the topmost sheet over it, one sheet at a time, and only then leaves the session. The same
  holds for sheets over harness settings and archived sessions.
- On the phone, only the top-level home and Settings pages show a large 36 bold title. The home's title stands
  alone, with no computer line under it; the computer is a round glass button in the bar, before Settings. A
  small dot in its corner reports the same state the wide sidebar footer's row
  does (green online, grey connecting, red offline), crossfading as it changes; switching computers turns it
  grey at once, so the previous computer's connection never shows green for an offline one. Its label names the computer
  and that state ("Computer: Studio Mac, online"), shown as a tooltip under a pointer. Until a computer is named
  (while the name loads, during onboarding, or when the lookup finds none) the button holds its place with no
  dot and takes no taps, so the bar never shifts.
  Every other page, File Changes included, shows an 18 bold bar title, with a 12 tertiary subtitle when the
  page has one. A two-line bar title caps its text scale so it stays inside the bar; a title on its own scales
  fully.
- The phone home's computer button opens an anchored computer menu below it, also with a single computer (the
  title is the project filter). The menu lists the account's computers, each with its platform icon, name, and
  "Online", "Offline · last seen …" or "Offline" after a green or red dot ([multi-computer](multi-computer.md)),
  and checks the current one (before any target is known, the
  first one, which the relay serves). From the button, which does not name it, the current computer leads the
  menu and the rest follow most recently seen first; from a row that names it, every computer keeps that order.
  Picking the current computer only closes the menu. Picking
  another closes it, returns to the home with the filter back on "All projects", shows the loading skeleton,
  and loads that computer's projects as a first load does, with no rows from the previous computer.
  Each switch reports
  `computer_switched` with its `source` (`menu` here) and whether the target was online. A computer's online
  status in the menu, the offline card and Settings follows the relay's presence notices live, and that same
  status is what `computer_switched` reports. The capability as a whole is in [multi-computer](multi-computer.md).
- With the picked computer offline, the phone home heads its body "<name> is offline" ("Bridge offline" while the
  name is unknown) over when it was last seen. Below that, an "Other computers" card lists up to two of the
  account's other online computers, most recently seen first, as one-tap switches; with more online, a
  "+ n others" row opens the computer menu; with other computers but none online, it says "No other computers
  online". An account with only the offline computer shows no card. The card grows into place when the list
  arrives instead of pushing the start command down in one frame. A switch from the card or its menu lands on the
  new computer's home as a menu switch does and reports `computer_switched` with source
  `offline_screen`. The desktop home shows the same heading, last-seen line and card when it views another
  computer (see `desktop-cockpit-shell.md`). "Need help?" sits at the bottom of a short page and right after the
  last control of a taller one, scrolling with it, so it never covers a control.
- File Changes with more than one file opens with a list of every file: its A, D or M status, name, folder and
  nonzero +/− counts. A tap scrolls that file's diff to the top, reopening it if it was collapsed, however far
  down the file is. A single-file change shows no list.
- A session page has no subtitle; the composer's model pill already names the model.
- Blue means selected, on or actionable (toggles, picker checks, the selected sidebar row, links, focus rings).
  Primary buttons are the inverse pill on both apps. The
  "Jump to latest" pill is neutral. Text fields show no required-field asterisk,
  and their placeholders are tertiary.
- The phone's open root session page offers the row's actions from a menu in its glass bar: Changes with its
  line counts, then Rename, Mark as unread, Merge into…, Fork, Archive and Delete, from the shared
  dispatcher. Mark as unread always sends unread, whatever local state says.
  Archive, Delete and Mark as unread return to the session list. A sub-agent's page offers no row actions,
  and the read-only archived view offers neither those nor Changes, but keeps Fork.
- Every live root session offers "Merge into…" after Mark as read or unread and before Archive,
  in the phone's row menu and session page menu and in the desktop sidebar's row menu and session page menu,
  all from the shared dispatcher. Archived and sub-agent sessions don't offer it. See
  [Session sending](session-sending.md).
- Beside the centred title, the phone's session bar carries only Back, Prompts and that menu, so the
  title keeps the rest of the row at 320 px and under large text scaling. It shows no Changes button and no
  busy spinner; the transcript, the composer and the sub-agents bar report the session's progress. The
  archived page is the same bar, its menu holding only entries that leave the session unchanged, such as
  Fork: Back returns to the archived list, whose own Back leaves the flow, so the page carries no close control.
- Project and session row actions remain swipeable without competing visually
  with system back navigation. On iOS, drags beginning in the row's leading 10%
  are reserved for back; on Android gesture navigation, both 10% edges are
  reserved. Android button navigation and other platforms retain the full row
  as a swipe target.
- Pull-to-refresh provides visible drag and in-flight feedback on the home, full
  screen and in the wide sidebar, and in Archived. The refresh itself is
  dispatched when the pull is let go, not when it crosses the trigger, so the
  scan row a refresh reveals arrives after the finger lifts. On every
  platform, releasing an ordinary pull while its refresh is pending keeps the
  pane content displaced and its Cupertino indicator visible, and reports the
  outcome when it settles.
- At the end of the home or Archived, the final session row rests above the
  bottom safe area instead of under the home indicator. On the phone home it
  also scrolls clear of the floating New session button; Archived has no
  floating button. The empty and add-project states keep their layout.
- A session created in a dedicated worktree receives a system prompt identifying
  that worktree and its base branch, and saying the worktree is on a detached HEAD at the base branch's latest commit.
  It asks the agent to create a branch for the task, named by the repository's own instructions. The prompt requires
  all work to remain in that worktree, while permitting branch switches and new branches within it.
- When dedicated-worktree creation falls back, the session runs in the fallback
  directory and persists as in-place with the resolved HEAD base commit, not as
  a dedicated session without a worktree.
- Session listings are project-scoped and pageable and carry plugin attribution,
  times, worktree and branch facts, prompt defaults, and unseen state that
  advances on activity and clears on view or mark-as-read.
- `POST /sessions/page` serves one page of root sessions across the visible
  projects, "No project" included: a mode (active or archived), an optional
  project, an optional query (never blank), a chip filter (all, running or
  unread), an opaque cursor, and a limit from 0 to 1000, where 0 answers only
  the counts. It answers the sessions in the list order above, the next cursor
  (none once nothing follows), and the All, Running and Unread counts under the
  mode, project and query but not the chip. A limit out of range, a blank query
  or an invalid cursor is a 400; an unknown or hidden project lists nothing, so
  a 404 always means a bridge without the route. Every word of the query must
  occur in the title or in the project's own name; "No project" matches on its
  title only. Running is main-agent work, a retry or a child task, by the same
  shared rule the app uses. With `pinnedFirst`, an active page lists pinned
  sessions first in their pin order, highest first, then the rest by time, and
  the cursor carries the pin order, so pages continue across the group; archived
  pages ignore the flag. An app that omits it gets the time order unchanged, and
  a cursor written before pin orders is a 400.
- `PATCH /session/pinned` pins an unarchived root session or unpins any session.
  The bridge alone stores the pin, as the session's `pinOrder`, so every
  harness supports it. A new pin goes above every pinned session; pinning an
  already pinned one keeps its place, and unpinning or archiving clears it. It
  answers the updated session and announces it through `session.updated`
  without moving its updated time; agent activity never moves a pinned session
  within the group. Catalog imports and backend session updates keep the pin,
  except an import that stores the session under a parent, which drops it.
  Pinning a missing, child or archived session is the route's own 404, never
  the router's. Upgrading the database keeps existing pins in the order they
  last showed, by latest activity.
- `PATCH /session/pin-position` moves a pinned session directly below another
  pinned one, or to the top with no anchor. It rewrites the pin order of the
  rows from the top down to the moved one, all above the current highest, and
  answers and announces each, top first; a session already there rewrites
  nothing. A missing or unpinned session or anchor, or a self anchor, is a
  404. The app moves the row at once
  and keeps it there through loads and live updates until the bridge answers;
  a refused move puts the rows back.
- The phone's project picker and Settings › Projects show a project's path cut
  to the last two folders, growing one folder at a time while a same-named
  project still ends the same way; a path shown whole keeps its root. Adding a
  first project from the phone home's empty state opens a new session in it.
- `GET /projects` reports `sessionCount`, a project's top-level non-archived
  sessions from the bridge database, for every harness. The project picker shows
  it under the name ("34 sessions", before the path when a shared name has one),
  and nothing at zero or from an older bridge. With six or more projects and no
  search, the picker lists the three most recent under Recent and the rest under
  Most sessions, ties most recent first. Shorter lists and searches stay one list
  in the usual order.
- `GET /projects` reports `directoryMissing` for a project whose folder no
  longer exists at its path. The bridge probes each folder asynchronously; a
  probe that fails or takes longer than two seconds reads as present, and is
  logged. Settings › Projects then marks the row as described below. A bridge
  older than this field reports every folder as present, which was the previous
  behavior.
- Settings › Projects manages the connected computer's projects. The phone opens it from a Projects row after
  Harnesses in the Bridge settings, as a pushed page with its own bar; the desktop shows it as the Projects tab of
  the settings window. The page leads with "Open another folder…", which opens the folder browser; the added
  project's row then enters the list. It lists folder projects only: "No project" has no folder to rename or hide.
  Each project row shows its name over its path label, or "Folder not
  found" in amber, and its "⋯" button or a secondary click opens the project row's menu: Rename, and Hide, or
  Remove when the folder is gone. The "⋯" drops it just below itself, right edges aligned, above only when there
  is no room below; a secondary click with a mouse drops it from the pointer. Either way it springs out of the "⋯"
  or the pointer toward the side it opens on, and only fades in under reduced motion. Offline, one line says
  "Connect to a bridge to manage projects.", the rows dim to the bridge rows' opacity and stop acting, and the
  Projects row in the phone's Settings dims and stops acting too. The line and the dimming ease in and out, so
  nothing jumps when the bridge drops or returns.
- A session row leads with the harness logo, in a square of the same size for
  every harness, so titles line up; screen readers hear the harness name from
  it. The logo rests as a dim grey glyph (about a third strength). It shows its own colours, holding
  still, while the session has unread activity or is the open one (on the wide
  and desktop sidebars), and breathes in them (about every 1.6 s, fading to
  about a third opacity) while an agent works, but not while the session waits
  for the user. Grey and colour cross-fade, and the breath eases in and out
  when a run starts or stops, so the logo never snaps or moves. With reduced
  motion it changes at once and stays still. Right after the title's text comes its status mark: a turning sparkle
  while running, an amber dot, the same amber on phone and desktop, while waiting for the user (which wins over
  running), a resting sparkle when unread. A quiet session shows no mark and
  keeps no space for one. A long title fades out before the mark, so the mark
  stays in view just ahead of the time. The time sits
  at the right in secondary and shows whenever the session has an updated
  time, except that a scheduled auto-continuation shows "Resumes <time>" in
  its place while the session is neither running nor waiting for the user;
  running and waiting keep the time (see quota-auto-continuation.md). Under the title, starting under the logo, one tertiary meta line holds any state that needs
  words ("Waiting" in amber, else retrying, else "Interrupted" in secondary for a
  session that is not running, whose turn a bridge stop cut off, until the user
  opens it or sends to it), then the scheduled mark, ellipsizing with the line: an accent "<name> · next <time>"
  with a repeat glyph for a session a repeating wake-up or task will wake again, or "<name> · at <time>" with a clock
  glyph when the soonest one is one-time (an older bridge's armed mark always shows the repeat), a grey repeat glyph and "Scheduled run", naming
  no task, for a task's run that nothing will wake again, or the task glyph and name from an older bridge (see scheduled-tasks.md); a session with
  watched PRs and no timed wake-up shows one soft pill with the lead PR's `#number` and `+N` instead, green for To merge (see
  pull-request-monitor.md), then the project
  when the list gives
  one, then background tasks as a quiet count: a stack glyph and the number,
  which screen readers hear as "2 background tasks". The count is running
  sub-agents plus background commands, so a session whose turn ended on a
  background shell shows only the count, never Running. Waiting and retrying hide
  the count. Each part takes the room it needs before the parts after it shrink: the state keeps its words, then the
  scheduled mark, and the project gives way first; the count keeps its number, and nothing ellipsizes while the line
  has room. A plain running session has no words on the line; the sparkle and
  the lit logo say it, and screen readers hear "Running" from the mark. The
  line names neither the harness, which session detail
  still shows, nor the branch. The home and Archived while filtered to one
  project give no project; across
  every project the home and Archived name each row's, except a "No project" session's, which names none. Screen
  readers hear the waiting state once, from the status mark. The meta line
  keeps its height when it has nothing to show, so rows are 70px at standard
  text size under touch. Under a pointer (the desktop app) the title is
  13.5/19 and the meta line and the time 12/16, 2px apart, in 6px vertical padding and a
  1px margin, so rows are 51px whatever the meta line holds; the harness logo
  (14px) ends the meta line under the time instead of leading the title, and
  the count's tooltip gives its words. The launching row and the loading
  skeleton follow.
  Rows grow with
  accessibility text rather than clipping or overflowing. Regular rows form
  one timeline with no Running section, in updated-time date buckets; running,
  retrying, awaiting input or unread never move a row. A running row sits under Today
  whatever its stored time but keeps its place, so a heading can repeat
  around a running row left out of date order. The shared
  Archived list instead groups every row, running or not, under its archive
  date. Awaiting-input-only rows stay
  in their updated-time bucket, and missing timestamps use an Unknown date
  heading rather than an invented epoch. Archiving, deleting or restoring a
  row animates only that row: its date heading stays in place and leaves or
  enters only with the first or last row of its group. Only rows on screen
  open and close; a row that enters or leaves off screen, as with a chip, a
  project filter or a page landing below, appears or goes at once, so a long
  list changes without a freeze. Scrolled past its top, a list keeps the rows
  on screen where they stand while rows and headings arrive or leave above
  them: a row renamed or updated deep in the list closes where it stood, the
  rows below it close up, and it reappears at the top, under a new Today
  heading when needed, without moving any row above it on screen. At the
  list's top, a row arriving first opens in view instead.
- The active list, on the phone home and in the desktop sidebar, leads with a
  Pinned heading holding the pinned top-level sessions in the order the user
  gave them, which agent activity never changes, above Today; with nothing pinned the heading is absent. A running pinned row
  stays in Pinned, and a launching row leads Today below it. A pinned row shows
  a small grey pin before its title, centred on the title's line; pinning or
  unpinning a row where it stands opens or closes the pin's room as it fades,
  so the title slides over rather than snapping, at once under reduced motion.
  Pin, or Unpin when pinned, is
  the first entry of the row menu and of both session-page menus, for an
  unarchived top-level session only; swipes and hover actions offer neither,
  and there is no limit. Pinning animates the row out where it stood and into
  Pinned, the heading entering and leaving with its first and last row, and a
  far-down row pinned while scrolled moves no row on screen. The project
  filter and the All, Running and Unread chips narrow pinned rows like any
  other, and so does the list's search field, which keeps matching pinned rows
  under Pinned; the palette search and the Archived list ignore the pin and
  list by time. A
  bridge without the route keeps Pin offered and answers a tap with "Update
  this computer to pin sessions"; a failed pin or unpin says so.
  In the desktop sidebar a mouse drag reorders the pinned rows, under the All
  chip with no search typed, also within a project filter, where the row lands
  below the pinned row it was dropped under, or first of all pinned rows when
  dropped at the top. A press that moves lifts the row
  (slight scale and shadow) and it follows the pointer vertically, held within
  Pinned, while the other pinned rows slide to open its gap and show no hover
  or tooltip beneath it. On release it glides into the gap and nothing moves
  when the bridge confirms. A refused move slides the rows back and says
  "Couldn't save the pinned order". A click still opens the row and a right
  click its menu; touch still scrolls. Holding the row within about 40 pt of
  the list's top or bottom edge scrolls the list smoothly, faster nearer the
  edge, and the scroll eases to a stop once Pinned's end shows; the row stays
  under the pointer and the gap follows it through any scroll, including a
  wheel scroll mid-drag, and through rows built on the way.
  On the phone, under the same conditions and with at least two pinned rows,
  the Pinned heading ends with Edit. Edit turns into Done and fades a ≡ handle
  in over each pinned row's time, moving nothing. Touching a handle lifts the
  row at once with a light haptic, with the same lift, slide, glide, refusal
  and edge scroll as the sidebar; the edge zones start below the glass bar
  and above the home indicator. While editing, pinned rows neither open, swipe
  nor show their long-press menu, and a finger on a row still scrolls the
  list; other rows are untouched. Done, a search, a chip, too few pinned rows
  or leaving the screen ends editing. While editing, the Pinned heading with
  Done stays right under the glass bar as the pinned rows scroll on beneath
  it, the last pinned row pushing it up as Pinned ends, and the edge scroll
  starts below it; a finger on the held heading scrolls the list as from a
  row, and only its Done takes a tap, never a row beneath; Edit or Done
  moves no row and no scroll offset, and once editing ends a held heading
  fades out where it stands (at once under reduced motion) while the list's
  own heading scrolls on. Screen readers read only the list's own heading.
- Above the active session list, on the phone and the sidebar alike, chips
  read All, Running and Unread with the bridge's counts under the project
  filter and the search, whatever chip is chosen. A chip narrows the loaded
  rows at once and the bridge's page replaces them. Counts follow live
  changes about a second later, as does a Running or Unread list whose
  membership changes without a session event; a row hidden for an archive's
  Undo stays counted until the archive reaches the bridge. A filter that
  leaves nothing says so. The chips hide in the archived list and while the
  list has neither sessions nor a launching row.
- A session being created leads Today on the phone home and in the desktop
  sidebar, as a launching row of the same height as a session
  row: the harness logo, lit and breathing as the session is already at work
  (under a pointer it ends the meta line, as on a session row), the first line of its first message (or "Untitled
  session") with the AI sparkle right after it, and
  "Creating… · `<harness>`" with no time.
  Tapping it explains that the session is still being created and opens
  nothing; it has no menu or swipe actions. It is left out of the chip counts,
  hidden under Running and Unread, while searching and in Archived, and a
  list whose only row is a launch shows that row rather than the empty
  state, including when the launch came from the desktop home. When the session exists the row cross-fades in place into the real
  session row (instantly under reduced motion) without moving the rows below,
  also when pinned sessions sit above it,
  and the launch never shows two rows: while its project has a launch still
  waiting, a session that arrives after the list first loaded stays out of it,
  so it can never be opened before its launch resolves, even when Archived was
  shown meanwhile, and also under a search, Running or Unread when it reaches
  that list before All lists it; a session the list already showed there or on
  All stays, as does a page appended below. A list first loaded mid-launch
  holds its project's newest unpinned sessions, one for each launch still waiting, until those launches resolve,
  so it never shows a launch twice; an older session held this way returns a
  moment later. A launch that resolves while the list is loading, failed,
  searched, on Running or Unread, or shows Archived keeps its row until the
  unsearched list on All lists its session; meanwhile a search, Running or
  Unread lists that session as an ordinary row when it matches, so a created
  session never vanishes from a list it belongs to, and back on All it takes
  its row's place as above. A page appended below never
  resolves or holds a launch. A computer switch drops the launching rows
  carried over and ignores every launch that existed at the switch, even one
  still pending on the computer that was left. Launches whose sessions land together each take their own
  row's place, and a newer launch whose session lands while an older launch below it is still being created
  keeps its row until the older one lands or fails, then takes its own row's place. If a session does not
  land in its row's place, it moves where it belongs on the next change to the list's sessions as an ordinary change;
  activity and progress updates do not count. A failed launch's row leaves the list.
- On the phone, a search field tops the home and Archived once they have
  anything to search. Each keystroke narrows the loaded rows at once, and the
  bridge's page for the query, with its counts, replaces them 250 ms after
  the last one; rows stay in place until it answers and nothing blanks.
  A bridge without session pages (v1.10.1 and older) is the exception: it
  lists every session and narrows them locally once, 250 ms after the last
  keystroke, live changes meanwhile included, so typing never falls behind
  with thousands of sessions.
  Every typed word must occur in the session's title or its project's own
  name (its stored name, else its folder's), even where a filtered list's rows leave the project label out; each
  word may match either, so "sesori fix" finds "Fix the header" in "sesori".
  A "No project" session matches on its title only. The bridge ignores
  ASCII case only, so for other letters a loaded match can drop out when it
  answers. Nothing matching reads "No matches" once the bridge has answered;
  clearing the field restores the full list at once, and a field that
  remounts shows the query in force.
- Session activity stays relative for 30 days. Older rows use a compact numeric
  date whose field order and separators follow the user's full device locale;
  dates from the current year omit the year, while earlier years remain explicit.
  On iOS and macOS the date follows the OS region and custom short date format
  even when the language is set to another region, such as English (US) with
  a Bulgarian region. The yearless date drops a leading or trailing year from
  that short format; a format with the year elsewhere uses the platform
  locale's month/day instead.
- A listed session's `session.updated` reports the newest instant the bridge
  knows: backend activity, bridge-owned metadata changes, live turn completion,
  or the live user-message marker when that is newer. When a plugin reports a
  settled turn, including after Stop, the bridge persists and publishes its
  completion time before idle. A long-running session therefore shows when it
  stopped instead of reverting to the old prompt time when its status icon
  disappears. This works across plugins without a backend `session.updated`
  event, survives list refreshes, and cannot be undone by an older backend
  timestamp. Marking a session unread never moves that time; recording turn
  completion changes neither unseen state nor the user-message marker. An idle
  status snapshot alone does not count as a completed turn.
- A newly committed session can list before generated metadata. A later generated
  title reuses `session.updated`; lists and detail adopt the durable session facts without marking unseen or moving
  the worktree directory.
- A fork lists as an ordinary root session in its origin's project, titled `<origin title> (fork)` (untitled for an
  untitled origin); its title and
  `Session.forkedFrom` follow session-edit-and-fork.md.
- Fork sits after "Merge into…" and before Archive in the phone's and the desktop's row menus and
  session page menus, for a top-level session whose harness declares `fork`, archived sessions included. It forks
  after the latest finished reply ([session edit and fork](session-edit-and-fork.md)).
- A Claude root session imported from its transcript is titled by its newest
  `/rename` (`custom-title`), else the CLI's newest `ai-title`, else the first
  prompt the user typed, on one line and cut to 100 characters with "…".
  Slash commands, harness-generated turns, compaction summaries, peer messages
  and task outcomes never title it. Title records count from the first 64
  lines and the last 64 KiB, where the CLI keeps re-appending them, so a
  `/rename` made late in a long session still counts.
- Claude import lists a sub-agent transcript under `<root>/subagents/` as a
  child session of that root (id `agent-<agentId>`, title from its meta
  description, the root's directory), roots only in project session lists and
  children through the child-session route and full enumeration. A child whose
  root is absent from the scan and the older flat `agent-<slug>-<hex>.jsonl`
  layout are not sessions. A live Claude sub-agent appears as a child with
  busy/idle status and in the root's active children while it runs. Children
  are read-only: prompts and commands to an `agent-` id are refused. Deleting
  a root also removes its `subagents/` directory; deleting a child removes its
  transcript and meta file.
- A live Codex `subAgentActivity started` (`multi_agent_v2`), or a completed
  `collabAgentToolCall` `spawnAgent` naming one receiver thread (the default
  `multi_agent_v1`), resolves the named thread through
  metadata-only `thread/read(includeTurns: false)`, announces it under its
  direct parent with the parent's project directory and Codex nickname (or agent
  path), and never depends on a missing
  child `thread/started`. Later child activity and title updates retain that
  parent. The `<subagent_notification>` user message a finished v1 child leaves
  in the parent's history is not shown. Connection startup restores persisted lifecycle ancestry before
  pending-input routing, and resuming a child restores the same mapper context.
  Catalog reads expose `thread_source == subagent` rollouts as children,
  keep project session lists root-only, preserve children in full
  enumeration, and retain the metadata nickname when the session index has no
  usable title. Rollouts whose leading metadata has `attached_thread: true`
  (forks Codex keeps attached to their source, such as side chats from its
  terminal workspace) appear in no listing, as in Codex's own `thread/list`.
  Deleting a Codex session removes its persisted and live descendant subtree
  before the bridge deletes the matching database family. A child deleted
  before `turn/started` is interrupted when its turn id arrives, while in-flight
  or delayed spawn activity cannot re-announce the deleted subtree during that
  app-server connection.
- Codex catalog scans refresh activity from the rollout file's modification
  time even when its leading metadata header is cached and its session index
  timestamp is stale or absent. The newest of file modification, index activity,
  and creation time is exposed through the existing session time contract.
  A native terminal or desktop turn can therefore advance an already-imported
  session on the next scan while retaining its local title and creation time.
- Claude, Pi and Codex keep the metadata of their last scan for the plugin's
  lifetime, keyed by file path with the size and modification time it was read
  at, so a rescan re-reads only new or changed files, off the bridge's event
  loop. Resolving a session by id, as a send to an old session does, answers
  from the last scan and rescans only on a miss, never listing directories
  otherwise. A file deleted during a scan is not re-added by it. OpenCode's
  import is covered above.
- Pi import discovers persisted JSONL sessions from its inherited environment,
  configured storage, default per-project storage, and bridge-known directories.
  Enumeration is metadata-only and bounded: it reads session headers and
  explicit `session_info` names, uses file modification time for activity,
  preserves resolvable parent-session lineage, and never decodes transcript
  messages to derive titles.
- Tracked ACP children retain their direct parent for navigation and inline
  tiles while activity rolls up to the owning root. Deleting a tracked parent
  clears its descendant state; process-scoped tombstones reject late lifecycle
  starts and transcript updates until the old event source is drained.
- DeepSeek child reads merge persisted and live direct children, with persisted
  metadata winning. Live descendants inherit the tracked root's project before
  their headers reach persistence; only activity rolls up to the root.
- DeepSeek catalog import enumerates only adapter-owned session headers below
  the isolated plugin state. It derives projects from normalized session `cwd`,
  preserves parent/child metadata, and never scans or imports normal
  `DSH_HOME/sessions`. Ordinary project/session list reads remain bridge-database
  reads after import; adapter JSONL is not a second normal catalog source.
- Antigravity catalog import uses the isolated profile's bounded read-only `.meta` records to recover only UUID
  session IDs and canonical absolute working directories. It never scans ordinary catalog reads, parses private SQLite
  or brain content, reads tokens, mutates Google history, or replaces authoritative bridge/live attribution. The
  plugin's one recovery batch is prepared once per cold live connection and existing bridge tombstones keep locally
  deleted rows out of later import.
- GitHub Copilot catalog import follows standard ACP `session/list` pagination,
  up to the bounded page limit, attributes committed rows to `copilot`, and then
  returns to bridge-database reads for ordinary listing. Sesori never scans
  Copilot's configuration or history directories. Cancellation or a first-page
  failure leaves the prior catalog intact. A later-page failure logs the error
  and commits the pages gathered so far as a fail-soft partial observation;
  missing previously imported rows remain because import is non-destructive.
- Grok catalog import uses bounded standard ACP `session/list` for roots, then
  enriches each reported root from its local
  `~/.grok/sessions/<encoded cwd>/<session id>/` summary and update records.
  Persisted and not-yet-flushed live sub-agents appear under the root through the
  child-session route and full enumeration, while project session lists stay
  root-only. Full enumeration indexes persisted root directories once, then
  propagates each resolution into both the returned catalog family and ACP's
  operation/event attribution caches. It therefore resolves a root outside the
  launch directory after restart even when `session/list` omits `cwd`; a bare
  fallback never overwrites existing bridge or agent attribution. Child titles
  and times prefer summary metadata, and a missing store is simply empty.
  Malformed summaries and unreadable files remain visible failures; an isolated
  malformed update line is logged and skipped. Import remains
  non-destructive, never reads credentials or configuration, and never resumes a
  listed session merely to catalog it. Corrected production-composition QA after
  PR #1429 verified an exact persisted root/child catalog link. Phone QA on
  2026-09-12 opened the owned project and root from cold history,
  preserved cancelled/completed child tiles, and navigated the exact completed
  child read-only. The child-owned initial row stayed single, but its
  assistant/tool/final sequence appeared twice under stable distinct rows.
  Fixed build `0187bb2b10` reduced this to one tool row while both adjacent
  assistant rows remained duplicated because live final text was an empty
  snapshot. Final owned-phone QA on build `493bab1483` showed exactly one
  completed child tile and one initial plus assistant/tool/assistant transcript
  on two cold opens, so the bounded child-history presentation gate passes.
- Session lists order roots by updated time, descending, then session ID; a
  newer durable user-side activity marker counts as the updated time, and
  status never moves a root: running or awaiting input never promotes one, and
  only the active list's Pinned group precedes it. In the project picker and Settings › Projects,
  projects with running roots remain ahead of inactive projects and order by
  the latest effective activity among their running roots, then project ID.
  Running means main-agent work, retry, or a running sub-agent; a background
  command alone does not make a root Running; awaiting-input
  alone does not promote a project. A missing root marker falls back to that
  root's updated time; an older bridge omitting active-root ordering facts falls
  back to the project's updated time. Inactive projects retain updated-time,
  effective-name, then ID order. Archived filtering and child-session ordering
  are unchanged.
- REST seeds the marker and live list-state patches reorder an already-running
  session and its running project without another status event or project
  summary. A current client accepts an older bridge omitting the marker and
  active-root ordering facts and uses the documented updated-time fallbacks;
  null facts remain omitted on the wire. Activity markers merge monotonically
  across live session updates and REST refreshes without preventing authoritative
  unseen or project aggregate replacement.
- Statuses report per-session idle/busy/retry plus unavailable plugins. A
  payload without plugin attribution means the historical OpenCode identity,
  never "the first enabled plugin".
- Project and session rename sheets start from the current display name, reject
  a blank trimmed value, and prevent duplicate submission. Submission dismisses
  the sheet immediately and updates the list optimistically. Reads that started
  before submission cannot overwrite that value. A successful project rename
  starts a fresh authoritative read; a successful session rename keeps the new
  title in the sessions window that the list renders, whether the rename started
  from a row or from the open session. An open session page whose window lists
  the session shows the same title as its row, at once and through live updates.
  Successful renames stay silent; a failed rename restores the prior name and
  shows failure feedback.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Headless bridge, representative plugin: project list and one project's session list return committed data with plugin attribution. |
| L2 Routine | Headless bridge, representative plugin: open, rename, hide; create a session and see it listed before metadata, then observe the generated title through the existing session update without unseen change; unseen otherwise advances and clears; the existing activity marker appears in REST and live list-state projections; statuses report idle/busy. A first import reports every published row as new and lists its newly inserted ordinary projects, while preserving an existing project's stored visibility. Focused Codex rollout coverage exercises external activity (details below). Focused native, snapshot, and derived import coverage proves startup catalog hydration and rescans hide new home dot-directory and temporary projects without omitting their sessions or changing their import counts, leave ordinary and nested-dot projects visible, and preserve a folder revealed through Add/Open Project; OpenCode project-list reconciliation and active-session hydration add unknown projects visible, and the v20 migration shows hidden ordinary projects while temporary and home dot-directory ones stay hidden; the v21 migration keeps a populated v20 database's projects, sessions, parent links, worktrees and stored branches with no foreign-key violations; a re-import of an unchanged catalog reports the same totals with a zero delta, and a completion whose delta is absent reports its totals without claiming nothing changed. Focused link coverage opens a folder through a real symbolic link and keeps one project, with its session bound to it, when a native or derived import reports the resolved folder, and keeps a path it cannot resolve as given; an import reporting the folder through the link joins the opened project for a native or derived plugin, a row stored under the link spelling still receives new sessions and keeps its path, with rows under both spellings and the merge already run new sessions join the resolved one and neither row changes, a database split by spelling (real folder and links) merges into the resolved row with its sessions, children and survivor fields as described, cached session options carry over to a survivor without them (the most recent first) while a survivor's own stay, three spellings and link-only spellings merge, a deleted folder under both spellings merges, the merge runs again after a rescan with no marker but finds nothing, never runs once a marker is recorded, rolls back with a failed import, and leaves rows whose links were removed, dangle or cannot be read, a reported folder that no longer exists resolves through its surviving parents and joins the project opened before it was deleted, on macOS and Linux, opening reuses a row stored under the link spelling whether opened through the link or as the resolved folder (the resolved row winning when both exist, and a same-named folder elsewhere staying separate), each distinct folder is resolved once per import, a scratch root spelled through a link still collects its folders, and a new project in the resolved system temporary folder imports hidden; `POST /project/open` on a path that is itself a link to a folder returns the resolved folder and the same single project as opening that folder, while a link to a file or a dangling link stays not a directory. An automatic hydration request with a current marker does not enumerate or publish progress. Focused "No project" coverage: startup creates the scratch root and one visible "No project" row and keeps a renamed one, and inserts none when the root cannot be created; `GET /projects` maps `kind` by project id; hiding it returns 409 while a scratch folder path still hides; a native per-folder project inside the root is not published and its roots and children bind to "No project", a bridge-derived scratch session binds, and without the row scratch sessions stay out while the rest imports; a plugin that lists only known directories finds its scratch sessions; active-session hydration binds a scratch root without inserting a project; connect-time native activity reports no scratch project and derived activity credits "No project". Focused client coverage holds pre-commit list reads through a completion, ignores a zero-count hydration completion, proves the post-commit snapshot wins and a second completion gets a trailing snapshot, retains a failed snapshot for the next refresh, proves an interrupted full-screen load and pull surface the winning failure, and settles a run another client cancels without a failure; it also lists a project opened elsewhere from its `project.updated` without a manual refresh, and re-reads for a still-hidden project only when that project's time advances. Focused path-label coverage grows same-named project paths until they differ and keeps a whole path's root; add-project coverage opens the added project, lists Home and Root on a POSIX host plus a POSIX bridge's volumes by name, and a Windows bridge's drives beside Home, and disables the button for the place being browsed, opens the parent from the up button, including a touch just outside its drawn 40 px inside the 44 px target, and disables it at the root, and gives the "/" segment a touch- or pointer-sized tap target, with bridge coverage listing Windows drives, filtered macOS volumes and Linux mounts, nothing on an unreadable mount table, only for the prefix-less request, and skipping a stalled probe. Bridge list coverage flags a missing folder in `GET /projects` and reads an unreadable one as present; phone row coverage shows "Folder not found" in amber ahead of running with a Remove button that hides the project. Settings › Projects coverage lists the rows under Open another folder, drops a row's menu below its "⋯" and from a secondary click's pointer, renames, hides, removes a missing project, opens the folder browser, and dims and disables the page offline until the bridge returns; phone Settings and router coverage open it from the Bridge settings, and desktop coverage opens the folder browser over the settings window. Focused phone home coverage filters the list from the title and back to All projects, starts New session in the filtered project, and asks for a project when there is no default; its narrow bar holds only the computer button and Settings (plus the pull-request button while PRs are watched), and the floating New session button holds still through a scroll while the last row clears it. Phone Settings and the desktop sidebar open Archived from their Archived row. Focused phone search coverage filters session lists by title, and the sessions window by title or project name with words split across both but never by "No project", narrows the loaded rows at once and asks the bridge once after typing stops, narrows the chip counts, reads No matches only after the answer, clears, and keeps the query visible when the field remounts. Bridge page coverage (`get_session_page_handler_test`, `session_page_query_test`) proves order and tie-break, keyset paging across inserts, the listed projects only, literal word matching on title or project, Running, counts without the chip, counts-only requests, archived order, and the 400 cases; the SQL unseen rule and displayed time match their Dart owners. Window coverage (`session_window_service_test`) proves the first page, appends without duplicates, a failed page offering Retry, a page asked for or on its way while the bridge is away failing at once and loading once on reconnect, a key, reload, page or search asked for while the connection is coming up waiting with no failure and sent once connected, a load still waiting after 15 s sent and its failure shown, a search asked for or on its way while the bridge is away failing at once, a reload that keeps the loaded range, live upserts within the range, debounced counts and chip reloads, a computer switch, stale answers dropped, the 404 fallback listing every project, and a rename's title shown at once over loads and live updates on both paths, settling on the newest accepted title or restoring the prior one, with an open session page following the same titles (`session_detail_cubit_test`); `all_sessions_cubit_test` turns a failed load, and a project failing on that fallback, into the list's Retry. Prego list coverage animates only rows that land on screen, including after swapping 10,000 rows and appending below the viewport, and holds every on-screen row still on every frame while rows arrive or leave above a scrolled list; `all_sessions_list_test` renames a row deep in the list into a new Today heading without moving the rows above it on screen. Focused shared-presentation and shell tests cover project/session empty and row states, sidebar-shell behavior, mobile CLI recovery, both desktop disconnected variants for this computer using supervised Start without CLI copy, and desktop list-to-detail plus child-session routing with unsupported detail controls omitted. Focused client coverage also proves a pull of any length is one refresh, dispatched once the finger lifts, that starts one scan; that the row keeps one height from starting through running to its result, that its loader and beam follow the coordinated timeline and reduced-motion rest frame, and that terminal tones, platform corners, localized count branches, and live-region semantics remain exact; that every settled result clears itself and the card then fades out without resizing; that the phone home's chips and first row hold the same screen offset on every frame while the card arrives and leaves, and the card stays clear of the chips; that scrolled to the end the last row rests fully above the card; and that every unavailable connection state and a connected bridge with no routable harness show no row and dispatch nothing. Pin and unpin from the row and session-page menus: the session moves under Pinned and back, and an older bridge answers with the update hint. |
| L3 Release | Client end to end (phone): every supporting production plugin still covers native/derived ownership, import, and child resolution; Pi imports configured/default/known roots with explicit names and resolvable lineage; Copilot exhausts a multi-page standard ACP catalog and exposes one newly imported session without a second manual refresh; Grok scans a persisted session into the catalog with `grok` attribution, then an unchanged re-import leaves the committed catalog intact; one representative plugin proves two running roots and two projects with running roots reorder after committed user-side activity, inactive session/project order is unchanged, a live patch reorders without another status event or project summary, and omitted ordering facts use updated-time fallbacks. Focused ACP protocol and client ordering tests prove the exact awaiting-only state is not promoted because normal production root prompts remain running while awaiting input. Lists and unseen badges render; project and session row swipes stay inert from the iOS back edge and both Android gesture-navigation edges while remaining active at unreserved edges and under Android button navigation. A catalog scan started by a pull renders its row through starting, running, its result, and its fade-out on one mobile platform and in the wide sidebar, which drives its pull through a different scroll owner; two *routable* harnesses at once, so the fan-out has two members and a partial failure is reachable at all — enabled is not enough, since a blocked or failed harness is enabled and still left out; one native-ownership and one bridge-derived harness, which count new projects differently; and one run that genuinely imports a new session, visible in the list without a second manual refresh. Every routable harness starts a session in "No project", and after a refresh import and a bridge restart that session still lists under "No project" while no scratch folder is listed as a project. The phone home on cold start lists every project's sessions; with the home open on All projects, a folder opened or reopened from the desktop app or a second phone lists its sessions and updates the switcher's count without a pull; a filter round trip from the title narrows and restores it; Archived from Settings opens under the filter; the floating New session button holds still through a scroll, grows New session out of itself, and starts in the default project, or asks for one when there is none. Several computers on one account: the home's computer menu lists each with its platform, status, and last seen time; picking another lands on its home with the filter on All projects, a loading list and no sessions from the previous computer, and reports one `computer_switched` event. With the picked computer offline, the offline screen names it and lists the other online computers, and tapping one switches the same way with source `offline_screen`. On phone and desktop, "No project" sits in the switcher footer and never among the projects, filtering to it titles the list "No project", its rows carry no project label, and Settings › Projects leaves it out. With the 10,000-session Claude fixture (`bridge/app/tool/benchmarks/`): a second unchanged rescan writes no rows; the phone (headless iOS simulator) and the macOS desktop open the list, scroll through three pages, search and clear, toggle Running and Unread, open a session from page 3, rename and archive from a row, launch a session, page Archived, pull to refresh and search from the palette without a freeze. Against a v1.10.1 bridge the list, search, chips, counts, Archived and palette search still work. On the iOS simulator, a row pinned from far down animates into Pinned without moving the rows on screen, chips narrow pinned rows, and archiving a pinned session by full swipe asks first and Undo returns it to Pinned. |
| L4 Extended | Relay integration, every supporting production plugin: bridge and plugin restart preserve identity and overrides; a moved backend-native project keeps them while a moved bridge-derived project is discovered as new without mutating the old catalog; a cancelled or first-page failed import leaves the prior catalog intact; reads during import stay consistent; an unavailable plugin is reported while others keep listing. Copilot later-page failure commits gathered pages as a non-destructive fail-soft partial observation. Scanning against older and interrupted peers: a bridge that omits its new-item delta falls back to totals rather than reporting nothing new; a supported bridge with no import route at all leaves a refresh as a silent reload, and so does one that has the import route but not the management route the app needs to learn its harnesses — two different bridge versions reaching the same state by different paths; a bridge holding terminal import statuses is reconnected to without announcing a stale success; a disconnect mid-scan reconnects and settles without claiming a summary; and a bridge whose harnesses are all blocked settles a refresh as a plain reload with no row. |
| L5 Full | Client end to end, every supporting production plugin: multiple clients observe consistent listings and unseen transitions; large catalogs and paged listings behave; unattributed payloads resolve to the historical identity. |

- **L2 Codex rollout coverage:** Append native activity after a full header has
  been cached, with stale and absent index entries. Verify the next scan advances
  activity and root ordering while preserving creation time and title. Select
  the newest file, index, or creation timestamp; retain the diagnostic cause
  and existing timestamps when file metadata cannot be read.

## Exploration Guidance

Vary the owning plugin, manual open versus import discovery, git and non-git
folders, and whether the directory moved between runs. For Antigravity, vary
fresh and cold-restarted connections, valid/malformed/duplicate `.meta` records,
bridge/live attribution precedence, and a tombstoned retained Google session.
For Copilot, vary a
single-page and multi-page ACP catalog, unchanged re-import, cancellation,
first-page failure, and a later-page failure after a prior committed import.
For Grok, vary an empty and populated ACP catalog, persisted and live children,
a persisted root outside the launch directory, first import, unchanged
re-import, cancellation, malformed child metadata, and plugin or bridge
restart. Alternate empty, child-only, and large projects, and reorder import,
listing, creation. Remove
disposable sessions and projects and restore hidden-state changes afterwards.
For activity order, vary REST versus live delivery, null versus populated
markers, ties, awaiting-only versus running state, and assistant/tool updates
after a marker has been established.
For session rows, check idle, running, unread and waiting rows and a long title
beside each mark on both apps, with preserved swipe/menu actions and enlarged
text.
Verify running rows under Today keeping their place, awaiting-only date grouping,
updated-time versus archive-time buckets, and missing-timestamp headings.
For pinned reordering, drag with a mouse in the sidebar and with Edit's handles
on an iPhone viewport, in All and in a project filter, scrolled and at the top:
drop first, last and between, hold at each edge until Pinned's end shows, have
the bridge refuse a move, and end editing with Done, a search, a chip and by
unpinning down to one row. Watch for any row or heading that jumps.
For list-row swipes, alternate iOS, Android gesture navigation, Android button
navigation, and a non-mobile platform; begin drags inside and just outside each
10% edge buffer.
For catalog scanning, vary automatic hydration and refresh imports. Compare a direct home dot directory, its descendants, the host's system
temporary directory, `/tmp` and `/private/tmp` projects, similarly prefixed
ordinary paths, a dot directory nested
below a visible home entry, and an existing project's stored visibility. Reveal
a hidden folder through Add/Open Project and confirm rescanning preserves it. Compare every scan
row state and meaningful count variant in light/dark themes, iPhone/Android
viewports, and reduced motion, and watch a settled card fade away while the
chips and rows under it stay still. Then vary the number of enabled harnesses,
whether any is blocked or failed, and which surface starts the run — the phone
home, full screen and in the sidebar, Archived, and the desktop sidebar's
Refresh. Vary a first import against a
re-import of an unchanged catalog, newly discovered versus already-hidden projects, and a bridge
that reports its delta against one that omits it. Refresh while
fully disconnected, reconnecting, connection-lost, and bridge-offline, and
compare each with a connected bridge that has no routable harness. Interrupt
live runs: disconnect mid-scan and reconnect, leave the surface that
started one, and cold-start the app while a scan is running. Restore harness eligibility afterwards.
For "No project", vary native and bridge-derived harnesses, a first import against a re-import, a bridge restart,
a renamed "No project" row, a missing scratch root, and a scratch session whose harness forks or adds a second
session in the same folder. Delete the disposable scratch sessions afterwards.

## Failure Signals

- A scratch session folder appears as a project, a scratch session lists outside "No project", "No project" is
  missing, hidden, or renamed back after startup, a hide request for it succeeds, or a scratch folder path reports
  kind `scratch`. An import fails because "No project" is missing instead of leaving scratch sessions out.
- A "No project" session's row names any project or leaves a stray separator, or the unfiltered list leaves its
  "No project" sessions out, a project list or
  Settings › Projects lists "No project" as a folder, or filtering to it titles the home with anything but
  "No project".
- The computer menu checks a computer other than the one the header names, a switch leaves the previous
  computer's projects or a pushed page on screen, the header keeps the old name, or picking the current computer
  reconnects.
- The offline screen's "Other computers" card lists the offline computer itself or an offline one, a card row
  switches without returning to the home, or the card snaps the page down when the list arrives.
- Phone search blanks the list while the bridge answers, asks it on every
  keystroke, misses a title or project name for its ASCII case or word order,
  matches a "No project" session by that label, keeps chip counts from the
  unsearched list, reads "No matches" before the bridge answers, or leaves a
  blank page instead of it.
- A session list loads every session up front from a bridge that serves pages,
  shows no loader row while older sessions follow, moves rows above a page that
  lands, asks for a page again by itself after it failed other than once on a
  reconnect, spins while the bridge is away instead of showing Retry, leaves a
  failed page waiting for a tap after the bridge returns without asking for it
  once, leaves rows a reload was replacing when the bridge left unreloaded after
  it returns, loses the reader's
  place on a refresh, lists a hidden project's sessions, or orders rows
  differently from the bridge so a page repeats or skips a session.
- On a bridge without `/sessions/page`, the list stays empty or failed instead
  of listing every project, or a project that fails to load hides the others or
  shows no Retry row.
- A rescan re-reads every Claude, Pi or Codex file when none changed, or a send
  to an old session lists the transcript directories.
- The home's title filter shows another project's rows, filtered rows still name their project, the filter
  survives a computer switch, or New session or Archived ignores it. The home says it has no sessions while the
  project list is loading, has failed or the computer is disconnected.
- Android back with a sheet open (steps, reasoning, tool detail) over a session opened from the home returns to
  the home instead of closing the sheet, or closes stacked sheets together.
- A catalog read starts a backend, hangs on import, returns a partial list, or an
  older response overwrites a post-commit snapshot.
- An already-satisfied automatic hydration emits a misleading zero-count
  completion, a legacy zero-count completion interrupts an ordinary list read,
  a committed catalog change is lost after a failed list snapshot, a forced
  catalog failure leaves a full-screen list loading, or reports a superseded
  pull as successful.
- A moved backend-native project appears new or empty, loses sessions, or resolves
  git in the old location; a moved bridge-derived project mutates the old catalog
  identity instead of being discovered as new.
- A folder opened through a symbolic link lists a second project for its resolved
  path after an import, its sessions move to that project, or an open fails
  because the link could not be resolved. An import whose harness reports the
  folder through a link lists a second project for the link's spelling, drops a
  session whose folder cannot be resolved, or probes the filesystem once per
  session instead of once per folder. On macOS or Linux, opening a folder
  stored under a link's spelling creates a second project, or a deleted folder in old history lists
  apart from the project opened before it was deleted. On macOS or Linux, opening a path that
  is itself a link to an existing folder fails as "not a directory", or stores
  the link's spelling although the link resolves.
- After the first import at the current projection version, a folder an older
  import stored once per spelling still lists as two projects; or the merge
  loses a session, detaches a child from its parent, hides a project the user
  could see, recreates a removed row in the same import, leaves a lone
  link-spelled row under the link's spelling so a later import that reports the
  folder lists a second project, drops the merged row's name or the cached session options of a plugin the survivor had none for, or merges a row whose links no longer
  resolve. A failed import leaves a half-merged catalog, the app keeps listing
  the removed project after the import completes, or the merge runs again once
  a marker is recorded.
- Sessions lose attribution, land under the wrong project, or a child lists as a
  root. A Claude sub-agent transcript lists as a root, is missing under its
  root, or survives its root's deletion on disk; a legacy flat sub-agent file
  or an orphan child is imported; a running sub-agent is absent from the
  root's active children.
- Pi import exposes prompt/transcript text, treats it as a title, follows an
  unbounded symlink/parent tree, or loses sessions stored under a configured or
  bridge-known directory.
- A running project stays alphabetically ordered, status alone moves a root, a
  stale marker masks newer committed activity, a null marker fails to use
  updated time, awaiting-only promotes a project, or inactive project or child
  order changes.
- A session prompted minutes ago reports a days-old updated time, sorts to the
  top of its list while still displaying that stale time, or an older row uses
  generic US month/day order despite a different device locale.
- A Codex terminal side chat, or another attached thread, appears as its own
  session in a project list or in full enumeration.
- A Codex catalog rescan leaves externally resumed work at its old index or
  creation time, reads an entire transcript solely to establish activity, or
  lets a cached header hide newer rollout modification time.
- Stop or normal completion reveals the timestamp of an old prompt; a refresh
  or later backend update moves the completed session's timestamp backward; or
  completion changes its read/unread state or last user-message marker.
- Unseen never clears, clears without viewing, or an unavailable plugin is idle.
- Hiding destroys sessions, a cancelled import destroys the committed catalog,
  any scan exposes a new home dot-directory or temporary project, hidden projects'
  sessions are omitted or counted as new again on an unchanged rescan, or a folder
  deliberately revealed through Add/Open Project is hidden again.
- An ordinary project is missing from the project picker after a fresh install or upgrade
  while its sessions exist on the bridge.
- Desktop wide navigation recreates the session inventory on each selected
  detail/diff route, loses selection, or narrow navigation renders both panes.
- Antigravity import parses SQLite/brain/token content, writes Google files, scans during an ordinary catalog read,
  manufactures a cwd, replaces bridge/live attribution, repeats recovery within one connection, or resurrects a
  tombstoned session.
- A healthy Copilot import stops before cursor exhaustion, scans private on-disk
  history, or a first-page failure mutates the committed catalog. A later-page
  fail-soft import drops prior rows instead of only adding gathered observations
  non-destructively.
- A Grok import scans credentials or configuration, resumes a listed session,
  loses `grok` attribution, destructively removes an absent row, omits a persisted
  or live child from full enumeration, repeatedly rescans the persisted tree per
  root, attributes a root or child to the launch directory instead of the stored
  project, lets a bare-list fallback overwrite an already attributed directory,
  silently treats unreadable metadata as absent, or ordinary root-catalog reads
  start Grok after import.
- Mobile project recovery loses its CLI installation/reconnect guidance, or a
  desktop project recovery surface shows CLI commands, omits supervised Start,
  toggles an already-On desired state to Off instead of retrying start, or
  starts the helper without establishing the desktop relay connection. A
  desktop session row cannot open its typed detail route, child-session
  navigation loses project/session/read-only identity, the New session or root
  file-changes action cannot reach its typed route, or desktop renders dead
  voice/attachment controls instead of honoring declared capabilities.
- A session row hides its time, loses the harness logo or its spoken harness
  name, misaligns titles between quiet and busy rows or between harnesses,
  pushes its status mark off the line behind a long title,
  shows a project in a list filtered to one project, changes height when its
  meta line is empty or holds a status word, a project or a count, or clips its
  meta line under enlarged text. A meta-line part ellipsizes while the line has room for it, or the scheduled mark
  shrinks before the project. The harness logo shows colour while a read,
  unselected session is quiet or waits for the user, stays grey while unread
  or open, snaps between grey and colour or out of its breath with reduced motion
  off, or breathes under reduced motion; a desktop row shows "Running" in
  words or the words "background tasks", or its logo is anywhere but the end
  of the meta line.
- In a scrolled session list, a row or date heading arriving or leaving above
  the screen, such as a renamed row moving to the top, shifts the rows on
  screen, or the rows below a row that moved away snap up instead of closing
  up.
- A status change moves a row, a running row sits outside Today, a Running
  section opens, an awaiting-only row leaves its updated-time bucket, rows use
  archive time instead of updated time, or render an epoch date when a
  timestamp is missing.
- With reduced motion off, a session list's search field, chips or Retry rows
  appear or vanish in one frame, so the header or rows below jump, when the
  list empties or fills again at rest or the sessions fail or load again; the
  empty state shows at once instead of fading in once they fold, or vanishes in
  one frame as they open or a Retry row opens; "No matches" or "No sessions
  match this filter" appears, vanishes or turns into the other in one frame;
  the empty state or a
  note moves while it shows, fades in before the other has faded out, or
  vanishes in one frame as a load starts; chips whose counts arrive while a
  load runs replace their pills in one frame; chips
  already showing while a project loads flash transparent as the load hands
  off; or a filter tapped while the sessions load or as the chips fade in fades
  the chips out on the old selection, then snaps them back as the skeleton
  settles, or snaps chips still fading in to full opacity.
- A launching row jumps or collapses when its session arrives, the rows below
  it move during the swap, one launch shows both a launching row and its
  session row, the new session can be opened before its launch resolves (also
  from a search, Running or Unread), the
  row is counted by the chips, survives a failure, or opens anything on tap;
  or a created session is missing from a search, Running or Unread list it
  matches while its launching row waits on All.
- A project or session row animates under a system back gesture, or an edge that
  has no active system back gesture stops accepting row actions.
- A wide session pane starts an ordinary refresh without showing or holding its
  pull indicator until the operation completes.
- The final row of the home or Archived stays under the home indicator when
  scrolled to the end, or the phone home's last row stays under the floating
  New session button.
- The floating New session button moves, jumps or fades while the list
  scrolls, or the phone home's bar still holds New session or Archived.
- Two rows for one scan, a row whose height changes as harnesses report, or a
  scan row growing under a finger that is still pulling.
- A list opened mid-scan whose card appears only once the projects load, or a
  scan card over the phone's disconnected pages.
- A settled scan that never clears, a card that vanishes instead of fading, a
  card whose arrival or exit moves the chips or rows (a tap meant for a chip
  opening a session), a card covering the chips, a row reporting totals as
  though they were new, or a delta claimed while a harness in the run omitted
  one.
- A reconnect announcing a scan that already finished, a recovered run claiming
  a summary it never saw, or a cancelled scan leaving its row behind.
- A refresh on a bridge that cannot import, without a live connection, or with
  no routable harness showing a scan row instead of settling as a plain reload.
- A manual refresh that does not import, an automatic reload that does, a failed
  import with no alert or one alert per harness, or a route creating its own
  inventory beside the signed-in scope's.
- A project or session rename waits for the bridge response before dismissing,
  confirms success, or leaves the optimistic name in place after a failure.
- A generated title update fails to reach list/detail, changes unseen,
  moves the worktree, or rewrites the backend's creation-time system context.

## Known Limitations

- Live client end-to-end catalog coverage remains phone-only. Desktop session
  creation and diffs have automated shared-view and typed-route coverage but
  still need a live desktop release exercise.
- DeepSeek phone scoped-stop QA addressed an existing child independently and
  observed its running grandchild for stop scope, but did not exercise catalog
  import, parent/child list presentation, cold reload, or read-only child
  navigation. Those cases are not client E2E coverage from this gate.
- Derived lists are bounded by backend enumeration; a directory-scoped backend
  only rediscovers sessions in directories the bridge already knows.
- A Windows process keeps its working directory as spelled, so a folder reached
  through a junction or a mapped or `subst` drive and its target stay separate
  projects there.
- Only plugins registered in the build under test count.
- Antigravity discovery is limited to valid `.meta` records in its Sesori-owned isolated profile. Missing or changed
  private metadata can reduce discovery/attribution; Sesori does not mutate or migrate Google's history format.
- Copilot discovery is limited to sessions its public ACP catalog reports. Grok
  likewise requires each root to appear in its public ACP catalog, but augments
  those roots with child lineage from Grok's local persisted session tree. A
  failure after Copilot's first successful page is logged but currently completes
  import with the pages gathered so far rather than surfacing a partial status to
  the client.
- User-side activity is an ordering heuristic, not proof of human intent.
  Generated backend input normalized as a user message and lifecycle-generated
  replies or rejections that clear pending input can advance it.
- Markers use source event clocks. Skew between backends can misorder running
  sessions across clock domains; no second bridge-observation timestamp exists.
- A missed live patch self-heals on a later relevant event or list refresh.
- A paged list shows a running session at its date, so one running only
  through child tasks or retries, with no recent prompt, appears under Today
  only once its page has loaded; the Running chip lists it at once. Each page
  or counts request asks every active plugin for activity, bounded by the
  one-second debounce of live refreshes.
- An old bridge cannot provide per-running-root ordering facts in
  `projects.summary`, so the current app falls back to project updated time.
- Untested Hermes gap (remove this entry once verified): a failed or cancelled
  in-flight Hermes import was never exercised; only completed catalog imports
  and non-destructive re-imports were verified.

## Sources

- Bridge: `bridge/app/lib/src/repositories/` (project, session, derived session),
  `bridge/app/lib/src/services/project_*`,
  `bridge/app/lib/src/services/catalog_import_service.dart`, and catalog and
  session handlers in `bridge/app/lib/src/routing/`
- Contract: `bridge/sesori_plugin_interface/lib/src/bridge_plugin.dart`
- Client presentation and scanning: `client/module_app_ui/lib/src/features/home/`,
  `client/app/lib/features/home/`,
  `client/module_app_ui/lib/src/features/project_list/`,
  `client/module_app_ui/lib/src/features/session_list/`,
  `client/module_app_ui/lib/src/features/session_detail/`,
  `client/module_app_ui/lib/src/features/new_session/`,
  `client/module_app_ui/lib/src/features/session_diffs/`,
  `client/module_app_ui/lib/src/widgets/session_sidebar/`,
  `client/desktop/lib/features/new_session/`,
  `client/desktop/lib/features/session_diffs/`,
  `client/desktop/lib/features/sessions/`,
  `client/module_app_ui/lib/src/widgets/catalog_scan_row.dart`,
  `client/module_core/lib/src/services/catalog_rescan_service.dart`,
  `client/module_core/lib/src/services/project_inventory_service.dart`,
  `client/module_core/lib/src/cubits/project_inventory/project_list_cubit.dart`,
  `client/module_core/lib/src/services/session_window_service.dart`,
  `client/module_core/lib/src/cubits/all_sessions/`,
  `client/module_prego/lib/components/lists/prego_animated_sliver_list.dart`, and
  `client/module_prego/lib/components/navigation/prego_sliver_refresh_control.dart`
- Session pages and shared rules: `bridge/app/lib/src/routing/get_session_page_handler.dart`,
  `bridge/app/lib/src/routing/set_session_pinned_handler.dart`,
  `bridge/app/lib/src/routing/move_session_pin_handler.dart`,
  `shared/sesori_shared/lib/src/models/sesori/session_pin_order_calculator.dart`,
  `bridge/app/lib/src/api/database/daos/session_dao.dart`,
  `shared/sesori_shared/lib/src/models/sesori/session_page.dart`,
  `shared/sesori_shared/lib/src/search/title_matcher.dart`, and
  `shared/sesori_shared/lib/src/models/sesori/project_name.dart`
- Scanner caches: `bridge/sesori_plugin_claude/lib/src/repositories/claude_transcript_catalog_repository.dart`,
  `bridge/sesori_plugin_codex/lib/src/repositories/codex_catalog_repository.dart`
- OpenCode catalog: `bridge/sesori_plugin_opencode/lib/src/api/open_code_catalog_database_api.dart`,
  `bridge/sesori_plugin_opencode/lib/src/v2/repositories/opencode_v2_repository.dart`,
  `bridge/sesori_plugin_opencode/test/v2/opencode_v2_repository_test.dart`, and
  `bridge/sesori_plugin_opencode/test/v2/v2_model_mapper_test.dart`
- Pi metadata catalog: `bridge/sesori_plugin_pi/lib/src/api/pi_session_storage_api.dart`,
  `bridge/sesori_plugin_pi/lib/src/repositories/pi_session_catalog_repository.dart`
- DeepSeek catalog: `bridge/sesori_plugin_deepseek/lib/src/repositories/`
- Copilot and Grok ACP catalogs: `bridge/sesori_plugin_acp/lib/src/acp_plugin.dart`,
  `bridge/sesori_plugin_copilot/`, and `bridge/sesori_plugin_grok/`
- Tests: `bridge/app/test/bridge/routing/catalog_read_handlers_test.dart`,
  `bridge/app/test/bridge/repositories/project_repository_test.dart`,
  `bridge/sesori_plugin_pi/test/pi_session_storage_api_test.dart`,
  `bridge/sesori_plugin_pi/test/pi_session_catalog_repository_test.dart`,
  `client/module_core/test/services/session_unseen_tracker_test.dart`,
  `client/module_core/test/services/catalog_rescan_service_test.dart`,
  `client/module_core/test/cubits/project_list/project_list_cubit_test.dart`,
  `client/module_core/test/services/session_action_service_test.dart`,
  `client/module_prego/test/interactions/prego_swipe_actions_test.dart`,
  `client/module_prego/test/components/prego_sliver_refresh_control_test.dart`,
  `client/module_app_ui/test/widgets/catalog_scan_row_test.dart`,
  `client/module_app_ui/test/features/project_list/add_project_dialog_test.dart`,
  `client/module_app_ui/test/features/session_list/`,
  `shared/sesori_shared/test/search/title_matcher_test.dart`,
  `bridge/app/test/bridge/routing/get_session_page_handler_test.dart`,
  `bridge/app/test/bridge/persistence/session_page_query_test.dart`,
  `bridge/app/test/bridge/routing/set_session_pinned_handler_test.dart`,
  `bridge/app/test/bridge/routing/move_session_pin_handler_test.dart`,
  `bridge/app/test/drift/default/session_pin_order_migration_test.dart`,
  `shared/sesori_shared/test/models/session_pin_order_calculator_test.dart`,
  `client/module_core/test/services/session_window_service_test.dart`,
  `client/module_core/test/cubits/all_sessions/all_sessions_cubit_test.dart`,
  `client/module_prego/test/components/prego_animated_sliver_list_test.dart`,
  `client/module_app_ui/test/features/project_list/project_path_labels_test.dart`,
  `client/app/test/features/home/home_catalog_scan_test.dart`,
  `client/app/test/features/home/bridge_offline_view_test.dart`,
  `client/module_app_ui/test/widgets/other_computers_card_test.dart`,
  `client/module_app_ui/test/features/session_diffs/`,
  `client/desktop/test/core/routing/desktop_router_test.dart`,
  `client/desktop/test/features/new_session/desktop_new_session_screen_test.dart`, and
  `client/desktop/test/features/home/desktop_home_pane_test.dart`
- Client row swipe behavior:
  `client/module_prego/lib/interactions/prego_swipe_actions.dart`
- Plans (discovery only): `.plan/completed/multi-plugin-release-prep`,
  `setup-aware-plugin-management`, `relay-request-concurrency`,
  `session-user-interaction-order`
