# Page 2/4 follow-ups

The sesori-pivot audit (`.plan/completed/sesori-pivot/V1-FEATURE-AUDIT.md`) asked the user about each 1.x chat and
composer feature. The page 2/4 answers (2026-12-09, recorded in `.plan/completed/sesori-pivot/PLAN.md`) left five
"adapt" items that no pivot step built. This plan builds them. Design rule from the user: everything can be done from
the phone.

## Scope

| Item | What the user decided | State on `main` (2026-12-11) | Step |
|------|-----------------------|------------------------------|------|
| 23 | Hide the command picker in Sesori's chat; keep the code | Sesori's composer still shows the `/` action | 1 |
| 28 | Each agent's wake-ups show on its Work tab | The agent page shows none; only a session page's composer chip does | 2 |
| 25b | Stop turn and Pause/Resume on the agent page; a `pause_agent` tool for Sesori; `message_agent` to a paused agent is refused, saying who paused it | Only `pause_self` and `resume_agent` exist; a message to a paused agent waits for the resume | 3 |
| 31 | An MCP sign-in becomes a special To-do that completes the OAuth in the app | The in-app MCP sign-in exists only inside the MCP inventory | 4 |
| 35 | The MCP inventory under Settings › Harnesses | **Already shipped**: Settings › Harnesses › harness › MCP on the phone (`HarnessSettingsDetailView.onShowMcp`, since `fa9717350c`) and in desktop settings | none |

Out of scope: the forms part of 31 (the user is being asked again), and the model and effort picker (22).

## Step 1: raise the plan, and hide the command picker in Sesori's chat (23)

Current behavior: Sesori's chat is a session detail inside `SesoriChatActions`. Its composer is the shared
`SessionDetailComposerControls` → `PromptInput` → `ComposerOptionsAccordion`, whose pill always holds the `/` action
that opens `CommandPicker`. Nothing else opens the picker (no typed `/` trigger, no shortcut).

Change:

- `ComposerOptionsAccordion.onSlashCommandsTap` becomes nullable; null leaves the `/` action out. `openWidth` takes
  `showCommands`, so the pill's measured width stays right.
- `PromptInput.availableCommands` becomes nullable; null means the composer offers no picker.
- `SessionDetailComposerControls` passes null when `SesoriChatActions.maybeOf(context)` is present, the same check
  that already hides the approval chip there.
- The picker, its entry builder and the commands plumbing stay untouched for ordinary sessions and for later reuse.
- `docs/regression/sesori-home-and-first-run.md` says Sesori's composer has no slash action.

Not added: a guard for a composer with no actions at all (no attach, no commands, no side question). Sesori's chat
always offers attach unless the harness takes neither images nor files, which no supported harness does.

Verification: widget tests (the accordion without the action; Sesori's chat versus an ordinary session), module
analyze, and a headless iOS simulator before/after screenshot of Sesori's composer with the pill open.

## Step 2: wake-ups on the agent's Work tab (28)

Current behavior: an agent's `schedule_wakeup` stores the wake-up for its root session, which is the agent's session
(`SessionWakeUpService.schedule`). The bridge already reports a session's pending wake-ups as `Session.wakeUps`
(`SessionViewService.enrich`) from `POST /session/detail`, and `POST /session/wake-up/cancel` cancels one and answers
with the updated session. Only the 1.x session page's composer chip shows them. The agent page (`SesoriAgentView`,
`AgentDetailCubit`, `SesoriAgentsService.loadAgentPage`) shows none.

Change, client only, no bridge or wire change:

- `SesoriAgentsService.loadAgentPage` also reads the agent's session (`SessionRepository.getSession`) once the roster
  names it, alongside the other loads, and puts its `wakeUps` on `SesoriAgentPage.found`. A failed read fails the page
  load like the other required parts (first load: Retry; a refresh: the existing "couldn't refresh" alert).
- `SesoriAgentsService.cancelWakeUp` calls the existing cancel route and returns the session's remaining wake-ups.
- `AgentDetailLoaded` gains `wakeUps` (soonest first, as the bridge sends them). `AgentDetailCubit.cancelWakeUp`
  replaces them with the answer, or reports failure for the page to say so with the existing
  `sessionWakeUpCancelFailed` text.
- The Work tab gets a "Wake-ups" section after the active work and before Recurring: each row shows the repeat or alarm
  glyph, the label, the next time with "Repeats" / "Runs a command", and a Cancel button. The existing wake-up strings
  are reused.
- Freshness: the page already reloads when a turn of the agent or of Sesori ends. A wake-up is scheduled inside an
  agent's turn and firing one starts a turn, so both show up then. No new subscription.
- `docs/regression/sesori-agents-and-calendar.md` records the section.

Not added: a confirm step before Cancel (the session chip has none), and live updates between turns.

Verification: cubit and service tests (wake-ups loaded, cancel success and failure), a widget test of the section,
analyze, and headless iOS simulator before/after screenshots of an agent's Work tab with fixture data.

## Step 3: Stop, Pause and Resume an agent (25b)

Current behavior: only an agent can pause, through `pause_self`, which stores `paused_at` and `pause_reason` on its
`sesori_agents` row; only Sesori resumes, through `resume_agent`. `message_agent` to a paused agent is stored and waits
for the resume. The app shows "paused · reason" and has no control. Stop exists only on a session page (the abort
route).

Settled (2026-12-11): `message_agent` to any paused agent is refused, naming who paused it (the user, Sesori, or the
agent itself); messages already waiting when it paused still go out on resume; everything can be done from the phone.

Split into two PRs, because the bridge part changes the database and the wire.

### 3a: bridge, wire and `pause_agent`

- The pause record gains who paused: `paused_by` (`user`, `sesori`, `self`) on `sesori_agents`, schema v46. Rows paused
  before it can only have paused themselves, so the migration backfills `self`. A one-sided check keeps `paused_by`
  null on a running agent (SQLite tests ADD COLUMN checks against existing rows), and the code always sets it with
  the pause.
- Wire: `SesoriAgentPauseSummary.pausedBy` (`SesoriAgentPausedBy`, with `unknown` for newer values). Older bridges
  omit it and only knew `pause_self`, so it defaults to `self` with a COMPATIBILITY marker. Older apps ignore it.
- `pause_agent` (Sesori only; `agent_id`, `reason`): pauses the agent with `paused_by = sesori` and stops its running
  turn the way Stop does, sub-agents included, like `retire_agent`. An agent already paused keeps its first pause and
  the tool says by whom.
- `resume_agent` resumes an agent Sesori or the agent itself paused. One the user paused is refused: only the user
  resumes it, from the app, so Sesori cannot undo the user's decision.
- `message_agent` to any paused agent is refused before anything is stored, naming who paused it and why, and how it
  can be resumed. Answers the bridge relays to an agent (`relayAnswer`) still wait for the resume, as do messages
  stored before the pause. `list_agents` and the brief say who paused.
- Phone routes: `POST /agents/:id/pause` pauses with `paused_by = user` and stops the running turn;
  `POST /agents/:id/resume` resumes any pause and delivers what waited, as `resume_agent` does. Both answer with the
  agent's `SesoriAgentSummary`, are idempotent (pausing a paused agent keeps its pause), and answer 404 for an unknown
  or retired agent.
- `docs/regression/sesori-mcp.md` and `docs/regression/sesori-agents-and-calendar.md` record the tool and routes.

### 3b: the agent page

- The agent page header gets Stop while the agent's turn runs (the existing session abort, sub-agents stopped as on
  the session page), and Pause or Resume. Pause takes no reason and asks no confirmation; Stop and Pause answer the
  tap with an alert when they fail.
- The state line says who paused: "Paused by you", "Paused by Sesori · reason", "Paused by itself · reason".
- Against a bridge without the routes (route-not-found 404), Pause and Resume show the existing "update your bridge"
  notice, with a COMPATIBILITY marker.
- The cubit applies the route's answer to the loaded agent at once, and the page's existing reloads keep it fresh.

Not added: a reason field for the user's pause, a confirm before Pause, and telling Sesori when the user pauses or
resumes an agent (it sees it on `list_agents` and on a refused `message_agent`).

Verification: bridge service, tool and route tests (pause, refusals, resume rules, migration), shared JSON tests for
the default, cubit and widget tests, analyze, and headless iOS simulator before/after screenshots of the agent page
running and paused.

## Step 4: MCP sign-in as a To-do (31)

Current behavior: To-dos are text only. Signing in to an MCP server works in the app only from an MCP inventory
screen: a session page's menu (session scope) or Settings › Harnesses › harness › MCP. `McpAuthenticationService`
on the bridge owns the one running sign-in and knows when it completes (`McpAuthenticationCompleted`, with the plugin
id and the `McpServerTarget`). No harness pushes "this server needs sign-in": the inventory is read on demand, and
Claude Code answers it only for a live session.

Design, following the user's rule for 31 that harness needs go to Sesori first and Sesori decides what reaches the
user: Sesori files the sign-in To-do with `file_todo`; the bridge does not file it by itself. An agent that hits an
MCP server needing sign-in tells Sesori, as it does for any blocker. Every MCP-capable harness (Claude Code, Codex,
OpenCode) answers session-scope inventory, so the To-do points at the agent's own session.

Split into two PRs, because the bridge part changes the database and the wire.

### 4a: bridge and wire

- `file_todo` gains an optional `mcp_server` (the server's name as the harness lists it, which is its inventory key).
  The To-do points at the `for_agent` agent's session, or at Sesori's own session when it is for no agent, so Sesori
  can file one for its own MCP servers too. The bridge does not read the inventory at filing time (Claude Code needs a
  live session for that); a wrong name shows up on the MCP screen as a missing server.
- `sesori_todos` gains a nullable `mcp_server_key`, schema v47. The harness and session come from the To-do's agent,
  so nothing else is stored.
- Wire: `SesoriInboxTodo.mcpSignIn` (`SesoriInboxTodoMcpSignIn`: the `McpInventoryRequest` for the agent's session
  scope and the `serverKey`). Null for a plain To-do, and when the agent is gone. Older bridges omit it, so it is
  nullable with a COMPATIBILITY marker. Older apps ignore it and show the To-do as text; the tool description asks
  Sesori to keep the details readable on their own, and the user can still settle it by hand.
- `McpAuthenticationService` gains a `completed` stream of each succeeded sign-in (server key and the
  `McpInventoryRequest` it changed); a listener wires it to `InboxService.settleMcpSignIns`, so the two services stay independent. There, every
  open MCP sign-in To-do whose agent runs on that plugin
  and whose server key matches settles as done through the existing `settleTodo` path, with the note "Signed in from
  the app", so Sesori hears it as it hears a user's Done. It also matches on the sign-in's effect scope: a
  harness-wide sign-in settles every session's To-do, a session one only its own. A project-wide sign-in made from a
  project screen settles nothing (the To-do stays open for the user to mark). `McpSignInTodoListener` in
  `lib/src/listeners/` owns the subscription.
- `list_todos` shows the server of an MCP sign-in To-do. `update_todo` cannot change it.
- `docs/regression/sesori-mcp.md` records the parameter and the settlement.

### 4b: the To-do page

- An open MCP sign-in To-do shows a "Sign in to <server>" button below its details. It opens the existing MCP
  inventory for the agent's session (`showMcpInventory` with `mutationsAllowed: true`), where the server's row runs
  the existing sign-in. `SesoriTodoDetail` lives in `module_app_ui`, so it takes a sign-in callback that the phone
  (`sesori_home_screen.dart`) and desktop (`desktop_sesori_screen.dart`, `desktop_sesori_side_panel.dart`) shells
  provide. The To-do settles itself when the sign-in succeeds; the inbox refresh shows it done.
- The list row gets no new tag; the title says what it is.

Not added: the bridge filing sign-in To-dos by itself (no harness pushes the need, and the rule sends needs through
Sesori), a dedicated sign-in screen (the inventory row already runs it), and checking at filing time that the server
exists.

Accepted limit for now (open question to the user, 2026-12-11): for Claude Code the MCP screen needs the agent's
session process to be live, and otherwise says "Start or resume this session to inspect its MCP servers". An idle
process stops after 45 minutes, so a sign-in To-do opened later often lands there. The sign-in itself covers the whole
harness. The alternative is to have the button start the session's process without a turn, which is new machinery.

Plan review (sub-agent, 2026-12-11): applied the `completed` stream seam, filing for Sesori's own session instead of
refusing without `for_agent`, and the named 4b wiring; raised the Claude Code live-session limit above as a question.

Verification: bridge tool, service and migration tests (filing for an agent and for Sesori, settlement on a completed
sign-in, no settlement for another server or plugin), shared JSON tests, client widget test for the button, analyze,
headless iOS simulator before/after screenshots of an MCP sign-in To-do, and the step 5 L3 run.

## Step 5: verification (2026-12-11)

L3 run on `main` at `375c8381c5`: the bridge built from source, run under `env -i` in an l3-sandbox.sh HOME (`check`
all PASS), signed in to a dev slot account, with OpenCode 2.5.1 on the 9router `test-oai` model; the app on the
headless iOS simulator `sesori-dev-1`. The test MCP server was a local stdlib OAuth server (dynamic registration,
PKCE, an HTTPS authorize endpoint on a throwaway CA trusted only in that simulator) that approves at once.

| Check | Result | Evidence |
|-------|--------|----------|
| Sesori files `file_todo` with `mcp_server`, for an agent and for itself | PASS | `mcpSignIn` points at the agent's session, or Sesori's own; `list_todos` names the server |
| The To-do's Sign in button opens that session's MCP inventory; Manage connection, Sign in reach the browser challenge | PASS | [To-do](https://github.com/sesori-ai/sesori_apps_monorepo/blob/54c7f1b197822915727092d7a56218525a9b0cf4/docs/page2-step5-verification/mcp-todo.png), [challenge](https://github.com/sesori-ai/sesori_apps_monorepo/blob/54c7f1b197822915727092d7a56218525a9b0cf4/docs/page2-step5-verification/mcp-challenge.png) |
| A completed sign-in settles the open sign-in To-dos it covers as Done, "Signed in from the app." | PASS | OpenCode's sign-in is harness-wide, so all four To-dos for `testauth` settled, the agent's and Sesori's; Sesori got one "You did …" notice per batch. [Closed list](https://github.com/sesori-ai/sesori_apps_monorepo/blob/54c7f1b197822915727092d7a56218525a9b0cf4/docs/page2-step5-verification/mcp-todos-settled.png) |
| The browser hop itself | Done from the shell | A headless simulator can't run the `ASWebAuthenticationSession` sheet ("The browser could not continue"), so the authorize URL was fetched with curl and its callback posted to `/mcp/authentication/continue`, which is what the app does with the captured callback |
| Session-scoped settlement (only the session signed in) | Unit tests only | No locally runnable harness has a session-effect sign-in: OpenCode's is harness-wide, and Claude and Codex need real accounts |
| Pause from the agent page; `message_agent` refused naming the user; `resume_agent` refused for a user pause; Resume from the page | PASS | "seo is paused by the user, so it takes no messages…"; "The user paused that agent, so only they can resume it…". [Paused](https://github.com/sesori-ai/sesori_apps_monorepo/blob/54c7f1b197822915727092d7a56218525a9b0cf4/docs/page2-step5-verification/agent-paused-by-you.png), [resumed](https://github.com/sesori-ai/sesori_apps_monorepo/blob/54c7f1b197822915727092d7a56218525a9b0cf4/docs/page2-step5-verification/agent-resumed.png) |
| `pause_agent`, then `message_agent` refused naming Sesori, then `resume_agent` | PASS | "Paused seo: L3 check." / "seo is paused by you (L3 check), so it takes no messages. Resume it with resume_agent first…" / "Resumed seo."; no refused message reached the agent |

Known limit, not a failure: on Claude Code the Sign in button needs the session's live process (option A above,
pending the user's answer).

## Verification matrix

- Every step: touched packages' analyze, format and relevant tests.
- UI steps (1–4): headless iOS simulator check with before/after screenshots, fixture data only.
- Steps 3 and 4: bridge tests for the tools and refusals, and an L3 run on an isolated bridge with the app on a headless
  iOS simulator (pause, refused message, resume; an MCP sign-in To-do completing against a test OAuth MCP server).

## Complexity budget

Step 1 adds no state: one nullable parameter at two widget seams. Step 2 adds one immutable field to the loaded agent
page state and no subscription. Later steps decide their own budgets when they start.

## Cleanup

Step 1 makes nothing obsolete: the user asked to keep the picker code.
