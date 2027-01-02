# Sesori Home And First Run

## Capability

`/sesori` is the phone's signed-in home: splash and login both land there. It follows Sesori on the computer the app
works on and shows one of: the connect-a-computer page while no computer is connected, a loading, update-required or
load-failed status, the first run on a computer without Sesori, or the open profile's chat with its tabs. A profile
is one orchestrator (Sesori) with its own agents, skills, duties, questions and To-dos; the Profiles sheet switches
between a computer's profiles, and `/sesori/new-profile` adds one.

`SesoriProfileService` reads the computer from the connection status, loads `GET /sesori` on every connect and owns
the open profile; `SesoriHomeCubit`, `ProfileSwitcherCubit` and `SesoriNewProfileCubit` follow it. The bridge serves
`GET /sesori` (profiles oldest first, each with `openCount`, `agentCount`, `skillCount` and its `orchestrator`
session, plus the eligible harnesses), `POST /sesori/setup` (the first profile) and `POST /sesori/profiles` (a further,
empty profile). `GET /sesori` answers only once every setup or add the bridge already received has stored its profile
or refused, which can wait for a dormant harness to start, but never for the new orchestrator. The orchestrator's first-run brief and scan, and the `sesori.inbox.counts` event, are in
[sesori-mcp.md](sesori-mcp.md).

This document covers the phone. The desktop `/sesori` page and its side panel are in
[desktop-cockpit-shell.md](desktop-cockpit-shell.md). The Inbox tab is in
[sesori-questions-and-todos.md](sesori-questions-and-todos.md), Agents, the agent page and Calendar in
[sesori-agents-and-calendar.md](sesori-agents-and-calendar.md), and the PRs tab in
[pull-request-monitor.md](pull-request-monitor.md).

## Required Behavior

### Computer states

- A signed-in launch opens Sesori's chat at once, on phone and desktop, with no full-screen wait
  (`SesoriHomeSurface`). Until Sesori loads, the chat shows in place (`SesoriChatPlaceholder`): the header (titled
  Sesori), the tab bar on the phone and the composer keep their shape from the first frame, and shimmer rows fill the
  transcript; the live chat cross-fades in over them without moving the header, tab bar or composer. Taps on the
  composer, the tabs or the header's Agents and Calendar answer "Sesori's chat is still loading.". Profiles opens the
  profile sheet as ever; its New profile answers with the same reason, keeping the sheet, instead of opening the
  new-profile page. The computer switcher and Settings (and so sign-out) work from the first frame. A
  short landscape page clips the rows from the top rather than overflowing. The connection banner shows its usual
  states over the placeholder.
- While Sesori's first setup may still be ahead, that wait shows only the app's plain spinner instead: no chat
  placeholder, panel, panel toggle or docked Full Disk Access card, so a new user goes from sign-in to the setup without
  seeing the chat. It applies until Sesori's chat first opens on this install, signed in or not, so an install
  updated from 1.x is covered too; from then on it never shows again, not even after a sign-out (`SesoriSetupStore`).
  On the desktop it also covers this computer's own bridge starting, with the slow-start line under the spinner after
  10 s; a start that fails or stops shows the usual recovery. On the phone the computer switcher and Settings stay
  above it. An offline computer, a failed load and the connect checklist show as usual, and with no connection at all
  the chat's placeholder comes back under the connection banner.
- A registered computer that is offline shows in the same chat shape: the rows fade out and a centred status names the
  computer ("<name> is offline", last seen when known) with "Sesori's chat picks up here once it's back.", Try again
  (reconnects; spins and takes no second tap while it runs) and How to start it, a sheet with the start instructions,
  other online computers and help (see [bridge-connectivity.md](bridge-connectivity.md)). Taps on the composer, tabs
  and the header's Agents and Calendar answer "Your computer is offline. This works again once it's back.". The
  How to start it sheet closes when another computer is picked from it or the computer stops being offline. The
  desktop shows its lost-bridge status there instead (see [desktop-cockpit-shell.md](desktop-cockpit-shell.md)).
- While that computer restarts into an update this app asked for, also in an app reopened meanwhile, the status follows
  the restart instead: "<name> is restarting to update" with a spinner and no buttons, after 60 seconds "This is taking
  longer than usual" and after 5 minutes "<name> hasn't come back since the restart", both with Try again and How to
  start it. Each step cross-fades. The desktop shows the same for another computer (see
  [bridge-installation-and-updates.md](bridge-installation-and-updates.md)).
- A chat already loaded stays when the computer goes offline; the connection banner (the desktop's pill and docked
  recovery card) says so. Reconnecting to the same computer keeps what it showed; another computer, or none, starts
  over in the placeholder.
- With no computer ever registered the phone shows the connect checklist (see
  [account-and-onboarding.md](account-and-onboarding.md)) under the computer switcher and Settings, without the
  connection banner unless the computer refused the connection, and pulling down reconnects.
- A bridge whose major version is below 2, or unreadable, gets "Update Sesori on this computer", naming its version,
  and How to update opens the bridge update sheet (desktop steps for a bridge Sesori Desktop bundles, command-line
  steps otherwise). The app does not call `GET /sesori` on it. `2.0.0-internal.<build>` passes. Once the same
  computer reconnects with an updated bridge, Sesori loads.
- A failed first load shows "Couldn't load Sesori from your computer." with Try again inside the chat shape, which
  reloads Sesori and a failed project list. A failed reload keeps the Sesori already shown.
- Loading, offline, update and failure keep the computer switcher and Settings in reach, so a phone can move to
  another computer from there: in the chat's shape under its header (Settings in the three-dot menu), otherwise as
  two buttons, the computer and the Settings gear.

### First run

- A computer with no profile shows Sesori's first run: the presence ring at rest (80 pt, the size it has in the
  opening), "Hi, I'm Sesori.", and two lines that name the computer (from the paired bridge; "your computer" until its
  name is known). It enters on `PregoStagger`'s beats, as the opening does: the ring, then the greeting, then the two
  lines, then the choices with the failure line and the footer. Under reduced motion it all shows at once. What
  follows depends on what the computer has. Tools are ordered Claude Code, Codex, OpenCode, then the rest as the bridge lists them.
  - Nothing ready: "‹computer› is connected. To work there, I need an AI tool on it." The left card, the only one
    with a filled button, is "Best experience: Claude Code or Codex" with Set up. The right column holds OpenCode
    ("Free models, no account needed.", Set up ›; a Free tag where the column is wide) and "Other options" with the
    marks of up to four more tools and "N more AI tools". Under them: "Anything you pick installs on ‹computer› from
    here." When there are no other tools to list, the "Other options" card is hidden.
  - Installed but signed out (Claude Code or Codex first, never OpenCode, which keeps its card): the left card turns
    into that tool, labelled Found, "Installed. Sign in to start." and Sign in; the other best tool joins Other
    options.
  - One tool ready: "‹tool› is ready on ‹computer›." A single card ("Ready") with "Use ‹tool›"; the rest sit behind a
    quiet "Other options" line. No card names a plan or account: the bridge reports none, and a ready Codex may run
    on an API key.
  - Several ready: "N AI tools are ready on ‹computer›." A pick list with the first ready one selected (tagged Best
    when it is Claude Code or Codex) and "Use ‹tool›" for the selection; Use is never disabled. Then the quiet
    "Other options" line. A long list scrolls with the screen, so the last tool and Use stay reachable on a small
    phone.
- "Other options" opens a bottom sheet on the phone and a menu under its trigger on desktop, never a page: "Other AI
  tools" (the sheet header holds only this title; "Sesori sets up any of these on ‹computer›." opens the body, so
  the header keeps to one line at 1.5× and 2× text) lists every tool not on a card with its state: "Installed · needs sign-in" with a filled Sign in, "Not
  installed" with Install (OpenCode reads "Free models · Not installed"), or the bridge's reason (Installing, Needs an
  update, Can't run on this computer, Failed to start, Restarting, Turned off, or Not set up for an unknown or missing
  reason) with Set up. Every Set up, Sign in and Install closes the sheet or menu and opens the first setup (below) on
  that tool, as the OpenCode card and a signed-out tool's card do. A menu longer than its room fades out softly at its
  bottom edge while more tools follow, and shows the last one whole at the end. The best pick's Set up opens the choice between
  Claude Code and Codex.
- Under the choices, the footer states the locked 2.0 privacy wording: "Sesori doesn't collect or store your session
  histories. The AI providers you choose process what your agents send them." No copy says "nothing leaves your
  computer". A Settings link sits under it.
- The first setup installs a tool and signs in to it on the first run itself, in its column and under the same ring, on
  phone and desktop. A new user never needs Settings for Claude Code or Codex. Fixed requirement: installing Claude
  Code directly from Sesori, with Anthropic's official installer, stays here and on Claude Code's settings page, on
  phone and desktop. Never remove it, hide it or replace it with a command to copy. Each page names the computer:
  - **Choice**: "Claude Code or Codex?", Claude Code selected, "Install ‹tool›" (Sign in or Use once it is installed or
    ready), whose installer runs and whose terms apply, and Back.
  - **Installing**: "I'm installing ‹tool› on ‹computer›." Leaving the page doesn't stop it. The running install shows
    again after leaving, a restart or on another device, and is never started twice. Back shows only while another tool
    is ready. An installed tool skips this page.
  - **Sign-in**: "‹tool› is installed on ‹computer›." and Sign in, which starts the computer's sign-in as harness settings
    do. Claude Code opens Anthropic's page and takes the whole code it shows in one paste; coming back to the app lands
    on the same page with the sign-in still waiting. The empty code field has a paste button; an empty
    clipboard says so. A wrong or expired code, or an ended sign-in, says so under the field; "Open the page again" is
    then the main button, there is no Continue, and the new sign-in starts with an empty field. Codex, and Claude Code when
    its sign-in goes through the browser, open their page right away
    and offer "Open the page again" and "Use a code instead". That shows Codex's device code with "Copy code and open the
    page", and Claude Code's field for the pasted code. Cursor and Grok Build open their page right away and offer
    "Open the page again"; Grok Build also names the page's site, and 1.x shows the code to compare with the page.
  - **Cancelled**: a cancelled sign-in reads "The sign-in was cancelled, so nothing changed.", never as a failed one.
  - **Ready**: "‹tool› is ready on ‹computer›." for 1.5 s, then Sesori is set up on it and the first chat opens by itself,
    once.
  - **Failed**: "‹tool› didn't install on ‹computer›.", "Check ‹computer›'s internet connection." (or that the request
    didn't go through, when the computer refused it), Try again, the maker's install command for that computer (both commands while its platform is unknown), and Pick another tool. A
    bridge that can't install the tool shows only the command, with no failure text. While either page shows, the
    computer is checked every 4 s, so an install by hand goes on to the sign-in; the checks stop with the page
    and while the app is in the background, and start again when it returns.
  - **Update**: a Claude Code or Codex too old for the bridge reads "Update ‹tool› on ‹computer›." with the maker's
    command and the same checks.
  - **Can't start**: any other tool that is there and can't run stays on its page: "Turn on ‹tool›" for a turned-off
    one, otherwise what the computer says is wrong, if anything, and Try again. Both turn the tool on, check it again and
    start it. If that did not help, the page says so.
  - A computer that isn't connected shows the home's usual offline state, never a failed install. The page is back once
    the same computer is.
  - Only a tool the bridge doesn't let the app start opens its own settings page as a modal (phone:
    `/settings/harnesses/‹id›?back=opener`, whose Back and Close both return to the first run; desktop: the settings
    window on that tool's page, whose Back closes the window). Sesori reloads when settings close.
- On the macOS desktop, the first run opens on its own Full Disk Access screen **before the picker** while Sesori
  has no Full Disk Access, Not now wasn't pressed this run, no pick is getting ready, and the first run is confirmed
  to be this Mac's own bridge (the computer switcher's target and local ids match; another computer, or one not known
  yet, goes straight to the picker, since access granted here can't help it). It uses the first run's column and
  staggered reveal: an icon tile, "Keep agents going while you're away", the body "When an agent opens a protected
  folder, macOS asks on this Mac. If you're on your phone, nobody can answer, and the agent waits. Full Disk Access
  lets it carry on.", a card of numbered steps (below), the primary Open
  System Settings, the link Not now, and the note "You can turn it on later in Settings › Bridge."
  - The steps follow the macOS version. Below 27.3, or when it can't be read: "Open System Settings › Privacy &
    Security › Full Disk Access.", "Turn on Sesori. Not in the list? Press + and choose it. macOS may ask for your
    password.", "Come back here. Sesori notices on its own." From 27.3: the same first step, "Press + under the list
    and choose Sesori in Applications.", "Choose “Bypass System Protections”, confirm each item, then turn on Full Disk
    Access. The red warning is macOS's normal one for full access.", "Enter your password and come back here. Sesori
    notices on its own."
  - Not now goes to the picker for the rest of the run, and also hides the docked file-access card for the run.
  - Open System Settings fades in a small spinner with "Waiting for Full Disk Access. Sesori continues by itself once
    it's on." under it; the line's room is always kept, so nothing moves, and both buttons stay. While it shows, access
    is checked every 3 s, also while Sesori is in the background. The checks stop once access is on, on Not now, or
    when the screen goes away. The docked card's and Settings' own buttons start no such checks.
  - Access turned on this run (found by those checks, or when the window regains focus) turns the screen into a tick
    with "You're all set" and "Agents won't stop for folder prompts any more." for 1.5 s, then the picker opens without
    a click. When macOS quits and reopens Sesori instead, it opens past this screen. Reopened without access, the
    screen asks again, without the waiting line until the button is pressed.
  - A probe result of unknown or unsupported, and every platform other than macOS, go straight to the picker; a
    denied result arriving while the picker is up and no pick has started brings the screen in. Once a pick is getting
    ready the screen never replaces "Getting ‹tool› ready".
  - The picker no longer carries a Full Disk Access line, and the docked card never shows on the first run.
  - The phone asks nothing: access is given on the computer. Whatever the answer, setup works: the bridge checks Full
    Disk Access without a prompt when it starts the orchestrator and picks where Sesori looks for projects
    ([sesori-mcp.md](sesori-mcp.md)).
- Every control on the first run has a hit area of at least 44 pt, and on desktop the click cursor covers all of it.
- Use sets Sesori up on that harness with a first profile named "Main" (`POST /sesori/setup`, waiting up to 180 s).
  Meanwhile the ring waits (a comet travels round it; a still frame under reduced motion), and the choices fade out
  for "Getting ‹tool› ready on ‹computer›…" and "This can take a minute the first time." No spinner. Success opens
  the chat in its opening (below), under the "Sesori now runs on <harness>" divider as the brief arrives.
  When the harness fails before it reads the opening brief, the bridge answers after 30 s and the chat opens; the brief
  goes out once the harness works again.
- On the phone the first run lies on Halo's field (ink navy with a slow veil in dark, cool paper in light), status bar
  included, with the ring's light spilling onto the field where the ring sits. The ring sits one status-bar inset below
  the top, not two. When setup opens the chat, the first run and its ring fade out, the field settles over 1.4 s into
  the phone's page colour, the same grey the Inbox and every later start show, and the chat fades in over the last part of it, so it
  appears without a flash in either theme. The leaving first run keeps its place under the ring's light, and the chat
  takes no taps until it shows. Under reduced motion the ring leaves at once and the chat still dissolves in. Leaving
  that chat later fades it out in the usual 300 ms. A chat opened any other way has no field. Desktop keeps a plain
  page behind its first run.
- A failure brings the choices back with "Couldn't start Sesori on <harness>. Try again or pick another." under
  them, with the failed tool still selected so Use tries it again, and Sesori reloads: a profile the bridge kept before a later step failed opens its chat instead of offering a
  setup the bridge would refuse. A failure from a pick the screen no longer shows (after a reconnect) is dropped.
- The bridge refuses a setup on a computer already set up, and a new profile before setup, with 409; a blank name or
  a harness that cannot serve Sesori's tools with 400; a harness that cannot start a session now with 409.

### Opening

- A new orchestrator chat opens calmly (`SesoriOpening`): Sesori's ring sits centred (80 pt) above its first lines,
  only harness dividers and Sesori's own text show, and the lines arrive one at a time (lines already there when the
  opening shows are paced `PregoMotion.gentle` apart; under reduced motion each fades in over 300 ms with no lift).
  The lines are selectable and keep to the transcript's column in a wide desktop window. An error in the first turn
  shows the normal transcript.
- The ring speaks while Sesori's text streams: glow and colour only (a travelling sweep, a shimmer, colours azure →
  cyan → violet), never a change of shape or line width. Every streamed text part restarts a 500 ms hold, so short
  pauses never interrupt it; a chat that leaves mid-hold stops it. The docked ring speaks the same way. Light mode
  is softer than dark. Under reduced motion only the colours fade.
- The composer comes last: it shows once the first turn goes idle (with or without text), as soon as a one-tap card
  shows (even while the turn is still busy, so the card and the composer appear together), or after 7 s, whichever is
  first. A pointer or key on the hidden composer reveals it at once, and with a screen reader on it shows from the
  start, so no tap or keystroke is swallowed.
- The opening ends when the user acts: the first send, a tap on a one-tap card, or a page or To-do answer already in
  the chat. Each chat keeps a device-local done flag (`SesoriOpeningRepository`, `SesoriOpeningCubit`), so a chat
  answered only by taps never opens again; a chat already settled on its first state, or with older messages to load, is done at
  once.
- When it ends, the ring flies to the header and docks at 26 pt (`SesoriRingHost`, one ring that moves); under
  reduced motion it fades out and in. On the phone the docked ring stands before the title on Chat, Inbox and PRs, and
  the header keeps the dock's room, so the title never moves. A switch of tab or chat ends a flight at once; a ring
  out of view docks with no flight. On desktop the toolbar's dock opens with the flight for a chat whose opening still
  runs, and is open from the first frame for a done chat (`SesoriOpeningFlagsCubit`), so a return visit never moves the
  title.
- The typed composer's hint stays "Ask anything..." through everything Sesori writes first, and turns to "Follow up..."
  with the user's first message, sent or still waiting. Page answers don't count.
- Sesori's two first-run question pages (`SesoriInboxPage.opening`: `pastSessions`, then `offer`) show as one-tap cards
  right over the composer, until the user writes: the question, its body, the suggested answer as the one filled
  button and the rest behind "Other ideas" (unfolding in place; at once under reduced motion). A tap answers and
  ends the opening; the wait shows on the tapped answer; a failed send or open says so on the card ("That didn't reach
  Sesori. Tap your answer again." / "Couldn't open this question. Tap an answer to try again.") and the next tap
  retries. When Sesori changes the question while the card shows, the card shows the new one and "Sesori updated
  this question. Tap your answer." The card stays within the chat's height and scrolls. Any other page, an `unknown`
  marker, or a marked page
  that isn't one single-choice question stays in the Inbox; the last two are reported once per page.

### Chat shell

- The header reads "Sesori · <profile> ▾" (it opens the Profiles sheet) on one line, then two buttons: the computer
  button and three dots. The three dots open an anchored menu with an icon and a name per row: Agents, Calendar and
  Settings. "Sesori · Bakery" fits whole on a 320 px phone. Where the whole title doesn't fit, as with a long name or
  double text, the profile's name stands alone, cut with "…" only if even that is too long, and screen readers still
  hear the whole title. Agents closing onto
  the chat from its Sesori row selects the Chat tab.
- While the connected computer's Sesori Desktop has an update ready, the Settings gear's small muted dot shows on the
  three dots and on the menu's Settings row, also when the update becomes ready while the menu is open. Screen readers
  read the button as "More" ("More, a Sesori Desktop update is ready" with the dot) and each row by its name.
- With large text the menu widens up to the screen's margins and scrolls when it is taller than the screen; no name is
  cut.
- While the developer-only Omnio voice test is on, "Talk by voice" is the menu's first row.
- Where the buttons leave less than about three letters for the title, as in a narrow split-screen window with large
  text, the words give way as a whole: the ▾ stands alone, still opens Profiles and still reads the title to screen
  readers, with a tap area up to 44 px wide where the buttons leave it. The buttons keep their size and place, and
  nothing runs over.
- A floating glass tab bar holds Chat and Inbox, and PRs once the profile has watched a pull request.
  PRs stays while selected, even after its last pull request ends, and goes once the user leaves it or another
  profile without any opens. The bar adds or removes PRs only once nothing touches it for a moment.
- Where a foldable iPhone reserves a strip beside the page for its clock, the tab bar stands in it as a column of
  icons under the clock, with the same badge and VoiceOver names, and the page reaches down to the edge. Folding,
  unfolding or turning the phone keeps the open tab, its scroll and its draft. Other phones and iPads keep the bottom bar.
- Inbox badges its unread items (99+ above 99), or every pending question page and open To-do on a bridge that sends no
  unread count; the badge floats over its icon
  and never moves the labels. Screen readers hear "<tab>, <count> unread",
  or "waiting" on such a bridge. Counts load from `GET /inbox?profile=` when
  the chat opens, on each profile switch and on every connect (count events are not replayed), and follow the
  `sesori.inbox.counts` events for the open profile. A count event that lands while a load is in flight wins. A failed
  load leaves the tabs without badges until the next event or connect.
- An Inbox whose first load fails while the connection reconnects, or just before, such as on a return to the app,
  shows its spinner until the connect loads it. It shows "Couldn't load them from your computer." once the
  reconnect ends without the computer, and at once when a load fails while connected.
- Chat is the orchestrator's session detail without its own header, full width. Every tab stays built, so the chat
  keeps its scroll and draft across tabs; the chat counts as seen only while its tab shows. The composer does not take
  the keyboard on open or when text lands in it, and its options pill has no slash-command action: Sesori takes
  requests in words (the picker code stays for ordinary sessions). Agent links in the chat open the agent page. The chat's cards and
  folded agent talk (check-ins, duties, `dutyScriptFailing`, answered pages, shared-skill Undo) are in
  [session-turns.md](session-turns.md); in this shell an answered-pages card opens its page or the Inbox.
- A profile whose `orchestrator` is null shows "Sesori is restarting…" with "Sesori's chat comes back when the bridge
  on your computer starts again." in place of the chat; the other tabs still work. At its next start the bridge
  gives it a new orchestrator on the profile's harness, and the chat shows "Sesori restarted on <harness>". While that
  harness is unavailable or cannot carry Sesori's tools, or the new orchestrator fails to start, the bridge logs it,
  the profile stays restarting, and it tries again at the following start.
- Settings' "Sesori · <profile>" section shows "Sesori's AI" (harness, model, effort and account) and opens the AI
  sheet, where the user can move Sesori to another harness ([sesori-mcp.md](sesori-mcp.md)). After a move, from
  this device or another, the bridge sends `sesori.profiles.changed`, every connected app reloads `GET /sesori`, and
  the chat follows the orchestrator's new session, which opens with the "Moved to X" card
  ([session-turns.md](session-turns.md)). A bridge without `supportsOrchestratorHarness` answers the row's tap with
  "Update Sesori on your computer to change this".

### Profiles

- The Profiles sheet lists the computer's profiles oldest first. Each row shows its name and "Sesori alone" or
  "Sesori + N agents · N skills"; the open one says Open, the others carry a badge of waiting questions plus To-dos.
  The badges start from `GET /sesori`'s `openCount` and follow count events for any profile until the next connect,
  which reloads them. "+ New profile" ("A fresh Sesori with no agents, skills or duties") and a footer follow.
- A dot on the ▾ says another profile has something waiting; it never moves the title.
- Tapping another profile closes the sheet and opens it: the header name and the chat cross-fade, counts, the Inbox
  and PRs reload for it. Tapping the open profile only closes the sheet. The open profile is remembered per
  computer, across computer switches and app restarts; with none remembered, or one that is gone, the oldest opens.
- New profile closes the sheet first, then pushes `/sesori/new-profile`: a Name field (autofocused, required: "Name
  the profile first." and focus on a pick without one), the intro, the harness rows under "Sesori here thinks with"
  and a footer saying sign-ins are shared. Use adds the trimmed name on that harness (`POST /sesori/profiles`, up to
  180 s), then closes onto the new profile's chat. A failure shows on the picker. A failed add whose profile the
  bridge kept opens that profile and closes the screen, so a retry adds no second one. That holds when the connection
  drops before the bridge answers too: the screen shows the failure, and once the load after the reconnect lists a
  new profile with that name on that harness, it opens and the screen closes, even if a disconnect reset the picker
  meanwhile. A retry of the same name and harness reloads first and opens the kept profile instead of adding another;
  until a load after the failure succeeds, the retry shows the failure again rather than risk a second profile. The
  app forgets a failed add once a load that starts after the failure does not list it, or once its screen closes, so
  a same-named profile added elsewhere later never opens by itself. A profile added while the app switched to another
  computer opens once the app is back on the computer that added it. While Sesori is not ready on the
  computer the screen shows "Waiting for your computer…".

## Regression Levels

| Level | Additional coverage |
| --- | --- |
| L1 Smoke | Client end to end on a headless iOS simulator against a 2.0 bridge already set up, representative plugin: after login the home opens the open profile's chat, a prompt gets a reply, and Questions and To-dos switch and back. |
| L2 Routine | Automated: `sesori_profile_service_test` (version gate, open profile per computer and across restarts, reconnects, superseded answers, load failures, `setUp` and `addProfile` including kept profiles, a connection dropped before the answer and forgotten adds), `sesori_home_cubit_test`, `sesori_first_run_choice_test` (pick order, the found tool and the other options per case), `profile_switcher_cubit_test`, `sesori_new_profile_cubit_test`, `inbox_repository_test`; widgets in `sesori_home_widgets_test` (tab bar badges and PRs tab, header, profile sheet, new profile), `sesori_first_run_view_test` (each first-run case, the sheet and desktop menu, getting ready, a failed pick) and `sesori_home_surface_test` (which surface each home and computer state shows); `sesori_first_setup_cubit_test` (each step from what the computer reports, a running install never started again, the checks and when they stop) and `sesori_first_setup_view_test` (each page, the pasted code, the paste button, coming back to a waiting sign-in, a wrong code, a cancelled sign-in, an update by hand, a tool started from its page, the small phone at large text); `sesori_opening_test` (pacing, speaking hold, composer reveal and its taps, the end on a send, a card tap or an answer), `sesori_ring_host_test` (centred, flight, docked, tab and chat switches, reduced motion), `sesori_opening_cubit_test`, `sesori_opening_repository_test`, `sesori_opening_flags_cubit_test` and `sesori_opening_card_test` (which pages make a card, reported mismatches); the first run's paced reveal and file-access ask in `sesori_first_run_view_test`, and the ask only on this Mac's own first run in `desktop_sesori_screen_test`; `sesori_chat_placeholder_test` (composer under the rows from the first frame, a tap saying why, status cross-fade); `sesori_home_screen_test` (launch placeholder and its cross-fade to the chat, the first run's field and the hand-off into the first chat with and without reduced motion, the best pick's Set up opening the choice, a tool only its settings can fix opening them and Sesori reloading when they close, a lost computer showing as offline and not as a failed install, taps answered while loading or offline, offline status with Try again and How to start it, header in failure states, Try again, PRs tab staying and leaving); bridge `sesori_setup_service_test` for setup, add, refusals, `GET /sesori` waiting for an add to store its profile, and orchestrator repair. |
| L3 Release | On a headless iOS simulator, every production plugin Sesori can run on: the first run on a computer without Sesori (`sesori_home_sim_test`) in each case (nothing ready, signed out, one ready, several ready) in light and dark, the first setup from the choice to the first chat with Claude Code and with Codex, the Other options sheet, getting ready and a failed pick, the hand-off into the first chat without a flash in light, dark and reduced motion, the "now runs on" divider; the opening (ring centred and speaking, lines one at a time, composer last) in light, dark and reduced motion, the past-sessions and offer cards answered with one tap ("Other ideas" opened once), the ring docking on the first action and staying docked on return, a tap-only chat not reopening, typing before the composer faded in, and the "Show me an example" offer with no project found; Profiles (`sesori_profiles_sim_test`): add a profile, switch both ways and see counts, badges and the ▾ dot follow; a 1.x bridge's update page and its How to update sheet; launch with the bridge running (placeholder, then the chat cross-fading in) and stopped (offline status in the chat, Try again after starting it); a failed load and Try again; no computer ever paired; badges updating live while another device files and answers items. |
| L4 Extended | Kill the bridge during setup, then restart it: the home loads the kept profile and "Sesori is restarting…" turns into the chat once the bridge starts. Kill it during a new profile, or drop the connection after Use and before the bridge answers (also right after Use, while a dormant harness is still starting, then reconnect quickly): the screen shows the failure, and once the app reconnects and the bridge lists the kept profile, that profile opens and the screen closes; tapping Use again before then shows the failure again, or opens the kept profile once a load has listed it, and the Profiles sheet shows no second one (see Known Limitations for a same-named profile added elsewhere meanwhile). Switch computers with different profiles and back; relaunch the app and check the remembered profile; reconnect after items changed while the app was away; very long profile names, the largest text size and reduced motion. |
| L5 Full | No additional coverage. |

## Exploration Guidance

Switch profiles while the chat streams, while the sheet's badges change and right after adding a profile. Tap Use on
two harnesses quickly, and open harness settings from How while nothing is set up, set one up there and come back.
During an install, leave the app, reopen it and open it on a second phone. Send the app to the background on the code
page and come back.
Leave the PRs tab selected while its last pull request ends, then switch profiles. Turn the bridge off and on while
each status page shows. Pair the phone with a second computer that runs a 1.x bridge.

Setup: the first run needs a computer whose bridge has no profile; use a fresh dev account or bridge database rather
than deleting a real one. Two bridges signed in to the same account share a bridge id, so give each its own account.

## Failure Signals

- The home shows the first run on a computer that has a profile, or the chat of a profile other than the remembered
  or oldest one.
- A 1.x bridge shows anything other than the update page, or a 2.0 internal build is asked to update.
- A second tap during setup starts another setup, or a retry after a failed add creates a second profile.
- A failed reload replaces a loaded chat with the failure page, or a reconnect to the same computer flashes loading.
- A launch shows a full-screen wait or offline page, the header, tab bar or composer jumps when the chat arrives, or a
  loaded chat is replaced by the offline status when the computer drops.
- Tab badges are missing after a reconnect, count another profile's items, or move the labels.
- The ▾ dot or a sheet badge stays after the other profile's items are answered, or shows for the open profile.
- The chat loses its scroll or draft on a tab switch, or the keyboard rises when the chat opens.
- "Sesori is restarting…" stays after the bridge restarted, or blocks Questions and To-dos.
- The computer switcher or Settings cannot be reached from a loading, update, failed or offline home.
- A tap during a setup or on a blocked control goes unanswered.
- The first run's privacy note is missing, reworded, or says "nothing leaves your computer".
- The first run funnels to one tool when nothing is ready, shows two filled buttons, opens "Other options" as a full
  page, hides a ready tool behind it, or shows a bare spinner while getting ready.
- The first setup sends a user to Settings for Claude Code or Codex, starts a running install again, calls a cancelled
  sign-in failed, calls a lost computer a failed install, or opens the first chat twice.
- The opening greets again, shows the user's or tool rows before it ends, hides the composer past 7 s or under a
  shown card, or swallows a tap on it, or opens again in a chat the user already answered by taps.
- The ring changes shape while speaking, keeps speaking long after the text stopped, moves the header title when it
  docks, or flies on a tab or chat switch.
- A page other than the two first-run questions shows as a card, or a card tap goes unanswered.
- The first chat after setup flashes (a frame of the field's veil or a different surface colour around the chat), or
  the field stays veiled under the chat.

## Known Limitations

- Count events are not replayed; counts and profile badges catch up only by reloading on connect.
- Agent and skill counts in the sheet load with Sesori's state, so a new agent or skill shows at the next connect. A
  profile set up on another device also shows after the next connect.
- A profile without an orchestrator stays "Sesori is restarting…" until the bridge restarts.
- Profiles cannot be renamed, archived or deleted from the app.
- The bridge answers with no request id, so a profile kept from a dropped add is recognised by its name and harness
  plus an id the computer did not list before the add. If another device adds a profile with the same name and
  harness in that window, the app opens that one and closes the screen.
- The home header is a plain bar, not glass; the chat would have to scroll under a header whose height changes with
  the connection banner.
- The no-computer state is read from the 1.x project list's disconnected state rather than from Sesori's own state
  (tracked in `.plan/active/sesori-1x-removal/CLEANUP.md`).

## Sources

- `client/app/lib/features/sesori/sesori_home_screen.dart`
- `client/app/lib/features/sesori/sesori_new_profile_screen.dart`
- `client/app/lib/features/sesori/onboarding/connect_setup_slivers.dart`
- `client/module_core/lib/src/cubits/sesori_home/sesori_home_surface.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_chat_placeholder.dart`
- `client/app/lib/features/session_detail/session_detail_screen.dart` (`SesoriChatSession`)
- `client/app/lib/core/routing/app_router.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_home_chrome.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_first_run_view.dart`
- `client/module_core/lib/src/cubits/sesori_home/sesori_first_run_choice.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_first_setup_view.dart`
- `client/module_core/lib/src/cubits/sesori_home/sesori_first_setup_cubit.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_suggested_tool.dart`
- `client/app/lib/features/sesori/first_run_hand_off.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_opening.dart`,
  `client/module_app_ui/lib/src/features/sesori/sesori_opening_card.dart`,
  `client/module_app_ui/lib/src/features/sesori/sesori_ring_host.dart`
- `client/module_core/lib/src/cubits/sesori_home/sesori_opening_cubit.dart`,
  `client/module_core/lib/src/cubits/sesori_home/sesori_opening_flags_cubit.dart`,
  `client/module_core/lib/src/repositories/sesori_opening_repository.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_profile_sheet.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_new_profile_view.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_status_view.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_chat_actions.dart`
- `client/module_app_ui/lib/src/widgets/bridge_update_sheet.dart`
- `client/module_core/lib/src/services/sesori_profile_service.dart`
- `client/module_core/lib/src/repositories/open_sesori_profile_store.dart`
- `client/module_core/lib/src/repositories/inbox_repository.dart`
- `client/module_core/lib/src/cubits/sesori_home/sesori_home_cubit.dart`
- `client/module_core/lib/src/cubits/profile_switcher/profile_switcher_cubit.dart`
- `client/module_core/lib/src/cubits/sesori_new_profile/sesori_new_profile_cubit.dart`
- `shared/sesori_shared/lib/src/models/sesori/sesori_state.dart`
- `bridge/app/lib/src/services/sesori_setup_service.dart`
- `bridge/app/lib/src/routing/sesori_setup_refusal_response.dart`
- Tests: `client/module_core/test/services/sesori_profile_service_test.dart`,
  `client/module_core/test/cubits/sesori_home/sesori_home_cubit_test.dart`,
  `client/module_core/test/cubits/profile_switcher/profile_switcher_cubit_test.dart`,
  `client/module_core/test/cubits/sesori_new_profile/sesori_new_profile_cubit_test.dart`,
  `client/module_core/test/cubits/sesori_home/sesori_home_surface_test.dart`,
  `client/module_app_ui/test/features/sesori/sesori_home_widgets_test.dart`,
  `client/module_app_ui/test/features/sesori/sesori_chat_placeholder_test.dart`,
  `client/app/test/features/sesori/sesori_home_screen_test.dart`,
  `client/app/integration_test/sesori_home_sim_test.dart`, `client/app/integration_test/sesori_profiles_sim_test.dart`,
  `bridge/app/test/bridge/services/sesori_setup_service_test.dart`
- `.plan/completed/sesori-pivot/TRACKER.md` rows 17, 18, 18b, 19, 20 and 22 (22c)
- `.plan/completed/first-run-opening/TRACKER.md` steps 2–7 and 6c
