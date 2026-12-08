# Sesori pivot — Tracker

Status values: `pending`, `in-progress`, `done`, `blocked`. Step details live in
[PLAN.md](PLAN.md); 1.x leftovers for the later removal plan live in
[CLEANUP.md](CLEANUP.md).

| Step | Scope | Status |
|---|---|---|
| 1 | Raise the plan | done |
| 2 | Profiles, roster and the notice wire | done |
| 3 | Setup and the always-on grant | done |
| 4 | Guards and orchestrator recovery | done |
| 5 | Agent roster tools and instructions storage | done |
| 6 | Messaging outbox | done |
| 7 | Work lists | done |
| 8 | Duties and Calendar data | done: 8a storage, `DutyService` and the timer pass (schema 38); 8b the `duties` tools and `GET /calendar` (duties plus `{dutyId, at}` fires for 14 days) |
| 9 | Pre-pivot tasks join Main | done (#3053). Deviations: adoption and the reassignment notice live in `LegacyTaskAdoptionService`, not `DutyService`, so the 1.x dependency is one file to remove; setup adopts right after writing the profile, before the orchestrator starts, so a failed start keeps the duties for recovery; only tasks with runs left are adopted (a finished one-off has nothing to fire); `WorkTemplate.command` is `WorkCommand{command, workingDirectory}`, pinned to the folder the task's command ran in; a duty whose command runs stays due until it ends, so a crash meanwhile fires it again; a task that asked before acting, or lost its command with its project, is adopted off (duties run without asking); a failed adoption is logged and setup goes on, leaving the tasks running. Also moves the calendar's wire mapping into `repositories/mappers/duty_mapper.dart` (late #3049 finding). |
| 10 | Duties triggered by a script | in review. Deviations: `DutyService.takeDueScripts()` moves each due script duty on by its interval when its run is taken (a run lost to a crash is not retried) and `DutyService.fire(dutyId, output)` adds the item, so `DutyScriptService` reads and writes duty state only through `DutyService`; a new `DutyStateRepository` creates the owner-only state folder before each run; `runForResult` deletes its output folder once the run ends, since nothing names those files and a script may run every minute; the wire cadence is `script{everyMinutes}` without the script text, and the calendar lists no fires for it; `update_duty` turns a duty from one kind to the other when given both fields of the new kind; `DutyCadence` decodes a kind-less row as `scheduled`; writing a script needs the caller's session to approve everything, and each run needs the owner's (a stopped run counts as a failure), enforcing the plan's YOLO premise instead of the approval flow. No client change: the app does not read the calendar yet, and `SesoriDutyCadence` already falls back to `unknown`. |
| 11 | Inbox storage, tools, routes and push | done (#3046 storage and service, 11b tools, routes and push). Deviations: schema 37, not 38; pages have no `dismissed` status, since nothing dismisses them; `/inbox/page/submit` takes `{pageId, answers, note}`, because `/page/submit`'s body is keyed by session; `send_page`'s draft composing moved into a shared `PageDraftService` along with the validator; `/inbox` returns the 50 most recently settled items of each kind; urgent pushes use the AI-interaction category, collapsed per item; the client gained only the `SesoriInboxCounts` case in its exhaustive SSE switches. |
| 12 | Combined answers to Sesori | done. Deviations: the answer-line formatting of `send_page` notices moved into a shared `PageAnswerTextBuilder`, injected into both answer notice builders; the notice has no page `reference`, since it can carry several pages. |
| 13 | Check-ins | done. Deviations: the `checkIns` setting rides `/settings` (`BridgeSettingsResponse.checkIns`, a `checkIns` PATCH variant) for step 24's client; defaults are a 120-minute cadence, quiet 20:00–08:00 and a cap of 24; the cap counts timer check-ins plus agent wake-ups, and orchestrator wake-ups are not limited; a held agent wake-up stays due rather than skipping; the first check-in comes one cadence after the bridge first sees the profile (in memory, so a restart moves it). No schema change. |
| 14 | Spotting Sesori tool calls | done |
| 15 | Skills | done: skill ids are slugs, unique per profile, so `POST /skills/:id/unshare?profile=<id>` and `GET /skills` take `?profile=`; Undo is idempotent and keeps `agents`, so a shared agent skill returns to its agents and a shared Sesori skill to Sesori; `attach_skill` is orchestrator-only (agents cannot see other agents' ids); `save_skill` has no scope, so promotion only goes through `share_skill`; `skillLearned` carries `agentId` and `agentName` for the card and no scope (always the agent's), and only an agent's new skill sends it (the orchestrator's own save shows as its tool call); `SesoriSkill.audience` is a sealed union (`everyone` with the agents Undo returns it to, `sesori`, `agents` with at least one) while `SKILL.md` keeps flat `scope` and `agents`; caps: 8 KB skill text, 80-character name, 300-character description |
| 16 | More than one profile | in review. Deviations: `POST /sesori/profiles` takes the setup body (`SesoriSetupRequest{profileName, pluginId}`) and answers with the new `SesoriProfileSummary`, so the app learns its id to open it; it is refused with 409 before setup, which alone adopts the 1.x tasks. `SesoriSetupService.addProfile` shares setup's checks and brief; `openCount` (already on the wire since step 3, so no compatibility default) is read from `QuestionPageRepository` and `TodoRepository`. Profile names need not be unique. The app's `addProfile` call waits for step 19, its first user. |
| 17 | Client foundation and version gate | done: `SesoriApi` → `SesoriRepository` (`GET /sesori`, setup; the profiles route waits for step 16), `SesoriProfileService` reads the computer and its health together from `ConnectionStatus.connected` rather than `targetBridgeId()` plus `lastHealth`, and gates on the major version so `2.0.0-internal.N` passes; by the owner's decision main moves to 2.0.0 with this step, with app, desktop and bridge bumped together by `tool/sync_versions.dart` (internal tags from main are 2.0.0 from here on) |
| 18 | Phone shell, tabs and first run | done: `/sesori` (with `/sesori/agents` and `/sesori/calendar` placeholders) is the phone's signed-in home after splash and login. `SesoriProfileSummary.orchestrator {projectId, sessionId}` replaces `orchestratorMissing`, because the client had no other way to find the chat's session; null still means "Sesori is restarting…". Counts reload from `GET /inbox` on chat open, profile change and every connect, since count events are not replayed. The header also carries Settings, the only way to it from Sesori's home. The new routes report as the `sessions` analytics screen. |
| 18b | Glass chrome for Sesori's home | done: the 1.x home's computer button (shared as `HomeComputerButton`) and the Settings gear in Sesori's header, after Agents and Calendar; Chat, Questions and To-dos in a floating `GlassTabBar`, its badges outside the layout. The glass top bar is left for a later PR: the chat would have to scroll under a header whose height changes with the connection banner, which the shared session body does not support yet. |
| 19 | Profile switcher | in review: tapping "Sesori · <profile> ▾" opens a Profiles sheet, one row per profile with its waiting badge ("Open" on the open one) and "+ New profile". The computer switcher and Settings stay in the header. `ProfileSwitcherCubit` reads the list from `SesoriProfileService.computer`, not `SesoriRepository`, because the service already owns the loaded list. A new profile is a pushed `/sesori/new-profile` screen (name, then harness) with its own `SesoriNewProfileCubit`; it reuses the first run's harness rows, now shared as `SesoriHarnessPicker`. `SesoriProfileService.addProfile` opens the new profile on success and reloads on failure. The header name and the chat cross-fade on a switch. A tap on another harness while one sets up now shows why it is blocked. A failed add whose profile the bridge kept opens that profile instead of letting a retry add a second; `setUp` now reloads after a failure inside the service too. A dot on the ▾ says another profile has something waiting. Row subtitles (agent and skill counts) are not on the wire yet and are left out. |
| 20 | Chat cards and folded agent talk | in-progress: split in two. 20a (#3061, merged) puts Sesori tool details on the wire: tool parts carry no input, so the app could not name the agent or show the text of Sesori's own `message_agent` call, nor find the skill a `share_skill` call shared for Undo. `message_agent` and `share_skill` now start their result with a `[SESORI TOOL DETAIL]` line, which the bridge reads into `MessagePartTool.sesoriDetail` (the message’s first 200 characters, the skill’s id) from the plugin’s output, before the shared part drops it. 20b is the app's folding and cards: agent talk folds in `TranscriptBuilder` (steps between its messages group right after the fold); check-in, duty, duties-taken-over, learned-skill and answered-pages cards; "now runs on" and "restarted" dividers; a shared-skill card with Undo (`POST /skills/:id/unshare?profile=<id>`). The phone shell gives the chat `SesoriChatActions`: a card for one answered page opens it with 21b's `showInboxQuestionPage` (found in the inbox's Answered list); several pages, or one no longer listed, show the Questions tab. A duty fired by a script uses the duty card; `dutyScriptFailing` gets a card with the summary and the last lines of output. A second Undo of a share (after a reload) gets 409 from `POST /skills/:id/unshare?profile=<id>` and the card says it was already undone; a deleted skill says so too. Undo state is not stored. "Billing paused its own check-ins" from the drawings has no notice kind, so it does not show. |
| 21 | Questions and To-dos | in review: 21a `InboxCubit`, the inbox repository's open/submit/settle, and a `QuestionPageSource` seam (`AgentQuestionPageSource` for sessions, `InboxQuestionPageSource` for Questions) so `PendingPageCubit` and the question page serve both; 21b the Questions and To-dos tabs. Deviations: a question card says "from <agent>" (the agent asking), as drawn; settled To-dos are not listed; one-tap answers only for a page with one single-choice question of at most 3 options, otherwise Answer/Reply open the page; inbox pages have no dismiss and no live settled-elsewhere signal (a refused submit or the next lookup shows it); Can't do requires a note; Done needs no confirmation; To-do titles render inline Markdown. |
| 22 | Agents, the agent page and Calendar | in-progress: split in three. 22a is the data and cubits: `AgentsApi` → `AgentsRepository` (agents, work, messages, an agent's skills) and `CalendarApi` → `CalendarRepository`; `AgentsCubit`, `AgentDetailCubit` and `CalendarCubit` follow `SesoriProfileService`. 22b is the screens. Deviations: what an agent is doing (idle, or working with N sub-tasks) comes from its session's activity (`SseEventTracker`), since the roster carries only the pause; the agent page reloads when one of the agent's turns ends, the only signal that its messages, work or skills changed; `/skills?profile=` and unshare are left to step 24 and #3063, their first users. 22b is the screens: the Agents list, the read-only agent page (Talk · Work · Skills) and the Calendar agenda. Deviations: "Ask Sesori about <name>" adds "About <name>: " to what Sesori's composer holds (never sent by itself) and goes back to Chat; while Sesori restarts the question is not kept. The drawn "notes" are the agent's instructions at the top of Skills. The Calendar lists script duties apart under Checks, has no Week view and shows no past fires. Duty cadence text leaves out the duty's time zone. Not done, waiting on their owners: Sesori's built-in skills and the user's skills route (step 24), a failing check's card (#3063), and a work item's origin, which the wire does not carry. 22c puts "Sesori + N agents · N skills" per profile on the wire and in the profile sheet's rows (left out of step 19). |
| 23 | Desktop D1 shell | pending |
| 24 | Settings | pending |
| 25 | Remove sessions and New session | pending. Hold: don't start until the user has tested the new flow on a build from main after steps 23 and 24 merge, and said go. |
| 26 | Remove projects | pending |
| 27 | Remove scheduled tasks | pending |
| 28 | Remove fork and send-to-session | pending |
| 29 | Remove search and prompts | pending |
| 30 | Remove the PR screen and archived sessions | pending |
| 31 | Remove desktop leftovers | pending |
| 32 | Regression docs | pending. From step 21: consider product analytics events for a question page answered and a To-do settled (Done or Can't do); step 21 added none. |
| 33 | Run the matrix and retire the plan | pending |

## Notes

- Step 6: messages live in their own `messages` tool group (pivot-only, no
  switch); `message_agent` is the orchestrator's only, so agents do not message
  each other. The plugin-facing `SesoriToolHost.deliverNotice` keeps `claim`
  (the bridge adapter maps it to `build`), so the PR monitor package is
  untouched. Messages to Sesori wait while the profile has no orchestrator;
  step 4's recovery could call `resumePending` once it lands.
- Step 7: the `work` group also has `delete_work_item` and `delete_subtask`
  (the plan's CRUD check needs a delete). Sesori's unsent changes to an
  agent's list are their own records (`work_changes`, beside the items), so a
  removal can still be told; `resume_agent` sends them as one `workChanged`
  notice. `GET /agents/:id/work` serves the orchestrator's list too. Step 8:
  `WorkListService.add` tells no one, so a duty fire while its owner is paused
  should also store a change for the resume notice.
- Step 8: `WorkTemplate` has no `command` yet (step 9 adds it with its first
  setter; the template is JSON, so no schema change). A fire moves
  `nextDueAt` on and adds the item in one transaction, re-reading the duty
  inside it; a duty whose profile has no orchestrator stays due. Step 10 added
  the public `fire(dutyId, output)` for script fires. Missed times fire once. A fire while the owner
  is paused stores a `work_changes` row (`holdDutyAddition`), so the resume
  notice names it. Step 8 rows have no cadence `kind`; step 10's
  `fallbackUnion: "scheduled"` reads them as scheduled.
  The task and duty schedule checks share
  `ScheduledTaskOccurrenceCalculator.scheduleProblem`. `list_duties` is open to
  agents too (their own duties), so an owner can find the id `update_duty`
  needs. The calendar's owner is `ownerAgentId` (null for Sesori); the app
  resolves names from `GET /agents`.
- Step 15 leaves two things to step 22 (agent pages, where skills show), or to
  a small PR right after it: built-in orchestrator skills such as "Handing out
  work · built in" from the approved drawing, and a route for skills the user
  writes ("written by you"). Agents never attach skills to other agents, and a
  share sends no notice of its own (the `share_skill` call shows in the chat).
