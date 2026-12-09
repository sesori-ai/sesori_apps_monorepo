# Sesori 1.x feature audit for 2.0

Read-only audit against `origin/main` 69b0bd9add (2026-12-09). Sources: `sesori-pivot/PLAN.md` (steps 1–33, later
phases), `TRACKER.md` (steps 1–24 done, 25–33 pending), `CLEANUP.md`, `sesori-pivot-feedback/PLAN.md`, plus a sweep of
`AppRouteDef`, the desktop router, `client/module_app_ui/lib/src/features`, `client/app/lib/features`,
`client/desktop/lib`, settings, `app_en.arb` prefixes, bridge routes, Sesori MCP tool groups and `bridge/app/bin/bridge.dart`.

**Usage evidence.** No real usage counts were available. `sesori_analytics_platform` is not deployed (its README says
the warehouse, schedules and report are blocked pending approvals), so the event names below come from the code only.
GitHub issues: 55 in total on `sesori-ai/sesori_apps_monorepo`, matched by keyword. Fork was already decided (drop).

## Summary

- **77 features** audited (related items merged, such as a feature and its toggle).
- **2.0 status:** 40 replaced, 23 covered by a planned step, 14 orphaned. A row counts as orphaned when any part of
  it is, for example "replaced for Sesori's chat, orphaned for agents".
- **Recommendation:** 32 keep, 18 adapt, 27 drop.
- **Calls:** 6 REAL CALL, 71 FOLLOWS.

The biggest orphans:
- Reaching sessions that started outside Sesori. This is the most-reported 1.x theme in the issues.
- Sesori's tools in the user's own harness sessions. The ledger currently plans to remove them.
- Direct user control over a running agent.
- Several small leftovers of the read-only agent page:
  - agent retirement (the Agents screen already says "Sesori creates, retires and assigns agents", but no tool retires one);
  - agent model changes;
  - MCP prompts and forms raised inside agent sessions.

## Real calls

1. **Sessions started outside Sesori (terminal or IDE harness sessions).** 1.x imports them through the catalog scan and
   lets the phone open and continue them. 2.0 removes the session list, and the feedback plan reads past sessions only
   to build an index. *Question:* should 2.0 still let the user see and continue a session they started in their
   terminal? *Recommended:* drop the browser UI. Give Sesori a read tool over the computer's recent harness sessions
   (built on feedback step 4's history stores) and a way to hand one to an agent ("pick up my terminal session in X").
   Evidence: #868, #936, #1008, #1852 (open), #2393, #961, #562.
2. **Sesori tools in the user's own harness sessions.** `CLEANUP.md` lists the toggle-based grant for non-pivot
   sessions as 1.x-only. Removing it takes wake-ups and the PR monitor away from sessions the user runs in a terminal.
   *Question:* after the 1.x cleanup, do non-Sesori harness sessions keep any Sesori tools? *Recommended:* yes. Keep
   `wake_ups` and `pr_monitor` behind the "Sesori tools" switch for every harness session, and drop only `tasks` and
   `pages`. The user's own global AGENTS.md workflow depends on the bridge PR monitor in terminal sessions.
3. **Prompt navigation in Sesori's chat.** Step 29 removes "search and prompts" (the `session_prompts` cubit and the
   prompt index). Sesori's chat is one conversation that never ends, so jumping between your own prompts and searching
   it matter more there than in 1.x. (Resolved: step 29 kept the prompts sheet and its search.) *Question:* keep the prompts jump and add search inside Sesori's chat?
   *Recommended:* keep the prompts sheet, adapted to Sesori's chat. Drop cross-session search. Evidence: #931 (closed,
   built), `transcriptPromptsOpened` event.
4. **Direct control of a running agent.** In 1.x the user can abort any session. In 2.0 the agent page is read-only,
   only an agent can pause itself (`pause_self`), and Sesori has no tool to stop or pause an agent. *Question:* can the
   user stop or pause an agent directly? *Recommended:* yes. Add Stop turn and Pause/Resume to the agent page through
   the existing abort route and `pausedAt`, plus a `pause_agent` tool for Sesori. Evidence: `sessionAbortSucceeded`
   feeds the activation SQL.
5. **Auto-continue after the quota resets.** 1.x has a per-session "continue after quota resets" switch. Nothing in 2.0
   resumes an agent or Sesori that stopped on quota, apart from a later check-in. *Question:* should Sesori and its
   agents auto-continue after a quota reset by default? *Recommended:* yes for every Sesori session, counted against the
   daily cap, with one global switch in Settings › Check-ins. It folds into the later $/% cap.
6. **Edit and resend (rewind) in Sesori's chat.** Sesori's chat reuses the 1.x composer, which includes edit/rewind.
   Rewinding the orchestrator can't undo what it already did: agents it created, messages it sent and duties it set
   up. That is the same reason fork was dropped. *Question:* keep edit/rewind in Sesori's chat? *Recommended:* allow
   editing only while Sesori hasn't started acting on the message (no tool calls since), and drop it after that.
   Evidence: #2497 (closed, built), `sessionMessageEdited` event.

## Phone app: home, sessions and projects

| Feature | What it does | 2.0 status | Recommendation | Reason/evidence | Call |
|---|---|---|---|---|---|
| Session list home (`/sessions`), unread filter, mark unread, seen | Lists sessions by project and shows unread ones | Covered by step 25 | Drop | Sesori's chat plus inbox counts replace it | FOLLOWS |
| New session (`/sessions/new`), harness chooser, project prompt, home composer | Starts a one-off session in a folder with a harness | Covered by step 25 | Drop | The user asks Sesori, and Sesori creates or briefs an agent. Events `sessionCreatedWithMessage`, `sessionCreationFailed` | FOLLOWS |
| New session "New worktree / Current checkout" option, worktree cleanup on delete | Runs a session in its own git worktree | Orphaned | Drop (agents manage worktrees) | A long-lived agent works across many PRs, so it makes worktrees per task. A Sesori skill or the agent's instructions covers it | FOLLOWS |
| Projects (list, picker, Settings › Projects, add or open folder, new folder, rename, hide, Git setup prompt) | Manages the project catalog | Covered by step 26 | Drop | `create_agent(folder)` resolves folders, and feedback 10.b derives "known projects" from agents. Issues #1834, #1063, #873 | FOLLOWS |
| Catalog scan and import of existing harness sessions (`/plugin/import`) | Pulls terminal-started sessions into Sesori | Orphaned (bridge kept for v1.16 only) | Adapt: Sesori read tool plus handoff to an agent | See Real call 1. Issues #868, #936, #1008, #1852, #2393 | REAL CALL |
| Session picker and session search | Finds a session across projects | Covered by step 29 | Drop | No session list in 2.0 | FOLLOWS |
| Pins and pin order | Pins sessions to the top | Covered by step 25 | Drop | No list. Event `sessionPinChanged` | FOLLOWS |
| Rename session | Renames a session | Covered by step 25 | Drop | Agents have names, set through Sesori | FOLLOWS |
| Archive, unarchive and delete sessions; Archived sessions screen | Hides or deletes sessions and audits them read-only | Covered by step 30 (pivot sessions refuse it, step 4) | Drop | Issue #2496. The agent counterpart is retirement (below) | FOLLOWS |
| Agent retirement (the counterpart of archive/delete) | Removes an agent from the roster | Orphaned | Adapt: add a `retire_agent` orchestrator tool that archives the agent row | The Agents screen already says "Sesori creates, retires and assigns agents", but no tool exists | FOLLOWS |
| Fork session | Branches a session at a message | Covered by step 28 | Drop | Already decided. Issue #2495, event `sessionForked` | FOLLOWS |
| Send to session / handoff (`transcriptHandoff*`) | Merges a summary into another session | Covered by step 28 | Drop | `merge_agent` and `move_agent` (planned) replace it. Event `sessionSentToSession` | FOLLOWS |
| `/pull-requests` screen | Lists watched PRs | Covered by feedback steps 9–10 | Adapt, as planned (profile-scoped PRs entry plus Work tab) | Feedback item 7 | FOLLOWS |
| Prompts sheet in a session (`transcriptPrompts*`, `/session/prompts`, prompt index) | Jumps between your own prompts in a long transcript | Kept by step 29 (the user's Keep) | Keep, adapted to Sesori's chat | See Real call 3. Issue #931, event `transcriptPromptsOpened` | REAL CALL |
| Viewing an agent's full session | Opens any session's transcript | Replaced by the agent page's Messages/Work/Skills (feedback step 5: "No full-session view") | Drop | Already decided by the user | FOLLOWS |
| Connect-a-computer onboarding (install and run commands, "why bridge", offline view) | Gets a new user's computer connected | Covered by step 25 (moves to Sesori's home, per the ledger) | Keep, on Sesori's home | Events `installCommandCopied/Shared`, `runCommandCopied`, `whyBridgeOpened`, `needHelpMenuOpened` | FOLLOWS |
| Computers (switch, rename, remove, turn off the bridge, home computer button) | Manages several computers on one login | Replaced by step 17 (open profile per computer) | Keep | Issue #947. Events `computerSwitched`, `computerManaged` | FOLLOWS |
| Pending input on another computer | Highlights a computer that is waiting on the user | Orphaned (open issue #2924) | Adapt: show each computer's waiting count in the computer menu | Profile badges cover only the open computer | FOLLOWS |

## Session detail and composer (now Sesori's chat)

| Feature | What it does | 2.0 status | Recommendation | Reason/evidence | Call |
|---|---|---|---|---|---|
| Transcript (tool output, reasoning, subtasks and child sessions, timestamps, pinch, jump pill, markdown sheet) | Shows a session's conversation | Replaced by step 18 (Sesori's chat reuses `SessionDetail`) | Keep in Sesori's chat | It is the core of 2.0's chat | FOLLOWS |
| Composer: text, attachments, images, files, drag-and-drop | Sends prompts with files | Replaced by step 18 | Keep | Issue #2400, event `promptFilesSent` | FOLLOWS |
| Voice dictation and default input (Voice/Text) | Dictates prompts | Replaced by step 18 | Keep | Event `voiceTranscriptionCompleted`. Open #944 (live voice) fits 2.0 later | FOLLOWS |
| Model, effort and agent/persona picker; fast mode | Picks the model per session | Replaced for Sesori's chat (step 18). Orphaned for agents (set only at `create_agent(model?)`) | Adapt: add a model change to an agent tool (`update_agent`), done by Sesori | Issues #1127, #1240, #2984 | FOLLOWS |
| Command picker (slash commands, MCP prompts, skills) | Runs harness commands | Replaced by step 18 | Keep in Sesori's chat | `commandSource*` strings | FOLLOWS |
| Queued prompts, cancel queued | Queues messages during a turn | Replaced by step 18 | Keep | Issue #1238 | FOLLOWS |
| Abort, abort scope (session vs sub-agents) | Stops a turn | Replaced for Sesori's chat. Orphaned for agents | Adapt: agent-page Stop/Pause plus a `pause_agent` tool | See Real call 4 | REAL CALL |
| Edit and resend / rewind (`/session/rewind`) | Edits an earlier prompt and rewinds | Replaced by step 18 (still in Sesori's chat) | Adapt: only before Sesori acts on the message | See Real call 6. Issue #2497 | REAL CALL |
| Auto-continue after quota reset (`sessionAuto*`) | Resumes a session when the quota resets | Orphaned for Sesori's sessions | Adapt: on by default for Sesori and agents, within the daily cap | See Real call 5 | REAL CALL |
| Wake-up chips and cancel (`sessionWakeUp*`) | Shows and cancels a session's scheduled wake-ups | Replaced for Sesori's chat. Orphaned for agents (not on the agent page or Calendar) | Adapt: list an agent's wake-ups on its Work tab | Wake-ups are an agent's rhythm (step 13) | FOLLOWS |
| Background tasks bar and stop background command | Shows and stops long shell commands | Replaced for Sesori's chat | Keep | Part of the chat | FOLLOWS |
| Per-session approval chip (Ask/YOLO), Always approve, stop accepting edits | Per-session permission mode | Replaced (Sesori sessions always run YOLO, Decisions) | Drop for Sesori sessions | Already decided. Issue #879 (open) concerns 1.x forwarding | FOLLOWS |
| Native questions, permissions, forms and MCP auth (external actions) in a session | Surfaces harness prompts to the user | Replaced for agents' questions (step 4 guard) and for Sesori's own chat. Orphaned for agents' forms and MCP OAuth consent | Adapt: the guard declines forms in agent sessions and sends guidance; MCP sign-in becomes a To-do filed by Sesori | Today these would hang an agent unseen | FOLLOWS |
| Session question pages (`send_page`, `/page`, Dismiss page) | Long-form questions from a session | Replaced by inbox question pages (steps 11, 21; feedback 7–8 add reject) | Drop with the 1.x sessions | Ledger entry. Event `questionPageFinished` | FOLLOWS |
| Side chats and side questions, merge into chat | Asks an aside without derailing the session | Replaced (kept on Sesori's chat, PLAN Grounding note) | Keep | Event `sideQuestionAsked` | FOLLOWS |
| File preview and file references | Opens files the transcript names | Replaced by step 18 | Keep | Issue #3056 (Mermaid, open) | FOLLOWS |
| MCP inventory (session menu "MCP") | Inspects and controls a harness's MCP servers | Orphaned on the phone (Sesori's chat has no header menu; desktop settings keep it) | Adapt: put it under Settings › Harnesses › <harness> on the phone | Agents' MCP servers must still be checkable | FOLLOWS |
| Harness unavailable or stopping notices | Explains a dead harness | Replaced by step 18 | Keep | Recovery shows "Sesori is restarting…" | FOLLOWS |
| Session Changes/diffs | Shows changed files | Removed separately (#3030, #3032) | Drop | Out of scope per PLAN. Issue #870 | FOLLOWS |
| Session PR mark | Tags sessions that have PRs | Covered by step 25 | Drop | Feedback step 9 shows PRs per agent | FOLLOWS |

## Scheduled tasks and PR monitor

| Feature | What it does | 2.0 status | Recommendation | Reason/evidence | Call |
|---|---|---|---|---|---|
| Scheduled tasks list, detail and editor (`/scheduled-tasks*`) | Creates recurring prompts and commands | Replaced by duties plus Calendar (steps 8, 10, 22); removed in step 27 | Drop | Event `scheduledTaskSaved` | FOLLOWS |
| Existing 1.x tasks | The user's saved schedules | Covered by step 9 (adopted into Main as duties) | Keep, as planned | No data loss | FOLLOWS |
| Run now, pause and resume a task | Manual control over a schedule | Replaced: the user asks Sesori (`update_duty`) | Drop the app buttons | Calendar is read-only by design | FOLLOWS |
| Task run history and run transcripts | Shows past runs | Replaced: completed work items (newest 50) | Drop | PLAN "Not added: duty run rows" | FOLLOWS |
| Command tasks (shell command on a schedule) | Runs a script on a schedule | Replaced by script duties (step 10) and `WorkTemplate.command` | Keep, as planned | — | FOLLOWS |
| PR monitor tools (`watch_pr` … `configure_pr_monitor`) | Watches PRs and reports to the session | Replaced (kept in the pivot groups) | Keep | Used daily by the user's own workflow | FOLLOWS |
| PR detail actions (auto-merge switch, stop watching) | Controls a watch from the phone | Covered by feedback step 9 ("decided at implementation") | Keep both on the new PRs entry | Low cost, and it beats asking Sesori for a toggle | FOLLOWS |
| PR refresh interval setting (`/settings/pull-request-refresh`) | Legacy interval | Orphaned (the bridge says "it has no effect") | Drop | Dead setting | FOLLOWS |

## Desktop app

| Feature | What it does | 2.0 status | Recommendation | Reason/evidence | Call |
|---|---|---|---|---|---|
| Session sidebar (`DesktopSidebarCubit`) | Desktop session list | Covered by step 31 | Drop | Replaced by the D1 side panel (step 23) | FOLLOWS |
| Command palette (search sessions, projects and commands, shortcuts) | Keyboard navigation | Orphaned (it indexes sessions and projects) | Adapt: index agents, profiles and the panel tabs | Removing sessions leaves it near-empty | FOLLOWS |
| Bundled bridge, tray menu, connection pill, bridge popover and recovery card | Runs and controls the local bridge | Replaced (unchanged) | Keep | The desktop bundles its own bridge | FOLLOWS |
| Launch at login | Starts Sesori in the background | Replaced (unchanged) | Keep | More important now that agents run in the background | FOLLOWS |
| Updates (Sparkle, Internal builds), restart to update, "restart when idle" | Self-update | Replaced | Adapt: base the idle rule on Sesori's and the agents' turns, not on open sessions | With background agents, "idle" may never happen | FOLLOWS |
| Full Disk Access card | Avoids macOS folder prompts stalling agents | Replaced (unchanged) | Keep | Matters more for unattended agents | FOLLOWS |
| Text size, transcript width, appearance | Display preferences | Replaced | Keep | — | FOLLOWS |
| Desktop new-session and scheduled-task editor screens | Desktop versions of the phone flows | Covered by steps 25, 27 | Drop | — | FOLLOWS |
| Desktop side chat panel | Side chats beside the transcript | Replaced (side chats kept) | Keep on Sesori's chat | — | FOLLOWS |

## Settings

| Feature | What it does | 2.0 status | Recommendation | Reason/evidence | Call |
|---|---|---|---|---|---|
| YOLO mode (Settings, `config yolo`) | Auto-approves permissions at the bridge | Replaced for Sesori sessions (always YOLO); stays for 1.x | Drop with the 1.x sessions, unless Real call 2 keeps non-Sesori sessions | Ledger | FOLLOWS |
| Warm harness on session open (`config warmup`) | Starts a harness before the first prompt | Orphaned (a 1.x session-open optimisation) | Adapt: always warm the open profile's orchestrator harness, and drop the toggle | No session opening in 2.0 | FOLLOWS |
| Sesori tools master switch and per-group toggles (Settings, `config agent-tools`, `config tool-group`) | Grants Sesori's MCP groups to harness sessions | Covered by CLEANUP (to be removed) | Adapt: keep the switch for `wake_ups` and `pr_monitor` in non-Sesori sessions | See Real call 2 | REAL CALL |
| Keep computer awake | Prevents sleep while the bridge runs | Replaced (unchanged) | Keep | Background agents need it | FOLLOWS |
| Harnesses (install, upgrade, enable, sign in, idle timeout, restart, refresh setup, eligibility `config plugins`) | Manages coding harnesses | Replaced (agents need them) | Keep | Issues #1358, #1845, #2409 | FOLLOWS |
| Check-ins, Skills, Sesori's AI | New 2.0 settings | Covered by step 24 | Keep | — | FOLLOWS |
| Default input, appearance, basic usage analytics, Internal builds, support, rate, legal, logout | General app settings | Replaced (unchanged) | Keep | — | FOLLOWS |
| Settings › Projects | Lists and hides projects | Covered by step 26 | Drop | — | FOLLOWS |

## Notifications

| Feature | What it does | 2.0 status | Recommendation | Reason/evidence | Call |
|---|---|---|---|---|---|
| Category "AI interaction" (question and permission pushes) | Pushes when a session needs input | Replaced by inbox urgent pushes (step 11). The 1.x paths are in the ledger | Adapt: rename it to cover Sesori's urgent questions and To-dos | Agents never push (step 4) | FOLLOWS |
| Category "Session message" (completion push) | Pushes when a turn ends | Replaced by step 4 (Sesori pushes only for turns the user started) | Adapt: relabel it "Sesori replied" | — | FOLLOWS |
| Categories "Connection status" and "System update" | Bridge online or offline, updates | Replaced (unchanged) | Keep | — | FOLLOWS |
| Scheduled-task failure push | Pushes when a task fails | Replaced: the `dutyScriptFailing` notice goes to Sesori (step 10) | Drop | Sesori decides whether to ask the user | FOLLOWS |
| Desktop attention preference | Desktop-only notification preference | Replaced | Keep | — | FOLLOWS |

## Bridge and CLI

| Feature | What it does | 2.0 status | Recommendation | Reason/evidence | Call |
|---|---|---|---|---|---|
| `run` flags (`--relay`, `--auth-backend`, `--data-dir`, `--debug-port`, `--log-level`, `--version`), `logout`, `update [-f]`, `config track`, `config edit` | Runs and maintains the bridge | Replaced (unchanged) | Keep | Issues #1987, #2890 | FOLLOWS |
| 1.x HTTP routes (`/projects*`, `/sessions*`, `/session/fork`, `/session/send-to-session`, `/scheduled-task*`, `/page*`, `/session/pin*`, `/session/prompts*`) | Serve the 1.x app | Covered by CLEANUP (kept until v1.16 apps are gone) | Drop later | Ledger | FOLLOWS |
| Version gate and self-update to 2.0 | Moves v1.16 users onto a 2.0 bridge | Covered by step 17 and the wire decision | Keep | — | FOLLOWS |

## MCP tools

| Feature | What it does | 2.0 status | Recommendation | Reason/evidence | Call |
|---|---|---|---|---|---|
| `tasks` group (`list_tasks` … `run_task_now`) | Lets sessions manage 1.x tasks | Replaced by the `duties` group; ledger | Drop later | — | FOLLOWS |
| `pages` group (`send_page`) | Lets sessions ask with pages | Replaced by the `inbox` group; ledger | Drop later (see Real call 2 for external sessions) | — | FOLLOWS |
| `wake_ups` group | Schedules wake-ups | Replaced (a pivot group) | Keep | — | FOLLOWS |

## Account, feedback and analytics

| Feature | What it does | 2.0 status | Recommendation | Reason/evidence | Call |
|---|---|---|---|---|---|
| Login (providers, email, desktop handoff) and account | Signs in | Replaced (unchanged) | Keep | Events `loginAttempt*`, `accountCreated` | FOLLOWS |
| Feedback prompt and sheet, founder call | Collects feedback | Replaced (unchanged) | Keep | Events `feedbackPromptAnswered`, `founderCallShown` | FOLLOWS |
| Product analytics events and activation SQL | Measures activation and retention | Orphaned: activation is `session_created_with_message`, which 2.0 never sends, and there are no 2.0 events (setup, agent created, page answered) | Adapt: add 2.0 events and redefine activation before release | `sesori_analytics_platform/sql/30_user_milestones.sql`, `40_activation_retention.sql`. The monetization direction is "activation first" | FOLLOWS |
