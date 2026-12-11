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
[desktop-cockpit-shell.md](desktop-cockpit-shell.md). The Questions and To-dos tabs are in
[sesori-questions-and-todos.md](sesori-questions-and-todos.md), Agents, the agent page and Calendar in
[sesori-agents-and-calendar.md](sesori-agents-and-calendar.md), and the PRs tab in
[pull-request-monitor.md](pull-request-monitor.md).

## Required Behavior

### Computer states

- No computer connected wins over every other state. With no computer ever registered it shows the connect checklist;
  otherwise the offline page for the selected computer (see [account-and-onboarding.md](account-and-onboarding.md) and
  [bridge-connectivity.md](bridge-connectivity.md)). The computer switcher and Settings sit at the top, below the
  status bar, the connection banner does not show, and pulling down reconnects.
- Until the computer answers: "Waiting for your computer…". Reconnecting to the same computer keeps what it showed;
  another computer, or none, starts over.
- A bridge whose major version is below 2, or unreadable, gets "Update Sesori on this computer", naming its version,
  and How to update opens the bridge update sheet (desktop steps for a bridge Sesori Desktop bundles, command-line
  steps otherwise). The app does not call `GET /sesori` on it. `2.0.0-internal.<build>` passes. Once the same
  computer reconnects with an updated bridge, Sesori loads.
- A failed first load shows "Couldn't load Sesori from your computer." with Try again, which reloads Sesori and a
  failed project list. A failed reload keeps the Sesori already shown.
- Loading, update and failure show the computer switcher and Settings in a header, so a phone can move to another
  computer from there.

### First run

- A computer with no profile shows "Meet Sesori" with the eligible harnesses under "Found on this computer". An
  available one reads Ready with Use. One that cannot start says why, from the bridge's reason: Needs sign-in, Not
  installed, Needs an update, "Installing, try again when it finishes", "Can't run on this computer", Failed to start,
  "Restarting, try again shortly" or Turned off; an unknown reason, or a bridge that sends none, reads Not set up. Its
  action is Sign in › for Needs sign-in and How › otherwise; both open harness settings as a modal and reload Sesori
  when it closes, and the same reason shows again right after a refused Use. With no eligible harness: "No AI on this computer can run Sesori yet."
  and Set up an AI. A Settings link sits under the list.
- Under the list, the footer states the locked 2.0 privacy wording: "Sesori doesn't collect or store your session
  histories. The AI providers you choose process what your agents send them." No copy says "nothing leaves your
  computer".
- Use sets Sesori up on that harness with a first profile named "Main" (`POST /sesori/setup`, waiting up to 180 s).
  The button spins; another Use or How tap meanwhile answers "Sesori is starting on <harness>. Wait for it to finish
  first." Success opens the chat, which shows the "Sesori now runs on <harness>" divider as the brief arrives.
- A failure reads "Couldn't start Sesori on <harness>. Try again or pick another." under the list, and Sesori reloads:
  a profile the bridge kept before a later step failed opens its chat instead of offering a setup the bridge would
  refuse. A failure from a pick the screen no longer shows (after a reconnect) is dropped.
- The bridge refuses a setup on a computer already set up, and a new profile before setup, with 409; a blank name or
  a harness that cannot serve Sesori's tools with 400; a harness that cannot start a session now with 409.

### Chat shell

- The header reads "Sesori · <profile> ▾" (it opens the Profiles sheet), then Agents, Calendar, the computer button
  and Settings. Agents, or an agent page, closing onto the chat with Ask Sesori, and Settings closing the same way,
  select the Chat tab.
- A floating glass tab bar holds Chat, Questions and To-dos, and PRs once the profile has watched a pull request.
  PRs stays while selected, even after its last pull request ends, and goes once the user leaves it or another
  profile without any opens. The bar adds or removes PRs only once nothing touches it for a moment.
- Questions badges the pending question pages and To-dos the open To-dos (99+ above 99); a badge floats over its icon
  and never moves the labels. Screen readers hear "<tab>, <count> waiting". Counts load from `GET /inbox?profile=` when
  the chat opens, on each profile switch and on every connect (count events are not replayed), and follow the
  `sesori.inbox.counts` events for the open profile. A count event that lands while a load is in flight wins. A failed
  load leaves the tabs without badges until the next event or connect.
- Chat is the orchestrator's session detail without its own header, full width. Every tab stays built, so the chat
  keeps its scroll and draft across tabs; the chat counts as seen only while its tab shows. The composer does not take
  the keyboard on open or when text lands in it, and its options pill has no slash-command action: Sesori takes
  requests in words (the picker code stays for ordinary sessions). Agent links in the chat open the agent page. The chat's cards and
  folded agent talk (check-ins, duties, `dutyScriptFailing`, answered pages, shared-skill Undo) are in
  [session-turns.md](session-turns.md); in this shell an answered-pages card opens its page or the Questions tab.
- A profile whose `orchestrator` is null shows "Sesori is restarting…" with "Sesori's chat comes back when the bridge
  on your computer starts again." in place of the chat; the other tabs still work. At its next start the bridge
  gives it a new orchestrator on the profile's harness, and the chat shows "Sesori restarted on <harness>". While that
  harness is unavailable or cannot carry Sesori's tools, or the new orchestrator fails to start, the bridge logs it,
  the profile stays restarting, and it tries again at the following start.

### Profiles

- The Profiles sheet lists the computer's profiles oldest first. Each row shows its name and "Sesori alone" or
  "Sesori + N agents · N skills"; the open one says Open, the others carry a badge of waiting questions plus To-dos.
  The badges start from `GET /sesori`'s `openCount` and follow count events for any profile until the next connect,
  which reloads them. "+ New profile" ("A fresh Sesori with no agents, skills or duties") and a footer follow.
- A dot on the ▾ says another profile has something waiting; it never moves the title.
- Tapping another profile closes the sheet and opens it: the header name and the chat cross-fade, counts, Questions,
  To-dos and PRs reload for it. Tapping the open profile only closes the sheet. The open profile is remembered per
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
| L2 Routine | Automated: `sesori_profile_service_test` (version gate, open profile per computer and across restarts, reconnects, superseded answers, load failures, `setUp` and `addProfile` including kept profiles, a connection dropped before the answer and forgotten adds), `sesori_home_cubit_test`, `profile_switcher_cubit_test`, `sesori_new_profile_cubit_test`, `inbox_repository_test`; widgets in `sesori_home_widgets_test` (tab bar badges and PRs tab, header, first run, profile sheet, new profile) and `sesori_home_screen_test` (header in failure states, Try again, disconnected page, PRs tab staying and leaving); bridge `sesori_setup_service_test` for setup, add, refusals, `GET /sesori` waiting for an add to store its profile, and orchestrator repair. |
| L3 Release | On a headless iOS simulator, every production plugin Sesori can run on: the first run on a computer without Sesori (`sesori_home_sim_test`), its busy and failed picks, the "now runs on" divider; Profiles (`sesori_profiles_sim_test`): add a profile, switch both ways and see counts, badges and the ▾ dot follow; a 1.x bridge's update page and its How to update sheet; a failed load and Try again; no computer ever paired, and a paired computer offline; badges updating live while another device files and answers items. |
| L4 Extended | Kill the bridge during setup, then restart it: the home loads the kept profile and "Sesori is restarting…" turns into the chat once the bridge starts. Kill it during a new profile, or drop the connection after Use and before the bridge answers (also right after Use, while a dormant harness is still starting, then reconnect quickly): the screen shows the failure, and once the app reconnects and the bridge lists the kept profile, that profile opens and the screen closes; tapping Use again before then shows the failure again, or opens the kept profile once a load has listed it, and the Profiles sheet shows no second one (see Known Limitations for a same-named profile added elsewhere meanwhile). Switch computers with different profiles and back; relaunch the app and check the remembered profile; reconnect after items changed while the app was away; very long profile names, the largest text size and reduced motion. |
| L5 Full | No additional coverage. |

## Exploration Guidance

Switch profiles while the chat streams, while the sheet's badges change and right after adding a profile. Tap Use on
two harnesses quickly, and open harness settings from How while nothing is set up, set one up there and come back.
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
- Tab badges are missing after a reconnect, count another profile's items, or move the labels.
- The ▾ dot or a sheet badge stays after the other profile's items are answered, or shows for the open profile.
- The chat loses its scroll or draft on a tab switch, or the keyboard rises when the chat opens.
- "Sesori is restarting…" stays after the bridge restarted, or blocks Questions and To-dos.
- The computer switcher or Settings cannot be reached from a loading, update, failed or disconnected home.
- A tap during a setup or on a blocked control goes unanswered.
- The first run's privacy note is missing, reworded, or says "nothing leaves your computer".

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
- `client/app/lib/features/sesori/onboarding/disconnected_computer_slivers.dart`
- `client/app/lib/features/session_detail/session_detail_screen.dart` (`SesoriChatSession`)
- `client/app/lib/core/routing/app_router.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_home_chrome.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_first_run_view.dart`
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
  `client/module_app_ui/test/features/sesori/sesori_home_widgets_test.dart`,
  `client/app/test/features/sesori/sesori_home_screen_test.dart`,
  `client/app/integration_test/sesori_home_sim_test.dart`, `client/app/integration_test/sesori_profiles_sim_test.dart`,
  `bridge/app/test/bridge/services/sesori_setup_service_test.dart`
- `.plan/completed/sesori-pivot/TRACKER.md` rows 17, 18, 18b, 19, 20 and 22 (22c)
