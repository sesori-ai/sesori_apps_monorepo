# Sesori pivot: orchestrator chat, profiles, agents, work lists, duties, inbox (final, second architecture review applied)

## Summary

Sesori becomes one chat with an orchestrator called "Sesori", running on the user's computer through the existing bridge.

**Profiles.** A computer holds one or more **profiles**. Each profile is a separate Sesori with its own orchestrator, agents, skills, duties, inbox and To-dos, and all of them keep running in the background. Shared across profiles:
- sign-ins;
- harness detection;
- the check-in settings, including one daily cap for the whole computer.

**Agents.** Behind each orchestrator are long-lived named agents. Each agent has exactly one conversation: an internal session that the bridge owns.

**Building blocks.** Everything is built from parts the bridge already has.
- **Messages:** `message_agent` and `message_sesori` steer into a running turn where the harness can. Otherwise they arrive after the turn ends. Delivery is at-least-once.
- **Work lists:** every agent and every orchestrator keeps a stored list of work items. It is separate from the user's To-dos.
- **Duties:** reminders owned by an agent. When one fires, it adds a work item to its owner's list and sends a short notice. A duty fires on a schedule, or when its script reports something new.
- **Pre-pivot tasks:** they keep working as 1.x tasks until Sesori is set up. Setup converts them into duties in the "Main" profile, and Sesori reassigns them.
- **Questions and To-dos:** question pages, reusing the `send_page` page model and screen, plus To-dos. Both live in tables keyed to the profile, never on the question flow that blocks a session. Every answer and every outcome goes to Sesori, which passes it on.
- **Check-ins:** a bridge timer plus the existing wake-ups, with a count cap for the whole computer.
- **Learning:** each agent has one instructions file. Everything else it learns is a skill.

**Layout.**
- **Phone:** the header reads "Sesori · <profile> ▾" and opens the profile sheet. The tabs are Chat · Questions · To-dos, with header icons for Calendar and Agents.
- **Desktop (D1):** the chat sits in the middle, with a right side panel the user can resize or hide. The panel's tabs are Questions · To-dos · Calendar · Agents. The profile switcher sits in the title bar.
- **Scope:** everything shows only the open profile.

The chat reuses the existing transcript and composer, pointed at the orchestrator session of the open profile.

**Grounding note.**
- File references are from `origin/main` at d7a0a00ac0, so rebase before step 1.
- Session Changes/diffs is being removed in #3030 and #3032 and is out of scope here.
- Side chats stay on Sesori's chat. "Merge into chat" is being built separately.

**Wire decision: a clean break.** Ship as **2.0.0**, with a one-way gate.
- **New app, older bridge.** The new app reads `HealthResponse.version` for each computer. Below 2.0.0 it shows "Update Sesori on this computer" (`bridgeUpdateHowTo`).
- **v1.16 app, 2.0 bridge.** The bridge updates itself, so v1.16-only users get 2.0 without doing anything. Everything they use keeps its 1.x behaviour: scheduled tasks and the `tasks` tool group, `send_page` and marker pages, and every 1.x route.
- **After setup.** Pivot state only appears once Sesori is set up, which needs the 2.0 app. A v1.16 app then shows the pivot sessions as "No project" sessions, and refuses to archive or delete them with a clear error.
- **Desktop.** The desktop app bundles its own bridge.
- **1.x leftovers.** Everything kept only for 1.x goes into `CLEANUP.md` and is removed by a separate later plan.

## Reused

| Need | Existing piece (bridge unless noted) |
|---|---|
| Notices that steer or arrive after the turn | `SessionNoticeService.deliver` with `SessionNoticeTiming.derived`. It steers when the plugin declares `PluginBusyPromptHandling.steer` (Claude Code, Codex, OpenCode, Pi, Oh My Pi) and waits for the turn to end on `stopTurn` harnesses. It never delivers while a session is `awaitingUser`. It returns `SessionNoticeOutcome` (including `dropped`) and never throws. Text framing: `buildSessionNotice`/`parseSessionNotice` (`sesori_bridge_foundation/.../system_context.dart`). Rows: `sesoriNoticeRow` (`plugin_message_mapper.dart`). |
| Running harness sessions | `SessionCreationService` (project-less sessions in `sesoriScratchDirectory()`), `SessionPromptService`, the per-session YOLO override, `ProjectMutationService.openProject` for a folder |
| Sesori MCP tools | `SesoriMcpRequestDispatcher` (`_dispatch` → `grantedGroups`, `initialize` instructions per group), `SesoriToolGroup`, `SesoriMcpAccessService`, `BridgeSesoriMcpAccessImpl`, `SesoriMcpGrantRepository` |
| Work-list and message rows, with no new table | `sesori_tool_session_records` through `SesoriToolRecordDao`. Rows are deleted along with their session. |
| Duty schedules and timer | `TaskSchedule`, `ScheduledTaskOccurrenceCalculator`, `ScheduledTaskTimerListener` (a 30-second pass) |
| Duty scripts and legacy commands | `ScheduledCommandService` (the only owner of commands: it stops them on shutdown and sweeps their output), `ScheduledCommandRepository.run`, the `ScheduledCommandResult` union, `ShellCommandApi` |
| Per-profile data folders | `sesori_bridge_foundation/.../sesori_data_directory.dart` (next to `sesoriScratchDirectory()`), `FilesystemApi` |
| Agent rhythm | `schedule_wakeup` / `session_wake_ups` / `SessionWakeUpService` |
| Question page model and screen | `PendingPage`, `AgentPageService`'s answer validation, client `question_page_screen.dart` |
| Session events | `SessionEventDispatcher.events` (`NormalizedSourcedBridgeEvent`; questions arrive as `NormalizedOtherEvent(BridgeSseQuestionAsked)`) |
| Startup hook | `OrchestratorSession.start()`, right after `_interruptedTurnListener.start()` |
| Push | `CompletionPushListener` (the injected `_isUnattendedTaskRun` pattern), `ScheduledTaskFailurePushListener` (an injected source stream feeding `PushDispatcher`), `NotificationEventType` with an `unknown` fallback |
| Rejecting native questions | `QuestionRepository.rejectQuestion` |
| The bridge's own transcript copy | `chat_history.db` (used later for the harness change and the profile merge) |
| PR monitor, side chats | Unchanged |
| Client | `session_detail/*`, `SessionDetailCubit`, `transcript_builder.dart`, `SelectedComputerService`, `ConnectionService` (`events`, `status`), `module_persistence` `PersisterRepository`, `BridgeSettingsService`, the scheduled-task formatting widgets, settings screens. On desktop, the resize and collapse handle in `DesktopCockpitShell`. |

## Removed in phase 1

**Client (mobile, desktop, shared):**
- The session list home and New session.
- Projects: the list, the picker and Settings › Projects.
- The session picker, prompt search and session search.
- Archived sessions.
- The scheduled tasks list, detail and editor. Calendar replaces them.
- The `/pull-requests` screen.
- The fork and send-to-session flows.
- The desktop session sidebar and `DesktopSidebarCubit`.
- The cubits only those screens use: `all_sessions`, `new_session`, `project_inventory`, `scheduled_task_editor`, `scheduled_tasks`, `session_launch`, `session_list`, `session_prompts`, `session_search`, `pending_session_archive` and `pull_request_watches`.
- Their routes, l10n strings and tests.

Side chats (`side_chat`) are **kept**.

**Bridge:** nothing is removed. Pivot sessions simply never get the `tasks` and `pages` groups. Kept for 1.x and listed in the ledger:
- the `tasks` group and `ScheduledTaskAgentService`;
- `send_page` and marker pages;
- `marksOfSessions`;
- the 1.x routes.

## Decisions

- **Naming:**
  - `SesoriProfile` / `sesori_profiles`.
  - `SesoriAgent` / `sesori_agents` ("agent" alone already means a harness agent, and `AgentPage`).
  - **Work list** (`WorkItem`).
  - **Duty** (`sesori_duties`).
  - **Question page** (`sesori_question_pages`).
  - **To-dos** (`sesori_todos`).
  - **Instructions:** each agent's AGENTS.md.
- **Profiles:**
  - **Keys.** Every pivot table holds a `profileId` foreign key to `sesori_profiles`, not a session key: agents, duties, question pages and To-dos. Work lists and messages are records of an agent's session, so their profile comes from that agent.
  - **Files.** Profile folders come from two foundation functions, both next to `sesoriScratchDirectory()`:
    - `sesoriProfileLearningDirectory({required profileId})`;
    - `sesoriDutyStateDirectory({required profileId, required dutyId})`.

    Repositories take the resolved root through their constructor, so tests pass temporary folders.
  - **One orchestrator each.** A profile has at most one orchestrator, enforced by a partial unique index on `(profileId) WHERE kind = 'orchestrator'`.
  - **Main.** "Main" is created at first setup.
  - **Global settings.** `checkIns` (cadence, quiet hours, and a daily cap that is one budget per computer).
  - **Background.** Every profile runs in the background.
  - **Push.** Urgent pushes come from any profile and name it.
- **Foreign keys and deletes.**

  | Column | References | ON DELETE |
  |---|---|---|
  | `sesori_agents.profileId` | `sesori_profiles` | CASCADE |
  | `sesori_agents.sessionId` | sessions | CASCADE |
  | `sesori_duties.profileId` | `sesori_profiles` | CASCADE |
  | `sesori_duties.ownerAgentId` | `sesori_agents` | SET NULL: the duty goes back to the orchestrator |
  | `sesori_question_pages.profileId` | `sesori_profiles` | CASCADE |
  | `sesori_question_pages.forAgentId` | `sesori_agents` | SET NULL |
  | `sesori_todos.profileId` | `sesori_profiles` | CASCADE |
  | `sesori_todos.forAgentId` | `sesori_agents` | SET NULL |

  - Profiles are only archived in phase 1, never deleted, so the profile cascades matter only to later deletion.
  - A delete reported by the harness does not delete the bridge row (`SessionEventService` drops it), so the roster row stays; recovering from a harness-side delete would need its own design.
- **Recovering a lost orchestrator.** If a profile has no orchestrator (setup failed after writing it):
  - `GET /sesori` reports the profile's `orchestrator` as null.
  - The bridge recreates the orchestrator in the same profile with `sesori_profiles.orchestratorPluginId`.
  - Duties, question pages, To-dos, instructions and skills are kept, because they are keyed to the profile. Only the old orchestrator's work list is lost.
  - The user sees a "Sesori restarted" line, from the `sesoriRestarted` notice on the new brief.
- **Permissions and tool grants.**
  - Sesori and every agent run with the YOLO override. Feature 56 (Later phases) replaces it with auto mode or auto-approve, for Sesori's own session too.
  - Grants use mechanism (b), described under step 3: the bridge always mints a token once any profile exists, then narrows the groups for each bound caller in `tools/list` and `tools/call`.
  - Pivot sessions get every group except `tasks` and `pages`, whatever the toggles say.
  - Non-pivot callers are limited to their toggles, until Q2 (Later phases) gives them no Sesori groups once the computer has a profile.
  - Neither the plugin interface nor any plugin changes.
  - Duty scripts don't change who is trusted to run what: they are shell commands an agent can already run under YOLO.
- **Routing.** Page answers, To-do outcomes and Can't do go to the orchestrator of their profile, which is resolved when the notice is delivered. `for_agent` is only a display tag and context for Sesori.
- **Delivery.**
  - **At-least-once.** `deliver(build:, onSent:)` builds the notice from every unsent item for that recipient. It sends, then stamps after a successful send, inside the session's lane. A crash between the send and the stamp duplicates a notice. Nothing is lost.
  - **Retries.** A delivery that ends `dropped` stays unstamped. Either the next `deliver` to that session picks it up, because `build` gathers all unsent items, or the next startup does.
  - **Startup.** Every outbox service has `resumePending()`. `OrchestratorSession.start()` calls them all, unawaited, right after `_interruptedTurnListener.start()`.
  - **Timer pass.** No timer pass awaits `deliver`, so a waiting notice never stalls the shared timer pass that 1.x tasks also use.

  | Delivery | Timing | Why |
  |---|---|---|
  | `message_agent`, `message_sesori`, Sesori's edits to an agent's work list | Steer | These are turns between peers (user decision). |
  | Page answers, To-do outcomes | Steer | This is the user's input, and Sesori may be waiting on it. |
  | Duty notices (schedule or script) | After the turn | The item is already on the list. |
  | Check-ins | After the turn; at most one waiting per profile | A check-in has nothing to add to a busy turn. |
  | Skill learned, reassignment, script failure, resume summary, question guidance, "Sesori restarted" | After the turn | Informational or housekeeping. |

  On `stopTurn` harnesses, steering falls back to after the turn. Among the harnesses that inject tools, that means Grok and Copilot. This is recorded in HARNESS_CAPABILITIES.
- **Notice wire.**
  - **Foundation side.** The `system_context.dart` frame carries only a `kind` string and a raw JSON map, because foundation doesn't depend on `sesori_shared`.
  - **Shared side.** `plugin_message_mapper.dart` is the only place that decodes the frame into the Freezed `SesoriNotice` union (`MessageAssistant.notice`), with an `unknown` fallback.
  - **Payloads.** Every payload carries what it needs to display (agent name, pluginId, page ids), so the mapper stays pure.
- **Sessions.**
  - Each agent has one conversation. Agents are project-less unless `create_agent(folder)` is given, in which case `ProjectMutationService.openProject` resolves the folder to a catalog project.
  - Eligible harnesses are those with `injectsSesoriTools`. They are sent on the wire through `GET /sesori`.
- **Role checks on every call.** Each tool checks the caller's role and profile.
- **Pause.** An agent is paused when `sesori_agents.pausedAt` is set (with a reason).
  - Messages wait in the outbox, because `build` returns nothing for a paused recipient. Feature 25b (Later phases) makes new `message_agent` sends to a paused agent fail instead; messages already waiting at pause time still go out on resume.
  - Work-list edits and duty fires still change the list but send no notice.
  - Wake-ups and check-ins are held.
  - Answers are unaffected, because they go to the orchestrator.
  - `resume_agent` clears `pausedAt`, calls `SesoriMessageService.resumePending(agentId)`, and sends one summary notice of the items changed since the pause.
  - The orchestrator can't be paused.
- **Sub-tasks** use the harness's own sub-agents. Gaps go in HARNESS_CAPABILITIES.
- **Question pages.** A page stops taking new questions once it is first opened (`openedAt`).
- **Instructions and skills.**
  - Each agent and each orchestrator has one instructions file, and only the owner edits it. Sesori asks an agent for changes with `message_agent`.
  - `get_brief` delivers the instructions. Everything else is a skill.
- **Cleanup ledger.** `.plan/active/sesori-1x-removal/CLEANUP.md` (moved there at step 33) lists what only 1.x needs. Every step appends to it. Removal is a separate later plan.

## Phase 1

**PR rules.**
- Titles: `<emoji> [sesori-pivot] <description> [step x/33]`.
- Bridge steps: `make analyze` plus the focused `dart test`. Client steps: `dart analyze` plus the owning module's tests.
- Wire models are Freezed models in `shared/sesori_shared`.
- **Bridge layers:** tool group or route → Service (Layer 3) → Repository (Layer 2) → Drift DAO or API (Layer 1). Listeners (Layer 4) call only services.
- **Client layers:** Api → Repository → Service → Cubit (`module_core`), with widgets in `module_app_ui`.
- **Simulator checks:** only on a headless iOS simulator with fixture data. The bridge uses `--data-dir` in a temporary folder and a temporary HOME, so nothing touches real harness configs or `~/.config/sesori`.
- "Ledger" lists what each step appends to `CLEANUP.md`.

**1 🌱 Raise the plan.**
- Create `PLAN.md`, `TRACKER.md` and `CLEANUP.md`.
- Seed the ledger with:
  - project routes, catalog import and the glossary;
  - fork, send-to-session, pins, new-session defaults, session search and the prompt index;
  - the `tasks` group and `ScheduledTaskAgentService`;
  - `send_page` and marker pages (`interactionKind: page`);
  - `marksOfSessions`.
- *Verify:* read-through.

**2 🚧 Profiles, roster and the notice wire (bridge foundation, bridge, shared).**
- Schema 36 (schema only):
  - `sesori_profiles(id, name, orchestratorPluginId, createdAt, archivedAt?)`.
  - `sesori_agents(id, profileId, kind orchestrator|agent, name, label?, sessionId, pluginId, pausedAt?, pauseReason?, createdAt)`, with the foreign keys from Decisions and the partial unique index.
- `SesoriProfileRepository` holds a synchronous `hasProfiles` snapshot, loaded at startup and updated on create, for `mint`.
- `SesoriAgentRepository` provides role, profile and pause lookups by session, plus an in-memory set of pivot session ids for the grant checks.
- Foundation `buildSessionNotice`/`parseSessionNotice` gain an optional `{kind, payload: Map<String, Object?>}` frame.
- Shared `SesoriNotice` union: `unknown` and `harnessSet{pluginId, harnessName}`, decoded only in `plugin_message_mapper.dart`.
- *Verify:*
  - Migration test from 35.
  - Frame round trip, including kinds the mapper doesn't know.
  - Mapper tests, live and on reload.
  - The unique index rejects a second orchestrator in a profile.

**3 🚧 Setup and the always-on grant (bridge, shared).**
- `SesoriSetupService.setUp(profileName, pluginId)`:
  - writes the profile row first, so `mint` sees a profile;
  - creates the orchestrator's project-less session with YOLO;
  - sends the opening brief carrying `harnessSet`, which shows as "Sesori now runs on X".
- `GET /sesori` returns `SesoriState{profiles[{id, name, openCount, orchestrator{projectId, sessionId}?}], eligibleHarnesses[{pluginId, name, available}]}`. Eligible harnesses come from `injectsSesoriTools`.
- `POST /sesori/setup`.
- **Grant, mechanism (b).** These changes are app-only, so the plugin interface and plugins are out of scope.
  - `BridgeSesoriMcpAccessImpl.mint()` mints `toggles ∪ (hasProfiles ? pivotGroups : ∅)`. It still returns null only when that set is empty.
  - `SesoriMcpAccessService.groupsFor(token)` replaces `grantedGroups` in `SesoriMcpRequestDispatcher._dispatch`. That method already serves `initialize`, `tools/list` and `tools/call`. The rules:
    - unbound token → the minted set;
    - bound pivot session → minted minus `tasks` and `pages`;
    - bound non-pivot session → minted ∩ current toggles.
  - Before binding, a non-pivot launch may briefly list pivot tools. Calls from it are still refused, because the caller is unresolved or has no pivot role.
- *Verify:*
  - Service and route tests with `FakeBridgePlugin`.
  - With the master switch off and a profile present: a pivot session lists its groups, and a non-pivot session lists none.
  - With no profile, minting behaves as today.

**4 ⚙️ Guards and orchestrator recovery (bridge).**
- `SessionLifecycleService.updateArchiveStatus` and `SessionDeletionService.deleteSession` refuse pivot sessions with `SesoriSessionProtected`. The handlers map this to a plain error message that the v1.16 app shows.
- `AgentQuestionGuardListener` subscribes to `SessionEventDispatcher.events`. It matches `NormalizedOtherEvent(event: BridgeSseQuestionAsked(...))` and keys on `displaySessionId ?? sessionID`, as `orchestrator.dart` does.
  - For agent sessions, `SesoriGuardService` rejects the question through `QuestionRepository.rejectQuestion`.
  - It then sends an after-turn `questionGuidance` notice: "ask through `message_sesori`".
- `OrchestratorSession.start()` calls `SesoriSetupService.ensureOrchestrators()`, which starts the profile's harness, rechecks tool support and recreates any missing orchestrator for a profile that isn't archived, with the `sesoriRestarted` notice. Failures retry at the next start. No deletion trigger: no flow deletes a Sesori session's bridge row.
- **Push.** `CompletionPushListener` gets `isSesoriAgentSession` and `isSesoriOrchestratorSession` predicates mapped from `SesoriAgentRepository`, and reads whether the latest prompt is a stamped Sesori notice from `PushSessionStateTracker`.

  Agents never push. The orchestrator pushes only for turns the user started.
- *Verify:*
  - Archive and delete are refused.
  - A fake question is rejected and followed by guidance.
  - A profile left without an orchestrator gets one at the next start when its harness is available and still supports Sesori, and keeps duties, pages and To-dos.
  - Push matrix.
- *Ledger:* push paths that only serve user-visible sessions.

**5 🚧 Agent roster tools and instructions storage (bridge foundation, bridge, docs).**
- Add `sesoriProfileLearningDirectory({required profileId})`.
- `LearningRepository` over `FilesystemApi` handles instructions only for now: `instructions/<agentId|orchestrator>.md`, about 4 KB at most.
- `agents` group → `SesoriAgentService`:
  - **Orchestrator:** `list_harnesses` (same source as `GET /sesori`), `create_agent(name, role, harness, model?, folder?, label?)`, `list_agents`, `resume_agent`.
  - **Agents:** `pause_self(reason)`.
  - **Both:** `get_brief`, which returns the instructions.
  - `create_agent` sets YOLO, uses the folder's catalog project, and seeds the instructions from `role`.
- Route: `GET /agents?profile=`.
- The group's MCP `instructions` say "after compaction, call `get_brief`". Every harness that injects tools receives them.
- *Verify:*
  - Role and profile refusals.
  - Folder → project.
  - Pause and resume.
  - `tools_list.json` golden.

**6 ⚙️ Messaging outbox (bridge, shared, docs).**
- `SesoriMessageRepository`, directly on `SesoriToolRecordDao` (records `messages`, keeping the newest 200).
- `SesoriMessageService`: `message_agent`, `message_sesori`, `resumePending({agentId?})`.
- Route: `GET /agents/:id/messages` (the Talk tab).
- `SessionNoticeService.deliver` changes from `claim` to `build` + `onSent`, and every existing caller is moved over.
- New variant `agentMessage{messageIds, agentId, agentName, direction}`.
- HARNESS_CAPABILITIES row: ✅ Claude Code, Codex, OpenCode, Pi, Oh My Pi; ⬜ Grok and Copilot, which get messages after the turn.
- resume_agent delivers anything waiting, and a new agent gets a short opening message like setup's.
- *Verify:*
  - Steers on a `steer` fake and waits on a `stopTurn` fake.
  - A `dropped` delivery is picked up by the next `deliver` and by `resumePending`.
  - A crash after the send produces at most one duplicate.
  - A paused agent holds its messages.

**7 ⚙️ Work lists (bridge, shared).**
- `WorkListRepository`, directly on `SesoriToolRecordDao`: Freezed `WorkItem`, keeping the newest 50 completed items.
- `WorkListService`, used by the `work` group, the duty fire path and `GET /agents/:id/work`.
- Tools: `list_work`, `get_work_item`, `add_work_item`, `update_work_item`, `complete_work_item`, and adding, updating and completing subtasks.
- The orchestrator can edit any agent's list in its profile. The agent gets a steered `workChanged` notice, held while the agent is paused.
- *Verify:*
  - Create, read, update and delete for items and subtasks.
  - One notice per edit.
  - Rows are deleted with their session.

**8 🚧 Duties and Calendar data (bridge, shared).**
- Schema 37 (schema only): `sesori_duties(id, profileId, ownerAgentId?, name, label?, cadenceJson, workTemplateJson, enabled, nextDueAt?, needsReassignment, createdAt, updatedAt)`.
  - A null owner means the profile's orchestrator.
  - The target session is derived from the owner when the duty fires.
- `DutyRepository` → `DutyService`:
  - Sealed `DutyCadence.scheduled(TaskSchedule, timeZone)`.
  - `WorkTemplate{name, summary, details?, subtasks, command?}`.
  - `runDue()` uses its own lock. `fire(duty, details?)` adds a work item through `WorkListService`, then starts an after-turn `dutyFired{dutyName, itemName, subtaskCount}` notice without awaiting it. The notice is skipped while the owner is paused.
- `ScheduledTaskTimerListener`'s pass calls, in order: the existing `ScheduledTaskRunService.runDue()`, `dutyService.runDue()`, then (step 10) `dutyScriptService.runDue()`.
- `duties` group:
  - **Orchestrator:** `create_duty`, `update_duty` (including `owner`), `delete_duty`, `list_duties`.
  - **Owner:** `update_duty`.
- Route: `GET /calendar?profile=`, covering the next 14 days.
- *Verify:*
  - One item and one notice per fire.
  - Changing the owner moves the next fire.
  - A slow notice doesn't delay a 1.x task due on the same pass.
  - Deleting the owner hands the duty to the orchestrator.

**9 ⚙️ Pre-pivot tasks join Main (bridge).**
- When Main's orchestrator is created, `SesoriSetupService` calls `DutyService.adoptLegacyTasks()`:
  - Every `scheduled_tasks` row becomes a Main duty with `needsReassignment`. The name and prompt text are kept verbatim.
  - A task's `command` becomes `WorkTemplate.command`. It runs through `ScheduledCommandService` when the duty fires, and its output is appended to the item's details.
  - The original task is deleted in the same transaction (step 27; it was disabled before).
- `DutyService.resumePending()` sends one after-turn `reassignDuties{dutyIds}` notice and clears the flags in `onSent`.
- Tasks a v1.16 app creates after setup stay 1.x tasks (ledger). Feature 40 changed this in step 27, with Sesori decision (a), 2026-12-09: they are now
  adopted on every task change, enabled whatever their approval mode (still off if paused or their command's
  folder is gone); tasks from before setup keep this step's rule.
- *Verify:*
  - Fixture with new-session, same-session and command tasks.
  - No duties exist before setup.
  - The reassignment notice is sent once, and is sent again after a crash that happens before the stamp.

**10 ⚙️ Duties triggered by a script (bridge foundation, bridge, shared).**
- New cadence variant `DutyCadence.script(script, everyMinutes ≥ 1)`. No schema change.
- Add `sesoriDutyStateDirectory({required profileId, required dutyId})`.
- `ScheduledCommandService.runForResult(outputKey, command, workingDirectory, timeout, environment)`. `environment` is threaded through `ScheduledCommandRepository.run` and `ShellCommandApi.run`.
- `DutyScriptService` (Layer 3, depends on `DutyService` and never the reverse):
  - Its `runDue()` starts the scripts that are due without awaiting them, so the timer pass is never held. It never runs a duty's script twice at once.
  - Each script runs in the owner's folder (or the orchestrator's scratch folder), with a 60-second timeout and `SESORI_DUTY_STATE_DIR` and `SESORI_DUTY_ID` set.
  - Exit 0 with non-empty stdout calls `DutyService.fire(duty, details: stdout ≤ 4 KB)`. Anything else is a quiet tick.
  - It owns the failure counter. Three failures in a row send one after-turn `dutyScriptFailing{dutyId, lastLines}` notice to the orchestrator. The next such notice can only come after a success. The counter resets on restart.
- Script ticks don't count against the cap.
- *Verify:*
  - With a fake shell: a fire carries stdout; empty output stays quiet; three failures produce one notice; ticks don't overlap; the environment is passed; scheduled duties and 1.x tasks fire on time while a script runs.
  - One real-shell test using the state folder.

**11 ⚙️ Inbox storage, tools, routes and push (bridge, shared).**
- Schema 38 (schema only):
  - `sesori_question_pages(id, profileId, pageJson PendingPage, priority urgent|high|normal|whenever, forAgentId?, status pending|answered|dismissed, outcomeJson?, createdAt, openedAt?, settledAt?, notifiedAt?)`.
  - `sesori_todos(id, profileId, title, details, priority, forAgentId?, status open|done|cantDo, note?, createdAt, settledAt?, notifiedAt?)`.
  - `agent_pages` is unchanged.
- `QuestionPageRepository` and `TodoRepository` → `InboxService`. `AgentPageService`'s answer validation is extracted into a pure `PageSubmissionValidator`, which both services use.
- `inbox` group (orchestrator only):
  - `file_question_page`;
  - `list_question_pages`;
  - `add_to_question_page`, a conditional update refused once the page is opened or settled;
  - `file_todo`.
- Routes:
  - `GET /inbox?profile=`;
  - `POST /inbox/page/open` (stamps `openedAt`);
  - `POST /inbox/page/submit` (same body as `/page/submit`, partial answers allowed);
  - `POST /todo/settle`.
- SSE event `SesoriInboxCounts{profileId, questions, todos}`.
- `InboxPushListener` (`push/`) is modelled on `ScheduledTaskFailurePushListener`. It takes an injected `Stream<InboxUrgentPush{profileName, itemId, title}>` from `InboxService` and sends it through `PushDispatcher` as the new `NotificationEventType.inboxUrgent`. v1.16 decodes that type as `unknown`.
- *Verify:*
  - The orchestrator stays promptable while a page is open.
  - Adding questions is refused once the page is opened.
  - Partial submit works.
  - Push is limited to urgent items and names the profile.

**12 ⚙️ Combined answers to Sesori (bridge, shared).**
- Each submit or settle calls `InboxService.deliverAnswers(profileId)`. The recipient is resolved then: the profile's orchestrator, with `derived` timing.
- `build` gathers both tables' items with `notifiedAt` null into one `pagesAnswered{pageIds, todoIds}` notice: answers by page with their `for <agent>` tags, plus To-do outcomes and Can't do notes.
- `onSent` stamps the items. `InboxService.resumePending()` is called at startup.
- *Verify:*
  - Three submits on a `stopTurn` fake arrive as one notice.
  - A `dropped` delivery is resent by the next submit.
  - Nothing is lost across a crash.

**13 ⚙️ Check-ins (bridge, shared).**
- New global setting `checkIns {cadenceMinutes, quietHours, dailyCheckInCap}`.
- `CheckInService` (Layer 3) owns the cap for the whole computer, quiet hours, and the one waiting check-in per profile.
- `CheckInTimerListener` has it send after-turn `checkIn` notices to the orchestrator of each profile that isn't archived. Agents get no timer check-ins.
- `SessionWakeUpService` calls `CheckInService.allowProactive(sessionId)` before an agent's wake-up. That enforces the cadence floor, quiet hours, pause and the cap.
- Duties, scripts, messages and answers don't count.
- *Verify:* injected clock, two profiles sharing one cap.

**14 ⚙️ Spotting Sesori tool calls (plugin interface, 5 plugin families, shared, docs).**
- `PluginMessagePartTool.sesoriTool?` maps to `MessagePartTool.sesoriTool`.
- HARNESS_CAPABILITIES rows.
- *Verify:* mapper tests per plugin, live and from history.

**15 ⚙️ Skills (bridge, shared).**
- `LearningRepository` gains `skills/<slug>/SKILL.md` with `scope: everyone|sesori|agent` and `agents`. "Everyone" means everyone in the profile.
- `LearningService`, through the `learning` group:
  - `update_instructions` (own file only);
  - `read_skill`, `save_skill`, `attach_skill`;
  - `share_skill` (orchestrator only).
- `get_brief` and duty notices carry a skill index. The orchestrator sees only the names of per-agent skills.
- After-turn `skillLearned{skillId, name, scope}` notice.
- Routes: `GET /agents/:id/skills` (instructions, own skills, then shared), `GET /skills?profile=`, `POST /skills/:id/unshare` (Undo).
- *Verify:* scope and profile filtering, Undo, the size cap.

**16 ⚙️ More than one profile (bridge, shared).** *(Profile PR 1)*
- `POST /sesori/profiles {name, pluginId}` runs setup for a new, empty profile.
- `openCount` per profile counts open questions plus To-dos.
- *Verify:* two-profile loop tests covering separate rosters and inboxes, one shared cap, push naming its profile, and recovery in one profile leaving the other untouched.

**17 🚧 Client foundation and version gate (`module_core`, shared).**
- `SesoriApi` → `SesoriRepository` (wraps `GET /sesori`, setup, profiles).
- `SesoriProfileService` (Layer 3):
  - It owns the open profile for each computer, as `ValueStream<SesoriProfileSelection?{bridgeId, profileId}>`, persisted through `PersisterRepository` keyed by bridge id.
  - It reads the computer from `SelectedComputerService.targetBridgeId()` and follows `ConnectionService.status`.
  - It holds the 2.0.0 gate state for each computer, from `ConnectionService.lastHealth`.
- `SesoriHomeCubit` subscribes to it.
- App version 2.0.0.
- *Verify:* service and cubit tests, including switching computers and remembering the open profile for each.
- *Ledger:* client `COMPATIBILITY` defaults for pre-2.0 bridges, `HealthResponse.bridgeKind`, the older-bridge notices.

**18 🚧 Phone shell, tabs and first run (`module_app_ui`, `app`).**
- New `AppRouteDef`s.
- First run as drawn: pick a harness, and the chat opens with "Sesori now runs on X".
- Tabs Chat · Questions · To-dos with counts; header icons Calendar and Agents.
- Chat is `SessionDetail` bound to the open profile's orchestrator.
- `InboxApi` → `InboxRepository` is introduced here for the counts:
  - It consumes the `SesoriInboxCounts` SSE event from `ConnectionService.events`.
  - `SesoriHomeCubit` reads the tab counts from it.
- A profile whose `orchestrator` is null shows "Sesori is restarting…".
- *Verify:* widget tests; simulator run.

**19 ⚙️ Profile switcher (`module_core`, `module_app_ui`, `app`).** *(Profile PR 2)*
- `ProfileSwitcherCubit` subscribes to `SesoriProfileService.computer` (the list and the open profile, which the service already loads) and `InboxRepository` (badges).
- The header "Sesori · <profile> ▾" opens a sheet with one row per profile and its badge, plus "+ New profile". A new profile gets its own first run: a name, then a harness.
- Choosing a profile calls `SesoriProfileService.select`, and every pivot cubit reloads.
- *Verify:* cubit tests; simulator run switching between two fixture profiles.

**20 ⚙️ Chat cards and folded agent talk.**
- Folding lives in `module_core` `transcript_builder.dart`. Runs of `agentMessage` notices and `message_agent` parts become "Sesori talked with SEO and Billing · 5 messages ›", which expands in place.
- Cards in `module_app_ui`:
  - check-in;
  - duty (scheduled or script);
  - skill, with Undo;
  - answered pages, which reopen from `pageIds`;
  - "Sesori now runs on X" and "Sesori restarted".
- *Verify:* builder unit tests; simulator check for jumps.

**21 ⚙️ Questions and To-dos.**
- `InboxCubit` subscribes to `SesoriProfileService` and reads `InboxRepository` (`GET /inbox`, `/inbox/page/open`, `/inbox/page/submit`, `/todo/settle`).
- Widgets in `module_app_ui`:
  - pages by priority, each with `for <agent>` and a question count;
  - `question_page_screen`, which takes its load and submit through an injected source, so `PendingPageService` (1.x) and `InboxRepository` both drive it, and which allows partial submit;
  - an Answered section;
  - To-dos with Done, and Can't do with a note.
- *Verify:* cubit tests; a simulator run that answers page 2 of 3 and reopens it from Answered.

**22 ⚙️ Agents, the agent page and Calendar.**
- `AgentsApi` → `AgentsRepository` covers agents, work, messages, skills and unshare. `CalendarApi` → `CalendarRepository` covers `/calendar`.
- `AgentsCubit`, `AgentDetailCubit` and `CalendarCubit` all subscribe to `SesoriProfileService`.
- Widgets in `module_app_ui`:
  - Agents list: name, harness, state, label.
  - Agent page, read-only in this step (Later phases add Stop turn, Pause/Resume and a model picker for 25b and 22), with tabs **Talk · Work · Skills**:
    - Work has a **Recurring** section, with script duties shown as "checks every N min".
    - Skills shows the instructions, then the agent's own skills, then shared ones.
  - "Ask Sesori about <name>".
  - Calendar: a day-by-day agenda.
- *Verify:* cubit and widget tests; simulator run.

**23 ⚙️ Desktop D1 shell (`module_desktop_core`, `desktop`).**
- `DesktopSidePanelCubit` keeps its own persisted keys: width, hidden and tab.
- The chat sits in the middle. The right panel hosts the `module_app_ui` widgets from steps 21–22, with resize and collapse-on-drag mirrored from the cockpit shell.
- The profile switcher sits in the title bar and reuses `ProfileSwitcherCubit`.
- *Verify:* desktop widget tests for resize, hide and restore.

**24 🌿 Settings.**
- `SesoriSettingsCubit` subscribes to `SesoriProfileService`:
  - check-ins (global), through the existing `BridgeSettingsService`;
  - Skills for the open profile (Everyone, Sesori-only, per agent), through `AgentsRepository`;
  - "Sesori's AI", which shows the current harness.
- *Verify:* widget tests; simulator run.

**25–31 🚧 Remove the old client UI, one feature per PR.** Each PR compiles on its own.
- 25: sessions and New session.
- 26: projects.
- 27: scheduled tasks.
- 28: fork and send-to-session.
- 29: search and prompts.
- 30: the PR screen and archived sessions.
- 31: desktop leftovers (the session sidebar and `DesktopSidebarCubit`).

These PRs are almost all deletions, and several are well over 1,500 lines (`session_list` alone is about 11.9k). That is accepted because each one is a single feature.
- *Verify:* analyze is clean; no orphaned routes, l10n strings or DI registrations; the smoke test targets Chat (step 25).
- *Ledger:* bridge routes that lost their last caller in the new app.

**32 🌱 Regression docs.**
- New: `sesori-orchestrator.md`, covering profiles, recovery, duties, scripts, the inbox, learning and D1.
- Updated: `sesori-mcp.md`, `scheduled-tasks.md`, `questions-and-permissions.md`, `notifications.md`, `projects-and-sessions.md`, `navigation-transitions.md`, `desktop-cockpit-shell.md`, `account-and-onboarding.md`, `pull-request-monitor.md` and `side-questions.md`.
- Trimmed: `session-edit-and-fork.md`.
- *Ledger:* sections that only 1.x needs.

**33 🌱 Run the matrix and retire the plan.**
- An L3 run on a headless iOS simulator with fixture data, plus bridge loop tests with fake `steer` and `stopTurn` plugins. This narrower live-harness matrix is accepted.
- `CLEANUP.md` moves into the removal plan.

**Complexity budget.**
- **New persistent state:**
  - tables `sesori_profiles`, `sesori_agents`, `sesori_duties`, `sesori_question_pages` and `sesori_todos`;
  - the `checkIns` settings block;
  - two record groups (`messages`, `work`) in an existing table;
  - files for each profile's learning and duty state;
  - the client's open profile per computer.
- **New in-memory state:**
  - the `hasProfiles` snapshot and the set of pivot session ids;
  - the check-in timer, the daily counter (reset on restart, accepted), and the one waiting check-in per profile;
  - the script failure counters and the set of running scripts.
- **Not added:**
  - a batching queue;
  - draft syncing;
  - plugin-interface grant changes;
  - usage metering;
  - skill approval;
  - a sub-task tool;
  - duty run rows;
  - per-profile settings;
  - columns on `agent_pages`;
  - any 1.x removal.

## Later phases

- **Gaps from the v1 feature audit** (`V1-FEATURE-AUDIT.md`). They follow from the 2.0 design. Its six real product calls go to the user separately.
  - **The user's answers on the audit's real calls (2026-12-09).**
    - Sessions started outside Sesori: the browsing screens go, and Sesori gets a tool that reads the computer's recent harness sessions and hands one to an agent.
    - The prompts sheet stays in Sesori's chat. Search across sessions goes only if the user approves it separately.
    - Quota auto-continue is on by default for Sesori and its agents, counted against the daily cap, with one global switch.
    - Edit and resend in Sesori's chat is allowed only until Sesori has acted on the message.
    - The last two calls were answered later: Sesori tools in plain harness sessions (Q2 on page 4) and direct stop/pause of agents (25b on page 2).
  - **No 1.x feature is removed without the user's explicit yes for that feature** (2026-12-09). Removal PRs can be built, but each merges only once Sesori confirms every feature it removes. Fork and the send-to-session UI are approved (2026-12-09).
  - **Page 1/4 answers (home, sessions, projects; 2026-12-09)**, by audit number:
    - Drop: 1 (session-list home, unread), 2 (New session), 3 (worktree option), 4 (Projects), 6 (session picker and search), 7 (pins), 8 (rename), 9 (archive, unarchive, delete, Archived).
    - 10 Adapt: Sesori gets a `retire_agent` tool.
    - 12: the send-to-session UI goes, and its summary-and-merge backend stays. On that backend Sesori gets `merge_agent` (agent A into B) and `move_agent` (an agent with its duties and work moves to another profile, only after the user approves it on a question page). Merging whole profiles stays future work, and these tools must not block it.
    - 13 Adapt, as already built. 15 (full agent transcript) is deferred until the user has seen the new work screen, so no removal may block it.
    - Keep: 16 (connect-a-computer onboarding, on Sesori's home) and 17 (Computers). 18 Adapt: each computer's waiting count shows in the computer menu (#2924).
  - **Design rule (user, 2026-12-09): everything can be done from the phone.**
  - **Page 2/4 answers (chat and composer; 2026-12-09):**
    - Keep: 19 (transcript in Sesori's chat), 20 (attachments), 21 (voice), 24 (queued prompts), 25a (stop Sesori's turn), 29 (background tasks bar), 33 (side chats), 34 (file preview), 36 (harness notices).
    - Drop: 30 (approval mode for Sesori sessions), 32 (session question pages, which duplicate inbox pages), 37 (session Changes/diffs), 38 (session PR mark).
    - 23 command picker: hide its entry point in Sesori's chat and keep the code, to revisit later.
    - 25b: the agent page gets Stop turn and Pause/Resume, and Sesori gets `pause_agent`. `message_agent` to a paused agent is refused, not queued. The refusal says who paused it (the user or Sesori), and Sesori resumes the agent before sending, asking the user first when it judges it should. Messages already waiting when the agent was paused still go out on resume. The step-22 agent page, built read-only, gains these controls.
    - 28 Adapt: each agent's wake-ups show on its Work tab. 35 Adapt: the MCP inventory moves under Settings › Harnesses.
    - 31: an MCP sign-in becomes a special To-do that completes the OAuth in the app. How harness questions, permissions and forms in agent sessions reach the user is being asked again.
    - 22 and the forms part of 31 were asked again and are answered under the follow-up answers below, so no removal waits on them. A removal that touches the 1.x model/effort picker moves it rather than deleting it, for Sesori's composer to reuse. Agent-session forms keep step 4's guard until the 31 routing replaces it.
  - **Page 3/4 answers (2026-12-09):**
    - Drop: 39, 41, 42, 46 (the PR monitor is the only PR tracking), 47, 54.
    - Keep: 43 (command tasks become script duties), 44, 45 (on the PRs entry), 49, 50, 52, 53, 55 (on Sesori's chat).
    - 48 Adapt: the command palette indexes agents, profiles and panel tabs.
    - 51: "restart when idle" goes. After "restart now", the bridge sends a continuation to every agent that was mid-turn (paused agents stay paused), and Sesori's own resume message names the agents that were resumed.
    - 40 Migrate (user, 2026-12-09, replacing the earlier Drop): at Sesori setup every 1.x task becomes a duty. The bridge retries the adoption at every start while a profile exists, and also adopts tasks created after setup. Adoption is a move: the 1.x task doesn't keep running beside its duty.
    - With no profile yet (still on the 1.x app), tasks keep running as 1.x tasks, and the outside-session groups (58, 72–74, including the `tasks` group and `send_page`) stay available.
    - At setup, the outside-session tools switch off for that computer at the same moment, so Q2 No applies once the user is on 2.0.
    - At 1.x end of support, the 1.x task runner, the remaining groups and the 1.x routes go (70).
  - **Page 4/4 answers (2026-12-09):**
    - Q2 No: sessions outside Sesori get no Sesori MCP tools. 58 (the master and per-group toggles), 72 (`tasks`), 73 (`pages`/send_page) and 74 (the 1.x `wake_ups` group) go. Sesori's and agents' own tools are unaffected, and so is the hand-off tool for feature 5. This replaces step 3's toggle-based grant: once the computer has a profile, non-pivot sessions get no Sesori groups (see 40 for the timing).
    - 56: the YOLO setting goes. Claude Code agents run in its auto mode, and so does any harness with an equivalent. Whatever auto mode refuses reaches the user from the phone, by the same path the 31 forms answer picks. Other harnesses fully auto-approve, by launch flag where possible, otherwise through the bridge. This is its own step, and it replaces the YOLO launch override that Decisions and steps 3 and 5 give Sesori and agents.
    - 56 also covers Sesori's own session: auto mode where its harness has one, otherwise auto-approve everything. What auto mode refuses there goes straight to the user as an inbox page, because nothing sits above Sesori to answer it.
    - 57 Adapt: always warm the open profile's orchestrator harness; the toggle goes. 59 Keep, with a switch in app settings to turn it off.
    - Keep: 60, 61, 62, 66, 68, 69, 71, 75, and 76 (feedback prompt and founder call, disabled for now through Remote Config).
    - Drop: 63, 67, and 70 once the 1.x clients are gone.
    - Adapt: 64 ("AI interaction" also covers Sesori's urgent questions and To-dos), 65 (the completion push reads "Sesori replied"), 77 (2.0 events and a new activation definition before release).
  - **Follow-up answers (2026-12-09):**
    - 22: Sesori's chat composer gets a model and effort picker, as in 1.x. Agents' models change both by a Sesori tool (`update_agent`) and by a picker on the agent page.
    - 31: harness questions, permissions and forms in agent sessions go to Sesori first. It answers them itself or turns them into an inbox page. What auto mode refuses (56) takes the same path.
    - Every feature is decided except 15, which waits until the user has seen the new Work screen.
  - **Remaining work, in order** (rough; each becomes its own plan or plan step when it starts):
    1. 2.0 activation analytics (77), which blocks release. Activation is defined by `session_created_with_message`, which 2.0 never sends, and 2.0 has no events of its own yet.
    2. The tool that reads the computer's recent harness sessions and hands one to an agent (5). Step 25 merges only after it.
    3. Task migration (40): adoption retried at every start and covering tasks created after setup, as a move. The outside-session groups (58, 72–74) switch off at setup, replacing step 3's toggle-based grant on computers with a profile.
    4. Steps 25–33 as planned. Fold in the approved removals that have no step yet: 30, 32, 46, 56's setting, 57's toggle, and 67 with step 27. 38, 47 and 63 fall under steps 25, 31 and 26, and 37 under #3030 and #3032. 70, with the 1.x task runner and the remaining groups, waits for 1.x end of support.
    5. Harness questions, permissions and forms routed to Sesori (31), replacing step 4's reject-and-guidance guard, with auto mode for Claude Code and its equivalents, and auto-approve for the other harnesses (56).
    6. Agent control: Stop turn and Pause/Resume on the agent page, `pause_agent`, and refusal of new messages to paused agents (25b).
    7. Models: the picker in Sesori's composer, `update_agent` and the agent-page picker (22).
    8. Agent tools: `retire_agent` (10), `merge_agent` and `move_agent` (12).
    9. MCP sign-in as a To-do completed in the app (31).
    10. After "restart now", agents that were mid-turn continue (51). Done (2026-12-11), widened to every bridge restart: Sesori and every active agent with open work or a cut-off turn get one restart notice; Sesori's notice does not name the resumed agents.
    11. Small adaptations: wake-ups on the Work tab (28), the MCP inventory under Settings › Harnesses (35), each computer's waiting count (18), command palette indexing (48), always warming the harness (57), the keep-awake switch (59), the push labels (64, 65) and hiding the command picker (23).
    12. Direct agent-to-agent messages, then the PR format as a shared skill.
- **First phase-2 step: merge one profile into another.**
  - The user asks Sesori to merge profile X into its own.
  - Sesori gets read tools for X:
    - a summary of X's orchestrator chat, taken from `chat_history.db` or made by a compress job, as in the harness-change design;
    - X's agents, with their instructions and skills;
    - X's duties and open work.
  - Sesori decides how to fold X in. For example, X's coder becomes new skills and instruction edits for the existing coder, not a second coder. X's duties are reassigned.
  - Sesori files a review page only when it judges the user might object. Otherwise it merges and reports in the chat.
  - X is then archived (`archivedAt`) and becomes read-only. Its chat stays readable.
- **High priority: a daily usage cap in $ or %.**
  - Needs a per-plugin usage and cost contract, plus HARNESS_CAPABILITIES rows.
  - Enforced across check-ins, wake-ups and turns.
  - Replaces the count cap.
- **Remove 1.x-only code** with a separate plan driven by `CLEANUP.md`.
- **Agents message each other directly** (user, 2026-12-09), after steps 25-33: an agent-to-agent message tool. Each message shows in both agents' Messages tabs and in Sesori's feed, so the user and Sesori still see everything.
- **Change an agent's or Sesori's harness through a compressed handoff.** History shows "Harness changed to X", earlier history stays visible, and it works when the old harness is down.
  - Reuse only `SessionSendService`'s transcript saving and delivery. Write the summary in a one-off compress session on the *new* harness.
  - Source: `chat_history.db` from the last compaction onward. Use the old plugin's history only to fill gaps (`syncedAt` null).
  - Fallback: Sesori-owned data, and say the old conversation couldn't be read.
  - Persist a session chain per agent (`agentId → sessionId, pluginId, startedAt, reason`), and keep the history rows of every session in the chain from being pruned.
- **Skill approval and learning upkeep.**
- **Load skills natively** through `SesoriSkillBundle`.
- **A `spawn_subtask` tool** and optional tools per agent.
- **A lock on first edit** for adding questions.
- **Cloud.**
- **Orchestrator deleted directly in the harness:** recover when a prompt or notice to it fails because the backend session is missing (recreate through `ensureOrchestrators`), instead of mirroring harness deletes.

## Open questions

None are blocking.

### Critical files for implementation
These paths are as of `origin/main` d7a0a00ac0.
- /Users/alexandrudochioiu/sesori-ai/sesori_apps_monorepo/bridge/app/lib/src/services/session_notice_service.dart
- /Users/alexandrudochioiu/sesori-ai/sesori_apps_monorepo/bridge/app/lib/src/routing/sesori_mcp/sesori_mcp_request_dispatcher.dart
- /Users/alexandrudochioiu/sesori-ai/sesori_apps_monorepo/bridge/app/lib/src/server/host/bridge_sesori_mcp_access_impl.dart
- /Users/alexandrudochioiu/sesori-ai/sesori_apps_monorepo/bridge/app/lib/src/listeners/scheduled_task_timer_listener.dart
- /Users/alexandrudochioiu/sesori-ai/sesori_apps_monorepo/bridge/app/lib/src/orchestrator.dart
- /Users/alexandrudochioiu/sesori-ai/sesori_apps_monorepo/bridge/sesori_bridge_foundation/lib/src/sesori_data_directory.dart
- /Users/alexandrudochioiu/sesori-ai/sesori_apps_monorepo/client/module_core/lib/src/services/selected_computer_service.dart
