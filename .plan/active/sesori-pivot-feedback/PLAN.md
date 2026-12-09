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
3. The agent page's Talk tab was unclear, and the user could not find the Sesori↔agent conversation. On hold until
   the user answers the question page Sesori filed.
4. The Skills tab shows too much: show the first lines of instructions and skill bodies, with "Show all".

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

### 5. Talk tab (item 3)

Waiting on the user's answer. It gets scoped here when the answer arrives (it may split or drop).

### 6. 🌱 Regression docs

Update `docs/regression/sesori-mcp.md` with the orchestrator playbook in `get_brief`, the check-in goal check, and
the first-run reading. Add the Skills tab's collapse to whichever 2.0 phone-screen regression doc exists by then. If
none exists (the pivot's step 32 creates them), record the collapse in this plan's notes for step 32.

### 7. 🌱 Verify and retire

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
- No other platform cells: nothing here is platform-specific.

## Complexity budget

- No new persistent or in-memory state, no wire change, no schema change.
- Steps 3–4 are prompt text. Step 2 adds one widget's local expanded flag.
- Deliberately not added:
  - a bridge-side cross-harness session indexer (later phase);
  - a typed "success definition" model (a skill is enough);
  - a playbook the user can edit (the user keeps editing instructions).

## Risks and decisions

- **Evidence:** user feedback from first testing (observed).
- Prompt-only behavior depends on the model following it. Step 7's live run is the check, and the wording is tuned
  there.
- First-run reading costs tokens and time on a big history. It is bounded to ~35 days and first messages, through
  subagents.
- **Approval rule:** agent-made task changes (agents and duties) need the user's approval. The playbook enforces
  this in prompt only, which is accepted for phase 1.

## Later phases

- A bridge-side indexer across harnesses, so the first run doesn't depend on Sesori finding each store. It could
  feed a periodic refresh of `work-index`.
- Possibly let the app show success definitions per project, if the user wants them visible outside skills.

## Cleanup

None found: these are additions, and step 2 replaces the card's full render in place. Leftovers to hand to the
pivot's `CLEANUP.md` after step 23: none so far.
