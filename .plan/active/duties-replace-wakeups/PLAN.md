# Duties replace wake-ups, phase 1

## Goal

Sesori's own sessions (the orchestrator and its agents) stop using
`schedule_wakeup`. A duty covers everything a wake-up did for them: one-off,
recurring and script duties, where a one-off can be relative ("in 90 minutes")
or at a set time. A duty fire steers into the owner's running turn, as a
wake-up does, and a scheduled duty can run a command right before it fires.
Existing wake-ups of those sessions become duties. The docs and tool
descriptions call duties "recurring or one-off", and dated reminders use a
one-off duty.

## Decisions (the user's, 2026-12-19; settled)

- `create_duty` needs no user approval. The "only after the user approved it"
  rule leaves its description and the guidance. A reminder the user asked for
  counts as approval.
- `schedule_wakeup` goes. Duties gain a relative one-off besides the absolute
  one, and keep once, recurring and script. Short one-offs stay light in the
  Calendar: they don't clutter it.
- Kept from wake-ups: a fire steers into the running turn instead of waiting
  for it to end, and the optional pre-run command still works.
- The docs and tool descriptions say "recurring or one-off".
- Existing wake-ups are migrated to duties.
- The tool docs stop steering dated reminders to wake-ups. Today the MCP
  instructions say "A duty is recurring work", `create_duty` opens with
  "recurring work" and mentions "once" only inside `schedule`, and
  `schedule_wakeup` never points past its 7-day cap.

## Sesori's review (2026-12-19)

- **Open questions 1, 2, 3 and 5:** the recommended defaults stand.
- **Open question 4:** agent-owned one-offs still honour quiet hours. Only
  the check-in cadence and the daily cap are dropped for them. Step 2 adds
  the hold.
- **Open question 6** (the app loses the wake-up Cancel button) is on a page
  for the user. The options are "ask Sesori for now" (recommended) or "a
  Cancel button on duties from day one". Steps 1–3 don't depend on it, but
  step 4's app-visible part waits for the answer. If the answer is a Cancel
  button, a client step lands before step 4.
- **Accepted risks:** fine as listed.

## Decisions made in this plan (engineering)

- **Scope is Sesori's sessions.** Wake-ups have two users today:
  - Sesori's orchestrators and agents get the `wake_ups` group through
    `SesoriToolGroupIds.pivot`.
  - Sessions outside a Sesori profile get it through the 1.x settings toggle
    (`SesoriToolGroupIds.toggled`).

  Duties need a profile and an owner, so an outside session can't hold one.
  Phase 1 removes wake-ups from the pivot set only. The 1.x group, its command
  approval path and the session composer's wake-up chip stay until 1.x end of
  support, which the `sesori-1x-removal` plan already schedules (its phase 5).
  This is open question 1.
- **Agents manage their own duties.** Today `create_duty` and `delete_duty`
  are orchestrator-only. Agents set and cancelled their own wake-ups, so an
  agent may now create and delete duties it owns. A left-out `owner` means
  the caller, so the tool layer passes `DutyOwner?` (null = the caller)
  instead of defaulting to Sesori. An agent naming `sesori` or another agent
  is refused (`orchestratorOnly`). The orchestrator keeps creating duties for
  anyone.
- **`list_wakeups` and `cancel_wakeup` fold into the duty tools.**
  `list_duties` already lists the caller's own duties, and `delete_duty`
  (now open to agents for their own) cancels one. No new tool.
- **A relative one-off is resolved on the way in, not a new stored kind.**
  `schedule` gains `{"kind":"in","minutes":1-10080}`. The tool parses it
  into a request-only type in `services/`. `DutyService`, which owns the
  clock, the calculator and the refusals, turns it into `TaskSchedule.once`
  at now plus N minutes, rounded up to the next whole minute, in `time_zone`.
  It stores the zone it used, on create and on update. `time_zone` is
  optional for `in`: it defaults to the bridge computer's zone (a
  `localTimeZone` reader injected as the wake-up service has it), else UTC.
  Out of range is a named refusal, `minutesOutOfRange`. Nothing new is stored and
  nothing changes on the wire: the shared `TaskSchedule` (also used by 1.x
  tasks) and `SesoriDutyCadence` stay as they are. The description points
  past the week to `{"kind":"once","at":...}`.
- **A one-off deletes itself when it fires.** Today a fired one-off keeps its
  row with `nextDueAt` null, so it stays in the agent page's duty list for
  good. Deleting it in the fire's own transaction keeps the Calendar and the
  agent page light. The work item it added stays, as `delete_duty` already
  promises. This also covers adopted 1.x one-off tasks, which never fire again
  either.
- **Every duty fire steers.** `DutyService._tell` moves from
  `SessionNoticeTiming.afterTurn` to `SessionNoticeTiming.derived`, the timing
  wake-ups use:
  - it steers into a running turn on a harness that steers;
  - it waits for the turn to end on a harness that would stop it, and in a
    scheduled run's session.

  One rule for every duty, not just one-offs. This is open question 2.
- **The pre-run command reuses `WorkTemplate.command`.** Adopted 1.x tasks
  already have it, and `DutyService._runCommandThenFire` runs it with
  `ScheduledCommandService` and appends the result to the item's details.
  `create_duty` and `update_duty` gain an optional `command`, for scheduled
  duties only (with `script` it is refused, since a script is already a
  command). Its folder is the owner's session folder (its worktree when it has
  one), stored when the duty is created or the command or owner changes.
  Unlike a wake-up, which read the folder at fire time, a stored folder can
  go stale once Sesori removes a merged worktree or `move_agent` moves the
  owner. The command then fails, and its error lands in the item's details.
  This is accepted: it is rare, it is visible, and the owner can fix it with
  `update_duty`.

  There is no approval prompt. Orchestrator and agent sessions always approve
  everything (`PermissionAutoApprovalService.isAlwaysYolo`), and the gate is
  the same `_checkMayScript` rule scripts use. Wake-ups' Allow flow
  (`ScheduleCommandWakeUp`, `ConfirmByModeCommand`) only ever served outside
  sessions, and it stays with the 1.x group.
- **A fire still adds a work item.** No prompt-only duty kind is added, so a
  reminder becomes an item the owner reads with `get_work_item` and
  completes. This is open question 3.
- **Agent-owned one-offs honour quiet hours; nothing else changes**
  (Sesori's decision on open question 4). `CheckInService.allowProactive`
  held an agent's wake-ups in three ways:
  - by the check-in cadence (default 2 h between wake-ups);
  - by quiet hours;
  - by the daily cap.

  Duties keep ignoring the cadence and the cap, so an agent's reminder fires
  on time outside quiet hours. A one-off owned by an agent that comes due
  during quiet hours stays due, and the first pass after they end fires it.
  `CheckInService` gains a public `isQuietHours()` for this, and
  `DutyService._runDueLocked` checks it for an agent-owned `TaskScheduleOnce`
  duty before it fires or starts its command. The hold does not apply to:
  - recurring duties;
  - script duties;
  - Sesori's own one-offs.

  Once the pivot sessions have no wake-ups, `allowProactive`'s wake-up gate
  is dead and goes in step 4.
- **Migration is a startup adoption pass,** modelled on
  `LegacyTaskAdoptionService`. It is not a Drift migration, because it needs
  the agent roster and each session's folder. Each wake-up whose root session
  is an orchestrator's or a live agent's becomes a duty of that profile, in
  one transaction that creates the duty and deletes the wake-up. A restart
  finds nothing left, so the pass never duplicates. The wake-up's fields map
  as follows:
  - **Owner:** the agent, or Sesori (null) for an orchestrator session.
  - **Name and item name:** the label, or "Reminder" when it is blank, since
    `schedule` never refused a blank label but a duty refuses `blankName`.
    Notice markers in the label and prompt are softened, as
    `LegacyTaskAdoptionService._unframed` does.
  - **Item details:** the prompt, cut to the details limit.
  - **Projects:** the agent's project; none for an orchestrator-owned duty.
  - **Next fire:** the wake-up's `nextDueAt`. An overdue one fires on the next
    pass.
  - **Command:** becomes a `WorkCommand` in the session's folder.
  - **Schedule:**

    | Wake-up | Duty |
    | --- | --- |
    | `once` | `TaskSchedule.once` at its local minute, in the bridge's zone (else UTC) |
    | `calendar` (daily, weekdays, weekly) | the same `TaskSchedule` and zone |
    | `every` N minutes, N < 1440 | `everyHours` with hours = clamp(ceil(N/60), 1, 12), starting at `nextDueAt` (open question 5) |
    | `every` N minutes, 1440 ≤ N < 10080 | `daily` at `nextDueAt`'s local time |
    | `every` 10080 minutes | `weekly` on `nextDueAt`'s local day and time |

  After the commit, the pass calls `SessionMutationDispatcher.armingUpdated`
  for each session it touched, so the app's marks drop the moved wake-ups.

  The same release makes the 1.x `schedule_wakeup` refuse a call whose root
  session is a pivot session. A pivot session's sub-agent could otherwise
  still set one: a child session gets the toggled groups, and
  `SesoriToolHost.serves` still serves `wake_ups` when the 1.x toggle is on.
  The refusal says "Sesori's sessions use duties; ask the session that
  started you to set one", since a child session has no `create_duty`. With
  that refusal, "Sesori's sessions have no wake-ups" holds after the pass, so
  the wake-up cancel on retire and the proactive gate can go.
- **The app is unchanged on the wire.** The agent page's "Wake-ups" section
  and `AgentDetailCubit.cancelWakeUp` stay for bridges older than step 4, and
  show nothing on newer ones. Their removal is ledgered for later. The agent
  page's duty heading "Recurring" now also lists upcoming one-offs, so it
  becomes "Duties" (step 5).

## Current behaviour (origin/main e9e945597b)

- **Wake-ups.** The code lives in:
  - `bridge/app/lib/src/routing/sesori_mcp/groups/wake_ups/` (tools
    `schedule_wakeup`, `list_wakeups`, `cancel_wakeup`);
  - `services/session_wake_up_service.dart`;
  - the `session_wake_ups` table and `SessionWakeUpRepository`;
  - `SessionWakeUpTimerListener`.

  A wake-up's `when` is `in`/`every` N minutes (1 to 10080), or
  `daily`/`weekdays`/`weekly` at `HH:MM`. It is stored on the caller's root
  session. It fires through `SessionNoticeService.deliver` with `derived`
  timing, and the prompt arrives as a message. An agent's wake-up first passes
  `CheckInService.allowProactive`.

  An optional `command` runs through `ScheduledCommandService` before the
  send. Outside Approve everything it needs the user's Allow, through
  `AgentApprovalRepository`.

  `SessionViewService` projects wake-ups onto `Session.wakeUps` and the
  session's arming mark. The app shows them:
  - in the session composer's `SessionWakeUpChip`, with Cancel;
  - in the agent page's `_WakeUpSection`, with Cancel.
- **Duties.** The code lives in `groups/duties/`, `services/duty_service.dart`,
  `services/duty_script_service.dart` and the `sesori_duties` table. The
  cadence is either:
  - `scheduled`, on a `TaskSchedule` (`once` at a local date-time, `daily`,
    `weekdays`, `weekly`, or `everyHours` 1–12) plus a time zone;
  - `script`, run every N minutes; it requires Approve everything.

  A fire adds a work item from `WorkTemplate` to the owner's list. It tells
  the owner with `afterTurn` timing and holds the change while the owner is
  paused. `WorkTemplate.command` exists but only adopted 1.x tasks set it.
  A fired one-off keeps its row with `nextDueAt` null.

  `create_duty` and `delete_duty` are orchestrator-only, and `create_duty`'s
  description asks for the user's approval first. `GET /calendar` lists every
  duty plus 14 days of fires; the app's Calendar is read-only.
- **Group grants.** `SesoriToolGroupIds.pivot` gives orchestrators and agents
  `wakeUps` and `duties`. Other sessions get `toggled` groups (`wakeUps`
  included) from settings.

## Steps

Titles use `<emoji> [duties-replace-wakeups] <description> [step x/7]`.

1. 🌱 **Plan.** This file and the tracker. No code.

2. ⚙️ **Agents keep their own duties, one-offs clean up, fires steer.**
   - `DutyService.createDuty` takes `DutyOwner?`, and the tool group stops
     defaulting a missing `owner` to `DutyOwnerSesori`:
     - null means the caller (Sesori for the orchestrator, itself for an
       agent);
     - an agent caller may name itself; naming `sesori` or another agent
       gets `orchestratorOnly`;
     - the `owner` description says a left-out owner means the caller.
   - `DutyService.deleteDuty`: an agent may delete a duty it owns, through
     the same `_duty(member:)` check `updateDuty` uses.
   - `DutyService._fire`: a `TaskScheduleOnce` duty is deleted in the fire's
     transaction instead of advanced to null. The notice guidance for a
     one-off drops "put it in the duty (update_duty)".
   - Fired one-offs left from before this step (enabled `TaskScheduleOnce`
     duties with `nextDueAt` null) are deleted by one `DutyRepository` call,
     run once per start in `_recoverSesori`. This is a duty concern and
     outlives the wake-up adoption.
   - `DutyService._tell`: `derived` timing instead of `afterTurn`. The
     pause-hold and completed-item checks in `build` stay as they are.
   - Quiet hours: `CheckInService.isQuietHours()`, read by
     `DutyService._runDueLocked`, holds an agent-owned one-off while quiet
     hours last. It stays due and fires on the first pass after they end.
   - Texts:
     - The duties group `instructions`: "A duty is recurring or one-off work:
       each time it is due, it adds one item to its owner's work list and
       tells the owner right away, into its running turn when its harness
       allows it." Use a one-off duty for a reminder or to check back later,
       instead of a harness timer, a sleep or a polling loop. Sesori creates
       duties for anyone, and an agent creates and changes its own.
     - `create_duty`: opens with "recurring or one-off", drops "Sesori only"
       and the approval sentence, and says no user approval is needed, so a
       reminder the user asked for is simply created.
     - `delete_duty`: drops "Sesori only".
     - `update_duty`: unchanged.
     - The summary is "Sesori and its agents schedule recurring or one-off
       work".
   - `tool_label.dart`'s `create_duty` row text and its arb description say
     "duty", not "recurring duty". The description changes only, not the
     visible text.
   - Tests: `duty_service_test` (agent create/delete own, refused for
     another owner, a one-off deleted on fire with its item kept, `derived`
     timing, an agent's one-off held in quiet hours while Sesori's and a
     recurring one fire), the tool group test and the `tools_list.json`
     golden.

3. ⚙️ **Relative one-off and pre-run command.**
   - `schedule` (duty tools only, through a duty-specific schema and kind
     table next to `scheduleSchema`) gains `{"kind":"in","minutes":1-10080}`.
     The tasks tools keep the shared schema unchanged.
   - The tool parses `in` into a request-only type in `services/` (for
     example `DutyScheduleRequest`: `in(minutes)` or `at(TaskSchedule)`).
     `DutyService` computes the target in UTC: the next whole minute after
     now + N. That instant is stored as `nextDueAt` directly, and is never
     derived back from the local schedule. The duty's `TaskSchedule.once` is
     that instant's local minute in `time_zone`, kept for display only.
     `time_zone` defaults to the bridge zone (a `localTimeZone` reader
     injected as `SessionWakeUpService` has it), else UTC. The service
     stores the zone it used.

     This removes the DST refusal for relative creates and edits. For
     example, in America/New_York on 2026-11-01, 05:50 UTC + 30 min is
     06:20 UTC, the second 01:20. Going through `_firstDueAt` picked the
     first 01:20 (05:20 UTC) and refused it as past.

     A later edit that recomputes from the local schedule (turning the duty
     back on, or changing its zone) can still pick the first of two repeated
     local times, as an absolute `once` does today. That is rare and
     existing, so it is accepted.
   - `update_duty` takes `in` too, to move a reminder. With `in`, the
     resolved zone replaces the stored one, and `in` on a script duty turns
     it into a scheduled one without needing `time_zone`, so it never hits
     `incompleteCadence`. Out of range gives `minutesOutOfRange`.
   - Tests include the New York fall-back case above: it is stored as
     06:20 UTC and not refused.
   - The `schedule` description lists `in` first and says: for later than a
     week, use `once` with `at`.
   - `command` on `create_duty` and `update_duty`:
     - a scheduled duty only; with `script` it is refused (new refusal
       `commandNeedsSchedule`);
     - `_checkMayScript` gates it, and a blank command clears it on update;
     - it is stored as `WorkTemplate.command` with the owner's session folder
       (`_workingDirectory`, as wake-ups resolve it);
     - an owner change re-resolves the folder;
     - turning a duty into a script clears `template.command`, as turning
       one into a scheduled duty drops its secret. Otherwise the command stays
       stored, never runs, and is invisible.
   - The `command` description carries over wake-ups' wording on the 10-minute
     limit and how the result lands. The result is appended to the item's
     details, not a prompt. `_commandResult`'s lead line no longer calls it
     the user's own pre-pivot command, since agents now write commands too.
   - Claim before run, so a command runs at most once per occurrence, as
     wake-ups promise. Today `_runCommandThenFire` runs the command first and
     moves the duty on only when it fires, so a restart mid-command runs it
     again. Instead, one `_duties.transaction` first re-reads the duty and
     checks that it is still due, enabled and has an owner (otherwise it
     stays due, as now). It then advances it, or deletes a one-off, before
     the command runs.

     After the run, the item is added with the result and the owner is told,
     with no second due check. A restart or shutdown between the claim and
     the item loses that occurrence; it never runs the command twice. Pre-run
     commands can be any shell command, so at most once beats replaying a
     side effect. This also covers adopted 1.x commands.

     Tests: a fake command records its first effect, the bridge restarts
     before the item is added, and the command does not run again. This is
     covered for both a one-off and a recurring duty.
   - `list_duties` shows "runs a command first", and the created result says
     when it fires.
   - Tests: `in` resolution (rounding, default zone, out-of-range), the
     command stored and run before the fire, refused with `script`, and the
     golden.

4. 🚧 **Sesori's wake-ups become duties.** Its app-visible part waits for the
   user's answer on open question 6. Once this step lands, agents lose their
   wake-ups and so the app's Cancel button for them. If the user picks a
   Cancel button on duties, that client step merges first.
   - New `WakeUpAdoptionService` (bridge `services/`), built in
     `orchestrator.dart` beside `LegacyTaskAdoptionService`. Its
     `adoptPending()` runs in `_recoverSesori`, right after
     `_legacyTaskAdoptionService.adoptPending()`. It implements the mapping in
     Decisions, per wake-up, in one `DutyRepository.transaction` that creates
     the duty and removes the wake-up. Duties and wake-ups share one
     database, so one Drift transaction covers both. Then it calls
     `armingUpdated` for each touched session.

     The wake-up timer starts earlier, in `start()`, and its first tick runs
     before `_recoverSesori`. So `SessionWakeUpService.runDue` skips any
     wake-up whose root session is a pivot session
     (`_agents.isPivotSession`) before it advances or claims it. This is a
     one-line filter at the top of the loop. It means:
     - an overdue agent one-off can't fire during quiet hours before the
       pass adopts it;
     - a due repeat isn't advanced past its occurrence before the pass reads
       its `nextDueAt`.

     Those rows wait for the pass, which runs on every start, and a failed
     pass leaves them for the next start. Tests cover a delayed adoption with
     an overdue agent one-off in quiet hours and a due repeat.
   - A session can also become a pivot session while the bridge runs:
     `SesoriAgentService.createAgentFromSession` takes over an outside
     session. Without more, the filter above would skip that session's
     pending wake-ups until the next restart. So `WakeUpAdoptionService`
     offers `adoptSession(sessionId:)`, the same per-wake-up path as
     `adoptPending()` limited to one root session. `createAgentFromSession`
     calls it right after the agent is stored.

     Test: an outside session with a pending reminder is taken over, and the
     reminder becomes the new agent's duty with no restart.

     `SessionWakeUpService._storeAllowed` writes separately from `schedule`:
     a command wake-up whose approval was still pending at the takeover is
     stored only when the user answers. So after `_storeAllowed` stores a
     wake-up for a session that is by then a pivot session, it calls
     `adoptSession` for it too.

     Test (reviewer note): a pending command approval settles after a session
     takeover, and the wake-up ends as the new agent's duty, not a skipped
     wake-up.
   - `SesoriToolGroupIds.pivot` drops `wakeUps`. `SessionWakeUpService.schedule`
     refuses a call whose root session is a pivot session, with the text in
     Decisions.
   - Retire changes with it, intentionally. With `cancelAllOfSession` gone,
     the existing retire handover (`sesori_agent_service.dart`, around the
     duty reassignment) gives a retired agent's one-offs, migrated ones
     included, to the new owner, and the retire notice lists them.
   - Removed as dead for pivot sessions:
     - the `_checkIns.allowProactive` call in `SessionWakeUpService.runDue`
       and that service's `CheckInService` dependency, then
       `CheckInService.allowProactive` and `_lastWakeUpAt`;
     - `SesoriAgentService`'s `cancelAllOfSession` on retire and its
       `SessionWakeUpService` dependency;
     - the wake-up wording in `agent_tool.dart` (`set_agent_model`,
       `pause_agent`, `retire_agent`) and in `sesori_agent_service.dart`'s
       move and model notices;
     - "and its agents' wake-ups" in `CheckInSettings`' doc comments and the
       `settingsCheckInsDailyLimit` arb description (description only, no
       visible text change).
   - `_instructionsLead` in `sesori_mcp_request_dispatcher.dart`: "not even
     while waiting for a duty, a wake-up or a PR".
   - Tests:
     - the adoption pass for each schedule kind, with a command, an orchestrator
       and an agent owner, an outside session's wake-up left alone, and the
       second run finding nothing;
     - the pivot refusal;
     - the pivot group set.
   - Run `architecture-implementation-review`: this step adds a service and
     changes DI and persisted data.

5. 🌱 **Agent page: one heading for duties.** `sesoriWorkRecurring` becomes
   "Duties", and its description says it covers recurring and one-off
   duties. A one-off row already reads "once" with its next time through
   `sesoriDutyCadenceText`. Golden or widget test update if one pins the
   heading. Client only. No change to the Calendar: a one-off is one row on
   its day and disappears once it fires.

6. 🌱 **Regression docs.**
   - `docs/regression/sesori-mcp.md`: the duty tools' rows, a relative
     one-off, `command`, agents' create/delete, steering, one-offs deleted on
     fire. The wake-up rows say they cover sessions outside a profile only.
   - `docs/regression/sesori-agents-and-calendar.md`: the "Duties" heading,
     one-offs in the Calendar, no wake-ups for agents on a current bridge.
   - `docs/HARNESS_CAPABILITIES.md`'s wake-up paragraph: outside sessions
     only.
   - `.plan/active/sesori-1x-removal/CLEANUP.md` entries:
     - the agent page's wake-up section and `AgentDetailCubit` wake-up
       plumbing, removable once the minimum bridge has step 4;
     - `WakeUpAdoptionService`, removable with the 1.x wake-ups;
     - `SesoriAgentDao.moveSession`'s move of `session_wake_ups` rows, which
       goes with the 1.x wake-ups;
     - the retire handover of one-offs, as a row in
       `sesori-agents-and-calendar.md`;
     - the 1.x `wake_ups` entry now covers outside sessions only.

7. 🌿 **Verify and retire.** Run the matrix below, record it in the tracker,
   and move the plan to `.plan/completed/`.

Merge order: 2 → 3 → 4 → 5 → 6 → 7. Step 5 has no bridge dependency and
may merge any time after 2. Step 4 must not merge before 3, because migrated
command wake-ups rely on `command` being a documented, editable field.

## Verification

Highest level: L3 Release for `sesori-mcp.md` (duty tools on a real sandboxed
bridge and harness) and `sesori-agents-and-calendar.md` (the Calendar and
agent page), L2 for the adoption pass.

Matrix for step 7. It runs on an isolated HOME under `env -i`, with the local
test proxy, a sandboxed bridge and a dev account (sesori-local-testing slots),
and on a headless iOS simulator only (`xcrun simctl boot`, never Simulator.app)
with fixture or dev-account data:

| Cell | Claude | OpenCode |
| --- | --- | --- |
| An agent creates `in` 2 minutes; it fires into its running turn (steers) | ✓ | ✓ |
| The same with `command`: the item's details carry the result | ✓ | |
| An agent deletes its own one-off; a different owner is refused | ✓ | |
| `create_duty` with no prior user approval succeeds for a user-asked reminder | ✓ | |
| A bridge DB seeded with pivot wake-ups (once, every, daily, with command) and an outside one: after start, duties exist, the outside wake-up remains | L2 + one L3 start | |
| Calendar on the simulator: a one-off shows on its day, gone after it fires; agent page "Duties" lists it | ✓ (sim) | |
| Pivot session lists no `schedule_wakeup`; an outside session still does | ✓ | |

Each step also runs its own tests, analyze and format. Shut down simulators
and bridges as soon as each check ends.

## Complexity budget

- No new table, column or wire field. `TaskSchedule`, `SesoriDutyCadence` and
  `GET /calendar` stay as they are.
- New: `CheckInService.isQuietHours()` (a read of existing settings, no
  state), one stateless adoption service run once per start, two refusal
  reasons (`commandNeedsSchedule`, `minutesOutOfRange`), one duty-only
  schedule kind with a request-only type, and one `localTimeZone` reader
  injected into `DutyService`.
- Removed: the in-memory `_lastWakeUpAt` map and the proactive wake-up gate,
  one retire hook, the pivot path of wake-ups.
- Deliberately not added:
  - a prompt-only duty kind;
  - a minute-level repeating duty schedule;
  - an app action to cancel or delete a duty;
  - an approval flow for duty commands (pivot sessions approve everything);
  - cadence or cap gating for duty fires (only agent-owned one-offs wait out
    quiet hours);
  - a notice telling owners their wake-ups moved (they appear in
    `list_duties`).

## Cleanup assessment

- Steps 2–4 make wake-ups dead for Sesori's sessions. The 1.x group and its
  command approval path, `Session.wakeUps`, `SessionWakeUpChip` and the
  `session_wake_ups` table still serve outside sessions and 1.x apps. They go
  with `sesori-1x-removal` phase 5, and step 6 ledgers them there.
- The agent page's wake-up section stays only for older bridges. Step 6
  ledgers its removal.
- Direct cleanup lands in its step:
  - `allowProactive`'s wake-up gate and the retire cancel (step 4);
  - lingering fired one-offs (step 2);
  - "recurring duty" wording (step 2).

## Plan review

Reviewed with `architecture-plan-review` (sub-agent, 2026-12-19): approve
with findings. All 11 findings are applied as plan text, and no user
decision changed:

- a left-out `owner` means the caller (`DutyOwner?`), not Sesori;
- `in` is resolved in `DutyService`, which stores the zone it used, so
  `update_duty` with `in` uses the right zone and never hits
  `incompleteCadence`;
- the adoption pass runs in `_recoverSesori`; until it adopts them, the
  wake-up timer skips the wake-ups of Sesori's sessions before it advances or
  claims them;
- a duty's pre-run command claims its occurrence before it runs
  (claim-before-run): the duty is advanced, or a one-off deleted, in one
  transaction first, so a restart loses that occurrence rather than running
  the command twice;
- the cleanup of fired one-offs moved to step 2, since it is a duty concern;
- the mapping now covers blank labels, notice markers, `armingUpdated`, and
  no projects for Sesori-owned duties;
- `every` wake-ups of a day or more map to `daily` or `weekly`;
- switching to a script clears `command`;
- the stale command folder is recorded as an accepted risk;
- the sub-agent refusal text now points to the parent session;
- the retire handover of one-offs is stated as intended;
- the dead-code list is corrected, with the `moveSession` wake-up move
  ledgered.

## Risks

- **Mid-turn interruptions.** Every duty fire now steers, so a big recurring
  duty can land mid-task. The item stays on the list either way, and the
  notice says what was added. Evidence: the user asked for steering; the
  interruption cost is plausible but unobserved. Accepted.
- **Runaway self-reminders.** Without the check-in cadence and cap, an agent
  could chain one-offs a minute apart outside quiet hours. The wake-up `in` floor was also one minute, and
  every duty shows in the Calendar. This is theoretical, so it is accepted
  with no guard.
- **Stale command folder.** A command's folder is stored when it is set, so
  it can outlive a removed worktree or a moved owner. The command then fails
  visibly in the item's details. Accepted (see Decisions).
- **Approximate migration.** Repeating wake-ups of under a day become hourly
  at best (open question 5). Agents were already steered to `watch_pr` over
  polling, so few should exist. One-offs keep their exact `nextDueAt`.
- **Steering differences by harness.** `derived` timing already handles
  harnesses that cannot steer (it waits for the turn to end), as wake-ups do
  today.

## Later (rough)

- Remove the remaining wake-up code (the 1.x group, command approvals,
  `Session.wakeUps`, the composer chip, the table, the adoption pass) at 1.x
  end of support, inside `sesori-1x-removal`, so one cleanup owns it.
- Remove the agent page's wake-up section and the cubit plumbing once the
  minimum supported bridge includes step 4, because it only serves older
  bridges.
- Let the user cancel or turn off a duty from the Calendar or the agent page,
  if losing wake-ups' Cancel button is missed. The Calendar is read-only
  today by design.
- A minute-level repeating duty, only if agents show a real need that
  `watch_pr` and script duties don't meet.

## Open questions

All but one are settled by Sesori's review (see the section near the top).

1. **Sessions outside a profile:** settled. They keep `schedule_wakeup`
   until 1.x end of support.
2. **Steering scope:** settled. Every duty fire steers.
3. **What a reminder fires as:** settled. A work item plus a notice.
4. **Agents' reminders and check-in limits:** settled. Agent-owned one-offs
   honour quiet hours; the check-in cadence and the daily cap don't apply to
   them.
5. **Every-N-minutes wake-ups:** settled. They migrate as follows:
   - under a day: every ceil(N/60) hours, 1 to 12;
   - a day up to a week: daily;
   - exactly a week: weekly.
6. **Cancelling from the app:** open, on a page for the user. The options
   are "ask Sesori for now" (recommended) or "a Cancel button on duties from
   day one". Step 4's app-visible part waits for the answer.
