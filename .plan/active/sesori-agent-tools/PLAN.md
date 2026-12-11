# Sesori agent tools

## Goal

Give Sesori the roster tools the 2.0 feature audit left open (`.plan/completed/sesori-pivot/PLAN.md`, Later phases,
items 10, 12 and 18; `V1-FEATURE-AUDIT.md`, agent retirement): retire an agent, merge one agent into another, move an
agent to another profile, and show each computer's waiting count in the computer menu (#2924). The user decided the
set on 2026-12-09.

Constraints from the user: merging whole profiles is future work, and the full agent transcript (feature 15) is
deferred. Nothing here may block either, so no step deletes an agent's session, transcript, messages or work list.

## Step 1: Sesori can retire an agent (this PR also raises the plan)

### Current behavior

- `sesori_agents` holds each profile's orchestrator and agents, one session each. A row goes only with its session or
  profile (cascade); nothing removes an agent while keeping its session.
- The Agents screen and the agent page read `GET /agents?profile=`, then `GET /agents/:id/{messages,work,skills}`.
  An agent missing from `GET /agents` shows "This agent is gone." The footer already says "Sesori creates, retires
  and assigns agents", but no tool exists.
- What can still reach an agent's session: duties (owned through `sesori_duties.owner_agent_id`, which already goes
  back to the orchestrator when an agent row is deleted), wake-ups (`session_wake_ups`, by session), PR watches (the
  PR monitor group, by session), messages and work-list changes from Sesori (outboxes that re-read the agent by id
  right before each send and skip when it is gone), the opening notice, and a turn that is running.

### Behavior

`retire_agent(agent_id)`, orchestrator only, for an agent of its own profile:

- The roster row stays, with a new nullable `retired_at`. Every roster lookup (`agentById`, `agentForSession`,
  `membersOfProfile` and the rest) leaves retired agents out, so for every tool and outbox the agent is gone:
  `message_agent`, work and duty tools and `resume_agent` refuse its id as unknown, messages and work changes waiting
  for it are never sent, `list_agents` drops it and its name can be used again. Its session stays one of Sesori's
  (protected from archive and delete, never an outside session).
- Its duties come back to Sesori (owner set to null, as when an agent row is deleted). The reply names them, so
  Sesori can reassign or delete them; nothing is lost silently.
- Its wake-ups are cancelled.
- Its PR watches end: the tool host reports its session as ended to tool groups, and the PR monitor drops the
  watches of ended sessions at its next poll.
- A running turn is stopped the way Stop does (sub-agents too), and the harness process is released. A failed stop
  is logged and the retirement stands.
- Its open work items stay on its list as history; the reply names them so Sesori can hand what still matters to
  another agent.
- History stays readable: `GET /agents` keeps retired agents with `retiredAt` (UTC ms), and the history routes
  still answer for them. The app lists them under "Retired" below the active agents, their page still opens and
  reads "Retired" as its state, and Settings (skills, check-ins) leave them out.
- Retiring is final in this step; there is no un-retire. The session and its transcript stay, so a later merge or
  revive can use them.

### Changes

- Bridge DB: `retired_at` on `sesori_agents` (schema 43, nullable, no backfill). DAO roster reads filter on it;
  separate reads include retired rows for history.
- `SesoriAgentRepository`: `retire`, `agentIncludingRetired`, `membersIncludingRetired`, `isRetiredSession`;
  `SesoriAgent.retiredAt`.
- `SesoriAgentService.retireAgent`, using `DutyRepository.handBackDutiesOf`, a new
  `SessionWakeUpService.cancelAllOfSession`, and `SessionAbortService`.
- History reads (`agentList`, `workOfAgent`, `messagesOfAgent`, `agentSkills`) include retired agents.
- Tool interface: `SesoriToolSession.archived` becomes `ended` (archived, or a retired agent's session); the PR
  monitor reads it.
- `AgentTool.retireAgent` and its handler; tools_list golden.
- Shared wire: `SesoriAgentSummary.retiredAt` (nullable; 2.0 is unreleased, so no compatibility marker).
- Client: `AgentsState.loaded` gains `retired`; the Agents view adds a Retired group; the state text says
  "Retired"; `_groupedSkills` leaves retired agents out.
- Regression docs: `sesori-mcp.md` (tool row and contract), `sesori-agents-and-calendar.md` (Retired group).

### Complexity budget

- New persistent state: one nullable column. No new in-memory state.
- The notice service refuses a retired agent's session (review: a command wake-up already running would otherwise
  start a turn), retirement turns off auto-continuation, and the marker and duty hand-back share one transaction.
- Deliberately not added: un-retire, moving open work automatically, a question-page approval before retiring (the
  user decided against it), a dedicated retirement service.
- Accepted risk (rare, low damage): a message from the agent to Sesori still waiting when it is retired is dropped;
  a PR report already in flight in the moments before the next poll may still reach the stopped session.

### Verification

- Bridge unit tests: repository filter and retire, `retireAgent` (refusals, duties handed back, wake-ups cancelled,
  turn stopped, history reads), tool group text, PR monitor drop of ended sessions, tools_list golden, migration test.
- Client: agents cubit and view tests for the Retired group.
- Analyze and test `bridge/app`, `bridge/sesori_tool_interface`, `bridge/sesori_tool_pr_monitor`,
  `shared/sesori_shared`, `client/module_core`, `client/module_app_ui`.

## Step 2: Sesori can merge one agent into another

### Current behavior

Sesori can retire an agent (step 1), but it cannot hand one agent's conversation to another. The app's Send to
session (`SessionSendService.send`) already does the hard part for any two root sessions: the source writes a handoff
summary in a normal turn (up to 15 minutes), its transcript is saved, and the target gets both as a prompt.

### Behavior

- New Sesori-only tool `merge_agent` (`agent_id`, `into_agent_id`), both agents of the caller's profile.
  - Refused at once:
    - an unknown or retired agent (either one);
    - the same agent twice;
    - a paused target, because the handoff starts a turn in it.
  - Otherwise it replies at once that the merge started, and the rest runs in the background, because the summary
    can take minutes.
- On start, the source's waiting opening notice is dropped. An agent made a moment earlier by
  `create_agent_from_session` is merged rather than introduced, which replaces a separate read_outside_session tool.
- The background merge runs `SessionSendService.send(source, target)`. When the target has accepted the handoff:
  - the source's open work is added to the target's list (open subtasks only), and the target is told the usual way;
  - the source is retired with step 1's behavior, except that its duties go to the target rather than to Sesori.
    Its turn stops, its wake-ups and watches end, and its history stays readable.
  - Sesori gets a notice naming the moved duties and work.
- A failed send changes nothing: the source keeps its conversation, work and duties. Sesori gets a notice with the
  send's error code and can try again.
- It stays agent-to-agent, so whole-profile merges can later run it once per agent.

### Changes

- Duty hand-back takes a new owner (null for Sesori). Retirement takes that owner.
- `SesoriAgentService.mergeAgent` plus a background step, using `SessionSendService` and `WorkListService.addItem`.
- `merge_agent` in `AgentTool`, its group text, `sesoriToolNames`, the tools_list golden and the regression docs.
- No wire change and no app change: a merged agent shows under Retired.

### Complexity budget

- No new persistent state. The background merge is not resumed after a bridge restart: the send fails, nothing
  moves, and Sesori can call `merge_agent` again.
- Deliberately not added:
  - per-code failure wording (the notice names the error code);
  - moving completed work;
  - moving the source's own skills (they stay readable on its page);
  - user approval (retire needs none either).
- Accepted risks (rare):
  - a source retired or paused while its merge runs is still merged (a target paused or retired before the handoff
    prompt fails the merge; one retired right after it hands the duties to Sesori);
  - a failed merge leaves the source's opening notice dropped;
  - a work item the target's list refuses (too long) is named in the notice and stays on the source's list as
    history.

### Verification

- Bridge unit tests:
  - `mergeAgent` refusals;
  - a successful merge (work added, duties to the target, source retired, notice);
  - a failed send (nothing changed, failure notice);
  - an opening notice dropped at start;
  - the tool group text;
  - the tools_list golden.
- Analyze and test `bridge/app` and `bridge/sesori_plugin_interface`.

## Step 3: Sesori can move an agent to another profile, after the user approves

### Current behavior

An agent belongs to one profile for good: `sesori_agents.profileId` never changes. Sesori cannot see other profiles
either, because no tool lists them. Approval exists only as permission cards, which Sesori's always-approve mode
auto-allows and which live only in memory, or as question pages, whose answers the bridge relays to Sesori without
acting on them.

### Behavior

- New Sesori-only tool `list_profiles`: every profile on this computer with its id, name and whether it is archived.
- New Sesori-only tool `move_agent` (`agent_id`, `to_profile_id`), for an agent of the caller's profile.
  - Refused at once:
    - an unknown or retired agent;
    - an unknown or archived profile;
    - the caller's own profile;
    - a name the target profile already uses.
  - Otherwise nothing moves yet. The bridge files a page it owns in the source profile's inbox, tagged for the agent,
    with one question: "Move <agent> from <profile> to <profile>?", and the options Approve and Reject. The pending
    move (agent id, target profile id) is stored on the page row, so it survives restarts. The tool replies with the
    page id.
  - Sesori cannot update, extend or dismiss that page.
- On Approve the bridge re-checks everything, then moves the agent in one transaction plus the skills under the
  learning lock:
  - the roster row and the duties the agent owns get the target profile; the duties' state folders and the agent's
    instructions file move to the target profile's folder;
  - skills only this agent loads move with it, with a fresh id when the id is taken in the target;
  - the agent leaves the audience of every other skill (shared, everyone or Sesori-only skills stay behind and are
    not copied);
  - work list, wake-ups, PR watches and messages follow the agent's session and need nothing.
  - The source Sesori is told the outcome (moved, or why not). The target Sesori and the agent get a notice, so the
    agent re-reads its brief.
- On Reject nothing moves and the source Sesori is told.
- A paused agent can move; a running turn is not stopped. Pages and To-dos already tagged for the agent stay in the
  source inbox.
- The move itself takes no approval, so a later profile merge can run it once per agent.

### Changes

- A nullable pending-action column on `sesori_question_pages` (migration, DAO, model), set only by the bridge.
- `InboxService`: file an action page; refuse Sesori's edits and dismissal of it; on submit or reject of an action
  page, run or drop the action and tell Sesori.
- `SesoriAgentService.moveAgent` (request and apply), roster and duty DAO updates, `LearningRepository` moves for the
  instructions file and skills, and `DutyStateRepository` moves for the duty state folders.
- `list_profiles` and `move_agent` in `AgentTool`, group texts, `sesoriToolNames`, the tools_list golden, the Sesori
  playbook line and the regression docs.
- No wire change and no app change: the agent drops off the source roster on its next reload.

### Complexity budget

- One new persisted column; the action is a typed model with one kind.
- Deliberately not added:
  - copying shared skills;
  - moving pages and To-dos tagged for the agent;
  - a "moved to" marker in the source roster;
  - renaming on a name clash (refused instead);
  - stopping a running turn.
- Accepted risks (rare):
  - a file move that fails after the database moved is logged and named in the notice, and the database stays moved;
  - a message the agent sent before the move reaches the target's Sesori;
  - a crash between claiming the decision and the move leaves nothing moved and Sesori untold;
  - a second pending move for the same agent fails its re-check, and Sesori is told;
  - a paused agent moves without a notice of its own; the target's Sesori is told to have it read get_brief.

### Verification

- Bridge unit tests:
  - `list_profiles` output;
  - `move_agent` refusals;
  - the filed page and its stored action;
  - Sesori's edits and dismissal of it refused;
  - Approve moves the roster row, duties, files and skills (an id clash included);
  - Approve that fails a re-check moves nothing;
  - Reject moves nothing;
  - the notices;
  - the migration;
  - the tools_list golden.
- Analyze and test `bridge/app` and `bridge/sesori_plugin_interface`.

## Later work (rough; each gets detail when it starts)

- **Each computer's waiting count in the computer menu (#2924).** Why: audit item 18 adapts the Computers entry. What:
  the menu shows how many pages and To-dos wait on each computer, from data the bridges already serve.

## Lifecycle

After the feature steps, one step reconciles `docs/regression/` and one runs the recorded coverage and moves this plan
to `.plan/completed/`. Coverage level: L2 (bridge and client tests) for every step, plus a headless iOS simulator check
of the Agents screen for any step that changes it.
