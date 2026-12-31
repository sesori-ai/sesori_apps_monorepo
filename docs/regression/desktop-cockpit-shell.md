# Desktop Cockpit Shell

## Capability

The desktop app's signed-in shell. One routed page fills the window: Sesori's page (`/sesori`, where launch, the
route dispatcher's home and logout land), a new profile's first run (`/sesori/new-profile`), or a 1.x session page
opened from its notification. Around the page the shell keeps the title line's computer and Settings buttons, the
Cmd/Ctrl+K command palette, the connection pill and the bridge recovery card. Sesori's page holds the open profile's
chat in the middle and a resizable side panel at the trailing edge with Inbox, Calendar, Agents and, once
the profile has watched one, PRs. The views the panel hosts are described in
[Sesori questions and To-dos](sesori-questions-and-todos.md),
[Sesori agents and calendar](sesori-agents-and-calendar.md) and [Pull request monitor](pull-request-monitor.md); the
home's states and first run in
[Sesori home and first run](sesori-home-and-first-run.md).

## Required Behavior

### Window and title line

- macOS hides the native title bar and keeps its traffic lights; Windows and Linux keep their native chrome. The
  macOS runner gives the window an empty unified toolbar, so AppKit sets the lights lower and further in, and hides
  that toolbar in full screen (where AppKit would draw it as a bar over the content) and restores it on exit. The
  native minimum window is 560 × 480.
- The title line's controls sit after the traffic lights on macOS (near the window's start edge elsewhere), centred
  on the lights' line, and stay put on every page: the computer button, then Settings. Pages keep that corner clear
  (`DesktopTitleLineInset`), as wide as the computer's drawn name makes the controls (`DesktopTitleLineScope` measures
  it above the pages, so a page's toolbar moves with a switch or rename and never sits under the controls); a top bar drawn by a shared route, such as a file preview or a question page, clears it
  through `TopBarLeadingClearance`, and a route over the whole window, such as the image viewer, clears the traffic
  lights. The side panel's pages sit away from the corner and get no clearance.
- The computer button is the computer's glyph with a status dot (this computer's supervised bridge status, or
  another viewed computer's presence) and its name ("This computer" for the local one; "Computers" until the account's
  list names another viewed computer, never "This computer"), with a hand cursor. The name follows a switch and a
  rename, and is cut short with an ellipsis past a cap that grows with the window (100 points at the narrowest, 200 at
  most); the tooltip and screen-reader label give the full name and status. A new name (arriving, renamed, switched)
  slides the controls and the page's clearance together over 220 ms, at once under reduced motion; changes to the
  window's width cap or the text scale apply at once, so a live resize never trails the window's edge. The name is measured as drawn (bold text,
  spacing overrides) and its text scale stops at the app's Larger size, so it never clips the fixed title line. The dot's colour crossfades over 220 ms in
  place on a switch, at once under reduced motion.
- The computer button opens a flat menu: the account's computers ("This computer" among them) and Manage computers,
  which opens Settings' Computers page, switching through the shared switch flow (source `menu`), above this
  computer's bridge controls ([desktop bridge supervision](desktop-bridge-supervision.md)). An account whose only
  computer is this one gets the bridge controls alone. The bridge controls' Settings opens Settings on Bridge.
  A computer going online or offline while the menu is open changes its row in place; the order stays.
  Outside click and Escape dismiss without an action. Multi-computer behavior is in [multi-computer](multi-computer.md).
- Settings, with ⌘, (Ctrl+, elsewhere) in its tooltip, opens the Settings window on General.
  On macOS that window starts below the traffic lights at every window size.
- On macOS the window's top 54 points, the band a page toolbar fills, drag the window on every screen, the signed-out
  login included. A press becomes a drag only after travelling further than a click tolerates, so toolbar controls
  keep their clicks undelayed, and a text selection or a scrollbar still wins its own press. A double-click on the
  title line's corner zooms the window, as a title bar does; that strip sits below the controls, so it gets only the
  presses that miss them and never delays a button's tap.
- The native chrome follows the app's effective brightness (the in-app mode, or the system's while the app follows
  it), pushed once per change, including a system switch. On macOS this is app-wide, so the tray menu and native
  dialogs follow the in-app mode; the menu bar icon follows the menu bar.

### Sesori's page

- The page's toolbar band shows the open profile's name as a profile switcher once the chat is up, otherwise the
  plain title "Sesori", and the panel toggle at its trailing end while the chat shows. What the band shows fades over
  200 ms; the body cross-fades over 300 ms between its states (lost computer, loading, update required, load failed,
  first run, chat), at once under reduced motion.
- The profile switcher (tooltip "Profiles") opens a flat menu of the computer's profiles, the open one selected and
  each other one with its count of what waits, then New profile, which pushes `/sesori/new-profile`. A dot beside the
  name fades in while another profile waits. Picking another profile cross-fades to its chat over 220 ms; the chat
  fading out takes no clicks, says nothing to screen readers and no longer counts as seen.
- Sesori's chat is the shared session page without a toolbar of its own. On desktop its composer takes the keyboard
  as the chat opens and whenever text lands in it, with the caret at the end
  (`SesoriChatActions.composerTakesKeyboard`). It offers no Mark as unread: the chat is the home. The whole chat pane
  takes dropped files for its composer. A profile whose orchestrator is restarting shows a restarting status in the
  chat's place.
- `/sesori/new-profile` uses the page toolbar with a "Sesori" breadcrumb back and the title New profile above the
  new profile's first run; adding the profile returns to Sesori's page, which then shows its chat.

### Side panel

- The panel's tab strip names Inbox with its waiting count, pages and To-dos together (a narrow panel shortens the
  label rather than overflowing), then Calendar, Agents and PRs as icons with tooltips. PRs, last so it moves no other tab,
  shows only once the profile has a watched pull request; while selected it stays, saying so when the last one ends,
  and goes once the user leaves it. While a profile's list loads the tab keeps the visibility it had; a failed first
  load keeps a tab already shown, for its Retry, and adds none. A PRs tab carried into another profile, or restored
  at launch for a profile, that turns out to have none gives way to the Inbox without revealing a hidden panel.
- A tab is built on its first visit and kept, with its scroll and pages; switching cross-fades over 180 ms and the
  underline fades rather than jumping. Tabs not shown take no pointer, focus or screen reader.
- The Inbox tab's filter button opens its kind, agent and priority choices in a popover, which may reach
  over the chat in a narrow panel; Esc or a click beside it closes it without a change.
- An agent's page opens inside the Agents tab, and a To-do inside the Inbox tab, so the chat stays in view. A talk
  fold in the chat, a card for a To-do and a card for answered pages reach the panel: the agent's page, the
  To-do, or the page itself (the Inbox when several or none are listed), revealing a hidden panel. A profile
  switch takes the Inbox tab back to its list. The Agents tab's Sesori row gives the chat the keyboard.
- The panel's edge is its resize handle: a hairline with a resize cursor that lights near the pointer and tapers away
  about 110 points either way, in both themes, with its name ("Drag to resize, click to hide") on its own screen
  reader node. Width defaults to 360 and clamps to 280–560. A drag follows the global pointer from the starting width
  and saves once on release; a cancelled drag only commits the width it reached. A click on the edge hides the
  panel. Dragging more than 48 points past the minimum lights the whole edge, and releasing there hides the panel
  from the width it reached, without a jump; it reopens at the width the drag began from.
- The toggle (tooltip "Hide side panel"/"Show side panel" with ⌘B or Ctrl+B), Cmd/Ctrl+B and Option-Cmd+B
  (Ctrl+Alt+B elsewhere) hide and show the panel; held-key repeats do not repeat. A click slides the panel whole
  past the trailing edge in 180 ms and back in 200 ms while the chat's trailing edge follows it frame by frame; a
  shortcut or reduced motion answers at once. Hidden, the panel keeps its tabs and pages but leaves the focus order and
  the screen reader, and the toggle carries an amber dot while questions or To-dos wait. The connection pill moves
  aside with the panel.
- A page narrower than 640 points (the chat's 360 plus the panel's 280 minimum) hides the panel for the moment without
  changing the saved choice: the toggle shows disabled, the shortcuts do nothing, and widening restores the user's
  choice. A narrower page also shrinks a shown panel to leave the chat 360 points, keeping the saved width. While the
  panel is auto-hidden, an agent's page or a To-do opened from the chat opens over the chat instead, the agent's page
  clearing the title line.
- `DesktopSidePanelCubit` saves the panel's width, hidden state and tab; a stored tab this build does not know opens
  the Inbox, as do the Questions and To-dos tabs earlier builds stored. A restore still pending never overwrites a drag, toggle or tab pick made meanwhile. Failed reads and
  writes are logged and keep the live layout; missing layout uses the defaults.

### Lost bridge

- Sesori's page (once its first setup is behind this install; see
  [sesori-home-and-first-run.md](sesori-home-and-first-run.md)) opens straight into the chat shape until Sesori loads, then cross-fades into the live chat without
  moving: the placeholder (`SesoriChatPlaceholder`: composer and transcript column at their chat widths, shimmer rows)
  sits beside the side panel at its saved width, hidden state and tab (`DesktopSesoriPendingPanel`, whose tabs answer
  why they wait), with the panel toggle, resize and shortcuts working. The toolbar's profile switcher opens its menu;
  its New profile answers with the same reason as the composer instead of opening the new-profile page, until the chat
  is live. The title line's computer menu and Settings work throughout. A computer lost before the chat
  loads shows `DesktopDisconnectedStatus` centred inside that chat shape, the rows fading out, and a click on the
  composer answers "Your computer is offline. This works again once it's back." ("Sesori's chat is still loading."
  while loading). The shell keeps the recovery card off that page. A chat already loaded stays when the computer is
  lost; the connection pill and a recovery card docked under the chat say so. Another viewed computer shows "<computer> is offline"
  with its last-seen time when known, a line on how to start its bridge by its registered kind (open Sesori Desktop,
  start the command-line bridge, or both when unknown) and the Other computers card, with no Start. This computer
  shows supervised recovery: one reason and one next step (Start bridge; Retry after a failure; Take over when another
  copy owns it; Account settings beside Start for a signed-out bridge). While this computer's bridge launches and the
  app has not reached it, the chat's shimmer rows stay, and after 10 s "Still starting this computer's bridge…" fades
  in centred over them. Bodies cross-fade over 220 ms, also under reduced motion; the body leaving takes no
  clicks, focus or announcements. On macOS Sesori's page docks the optional file-access card (Open System Settings, Not
  now for this run); Settings › Bridge keeps the permission row. On this Mac's own first run the picker asks in its own line
  instead (wording pending the user's pick) and the docked card stays away; Not now there hides both for the run
  ([sesori-home-and-first-run.md](sesori-home-and-first-run.md)).
- On every other page the bridge recovery card docks under the page, never over it, so it never covers the composer:
  centred, at most 560 wide, its long guidance scrolling within 180 points. Take over for takeover, Start bridge for
  login required, Retry for a start failure, and Retry beside Open logs for crash give-up. Command locks disable its
  primary action; start failures offer no child logs. A bridge the user turned off gets no card, except under a chat
  with a message still waiting (queued, sending, failed or not yet in the transcript) on this computer: "This computer's
  bridge is off, so your message is waiting." with Start bridge, gone once the bridge starts. While a message is marked
  "Couldn't send", the text is "This computer's bridge is off. Start it, then retry your message." This card has the
  composer's edges, with its button beside the text when both fit and below it otherwise. Every card grows and fades in
  and out (`PregoMotion.standard`, none under reduced motion), here and under Sesori's kept chat, so the page above
  eases instead of jumping.
- The connection pill floats over the page's top-end corner under the toolbar band without changing the page's
  bounds, appears after the shared grace period, keeps Reconnect until a reconnect starts, and fades out on recovery
  (at once under reduced motion); departing content takes no input or announcements. Intentional Off, and this
  computer's bridge launching, suppress bridge-offline copy but not relay recovery. It keeps clear of a panel
  floating at the page's trailing edge (Sesori's panel, a session's side chats), moving with its slide; where the
  window leaves no room beside the panel it moves to the page's middle, over the panel's top, with a soft shadow.

### Command palette and shortcuts

- Cmd/Ctrl+K opens the palette: a search field hinted "Search commands, agents and profiles" over, each under its
  heading in this order: Commands (Settings (⌘, / Ctrl+,), Go back (⌘[ / Ctrl+[), and "Switch to <computer>" for each
  other computer with its online or last-seen state, source `command_palette`); then, while Sesori's chat is up,
  Panel (the side panel's tabs: Inbox, Calendar, Agents, and PRs only while that tab shows), Agents (the
  roster's agents, with their label) and Profiles (the computer's other profiles). It lists no sessions or projects,
  and no retired agents. Typing narrows by title words with the matched letters highlighted; a label starting with the
  query ranks first, then one with a word starting with it, then the rest, and each heading moves with its best match.
  Nothing matching reads "No matches". Up/Down move the highlight past the headings, Enter or a click closes the
  palette and runs the pick, Esc closes it, and signing out closes it. The entries are those that stood when it opened;
  the shell's commands also drive the shortcuts.
- A tab pick shows that tab, revealing a hidden panel; an agent pick opens its page on Work in the Agents tab, as
  a talk in the chat does; a profile pick opens that profile. On a page too narrow for the panel only Inbox is
  listed, and it, like an agent's page, opens over the chat. From a page pushed over Sesori's home, a pick
  goes back to the home first and acts once the pushed pages have left, so what it opens over the chat stays. Sesori's home and the Agents tab share one roster load.
- Go back acts as a system back: the page closes what it has open, such as its Prompts screen, before leaving; a
  pushed page returns to its opener; a page reached directly does nothing. It does not pop the panel's inner pages.
- Held-key repeats do not repeat commands; text fields stay usable and root popups own their focus. Escape first
  ends text editing or closes the right-click menu on text, otherwise dismisses only a popup route; pages are never
  left by Escape.

### 1.x session page

- A 1.x session page opens only from its notification (or a link inside such a page), over Sesori's page. Its toolbar
  leads with a "Sesori" breadcrumb back to Sesori's chat, or "Main session" for a subtask, which pops to the parent
  under it or else opens the parent; a loading page shows no breadcrumb until it knows. A fork returns to its origin
  the same way. The title sits beside the project and harness in quiet text, led by the amber waiting glyph or the
  turning sparkle. Its menu offers MCP and Past runs where they apply; with nothing to offer there is no More button.
- Notification activation dismisses root popups first; the same session keeps its page and Back stack, another gets
  the typed stack. A root popup suspends the covered session's viewed claim until it closes.
- The transcript and the composer sit in two centred columns, the transcript about 960 points and the composer, its
  pills and the needs-you cards about 760, while the wheel and scrollbar keep the whole pane; a narrow window
  collapses margins rather than clipping. A side chat opens in a panel floating over the page's trailing edge; see
  [side questions](side-questions.md). Escape closes it at once from anywhere in the page and hands the focus back; a
  subtask pushed over it returns the connection pill to its place, and popping back hands it to the panel again.

### Generic shell

- Main-pane pages cross-fade in 120 ms, at once under reduced motion; the title line's controls never move.
- Settings is a root modal that keeps the current route, page and live composer. Its tabs are General, Bridge,
  Notifications and Account; Bridge pushes Harnesses and Computers inside the window, under an in-window Back. Every
  harness settings entry opens Bridge with Harnesses open. All tabs and Close stay usable at 560 × 480 with text up to
  250%. Escape and an outside click dismiss after active text editing and owned dialogs.
- Text size in General is Small/Default/Large/Larger (90/100/115/130%), multiplied with the system's scaling, applied
  at once and restored before the first frame of the next launch. Cmd/Ctrl+= or + (and the keypad's +) steps up,
  Cmd/Ctrl+- down, stopping at either end, Cmd/Ctrl+0 resets; they work while typing and do not repeat on a held key.
  On macOS the View menu lists the same commands; a key press reaches only one of them.
- Pointer type and surfaces: light, small Satoshi with Medium the heaviest weight; the transcript reads at the phone's
  sizes (14/20 prose); overlay scrollbars; nested corners concentric. Every anchored menu is a flat pointer menu:
  30-point rows, no dimmed window, a right-click opening at the pointer and flipping above only when it does not fit.
  Popup alerts appear centred at the top of the window.
- Every enabled clickable control shows the hand cursor; disabled controls, read-only rows and blank space keep the
  arrow. A routed page's text is selectable, one selection area per route; controls stay out of the selection and
  keep their clicks, the toolbar band's title and breadcrumb are not selectable so the band still drags the window,
  and the chat transcript, side chat, question page and file preview keep their own selection.
- A pointer composer dictates by clicking the mic without changing its size ([voice input](voice-input.md)). A session
  pane takes dropped files only for a composer ready to take them; otherwise a drop gets a notice saying why.

## Regression Levels

| Level | Boundary | Plugins | Platforms | Added coverage |
|---|---|---|---|---|
| L1 Smoke | Client end to end | Representative | macOS | Launch lands on Sesori's page with the chat and panel; the computer button and Settings open. |
| L2 Routine | Automated | None | None | The owning suites listed below. |
| L3 Release | Client end to end | Representative | macOS | The live macOS checks listed below. |
| L4 Extended | Client end to end | Representative | Windows, Linux | Native chrome with the title-line controls near the window's edge; panel resize, hide and narrow-window hide; saved panel layout across a relaunch; Ctrl+K, Ctrl+B, Ctrl+Alt+B and Ctrl+=/-/0. |
| L5 Full | No additional coverage | Not included | Not included | No additional coverage. |

L2 automated coverage:

- Title line (`desktop_cockpit_shell_test`): the computer button naming the viewed computer on the line and in its
  tooltip, This computer with its bridge status, the name following a switch and a rename with the page's toolbar
  moving past it on a shared slide (at once under reduced motion), a window resize across the cap applying at once, bold text measured as drawn, a large text scale
  stopping at Larger with no clipping, a long name cut short with an ellipsis in the narrowest window clear of Settings and the page, no claim before the list names another, the dot crossfading (at once under reduced motion), the menu
  switching computers above the bridge controls and naming this computer, the lone computer's bridge controls alone,
  Bridge and Settings opening without replacing the page, Settings naming its shortcut, the macOS corner's
  double-click zoom with undelayed button taps, the controls clearing the traffic lights and a page toolbar clearing
  the controls, and the controls near the edge on other desktops. `top_bar_leading_clearance_test` for the clearance.
- Recovery and connection (`desktop_cockpit_shell_test`): the card docked under the page, absent on Sesori's home for
  a lost bridge and shown on every other page, command locks, takeover priority, crash give-up with logs, bundle
  repair guidance, the overscroll stretch; the pill's grace, unchanged content bounds, intentional Off, this
  computer's launch, and a departing pill letting content take the click.
- Command palette (`desktop_cockpit_shell_test`): filtering, keyboard picks, Esc and running commands; the other
  computers listed; the page's entries under their headings in order, best match first with its heading, going to
  Sesori's home first only from another page, and gone once released; `prego_picker_search_list_test` for the
  highlight.
- Sesori's page (`desktop_sesori_screen_test`): Try again reloading Sesori and a failed project list; a lost computer
  taking the page; the panel's restore, drag resize saved once on release, a drag past the minimum hiding it and the
  toggle reopening at the width it began from, the toggle sliding it while the chat widens, a picked tab saved, and the
  narrow-page hide keeping the saved choice; Cmd/Ctrl+B and Option-Cmd/Ctrl+Alt+B; the toggle's waiting dot; a
  profile switch not counting the leaving chat as seen; an agent's page in the panel; a talk opening the agent's page in a hidden panel; To-dos opening in the Inbox tab (also from another
  tab) and going back to the list on a profile switch; the PRs tab coming, opening and giving way to the Inbox; and
  a narrow page opening the agent's page and a To-do over the chat; the palette's page entries (the tabs, PRs only
  with pull requests, the roster's agents and the other profiles), each pick's effect, a hidden panel revealed, only
  Inbox on a narrow page, and none once the chat leaves.
- `desktop_side_panel_cubit_test`: restore with clamping, memory-only drags committed once, a drag's hide reopening at
  its start width, tab select and replace, a pending restore never overwriting a pick or drag, failed reads and writes;
  `desktop_instance_storage_test` for the stored layout; `sesori_pull_requests_cubit_test` for the PRs tab's
  visibility while loading and after a failed load.
- Lost bridge (`desktop_disconnected_status_test`): supervised Start, takeover, a signed-out bridge, the launch's 10 s
  line, remote offline bodies by bridge kind, cross-fades and the leaving body's input; `desktop_sesori_screen_test`
  for the launch placeholder, its cross-fade, a composer click answered and a loaded chat kept with the card docked;
  `local_bridge_startup_cubit_test` for the launch window.
- Routing (`desktop_router_test`): Sesori as the home, root popups over retained pages, notification opens keeping or
  replacing the stack, the 120 ms page fade, Cmd/Ctrl+[ on pushed and direct pages and closing what a page has open,
  Main session and fork returns, and the Sesori breadcrumb landing on Sesori's home.
- Session page and side chat (`desktop_session_detail_screen_test`); window drag and brightness
  (`desktop_window_drag_area_test`, `desktop_window_brightness_test`); Escape (`desktop_escape_dismissal_test`); drops
  (`desktop_pane_drop_target_test`); Settings (`desktop_settings_screens_test`); text size
  (`desktop_text_size_cubit_test`, `desktop_text_size_scope_test`, `method_channel_desktop_app_menu_test`); pointer
  menus (`prego_anchor_menu_test`); selection and cursor (`prego_page_selection_and_cursor_test`); pointer dictation
  (`prompt_input_pointer_voice_test`).

L3 live macOS checks, against a live bridge:

- Sesori's page: drag and click the panel's edge, hide and show it by the toggle, Cmd+B and Option-Cmd+B while
  Sesori's reply streams with nothing in the chat jumping; narrow the window below 640 points and back; switch
  profiles from the toolbar; open an agent in the Agents tab; open a To-do from a chat card; see the
  PRs tab appear after an agent watches its first pull request; relaunch and find the panel's layout kept.
- The title line in light and dark: the lights and both buttons on one line, the computer's name beside its glyph
  (cut short with an ellipsis in the minimum window), the computer menu's bridge controls and a switch to another
  computer and back, double-click zoom on the corner, dragging by the toolbar band and the login
  screen's top, full screen in and out with no bar over the content, and the chrome following a system appearance
  switch.
- Stop this computer's bridge from the computer menu with a loaded chat open: the chat stays with no card under it.
  Send a message: it waits, and the card with Start bridge docks under the composer, on Sesori's chat and on a 1.x
  session page. Start bridge: the card leaves and the message goes out by itself.
- Cmd+K: run Settings, Go back and a computer switch from the palette; type an agent's, a profile's and a tab's name
  and open each, also from a 1.x session page.
- Text size from General, the shortcuts and the View menu: the chat, the panel, menus and Settings, nothing clipped at
  Larger, kept across a relaunch with no jump on the first frame.
- Hover a panel tab, a Calendar chip and a toolbar button for the hand; select and copy a page's text, then click
  blank space to clear it; right-click menus open at the pointer without dimming the window.

## Exploration Guidance

Vary window width around 640 points and the minimum window, panel width at both bounds, light and dark, reduced
motion, text size, profile names of different lengths and Unicode, the number of computers on the account, and which
tab is selected when a profile switches or the app relaunches, and computer names from short to very long. Toggle the panel by click and by keyboard while the
chat streams. Preserve any already-running bridge during UI-only checks.

## Failure Signals

- The chat jumps or reflows as the panel slides, or a panel tab loses its scroll or agent page on a tab switch.
- An automatic narrow-page hide overwrites the panel's saved choice, or the toggle stays enabled while auto-hidden.
- A drag writes the layout every frame, or the width jumps when reversing past a bound.
- The PRs tab appears for a profile with no pull requests, vanishes while selected, or moves another tab.
- The title line's controls move between pages, overlap a page's toolbar content, or sit under the traffic lights.
- The computer button says This computer while another computer is viewed, or its tooltip names the wrong status.
- The computer's name keeps an old computer's name after a switch or rename, wraps, overflows without an ellipsis,
  or pushes Settings or the page's toolbar under the controls.
- The recovery card covers the composer, or shows on Sesori's page while the in-chat status already explains the lost bridge.
- The palette lists sessions or stale commands, or a pick runs before the palette closes.
- The palette lacks the roster's agents on its first open, lists the open profile or a tab the page cannot show, or a
  pick from another page acts on a Sesori home out of view.
- The connection pill sits under the panel or loses its click.
- A popup alert in the window's corner, unnamed icon controls, or a hidden panel still reachable by Tab.

## Known Limitations

- The panel toggle has no command-palette entry, and the palette lists no retired agents and no New profile.
- The palette's page entries come from Sesori's chat, so a page reached directly (not pushed over the home) has none.
- Cmd/Ctrl+[ does not pop an agent page or To-do opened inside the panel.
- A 1.x session page is reachable only from its notification or a transcript link (handoffs, sub-agent rows); there is
  no list of sessions on desktop.
- For v1.16 apps only, the bridge keeps the 1.x session-list, rename, pin, archive, delete, seen and profile-less
  pull-request routes (CLEANUP.md); this app no longer calls them.

## Sources

- `client/desktop/lib/core/widgets/desktop_cockpit_shell.dart`
- `client/desktop/lib/core/widgets/desktop_title_line.dart`
- `client/desktop/lib/core/widgets/desktop_command_palette.dart`
- `client/desktop/lib/core/widgets/desktop_bridge_recovery_card.dart`
- `client/desktop/lib/core/widgets/desktop_bridge_popover.dart`
- `client/desktop/lib/core/widgets/desktop_panel_resize_handle.dart`
- `client/desktop/lib/core/widgets/desktop_expansion.dart`
- `client/desktop/lib/core/widgets/desktop_page_toolbar.dart`
- `client/desktop/lib/core/widgets/desktop_connection_pill.dart`
- `client/desktop/lib/core/widgets/desktop_connection_pill_slot.dart`
- `client/desktop/lib/core/widgets/desktop_window_drag_area.dart`
- `client/desktop/lib/core/widgets/desktop_window_brightness.dart`
- `client/desktop/lib/core/widgets/desktop_escape_dismissal.dart`
- `client/desktop/lib/core/widgets/desktop_pane_drop_target.dart`
- `client/desktop/lib/core/widgets/desktop_text_size_scope.dart`
- `client/desktop/lib/core/widgets/desktop_transcript_width.dart`
- `client/desktop/lib/core/routing/desktop_router.dart`
- `client/desktop/lib/app.dart`
- `client/desktop/macos/Runner/MainFlutterWindow.swift`
- `client/desktop/lib/features/sesori/desktop_sesori_screen.dart`
- `client/desktop/lib/features/sesori/desktop_sesori_side_panel.dart`
- `client/desktop/lib/features/sesori/desktop_disconnected_status.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_chat_placeholder.dart`
- `client/desktop/lib/features/sesori/desktop_file_access_card.dart`
- `client/desktop/lib/features/sessions/desktop_session_detail_screen.dart`
- `client/desktop/lib/features/sessions/desktop_side_chat_panel.dart`
- `client/desktop/lib/features/settings/desktop_settings_modal.dart`
- `client/module_desktop_core/lib/src/cubits/desktop_side_panel/desktop_side_panel_cubit.dart`
- `client/module_desktop_core/lib/src/foundation/desktop_side_panel_layout.dart`
- `client/module_desktop_core/lib/src/services/window_bounds_service.dart`
- `client/module_app_ui/lib/src/widgets/top_bar_leading_clearance.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_chat_actions.dart`
- `client/desktop/test/core/widgets/desktop_cockpit_shell_test.dart`
- `client/desktop/test/features/sesori/desktop_sesori_screen_test.dart`
- `client/desktop/test/features/sesori/desktop_disconnected_status_test.dart`
- `client/desktop/test/features/sessions/desktop_session_detail_screen_test.dart`
- `client/desktop/test/core/routing/desktop_router_test.dart`
- `client/module_desktop_core/test/cubits/desktop_side_panel_cubit_test.dart`
- `.plan/completed/sesori-pivot/TRACKER.md` rows 23, 25, 29, 30 and 31
