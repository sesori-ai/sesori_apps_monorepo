# Desktop Cockpit Shell

> Sesori pivot step 26 removed projects from the app: the project picker, Add project, and the Projects tab in
> Settings. Step 29 removed the command palette's session search: Cmd/Ctrl+K and the Search row still open the
> palette, which now lists only the app-wide commands and the other computers. Step 30 removed the Pull requests row,
> page and palette command. Step 32 rewrites this document; until then, treat the removed app behaviour described
> here as 1.x only.

## Capability

Desktop navigation in a full-height, resizable sidebar that hides completely when collapsed, with
desktop-owned layout preferences. The sidebar shows the shared all-projects session list under
its project filter; the home pane reads the same signed-in project inventory and the list's default project.
The main pane hosts one full-width routed page.

## Required Behavior

- The sidebar runs the window's full height, flush with its top, bottom and start edges: a flat tone beside the
  page with no card corners or shadow. A hairline separates the two, and that edge is the resize handle, with a
  resize cursor. Near the pointer the edge lights and tapers away about 110 points either way, in both themes.
  Width bounds measure the panel itself.
- macOS hides the native title bar and keeps its traffic lights; Windows and Linux keep their native chrome.
  The macOS runner gives the window an empty unified toolbar, so AppKit itself sets the lights lower and
  further in. The sidebar toggle and the word Sesori, with no logo, sit centred on the lights' line just past them,
  and stay exactly there when the sidebar collapses; page toolbars move their content past them while it is hidden.
  In full screen the runner hides that toolbar, which AppKit
  would otherwise draw as a bar over the content's top, and restores it on exit. The window's top 54 pixels,
  the band a page toolbar fills, drag it on every screen, the signed-out login included: a press becomes a
  drag only after it travels further than a click tolerates, so toolbar controls keep their clicks,
  undelayed, and a text selection or a scrollbar still wins its own press. Where the band and a zooming
  region overlap, one press still reaches the host once.
- The sidebar's footer is one 44-point row: the computer row, ending in an up-and-down picker glyph, then Settings,
  with the bridge recovery card above it when one applies. Refresh sits beside the project filter at the head of the
  list. The session list clips its rows' highlights, so a highlighted row scrolled under the section above
  never shows through it.
- The native window chrome is forced to the app's effective brightness (the in-app mode, or the system's
  while the app follows it) and again on every change, because a host can only be forced light or dark.
  Chrome and content therefore never disagree, including after the system switches appearance while the
  app follows it. On macOS the brightness is forced app-wide, so the tray menu and native dialogs follow
  the in-app mode too; the menu bar icon still follows the menu bar.
- Expanded width defaults to 288 logical pixels and clamps to 200–420. Dragging
  uses the starting width plus global pointer displacement, preserving overshoot
  when reversing beyond either bound. Changes are immediate; an admitted drag
  saves once on completion/cancellation. Idle gesture cancellation does not write; explicit sidebar collapse
  toggles do. Clicking the edge collapses the sidebar. Dragging more than 48 points past the minimum lights the
  whole edge, and releasing there collapses the sidebar from the width it reached, without a jump; it reopens at
  the width the drag began from.
- Collapse hides the sidebar completely: the panel slides out past the window's start edge in 180 ms and back in
  200 ms while the page narrows or widens to match, and the panel never squeezes its rows on the way. Only the
  toggle and the word Sesori remain, with an amber dot on the toggle's corner while any unarchived session waits for the
  user's answer, whether or not the list's filter, search, chip or loaded pages show it. The toggle and Cmd/Ctrl+B
  bring the sidebar back at the saved width. Hidden, the sidebar keeps its list and scroll offset but leaves the focus
  order and the screen reader. Reduced motion removes the slide without delaying drag feedback. Shown, the resize
  handle's name sits on the handle's own screen reader node, not on the window behind it.
- Windows narrower than 760 pixels temporarily hide the sidebar without changing saved preferences; the
  toggle shows disabled and Cmd/Ctrl+B does nothing, so the palette reaches sessions there. Widening
  restores the user's choice. Windows narrower than 1000 pixels open the sidebar at 240 pixels. The native minimum
  window remains 560 × 480.
- Pointer shells set light, small type in Satoshi at every size, with Medium the heaviest weight: 12.5 pt rows,
  11.5 pt metadata and 12 pt code. The transcript alone reads at the phone's sizes: 14/20 prose, 13 pt inline code
  and the phone's heading sizes, none under the prose. At Default text size the sidebar's session rows are roomier:
  a 13.5 pt title and 12 pt time over a 12 pt metadata line, 2 points apart in 6 points of padding, 51 points a row
  whatever the metadata line holds. Nested corners follow one rule, inner radius equals outer minus the gap, so the composer's send button
  is concentric with the composer. Vertical scrollbars are macOS's overlay style, 6 points thick and inset 3, showing
  only while scrolling. Light builds surfaces from tone with a faint hairline rather than a drawn outline. The phone
  keeps its own type, radii and scrollbars.
- A pointer shell's session row has no leading state column. Title and metadata sit flush left, and a long title fades
  out, never an ellipsis or a second line. The state mark sits just before the time: a turning star for working, a
  resting blue star for finished or unread, and an amber dot for waiting. A row with no mark gives that room to its title.
  Every waiting dot, the row's, the hidden sidebar toggle's and the page title's, is the same clear amber as the
  phone's waiting dot (`#D98200` in light, `#F79009` in dark).
  The metadata line reads "Waiting" while the session waits for the user, otherwise "Running (retrying)" while a retry
  runs, then the project, then background tasks as a stack glyph and their number (the words in its tooltip), and ends
  with the harness glyph under the time, which hover actions cover. A plain running row has no "Running" word; screen
  readers still hear it from the mark, and hear a waiting row's state once, from the mark, not the "Waiting" word. A
  launching row ends its metadata line with the harness glyph too, lit. The harness glyph is a quiet grey; it shows its own
  colours, holding still, while the session has unread activity or is the open one, and breathes in them while an
  agent works. Each change cross-fades, and the breath eases in and out, without moving or resizing the glyph.
- A pointer shell dictates by clicking the mic: the composer keeps its size, the X and pencil take the options' place
  as its other small buttons, a quiet waveform fills the row, the wide Send takes the mic's, and the input's placeholder
  says Listening; Enter sends and Esc cancels. On a running session Stop keeps its place beside Send, so the agent stays
  stoppable through the dictation. The options clear the row before the waveform arrives, so nothing crosses it, and
  the transcript does not move. Sending keeps the X on the row's edge, and Transcribing shimmers in the empty input.
  A failed transcription leaves a card over the composer saying the recording is saved, with Discard and Retry.
- New session is a quiet row at the top of the sidebar, with its shortcut at the row's end; with no projects at
  all, "No project" included, it reads Add project and opens the shared folder dialog, and the project it adds
  opens in New session. Search under it opens the command palette, Archived sessions under Search opens the
  Archived page, and Scheduled and Pull requests follow; none shows a selected state. Pull requests always shows,
  with a muted count of the PRs to merge at its end ([pull request monitor](pull-request-monitor.md)). Below them the project filter, "All projects
  ▾", "No project ▾" or the chosen project's name, heads the shared all-projects session list beside Refresh: it
  opens the shared project picker, whose footer always holds "All projects" (beside "No project" when the bridge
  has it), and its pick is the shared filter that lasts for the app's run. The list is the phone's (see
  `projects-and-sessions.md`): its search field, All, Running and Unread chips, date headings with running sessions
  under Today, launching rows, the floating catalog scan card, pages with their loader row and the Retry row. Each row names its project while the
  filter shows all of them (a "No project" session's row names none), and opens its session in
  that project; the open session is highlighted. Adding a project otherwise lives on home and in Settings ›
  Projects. Icon/status hints and truncated-label hints remain useful, while fully visible labels need no
  duplicate tooltip.
- Explicit sidebar refresh runs through `SessionListRefreshCubit` and the shared `SessionListRefreshService` over the
  scoped project inventory and the list's sessions window, and starts the all-harness import beside the reload. The
  sidebar's scan card, floating over the list's bottom edge so nothing in the list moves, reports the import; a failed import raises the shared alert naming its
  harnesses. It awaits the project reload before reloading the window's loaded range. An ordinary project failure
  still lets the sessions reload; either failing produces failure feedback. Useful rows stay visible. A refresh
  while one runs joins it, busy controls cannot dispatch duplicate intent, and busy/idle refresh plus Settings expose
  accessible names and keyboard actions.
  When the project list itself fails to load, the sidebar list stays blank rather than repeating the main pane's
  failure page (home or Archived: neutral icon, secondary Retry), and its Refresh retries the project load. A computer
  switch returns to home, so a switch that fails shows the page there.
  A superseded caller follows the current owning read after every completion, including an already-completed successor
  followed by a newer owner. Completed failures stay observable despite retained rows.
- Each signed-in cockpit owns one project-list cubit, including the home pane;
  leaving the signed-in shell releases it.
- Cmd+N (Ctrl+N on Windows/Linux) and the sidebar's New session row open New Session for the open session's project,
  which beats even the filter, else the sidebar's filtered project, else "No project",
  else the newest session's project, else the first listed one; with no project yet they open the Add project dialog.
  They do nothing until the project inventory has loaded, and never substitute another project for an open one
  that is missing from the inventory.
  Cmd/Ctrl+B toggles the saved sidebar choice except during automatic narrow-window collapse, where it does nothing
  like the disabled control. Cmd/Ctrl+, opens Settings. Held-key repeats do not repeat these commands; text-field
  focus remains usable and root popups own their focus. Hints use the platform modifier; the sidebar's New session row
  shows the shortcut. Windows and Linux retain native window chrome.
- Cmd/Ctrl+K and the sidebar's Search row (under New session, labelled with the shortcut) open the command palette: a
  search field over Commands (New session once projects load, reading Add project while there are none; Toggle sidebar
  while the window is wide enough to expand it; Settings; Go back; each with its shortcut; and Archived sessions and
  Pull requests, without one, which reach those pages while a narrow window hides the sidebar), every Project, then Sessions last,
  each with its project: before typing, the 20 newest active sessions of every project, whatever the sidebar list's
  filter, search and chip. The rows the sidebar's list has loaded show at once while one 20-row page request asks
  the bridge, whose answer then settles them; clearing a typed query brings that answer back at once. Typing narrows commands and projects by title words,
  bolding the matched letters. Typed session search covers every project's active sessions, whatever the sidebar
  list's filter, search and chip: matches among the loaded rows, and among those already shown, appear at once, and
  200 ms after the last keystroke the bridge's newest 20 matches replace them, usually only adding rows below; every
  word must occur in the title or the project's own name, as in the list's search. A highlight the user moved
  stays on its row when the answer lands, so Enter still picks it. Nothing matching reads "No matches" only once the bridge has answered; a failed search keeps
  the matches shown and is logged. On a bridge without session pages the palette lists and searches every loaded
  session instead. Signing out closes the palette with the cockpit. Up/Down move
  the highlight past headings, Enter or a click closes the palette and runs the pick, and Esc closes it. A session pick
  opens it; a project pick filters the sidebar's list to that project and brings a collapsed sidebar back to show it.
  The highlighted row is plainly visible in both themes: a clear grey in light, the sidebar's selected tint in dark.
  Hovering a row moves the same highlight. Commands and projects are those that stood when the palette opened. One
  command list in the shell drives both the palette and the shortcuts; page-only commands such as Mark as unread stay
  on their page.
- Right-click session menus on the sidebar's rows reuse the shared session action flows, and session title
  tooltips, selection, running/awaiting/unread signals and screen-reader actions remain usable at the
  sidebar's minimum width.
- Every anchored menu in the desktop app is a pointer menu, because the app installs the design system's
  pointer scope at its root: a tight rounded panel of 30-pixel rows, no dimmed window and no lifted row. A
  right-click drops the panel's top-left corner on the pointer and flips it above only when it does not fit
  below, springing out of the pointer either way (only fading in under reduced motion); a button press or the
  keyboard hangs the menu off its trigger as before. A row shows a shortcut only where the desktop registers a
  real binding for the same action. The phone installs no scope and keeps its long-press presentation.
- Session mutations use the existing action controller and a stable sidebar presentation
  context. Opening a session menu first retains its
  action owner even if reconciliation removes the row/group; dismissal releases it, while selection transfers to the
  confirmation or admitted operation lease. Mark-read, rename, archive and delete finish handling before disposal.
- `ProjectInventoryService` owns project loading, refresh, mutations, live projection and catalog/reconnect handling
  independently of its presentation Cubit. The cockpit owns one factory instance; consumer replacement replays current
  data without a second load. Optimistic changes and awaited results remain synchronously visible. Disposing the
  cockpit closes the owner and fences late project-state application/unseen seeding, not merely its adapter.
  Throttled activity refresh runs only while the home is current; returning from another page triggers
  one immediate read without recreating a Cubit. Both shells use the shared router's topmost-page observation.
- The scope's pure-Dart sessions window (`SessionWindowService`) owns the list's pages, live state and retry; the
  list's Cubit only combines it with the project inventory and the activity and unseen trackers, and the palette's
  `SessionSearchCubit` and the launch rows read the same window. The signed-in cockpit creates one window and
  disposes it on exit; a new signed-in scope starts empty. Flutter rebuilds dispatch no reads.
  A successful local project hide publishes the accepted post-hide inventory and fences older list responses. If a
  connection/reload has replaced loaded state before hide acceptance, one forced successor fetch replaces the
  superseded load and publishes its winning inventory; the window reloads for the changed project set.
  Live session/activity/unread events update loaded rows. Loaded rows remain visible during refresh and logged
  refresh failures, and the next reload or reconnect loads them again; live activity/unread and root lifecycle
  patches continue against that useful data. Session events that arrive during a load are re-applied over its
  answer. An answer for a key or computer the user has moved past is dropped. A first load that fails shows the
  Retry row, and Retry or a reconnect loads again.
- The sidebar is the only navigation pane. The home, archived sessions, new session, and detail
  are sibling main-pane routes. The sidebar's shared list is the only full list owner.
- The sidebar's Archived sessions row, and the palette's command, open the Archived sessions page over the
  current page in the main window, so nothing closes on the way in: the shared archived list across
  projects, read through the sidebar's shared project filter, with each row naming its project.
  A row opens its session read-only over Archived, so Cmd/Ctrl+[ returns to it; the page's close
  returns to the page it opened over, or home when there is none, and opening Archived while it is the top page
  does nothing. The row stays enabled while the computer is disconnected: the page then lists nothing, and the
  connection pill and the footer's recovery card say why.
- The sidebar's Pull requests row, and the palette's command, open the watched-PR list as a page over the main pane
  the same way, with a close button and pull-to-refresh; a row opens its session over the page, so back returns to
  the list ([pull request monitor](pull-request-monitor.md)).
- Hovering a list row, or moving keyboard focus into it, swaps its time for Mark read/unread and Archive
  without changing the row's height; an archived row offers no Archive.
- Every enabled control that acts on a click shows the hand cursor on hover, over its label too: buttons, icon
  buttons, chips, cards, menu items, list rows, tiles, switches, image previews and expand toggles. A disabled
  control, a read-only row, a scrim and blank space keep the arrow; selectable text shows the text cursor.
  Material defaults to the arrow on desktop, so the Prego theme and each custom tap target opt in.
- No page toolbar has a back arrow, so every toolbar starts its content at the same left edge.
  Cmd/Ctrl+[ returns a pushed page to its opener, including child-to-parent navigation, and does nothing
  on a page reached from the sidebar; New session reached directly goes back to the home. A session's title
  is its name; a subtask's title leads with a "Main session" crumb. Archived rows open
  read-only. New-session creation replaces its page with detail. Deleting or archiving the open session
  returns to the home.
- A session being archived is hidden from the sidebar and its chip
  counts for as long as its Undo window or its archive request is open, and returns if the archive is
  undone, refused or fails. Archiving the open session returns to the home. See
  `session-archiving-and-deletion.md`.
- The new session page uses the same toolbar, titled New session, above one
  centred column no wider than the session page's composer: the shared heading and project selector (see
  session-creation-and-options.md), the harness chooser, the input, then the New worktree / Current checkout chip and
  Refresh options. Toggling the chip moves nothing, and attach and "/" stay in place while typing. The column is centred in the pane, not anchored to the bottom, and scrolls as a whole when the pane is too short.
  Choosing another project moves the same composer there, keeping what it holds.
- The session page uses the same toolbar anatomy above the transcript, never over it. A subtask's "Main
  session" crumb and the title share one 16 pt line and baseline, the crumb medium and secondary, a slash
  between them, the title medium; the crumb returns to the session that started it (back to the kept parent
  page when it was opened from there). A root session's title stands alone. The amber awaiting glyph leads
  the title when a question or permission waits; a running session instead leads it with the turning
  sparkle, still under reduced motion. The title itself never shimmers. Beside the title, the project and harness read in small quiet text, and hide when
  under 80 points remain; no line sits under the title. A menu offers
  Mark as unread labelled with its shortcut, Rename, Archive, Archive keeping the worktree when the
  session has one, and Delete, the last four run by the same dispatcher as a row's menu. Session actions
  stay disabled until the page has the hydrated session, and work for child sessions and sessions opened
  directly. Mark unread always sends unread,
  whatever local state says, and returns to the home; Shift+Cmd/Ctrl+U does the same while focus is in the session page and is inert
  elsewhere. The transcript and the composer sit in two separately sized centred columns, the transcript
  about 960 pt wide and the composer, its pills and the needs-you cards about 760 pt, both centred in the
  same pane while the wheel and scrollbar keep the whole pane. A window too narrow for a column collapses
  that column's margin instead of clipping it. The transcript column stays narrow enough that a revealed
  timestamp gutter still fits inside the designed window; past that width the peek degrades to the phone's
  behaviour during the drag rather than breaking, and a settled label is never cut. The phone keeps its
  floating glass bar and one full-width transcript and composer.
- Side chats open in a panel that floats over the session page's trailing
  edge, 380 pt wide and full height under the toolbar, inset 12 pt from the toolbar, the window's edge and bottom. The composer's
  side-question button and an archived session's "Side chats (N)" link open it, where the phone opens its sheet. It
  slides in from the window's edge by transform with the sidebar's timing and curve; the transcript and composer
  neither move nor reflow, and the page around it keeps taking clicks, scrolls and typing. Opening moves the focus
  into the panel (its question field, or the panel itself when the chat is read-only). Its close button slides it
  out; Escape, with the focus anywhere in the session page, closes it at once, as keyboard toggles of the sidebar
  are answered, and hands the focus back to where it was. Reduced motion opens and closes it at once. Opening it
  again while it shows keeps its chat, except that a `/btw` question replaces it with a new chat asking it. Switching sessions closes it with the page that holds it; a page kept under
  a pushed subtask keeps its panel for the return. While it shows, the shell's connection pill sits
  clear of its leading edge, moving with the panel's own slide (at once under reduced motion), so neither the
  pill nor the panel's close button loses a click. Where the window leaves the pill no room beside the panel, it
  heads for the page's middle instead, over the panel's top, so it stays fully on screen. There it can cover the
  panel's title and earlier-chats button while the connection is lost (a chosen trade-off); a soft drop shadow, in
  light and dark, keeps it reading as a layer on top, and fades and moves with it.
  A subtask page pushed over it takes the pill back
  to its place, and popping back hands it to the panel again.
- Home is the new-session composer alone, in the sidebar list's default project (its filter, else "No project",
  else the newest session's project), so returning from a session or restarting lands on that default again, as
  `session-creation-and-options.md` details: the project holds once it lands, another filter or a header pick moves
  it there with what it holds, a still-loading list keeps the loader up until the list names the project or it
  finishes loading, and with no default the shared "Choose a project" prompt shows instead; with no projects at
  all that gives way to Add project as the one next step; a bridge whose only project is "No project" still shows the composer, in
  "No project". After the bridge connects, the composer appears at its final layout at once, with the parts still
  loading shimmering in place, and its heading never moves as they fill in. A session started from home opens in its
  project. Loading projects is labelled and failures retry the shared inventory. A disconnected home branches on the
  computer being viewed: this computer's own bridge (or an unknown target) offers supervised recovery without CLI setup;
  another computer shows the phone's offline body instead: "<computer> is offline" (the generic "Bridge offline" until
  the list names it), its last-seen time when the list has one, a line on how to start the bridge on that computer
  (by its registered kind: open Sesori Desktop for desktop, start the bridge for the CLI, both when unknown), and the
  shared Other computers card, with no Start button. While the desktop is launching this computer's bridge (including a
  cold start) and has not reached it yet, this computer's offline bridge is a load: the home shows the same loader as
  any load and the sidebar list shows its loading skeleton, one skeleton from launch that hands off to the rows or the
  empty state like any load. After 10 s, "Still starting this computer's bridge…" fades in under the loader (at once
  with reduced motion) without moving it, and fades out the same way if the launch gives way to an ordinary load; a
  normal start never shows it, and no other load does. Recovery appears only once the supervisor leaves starting and
  running (a failed start, a stop, login required, contention), or a bridge the app had reached is lost (a crash restart
  stays disconnected); another computer's offline state shows immediately.
- The sidebar footer's computer row names the computer being viewed on every page: "This computer" for the local one,
  otherwise its name, with that computer's status dot. Its name and dot crossfade over 220 ms in place on a switch,
  moving nothing. Until the account's list names another viewed computer the row says "Computers", never "This
  computer". Its anchored menu lists the account's computers ("This computer" among them) and "Manage computers…"
  above this computer's bridge controls, and switches through the shared switch flow (source `menu`); an account
  whose only computer is this one gets the bridge controls alone. The command palette lists every other computer as
  "Switch to <computer>" with its online or last-seen state (source `command_palette`), which also serves a collapsed
  sidebar.
- The body fills the home pane from launch and cross-fades over 220 ms between the composer and the loader
  or another status page, as when a switch loads the next computer's projects and lands on its composer. Each kind
  of status page (the loader, a failure, recovery, offline) cross-fades into the next, while one whose own content
  changes, such as the slow-start line appearing under the
  loader, stays put. While the new computer's home project is still loading the loader holds, so it fades straight into
  the composer. Every body stays in place over the pane's one background, so nothing dims mid-fade; the swap is at once
  with reduced motion, and the body fading out takes no clicks, focus or announcements. The desktop starts on the stored
  pick, else this computer when its bridge id is known; a fresh install connects to the relay's default computer until
  its helper registers. Each sign-in pins this computer again when nothing is stored. The desktop follows this
  computer's supervised bridge when its id appears or changes (a fresh install, a new login, a re-registration) unless
  the user picked another computer in this sign-in; picking this computer, or signing out, ends that. The local bridge
  keeps running while another computer is viewed. The capability as a whole is in [multi-computer](multi-computer.md).
  Shared Prego text styles and Material themes resolve the bundled package font.
- Connection status floats over the main pane without changing its bounds, in its top-end corner under the toolbar
  band so it never covers the header's words.
  Reconnecting appears after the shared grace period; connection lost retains
  Reconnect until a reconnect starts, which clears it. Local desired Off, including cold-start/default Off before a user
  starts the bridge, suppresses bridge-offline copy—not relay recovery for
  clients using another bridge. So does launching this computer's bridge, until the app reaches it or the
  supervisor leaves starting and running. Recovery hides the pill with a
  short fade; reduced motion disables it. Departing content neither intercepts
  input nor remains in accessibility announcements.
- Popup alerts, such as Archived with its Undo, appear centred at the top of the window as on the phone, sized to
  their words up to the window's width less its 16-pixel insets, never in a corner. Under a pointer the card keeps its
  desktop surface, turns solid within its first 40 ms (under reduced motion it fades as on the phone), and keeps
  actions that wrap below a
  long title at its trailing edge.
- On this computer, the computer row exposes its supervised status through a dot and an
  accessible description; while another computer is viewed, that status stays in the row's menu. Takeover (another copy of this computer's own bridge, here or on a cloned machine;
  another computer never causes it), login, start failure and crash-give-up
  recovery lives in the sidebar footer. Long repair guidance scrolls within a
  bounded card whose icon sits centred on the message's first line, with its
  extra-small buttons below: Take over for takeover, Start bridge for login,
  Retry for a start failure, and for crash give-up only, Retry (primary alt)
  beside Open logs (tertiary). In dark mode none reads as disabled. Compact mode keeps the primary action and full tooltip. Open
  Logs is also available in the computer row's menu. Command locks still disable
  recovery mutations, and start failures do not offer nonexistent child logs.
- The canonical `/sessions` home receives startup via `/splash` redirect and
  anchors notification route stacks; returning home retains shared inventory
  refresh. No separate project grid competes with the sidebar.
- A root popup temporarily suspends the covered session's viewed/activity claim,
  even when its nested page and typed route remain current. Dismissal restores
  visibility without replacing the session controller, element or composer.
  Notification activation dismisses root popups before revealing its session:
  the same session retains its page and Back stack; another gets the typed stack.
- The computer row opens a flat, screen-clamped menu from the sidebar's footer
  without replacing the main pane. Below any computers, one quiet line with Local bridge, the
  sidebar's status dot and the process status precedes the actions. Start, Retry and Take
  Over are one solid button; Stop is a quiet row beside logs and configuration. A crashed helper offers Retry despite retained On intent. A
  displaced running helper also offers Stop without requiring takeover. Explicit
  Stop cannot become Start if the helper exits before dispatch. Busy states
  disable mutations, not diagnostics; Settings dismisses before opening.
  Outside click and Escape dismiss without an action. App Quit and startup
  preferences belong to application controls, not local bridge controls.
- Settings is a root modal, preserving the current route, session element and
  live composer. Sidebar/⌘, (Ctrl+, elsewhere) open General; the computer row's menu
  opens Bridge; every harness settings entry (the home and New session composers' notices, a session's harness
  notice) opens Bridge with its Harnesses page already open. All tabs and Close remain usable
  at 560 × 480, with independently scrollable tabs/content through 250% text scale and no scale reduction.
  A title-only line's natural height fits the toolbar without vertical clipping.
  Longer tab labels wrap while the tab rail itself scrolls.
  Pages draw no title bar: the tab rail names the page, and one small X at the
  top-right closes the window. A page pushed inside a tab (Bridge's Harnesses and Computers) names itself under
  its in-window Back, which fades back to the tab's own page; picking any tab leaves it. The Harnesses overview
  keeps pull-to-refresh. The selected tab uses the main sidebar's fill.
  Theme is a Light/Dark/System segmented control that drops below its label at
  large text sizes. Text size, under it, is a Small/Default/Large/Larger control (90/100/115/130%) that scales
  every text in the window, multiplied with the system's own text scaling; a pick applies at once and is restored
  before the first frame of the next launch. Cmd/Ctrl+= or + (Shift+= and the keypad's + too) steps it up,
  Cmd/Ctrl+- down, stopping at either end, and Cmd/Ctrl+0 returns to Default; they work while typing and do not
  repeat on a held key. On macOS the View menu lists Increase, Decrease and Reset Text Size with the same keys; a
  key press reaches only one of them. At Larger, sidebar rows and their loading placeholders, headings, menus and
  the composer's wide Send grow instead of clipping or overflowing, and a row's status
  shortens with an ellipsis only once it alone outgrows its line. Bridge's connected-bridge intro sits inside its section.
  Escape/outside dismiss;
  active text editing and owned dialogs retain their closer dismissal order.
- General contains appearance, launch-at-login, desktop app-update guidance and support/legal information.
  Desktop's composer always leads with text (the mic is an extra click-to-talk control), so General does not
  advertise an ineffective Voice/Text preference.
  Bridge distinguishes connected-bridge configuration from local
  status/logs. Its connected-bridge card leads with the same Harnesses row as the phone's Bridge settings, dimmed
  and disabled offline. Notifications exposes desktop attention, not mobile push options.
  Projects, after General, lists the cockpit's own project list with the shared Settings › Projects page
  (see `projects-and-sessions.md`); its folder browser opens over the settings window, which stays open. The
  Bridge tab has no Projects row, since the tab rail already names the page.
  Account owns supervised logout; failed logout stays open, and delayed success
  cannot pop the opener. External auth rejection also dismisses the root modal.
- One harness controller spans its overview/detail navigator inside the Bridge tab. Detail's Back returns to the
  overview and the overview's Back to Bridge, both inside the window; Close removes its dialogs without cancelling
  upstream auth. Account has no Back, and its title and Close do not duplicate it.
  Modal blur/dim respects Prego accessibility/quality policy; macOS uses dim
  rather than sampling native indicators. Reduced motion removes the fade.
- On macOS, home shows optional local-agent file-access guidance while the
  protected-file check is denied. Open System Settings is primary; Not now
  dismisses for this run without blocking project navigation. Bridge Settings
  retains an independently reachable This computer permission row. Focus updates
  its status; unsupported systems hide these controls and unknown is not denial.
- Sesori's page (`/sesori`, where launch, the route dispatcher's home and logout land) sits inside the cockpit
  shell beside the 1.x sidebar. Its toolbar band holds the open profile's name, a menu of the computer's profiles
  with what waits in each and New profile, with a dot while another profile waits, and the panel toggle. The
  profile's chat fills the middle; a profile switch cross-fades to the other chat. At the trailing edge a panel
  with tabs Questions and To-dos (named, with their counts) then Calendar, Agents and Pull requests (icons with
  tooltips) hosts the shared Sesori views; a tab is built on first visit and kept, and switching cross-fades. The
  Pull requests tab, last so it moves no other tab, shows only once the profile has a watched pull request; while
  selected it stays, saying so when the last one ends, and goes once the user leaves it. While a profile's list
  loads, the tab keeps the visibility it had; a failed first load keeps a tab already shown, so its Retry stays
  reachable, and adds none that wasn't. A selected tab carried into another profile, or restored at launch for a
  profile, that turns out to have no pull requests gives way to Questions. An agent's page opens
  inside the Agents tab, so the chat stays in view, and its Ask Sesori adds "About <name>: " to the visible
  composer and puts the caret at its end; the composer also takes the keyboard as the chat opens. A "Sesori talked
  with <agent>" fold in the chat, and each agent link of a several-agent fold, opens that agent's page on its
  Messages tab in the Agents tab, revealing a hidden panel; a page too narrow for the panel opens it over the chat
  instead. A card for answered pages opens the page, or the Questions tab when
  several or none are listed. The chat is the home, so its toolbar menu offers no Mark as unread and
  Shift+Cmd/Ctrl+U does nothing there.
- The panel mirrors the sidebar's edge and motion through the same resize handle and expansion animator: width
  defaults to 360 and clamps to 280–560, a drag saves once on release, clicking the edge hides it, a drag far past
  the minimum hides it from the width it reached and it reopens at the width the drag began from. Hiding slides
  the panel whole past the trailing edge while the chat's trailing edge follows it frame by frame; the connection
  pill moves aside with it. The toggle, Cmd-B and Option-Cmd-B (Ctrl+B and Ctrl+Alt+B elsewhere) hide and show it, with a dot on the
  toggle while hidden and questions or To-dos wait; picking a tab from elsewhere reveals it. A page narrower than
  the chat's 360 plus the panel's minimum hides the panel for the moment without changing the saved choice, and
  the toggle shows disabled. The panel's saved layout is its own: width, hidden and tab, with an unknown stored
  tab opening Questions.
- A routed page's text is selectable, as in desktop apps, and so is the text of a dialog, a sheet and the
  Settings window: one selection area per route, so Select All and Copy never reach a page hidden under the
  current one. A drag from a page's text selects it; a press elsewhere, as between rows, reaches what lies
  below, and a click on blank space clears the selection, the page's around it too when the click is in a
  Settings tab or between a transcript's messages. Copy keeps a line with a link chip whole. A disabled or loading button's label stays out of
  the selection, while a read-only notice card's text is selectable. The toolbar band's title, title detail and
  breadcrumb are not selectable, so a drag from anywhere in the band moves the window. Buttons, chips,
  tappable rows and text fields stay out of the selection and keep their clicks, and typing in a field clears
  the page's selection. The chat transcript, side chat, question page and file preview keep
  their own selection, apart from the page's; an area inside a page, such as a To-do's text, joins it. Wheel
  and trackpad scrolling, swipe actions and horizontal drags work as before. The sidebar is navigation, not
  selectable text.
- The saved layout is the sidebar's width and its collapse choice; a stored key the build does not know is
  ignored. Missing layout uses defaults. Failed reads/writes are logged; unavailable
  storage does not prevent navigation or in-memory layout changes.

## Coverage

These levels define required checks, not claims of completed verification.
Executed checks and outstanding native/live gaps are recorded in the step evidence.

| Level | Boundary / scope | Added checks |
|---|---|---|
| L1 | Client E2E; desktop; representative bridge | Sidebar, project opening, Bridge/Settings access. |
| L2 | Automated; no plugin | See [automated checks](#automated-checks-l2). |
| L3 | Client E2E; macOS; representative live bridge | See [live macOS checks](#live-macos-checks-l3). |
| L4 | Client E2E; Windows/Linux | Resize/collapse, native-window size changes, saved-layout restore. Text size from General and Ctrl+=/-/0: each step, nothing clipped at Larger, kept across a relaunch. |
| L5 | No additional coverage | Lower levels still apply. |

### Automated checks (L2)

- The sidebar resize handle's name on its own screen reader node, not on the window behind it.
- Optional file-access card/dismissal, narrow layout, local Settings statuses and unsupported omission.
- Project/no-project keyboard entry, nullable route-name propagation, platform modifiers, held-key repeat suppression,
  text-field/popup precedence, layout persistence, narrow-window no-op, and New session following the open
  project, else the sidebar's filter, else the most recent one.
- Modal tab/entry selection, keyboard entry, route/element/draft preservation, nested Back/Close,
  text-edit/dialog Escape order, logout failure/late completion/auth rejection, every tab and Close at minimum size
  with 100%/200%/250% text. Use packaged fonts for geometry checks; preserve the requested text scaler.
- Sidebar computer row naming the viewed computer on every page, crossfading in place on a switch, and switching from
  its menu; the bridge controls alone for a lone local computer; the palette listing the other computers; disconnected
  home for a remote target (offline
  body, its start line per bridge kind (desktop, CLI, unknown), other computers, no Start, also while this
  computer's bridge launches) versus
  this computer (supervised Start; the loader while its bridge launches, its still-starting line after 10 s,
  recovery once the start fails); the desktop target following a new or changed supervised bridge id unless
  another computer was picked in this sign-in; header and body agreeing on "this computer" before the
  supervised id is known.
- Root-popup activity visibility across nested navigators; notification popup dismissal,
  same-page/Back preservation, different-session replacement, readiness and logged-failure ordering.
- Popover scope/contextual actions, locks/live updates, explicit Stop intent, footer anchoring,
  outside/Escape dismissal, preserved main pane.
- Pointer dictation: the mic starts listening with the composer's geometry stable, Enter sends, Esc cancels, the
  pencil keeps the words, Stop stays on a running session, and a failed transcription offers Retry and Discard
  (`prompt_input_pointer_voice_test.dart`).
- Sidebar geometry open and hidden: flush with the window, main-pane offset, the edge handle and its absence while
  hidden; the toggle's fixed place on the lights' line and the room a page toolbar leaves it.
- Unified macOS title bar: the title bar style per platform, the toggle and word on the lights' line in both
  sidebar states, drag and double-click zoom on the band beside them, the top band's drag that leaves a jiggling click alone and fires once under a
  zooming region, the signed-out window moved from the app's root, logged host failures, the list's clipped
  highlights, and the native brightness pushed once per effective change, including a system switch.
- Pointer menus: no spotlight, the panel's corner on the pointer and its flip above it, its spring out of the
  pointer's corner on either side and fade alone under reduced motion, 30-pixel rows with the shortcut label, a
  button-opened menu still hung off its trigger, the touch presentation where no scope exists, and the desktop
  app installing the pointer scope.
- The sidebar's shared list across projects, a row opening its session in its own project, the filter
  narrowing the list and returning to All projects, and the Retry row (`desktop_cockpit_shell_test`).
- Connection grace, pill visibility, fixed content geometry, reduced motion, departing hit testing/semantics,
  sidebar recovery/actions/locks; no bridge-offline pill and a sidebar skeleton while this computer's bridge
  launches, the same skeleton element through the project load and its hand-off to the rows.
- The launch window (`local_bridge_startup_cubit_test`): opens on a cold start or one already under way, holds
  through Running and the relay's reconnect, ends on connecting to this computer or any failed, stopped or crashed
  supervisor state, does not reopen on a crash restart, ignores another computer as the target, and follows the
  id a fresh install registers.
- The session page toolbar above a centred transcript column wider than the centred composer's: a subtask's crumb,
  status slot and title styles and order, its "Main session" crumb returning to its parent
  (popping to the kept parent when opened from it, opening the parent otherwise), the sparkle leading
  the title only while the session runs, session actions disabled until the session is hydrated,
  Mark unread sending unread and leaving the page from the menu (which shows its shortcut) and from
  Shift+Cmd/Ctrl+U, and a menu without Mark as read.
- The side-chat panel (`desktop_session_detail_screen_test`): the composer's button slides it in to its place
  12 pt under the toolbar without moving the transcript, mid-slide and settled, with the question field focused and the
  page still taking clicks; the close button slides it out and ends its chat after the slide; Escape closes it at
  once from its field and from the page's composer, which keeps its focus; a session switch closes it; an archived
  session's link opens it read-only, and Escape closes it with no field focused; with the connection lost, the
  pill moves aside with the panel, never under it, and both Reconnect and the close button take their clicks; a
  subtask pushed over the open panel shows the pill in its place, and popping back puts it aside of the panel again.
  In a 560 pt window the pill moves to the middle with the panel's slide, stays on screen, and Reconnect and the close
  button both take their clicks.
- The command palette opened by Cmd/Ctrl+K and the Search row: recency order with project names, every
  project's sessions whatever the sidebar's filter, search and chip, filtering with No matches, Enter
  opening a session or filtering the sidebar to a project and bringing it back, Down skipping a heading,
  Esc, a command run from the palette and by its shortcut, Archived sessions run from the palette, and loaded
  matches shown at once with the bridge's added below them, before typing and for a typed query
  (`desktop_cockpit_shell_test`); loaded matches first,
  the bridge's answer 200 ms after the last keystroke, stale answers dropped, a failed search keeping the shown
  matches, the empty palette's newest sessions of every project whatever the sidebar's key, and local listing and
  search on a bridge without pages (`session_search_cubit_test`); a moved highlight kept when
  rows change for the same query (`prego_picker_search_list_test`).
- Cmd/Ctrl+[ popping a pushed page and doing nothing on a direct one; New session reached directly, Mark unread,
  and deleting or archiving the open session all returning to the home (`desktop_router_test`).
- The new session page: toolbar above a centred, width-capped column with room left below it, no project crumb,
  and the project selector reporting the chosen project (`desktop_new_session_screen_test`).
- The home composer after connect (`desktop_home_composer_layout_test`): its final geometry from the first frame,
  the harness pill, options row and worktree row shimmering in place from that frame, and the heading and composer
  unchanged while discovery, the project check and the options resolve; "No project" holding no worktree room; the
  retry taking the options' place; and the no-harness notice opening there as the composer folds away, the heading
  never stepping more than a few pixels a frame. A switch to "No project" folds the room it is left from the next
  frame, with no shimmer or row in it (`desktop_home_pane_test`).
- Flat typed route registration, archived read-only navigation,
  new-session replacement, home states, package-font resolution.
- Add project from the sidebar's empty New session row opening New session in the added project
  (`desktop_cockpit_shell_test`).
- The sidebar's Archived sessions row directly under Search, in Search's style, opening Archived
  (`desktop_cockpit_shell_test`); the cockpit's Archived opener pushing the page once over its opener, its rows
  opening read-only over it, and its close returning to the opener or, reached directly, home
  (`desktop_router_test`).
- Bridge's Harnesses row opening the page inside the tab and its Back returning to Bridge; the harness entry point
  landing on Bridge with Harnesses open, its overview refreshing on a pull (`desktop_settings_screens_test`),
  including from New session through the real router with its draft kept (`desktop_new_session_screen_test`).
  The home and session notices call the same router opener.
- Live inventory mutations, action-scope viewing isolation, invalidation/disposal. The sessions window keeps loaded
  rows through catalog/reconnect reloads and failures, re-applies session events that arrive during a load, drops
  superseded answers, and runs without a mounted Cubit (`session_window_service_test`). Verify adapter replay/retry,
  independent consumer close, one window per signed-in scope, and disposal on exit.
- Headless explicit refresh ordering, shared-instance factory parameters, completed failed winners,
  later owning reads, partial failure and useful diagnostic causes. Presentation covers keyboard
  activation, accessible busy/idle names, disabled states, useful-row retention and success/failure notices.
- Text size: the four steps, clamping at both ends, reset, menu commands and ordered writes
  (`desktop_text_size_cubit_test`); the stored size by name with a default for a missing, unknown or unreadable
  file (`desktop_instance_storage_test`); the root scaler multiplying the system's, the shortcuts with both
  modifiers and while typing (`desktop_text_size_scope_test`); the View menu's channel
  (`method_channel_desktop_app_menu_test`); the General row (`desktop_settings_screens_test`); pointer sidebar
  rows and headings at 130% with packaged fonts, a status too long for its line ellipsizing, and loading
  placeholders as tall as the rows and headings at 90%, 115% and 130% and under the accessibility line height and
  bold text (`session_list_desktop_text_size_test`); the desktop transcript at 14/20 beside the compact interface
  (`prego_theme_data_test`) with headings at the phone's sizes (`markdown_styles_test`); a Send label widened by
  text size or letter spacing widening the voice group (`prompt_input_pointer_voice_test`).
- Width clamp, anchored overshoot/reversal at both bounds, admitted drag-end/cancel persistence, click and drag-past-minimum collapse with the width it reopens at,
  intermediate collapse/restore frames with the panel sliding whole, both reduced-motion signals, temporary
  narrow-window mode, JSON round-trip with an unknown key ignored, storage failure fallback.
- Sesori's side panel: restoring width, hidden and tab beside the chat, a drag resizing as the pointer moves and
  saving once on release, a drag past the minimum hiding and the toggle restoring the width the drag began from,
  the toggle sliding the panel while the chat widens with it, a picked tab shown and saved, and a narrow page
  hiding it without changing the saved choice, and an agent's page opening in the panel with its Ask Sesori
  drafting into the chat and focusing it, the Pull requests tab coming once the profile has one and going once
  left after the last ends, a selected Pull requests tab giving way to Questions on a switch to a profile without
  any and when restored for one, and a talk in the chat opening the agent's page in a hidden panel or, on a narrow
  page, over the chat (`desktop_sesori_screen_test`); the Pull requests tab keeping its visibility while another
  profile's list loads, and a failed load keeping it only where it already showed, for its Retry
  (`sesori_pull_requests_cubit_test`); clamping, a restore that does not overwrite a pick made while it was
  pending, and failed reads and writes keeping the live layout (`desktop_side_panel_cubit_test`); the stored
  layout's round-trip (`desktop_instance_storage_test`).
- Pointer and selection: the hand over an enabled button and a tappable row, the arrow over a disabled button
  and a read-only row; a page area selecting text but not a button's, Material button's or row's label, their
  clicks still landing, a nested area joining it and Copy keeping the page's text around it in order, an
  island keeping its own selection and Cmd+C copying it after a held press, Cmd+A and Cmd+C, a right-click
  selecting a word, a blank click clearing the selection while a button click keeps it and a blank click in an
  island page or a transcript-like island clearing the page around it, Copy keeping a Text.rich line with an inline widget whole at any
  width, a disabled button's label staying out with no text cursor, wheel and trackpad
  scrolling, a horizontal drag keeping its drag, and a field taking focus and typing while clearing the
  selection (`prego_page_selection_and_cursor_test`); the window drag from the toolbar band and from its title
  under a page area, and a drag on page text selecting (`desktop_window_drag_area_test`); a session list
  heading's action and a session row showing the hand and staying out of a copy
  (`session_list_desktop_text_size_test`); the Calendar's chips showing the hand and still
  filtering, with its duties selectable and its chips not (`sesori_agents_views_test`); a question page in a
  page area keeping its own selection, links, options and fields (`question_page_screen_test`).

### Live macOS checks (L3)

- Hover the Calendar's label chips, a session row and a toolbar button: each shows the hand. Drag across a
  page's text and Copy it, then click blank space and see the selection clear; a click on a chip, button or row
  still acts, and the toolbar band, its title included, still drags the window. Select and copy text in
  Settings and in a dialog.

- Right-click menus on sidebar sessions and on list rows: they open at the pointer without
  dimming the window, flip near the window's bottom edge, highlight the hovered row, and close on an outside
  click or Escape.
- Fresh-account autostart, login-item registration, optional Full Disk Access grant/deny/focus-return
  and helper inheritance.
- Settings entries/tabs, native startup preference, dialog keyboard/backdrop/accessibility and retained composer.
- The computer row's menu: Start/Stop/Retry, Take Over versus Stop, logs and Settings.
- Viewing a remote computer from the sidebar's computer row while the local bridge keeps serving a phone, and the remote
  offline body when that computer's bridge stops.
- Relay drop/reconnect and intentional-Off presentation, sidebar recovery, resize feel, hover and selected rows.
- Archived from the sidebar: the page fades in over the open page with nothing closing first, a row opens
  read-only, Cmd/Ctrl+[ comes back, and the close returns to the opener.
- The side-chat panel on a live session: it slides in while the main turn streams with nothing in the transcript
  moving, a question and a follow-up are answered in it, the main chat scrolls and takes clicks beside it, Escape
  and its close button close it, and picking another session in the sidebar closes it.
- Sesori's page on a live bridge: dragging and clicking the panel's edge, hiding and showing it by the toggle and
  Option-Cmd-B while Sesori's reply streams with nothing in the chat jumping, switching profiles from the toolbar,
  opening an agent in the Agents tab and its Ask Sesori landing in the composer, a talk fold in the chat opening
  the agent's Messages tab in the panel, the Pull requests tab appearing after an agent watches its first pull
  request, and the panel's layout kept across a relaunch.
- The full-height sidebar in light and dark: the hairline edge, and its light following the pointer and tapering off.
  Dragging the edge in and out, clicking it, and dragging far past the minimum and releasing.
- Collapse and restore by the toggle and Cmd/Ctrl+B: the panel slides whole while
  the page widens or narrows with no jump in what it shows, and the toggle and word never move.
  The filter popover narrowing the list and back, and a project picked in the palette.
- The unified macOS title bar: the traffic lights, toggle and word sharing one line in both sidebar states,
  dragging by the band beside them, by a page toolbar and by the top of the login screen,
  double-click zoom, full screen in and out with no bar over the content, a highlighted row scrolled under the list's
  top, and the chrome's brightness under light, dark and System, including a system appearance switch after a forced
  value. Windows and Linux keep native chrome.
- Text size from General, the shortcuts and the View menu: each step in the sidebar, a session page with tool
  rows and the sticky prompt, the composer and its pills, menus and Settings, nothing clipped at Larger, and the
  size kept across a relaunch with no jump on the first frame.
- Keyboard focus, compact tooltips, relaunch persistence, light/dark appearance,
  session-list navigation/actions on a live bridge, paging to the loader row and its Retry, palette typing
  against a bridge with many sessions, and native indicator scrolling/clipping
  through the list and menus.

## Failure Signals And Exploration

Audit rendered content as well as action availability: purpose, concise labels, grouping, scope and state-correct
primary actions. Inspect light/dark, open/hidden sidebar and minimum-window output with the actual packaged fonts.
Keep app preferences and updates in General, local supervision in This computer, and remote configuration distinct.
Synthetic rendering does not qualify native accessibility, compositing, keyboard handling or live bridge operations.

Look for overflow at minimum width, drag updates that stall or write per frame,
width jumping on reversal beyond a bound, automatic collapse overwriting user preferences, missing/stale
activity marks, a session row whose height changes with its metadata line, a harness glyph lit for a session that is
not working, duplicate project inventories or sessions windows, reads repeated on rebuild, a page that jumps while the
sidebar slides, a panel that squeezes its rows, a toggle that moves on collapse or sits over a toolbar's
content, a hidden sidebar's toggle without its amber dot while a session the list leaves out waits, a card-like
sidebar, a chip or composer action that shifts when toggled or typing, lost project context, a second session-list pane,
sidebar browsing clearing unread
state,
stale/missing session rows, a palette whose session rows jump or lose the highlight as the bridge answers, a
refresh reporting success from old retained data, an indicator settling before its
owning reads, duplicate refresh dispatch, unnamed icon controls, covered transcripts marked viewed,
notification opens stranded behind a popup, a popup alert in the window's corner,
Sesori's chat jumping as its panel slides, a panel tab losing its scroll or agent page on a tab switch,
an automatic narrow-page hide overwriting the panel's saved choice,
wrong session-action targets, or lost navigation after switching projects. Vary project-name lengths and
Unicode, window sizes, theme, and sidebar width; preserve any already-running
bridge during UI-only checks.

On home, watch for a session starting in a project other than the one picked, a draft following a project
reorder or lost on a new pick, the composer moving when a session elsewhere turns newest, a jump or flash of
the prompt while the list loads on launch, the composer building up part by part or its heading shifting
after the bridge connects, a Start button
offered for another computer, the computer row saying This computer while another computer is viewed, its name
jumping on a switch, or the desktop jumping back to
this computer after the user picked another one.

## Maintenance Sources

- `client/desktop/lib/core/widgets/desktop_cockpit_shell.dart`
- `client/desktop/lib/core/widgets/desktop_sidebar.dart`
- `client/desktop/lib/core/widgets/desktop_sidebar_expansion.dart`
- `client/desktop/lib/core/widgets/desktop_page_toolbar.dart`
- `client/desktop/lib/core/widgets/desktop_command_palette.dart`
- `client/module_app_ui/lib/src/features/session_list/all_sessions_list.dart`
- `client/module_core/lib/src/cubits/all_sessions/all_sessions_cubit.dart`
- `client/desktop/lib/core/widgets/desktop_window_drag_area.dart`
- `client/desktop/lib/core/widgets/desktop_window_brightness.dart`
- `client/desktop/lib/core/platform/flutter_window_host.dart`
- `client/desktop/macos/Runner/MainFlutterWindow.swift`
- `client/module_desktop_core/lib/src/foundation/platform/window_host.dart`
- `client/module_core/lib/src/services/session_list_refresh_service.dart`
- `client/module_core/lib/src/cubits/session_list/session_list_refresh_cubit.dart`
- `client/module_app_ui/lib/src/widgets/session_scope.dart`
- `client/desktop/lib/core/widgets/desktop_connection_pill.dart`
- `client/desktop/lib/core/widgets/desktop_bridge_recovery_card.dart`
- `client/desktop/lib/core/widgets/desktop_bridge_popover.dart`
- `client/desktop/lib/core/routing/desktop_router.dart`
- `client/module_prego/lib/components/prego_readable_selection_area.dart`
- `client/module_prego/lib/interactions/prego_tappable.dart`
- `client/module_prego/test/components/prego_page_selection_and_cursor_test.dart`
- `client/desktop/test/core/routing/desktop_router_test.dart`
- `client/module_app_ui/lib/src/features/session_list/archived_sessions_view.dart`
- `client/module_app_ui/lib/src/platform/go_router_route_dispatcher.dart`
- `client/module_app_ui/lib/src/features/session_detail/session_detail_activity_owner.dart`
- `client/desktop/lib/features/home/desktop_home_pane.dart`
- `client/desktop/lib/features/settings/desktop_settings_modal.dart`
- `client/desktop/test/features/settings/desktop_settings_screens_test.dart`
- `client/module_prego/lib/interactions/prego_interaction_scope.dart`
- `client/module_prego/lib/components/menus/prego_anchor_menu.dart`
- `client/module_prego/lib/components/menus/anchored_flat_panel.dart`
- `client/module_prego/test/components/prego_anchor_menu_test.dart`
- `client/module_prego/lib/components/navigation/prego_nav_title.dart`
- `client/module_prego/test/components/prego_nav_title_test.dart`
- `client/module_core/lib/src/services/session_window_service.dart`
- `client/module_core/lib/src/cubits/session_search/session_search_cubit.dart`
- `client/module_prego/lib/components/menus/prego_picker_search_list.dart`
- `client/module_desktop_core/lib/src/cubits/desktop_sidebar/desktop_sidebar_cubit.dart`
- `client/module_desktop_core/test/cubits/desktop_sidebar_cubit_test.dart`
- `client/desktop/test/core/widgets/desktop_cockpit_shell_test.dart`
- `client/desktop/lib/core/widgets/desktop_panel_resize_handle.dart`
- `client/desktop/lib/features/sesori/desktop_sesori_screen.dart`
- `client/desktop/lib/features/sesori/desktop_sesori_side_panel.dart`
- `client/desktop/test/features/sesori/desktop_sesori_screen_test.dart`
- `client/module_desktop_core/lib/src/cubits/desktop_side_panel/desktop_side_panel_cubit.dart`
- `client/module_desktop_core/test/cubits/desktop_side_panel_cubit_test.dart`
- `.plan/completed/desktop-ux/PLAN.md`
