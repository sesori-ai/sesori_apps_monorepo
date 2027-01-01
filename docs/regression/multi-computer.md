# Multi-Computer

## Capability

One login across several computers. A person signs in once and runs a bridge on each computer they own (laptop,
workstation, remote server); every bridge stays connected at the same time. Each phone or desktop app works on one
computer at a time, its target, and can switch to any other. Switching never stops anything: sessions keep running on
the computer that hosts them. The product says "computer"; code and wire contracts keep the `bridge`/`bridgeId`
names, since a computer is represented by the bridge it runs. This document covers the capability end to end; the
area documents linked below own the detail.

## Required Behavior

- **Target and default.** The connection owns one target computer id per device, stored as a preference and cleared
  at logout ([client persistence](client-persistence.md)). The app names it in its relay `auth`, so reconnects and
  relaunches stay on the last pick; an offline target stays the target until the person switches, with no automatic
  jump, as long as the account still has it. With nothing stored, the relay serves the account's default computer, the most recently connected one, and
  the app adopts the id the relay reports without reconnecting. Older apps that name no computer get that default
  ([bridge connectivity](bridge-connectivity.md)).
- **Switch flow.** Every switch goes through one dispatcher: it closes everything open over Sesori's home, pages
  and popups alike and without asking them, replaces the route stack with the home, then
  records the pick and retargets the connection, so no deeper screen ever has its computer change underneath it. The
  previous computer's socket is detached first, its late answers are dropped, and its bridge-scoped caches reset.
  Sesori's home then loads Sesori on the new computer and reopens the profile last open there, else its oldest
  ([Sesori's home and first run](sesori-home-and-first-run.md)). Each switch reports `computer_switched` with its
  `source` (`menu`, `offline_screen`, `settings`, `computers_page`, `alert`, `notification`, `command_palette`) and
  whether the target was online, never a name or id
  ([analytics](analytics.md)). Picking the current computer in a menu only closes the menu.
- **Computer menu.** The computer button in the header of Sesori's home on the phone, a glyph whose corner dot reports
  the target computer's state, and the desktop title line's computer button, a glyph with a status dot whose tooltip
  names the computer and its state, open an anchored menu listing every computer of the account, most recently seen
  first (from the phone button, the current one first; that button also opens it while the app still works on a
  computer that was removed from the account, so another can be picked, and with no computer to list a tap answers
  with a short notice: still looking, follow the setup steps, tap "How to start it", or the list didn't load), with platform icon, name, online or last-seen state, and a
  check on the current one. A small dot centred on the state's line leads its grey words:
  green for "Online", and red for "Offline" or "Offline · last seen …", in the computer button's dot colours, in
  both themes. The dot is silent for screen readers, which read only the words. Each time a menu listing the
  computers opens, the app reads `GET /sesori` from every other online computer, one at a time, over a short-lived
  relay connection of its own pinned to that computer (its room key stays in memory); the main connection is
  untouched. An online computer other than the current one with questions or To-dos waiting across its profiles shows
  their total as a dark count badge before the check, which scales in when the read answers, also while the menu is
  open, and which screen readers read as "n waiting". The current computer, an offline one, one with nothing waiting
  and one whose read failed show no badge; a count stays from the last read until the next open. The Computers
  page rows and the Settings entry lead their presence with the same dot. From the
  Settings entry, from the desktop button while it lists computers, and from the phone button while the account has
  more than one computer, the menu
  ends in "Manage computers…" after a divider, which closes the menu and opens the Computers page; the offline
  card's menu has no such footer.
- **Computers page.** Lists every computer in menu order: platform icon, name, the hostname under a name of the
  user's own, presence, a check on the current one, and "This computer" on the desktop's own. Each row's "⋯" (or a
  desktop secondary click on the row) opens Switch, absent on the current computer, Rename… and Remove…. The "⋯" drops
  it just below itself, right edges aligned, above only when there is no room below; a secondary click drops it from
  the pointer. Either way it springs out of the "⋯" or the pointer toward the side it opens on, and only fades in
  under reduced motion. Switch goes
  through the dispatcher with source `computers_page`; on desktop the Settings window closes first. Rename… prefills
  the name; a blank field, exactly the hostname, or "Use hostname" (offered only under a name of the user's own)
  clears it. The row shows a spinner in place of its "⋯" while a rename or removal runs, and until it finishes
  Rename… and Remove… stay disabled on every row while Switch stays available; a renamed row changes in place
  everywhere the computer is named, and a failure shows a short error alert and leaves the row as it was. On the phone the page sits under
  Settings (from Sesori's home, Settings is pushed under it, so Back lands there); on desktop it is pushed inside the
  Settings Bridge tab, with a Back button that stays in the window.
- **Removing a computer.** Only an offline computer can be removed: an online one other than this computer shows
  Remove… disabled with "Quit Sesori on <name> to remove it". Remove… asks first ("Remove <name>? It disappears
  from every device. Starting Sesori on it signs it back in as a new computer.") with Cancel and a destructive
  Remove; there is no undo. The removal revokes it on the auth server (one the server no longer knows counts as
  removed), drops it from the shared list so its row closes with the list's removal animation while the rows above
  stay still, and reports `computer_managed` with `removed` ([analytics](analytics.md)). Removing the computer the
  app works on then switches to the most recently seen other computer, preferring an online one, through the same
  dispatcher with source `computers_page`, even when the page was closed meanwhile; on desktop the Settings window
  closes first. When no other computer remains, the app forgets it: Sesori's
  home goes back to the setup page, the computer button answers that no computer is connected yet, the Computers page
  says "No computer connected yet." (the phone adds "Connect your computer", which opens the setup page) as the last row
  closes, and the next computer set up on the account connects by itself, as on a first setup. A
  computer that came online while the confirmation was open is kept. Until the account's list has arrived the page
  shows a spinner, and after a failed first load "Couldn't load your computers" with Retry, never that there is no
  computer. On desktop, Remove… on
  "This computer" removes nothing: a dialog explains that the computer in use can't be removed and that turning off
  its bridge makes it unreachable from every device, this one included, with "Turn off bridge" (the bridge's own
  off control, hidden while the bridge is off or stopping) above Close.
- **A computer removed elsewhere.** When the app waits on an offline target and the auth server's fresh list no longer
  has it, the app leaves it by itself: Sesori's home opens on the most recently seen other computer, preferring an
  online one, or on the setup page when the account has none. An alert says once "“<name>” was removed from your
  account.", or "The computer you used was removed from your
  account." when no list named it since the app started; a removal made in this app shows none.
  Unsent words stay with the old computer's chat and never show in the next one's, and a running voice recording is
  dropped with its chat. This reports no `computer_switched`. A failed fetch or an
  older list never moves the app, and neither does a connected target or, on desktop, this computer's own bridge.
- **Offline view.** With the target offline, the screen names it ("<name> is offline", last seen), then an "Other
  computers" card with up to two online computers as one-tap switches, a "+ n others" row that opens the menu, or
  "No other computers online"; an account with one computer shows no card. The start command and help keep their
  place below ([Sesori's home and first run](sesori-home-and-first-run.md),
  [account and onboarding](account-and-onboarding.md)).
- **Settings.** The Bridge section opens with the current computer's entry, a card of its own on both apps that
  opens the same menu. It sits under the "Bridge" caption on the phone and "Connected bridge" on desktop. It appears
  only once the account's list names the current computer, with no empty card while that list loads; the rows
  below it apply to that computer only. The desktop Bridge tab shows the same entry and closes Settings before it
  switches ([account and onboarding](account-and-onboarding.md)).
- **Desktop.** The title line's computer button stays on every page and opens the same menu above this computer's bridge
  controls; the Cmd/Ctrl+K command palette lists the other computers. The desktop starts on the stored pick, else on
  this computer once its supervised bridge id is known, and follows that id when it appears or changes unless the user
  picked another computer in this sign-in. When that takes it off another computer, it returns to the home screen first,
  as a switch does. Viewing another computer leaves the local bridge running and serving other
  apps; that computer's offline body never offers Start ([desktop cockpit shell](desktop-cockpit-shell.md)).
- **Presence and linking.** The relay sends every app of the account `bridge_presence {bridgeId, online}` whenever
  any of its bridges connects or disconnects. The app applies it to the computer list at once, so the menu, the
  offline card, Settings and the desktop button update live, and refetches the list for a computer it does not know.
  A notice never changes the app's own connection state ([bridge connectivity](bridge-connectivity.md)). The relay
  replays no presence on connect, so every return to the relay, even one parked on an offline target, refetches the
  list for what was missed. A computer
  that newly joins the list while the app is open is announced once as "<name> is now linked" with a Switch action
  ([popup alerts](popup-alerts.md)).
- **Pushes.** Session pushes carry the id of the computer they came from; tapping one for another computer switches
  first, lands on Sesori's home, then opens the session over it on that computer. A push without an id opens on the
  current computer. Connection-status pushes from the auth server name the computer ("<name> is online", "<name> went
  offline"), and one computer's status push never replaces another's in the tray ([notifications](notifications.md)).
- **Relay pinning.** The relay keeps up to 10 bridges of an account connected at once. Each app reaches only the
  bridge it names (its pin), else the default; frames, broadcasts, and phone connect notices never cross to another
  bridge. A bridge with a different id never displaces another; a reconnect with the same id replaces the previous
  connection, which closes with `4007`. When the default changes, unpinned apps receive `bridge_connected` for the
  new default and re-key. `bridge_connected` and `bridge_disconnected` name the bridge.
- **Requests stay with their computer.** What the user starts on a screen is for the computer the screen was opened
  for. That computer is taken when the action starts, before any confirmation, wait or sign-in retry, and the app sends
  the request only while it works on it. Otherwise nothing is sent and the action's usual failure shows. This holds
  for settings and harness actions, secrets, MCP servers, connectors, profiles, a new chat and its first message,
  answers to a question page, everything done to a To-do, and pausing an agent, removing its worktrees or changing what
  it runs on. A file link opens the file of the computer its text is from: in the default app when that is this
  computer, else in the preview. Moving away and back, or a restart of the same computer's bridge, refuses nothing.
  A chat's permission and question cards follow the same rule: an answer that could not be sent leaves the card open
  and says so, and a queued message that could not be taken back is not shown as sent.
  So do Stop, retrying or editing a message, the approval mode, auto-continue, wake-ups, background commands, side
  chats and pull request watches. Each of them says so when it could not be sent, also Stop and Retry.
- **An open question page shows only on its computer.** Once the app is on another computer, a question page still
  open says it is no longer available, without waiting for that computer's answer. Back on its own computer it returns
  with its picks and texts, or offers to try again when it can't be read.
- **A check-in change lost to a switch says so.** A change to the check-in settings saves a moment after the last edit.
  Moving to another computer before that drops it, and a short alert over whatever is on screen says it couldn't be
  saved. A saved change, or none, shows nothing.
- **Unsent words wait for their computer.** A chat's queued messages are sent once its own computer is connected
  again, and a question page keeps its picks and texts. An added account's new name, a new account's name and an idle
  timeout that could not be saved show again when the same editor opens on the same computer, until they are saved,
  the user cancels the editor or signs out, or the app quits. A secret's value is never kept this way.
- **Stable identity.** Registration sends a host key, a salted SHA-256 of the operating system's machine identifier
  that never leaves the machine raw. The auth server first matches the stored bridge id, then the account's entry
  with the same host key, and only otherwise adds a computer, so a reinstall that lost its stored id brings back the
  same entry. A missing key matches nothing. The registered list carries each computer's platform and last reported
  status ([account and onboarding](account-and-onboarding.md)).
- **Per-computer keys.** Each computer has its own identity key in the auth server's directory, and the app checks a
  computer's signed `ready` against that computer's entry ([bridge connectivity](bridge-connectivity.md)). The app
  stores one room-key record per computer, `{bridgeId, identityKey, roomKey}`, written only after a verified signed
  exchange, and resumes only with the record of the computer it targets; switching to a computer without a record
  runs a fresh signed exchange. A reinstall that lost the bridge's data directory keeps the computer's entry (host key) but creates a new
  identity key and registers it before connecting; apps accept the changed key silently, with no notice. The waiting-count peek follows the same signed
  and legacy rules with its in-memory key, so it never has a stored record.

## Regression Levels

Plugin scope: Representative; one plugin runs Sesori on each computer, so its profiles show which computer answered.
Platforms: the iOS simulator and macOS desktop; Linux and Windows machine identifiers are proven by unit tests.

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated, no plugin: the owning suites for the stored target in relay `auth`, adoption without reconnect, retarget, bridge-scoped cache resets, the switch dispatcher returning to Sesori's home before it retargets, the profile remembered per computer, the computer list's presence overlay, the Computers page and its rename rules, the one-action-at-a-time lock, the replacement chosen after a removal (including a switch made while it ran), leaving a target gone from a freshly loaded list and only then, and a push for another computer switching before it opens the session; the waiting counts: the peek client (pinned bridge, in-memory key, closed after each read, offline and failure), the repository's sum across profiles, the cubit reading only other online computers one at a time with no second round while one runs and a failed read dropping its count, and the menu refreshing on open with a late count badging the right row and its "n waiting" label. |
| L2 Routine | Relay integration with two bridges and one app on one account: the app reaches only the computer it targets; with no target it reaches the most recently connected bridge; a presence notice for the other computer arrives and updates its status; a same-id restart replaces only its own connection; each bridge's `ready` carries its own `bridgeId` and identity key, and a `resume_ack` produced with the other computer's record is ignored. Headless bridge: deleting the stored bridge id and restarting registers into the same entry. |
| L3 Release | Client end to end on the iOS simulator with two computers: a switch from the menu, the offline card, Settings, and the linked-computer alert, each landing on Sesori's home on the new computer with none of the previous one's profile, chat or tabs; a relaunch staying on the last pick; the target stopping and starting with the offline screen and menu following live; the Computers page opened from "Manage computers…", switching from it, renaming a computer and clearing the name back to its hostname, and Back returning to Settings; with questions or To-dos waiting on the other computer, opening the menu badges its row with their total while the current computer shows none; Remove… disabled on an online computer, removing an offline one closing its row, and removing the viewed offline one moving to the next. Against a local relay and auth server: switching back and forth between two CLI bridges resumes each with its own record and re-keys only a computer that restarted; reinstalling one bridge (its `identity_key` file deleted, same machine) keeps its entry, registers a new key, and the app reconnects to it without a notice or error. macOS desktop: the title line's computer button and the palette's Switch commands, viewing the other computer while the local bridge keeps serving a phone, that computer's offline body without Start, the Computers page inside the Settings window with its in-window Back, and Remove… on "This computer" showing the explanation whose "Turn off bridge" stops the bridge and then hides. |
| L4 Extended | Relay integration with two apps pinned to different computers at once, an older app following the default and re-keying when a newer bridge connects, logout then sign-in starting without a stored target, a desktop fresh install moving to this computer once its helper registers, a relay drop during a switch, and the alternate client platform. Packaged or external: one real-device session push from the other computer opening that computer and the session, and status pushes naming each computer without replacing one another. |
| L5 Full | Store builds against the production relay and auth server; the 10-bridge cap with the eleventh refused; real Linux and Windows hosts re-registering into their entries after the bridge id file is deleted; a cloned machine image sharing a host key. Packaged or external. |

## Exploration Guidance

Vary how many computers the account has (one, two, more than three online), which are online, whether the target
is stored, local or remote, and where the switch starts. Switch while Sesori's home is loading, while a session is open,
while the target is offline, and just after a computer joins. Remove the target from another device while the app is
closed, on a deeper screen, and without a network. Restart a bridge with the same id, delete its id file,
and stop the default bridge while an unpinned app is connected. On desktop, alternate between viewing this computer
and another while a phone works on the local bridge. Switch while a confirmation, an editor or a question page is
open, then confirm; switch away and back, or restart the bridge, before answering; and queue a message in a chat whose
computer is not the connected one.

## Failure Signals

- An app reaching a computer other than its target, a reconnect or relaunch landing elsewhere, or one app's traffic,
  broadcasts or live events reaching a bridge or app on another computer.
- An action confirmed after a switch acting on the new computer or failing without a reason, or one refused although
  the app is back on the same computer.
- A queued message sent before its own computer is back, or typed text gone after a save that failed.
- An app stuck on the offline view for a computer the account no longer has, or one that leaves a computer the
  account still has.
- A switch leaving the previous computer's profile, chat, Questions, To-dos, PRs, activity or a pushed page on
  screen, the desktop computer button's tooltip keeping the old name, or a late answer from the previous computer
  repopulating the new one.
- A bridge with a different id displacing another, a same-id restart reading as offline to the other apps, or the
  app jumping to another computer on its own.
- The menu, offline card, Settings entry or desktop computer button disagreeing about which computer is current or
  whether it is online, or a presence notice changing the app's own connection state.
- A presence dot that disagrees with its words (green beside "Offline", red beside "Online"), shows grey, sits off
  its text's first line, or is read aloud as a second item.
- A waiting badge on the current or an offline computer, a count that disagrees with the other computer's questions
  and To-dos, reads that run in parallel or without the menu opening, or a count read that disturbs the app's own
  connection or stored key.
- A linked-computer alert at launch or sign-in, for the desktop's own computer, or for a status change.
- A tap on another computer's push opening the session on the current computer, or a push without a computer id
  switching computers.
- The desktop offering Start for another computer, stopping its local bridge while viewing another, or jumping back
  to this computer after the user picked another one.
- A reinstall on the same computer adding a duplicate entry, a raw machine identifier leaving the computer, or
  `computer_switched` carrying a computer name or id.
- Remove… removing an online computer or the desktop's own, removing without confirmation, the list jumping or
  rows above a removed one moving, a failed removal dropping the row, the app staying on a computer it just
  removed, the app waiting for a removed only computer after another was set up, or a removal overriding a switch the user made while it ran.
- A switch resuming with the previous computer's room key, a reinstalled computer that the app refuses or that
  raises a notice, a reinstall adding a second entry for its new key, or the peek storing a room key.
- A rename showing on the page but not in the menu, the desktop button's tooltip or Settings, a nickname hiding the
  hostname on the page, or "Use hostname" leaving the nickname in place.

## Known Limitations

- One computer at a time per app; there is no merged cross-computer list. Approving new computers from the phone is
  not part of this capability yet.
- A removed computer stays listed on the account's other devices until their next list fetch; removing it there
  again succeeds and drops it. Its bridge, once started again, signs in as a new computer. An online computer cannot be
  removed remotely.
- Online status comes from the auth server's last stored report plus the relay's presence notices. After a relay
  crash a computer can show online until its bridge reconnects, and an offline notice does not update "last seen"
  until the next fetch.
- An eleventh connected computer is refused with the account-full close, which the bridge treats as final; it stays
  offline until restarted after another computer disconnects.
- Cloned machine images share a machine identifier, so a fresh install on a clone joins the original's entry and
  the two displace each other. Hosts without a readable identifier keep one entry per install, and duplicates from
  installs before host keys existed are not merged.
- Desktop attention alerts carry no computer id and open on the computer being viewed.
- A computer's key change is silent, and any signed-in device of the account can replace any computer's key. All apps
  connected to one computer share that run's room key, so one of them could pose as the computer to another
  ([security](../SECURITY.md#what-stays-open)).
- If a reinstalled bridge's key registration fails, the directory still lists the old key, so apps refuse it with
  "Sesori couldn't connect securely to your computer." until the minute-spaced retry lands and the user taps
  Reconnect.
- Two CLI bridges on one machine share its machine id, so a two-computer run on one host needs the bridge's hidden
  test-only `--host-key-override` and a separate `--data-dir` for the second bridge.
- Connect and disconnect notices for two bridges changing at the same instant can reorder; a renamed computer keeps
  its old name in a status push sent within the offline debounce.

## Sources

- Client: `client/module_core/lib/src/capabilities/server_connection/connection_service.dart`,
  `capabilities/relay/target_bridge_storage.dart`, `services/selected_computer_service.dart`,
  `services/registered_bridges_service.dart`, `routing/computer_switch_dispatcher.dart`,
  `routing/notification_open_dispatcher.dart`, `cubits/computer_switcher/`, `cubits/bridge_identity/`,
  `cubits/linked_computer_alert/`, `cubits/computers/`; `client/module_app_ui/lib/src/widgets/computer_menu.dart`,
  `other_computers_card.dart`, `linked_computer_alerts.dart`, `features/settings/widgets/computer_settings_entry.dart`,
  `features/settings/computers_view.dart`; `client/desktop/lib/features/settings/desktop_settings_modal.dart`;
  `client/module_desktop_core/lib/src/orchestration/desktop_computer_target_orchestrator.dart`;
  `services/sesori_profile_service.dart`; `client/module_app_ui/lib/src/widgets/home_computer_button.dart`;
  `client/desktop/lib/core/widgets/desktop_title_line.dart`;
  `client/app/lib/features/sesori/onboarding/bridge_offline_view.dart`; and their tests.
- Bridge: `bridge/app/lib/src/auth/machine_id_api.dart`, `bridge_registration_repository.dart`,
  `bridge_identity_key_storage.dart`, `bridge_registration_service.dart`, and the push
  dispatcher and content builder with their tests.
- Shared contracts: `bridge_summary_test.dart`, `relay_notice_message_test.dart`, `notification_data_test.dart`.
- Relay (`sesori_relay_server`): `internal/relay/account_group.go`, `handler.go`, and their tests. Auth server
  (`sesori_auth_server`): `src/services/bridge-service.ts`, `src/services/bridge-state-tracker.ts`, and their tests.
- Plan: `.plan/completed/multi-computer/PLAN.md` (decisions D1–D16 and the regression matrix);
  `.plan/completed/computer-management/PLAN.md` (rename and remove, decisions D1–D9).
