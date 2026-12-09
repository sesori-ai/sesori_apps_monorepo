# Sesori 2.0: first testing feedback

Follow-up to `.plan/active/sesori-pivot/`, which another session still owns. This plan never edits that plan's
`TRACKER.md` or `CLEANUP.md`, and never touches step 23's files (`client/module_desktop_core`, `client/desktop`).
1.x leftovers found here are listed under "Leftovers" below. They move to the pivot's `CLEANUP.md` through this
plan's own PRs only after step 23 merges.

## Goal

These are the user's first impressions from testing 2.0:

1. Sesori should be more proactive. For each project it should work out what success means and keep proposing the
   agents, duties and work that get there.
2. On first run, Sesori should read the computer's past agent sessions, build a light index of what the user does,
   then ask questions and make suggestions right away.
3. The agent page's Talk tab was unclear, and the user could not find the Sesori↔agent conversation. The user has
   answered; step 5 holds the scope.
4. The Skills tab shows too much: show the first lines of instructions and skill bodies, with "Show all".
5. Sesori should be able to modify or dismiss question pages it has already sent.
6. Question pages read like "a big blob of text, a single big paragraph with very little formatting".
7. 2.0 dropped the `/pull-requests` screen with no replacement. Show watched PRs again, without surfacing them to
   people who don't use Sesori for programming.
8. The user can't reject a whole page from the inbox. Session pages in 1.x have this as "Dismiss page", but inbox pages
   don't.
9. The inbox's answered items are too prominent, and settled pages and To-dos stop at the newest 50
   (`InboxService.settledLimit`), with no way to reach older ones.
10. (Item F) A To-do offers only "Mark done" or "Can't do". The user needs to ask a question so Sesori can refine it.
    For example, a To-do to set up a store service account was filed, and the user had no way to ask how.
11. (Item H) A duty has one free-text label, which ends up repeating the task ("VESPR deps"). Labels need two
    dimensions: the **projects** a duty targets (one or more, e.g. an SEO duty for both Sesori and VESPR) and one
    generic, reusable **category** (Development, Maintenance, Monitoring, Support, SEO, Marketing, Growth…).

## Current behavior

- `get_brief`
  (`bridge/app/lib/src/routing/sesori_mcp/groups/agents/agent_tool_group.dart`, `_brief`) is one role line, then
  "You have no instructions yet." or the editable instructions, then the skill index. A fresh orchestrator gets
  nothing that pushes it toward planning.
- The opening notice of a new profile's orchestrator is `SesoriSetupService._brief`, sent by
  `_startFirstOrchestrator` with `SesoriNotice.harnessSet`. It says only "list your tools and read their guides".
  First setup and `addProfile` both use it. Recovery (`sesori_setup_service.dart` ~l.151) reuses `_brief` with a
  different detail.
- The check-in guidance (`CheckInService`, ~l.158) has Sesori review its work list, its agents, and the pages and
  To-dos waiting on the user. It has no notion of a goal.
- Skills tab (`client/module_app_ui/lib/src/features/sesori/sesori_agent_view.dart`, `_SkillsTab`): the instructions
  render in full in a card. A skill row opens a bottom sheet with the whole `skill.text`.

## Steps

### 1. 🌱 Raise the plan

This plan and tracker.

### 2. 🌿 Collapse instructions and skill bodies (item 4)

Client only.

- In `_SkillsTab`, the instructions card shows the first 3 lines (clip plus fade) with "Show all", which expands in
  place to the full text and offers "Show less".
- The skill sheet shows a long `skill.text` the same way.
- Text that fits shows whole, with no button.
- One small widget in `features/sesori/`, shared by both. Measure the text in layout, as `handoff_card.dart` does,
  so short text gets no button.
- New l10n keys: `sesoriShowAll`, `sesoriShowLess`. Step 23 also edits the `.arb` files, so whichever merges second
  resolves an ordinary conflict.
- Tests: widget tests for collapsed, expanded, and short text with no button.

### 3. ⚙️ Sesori's playbook and check-in goals (item 1)

Bridge only, prompt text.

- `get_brief` for the **orchestrator** adds a fixed "How you work" playbook after the role line. It is separate from
  the editable instructions and is not shown to agents. It says:
  - For each project the user works on, write down what success means as a skill (`save_skill`, named
    `success-<project>`): the outcome, how to tell it's reached, and what stands in the way. Revise it as you learn.
  - Keep proposing the agents, duties and work that close the gap. Think beyond the literal request: what else does
    this project need to succeed?
  - New agents and duties are proposed on a question page (`file_question_page`) and created only after the user
    approves them. Work for existing agents needs no approval.
  - Ask instead of guessing on what only the user knows: priorities, constraints, deadlines.
- `CheckInService` guidance adds: compare where each project stands with its success skill, name the biggest gap,
  and propose (on a page) the agent, duty or work that closes it. A profile with no success definition yet gets a
  proposed one.
- The playbook is a `const` in the agents tool group (or a small `sesori_playbook.dart` beside it if step 4 shares
  it).
- Tests: the `get_brief` text for the orchestrator includes the playbook and an agent's does not. The check-in
  guidance test is updated.

### 4. ⚙️ First run reads past sessions (item 2, phase 1)

Bridge only, prompt text.

- `_startFirstOrchestrator`'s guidance becomes `_brief` plus a first-run section. Recovery keeps the bare `_brief`.
  By the user's decision, nothing is read without a yes. Steps for Sesori:
  1. Ask first, on a question page with one single-choice question. The choices are "Learn from my past sessions"
     and "Start fresh". The page says what gets read and that it stays on the computer. For the first profile,
     "Learn from my past sessions" is suggested. For a second or later profile, "Start fresh" is suggested, and the
     guidance carries which case applies. Sesori reads nothing until the answer is the scan option. With "Start
     fresh", it goes straight to the playbook: it asks what the user is working on and drafts success definitions.
  2. On "Learn from my past sessions", say in one chat line that it is reading past sessions, then, with subagents,
     read the local session histories of the last ~35 days, about the first user message of each
     session:
     - Claude Code: `~/.claude/projects/*/*.jsonl`
     - Codex: `~/.codex/sessions/**`
     - OpenCode's store
     - Pi's store
     - Sesori's own sessions (the session tools)
     - any other supported harness whose store the implementer confirms

     The implementer confirms each path against the harness plugins in `bridge/`, and lists only paths that exist
     on a normal install.
  3. Save a light index as a skill (`work-index`): projects with folders, recurring work, open threads.
  4. Following the playbook, draft a success definition per main project and file one question page. The page
     suggests a team of agents, their duties, and the success definitions, and asks what's unclear.
- Everything stays on the computer: nothing is uploaded to Sesori's servers. The harness's model provider does see
  what Sesori reads, as in any session. The first-run text says so.
- `addProfile` gets the same question, with "Start fresh" suggested. A scan there is limited to what the new
  profile's name suggests, and the guidance passes the profile name in. `_startFirstOrchestrator` takes whether this
  is the first profile.
- Tests: first setup's guidance has the question with the scan suggested, `addProfile`'s has "Start fresh"
  suggested, and recovery's has neither.

### 5. 🌿 Rename Talk to Messages and open it from Sesori's chat (item 3)

The user's answer:

- The agent page's Talk tab becomes **Messages**, with the line "What Sesori and <agent> said to each other" at its
  top.
- In Sesori's chat on the phone, a folded "Sesori talked with X · N messages ›" line with one agent opens that
  agent's page on its Messages tab. A fold with several agents still opens in place and ends with a link to each
  agent's Messages tab. An ordinary session's chat keeps the in-place fold.
- No full-session view.
- Messages is already the page's first tab, so the route needs no tab parameter. Desktop wires the same links when
  step 10 works in D1's panel, after pivot step 23.

### 6. Question pages that read well (item 6)

The page body (intro, section body, question body) renders Markdown through `QuestionPageMarkdown`. The option
description (`question_page_question.dart` ~l.326, into the Prego option widget) and the section heading are plain
`Text`, so a writer's `**bold**` shows as raw asterisks.

- The clear fixes:
  - render Markdown in option descriptions;
  - fix whatever else the investigation turns up;
  - add tool-description guidance in `file_question_page` and `add_to_question_page`: an intro of at most 2 short
    sentences, one idea per option description, bullets over paragraphs.
- A visual-hierarchy change (intro, section heading, question, options with their descriptions subordinate) goes
  through Sesori's question page when it involves a real choice.
- Before and after on a headless iOS simulator, reproducing `question-page-3cf46c91294a427369d12e2ac442829a` on a
  dev bridge.
- The scope is finalised from the investigation, and the step may split into 6.a (fixes and guidance) and 6.b
  (hierarchy).

### 7. 🚧 Update and dismiss sent question pages: bridge (item 5)

- New tool `update_question_page`:
  - replaces an unanswered page's content, even after the user opened it;
  - keeps draft answers to questions whose ids survive;
  - marks the page updated (a timestamp the inbox shows);
  - an answered page is refused.
- New tool `dismiss_question_page`:
  - withdraws an unanswered page with a short reason;
  - the page settles as `withdrawn` and appears in Answered/history with that reason.
  - This adds the settled statuses `withdrawn` and `rejected` (item 8), which step 11 of the pivot left out because nothing dismissed pages.
- Both appear in the tool descriptions and in the playbook: when a page goes stale, or the user answered in chat,
  update or dismiss it rather than leaving it.
- Wire: the inbox page summary gains the updated mark and the `withdrawn` and `rejected` statuses with their reason or note. 2.0 is unreleased,
  so there is no compatibility code.
- Schema change for the withdraw reason or reject note and the updated timestamp.
- **Item 8 (bridge side): the user rejects a page.**
  - The inbox submit path accepts a reject with an optional note. No answers are applied.
  - The page settles as `rejected`.
  - Sesori gets a `rejected` notice carrying the note. The notice text and the page tool descriptions say: act on
    none of the page's questions, follow up in chat if there is a note, otherwise treat it as "not now".
  - It reuses the 1.x session-page dismiss behavior (`PendingPageCubit.dismiss`) and its route shape where they fit.
  - Status names keep the two actions apart: Sesori's withdrawal is `withdrawn`, the user's reject is `rejected`.
    Item 5's "dismissed" status is named `withdrawn`.
- The step may split into 7.a (update and withdraw) and 7.b (reject) to keep PRs reviewable.

### 8. ⚙️ Update and dismiss sent question pages: app

- Questions tab: an "Updated" mark on a page Sesori changed.
- Answered: a withdrawn page shows "Withdrawn · <reason>".
- An open page that gets updated or withdrawn reloads or closes with a note on the next lookup. It is not live,
  matching how step 21 handles a page settled elsewhere.
- **Item 8 (screen side):**
  - `InboxQuestionPageSource` turns on `canDismiss`, which step 21 left off.
  - The menu action is labelled **Reject page** and has an optional note field. Session pages get the same label
    and note, so both read alike.
  - The confirm-on-discard behavior is kept.
  - Answered and history show "Rejected" with the note.
- May split into 8.a and 8.b alongside step 7.

### 8.c ⚙️ Inbox paging: bridge (item 9)

- `/inbox` (or a sibling route) takes an optional cursor over the settled items (`settledAt` plus id) and a page
  size.
- The first page is 20 settled pages and 20 settled To-dos, with "older" cursors in the response.
- A request without paging parameters keeps today's newest-50 answer, so a client that doesn't page is unaffected.
- The response carries the total settled count for the "Answered · N" header.
- No schema change beyond an index on `settledAt`, if one is missing.

### 8.d ⚙️ Answered collapsed and paged: app (item 9)

Stacks after pivot step 23, which is changing `sesori_inbox_views.dart`.

- The Answered section is collapsed by default as "Answered · N ›". Its open/closed state persists per profile.
- Expanded rows are quieter than waiting ones: muted, no priority color, and an outcome tag that says who closed it.
  Pages: **Answered**, **Rejected** (the user, with the note), **Withdrawn by Sesori · <reason>**. To-dos: **Done**,
  **Can't do · <note>** (the user; this also covers the user cancelling it), **Withdrawn by Sesori · <reason>**.
  Settled items stay in history; nothing is deleted.
- "Show older" loads the next page. Settled To-dos work the same way.
- Waiting items are unchanged.
- Phone first. The desktop panel reuses these views after step 23; a desktop-only gap goes to step 10.

### 8.e ⚙️ Ask, update and withdraw To-dos: bridge (item 10, F)

Stacks after step 7 (#3085), which builds the same lifecycle for pages.

- The inbox gains a third To-do action, **Ask**: a free-text question. It reaches the filer (Sesori) as a
  `todoQuestion` notice carrying the question. The To-do stays open, and its open question is stored and returned on
  the wire.
- New tool `update_todo` (Sesori only): replaces or appends the details in place (for example step-by-step
  instructions), with an optional short reply line. No version history is kept, only the "Updated" mark. It answers
  the open question. A settled To-do is refused.
- The answer notices to Sesori carry the same who-closed-it outcome as 8.d's tags (Done, Can't do with its note),
  so Sesori always knows whether the user finished or cancelled a To-do.
- New tool `withdraw_todo` (Sesori only): mirrors `dismiss_question_page`. A waiting To-do settles as `withdrawn`
  with a short reason, for To-dos that went stale or were replaced.
- Tool descriptions and the playbook: write To-dos as step-by-step instructions with links by default; answer an Ask
  with `update_todo`; withdraw a stale To-do instead of filing a second one.
- `file_todo` (and `update_todo`) gain an optional one-line `summary` for the compact list row; without it the app
  uses the first line of the details. The tool description says: a short summary, the steps in details.
- Schema: the summary, question, reply line, updated timestamp and withdraw reason. Wire fields carry no compatibility
  defaults (2.0 is unreleased).

### 8.f ⚙️ Ask, update and withdraw To-dos: app (item 10, F)

- To-do list rows are compact: the title, a one-line summary (ellipsized) and the tags (for <agent>, priority,
  Asked/Updated). No details and no action buttons in the list.
- Tapping a row opens a To-do detail view (a sheet on the phone, the side panel on desktop) with the full markdown
  details, links tappable, and the actions **Done**, **Can't do** (note) and **Ask** (question, text field).
- Settled To-dos use the same compact row in history and open read-only with their outcome.
- While a question is open, the To-do shows "Asked · <question>". Once Sesori answers, the reply shows under the
  question and the To-do is marked updated.
- Answered/history shows "Withdrawn by Sesori · <reason>" for a withdrawn To-do (shared with 8.d's outcome tags).

### 9. ⚙️ PRs on the phone (item 7)

The user said "Both".

- Reuse the 1.x `pull_request_watches` data (`SessionViewService.pullRequestWatches`, each row keyed by
  `sessionId`). Route it through the 2.0 repositories, scoped to a profile: only watches from the sessions of that
  profile's orchestrator and agents, each tagged with its agent.
- Add `?profile=` to the existing route, or a new route if that one is too 1.x-shaped. Decided at implementation.
- The 1.x screen is not revived.
- A **PRs** entry next to Inbox and Calendar lists them grouped by status: needs you, in review, ready, merged.
- The entry is hidden until the profile has at least one watched PR, current or past. In the user's words, it "should
  not show up to users that may not even use Sesori for programming".
- Each agent's **Work** tab shows that agent's PRs next to its work items, only when it has any.
- A row opens the PR on GitHub. Whether to keep the 1.x detail's actions (auto-merge, stop watching) is decided at
  implementation from what the 1.x detail offers.

### 10. 🌿 PRs on desktop (item 7)

Depends on pivot step 23 merging. The same PRs entry and Work-tab section go in desktop D1's right panel.

### 10.b ⚙️ Duty projects and category: bridge (item 11, H)

After step 7 and the open PRs. Sesori's calls, delegated to it.

- The duty `label` becomes `category`, in the same migration as the projects column (rename, keeping values; Sesori
  already relabelled every duty to a category).
- New `projects`: one or more of the profile's known projects, meaning the project folders of its agents' sessions.
  It is stored as a list on the duty. When `create_duty` gets none, it defaults to the owner agent's project, or to
  no projects for an orchestrator-owned duty. `update_duty` keeps the stored projects unless it is given a new list.
  The same applies to `category`.
- `create_duty` and `update_duty` take `category` (short free text) and `projects` (from the known list; an unknown
  one is refused with the list). Their descriptions, `list_duties` and the orchestrator playbook explain both
  dimensions. The category is a generic, reusable kind of work, never the task's name. `list_duties` shows the
  categories already in use so they get reused.
- Wire: the duty model carries `category` and `projects` with no compatibility defaults (2.0 is unreleased).

### 10.c ⚙️ Duty projects and category: app (item 11, H)

- Calendar and duty rows show the category chip plus one chip per project.
- The Calendar filters by category and by project.

### 11. 🌱 Regression docs

- Update `docs/regression/sesori-mcp.md` with the first-run reading, the page update and dismiss tools, and the
  question-page writing guidance.
- Add the Skills tab's collapse, the Messages tab and the chat folds that open it, the page rendering, the Updated
  and Withdrawn marks and the PRs screens to whichever 2.0 phone-screen regression doc exists by then. If none
  exists (the pivot's step 32 creates them), record them in this plan's notes for step 32.

### 12. 🌱 Verify and retire

Run the matrix below, record the results, and move the plan to `.plan/completed/`.

## Verification

- **Highest level:** live end to end on a local bridge (sesori-local-testing skill), with a fresh dev profile on the
  Claude Code harness:
  - `get_brief` returns the playbook.
  - First setup files the scan-or-fresh page, and nothing is read before it is answered.
  - Choosing "Learn from my past sessions" leads to the reading line, a `work-index` skill, and a page with a
    suggested team and success definitions. No agent or duty is created before that page is answered.
  - A second profile suggests "Start fresh".
  - A forced check-in names a gap against a success skill.
- **Skills tab:** a headless iOS simulator only (assigned device), with long instructions, a long skill body and
  short text.
- **Messages tab:** on the iOS simulator, Sesori's chat:
  - a one-agent fold opens that agent's page on Messages, under its subtitle;
  - a several-agent fold opens in place with one link per agent;
  - an ordinary session's fold still opens in place.
- **Question pages:** on the iOS simulator, the reproduced page, before and after.
- **Update and dismiss, live:** Sesori updates an opened page, then dismisses another one. The app shows Updated and
  Withdrawn.
- **PRs:**
  - A profile with no watches shows no PRs entry.
  - After an agent watches a PR, the entry and that agent's Work-tab section appear.
  - Desktop D1's right panel shows the same (step 10's own check on macOS, platform-specific).
- No other platform cells.

## Complexity budget

- Steps 2–4: no new state, no wire change, no schema change. Steps 3–4 are prompt text, and step 2 adds one
  widget's local expanded flag.
- Step 7: the withdrawn and rejected statuses, a reason or note and an updated timestamp on the page row (persisted). These are the minimum
  for the user's ask.
- Step 9: no new storage. It filters existing watches by the profile's sessions.
- Deliberately not added:
  - a bridge-side cross-harness session indexer (later phase);
  - a typed "success definition" model (a skill is enough);
  - a playbook the user can edit (the user keeps editing instructions).

## Risks and decisions

- **Evidence:** user feedback from first testing (observed).
- Prompt-only behavior depends on the model following it. Step 12's live run is the check, and the wording is tuned
  there.
- First-run reading costs tokens and time on a big history. It is bounded to ~35 days and first messages, through
  subagents.
- **Approval rule:** agent-made task changes (agents and duties) need the user's approval. The playbook enforces
  this in prompt only, which is accepted for phase 1.

## Later phases

- A bridge-side indexer across harnesses, so the first run doesn't depend on Sesori finding each store. It could
  feed a periodic refresh of `work-index`.
- `sessionHistoryStore` for the OMP, Hermes, Copilot, Cursor, DeepSeek, Antigravity and ACP plugins. Phase 1
  (step 4) ships it only for Claude, Codex, Grok, OpenCode and Pi, so the first-run scan skips the others until this
  later-phase follow-up adds it.
- Possibly let the app show success definitions per project, if the user wants them visible outside skills.

## Cleanup

None found: these are additions, and step 2 replaces the card's full render in place. Leftovers to hand to the
pivot's `CLEANUP.md` after step 23: none so far.
