# Scheduled Tasks

## Capability

A 1.x scheduled task is a saved prompt the bridge runs headlessly, once or on repeat, with every app closed. The current
app has no task screens: recurring work is a Sesori duty, shown in Calendar (see
[Sesori agents and Calendar](sesori-agents-and-calendar.md)). The bridge keeps the task runner and its routes for v1.16
apps, and keeps running tasks only until Sesori is set up on the computer. From then on each task becomes a duty of
the profile, and a task a v1.16 app makes later is adopted the same way.

## Required Behavior

### Adoption into duties

- Setting Sesori up adopts every task with runs left into the new profile; every bridge start and every task change
  (create, edit, pause, delete or a run row, from any app) adopts any task left over or made since, into the first
  profile that is not archived. With no profile, tasks keep running as tasks.
- Each task's duty and the task's deletion land in one savepoint, so no task both runs as a task and fires as a duty,
  a task is never deleted without its duty, and a second pass finds nothing. A task that fails to adopt is logged and
  stays a task; the rest are adopted. After a pass, apps that list tasks hear `scheduledTasks.changed` and the task's
  same-session target loses its mark.
- The duty keeps the task's name (cut to the duty limit) and its schedule and zone. Its summary starts "Was a scheduled
  task" ("..., made since on an older app" for one made after setup) and its details carry the prompt text. A task's
  command runs before each fire in the folder it ran in.
- A duty starts off when the task was off, when a task from before setup asked for approval (a duty's work runs without
  asking; the summary says why), or when the command's folder was lost with its project. One a v1.16 app made after
  setup is adopted as it is. A time the task would have recorded as missed moves on to the next time from now.
- Adopted duties are owned by the profile's orchestrator and marked as needing an owner; after its turn the
  orchestrator gets one notice per profile listing them, sent again at the next start if lost.
- A task an earlier build adopted and only turned off is adopted again, off: a duplicate duty rather than a loss.

### Bridge contract for v1.16 apps

- Routes: `GET /scheduled-tasks` lists the tasks not yet done, each with its newest run; `/scheduled-task/create`,
  `update`, `delete`, `enabled`, `run-now` and `runs` act on one task. Every refusal is a typed
  `ScheduledTaskErrorCode`: empty name or prompt, invalid schedule fields, hours outside 1–12, unknown time zone,
  harness or project, a one-off time already past, a value the bridge doesn't know (`unsupportedByBridge`), a missing
  or done task, and Run now's `previousRunActive`.
- A task stores its prompt (text or slash command), project, harness, agent, model, effort, fast mode, worktree switch,
  schedule, IANA zone, missed-run policy, run mode (new session or continue in the same session) and approval mode
  (Ask me or Approve everything, stored as the run session's approval override; questions are never auto-answered).
  An agent request the user allowed can add a shell command that runs before each prompt (see
  [Sesori MCP](sesori-mcp.md)); switching the prompt to a slash command drops it.
- An edit changes future runs only; a paused task stays paused. Changing a same-session task's project, harness or
  worktree switch, or moving it to new session, clears its session. Pausing clears the next run; resuming computes the
  first time after now. Deleting removes the task and its history; its sessions stay as ordinary sessions. A one-off
  completes on its fire, whatever the outcome.
- History keeps each task's newest 20 rows (ran, ran late, skipped, missed, couldn't start) and never trims the latest
  started row. A row that couldn't start records the project folder, harness or model it tried to use. Every change
  and history row emits `scheduledTasks.changed`.
- The bridge reports each session's scheduled mark and arming, and folds a recurring task's runs into one in the All
  count (`TaskRunFoldCalculator`), for v1.16 apps' session lists.

### Schedules and missed runs

- Presets: Once, Every day, Weekdays, Weekly (chosen days), Every few hours (1–12, from a start). Times are computed
  in the task's zone, so 09:00 stays 09:00 across DST. A time inside a spring-forward gap runs as far past the jump as
  it was into the gap; a time that happens twice at fall-back runs once, at the first instant. Every few hours is a
  fixed real-time interval.
- A fire within 2 minutes of its time is on time; later is "Ran late". A task first seen due later (bridge off,
  machine asleep) follows its policy: **Run when it's back** fires once, marked late; **Wait for the next time** writes
  one "Missed" row. Either way the next run is the first time after now, so downtime never piles up runs.
- **Overlap:** while the latest started run's session works or waits on the user, or its prompt went out less than
  30 seconds ago, a due run is recorded "Skipped" and the task advances. A session whose state reads unknown does not
  block.
- At most once: the history row and the advanced next run are written before the prompt is sent, and only while the
  task is unchanged since the fire began; an edit, pause or delete during a fire wins.

### Firing a run

- **New session:** each run creates a session with the task's options, in its own worktree when the switch is on.
  **Continue in the same session:** the first run creates the session; later runs send on its lane. An archived or
  deleted target is replaced by a fresh session.
- A model the harness no longer offers fails the run instead of falling back; an unreadable option list lets it go
  ahead. Stale agent, effort or fast mode is corrected once against the rediscovered catalog.
- A run that can't start records "Couldn't start: <reason>" and logs the error with task and project context but no
  prompt text. A scheduled run also pushes once: title the task name, body a short reason, no session, limited and
  collapsed per task; a tap opens Sesori's home in this app (see [Notifications](notifications.md)). A recurring task
  stays enabled.
- **Run now** fires by the same rules without moving the next run and never compacts first; it is refused while the
  previous run is still going, and answers only once the run's session has started. It sends no push.
- After a new-session run starts, the task's finished run sessions beyond the newest 5 are archived through the normal
  archive flow. Pinned sessions are neither archived nor counted; busy, waiting or unknown sessions stay; a worktree the
  cleanup checks refuse keeps its session and is logged. Archiving never delays or fails a fire.
- A run's "turn completed" push is suppressed until the user sends their own prompt into that session; each new run
  suppresses it again. Question and permission pushes are unchanged.

### Auto-compact

- Only same-session tasks with auto-compact on, while enabled, and only on a harness with
  `supportsCompactionOnRequest`. The bridge asks each run's session at most once.
- **Quiet window:** `min(cache life − 2 minutes, 25 minutes)`, 25 minutes when the harness reports no cache life,
  measured from the later of the session's last activity and the run's fire time.
- After the run, a pass compacts once when the window has passed, the session is quiet, the user hasn't prompted in it
  since the run, and it isn't archived. Busy leaves the run for a later pass; accepted, unsupported and a failed send
  each record `compactRequestedAt`. While a harness process an earlier bridge left in the folder still runs
  ([Plugin setup](plugin-setup-and-lifecycle.md)), nothing is sent or recorded and a later pass tries again; a run due
  then isn't held, and its prompt meets the same check.
- A run due first compacts its quiet session before firing and is held while the session works, up to 10 minutes after
  the ask, then fires or is skipped as overlapping. A run a pass held counts as late, never missed.
- After a bridge restart the window restarts; the bridge forgets that it held a run, so past the grace it follows its
  missed-run policy. An edit that changes the target clears it; turning auto-compact off, moving to new session or
  pausing stops it.

## Regression Levels

| Level | Boundary | Plugins | Platforms | Added coverage |
|---|---|---|---|---|
| L1 Smoke | Not included | Not included | Not included | No additional coverage: tasks are a compatibility path. |
| L2 Routine | Automated and headless bridge | Representative | Headless bridge | The occurrence calculator, run service (overlap, Run now refusal, at-most-once, failure reasons, auto-archive, auto-compact), task service, handlers, failure push and completion suppression suites; shared wire decoding; `legacy_task_adoption_service_test.dart` (tasks deleted with their duties, the fields, off cases, lost command, a failing task staying a task, re-adoption, the owner notice and its resend). Headless: create, edit, pause and delete through the routes with no profile, and a one-off fired a few minutes ahead. |
| L3 Release | Headless bridge, live plugin, client end to end | Representative (Claude Code and Codex) through the local 9router proxy | Headless bridge; headless iOS simulator | Missed runs across a bridge stop under both policies, an overlap skip, Run now refused while a run works, auto-archive keeping pinned, busy and uncommitted-work sessions, the can't-start push in debug events, and one auto-compact after the window. Setting Sesori up with tasks present: the tasks leave `GET /scheduled-tasks` and their duties show in Calendar on the iOS simulator; a task created through the route afterwards is adopted at once. |
| L4 Extended | Relay integration, controlled clock | Representative | Headless bridge; a v1.16 app | A v1.16 app before setup lists, edits and runs tasks live; after setup its list empties and a task it makes is adopted. A real DST transition in a non-UTC zone, a restart during a held run, and an edit racing a fire. |
| L5 Full | Packaged or external | Not included | Real device | Can't-start push receipt and its tap opening Sesori's home; a week-long recurring task across machine sleep. |

## Exploration Guidance

Vary the schedule kind, the zone, and the time relative to the grace. Stop the bridge across a due time, leave a run
waiting on a permission when the next falls due, and archive a same-session target between runs. Set Sesori up with a
mix of enabled, paused, approval-asking and command-carrying tasks, and with a task whose project is gone. Use fixture
projects and prompts only.

## Failure Signals

- A task fires twice for one time, piles up runs after downtime, or replays a paused period.
- A DST change moves a wall-clock task off its local time, or a gap or repeated time runs twice or never.
- A run starts while the previous one works or waits on the user, or an unknown session blocks a task for good.
- A run swaps in another model or continues in an archived session.
- Auto-archive removes a pinned, busy or uncommitted-work session.
- A finished run pushes "turn completed" before the user prompts in it, or two tasks' failure pushes collapse.
- Auto-compact sends while the session works, asks twice for one run, or compacts after a user prompt.
- With a profile, a task keeps running as a task, fires beside its duty, is deleted without a duty, or a v1.16 app
  still lists it; an approval-asking task's duty starts on.
- Without a profile, a task is adopted or stops running.

## Known Limitations

- A sleeping machine is not woken for a run; the missed-run policy decides what happens on wake.
- A crash between the history write and the send loses that run by design.
- A harness's own automatic compaction is not detected, so the bridge may compact once more.
- An adopted duty starts with the orchestrator as owner until it reassigns it; history rows are not carried over.

## Sources

- [Sesori agents and Calendar](sesori-agents-and-calendar.md), [Sesori MCP for agents](sesori-mcp.md),
  [Notifications](notifications.md), [Session archiving and deletion](session-archiving-and-deletion.md),
  [Compaction on request](../HARNESS_CAPABILITIES.md#compaction-on-request).
- Bridge: `legacy_task_adoption_service.dart`, `scheduled_task_service.dart`, `scheduled_task_run_service.dart`,
  `scheduled_task_compaction_service.dart`, `scheduled_task_occurrence_calculator.dart` under
  `bridge/app/lib/src/services/`, with tests under `bridge/app/test/bridge/services/`.
- Shared: `scheduled_task.dart`, `scheduled_task_requests.dart` and `task_run_fold_calculator.dart` in
  `shared/sesori_shared`.
- Plans: [.plan/completed/scheduled-tasks/PLAN.md](../../.plan/completed/scheduled-tasks/PLAN.md); sesori-pivot
  step 27 in [TRACKER.md](../../.plan/completed/sesori-pivot/TRACKER.md).
