# Orchestrator reliability

Sesori 2.0 runs one orchestrator (Sesori) and its agents. Dogfooding showed that work gets lost or stalls between
them. This plan makes the work state structural, so nothing depends on prompts being followed. It also adds the in-app
privacy wording that 2.0 ships with.

## Goal

1. **Blocked items.** Work items get a real blocked state that needs a reason and says what would unblock it. Today
   agents write "ON HOLD", "PAUSED" or "blocked on…" into titles, and one stale "ON HOLD" title outlived its finished
   work. There is no separate pending/in-progress split.
2. **Typed unblock links.** A blocked item waits on links the bridge already sees resolve: a PR, another work item, a
   user To-do, a question page, or a time. When every link has resolved, the item opens again and its owner is woken
   with what happened (for a page, the answers themselves).
3. **Structural delegation.** When Sesori sends an agent work, the item lands on the agent's list in the same tool call.
4. **Sesori's waiting-on list.** Promises Sesori makes and replies it expects become blocked items on its own list.
   They are durable state that survives compaction.
5. **Auto-wake loop.** An idle agent with open, unblocked items is woken to continue, with backoff and a no-progress
   stop. This replaces the check-in digest of the original brief.
6. **A small check-in digest.** It shows only what the loop cannot resolve.
7. **Privacy wording in the app**, on onboarding and in settings.

## Scope

Phase 1 is the steps below. Out of scope: website, docs-site and store copy (Growth owns those), script-based unblock
checks, cycle detection, and any new table for waits.

Later phases (rough what and why only):

- **External checks.** Unblock conditions as short scripts, reusing the duty script runner, for things no bridge event
  covers (a fastlane release, a PR's *approval*, a deploy). Phase 1 covers the events the bridge already sees.
- **Onboarding: find unfinished work in existing sessions.** Open PRs, promises and recurring checks become blocked
  items and duties. This sits on top of the scheduled-task takeover, so a new user's Sesori starts with an accurate
  list.
- **Onboarding: questions about non-coding work** (marketing, ops, support), so Sesori proposes agents beyond code.
- **Orchestrator evaluation.** Replay a small set of scenarios from real transcripts (for example a scope-creep case)
  against the orchestrator prompt and tools. Add model recommendations to onboarding.

## Current behavior (code)

- **Work items.** `WorkItem` (`bridge/app/lib/src/repositories/models/work_item.dart`) has `name`, `summary`,
  `details`, `subtasks`, `createdAt`, `updatedAt` and a nullable `completion`. Items are stored as JSON records in
  `sesori_tool_session_records`, one group per member session (`WorkListRepository`, group `work`, plus `work_changes`
  for the changes an agent has not heard of yet). So a new nullable field needs no migration: a missing key reads as
  null.
- **`WorkListService`** (`bridge/app/lib/src/services/work_list_service.dart`) owns every edit. Its `_edit` runs one
  transaction and stores a `WorkChange` when Sesori edits an agent's list. `_deliver` then sends one notice per batch
  (`SessionNoticeTiming.derived`, `SesoriNotice.workChanged`). Only agents are told: Sesori is never told about changes
  to its own list. `add(owner:, draft:)` adds without telling anyone; duties use it.
- **Work tools.** `WorkTool` / `WorkToolGroup` (`bridge/app/lib/src/routing/sesori_mcp/groups/work/`) cover list, get,
  add, update, complete and delete, plus four subtask tools. The arguments live in
  `routing/sesori_mcp/models/work_tool_arguments.dart`. `list_work` prints each item's full summary (up to 2,000
  characters), so one agent's list came back as 13 KB and was cut off at a check-in. Tool names are also listed in
  `bridge/sesori_plugin_interface/lib/src/host/sesori_mcp_access.dart`.
- **Messages.** `message_agent` (`groups/messages/message_tool.dart`, `MessageToolGroup`, `SesoriMessageService`) takes
  `agent_id` and `text` only. Handing work over takes two calls (`add_work_item` with `agent_id`, then
  `message_agent`), and Sesori sometimes makes only the second.
- **Inbox.** `InboxService` (`bridge/app/lib/src/services/inbox_service.dart`) settles items in five places:
  - pages: `submitPage` (answered), `rejectPage` (rejected), `withdrawPage` (Sesori withdrew);
  - To-dos: `settleTodo` (`TodoOutcomeDone` / `TodoOutcomeCantDo`), `withdrawTodo`.

  Answers reach only Sesori, through `deliverAnswers` → `InboxAnswerNoticeBuilder.answered`, which uses
  `PageAnswerTextBuilder` for the full answer text. Pages and To-dos already carry `forAgentId`.
- **PR monitor.** `PullRequestWatchService` (`bridge/sesori_tool_pr_monitor/lib/src/services/`) sees a watched PR end
  in `_recordReport`:
  - merged: the watch stays listed with the merged baseline;
  - closed: `_endWatch`.

  It exposes only a `watchesChanged` stream of session ids.
- **Check-ins.** `CheckInService` (`bridge/app/lib/src/services/check_in_service.dart`) owns proactive-turn policy:
  - quiet hours;
  - a daily cap shared by the whole computer (default 24);
  - a per-agent cadence (default 120 min) through `allowProactive`, which agents' wake-ups already go through.

  `CheckInTimerListener` runs a pass every 30 s. The check-in notice is fixed guidance: "look over your work list,
  your agents and their lists…", which makes Sesori pull every list.
- **Quota.** `SessionContinuationRepository` records a usage-limit interruption per session as a
  `SessionContinuationOutcome`: `resetKnown(resetAt)`, `resetUnknown`, `paused(recheckAt)`, and others.
  `SessionContinuationService` already resumes sessions after a reset where auto-continuation is enabled.
- **Restarts.** `SessionInterruptionRepository.hasRunningTurn` says whether a turn is in flight. A turn a bridge stop cut
  off becomes the session's interruption (`InterruptedTurnService`). Nothing re-engages an agent whose turn died, so
  sub-agents dying on a restart surfaced only through a manual notice.
- **Client Work tab.** `_WorkTab` and `_OpenItemCard` in
  `client/module_app_ui/lib/src/features/sesori/sesori_agent_view.dart` show the sections Open, Recurring, Pull
  requests, Merged and Done. `AgentDetailCubit` (`client/module_core/lib/src/cubits/agent_detail/agent_detail_cubit.dart`
  ~l.145) splits `work` on `item.completion`. The wire model is `SesoriWorkItem` in
  `shared/sesori_shared/lib/src/models/sesori/sesori_work_list.dart`.
- **Privacy copy in the app.**
  - The onboarding "Why is this needed?" sheet
    (`client/app/lib/features/sesori/onboarding/why_bridge_info_sheet.dart`) has an FAQ. Its
    `projectsOnboardingWhyFaqReadAnswer` already discloses notification previews ("our push service and Apple or
    Google") and ends "Your AI tool's provider sees what your agents send it."
  - First run (`client/module_app_ui/lib/src/features/sesori/sesori_first_run_view.dart`, "Meet Sesori … Pick the AI it
    thinks with") says nothing about data.
  - Settings (`client/module_app_ui/lib/src/features/settings/settings_view.dart`, Legal section ~l.249) has only
    Terms and Privacy policy rows.
  - No in-app copy says "nothing leaves your computer". The strings live in
    `client/module_app_ui/lib/src/l10n/app_en.arb`, which is the only locale.

## Decisions

- **One work-item model; no new table.** `WorkItem.completion` is replaced by a sealed `WorkItemState` with
  `open`, `blocked(WorkBlock)` and `completed(WorkCompletion)` variants, stored in the same JSON records under `state`.
  A completed item with a block can't be represented. Sesori's waits are blocked items on its own list. Only
  unpublished 2.0 builds have stored work items, so there is no legacy-format reader (root AGENTS.md: no fallbacks for
  unpublished builds); internal dogfood lists start empty after this step. The **wire** gets the matching sealed
  `SesoriWorkItemState` in step 5.
- **One owner for "actionable".** `WorkItem.isActionable` means open with no block. The mapper, the loop, the digest
  and `list_work` all use it, instead of each deciding again.
- **Unblock shape.** `WorkBlock { reason, blockedAt, until: WorkUnblock }`. `WorkUnblock` is sealed:
  - `sesoriDecides()`: the minimum. A block given no links gets it, and it appears in Sesori's check-in.
  - `links(List<WorkLink>)`: non-empty; the item unblocks when **all** links have resolved.

  `WorkLink` is sealed, by `kind`. Each variant keeps the title it had when the block was set, for display, and a
  nullable `resolution` (`WorkLinkOutcome`, `resolvedAt`, optional `detail` text):
  - `pullRequest(repo, number)`: resolves on `approved` / `merged` / `closed` (user, 2026-12-11: an approval counts
    as an unblock, so "when #607 is approved" is a valid wait);
  - `workItem(agentId, itemId, itemName)`: any member's item, resolves on `completed` / `deleted`;
  - `todo(todoId, title)`: resolves on `done` / `cantDo`; a withdrawal resolves nothing (rule 3 below);
  - `questionPage(pageId, title)`: resolves on `answered` / `rejected`; a withdrawal resolves nothing;
  - `time(at)`: resolves on `reached`.

  `WorkLinkOutcome` is one closed enum for all of them, with no magic strings. `WorkLinkTarget` is a sealed union
  (`pullRequest`, `workItem`, `todo`, `questionPage`) with no titles: it is what an event names, and what
  `resolveLinks` / `waitersOf` match against. Time links are resolved by the timer pass, not by a target.
- **A rejection keeps the block.** When a link resolves as `rejected` or `cantDo`, the block stays. `WorkBlock`
  derives `waitsOnSesori`, which is true for `sesoriDecides` or for any link resolved as `rejected` or `cantDo`. The
  links are kept as they are; only the display and the digest show it as "Sesori decides".
- **The wake names the outcome, and the agent decides.** A resolution is a `WorkChange` for the item's owner, Sesori
  included. It is stored when the block clears, and also when a link is rejected, even though the block stays. The
  notice lists every link's outcome ("PR sesori-ai/x#2015 merged", "To-do “Set up the service account”: can't do:
  <note>"), so "#2015's parent merged" and "the To-do was rejected" lead to different next steps.
- **The answers travel separately from the unblock.** Answers to a page or To-do tagged for one agent go to that agent
  as a message in its Sesori conversation, through `SesoriMessageService` (rules 1 and 7 below). The unblock line only
  names the outcome. The message carries the answers in full, from `PageAnswerTextBuilder`, or the To-do outcome and
  note, together with the filed time. Because the bridge sends it, waking never races Sesori's relay. And since
  the relay reports whether it queued the message, Sesori's "Already sent to <agent>" line appears only when it did.
  A page stays in its profile when its agent moves, so the relay first checks that the tagged agent is still an
  active member of that profile; if it moved or retired, the answer stays with that profile's orchestrator only.
- **How a page or To-do gets linked.** Sesori passes the page or To-do id when it hands work over
  (`file_question_page` and `file_todo` already return ids), or sets the link on the agent's item itself with
  `block_work_item(agent_id: …)`. This is simpler than auto-linking from `for_agent`, which would have to guess which
  item waits.
- **Direct answers to agents: rules.** Rules 1–3 and 7 are code. Rules 4–6 and 8 are prompt text: the wake guidance
  and the playbook.
  1. **Direct wake only for one agent's page, resolved by the user.**
     - The direct message goes out when a page or To-do tagged `forAgentId` is resolved by the user: a page answered
       or rejected, a To-do done or can't-do.
     - An agent's item may link a page or To-do only when it is tagged for that agent. `block_work_item` refuses
       anything else.
     - Everything else stays relayed by Sesori.
     - Sesori's own items may link any page or To-do of the profile. Its unblock line names the outcome only, because
       its inbox notice already carries the answers.
  2. **Mixed pages never wake anyone directly.** `for_agent` is page-level and there is no per-question routing. A page
     with questions for several agents, or for Sesori too, has no `forAgentId`, so rule 1 refuses the link. Sesori
     splits the answers and relays them.
  3. **Withdrawals and refine requests resolve nothing.**
     - A page or To-do Sesori withdraws is not a user answer: the link stays unresolved and nothing wakes.
     - The `dismiss_question_page` / `withdraw_todo` result names the agent items that wait on it. Sesori then
       messages each agent with what replaced it, and re-blocks or relinks the item.
     - A To-do sent back to refine goes to Sesori only, and unblocks nothing.
  4. **Rejected or can't do.**
     - The link resolves as `rejected` / `cantDo`, but the item stays blocked (`waitsOnSesori`).
     - The agent is woken with "rejected" and the note, and acts on none of the questions. If the note clearly says
       to go ahead another way, it may `unblock_work_item` itself.
     - **Partial answers:** the agent acts only on what was answered. A required question left unanswered means it
       re-blocks the item on Sesori.
  5. **Scope.** The agent acts only on its own questions. Notes and "anything else" answers that reach beyond it
     ("also tell VESPR") belong to Sesori. If a later Sesori message conflicts with the agent's reading, Sesori wins.
  6. **Stale answers.** The wake names when the page or To-do was filed. The agent re-checks the current state before
     acting, and tells Sesori (`message_sesori`) instead of acting if the answer no longer fits.
  7. **Paused or busy agents.** This comes for free from the message outbox. A paused agent is not woken: it hears on
     resume. A mid-turn agent gets the message in its running turn, like `message_agent`.
  8. **No double handling.** Sesori's inbox notice gets one line per page or To-do whose answer was relayed to its
     tagged agent: "Already sent to <agent>". An agent that moved or retired gets no relay and no line. Sesori never re-relays those answers. It only adds context, updates the decision profile,
     and handles cross-agent effects and any To-dos the answer creates.
- **Dependency direction** (no cycles):
  - `WorkListService` reads `QuestionPageRepository` and `TodoRepository` directly, for link validation, and from
    step 4 also `PullRequestWatchService`. It never reads `InboxService`.
  - `InboxService` depends on `WorkListService` (for `resolveLinks` and `waitersOf`) and on `SesoriMessageService` (for
    direct answers).
  - `AgentWorkLoopService` depends on `CheckInService`, never the other way round. The digest is derived from stored
    data, so `CheckInService` needs nothing from the loop.
  - In `orchestrator.dart`, `WorkListRepository` and `WorkListService` move before `CheckInService`, `CheckInTimerListener`
    and `SesoriMessageService`.
- **A PR link needs a live watch.** `block_work_item` refuses a PR that no session of the profile watches ("watch it with
  watch_pr first"). It also refuses one whose watch already saw it approved at the current head, merged or closed,
  and returns that outcome, as it does for a settled page (approval is emitted only once per head, so a wait
  registered after it would otherwise hang). It does not start a watch itself, because watch reports would wake a blocked agent on every CI
  change.
- **Model limits are derived, not stored.** The loop skips an agent while its session's continuation outcome is
  `resetKnown` (until `resetAt`), `paused` (until `recheckAt`) or `resetUnknown`. That is the time-condition block,
  read from the record that already exists. An agent can still block an item explicitly on `time` ("after date X").
- **The loop shares only quiet hours and the daily cap** (user, 2026-12-11). Each auto-wake goes through a new
  `CheckInService.allowAutoWake()`, which checks quiet hours and the computer-wide daily cap and counts the wake
  against the cap. There is no per-agent wait: the 10-minute idle grace and the no-progress stop are the only brakes.
- **No acknowledgement ritual, no pending/in-progress split, no cycle detection.** A stuck cycle shows up as a stale
  blocked item in the check-in.

## Steps

PR titles follow `<emoji> [orchestrator-reliability] <description> [step <x>/11]`. Each step is one PR. Bridge steps
update their `docs/regression/` documents in the same PR (`sesori-mcp.md`, `sesori-agents-and-calendar.md`,
`sesori-questions-and-todos.md`).

### 1. 🌱 Raise the plan

This plan and tracker.

### 2. 🌿 Privacy wording in the app

Client only. The step has no dependencies, so it can land first and ship with 2.0.

- **Source of truth:** `/Users/alexandrudochioiu/sesori-ai/.sisyphus/launch-2.0/PLAN.md`, section "2.0 privacy wording
  rule (owner, 2026-12-10)". It must also match the privacy policy's processor list (sesori_auth_server #133,
  `assets/legal/privacy.md` §1 and §8) and locked piece A in the same file. Use these exact sentences, unchanged:
  > Sesori doesn't collect or store your session histories. The AI providers you choose process what your agents send
  > them.
- Never say "nothing leaves your computer", or any variant implying that no readable data leaves the devices. Point to
  the privacy policy for the processor list instead of restating it.
- **First run** (`sesori_first_run_view.dart`), where the user picks Sesori's AI: a new key `sesoriFirstRunPrivacy`
  with the two sentences, in the footer area under the harness list.
- **Onboarding FAQ** (`why_bridge_info_sheet.dart`):
  - Add an item: `projectsOnboardingWhyFaqHistoryQuestion` "Does Sesori keep my session histories?" and
    `projectsOnboardingWhyFaqHistoryAnswer`, which is the two sentences plus "Our privacy policy lists who processes
    what."
  - In `projectsOnboardingWhyFaqReadAnswer`, replace the last sentence with the locked provider sentence, so the app
    has one wording.
- **Settings** (`settings_view.dart`, Legal section): a short note `settingsPrivacyNote` with the two sentences above
  the Privacy policy row, which already opens the policy.
- **Tests:** widget tests that the first-run view, the FAQ and settings show the exact sentences. Add the wording and
  the forbidden phrase to `docs/regression/account-and-onboarding.md` and `sesori-home-and-first-run.md`.
- **Visuals:** before and after screenshots on a headless iOS simulator, with fixture data.

### 3. 🚧 Blocked items with typed links (bridge)

Bridge only, not on the wire: the mapper sends a blocked item as open until step 5. PR links come in step 4.

- **Model** (`work_item.dart`): `WorkItem.state: WorkItemState` replacing `completion`; and `WorkBlock`, `WorkUnblock`, `WorkLink`,
  `WorkLinkResolution` and `WorkLinkOutcome` as in Decisions. Freezed sealed classes with `unionKey: "kind"`.
- **Tools** (`work_tool.dart`, `work_tool_arguments.dart`, `WorkToolGroup`; add the names to
  `sesori_mcp_access.dart`):
  - `block_work_item { agent_id?, item_id, reason, waiting_on?: [ {kind: work_item, agent_id, item_id} | {kind: todo,
    todo_id} | {kind: question_page, page_id} | {kind: time, at} ] }`.
    - Leaving out `waiting_on` means Sesori decides.
    - Arguments are parsed with the existing `SesoriToolArgumentParser` `kindFields` (as duties do), with typed sealed
      argument models.
    - Re-blocking replaces the block.
  - `unblock_work_item { agent_id?, item_id, note? }`: the owner or Sesori lifts a block by hand. This is how Sesori
    clears "Sesori decides", and how anyone ends a wait early.
- **`WorkListService`:**
  - `blockItem` validates, then stores in one `_edit`, so validation and the store share one transaction. Validation:
    - the item is open or already blocked (re-blocking replaces the block, e.g. to relink a withdrawn page to its
      replacement); a completed item is refused;
    - the reason is at most 500 characters;
    - a linked work item exists in the profile and is still open or blocked: an already completed one is refused
      with "already completed", so a wait registered just after the item finished never hangs;
    - a linked To-do or page belongs to the profile and is still open: an already settled one is refused with its
      outcome, so the caller proceeds instead;
    - on an agent's item, a linked To-do or page is tagged `forAgentId` for that agent (rule 1);
    - a time is in the future.
  - `unblockItem`.
  - `completeItem` moves the item to `completed`, which drops the block.
  - New constructor dependencies: `QuestionPageRepository` and `TodoRepository`.
  - Resolution runs through one method, `resolveLinks({required WorkLinkTarget target,
    required WorkLinkOutcome outcome, required String? detail})`:
    1. scans every blocked item (`WorkListRepository.blockedItems`), across profiles, so a wait survives its owner's
       move, for unresolved links that match;
    2. marks them resolved;
    3. stores a `WorkChange` for the owner when the block clears ("unblocked “X”: <each outcome>") or when the outcome
       is `rejected` / `cantDo` ("“X” stays blocked: <outcome>; Sesori decides");
    4. delivers.

    It runs in its own `_work.transaction` with `addChange` and `_deliver`, not through `_edit`, which tells only
    agents that Sesori edited; `completeItem` and `deleteItem` run it inside their own transaction. It is idempotent, so a repeated event changes nothing.
  - `waitersOf({required String profileId, required WorkLinkTarget target})` returns the profile members' items with an unresolved link
    to the target. The withdraw results (rule 3) use it.
  - Callers of `resolveLinks`:
    - `completeItem` and `deleteItem`, in their own transaction, for `workItem` links;
  - A merge (`WorkListService.carryOver`) copies items under new ids and, in the same transaction, points every
    `workItem` link on a carried item at its copy.
    - `InboxService` after `submitPage`, `rejectPage` and `settleTodo`; never after `withdrawPage`, `withdrawTodo` or
      `askTodo` (rule 3);
    - a new `resolveDueTimes()` for `time` links, called from the `CheckInTimerListener` pass.
- **Direct answers** (rules 1 and 7):
  - After those three settle points, a page or To-do with a `forAgentId` also goes to that agent through a new
    `SesoriMessageService.relayAnswer({required String profileId, required String agentId, required String text})`.
    It first checks that the agent is still an active member of `profileId` (`SesoriAgentRepository.membersOfProfile`);
    if not, it queues nothing and returns false. Otherwise it stores a `toAgent` message, so the outbox handles pause,
    steering and redelivery, and returns true.
  - The text is built by `InboxAnswerNoticeBuilder`: for a page, the `PageAnswerTextBuilder` answers; for a To-do, its
    title, details, outcome and note, so the agent knows what was asked without asking Sesori; for both, the filed time and the rules 4–6 guidance.
- **Delivery to every owner.**
  - `_notice` branches on `owner.role`. The orchestrator gets "Your work list changed: …"; agents keep today's wording.
  - The guidance says an unblocked item names how each wait ended, and that the owner decides the next step.
  - Paused agents still hear on resume, as today.
- **Inbox notice.** `InboxAnswerNoticeBuilder.answered` adds "Already sent to <agent>" for each page or To-do whose
  relay returned true (rule 8); a moved or retired agent gets no line, so Sesori handles the answer itself. The `dismiss_question_page` and `withdraw_todo` results, from `InboxToolGroup`, name the items
  `waitersOf` returns (rule 3).
- **`orchestrator.dart`:** move `WorkListRepository` and `WorkListService` before `CheckInService`,
  `CheckInTimerListener` and `SesoriMessageService`. `CheckInTimerListener` gains `WorkListService` for
  `resolveDueTimes`. Each call in the pass is guarded on its own, as in `ScheduledTaskTimerListener`, so one failure
  doesn't skip the rest.
- **Models in this step:** the `pullRequest` link variant, its target and the `approved` / `merged` / `closed`
  outcomes ship here.
  `block_work_item` refuses `pull_request` until step 4.
- **Wake guidance for page and To-do outcomes** (rules 4–6): act only on your own questions; with "rejected", act on
  none and stay blocked on Sesori unless the note clearly says otherwise; act only on what was answered; re-check the
  current state, since the page was filed at <time>, and tell Sesori instead of acting if the answer no longer fits;
  Sesori's later messages win.
- **Text.**
  - The work group's `instructions` and `add_work_item`'s description: use `block_work_item` instead of words like
    "ON HOLD" in titles.
  - The `get_work_item` text shows the block.
- **Tests** in `bridge/app/test/bridge/services/work_list_service_test.dart` and the work tool group:
  - block and unblock validation;
  - each link kind resolving;
  - an agent's item refused for a page not tagged for it;
  - a withdrawal and a refine request resolve nothing;
  - a rejection keeps the item blocked (`waitsOnSesori`) and still tells the owner;
  - all-of resolution;
  - completing clears the block;
  - blocking on a work item that already completed is refused, including a wait registered right after the item
    finished;
  - re-blocking a blocked item whose page was withdrawn replaces the link without the item turning actionable;
  - the unblock notice reaches an agent and Sesori;
  - an idempotent repeat.

  Inbox tests:
  - settle points call `resolveLinks`, and withdrawals don't;
  - a page tagged for an agent relays the full answers to it, and an untagged page doesn't;
  - a To-do tagged for an agent relays its title and details with the outcome;
  - the Sesori notice gets the "Already sent" line;
  - answering a page after its agent moved to another profile relays nothing and omits the "Already sent" line;
  - the withdraw result names the waiting items.
- **Size:** about 1,200 lines with generated code. If it grows past the cap, split into 3.a (model, tools, `workItem`
  and `time` links) and 3.b (inbox links and answers).

### 4. 🌿 PR links

- **The event.** `PullRequestWatchService` gets `Stream<PullRequestSettled> settled`, a broadcast of
  `PullRequestSettled(sessionId, target, outcome)` with outcome `approved`, `merged` or `closed`. It is emitted in
  `_recordReport`, which runs per watching session: when the PR is reported merged or closed, and the first time a
  report shows the head approved (the review decision the monitor already reads). It is exported from
  `sesori_tool_pr_monitor.dart`.
- **The listener.** A new `WorkLinkPullRequestListener` in `bridge/app/lib/src/listeners/` finds the profile through
  `SesoriAgentRepository.agentForSession(sessionId)` and calls `WorkListService.resolveLinks`. Repeats from several
  watching sessions are harmless. It is wired in `orchestrator.dart`.
- **The watch query.** A new query, `PullRequestWatchService.watchStateIn({required Set<String> sessionIds, required
  PullRequestTarget target})`, returns none, open, approved, merged or closed from the stored watches. `WorkListService` depends on
  `PullRequestWatchService` for it.
- `block_work_item` accepts `{kind: pull_request, repo, number}`. It refuses the link when the profile has no watch on
  the PR, and returns the outcome when `watchStateIn` says approved, merged or closed.
- **Tests:**
  - the stream emits on approved (once per head), merged and closed;
  - a listener event resolves the link;
  - refusal without a watch, and the outcome returned for an ended watch and for a live watch whose head is already
    approved.

### 5. ⚙️ Blocked items in the app

- **Wire** (`sesori_work_list.dart`):
  - `SesoriWorkItem.completion` is replaced by `state: SesoriWorkItemState`. It is sealed with variants `open`,
    `blocked(reason, blockedAt, until)` and `completed(completedAt, note)`.
  - `until` is sealed `SesoriWorkUnblock`: `sesoriDecides` or `links(List<SesoriWorkLink>)`. Each link carries its
    title and resolution.
  - This is a pivot-only wire field: no compatibility default. `WorkItemMapper.toWire` maps the bridge model.
- **Client:**
  - `AgentDetailState` gets `blockedItems` beside `openItems` and `doneItems`, split by `state` in `AgentDetailCubit`.
  - `_WorkTab` gets a "Blocked (n)" section after Open.
  - A `_BlockedItemCard` shows the name, the reason, and one "Waiting on" line per link: PR #n, “item” (agent),
    To-do “…”, question “…”, until <time>, or "Sesori decides". Resolved links show checked.
  - Text is selectable as in `_OpenItemCard`. Section changes keep `RegroupHold`'s no-jump behavior.
- **Tests:** cubit split, plus widget tests for the blocked card and each link label. Before and after screenshots on
  a headless iOS simulator.

### 6. ⚙️ Delegation lands on the list, and Sesori's waits

- `message_agent` gets an optional `work_item { name, summary?, details?, subtasks? }` (`MessageAgentArguments` in
  `sesori_mcp_tool_arguments.dart`).
- `SesoriMessageService.messageAgent` takes `required WorkItemDraft? workItem`.
  - When the draft is given, it first validates the final message text, closing line included, against
    `maxTextLength` and the notice markers. Then it adds the item through `WorkListService.add(owner: agent, draft:)`
    (validated, no separate change notice). Last, it stores the message with a closing line "Added to your work list:
    “<name>” (id: …)". The item lands before the message, so the work can't be lost, and an invalid text stores
    nothing.
  - `MessageToolGroup` maps a `WorkListRefusal` with the same texts as `WorkToolGroup._refusal`, moved into a shared
    function.
  - The tool result names the item id, so Sesori can block its own wait on it.
  - If the message store fails after the add, a retry can duplicate the item. That is rare; it is accepted and not
    guarded.
- **Descriptions and playbook** (`message_tool.dart`, `sesori_playbook.dart`):
  - Hand work over with `message_agent`'s `work_item`. Use `add_work_item` with `agent_id` only for silent list edits.
  - When you promise the user something or expect an agent's result, add an item to your own list and block it on
    what you wait for: the agent's item, a PR, a page, a To-do or a time. It opens again and you are told when that
    resolves.
  - When a page or To-do asks the user something for one agent, tag it `for_agent` and link it on that agent's item;
    the answers reach the agent directly. Keep pages for one agent; a page mixing agents, or including you, is yours
    to split and relay.
  - When you withdraw a page or To-do an agent waits on, message the agent with what replaced it and re-block the
    item.
  - Never re-relay answers marked "Already sent to <agent>". Add only context the agent couldn't know, update the
    decision profile, and handle effects on other agents and any To-dos the answer creates.
- **Tests:**
  - the message with `work_item` adds the item, and the message names it;
  - an invalid draft, or a text too long once the closing line is added, stores neither the item nor the message;
  - a message without `work_item` is unchanged;
  - the playbook text test.

### 7. 🚧 Auto-wake loop

- **The service.** A new `AgentWorkLoopService` (`bridge/app/lib/src/services/agent_work_loop_service.dart`), run from
  the `CheckInTimerListener` pass after `resolveDueTimes`, and guarded on its own.
  - **Collaborators:** `SesoriProfileRepository`, `SesoriAgentRepository`, `WorkListRepository`,
    `SessionInterruptionRepository`, `SessionContinuationRepository`, `CheckInService`, `SessionNoticeService` and
    `Clock`. None of them depends back on the loop.

  For each agent of each non-archived profile:
  1. Skip it when it is paused, `SessionInterruptionRepository.hasRunningTurn`, or its continuation outcome is a
     model-limit wait (see Decisions). `hasRunningTurn` is also true for a row an earlier bridge run left behind,
     until `InterruptedTurnService` converts it once the plugin is ready. After that, the agent counts as idle.
  2. Collect its actionable items (`isActionable`). With none, forget the agent's loop state.
  3. Wait until it has been idle with open items for 10 minutes across passes (`_idleSince`, in memory).
  4. Count progress. The fingerprint is the item count plus the newest `updatedAt` of the agent's list. After 2 wakes
     in a row with an unchanged fingerprint, stop waking it:
     - mark it "no progress" in memory;
     - tell Sesori once with a notice, `SesoriNotice.agentStalled(agentId, agentName, items)`, naming the agent and
       items;
     - any list change resets this.
  5. Ask `CheckInService.allowAutoWake()`: quiet hours and the shared daily cap only, no per-agent wait.
  6. Deliver an `afterTurn` notice with a new `SesoriNotice.continueWork(agentId, agentName, items)`. Its guidance:
     "These items on your work list are open and not blocked: … Continue with them. Block one that can't move
     (`block_work_item`, saying what it waits on), and complete one that is done."
- **Restarts.** A bridge restart already sends Sesori and active agents a restart notice (#3181). The loop also
  re-engages an agent that stays idle with open work afterwards.
- **Shared and client.** This step touches both. `continueWork` and `agentStalled` are added to `SesoriNotice` in
  `shared/sesori_shared` as pivot-only variants. The client renders each as a chat notice line (new l10n keys), the
  same way as the existing `workChanged` line.
- **In-memory state only** (`_idleSince`, `_wakes`, `_noProgressTold`). A restart resets it, which can cost at most two
  extra wakes. That is accepted.
- **Tests** with a fake clock:
  - skips paused, running and model-limited agents;
  - the idle grace;
  - quiet hours and the daily cap through `allowAutoWake`, with no per-agent wait;
  - the no-progress stop and reset;
  - Sesori is told once;
  - blocked items never wake;
  - after a restart, once a leftover turn is converted, the agent is woken.

### 8. ⚙️ Small check-in digest and a compact `list_work`

- `CheckInService._notice` is built per profile and reads `WorkListRepository`. It replaces "look over every list"
  with a digest of what the loop can't resolve, capped at 15 lines plus "and N more":
  - agents with actionable items (`isActionable`) and no list change for 6 hours. These are the no-progress agents, or agents the
    cap or quiet hours held back. The rule is derived from stored data, so no new state is shared with the loop;
  - blocked items whose links haven't moved for 24 hours;
  - every block that waits on Sesori (`waitsOnSesori`: "Sesori decides", or a rejected page or To-do);
  - Sesori's own waits in the same two groups.

  With an empty digest, the check-in says all lists are moving, and Sesori opens lists only for what the digest names.
- `list_work` prints one line per item: name, id, state, subtask progress, and for a blocked item its reason and
  waits. It drops the summary, which `get_work_item` still shows. That fixes the 13 KB lists.
- **Tests:** digest groups and cap, an empty digest, and the `list_work` line format.

### 9. 🌿 Preferences skill

- **Seed (no PR).** Distil `~/.agents/skills/review-page/decision-profile.md` into one shared Sesori skill,
  `sesori-preferences`, within the 8 KB cap: lasting rules only (what the user cares about, what to decide without
  asking, per project), no dated history. Save it with `save_skill` and share it to every profile's Sesori with
  `share_skill`.
- **Playbook (PR).** `sesori_playbook.dart`: read `sesori-preferences` before filing a question page; after each
  answer, update it with any lasting rule the answer shows, keeping it under the cap. The playbook text test covers it.

### 10. 🌱 Regression docs

Reconcile the regression documents touched by steps 2–9 with what shipped.

### 11. 🌱 Verify and retire

Run the matrix below, record the result, and move the plan to `.plan/completed/orchestrator-reliability/`.

## Verification

- **Per step:** analyze the owning packages, run the touched tests, and run `tool/dart_format.sh --check` on touched
  files.
- **Live, final step.** Use a local bridge in an isolated `HOME` under `env -i` (see the `sesori-local-testing` skill),
  with a dev account:
  1. block an agent's item on a question page, answer the page in the app, and confirm the agent wakes with the
     answers and Sesori gets the "Sent to" line;
  2. block an item on another agent's item and complete that item;
  3. block an item on a time a few minutes ahead;
  4. block an item on a watched scratch PR and merge it (use the scratch repo for GitHub writes);
  5. delegate with `message_agent` `work_item`;
  6. an idle agent with open work is woken after the idle grace, and after two wakes with no change Sesori is told
     "no progress";
  7. a check-in shows the digest.
- **Screens:** a headless iOS simulator only (`xcrun simctl boot`, without Simulator.app), with fixture data: the Work
  tab's blocked section and the privacy copy on first run, the FAQ and settings.

## Complexity budget

- **Persistent:** the sealed `state` field replaces `completion` inside the existing work-item JSON records. No table,
  no migration, no legacy reader (only unpublished builds stored items).
- **In memory:**
  - the loop's `_idleSince`, `_wakes` (fingerprint and count) and `_noProgressTold`, each keyed by agent;
  - one broadcast `StreamController` in `PullRequestWatchService`.
- **Deliberately not added:**
  - a waits table;
  - script checks (later phase);
  - cycle detection;
  - acknowledgements;
  - a pending/in-progress split;
  - persisted loop counters;
  - a lookup of who should get a `for_agent` page;
  - a separate digest registry shared with the loop.

## Evidence and accepted risk

- **Observed failures:**
  - stale "ON HOLD" titles;
  - delegation messages without list items;
  - Sesori forgetting its promises after compaction;
  - a 13 KB `list_work` cut off;
  - agents idle with open work;
  - agents dead after a restart, surfaced by hand.
- **Accepted:**
  - a rare duplicate item when a message store fails after its item was added;
  - up to two extra wakes after a restart;
  - a PR merged while nobody watches it never resolves its link. It shows up as stale in the check-in.

### Live verification (step 11, 2026-12-11)

Run on origin/main `e7c79d20ef` with a source bridge on slot 2 (debug port 9972, account 2), under `env -i` with
the isolated HOME of `l3-sandbox.sh` (all checks PASS). Sesori and three agents (Alpha, Beta, Gamma) ran on Claude
Code through the local 9router `test-oai`, with every Claude alias pinned to it. Check-in cadence was set to 15
minutes with no quiet hours. The app ran on the headless iOS simulator `sesori-dev-2`.

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | Block an agent's item on a question page, answer in the app | PASS | Sesori filed "Alpha colour check" `for_agent` Alpha and blocked Alpha's "Page wait" on it. Answering Teal in the app relayed the full answer to Alpha with the rules 4–6 guidance and the filed time, then "unblocked “Page wait”: question page “Alpha colour check”: answered". Sesori's `pagesAnswered` notice tagged the page "for “Alpha” …, already sent to it". |
| 2 | Block on another agent's item, then complete it | PASS | Alpha's "Beta wait" was blocked on Beta's "Delegated probe". Beta's `complete_work_item` unblocked it at once: "work item “Delegated probe” (…): completed". |
| 3 | Block on a time a few minutes ahead | PASS | "Time wait" until 14:37:00Z was unblocked at 14:37:20Z by the 30 s timer pass: "the time 2026-12-11T14:37:00.000Z: reached". |
| 4 | Block on a watched scratch PR and merge it | PASS | Rerun on 2026-12-11 with the PR monitor L3 rerun (see below). Sesori called `watch_pr` on scratch PR #21, added "PR G wait" and blocked it with a `pull_request` link: "waiting on PR …#21: waiting". A hand squash merge at 19:49:52Z gave Sesori "PR monitor: …#21 — merged" and "Unblocked: “PR G wait” … — PR …#21: merged" at 19:50:44Z, the next poll. Blocking on a PR the profile does not watch was refused: "waiting_on names a PR no session of your profile watches, …; watch it with watch_pr first." |
| 5 | Delegate with `message_agent` `work_item` | PASS | One call added "Delegated probe" to Beta's list and returned its id. Beta's message ended "Added to your work list: “Delegated probe” (id: …)". |
| 6 | Idle agent woken, then "no progress" after two wakes | PASS | Gamma, whose role was to answer only "noted", was woken at 14:40:50 and 14:51:20 ("Sesori woke Gamma to continue its open work"). At 15:01:50 Sesori got `agentStalled`: "Sesori woke Gamma … 2 times … and its list did not change". Sesori then messaged Gamma. |
| 7 | A check-in shows the digest | PASS | The 14:44 check-in listed only "your “Sesori decision probe” …: Needs my call on the probe (Sesori decides)", and Sesori unblocked it. The 14:59 check-in had an empty digest ("All work lists are moving …"). |

Screens (headless `sesori-dev-2`, QA fixture data, from a temporary uncommitted integration test): the Work tab's
"Blocked · 1" card with its reason and "Waiting on Question “Alpha colour check”", the page answered in the app, the
first-run privacy note, the settings note above the Legal card, and the "Does Sesori keep my session histories?" FAQ
answer. All show the locked wording. Images are on the `pr-media` branch under `orchestrator-reliability-step11/`.

Test-environment note: agent sessions that only received notices stored the 9router's reported model
(`gpt-5.6-luna`) as their default, so one notice turn (Alpha, after check 2) failed with an unknown-model error. The
notice itself had been delivered. Prompting each session once with the pinned `sonnet` alias kept the defaults stable
for the rest of the run. This comes from the proxy, not from this plan's code.

Check 4 rerun (2026-12-11): origin/main `83b84c4d9d`, a source bridge on slot 3 (debug port 9973, account 3) under
`env -i` with the isolated HOME of `l3-sandbox.sh` (all checks PASS). Its `gh` shim read only the fine-grained
scratch-repo token, whose one repository is the private scratch repo. Sesori ran on Claude Code through the local
9router `test-oai`.

## Cleanup assessment

- Wire `SesoriWorkCompletion` and `SesoriWorkItem.completion` are replaced by `SesoriWorkItemState` in step 5. The
  client's `completion` checks go in the same PR.
- The check-in's "look over every list" guidance is replaced in step 8.
- `list_work`'s summary lines are removed in step 8.
- The "work for existing agents: add it to their work lists or message them" playbook line is reworded in step 6.
- No 1.x leftovers are expected. Any found go to `.plan/active/sesori-1x-removal/CLEANUP.md` in the step's PR.

## Plan review

An architecture plan review (sub-agent, `architecture-plan-review`) returned "approve with fixes", with 14 findings.
All of them were applied directly, without another review, as the skill allows:

- the dependency direction and the `orchestrator.dart` reorder;
- a defined `WorkLinkTarget`;
- rejections keep the block and still tell the owner (`waitsOnSesori`);
- `waitersOf` for withdrawals;
- `resolveLinks` in its own transaction;
- PR events carry the session, and an already-ended PR is refused;
- step 6 validates the message before adding the item;
- the `agentStalled` notice variant;
- the leftover-turn note;
- the loop's collaborators;
- each timer call guarded on its own;
- the PR model variant ships in step 3;
- one `isActionable` owner.

One design change followed from review finding 4. Direct answers now travel as a relayed message to the tagged agent,
instead of riding on the unblock notice, so Sesori's "Already sent" line follows the relay's own result.

## Questions for the user

All answered; see `TRACKER.md` → Answered questions.
