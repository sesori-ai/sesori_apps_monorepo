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

## Later steps (rough)

4. **MCP sign-in as a To-do (31).** When an agent's harness reports an MCP server that needs sign-in, a To-do of a new
   kind opens the existing in-app MCP authentication and settles when it succeeds. Needs a new To-do shape on the wire,
   so an older app needs an honest fallback.
5. **Verify and retire.** Run the matrix below and move the plan to `.plan/completed/`.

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
