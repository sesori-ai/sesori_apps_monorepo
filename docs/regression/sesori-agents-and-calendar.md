# Sesori Agents And Calendar

## Capability

The open profile's agents and duties are visible, read-only, from Sesori's home. Agents lists Sesori and each agent
with its harness, what it is doing and its label, plus a row for Sesori's own work list. An agent's page shows its
work, duties (recurring and one-off) and watched pull requests, and its instructions and skills. Calendar is a day-by-day agenda of the next two weeks of duty fires, with script checks and switched-off duties listed apart. The user
changes none of this here: Sesori and its agents manage agents and duties through the bridge's tools (see
[Sesori MCP for agents](sesori-mcp.md)), and the user asks Sesori in the chat.

The phone opens Agents and Calendar from the three-dot menu in the header of Sesori's home (see
[Sesori home and first run](sesori-home-and-first-run.md)). On desktop they are tabs of the `/sesori` page's side
panel (see [Desktop cockpit shell](desktop-cockpit-shell.md)).

## Required Behavior

### Data and refresh

- The client reads `GET /agents?profile=<id>`, `GET /agents/:id/work`,
  `GET /agents/:id/skills` and `GET /calendar?profile=<id>`; their bridge contract is in
  [Sesori MCP for agents](sesori-mcp.md). An agent page also reads the profile's watched pull requests.
- Each screen follows the open profile: another profile opening clears it to loading and loads that profile's data
  (the Calendar's owner filter also goes back to "Sesori"). With no open profile nothing loads, and a load still
  in flight for the old profile never lands. An agent page left open when its profile closes shows "This agent is gone."
- Each screen loads again on every reconnect (changes made while the app was away are not replayed) and on pull to
  refresh. A failed first load shows a status page with Retry; a later failed refresh keeps the last data and shows an
  error popup, "Your computer didn't answer. Showing what loaded last." Only the newest load's outcome shows.
- Sesori's work list reads `GET /agents/:id/work` with the orchestrator's roster id, which `GET /sesori` carries as
  each profile's `orchestrator.agentId`. It loads again when a turn of Sesori ends, and when a new Sesori replaces the
  profile's orchestrator.
- The bridge sends `workList.changed` with the member's roster id whenever an item or subtask on its list is stored or
  deleted, by any path: a tool edit mid-turn, a duty, a merge carry-over or a wait that ends. Sesori's work list loads
  again on its own id, and an agent page reloads only its work on the agent's id; other ids are ignored. Older bridges
  never send it, so the lists then follow only turn ends, reconnects and pull to refresh.
- The bridge sends `sesori.profiles.changed` whenever a profile's roster is stored differently: an agent created,
  renamed, paused, resumed, moved or retired, by any path, and whenever an agent or Sesori ran out of allowance or into
  an error, came out of it, passed the reset or got another model. Agents and an agent's page load again on it, so an agent created in the middle
  of a long turn shows at once, on every connected device. It also loads again when a turn of Sesori or of one of its
  agents ends, which is all it follows on an older bridge.
- An agent page also loads again when a turn of that agent or of Sesori ends (Sesori's turns message and change a paused
  agent too). A pull request watch change reloads only its pull requests; a failure there keeps the shown ones.
- The Calendar does not reload on turn ends; a new or changed duty shows after a reconnect, a profile change or a pull
  to refresh.
- What an agent is doing comes live from its session's activity, not from the roster: idle, "working", or
  "working · N sub-tasks". The roster carries only the pause, which wins and names who paused: "paused by you",
  "paused by Sesori · <reason>" or "paused by itself · <reason>" (an older bridge's pause reads as the agent's own). A
  retired agent reads "retired", ahead of any pause or activity.
- In the place of "idle" only, the bridge can say why an agent can't work: "no allowance left · resets 18:30" (with the
  day when that is not today, without the reset when the harness gave none), "no allowance left for Opus · …" while only
  the agent's own model is used up, or "in an error" after a failed turn. It shows about a minute after the turn failed
  and goes when a turn ends well, the reset passes, or the agent moves to another login or a model with allowance.
  Sesori's own row shows only the used-up allowance. The state shows on the list and the agent's page, not in a chat's
  header. An older bridge sends nothing, so the row reads "idle".
- On an agent's page the state stands under the name in the bar, cut to one line. At text over 1.3x the bar shows only
  the name, and the state opens the page above the chips, in full and without the harness name, which the AI chip has.
- An agent's page has Stop while the agent runs a turn (stops it and its sub-agents, as Stop in a chat; the agent is
  not paused), Pause on an agent that is not paused, and Resume on a paused one, whoever paused it. Pause stops the
  running turn; a paused agent takes no messages from Sesori and starts no turn until resumed, and Sesori cannot
  resume an agent the user paused. A failed tap says so; an older bridge answers "Update your bridge to pause and
  resume agents." A retired agent has none of these.
- Stop on an agent's page returns what the user sent and the agent had not read to the message field of the agent's
  chat, above what was typed there, oldest first. Nothing is sent by itself. An open chat on this device gets it at
  once, with its images and files; a closed one shows the words when it opens. A message whose files the app no longer
  has keeps its row there when the app still holds that row. A refused stop moves nothing. Stop still stops the agent
  when the waiting messages can't be read within five seconds. A message the open chat has not sent yet waits for the
  stop. Failure signals: a message sent to a working agent is gone after Stop, or one sends by itself and starts the
  agent again.
- **Open chat**, beside the AI chip, opens the agent's own session (its chat), retired and paused agents included. It is
  the page's only way into that session.

### Agents list

- The first row is Sesori: its mark, its state's dot, "<state> · Orchestrator", the state "restarting" while it has no
  orchestrator session.
  Tapping it goes back to Sesori's chat.
- Under it, "Sesori's work list" ("What Sesori is doing and what's next") opens Sesori's own list on its own page
  (`/sesori/work` on the phone; inside the side panel's Agents tab on desktop).
- A small dot stands before the name of Sesori and each agent: green while working, amber while waiting for you, grey
  while idle or restarting, a grey ring while paused, an amber ring with no allowance left, red in an error. It never moves, and screen readers read only the word. The words
  "working", "waiting for you" and the two that say why an agent can't work are darker than the rest of their line. A long name cuts off after its dot.
- Each agent row, oldest first: initials, dot, name, then state, harness display name and, when it has an enabled
  scheduled duty, "next: <when>" for the earliest one ("working · 2 sub-tasks · Claude Code · next: Mon 08:15"). Script checks never count as a next fire. A label shows as a tag. When the
  calendar cannot be read, agents still list, without next fires.
- Agents Sesori retired list after them under a "Retired" heading, oldest first: initials, name, "retired · <harness>"
  and a chevron, with no dot, label or next fire. Tapping one opens its page, which still shows its work and skills. An agent merged into another lists here too. The heading is absent when none is retired.
- An agent Sesori moved to another profile leaves this profile's list at its next load and lists under the target
  profile; its duties show in that profile's Calendar.
- A footer says Sesori creates, retires and assigns agents.

### Agent page

- The title is the agent's name (the opener's name while loading), after the same dot as in the list, with
  "<state> · <harness>" under it, the state alone while the agent can't work. Tabs are
  Work and Skills; it opens on Work. There is no Messages tab and no Ask Sesori button: the user asks Sesori about an
  agent in Sesori's chat.
- Work: open items (name, summary, "N of M done" and their sub-tasks, selectable), then "Blocked · N": each blocked
  item's name, reason and, under "Waiting on", one line per wait: "PR #n", "“item” (agent)" (just "“item”" when the
  bridge no longer knows the agent), "To-do “…”", "Question “…”", "Until <when>", or "Something a newer app shows" for a
  kind this app doesn't know. An ended wait is checked; one that ended without being done (a PR closed without a merge,
  a deleted item) has a cross read out as "Not done", and one that ended in a way this app doesn't know an empty circle.
  A rejected page or a To-do the user can't do reads "· rejected" / "· can't do" with a cross, and the card then ends with "Sesori decides", as does a block with no
  waits. The card's text is selectable like an open item's, and it opens nothing. Then "Wake-ups": each wake-up the
  agent scheduled, soonest first, with its label and "<when>" plus "Repeats" / "Runs a command" when they apply, and a
  Cancel button. Cancel removes the row; when the bridge refuses or is unreachable the row stays and an alert says
  "Could not cancel the wake-up…". The list refreshes when the agent's or Sesori's turn ends, so a wake-up that fires
  or one the agent schedules shows up then. A current bridge turns agents' wake-ups into duties and gives agents
  none, so the section shows only for an older bridge. Then "Duties": the duties the agent owns, recurring and
  one-off, then its watched pull requests (open ones, then a merged fold), then "Done · N", folded until Show. With
  no open or blocked work, wake-up, switched-on duty or open pull request, Done starts unfolded, and unfolds when that
  comes true while the page is open; it never folds on its own, and once the user picked Show or Hide it stays that
  way while the page is open. A duty row shows its cadence, then "off" when disabled or
  "next <when>" for an enabled recurring scheduled duty. A one-off
  has an alarm icon instead of the repeat one, reads just its date and time, and leaves once it fires. A script
  duty reads "Checks every N min". A duty whose cadence or schedule this app doesn't know has a calendar icon and
  no "next". A pull request row opens the same detail card as Sesori's PRs tab (stage, reasons,
  Open on GitHub, auto-merge, Stop watching); rows do not regroup under the user's finger, so an item that blocks or
  unblocks keeps its card's place until the user lets go. Work items themselves open nothing. Last comes "Worktrees",
  only while the agent has worktrees it made with `create_worktree` (no empty state): each row shows the branch, then
  the verdict `list_worktrees` gives ("Merged, safe to remove", "Its folder is gone", or "Kept: <reason>", such as
  "has local changes" or "agent working") and the folder, selectable on desktop. Its Remove applies the hourly
  cleanup's full rule, agent liveness included, and never forces: a removed row closes with "Removed the worktree.
  Its branch stays."; a refused one stays and an alert "Kept the worktree" gives the reason; an unreachable bridge
  says "Could not remove the worktree…" and the list reloads. The worktrees load apart from the page (they ask GitHub),
  when it first shows, on pull to refresh and after a remove, not on every turn end. With nothing at all the tab says
  "No work yet."
- Skills: Instructions first, then "<name>'s own" skills, then "From everyone". An own skill's subtitle says it is
  shared with other agents, or when the agent learned it, else its description. A skill row opens its text in a bottom
  sheet. With none of these the tab says the agent has no skills yet.
- The instructions card shows its Markdown collapsed: the first 3 lines and a faded half line, with "Show all" to
  expand and "Show less" to collapse again, animated unless motion is reduced. Text up to 4 lines tall shows whole,
  with no toggle. A skill's sheet shows the whole skill, with no fold: tapping the skill already asked to see it.
- An agent not in the open profile, such as one moved to another profile, shows "This agent is gone." with no Retry.
- AI chip: under its name the page always shows one chip with what the agent runs on, like
  `Codex · GPT-6.3 Astra · High · Work` (the account only when it runs on an added one; "Harness default" while its
  session has no model stored). The model reads as the harness's catalog names it, however it was picked, and as its id
  only when the catalog doesn't list it; until that is read, the chip shows only the harness. The subtitle shows only "<state> · Codex". A tap opens the AI sheet:
  - harness chips (one that can't start answers with its reason), the picked harness's added accounts as chips with
    their emails, and its models. On the agent's own harness a model, effort or account pick applies from its next
    turn.
  - On another harness nothing applies on tap: the footer says it continues in a new conversation there, adds "Its
    running turn stops." while a turn runs (following a turn that starts or ends with the sheet open), and "Switch to
    X" moves it with the picked model, effort and account. A refusal says why (turn not stopped, account gone, harness
    can't run it).
  - A retired agent's tap says "This agent is retired"; on a bridge that can't set the model, "Update Sesori on your
    computer to change this". Neither opens the sheet.
  - A long label ends in an ellipsis on a narrow phone. The account rules are in [harness accounts](harness-accounts.md).

### Sesori's work list

- Titled "Sesori's work list" and read-only: the agent page's Open, Blocked and Done sections, with the same cards,
  selectable text and Done fold, and nothing that completes or edits an item. A footer says only Sesori changes it
  and the user's own To-dos are in the Inbox tab, so it never reads as To-dos. An empty list says "Sesori's list is
  empty."
- While the profile has no orchestrator it says "Sesori is restarting." with "Its work list shows once it's back."
  A failed first load offers Try again.

### Where the agent page opens

- On desktop the agent page opens inside the side panel's Agents tab through a nested navigator, so the chat stays in
  view. "Open <agent>" in the ⋯ menu of a message's sheet in Sesori's chat opens that agent's page in the panel,
  revealing a hidden panel; a window too narrow for the panel opens it over the chat. On the phone the same menu
  item pushes the agent page above the chat.

### Calendar

- Owner chips ("All", "Sesori", then one per agent that is not retired, oldest first) filter both the agenda and Checks
  to one owner's duties; "Sesori" is chosen at first. A duty whose owner is not a current agent counts as Sesori's.
  Tapping the chosen chip, or "All", shows everyone's again. A chosen agent that retires or disappears moves the filter
  back to "Sesori"; a renamed one stays chosen under its new name. With no agents the chips are absent. Each chip
  answers taps over at least 44 pt of height, though it looks smaller. No category filter, project filter or category
  chip exists.
- Every duty row, here and in an agent's Duties section, tags each of its projects by folder name, never its
  category.
- Days with fires get a heading ("Today · <day>", "Tomorrow · <day>", else the date); each fire shows the duty's name,
  owner (agent name, or Sesori, which also owns a retired agent's duties) and local time, with a short cadence tag
  (once, daily, weekdays, weekly, hourly or every N h). The span is the next 14 days from the bridge's now. Past fires
  are not listed; an overdue duty shows once at its due time. Disabled duties have no fires: they are
  listed under Off instead.
- A one-off duty, a reminder an agent set for itself included, is one "once" row on its day. The bridge deletes it
  when it fires, so after the next load it is gone from the Calendar and from its owner's Duties section; the item it
  added stays on the work list. A retired agent's one-offs are handed back with its other duties: they stay on their
  day under Sesori and fire for Sesori.
- Checks lists enabled script duties apart, each "<owner> · Checks every N min", since their fire times are not known
  ahead. There is no Week view.
- Off comes below Checks, only while a duty is off: every disabled duty the owner filter shows, of any cadence, each
  "<owner> · <cadence> · off" with the icon it has in an agent's Duties section. That includes a 1.16 scheduled task
  the 2.0 takeover switched off, also when a 2.0.0 bridge still sends times for it. Its rows open nothing, as Checks'.
- A cadence names its zone's city ("Every day at 9:00 AM (Bucharest)") only when the duty's next fire does not land on
  the schedule's time of day on the phone's clock. An unknown cadence asks for a newer app.
- Empty, with no check and no disabled duty either: "Nothing is planned for the next two weeks." A footer says agents manage these and the user asks Sesori.

### Other entry points

- Settings' Check-ins and Skills pages (Sesori section) list agents whose rows open the same agent page. Both leave retired agents out, and the profile sheet's agent count does not count them.
- The profile sheet shows "Sesori + N agents · N skills" per profile ("Sesori alone" with no agents). The counts come
  with Sesori's state (`SesoriProfileSummary.agentCount`/`skillCount`, required on the wire), so a new agent or skill
  shows at the next reload of that state.

## Regression Levels

| Level | Boundary | Plugins | Platforms | Added coverage |
|---|---|---|---|---|
| L1 Smoke | Not included | Not included | Not included | Not included |
| L2 Routine | Automated | None | None | Cubits: `agents_cubit_test`, `agent_detail_cubit_test`, `sesori_work_cubit_test`, `calendar_cubit_test` (activity, turn-end reloads, profile switch, failed first load versus kept data, PR-only reloads, day grouping, checks and disabled duties, owner filter with retired and renamed agents). Views: `sesori_agents_views_test` (blocked section, each wait label, ended and refused waits; Calendar owner chips and their 44 pt tap target; Worktrees hidden when none, verdicts, a refused and a successful Remove), `sesori_work_view_test`, `sesori_collapsible_markdown_test` (instructions collapse), `duty_schedule_formatter_test`. Wire: `sesori_calendar_test`, `sesori_work_list_test` (item states, unknown link kinds and outcomes). Bridge routes and counts: `agent_worktree_service_test` (the app's worktree list and remove routes), `sesori_agent_service_test`, `duty_service_test`, `learning_service_test`, `sesori_message_service_test`, `work_list_service_test`, `sesori_setup_service_test`. Entry points: `sesori_settings_views_test`, `desktop_sesori_screen_test`, `sesori_home_widgets_test`. |
| L3 Release | Client end to end | Representative | Headless iOS simulator; macOS for the desktop panel | With a profile that has two agents (one paused, one with a label), scheduled and script duties, work with sub-tasks, a blocked item waiting on a PR, an item, a page and a time (one wait ended), an item blocked on a To-do the user can't do, a watched PR and skills, an agent with a merged clean worktree and a dirty one, plus a retired agent: open Agents (the retired one under Retired, its page still opening), an agent page on each tab and Calendar and check the rows above; let an agent finish a turn and see Agents and its page update; open a PR row's card and Open on GitHub; Remove the dirty worktree (its reason shows) and the merged one (its row closes); have an agent set a one-off duty a few minutes ahead and see it on today's Calendar and under its Duties with the alarm icon, then gone from both after it fires and a pull to refresh. On macOS: the agent page in the panel's Agents tab and a chat message sheet's ⋯ Open opening the page. |
| L4 Extended | Client end to end | Representative | Headless iOS simulator | Switch profiles with each screen open; reconnect after changing duties while the app was away; a failed refresh keeping data; a duty in a far time zone and across a daylight saving change; a chosen agent that retires or disappears; an agent retired while its page is open; long names and the largest text size. |
| L5 Full | No additional coverage | No additional coverage | No additional coverage | No additional coverage |

## Exploration Guidance

- Vary which entry opens the agent page: the Agents list, a chat message sheet's ⋯ menu, Settings' Check-ins or
  Skills, and on desktop the panel.
- Change state from Sesori's chat (create, pause or resume an agent, add a duty or a skill) and watch which screens
  follow without a refresh.
- Try zones whose offset puts the next fire on another day or hour of the phone's clock.

## Failure Signals

- A screen shows another profile's agents or duties, or a stale load overwrites a newer one.
- An agent stays "idle" while its session runs, or a paused agent shows its activity instead of the pause.
- An agent that ran out of allowance reads "idle", still reads "no allowance left" after its reset, or shows that in
  the place of "working", "waiting for you" or a pause.
- Agents or an agent page needs a manual refresh after a turn ends.
- A wait that ends, or a list edit made mid-turn, leaves a shown work list stale until the turn ends, or a change to
  one member's list reloads another's.
- The agent page shows a Messages tab, or opens on any tab but Work.
- A blocked item shows under Open or Done, an ended wait is not checked, a wait on a closed PR or a deleted item is
  checked, or a refused wait does not end in "Sesori
  decides".
- Script checks appear as dated fires or as an agent's next fire; a past fire, or a disabled duty's fire, is listed,
  or a disabled duty is missing under Off.
- A one-off stays in the Calendar or the agent's Duties after it fired and a reload, a retired agent's one-off
  disappears instead of moving to Sesori, or an agent page on a current bridge shows a Wake-ups section.
- A cadence omits the zone when the fire lands at another local time, or names it when it does not.
- Skills are out of order (instructions, own, everyone), or a failed refresh blanks a shown page.
- On desktop, an agent page opens full window while the panel fits, or the panel loses the page on a tab switch.

## Known Limitations

- Beyond Stop, Pause, Resume, model and harness, cancelling wake-ups (older bridges only) and removing worktrees,
  everything here is read-only; the user changes or cancels duties, one-off reminders included, and skills only by
  asking Sesori.
- Worktrees made with plain `git worktree add` are not listed; cleaning those up is a later phase.
- The Calendar refreshes only on reconnect, profile change and pull to refresh.
- A check whose script keeps failing shows only as the `dutyScriptFailing` card in Sesori's chat; neither the Calendar
  nor the agent page marks it, since the wire carries no failing state per duty.
- A work item's origin is not on the wire, so the page does not show it. Sesori's built-in skills and unsharing a
  skill are not shown.
- The profile sheet's counts update only when Sesori's state reloads.

## Sources

- `client/app/lib/features/sesori/sesori_agents_screen.dart`
- `client/app/lib/core/routing/app_router.dart`, `client/module_core/lib/src/routing/app_routes.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_agents_view.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_agent_view.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_calendar_view.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_agent_parts.dart`
- `client/module_app_ui/lib/src/features/sesori/duty_schedule_formatter.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_agent_links.dart`
- `client/module_app_ui/lib/src/features/session_detail/widgets/agent_talk_row.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_profile_sheet.dart`
- `client/module_core/lib/src/cubits/agents/agents_cubit.dart`
- `client/module_core/lib/src/cubits/agent_detail/agent_detail_cubit.dart`
- `client/module_core/lib/src/cubits/calendar/calendar_cubit.dart`
- `client/module_core/lib/src/services/sesori_agents_service.dart`
- `client/module_core/lib/src/repositories/agents_repository.dart`, `calendar_repository.dart`
- `client/module_core/lib/src/api/agents_api.dart`, `calendar_api.dart`
- `client/desktop/lib/features/sesori/desktop_sesori_side_panel.dart`
- `client/app/lib/features/settings/check_ins_settings_screen.dart`, `skills_settings_screen.dart`
- `bridge/app/lib/src/routing/get_agents_handler.dart`,
  `get_agent_work_handler.dart`, `get_agent_skills_handler.dart`, `get_calendar_handler.dart`,
  `agent_worktree_handlers.dart` (with `services/agent_worktree_service.dart`)
- `bridge/app/lib/src/services/duty_service.dart` (`calendar`, `_fires`)
- `bridge/app/lib/src/services/sesori_setup_service.dart` (profile counts)
- `bridge/app/lib/src/repositories/work_list_repository.dart` (`changedSessions`),
  `bridge/app/lib/src/services/work_list_service.dart` (`listChanges`), `client/module_core/lib/src/cubits/sesori_work/`
- Tests: `client/module_core/test/cubits/{agents,agent_detail,calendar}/`,
  `client/module_app_ui/test/features/sesori/sesori_agents_views_test.dart`,
  `client/module_app_ui/test/features/sesori/sesori_collapsible_markdown_test.dart`,
  `client/module_app_ui/test/features/sesori/duty_schedule_formatter_test.dart`,
  `client/desktop/test/features/sesori/desktop_sesori_screen_test.dart`,
  `client/module_app_ui/test/features/settings/sesori_settings_views_test.dart`,
  `shared/sesori_shared/test/models/sesori_calendar_test.dart`,
  `bridge/app/test/bridge/services/duty_service_test.dart`, `sesori_setup_service_test.dart`,
  `work_list_service_test.dart`, `client/module_core/test/cubits/sesori_work/`
- `.plan/completed/sesori-pivot/TRACKER.md` rows 22 and 24
