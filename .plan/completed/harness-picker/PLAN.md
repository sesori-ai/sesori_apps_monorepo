# harness-picker: choose the harness, model, effort and account of Sesori and of each agent

## Goal

In every profile, the user picks the harness, model, effort and account (where the harness has added accounts) that
the profile's orchestrator runs on, and separately the same four for each of its agents. One picker does it, from the
phone and the desktop app alike ("everything should be able to change from phone directly").

User report (2026-12-17, voice note, "quite a big problem"): Sesori's harness only shows read-only on the Settings
page, in every profile, and there is no way to change it.

## Today (origin/main 7f8445a966)

### Orchestrator

- Stored per profile: `sesori_profiles.orchestrator_plugin_id` and `orchestrator_account_id`
  (`bridge/app/lib/src/api/database/tables/sesori_profiles_table.dart:17-23`). The roster row
  (`sesori_agents`, `kind = orchestrator`) also has `plugin_id` and the session
  (`bridge/app/lib/src/api/database/tables/sesori_agents_table.dart:55-58`). The model and effort live on the
  orchestrator session's remembered prompt defaults (`SessionPromptDefaults`).
- Settings shows the harness as a plain row with a `ponytail: read-only until switching Sesori's harness lands`
  comment (`client/module_app_ui/lib/src/features/settings/widgets/sesori_settings_section.dart:38-44`). It shows
  only the open profile, so every profile is read-only. Desktop Settings has no Sesori section at all
  (`client/desktop/lib/features/settings/desktop_settings_modal.dart`).
- Model and effort: picked in the orchestrator chat's composer (`AgentModelButtons`, orbits picker and
  `ModelPicker`, `client/module_app_ui/lib/src/features/session_detail/widgets/`), applied to the next turn.
- Account: an Account pill in the orbits picker and an Account row leading `ModelPicker` (#3370), through
  `POST /agents/:id/account`, which accepts the orchestrator and also writes the profile's
  `orchestratorAccountId` (`bridge/app/lib/src/services/sesori_agent_service.dart:789-830`).
- Harness: no path. Every app route resolves its agent through `_rosterAgent`, which drops the orchestrator
  (`sesori_agent_service.dart:879-884`), and `set_agent_model` is orchestrator-only and refuses the caller itself.
  The profile's harness is only ever set at setup (`sesori_setup_service.dart:190, 219`) and read when a lost
  orchestrator is recreated (`:249`).

### Agents

- Model and effort: `POST /agents/:id/model` and the MCP `set_agent_model`; the agent page has a "Model" item in its
  ⋯ menu opening `showSesoriAgentModelSheet`, which reuses `ModelPicker` without the account entry
  (`client/module_app_ui/lib/src/features/sesori/sesori_agent_view.dart:106-126, 253-263`,
  `sesori_agent_model_sheet.dart:119-128`).
- Account: an account chip on the page plus an "Account" menu item (`sesori_agent_view.dart:264-282, 322-345`).
- Harness: `POST /agents/:id/harness` and `set_agent_model` with `harness` move the agent to a new session on the
  other harness (`sesori_agent_service.dart:660-775`). The page's ⋯ menu has a "Harness" item that stacks three
  surfaces: harness sheet, model sheet, confirm dialog (`sesori_agent_view.dart:143-177, 283-301`). The move always
  lands on the new harness's computer login (`sesori_agent_service.dart:719-721`). The moved agent gets only the
  `harnessChanged` opening notice ("call get_brief, go on with your open work",
  `sesori_agent_service.dart:483-494`): no summary of its earlier conversation, and the old session is only reachable
  through the session list.

### What this means

The pieces exist for agents but are split over three menu items and a chip, against the rule that model, effort and
account show and pick together. The orchestrator lacks the harness switch entirely, which is the user's report.

### Earlier decisions this plan follows

- sesori-pivot "later" list (`.plan/completed/sesori-pivot/PLAN.md:583-587`): change an agent's or Sesori's harness
  through a compressed handoff; history shows "Harness changed to X" and earlier history stays visible; it works when
  the old harness is down; the summary is written in a one-off compress session on the new harness from
  `chat_history.db`; fallback is Sesori-owned data plus saying the old conversation could not be read.
- harness-accounts Q3 A (2026-12-14): the orchestrator gets its own account pick, "like its harness". 2026-12-15:
  the orchestrator's account is picked inside its model/effort selector, not a separate picker (#3370).
- Preferences: model, effort and account (as an entry) show and pick together, latest per family with the full list
  one tap away; hand-offs carry a summary, not a transcript; behaviour is uniform across harnesses; never ignore a
  tap; open at once; confirm only on the screen itself, never a sheet stacked on another.

The open user question about where the orchestrator's Account choice sits (#3370) was not found in the repo, the PR
comments or `.sisyphus`; this plan puts it inside the shared picker in both places, which agrees with both earlier
decisions. If the open question says otherwise, step 4 follows the answer.

## Design

### One picker: "AI" sheet

One sheet, `showSesoriAiSheet`, used by Settings for the orchestrator and by the agent page for an agent:

- Top: the eligible harnesses as a row of chips with their logos (from `GET /sesori` `eligibleHarnesses` /
  `SesoriAgentList.harnesses`), the current one selected. A harness that cannot start now answers the tap with its
  reason (the existing `SesoriHarnessUnavailableReason` text), never ignores it.
- Below: `ModelPicker` for the selected harness's models (latest per family, "All N models" one tap away), with the
  account entry leading it when that harness has added accounts.
- Same harness: a model, effort or account pick applies at once, as today (next turn; an account switch stops the
  running turn as today).
- Another harness: the pick does not apply on tap. The sheet's footer shows, on the sheet itself, "Sesori continues in
  a new conversation on Codex, with a summary of this one." plus "Its running turn stops." while one runs, and a
  "Switch to Codex" button. No stacked confirm dialog. The selection is harness + model + effort + account in one go.

The agent's three menu items (Model, Account, Harness) and the account chip go; one control opens the sheet (see the
open question for where it sits). Settings' "Sesori's AI" row becomes tappable and reads
`Claude Code · Opus 5.5 · High` (plus `· Work` on an added account), on phone and in a new Sesori section on desktop
Settings.

### Harness switch (agents and the orchestrator alike)

Decided, from the rules above:

- **What it does:** a fresh session on the new harness, in the old session's project and folder, YOLO, with the
  roster row, work list, wake-ups, PR watches, pages and queued deliveries moved, as `_moveAgent` already does. For the
  orchestrator, the profile's `orchestratorPluginId` and `orchestratorAccountId` change in the same transaction, so a
  recreated orchestrator lands on the new harness. The old session becomes a plain read-only history session.
- **Hand-off:** the new session's opening notice carries a summary of the old conversation, not the transcript. The
  summary is written by a one-off compress session on the *new* harness, from the old conversation's transcript as
  the bridge holds it, so it works when the old harness is signed out, out of quota or uninstalled, which are the
  likeliest reasons to switch. The compress session gets the transcript inline in its prompt (newest part, capped),
  so it needs no tool calls or file reads. The full transcript is also saved as a file, and the new session's notice
  names its path ("read it only if you need details"), as `SessionSendService` does for a merge. When the transcript
  cannot be read or the compress session fails, the notice says the earlier conversation could not be summarised, and the brief, work list
  and instructions carry on. The old harness is never asked to write anything.
- **When it applies:** at once, on "Switch". A model, effort or account change keeps applying from the next turn.
- **In-flight turn:** stopped first, as a harness move already does; its partial output stays in the old conversation
  and so in the summary's source. When it does not stop, the switch is refused (409) with a toast naming why, and
  nothing moves.
- **Timing of the notice:** the switch answers once the new session exists. The compress job then runs unawaited,
  outside the move lock, and the opening notice (with or without summary) goes out when it ends, so the user never
  waits on a summary. Messages to an agent already wait for its pending notice. Sesori's own chat does not: the user
  can type during the compress window (up to a few minutes) and gets an answer without the summary. Accepted. A paused
  agent's notice waits for its resume, as today.
- **History:** the new conversation opens with a "Moved to Codex" card (the existing notice card) that links to the
  earlier conversation, opened read-only. Inline continuous history across the chain is a later phase.
- **Other devices:** the existing `sesori.profiles.changed` SSE (#3404) makes every connected app reload `GET /sesori`, so a
  desktop showing Sesori's chat follows the new session instead of typing into the old one.

Uniform across harnesses: the compress session uses only "start a session, send a prompt, read the final text",
which every eligible harness has.

## Phase 1 (this plan, in detail)

| Step | Title | Size | Depends on |
|---|---|---|---|
| 1 | 🌱 [harness-picker] Plan Sesori's and agents' AI picker [step 1/10] | plan only | — |
| 2 | 🚧 [harness-picker] Move Sesori to another harness (bridge) [step 2/10] | ~800 | 1 |
| 3 | 🚧 [harness-picker] Summary hand-off on every harness move (bridge) [step 3/10] | ~900 | 2 |
| 4 | ⚙️ [harness-picker] One AI sheet: harness, model, effort and account [step 4/10] | ~700 | 2 |
| 5 | ⚙️ [harness-picker] Agent page opens the AI sheet [step 5/10] | ~400 | 4, question |
| 6 | ⚙️ [harness-picker] Sesori's AI in Settings, phone and desktop [step 6/10] | ~500 | 4 |
| 7 | 🌿 [harness-picker] Check-ins and Skills in desktop Settings [step 7/10] | ~300 | 6 |
| 8 | 🌿 [harness-picker] "Moved to X" card with the earlier conversation [step 8/10] | ~350 | 2 |
| 9 | 🌱 [harness-picker] Reconcile regression docs [step 9/10] | docs | 2-8 |
| 10 | 🌿 [harness-picker] Verify the matrix and retire the plan [step 10/10] | docs | 9 |

Steps 3 and 4 can run in parallel after 2; 5, 6 and 8 in parallel after 4 (8 only needs 2).

### Step 2: move Sesori to another harness (bridge)

- `POST /agents/:id/harness` and `POST /agents/:id/model` accept the orchestrator: a `_memberForUser` lookup
  (orchestrator or agent, not retired) replaces `_rosterAgent` for these two routes. The model route writes the same
  remembered prompt defaults the orchestrator's composer writes, so the two stay one value. `set_agent_model` keeps refusing the orchestrator (the user, not
  Sesori, moves Sesori).
- `SetAgentHarnessRequest` gains a nullable `accountId` (absent or null = the computer's login, so older apps keep
  today's behaviour), checked against the target harness's accounts (404 like the account route) before
  anything changes. `_moveAgent` passes it to `createSesoriSession` instead of the hard-coded `null`.
- For the orchestrator, a new `SesoriProfileRepository.setOrchestratorHarness` (`orchestratorPluginId` +
  `orchestratorAccountId`) runs inside `createSesoriSession`'s `register` callback, right after `moveSession`: that
  callback already runs in the transaction that stores the session (`session_creation_service.dart:49-50`), so no new
  transaction API is needed.
- `moveSession` needs two fixes before it can move the orchestrator (review findings 1-2):
  - it always writes `pendingOpeningNotice = harnessChanged` (`sesori_agent_dao.dart:77-79`,
    `sesori_agent_repository.dart:163`), which the column check rejects on an orchestrator row and rolls the whole
    move back. Make the notice nullable and pass null for the orchestrator;
  - it hard-codes `_rolesBySession[sessionId] = SesoriAgentRole.agent` (`sesori_agent_repository.dart:167-169`). The
    moved orchestrator would then be treated as an agent by `SesoriGuardService`, interaction pushes, check-ins,
    permission retry and `first_session_turn_listener`. Write `agent.role`, with a test on `roleOfSession` after an
    orchestrator move.
- Messages to Sesori queued before the move would land in the old session: a `toSesori` delivery fixes its recipient
  session when queued (`sesori_message_service.dart:219-225`) and only `toAgent` re-checks (`:239-247`). The build
  re-reads the orchestrator and skips a stale session; after an orchestrator move, `resumePending` runs for the
  profile's agents, as `_deliverOpeningNotice` does (`sesori_agent_service.dart:419`). Other one-shot notices already
  on the old session's lane (a page outcome, a To-do reply in the same second) are a rare, accepted loss.
- The orchestrator's notice cannot use the pending opening notice column (its check allows it only on agent rows), so
  it is sent straight through `SessionNoticeService`, as `_startOrchestrator` sends the brief, with orchestrator
  wording ("You are Sesori, moved to a new conversation on X…"). A bridge restart before it goes out loses it, and
  the new orchestrator session then sits without any notice until the user types; accepted, since Sesori reads
  `get_brief` at the start of every conversation anyway. The step 10 matrix covers a restart during a move.
- A new `SesoriNotice.harnessChanged{pluginId, harnessName, previousSessionId}` detail rides on both the agent's and
  the orchestrator's notice, so the app can render the card in step 8. An agent's notice gets it in memory from the
  move; one sent after a bridge restart or a resume goes without the detail (no card), since the pending notice
  column stores only the kind. The app's notice switch maps it to nothing until step 8.
- `GET /sesori` already returns the new `orchestrator.sessionId`. The other-device signal and the
  `supportsOrchestratorHarness` capability move to step 6, with their consumers (#3405 review: no wire field
  without a consumer). Step 6 reuses #3404's `sesori.profiles.changed` reload path, emitted after an orchestrator
  move, rather than a new event, and adds the capability (COMPATIBILITY default false) so the app answers the tap on
  an older bridge with "Update Sesori on this computer to switch".
- The move is persisted first and published after: the profile row takes the account the new session ended up on
  (none when that account was removed while the harness created it), and the in-memory roles and the session-move
  event follow only once the transaction committed. A message to Sesori already on its way to the old session is
  not sent to the new one too; only one that did not go out is redelivered there.
- Tests: service tests for the orchestrator move (profile row, roster row, account, refusal on busy turn, same
  harness, unknown account), handler tests for the new body field, drift-free (no schema change).

### Step 3: summary hand-off on every harness move (bridge)

- New `HarnessHandoffService` (one owner). It works only through the bridge's services (`ChatHistoryService`,
  `SessionCreationService`, `SessionPromptService`, `SessionDeletionService`), never a plugin directly:
  - builds the old transcript with `SessionTranscriptMarkdownBuilder` from the bridge's stored history
    (`chat_history.db` from the last compaction onward, the old plugin's history only for gaps, as the pivot design
    says) and saves it with `PromptUploadRepository.save` for the new session;
  - starts a throwaway project-less session on the new harness and account, hidden from session lists, SSE and
    pushes (the implementer names the creation flag; a hidden session kind if none exists), and prompts it with a
    fixed compress instruction plus the transcript inline, newest part first, capped (about 60 KB), so it needs no
    tools and raises no permission prompt (it is not a YOLO roster session);
  - reads its final text, and deletes the throwaway session in every path.
- `_moveAgent` starts it unawaited after the move commits and after the move lock is released; the summary is handed
  to the notice's build in memory (the pending notice column stores only the kind,
  `sesori_agent_service.dart:468-495`). The notice guidance carries the summary and the transcript path, or the
  "could not be summarised" line on any failure or after a 3-minute cap.
- No new persistence: a bridge restart mid-compress sends an agent's notice without a summary (its pending notice
  survives restarts) and loses the orchestrator's (step 2). Accepted: rare, and the brief and work list carry on.
- Tests: summary present, transcript unreadable, compress failure and timeout fallbacks, throwaway session deleted and
  never listed or pushed, logs carry ids and sizes only (no transcript or summary text).
- As built (step 3 PR):
  - The old transcript is read from the bridge's store only (`storedOnly`), with no gap fill from the old plugin, and
    always saved first as `earlier-conversation.md` for the new session.
  - No throwaway session and no new plugin capability (review decision, after a headless-CLI version): the summary
    is one side question to the OLD session through the existing `SideQuestionPluginApi`
    (`SessionRepository.askSideQuestion`, which refuses harnesses without `supportsSideQuestions`). It is stored
    nowhere and reaches no side chat, transcript or app event. Today Claude Code and Codex answer; every other
    harness, and any refusal, error (signed out, out of quota), empty answer or the 3-minute cap, gives the new
    session the transcript path alone.
  - Ordering: each orchestrator move takes its own hold on messages to Sesori (`SesoriMessageHoldTracker`), from
    before its new session is stored until its move notice is sent. Only the newest move's sent notice frees them; an
    older move's notice, a failed or superseded move ends only its own hold. A dropped move notice is retried (5
    tries, doubling from 2 s) before they go. A newer move supersedes an older move's summary, which is dropped.
  - A paused agent's move runs the hand-off too. The result is stored with the new session (a
    `sesori_tool_session_records` row of the agents group, no migration) and the notice reads it on the resume, after a
    restart too; it is cleared once the notice is sent. A resume while the summary runs leaves the notice to the
    hand-off's end.

### Step 4: one AI sheet (client)

- `module_app_ui/lib/src/features/sesori/sesori_ai_sheet.dart`: harness chip row + `ModelPicker` + account entry +
  switch footer, as in Design. It takes plain inputs and callbacks (`harnesses`, `current` harness/model/account,
  `loadModels(pluginId)`, `accountsOf(pluginId)`, `setModel`, `setAccount`, `switchHarness`), so the agent page and
  Settings share it without a shared cubit.
- Reuses `ModelPicker`, `ModelPickerSectionBuilder`, `SessionSelectionCalculator`, `switchSesoriAccount`'s chooser and
  `sesoriAccountText`. `showSesoriAgentModelSheet`, `showSesoriAgentHarnessSheet` and `showSesoriAgentMoveDialog`
  are deleted once step 5 lands (step 5 removes the last callers).
- Every tap answers: an unavailable harness gives its reason; a switch in flight answers "busy"; a failure shows the
  refusal toast (turn not stopped, move in progress, unknown account, older bridge).
- Widget tests for the sheet states (same-harness pick, other-harness footer, busy, unavailable harness, failure).

### Step 5: agent page opens the AI sheet (client)

- The agent page shows one "AI" control (placement per the open question) reading `Codex · gpt-6.3 · High` (plus
  account), opening the sheet. The Model, Account and Harness menu items and the account chip go.
- `AgentDetailCubit.setHarness` takes `accountId`; `AgentsApi.setAgentHarness` sends it.
- Update `sesori_agents_views_test.dart` and the agents sim test.

### Step 6: Sesori's AI in Settings, phone and desktop (client)

- `SesoriSettingsCubit` reads the orchestrator's model, effort and account through one new
  `SesoriAgentsService.loadOrchestratorAi(profileId)`, which reads the orchestrator's stored session the way
  `SesoriAgentsService.loadAgentPage` reads an agent's (`session.promptDefaults`, the session's account, the harness's
  accounts), and follows `session.prompt_defaults_changed` for that session id as `AgentDetailCubit` does
  (`agent_detail_cubit.dart:113-114, 282-285`). `setModel` needs the orchestrator accepted by
  `POST /agents/:id/model` too (step 2 widens `_rosterAgent` for that route as well), `setAccount` already accepts
  it, and `switchHarness` uses step 2's route.
- The "Sesori's AI" row becomes a chevron row with the `Claude Code · Opus 5.5 · High` value, opening the sheet;
  the `ponytail` comment goes.
- Desktop Settings gets a "Sesori · <profile>" section with this row.
- After a switch, `SesoriProfileService.refresh()` runs at once. The bridge emits #3404's `sesori.profiles.changed`
  after an orchestrator move, so other devices reload too, and `GET /sesori` gains `supportsOrchestratorHarness`;
  the chat follows the new session.

### Step 7: Check-ins and Skills in desktop Settings (client)

Desktop has no Sesori settings today, so Check-ins and Skills are missing there (a sibling gap of the user's report;
one look on phone and desktop). sesori-pivot step 24 built both as pushed pages desktop can host through
`SettingsPageChrome`, so this is wiring into step 6's section, not new UI. Kept apart so step 6, the user's actual
report, stays small.

### Step 8: "Moved to X" card (client)

- `SesoriNotice.harnessChanged` renders as the existing Sesori notice card, "Moved to Codex", with "Earlier
  conversation" opening the old session read-only (the existing `openSession(readOnly: true)` path). Same for agents.

### Step 9: docs

`docs/regression/sesori-mcp.md` (harness route for the orchestrator, `accountId`, hand-off), `session-creation-and-options.md`,
`harness-accounts.md`, `sesori-home-and-first-run.md` (Settings row), `session-sending.md` (shared transcript saving).

### Step 10: verification and retirement

Run the matrix below, record results here, move the plan to `.plan/completed/harness-picker/`.

As run (2026-12-18, results in TRACKER.md):
- Every cell passed on a headless iOS simulator against a sandboxed bridge, with Claude Code, Codex and OpenCode
  all pinned to 9router `test-oai`.
- The signed-out cell follows step 3 as built. The summary comes from the old session, so a signed-out old harness
  gives the new session the transcript path alone, not a summary from the new harness.
- The two-clients cell used one simulator as the second client. The bridge's move route, the same one the app
  calls, stood in for the first.
- Finding: the first move of an agent into a folder OpenCode has not opened yet failed with 409, after the running
  turn had already stopped. Fixed in the follow-up PR "Moving to OpenCode checks the model before stopping the turn,
  and waits for a new folder's models". A move now checks the model in the agent's own folder before it stops
  anything, and OpenCode asks again while a new folder lists no models. Details are in TRACKER.md.

Re-run with that fix (2026-12-18, results in TRACKER.md under "Follow-up run"):
- Same harness got a distinct model change, and the Codex mid-turn move was run again, this time moving away from
  Codex. The first move into a folder OpenCode has not opened was run again too, with a control on the old bridge.
- Accepted reductions: account picks are left out of the same-harness cell (the user's To-do "Try account switching
  with your real Claude Code and Codex accounts" covers them). The two-clients cell uses one simulator, because the
  user's rule is a single headless iOS simulator.

## Verification

Highest level: L3 Release, client end to end on a headless iOS simulator (`xcrun simctl boot`, never Simulator.app;
slot per `sesori-local-testing`) against a local sandboxed bridge with models pinned to 9router, fixture data only.

| Cell | Checks |
|---|---|
| iOS sim, Claude Code → Codex, orchestrator | Settings row opens the sheet; pick Codex + model + effort; Switch; chat follows the new session; "Moved to Codex" card; Earlier conversation opens read-only; Sesori's next reply shows it knows the hand-off summary |
| iOS sim, Codex → OpenCode, agent, mid-turn | Switch while a turn runs: the turn stops, the move lands, the notice carries the summary |
| iOS sim, old harness signed out | Switch still works. The summary comes from the old session (step 3 as built), so with the old harness signed out the new session gets the transcript path and no summary |
| iOS sim, compress failure (forced) | Notice says the conversation could not be summarised; agent carries on from its brief |
| iOS sim, same harness | A distinct model pick and an effort pick apply from the next turn, with no new session. Accepted reduction: account picks are covered by the user's To-do "Try account switching with your real Claude Code and Codex accounts" |
| iOS sim, bridge restart during a move | The move either fully happened or not; an agent's notice still arrives (without summary); Sesori answers the next message |
| iOS sim, two clients | A second client follows the orchestrator's new session through `sesori.profiles.changed`. Accepted reduction: one simulator, with the bridge's move route (the one the app calls) as the other client, because the user's rule is a single headless iOS simulator |
| iOS sim, first move into a folder OpenCode has not opened | The move succeeds. A model the folder does not offer is refused before the turn stops: the turn keeps running and the session stays |
| Bridge unit and handler tests | Steps 2 and 3 as listed |

Desktop is covered by widget tests for the Settings row; it shares the sheet, so no separate desktop run.

## Complexity budget

- New persistent: one column, `sesori_agents.session_number` (schema v57, step 6, #3422), one higher per move, so the
  newest chat wins over a stale report. The profile columns and the pending opening notice already existed, and step
  3 keeps a paused agent's hand-off in a `sesori_tool_session_records` row, with no migration. Wire:
  `SetAgentHarnessRequest.accountId`, `SesoriNotice.harnessChanged`, `sessionNumber`, one capability flag (step 6),
  and the existing `sesori.profiles.changed`, reused.
- New in-memory: one unawaited hand-off job per move, outside the move lock, holding the summary until the notice is
  built. As built (step 3), the summary is a side question to the old session, with no throwaway session.
- Changed seams: `moveSession` keeps the member's role and takes a nullable notice; the `toSesori` delivery build
  re-checks the orchestrator's session; two app routes accept the orchestrator.
- Deliberately not added: a persisted session chain and inline joined history (later phase); resuming a compress
  after a bridge restart; letting Sesori move itself; per-harness summary prompts.

## Cleanup

In this plan: delete `showSesoriAgentModelSheet`, `showSesoriAgentHarnessSheet`, `showSesoriAgentMoveDialog` and
their strings (step 5); the `ponytail` comment and read-only row (step 6); the agent page's account chip and three
menu items (step 5). No 1.x leftovers found.

## Review

Architecture plan review (sub-agent, opus, 2026-12-17): pass with fixes, 11 findings, all applied: `moveSession`'s
notice and role for the orchestrator, `toSesori` deliveries after a move, compress job unawaited and outside the
lock, transcript inline in the compress prompt with a hidden throwaway session, the transaction seam, the budget,
SSE scope, desktop Check-ins/Skills split into step 7, the restart cell, and the Settings data source.

## Conflicts with work in flight

- `client/module_app_ui/lib/src/l10n/app_en.arb` and generated `app_localizations*.dart`: touched by #3400
  (launch-straight-to-chat) and calendar-agent-filter. Steps 4-8 add strings; rebase after them and regenerate.
- `client/module_app_ui/lib/sesori_app_ui.dart` (exports): #3400. Step 4 adds one export.
- `client/desktop/lib/features/settings/desktop_settings_modal.dart`: steps 6-7; nothing in flight touches it.
- `client/module_app_ui/lib/src/features/sesori/sesori_agent_parts.dart` and
  `client/app/integration_test/sesori_agents_sim_test.dart`: calendar-agent-filter. Step 5 may touch both.
- `client/desktop/lib/features/sesori/desktop_sesori_screen.dart`: #3400; this plan does not need it.
- first-run-halo (#3399, first-run-p1-2) and first-run-opening-mocks touch `module_prego` and `design_catalog` only:
  no overlap.

## Later phases (rough)

- Continuous history: a persisted session chain per agent (`agentId → sessionId, pluginId, startedAt, reason`), the
  earlier conversation shown inline above "Harness changed to X", and its history rows kept from pruning.
- Pick model, effort and account when a profile is created and when Sesori creates an agent, with the same sheet.
- Let Sesori switch an agent's harness when the user asks in chat, and consider a fallback harness when one runs out
  of quota.

## Answered question

Where the agent page's AI control sits: the user picked (A), a chip under the name, where the account chip sits
today (2026-12-17). The other option was (B) the header subtitle line itself, tappable. Mocks: `/Users/alexandrudochioiu/sesori-eng-agent/harness-picker-mocks/` (light_/dark_ settings, sheet_same, sheet_switch, agent_a, agent_a_sheet, agent_b; built from real Prego components and the real ModelPicker with fixture data, captured on a headless iOS simulator).
