# Desktop Bridge Supervision

## Capability

The desktop window and tray jointly supervise the local bridge: present live
status, control desired On/Off state, expose diagnostics, coordinate sign-out,
and keep native close/quit behavior safe.

## Required Behavior

- A connected helper process is distinct from a ready bridge. The control channel
  reports starting, waiting for the server or desktop authentication, and ready; desktop shows
  "Starting — waiting for server (retrying every minute)" during an outage.
  Waiting does not exit the helper or spend the supervisor's crash-retry budget.
  Startup status is available before authentication and is replayed after a
  control-channel reconnect. Stop and Quit remain available during the wait.
- Desktop tells its helper which verified update is ready (`update_availability`,
  or none) whenever the helper connects and whenever the update state changes.
  The helper's `restart_to_update` runs Desktop's own restart to update, the same
  exit as its Settings row, only while an update is ready and controls aren't
  locked. Otherwise Desktop logs the dropped request. This is how a remote client
  restarts Desktop into its update.
- The helper's `check_for_updates` runs Desktop's own update check for a remote
  client, without the interactive path: no alert or update window on the Mac.
  Desktop answers `update_check_finished` with `ready`, `upToDate`, `systemManaged`
  (DEB/RPM), `developmentBuild` (answered without checking), `needsAuthorization`
  or `failed`. For `ready` it sends `update_availability` first, so the client's
  restart row appears before its Updates row leaves checking. When installing on
  macOS would need a password (the app bundle or its parent isn't writable by this
  user, or the user can't match its owner and group), Desktop answers
  `needsAuthorization` at once without downloading; a probe error answers the same.
  If the helper can't send `check_for_updates` (channel not connected), the check
  fails at once. After a successful send, the wait survives a brief reconnect, so
  an answer Desktop sends on the new connection still finishes the check. With no
  answer, the check fails after 15 minutes. A channel that stays down triggers the
  helper's 5-second parent-loss shutdown instead. When Desktop
  died, the pipe it read the helper's output from is closed too: that only ends
  the helper's printing, and it still ends its harness processes.
- If desktop cannot obtain a fresh token while its account remains authenticated,
  it asks the helper to retry later and desktop shows waiting for authentication. Only a missing/signed-out session takes the
  existing login-required path; an offline token refresh must not be treated as
  a logout.
- While the bridge is otherwise connected, a degraded or failed harness names
  itself in the status ("Degraded · Pi", "Failed · Codex") in the bridge
  popover, tray menu and the title-line computer button's tooltip, and the popover shows each harness's
  action hint under the status, name-prefixed when several need attention.
  Several harnesses are grouped by state, failed before degraded, and keep
  harness order within each group ("Failed · Codex; Degraded · Pi, Claude").
  The hint is the harness's own when it reported one with a degradation that
  needs the user (Pi: "Verify the configured Pi binary and retry."), otherwise
  the bridge's generic hint. The status dot stays amber for an unhealthy
  harness; red stays reserved for the bridge itself failing to run. The hint
  grows and fades in and out without snapping the actions below it. A harness that is merely stopping (idle suspension, restart,
  disable) is not reported. The control channel carries the unhealthy harness
  names and hints; the GUI only talks to the helper it bundles, so that contract
  has no cross-version fallback.

- The desktop boots a visible Prego-themed window and eagerly initializes tray
  supervision even while signed out. Exactly one process owns the desktop
  instance lock and activation listener.
- The tray icon is the monochrome Sesori mark with a small bridge status dot,
  separated by a transparent gap, in its bottom-right corner, on macOS, Windows
  and Linux. Green: running and connected to the relay. Amber: should run and is
  starting, stopping, reconnecting, waiting for the server or authentication,
  or retrying after a crash. Grey: the user turned the bridge off and it is not
  running; a failed stop keeps the live colour. Red: should run but needs
  the user (start failure or repair, sign-in required, another bridge owns the
  machine or relay, crash retries exhausted). The icon swaps in place when the
  status changes. macOS shows a black mark on a light menu bar and a white one
  on a dark menu bar, following the status button's own appearance (which can
  be dark in system light mode); Windows and Linux keep the white mark.
- A second launch signals the owner, exits without another tray/helper, and
  restores/focuses the owner's window. A killed owner releases the OS lock;
  stale activation metadata cannot block the next launch.
- Desired bridge On/Off state persists under desktop-owned application data.
  After authentication, a missing preference initializes On, admits helper start
  and best-effort enables launch at login. Existing On/Off (including invalid
  contents treated as Off) is never overwritten. The existing write queue and
  restore generation preserve explicit Off/logout even after its disk write fails.
  Auth lost during initialization leaves admitted On login-required until sign-in,
  not stranded Off. Native enable failure leaves On intact and logs the error;
  success refreshes existing General/tray state after initial loading. Opening
  General also reads OS registration. No helper starts before dispatcher readiness.
  Startup restores last-On through the process service after the dispatcher is
  ready; signed-out restore reaches login-required without spawning a helper.
  Launch at login is an idempotent per-user registration that starts the app
  with `--hidden`; disabling it removes the registration rather than merely
  flipping an in-app flag. Development builds resolve the repository helper
  from the desktop executable path when a login service supplies `/` as the
  working directory. Before spawning, the development resolver verifies the
  helper exists: a missing repository bundle reports `cd bridge/app && make
  build-host`, while a missing explicit override identifies
  `SESORI_DESKTOP_BRIDGE_PATH`. Those overrides apply only to debug/profile
  builds. Release builds resolve the complete bundled helper from the installed
  GUI executable, independent of cwd, repository paths and environment overrides.
  Every spawn checks its immutable version/build/source/OS/CPU identity against
  the running GUI. Missing or mismatched payloads refuse startup with restart/
  reinstall guidance, including a Linux package replacement while the old GUI
  remains open. After startup cleanup, the existing process-state stream retains
  privacy-safe repair guidance without inventing a PID. The cockpit shows it with
  explicit Retry, and the tray directs the user to Open Sesori. The refusal notice
  does not offer child logs for a helper that never spawned; detailed failures
  remain in local application diagnostics. Hidden launch remains non-modal when a
  tray is available. A later valid Start clears the failure. An automatic restart
  logs the refusal without replacing repair guidance with crash backoff; ordinary
  startup errors keep their existing handling. The identity check is not signature
  verification.
- After an older version was put back, its bridge finds databases a newer version
  last used. It stops before it reads or writes anything else, so the newer
  version finds its data, settings and keys as it left them, and before it could
  replace a newer bridge that still runs. The cockpit shows "Your data is from a
  newer version of Sesori. Install the newest version again. Nothing is lost."
  with Retry and doesn't start the bridge again by itself. A bridge started in a
  terminal prints the same sentence.
  On macOS and Linux the supervised helper receives the user's full login-shell
  environment, so harnesses installed outside launchd's or the graphical
  session's default PATH and harness configuration exported from a shell
  profile (gateway base URLs, auth tokens, proxies) work after autostart or an
  application-menu launch as they do for a terminal-started bridge. The probe
  runs `$SHELL -ilc` (bash, zsh, dash, fish), `-ic` for csh/tcsh (which read
  `.cshrc`, not `.login`), `-l -i -c` for nushell and xonsh (whose probe
  passes the NUL marker as a raw string, since xonsh decodes quoted escapes),
  and `-Login -NonInteractive -Command` for PowerShell (`pwsh` and
  `pwsh-preview`), which sources `/etc/profile` and `~/.profile` through
  `/bin/sh` and then its own `$PROFILE`. If that profile asks for input, the
  prompt raises an error instead of waiting, and the rest of the profile and
  the probe still run, so the probe doesn't hang. Without an executable
  `$SHELL` macOS uses `/bin/zsh`, and Linux uses the user's `/etc/passwd`
  shell, then `/bin/sh`. Windows runs no probe. A bash login shell reads
  `.bash_profile` or `.profile`, not `.bashrc`, so `.bashrc` exports arrive only
  when that profile sources `.bashrc` (the Debian, Ubuntu and Fedora defaults
  do), as for a terminal login shell or VS Code. The probe shell sees
  `SESORI_RESOLVING_ENVIRONMENT=1` so profiles can skip slow work. Shell values
  override inherited ones except `PWD`, `OLDPWD`, `SHLVL`, `_`,
  `SESORI_RESOLVING_ENVIRONMENT` and `AUTH_BACKEND_URL`; PATH puts the shell entries ahead of the inherited ones.
  The imported values stay in memory and are never persisted or logged; only
  variable names appear at debug level. An environment over 64 KiB imports
  only its PATH. If the login-shell probe fails, times out or returns no
  usable PATH, the desktop imports nothing and preserves the inherited
  environment unchanged; both cases retain a bounded diagnostic warning and set
  `SESORI_SHELL_ENVIRONMENT_INCOMPLETE=1` for the helper, which then doesn't
  update Claude Code in that start. Each
  supervised start resolves the environment again so a bridge restart picks up
  profile changes and newly installed harnesses; concurrent resolution callers
  still share one in-flight probe.
- A `--hidden` launch stays tray-only when the tray is proven available. The
  macOS runner suppresses the native first ordering and the Flutter window
  adapter applies the hidden state as a fallback. If the tray is unavailable
  or fails to initialize, the window is shown so the app remains reachable.
- On a proven tray host, native close hides the window immediately, including
  during bridge lifecycle work, removes the macOS app from the Dock while it is
  hidden, and Open restores/focuses it and returns it to the Dock. On macOS,
  opening Sesori again from the Dock, Finder or Spotlight does the same. Without a
  usable tray host, close defers safe Quit until active lifecycle work settles
  instead of dropping the request or leaving an invisible process.
- Window position and size persist under desktop-owned application data. Startup
  validates the saved bounds, selects the current display with greatest overlap
  (or nearest center), clamps them to its usable work area, and applies them
  before the first explicit show; on macOS the native runner suppresses the
  XIB's first ordering for normal and hidden launches so restoration cannot
  flash the default frame. Missing or invalid bounds and display lookup failures
  use the centered 720×620 default. The 560×480 minimum shrinks only when the
  selected display work area is smaller. Move/resize events debounce writes;
  terminal Quit flushes the final observation before disposing the window host.
- Primary and secondary (right/trackpad) clicks on the tray icon open the same
  typed context menu. The macOS Dock icon is a desktop-owned copy of the
  Sesori Icon Composer asset used by the main client, not the Flutter starter
  icon; keeping the copy local preserves independent shell builds.
- Quit expected-stops the supervised helper before disposing native surfaces or
  terminating the desktop process. Quit preserves the persisted On/Off intent;
  only an explicit Bridge Off action or coordinated logout writes Off. A failed
  stop leaves the app alive.
- Window and tray On/Off actions share one serialized owner. Intent is durable
  before lifecycle work begins: a persistence failure leaves the helper and
  session unchanged, while a failed start or stop leaves the next action
  targeted at retrying that failed operation.
- The signed-in window opens on Sesori's home (`/sesori`). The title line's computer button, whose glyph carries the
  status dot, opens a menu that presents local process status and relevant controls;
  account information remains in Settings, and the tray retains active-session
  counts, application Quit and launch-at-login. Explicit Start/Stop actions
  preserve their intent even if process state changes before dispatch; failed
  starts/crashes offer recovery, not a misleading Stop. Busy states still permit
  diagnostics. Take Over is an explicit action for contention/displacement; it
  persists On, performs one stop-and-respawn, accepts only replacement
  prompts from the fresh helper, and then reconnects the app by itself, also when
  the replaced bridge had refused it. When the other bridge can't be ended, this one does not start beside it: the
  Take over card shows again, and a bridge started in a terminal says that it was not replaced and quits.
  An ordinary start declines the replacement prompt at once, so
  the Take over card appears right away when another bridge is running. The app then checks again by itself, after
  seconds at first and later every one to two minutes, for as long as the bridge should be on: it never ends the other
  bridge, the card stays unchanged during a check, and once the other bridge is gone this one starts without a click and
  the card leaves. Bridge Off, sign-out, Quit and Take over end the pending check. Turn Bridge Off also ends
  the other bridge, the same ones that Take over ends and like it without a question, and leaves this computer off, also
  after an app restart. For that the bridge executable runs with a hidden command that only looks for other bridges and
  ends them: it uses neither the data directory nor a connection, so this computer never comes online and no waiting work
  starts. The app then shows Off only when that command says that no other bridge is left. About 20 seconds after every
  successful Off the app looks once more, without ending anything: a bridge that a service started again shows the same
  card. A later command, sign-out or Quit cancels that look; when it gives no clear answer, the menu stays at Off. The home and the card say that another bridge runs on this computer and that Take over stops it.
  When Take over or Off can't end it, they and the bridge menu say that it couldn't be stopped, until the next try or
  until this one starts. When another copy took over at the relay, they say to stop it where it was started, as it can't
  be stopped from here. When this computer's
  bridge had refused the app, the app tries again once per newly started bridge process, for a check only after it found
  no other bridge; a failed Bridge Off keeps the same process and retries nothing. The card also says to turn off the
  service that starts the other bridge when that one keeps coming back. The title line's computer and Settings buttons stay on every page, while exceptional
  login-required, crash-give-up, and takeover recovery appears in a card docked under the page, so it never covers the
  composer; on Sesori's home a lost bridge is explained inside the chat until it has loaded. Recovery starts or retries the
  supervised helper or opens its logs and never offers mobile CLI-install instructions.
- The window keeps its current route mounted beneath the root Settings modal. Account and harness
  management live in that modal, without creating another auth/session owner.
  General owns launch-at-login and app-update guidance; Bridge separates connected-bridge configuration from
  This computer supervision. Native Quit stays application-scoped.
  Desktop injects account state, navigation, external-link/
  package metadata, and its coordinated logout workflow; it deliberately omits
  the mobile push-notification preference surface and instead exposes one
  desktop-owned native attention switch. Desktop derives permission/question
  alerts from authenticated relay SSE and never registers for push. Attention
  installs its listeners before rendering without waiting for native notification
  readiness or a permission decision. Delivery shares the existing initialization
  future before entering tracked writes, so pending native readiness cannot block
  logout/disposal while actual native writes still settle before cleanup. Captured
  attention gets one replay after failed startup initialization; later failures use
  event-driven retry. Initial-open metadata is consumed asynchronously, including
  after native failure, without reopening or routing a disposed service. Notification
  opens dismiss root popups after the account check, even for the current editable
  session; that session keeps its page and Back stack rather than remounting.
  A different destination still receives the canonical typed stack.
  Recovery for this computer never shows
  mobile CLI installation guidance: both never-registered and disconnected
  states offer supervised **Start the bridge**, which persists desired On,
  starts or retries rather than applying toggle semantics, and establishes the
  authenticated desktop relay connection. Sesori's chat and a session page opened from a notification compose the
  shared transcript, pending interactions, child-session navigation, links, and image actions. Desktop supplies
  text-first composition with a click-to-talk mic (see `voice-input.md`). Desktop Enter
  sends from the inline composer, Shift+Enter inserts a newline, and active IME
  composition retains Enter for candidate confirmation. Escape first releases
  active text editing and otherwise dismisses only popup routes. Transcript text
  retains native selection/context-menu behavior. Settings overlays the current pane; harness Back stays within
  its modal, while Close restores the opener. The analytics service starts
  before the app, while authenticated preference reconciliation is scheduled
  after the first rendered frame, so a slow server cannot leave the window
  blank; Account reflects synchronization
  progress until that bounded operation settles. One desktop connection pill
  overlays the main pane without moving routed content; local Off suppresses
  bridge-offline copy while relay recovery remains available, and so does a
  launch of this computer's bridge until the app reaches it or the supervisor
  leaves starting and running (details in `desktop-cockpit-shell.md`).
- On macOS, Sesori's home offers optional Full Disk Access guidance for local coding agents in a card docked under
  its page, once the page has loaded: never while it still connects, nor while the first setup may still be ahead (the
  plain spinner in [sesori-home-and-first-run.md](sesori-home-and-first-run.md)). The card, titled "Full Disk Access", reads "When an
  agent opens a protected folder, macOS asks on this Mac. If you're on your phone, nobody can answer, and the agent
  waits. Full Disk Access lets it carry on.", with a quiet line of steps, Open System Settings
  and Not now. The line is "Turn on Sesori in the list. Not there? Press + and choose it." below macOS 27.3 or when
  the version can't be read, and "Choose Full Disk Access, press + under the list and choose Sesori, then “Bypass
  System Protections”. The red warning is macOS's normal one." from 27.3, where the button opens Privacy & Security. It never shows on the first run, which has its own screen
  ([sesori-home-and-first-run.md](sesori-home-and-first-run.md)). Open System Settings never grants access or
  restarts a helper, and answers "Could not open System Settings" when they don't open. macOS judges the bridge by the app that runs it, and its own Quit & Reopen restarts both.
  Not now hides the card for this app run; Settings → Bridge → This computer
  retains the status/action, with the same line of steps while access is off. Focus return rechecks without polling. The probe
  opens/closes a protected file read-only without reading its contents; expected
  permission failures mean denied, other failures remain logged unknown.
  Other platforms perform no probe and show no permission row/card. Neither
  the guidance nor its dismissal changes another connected computer's settings.
- Appearance and default-input preferences are read before the first desktop
  frame, provided above the router, and persisted through the same shared
  cubits as mobile. Changing appearance in Settings re-themes the whole window
  immediately rather than only the current route.
- Open Logs prepares the owner-only logs directory through Layer-1 storage,
  resolves its directory URI through the repository and opens it with the system
  folder handler, including before either writer emits its first record. A folder
  that doesn't open answers "Could not open the logs folder".
  Desktop app diagnostics use `app.log`/`app.log.1`, independently of supervised
  helper `bridge.log`/`bridge.log.1`. Each active file is capped at 5 MiB with
  UTF-8-safe truncation and one predecessor; POSIX directory/file modes are
  0700/0600. Helper pipes retain their bounded drains/persistence queue and crash
  exit/count diagnostics. Only the primary desktop resolves its lazy app sink.
- Main-isolate core logging preserves console output alongside asynchronous
  file writes; release defaults to info and above. The mobile shell independently
  writes under its app-private iOS/Android cache, excluded from OS backups, without
  desktop-core or chmod. The OS may evict these files; the next append recreates them.
  The first persistence failure in each episode reports directly to stderr;
  a successful append resets that warning suppression for later failures.
  No automatic upload or raw transcript capture is added, and file-size caps
  do not imply a bounded pending-write queue.
- HTTP/relay parsing errors retain typed causes but omit JSON excerpts from
  presentation. Both shell link helpers and the desktop adapter omit outbound-link
  user-info/path/query/fragment and selectively replace the known URI in thrown-error
  diagnostics, preserving unrelated useful context and original stacks.
- Final desktop Quit awaits admitted log output for at most two seconds after cleanup;
  flush failure/timeout reports directly to stdout and does not prevent exit.
  A failed helper stop still refuses Quit before flushing. Abrupt termination or
  an expired deadline may lose pending records; these files are not a crash journal.
- Device-local sign-out locks every bridge lifecycle surface, asks the live
  helper to `unregister_and_exit`, waits for that command's expected exit
  without sending a competing shutdown, and independently deletes the GUI's
  persisted account-bound bridge registration (404 is already success). The
  delete attempt has a bounded timeout and is best-effort offline; a confirmed
  deletion clears the local record, while an unconfirmed deletion keeps it for
  a later retry. A different account never submits or clears the record. Local
  analytics preparation runs after that successful stop and before delivered
  desktop notifications and local tokens are cleared. Notification cleanup is
  best effort but always settles started native writes and attempts cancel-all
  before credential clear; failed token clearing resumes analytics for the
  still-signed-in session. If stop fails, authentication and analytics remain
  intact. Other devices are never logged out.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated desktop startup proves eager tray initialization, Prego theme assembly, signed-out login rendering, signed-in cockpit and title-line supervision rendering, shared desktop Settings with mobile push omitted and native attention exposed, and the typed session-detail route. No plugin. |
| L2 Routine | Automated outage-state, offline-readiness, token-wait/recovery and control-channel status replay coverage; cubit/adapter coverage for unhealthy-harness status labels, grouping and hints, tray status-dot derivation and icon variant swaps, Open/focus, close-to-hide, no-tray close-to-Quit, ordered Quit, quit-preserved desired state, helper-stop refusal to exit, bounded best-effort log flushing, On/Off recovery, explicit idempotent Start, diagnostics folder launch, log levels/context/rotation/restart/UTF-8/permissions/failure recovery and parsing-body omission, bounds restore/clamp/debounce/terminal flush before first show, durable-Off-before-local-logout, notification cancel-all before credential clear, helper unregister command, no-competing-shutdown expected stop, account-bound persisted bridge-id restart, owner-mismatch protection, 404-idempotent deletion, offline deletion failure, explicit Take Over, cockpit-wide exceptional supervision, retained bundle-refusal guidance/no-spawn cleanup/explicit retry and non-modal hidden startup, both recovery variants omitting CLI copy, desktop Enter/Shift+Enter and safe Escape behavior, selectable transcript content, SSE-derived attention gating/routing/cancellation/toggle, root-popup dismissal before same-session reveal or different-session replacement, desktop transcript rendering and pending-question presentation without dead composer controls, app-wide preference persistence, desktop settings/harness composition, profile logout delegation, analytics-before-auth logout ordering, and failed-logout analytics recovery; update-availability reports on helper connect and state change, and a remote restart accepted only while an update is ready, with locked controls still dropping it; cross-process lock/activation, killed-owner recovery, persisted desired state, and auth-gated startup restoration; macOS and Linux login-shell environment import (full import, excluded probe-shell and `AUTH_BACKEND_URL` keys, resolving marker, PATH merge, oversized PATH-only fallback, failure fallback, name-only logging, per-shell probe flags and the xonsh raw-string marker, `$SHELL` then `/bin/zsh` on macOS or `/etc/passwd` shell then `/bin/sh` on Linux). No plugin. |
| L3 Release | Client end to end on macOS with a dev-built helper and representative live plugin: browser login/relaunch restore, healthy handshake, phone session round-trip, helper crash/backoff, login-required behavior, Off/close/Quit orphan checks, standalone CLI coexistence, and a GUI-started helper whose environment holds variables exported only in a shell profile while `AUTH_BACKEND_URL` stays absent. |
| L4 Extended | Client end to end on Windows and Linux, including a Linux StatusNotifier host and a no-host windowed fallback, and an application-menu-launched Linux helper whose environment holds a variable exported only in `.zshrc`, or in `.bashrc` with the distribution-default `.profile`/`.bash_profile` that sources it; vary helper startup/stop failures, relay takeover, crash diagnostics, and default folder-handler availability. |
| L5 Full | Packaged desktop artifacts on every release target, including native tray/window appearance, signing/install behavior, and long-running supervision through repeated sleep, reconnect, restart, hide/show, and relaunch cycles. |

## Exploration Guidance

Vary signed-in versus signed-out startup, tray present versus absent, bridge On
versus Off, second launch while visible/hidden, owner crash with stale metadata,
and whether close occurs during a lifecycle transition. Exercise
both clean and failed helper teardown before Quit or sign-out. Exercise Take
Over from local contention and relay displacement, and verify one stop-and-
respawn rather than a restart war. With another bridge running, wait through
several checks, end it, and verify that this bridge starts by itself. Quit while desired On, relaunch, and verify
last-On restoration. Kill the helper at different handshake phases and inspect
the status and rotating log output. For packaged helper resolution, vary
installed paths containing spaces, an unrelated cwd and a development override;
only the installed payload should be used. Install a complete new GUI/helper package
while the old GUI remains open to test its next-spawn mismatch refusal; restart into
the newly installed GUI to restore the matching identity. Changing only a manifest
cannot be repaired by restarting the same GUI. Check that refused startup leaves
repair guidance in the cockpit and tray rather than silently reverting to Off;
hidden startup must not force a modal/window when the tray is usable. Retry after
restoring a matching payload and verify the notice clears. Quit before ordinary
package upgrades. The staging producer must preserve native libraries, executable
permissions and framework symlinks;
verify the actual relocated helper, not merely the presence of its binary.

## Failure Signals

- An outage leaves the helper claiming ready, hides the startup wait, consumes
  the crash budget, or loses the waiting status after control-channel reconnect.
  A disconnected helper claims ready, or a temporary desktop token refresh is
  treated as logout/login-required instead of waiting for authentication.
- The status shows a bare "Degraded" without the unhealthy harness, calls a
  failed harness degraded, shows the generic hint when the harness reported its
  own, drops its action hint, flashes degraded while a harness is only stopping,
  or snaps the popover's actions when the hint appears or clears.

- No tray or command subscriptions until a signed-in screen reads the cubit.
- A second process creates another tray/helper, fails to focus the owner, or a
  killed owner leaves a lock that bricks future launches.
- First-run defaults overwrite saved intent, repeat after native-enable failure,
  start after a superseding Off/logout, or block rendering. Permission guidance
  claims unknown access is denied/granted, probes on unsupported platforms,
  loses dismissal after navigation, or lets an older focus probe replace newer state.
- Desired Off restores On, last-On never restores, startup bypasses auth gating,
  or bridge restore begins before the control dispatcher owns its event stream.
  Quit while desired On unexpectedly persists Off, or an explicit Take Over is
  missing when local or relay ownership is lost, or leaves the app disconnected
  until Reconnect is pressed.
- A release uses an arbitrary development/PATH helper, loses its native assets,
  accepts mismatched GUI/helper identities, caches a manifest across package
  replacement, or hides the repair/restart explanation when startup is refused.
- Repeated launch-at-login enables create duplicate registrations, disabling
  leaves a stale login item, a login-launched development build cannot find its
  repository helper or its PATH-installed harnesses, an unbuilt repository
  helper falls through to an opaque `ProcessException` without the build
  command, a missing explicit helper override omits the responsible variable,
  `--hidden` startup hides the app without a usable tray,
  the macOS window flashes or remains visible during hidden startup, or a normal
  manual launch unexpectedly starts hidden.
- Close hides the only surface when no tray host exists, ignores a close during
  lifecycle work, Open shows without focusing, native close bypasses teardown,
  or the macOS tray icon has an opaque background/wrong light-dark treatment,
  the Dock still shows a hidden window, or secondary tray clicks do nothing.
- The tray dot shows the wrong colour for the bridge state, turns red while the
  bridge is turned off or merely reconnecting, stays stale after a state
  change, or the macOS mark is black on a dark menu bar (or white on a light
  one), including after switching dark mode or the wallpaper.
- Restored bounds are applied after a visible flash, land wholly off-screen,
  ignore current display work areas, retain a native minimum larger than the
  selected work area, fail to persist after move/resize, or one failed write
  prevents later bounds from saving.
- Quit or sign-out clears auth or exits while a supervised helper remains alive,
  a profile logout bypasses the desktop logout orchestrator, or an On command
  can race between logout's helper stop and token clearing.
- Sign-out fails to send the helper unregister command, pre-empts it with a
  competing shutdown, skips the persisted-id fallback, loses the account-bound
  record across a GUI relaunch, submits one account's id with another
  account's token, blocks indefinitely on an offline auth server, or clears
  the record/auth state before deletion/teardown is ordered.
- A failed On/Off action presents or executes the opposite operation instead of
  retrying the failed action, or recovery for this computer toggles desired On to Off,
  omits Start for either disconnected variant, fails to establish the desktop
  relay connection, or exposes mobile CLI commands.
- A completed file-sink flush omits earlier admitted records, the final cleanup
  record is absent at orderly termination within the budget, or a recovered writer
  never reports a later failure episode. App/helper files must remain independent;
  persisted diagnostic presentation must not restore omitted parsing bodies or link payloads.
  Mobile logs must not move into backup-eligible storage or fail to recreate an evicted cache.
  Incoming-link diagnostics in the mobile router retain origin and
  operation context, not URI path/query/fragment payloads, including debug-level messages.
- Window and tray disagree on desired state, status, or active-session count.
- Takeover, login-required, or crash give-up is rendered as healthy/connected,
  a takeover starts a restart war, a bridge stays off after the other one ended, a check for the other bridge ends it or
  makes the Take over card flicker, an ordinary start waits minutes before it offers Take over, crash
  diagnostics are inaccessible, Open Logs fails to prepare/open the logs directory, or a
  supervised Full Disk Access warning tells the user to authorize only
  Terminal instead of the process running the bridge.
- The desktop theme lacks Prego colors, typography, or design-system extension;
  a saved appearance flashes the system theme at startup, changing it affects
  only one route, connection presentation shifts routed content or duplicates
  the cockpit pill,
  desktop exposes a dead mobile push-preference surface or registers a push
  token instead of using relay-derived local attention, a pushed settings
  child closes to Home, a standalone child cannot close, startup reconciliation
  leaves the window blank, Account leaves usage analytics stuck on Loading, or
  logout clears auth before analytics preparation and fails to resume analytics
  when token clearing fails. A notification cannot open its session's typed
  route, the session page's Sesori breadcrumb cannot return to Sesori's chat, a child-session link loses its
  typed route data, or desktop renders undeclared attachment controls, Enter inserts a newline
  instead of sending, Shift+Enter sends, an IME candidate-confirmation Enter
  submits the draft, Escape pops an ordinary cockpit page or steals a closer
  modal/editor handler, source text cannot be selected, copied source includes
  navigation/file/gutter chrome. Desktop attention appears while the
  window is focused or its switch is disabled, includes prompt/request content,
  survives resolution/logout/account replacement, loses an initialization retry
  or Linux launch callback, blocks the first frame behind native authorization,
  reopens/routes after disposal, or opens without focusing and routing to its bound
  display session.

## Known Limitations

- A registration deletion that times out or otherwise fails is retained for a
  later explicitly-triggered logout retry; there is no background retry job.
- The helper's `unregister_and_exit` command has no acknowledgement. The GUI
  therefore always performs its own idempotent deletion attempt after bounded
  process teardown.
- A bridge that hangs for 60 s while it stops gets a forced stop. On macOS and
  Linux, Desktop first asks its whole process group to end and waits 5 s,
  so harnesses can end their own commands, which run in groups of their own. A
  command can still outlive a harness that ignores this or ends without it.
- Real Linux StatusNotifier and Windows tray/window appearance require host
  smoke coverage; automated tests prove translation and fallback behavior.
- Non-provisioned/ad-hoc macOS development builds may show one Keychain
  authorization prompt per existing credential item; this is macOS item ACL
  behavior and is separate from the entitlement workaround. Full Disk Access is
  likewise attributed to the process that accesses the protected folder; a
  Terminal grant is not transferred to a separately launched desktop/helper
  process. Stable signing for distributed builds belongs to the later
  desktop-distribution plan.
- Login registration is owned by the current desktop executable path. A
  development build moved or rebuilt at a different path must be re-enabled;
  the dev resolver can locate the repository helper from an executable inside
  the checkout even when launchd changes the working directory. Release helpers
  live at `Contents/Helpers/bridge/` on macOS and beside the GUI in `bridge/` on
  Windows/Linux, retaining the CLI `bin/`–`lib/` layout. Signed installation and
  real GUI/upgrade evidence remain distribution release gates.

## Sources

- `client/module_core/lib/src/logging/`
- `client/module_desktop_core/lib/src/api/app_log_storage.dart`
- `client/module_desktop_core/lib/src/api/rotating_file_storage.dart`
- `client/app/lib/core/platform/io_app_log_sink.dart`
- `client/module_desktop_core/lib/src/cubits/bridge_control/`
- `client/module_desktop_core/lib/src/foundation/platform/bridge_process_environment.dart`
- `client/desktop/lib/core/platform/io_bridge_process_environment.dart`
- `client/desktop/lib/core/platform/desktop_bridge_executable_path_resolver.dart`
- `client/module_desktop_core/lib/src/orchestration/desktop_bridge_takeover_orchestrator.dart`
- `client/module_desktop_core/lib/src/orchestration/desktop_logout_orchestrator.dart`
- `client/module_desktop_core/lib/src/services/window_bounds_service.dart`
- `client/module_desktop_core/lib/src/services/desktop_attention_service.dart`
- `client/module_desktop_core/lib/src/api/bridge_id_storage.dart`
- `client/module_core/lib/src/api/bridge_api.dart`
- `client/module_core/lib/src/repositories/bridge_repository.dart`
- `client/desktop/lib/core/platform/flutter_window_host.dart`
- `client/desktop/lib/core/widgets/desktop_cockpit_shell.dart`
- `client/desktop/lib/core/widgets/desktop_bridge_popover.dart`
- `client/desktop/lib/features/sessions/desktop_session_detail_screen.dart`
- `client/desktop/lib/core/routing/desktop_router.dart`
- `client/desktop/lib/core/widgets/desktop_bridge_recovery_card.dart`
- `client/desktop/lib/core/widgets/desktop_title_line.dart`
- `client/desktop/lib/features/sesori/desktop_disconnected_status.dart`
- `client/desktop/lib/features/sesori/desktop_file_access_card.dart`
- `client/module_app_ui/lib/src/features/session_detail/`
- `client/module_app_ui/lib/src/features/settings/`
- `.plan/completed/desktop-app/PLAN.md`
