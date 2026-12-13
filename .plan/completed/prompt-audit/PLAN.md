# Prompt audit: ship the approved built-in prompt changes

## Goal

Move the approved results of the three-way prompt audit into Sesori's built-in prompt (layer 2), which every user
gets: the orchestrator brief, the agent brief, the MCP server instructions, tool descriptions, notice texts and the
seeded default skills. The source is the audit's cross-reference (kept outside the repo); the user approved §1, §1.1,
§2 (errors and duplications), §5, and from §3/§4 only what it marks Keep or Recommended.

## Decisions (final)

- Ship as one PR: the change is prompt text plus one small seeding addition, well under the 1,500-line cap.
- The `PR format` seed stays exactly as it is (audit D7 overruled by the user).
- A new `sesori-preferences` seed (~1 KB), seeded once per profile like the PR format skill, shared with everyone.
  A profile that already has a skill with that id keeps it untouched; the seed only records that it was handled.
- No wire, persisted-model or protocol change. The PR-format seed marker keeps its file name.
- Runtime data (a user's live instructions and skills) is never touched; only shipped defaults change.

## Changes

| Surface | File | Audit rows |
|---|---|---|
| Orchestrator playbook | `bridge/app/lib/src/routing/sesori_mcp/groups/agents/sesori_playbook.dart` | 3, 4, 5, 9 (§5.3), 18, 26, 27, 28, 29, 32; D1-D3, D5; errors 4-7 |
| Agent brief block (§1.1) | same file + `agent_tool_group.dart` `_brief` | 1, 2, 4, 5, 12, 13, 14, 21; error 2 |
| Blocked state in get_brief's open work | `agent_tool_group.dart` `_openWorkLine` | error 11 |
| MCP instructions | `sesori_mcp_request_dispatcher.dart`, agent and PR-monitor group `instructions` | 19, 20, 31; D6; error 1, 23 |
| Page guide, page schema, file_question_page | `pages/page_tool.dart`, `inbox/inbox_tool.dart` | 3 (tool), 6, 8, 16; errors 9, 13 |
| file_todo | `inbox/inbox_tool.dart` | 22 |
| create_agent, create_agent_from_session, create_duty | `agents/agent_tool.dart`, `duties/duty_tool.dart` | 11, 23; errors 3, 8 |
| complete_work_item | `work/work_tool.dart` | 5 |
| pause_self, create_worktree, remove_worktree | `agents/agent_tool.dart` | §3 Keep; error 12, 23 |
| save_skill, update_instructions, save result | `learning/` | 13; §3 Keep (no repeated name, visible capacity) |
| message_agent, message_sesori | `messages/message_tool.dart` | §3 Keep (handoff contents, cross-owner effects) |
| watch_pr description and result, auto-merge text | `sesori_tool_pr_monitor/.../pull_request_monitor_tool*.dart` | 20; errors 1, 22 |
| PR guide | `pull_request_monitor_guide.dart` | errors 17-20, 22 |
| Answer notices | `inbox_answer_notice_builder.dart`, `page_answer_text_builder.dart` | 7, §5.4; errors 10, 14, 15 (interim) |
| Duty-due, check-in, first-run notices | `duty_service.dart`, `check_in_service.dart`, `sesori_setup_service.dart` | 29, 30; errors 16, 24, 25 |
| Preferences seed | new `services/sesori_preferences_skill.dart`, `learning_service.dart`, `learning_repository.dart` | 10, 15, 24 (§5.2) |

Not changed: the PR format seed (user decision); §3 Drop items; per-project audiences for preference skills (later
product work, §5.6).

## Follow-ups

| Step | Change | Audit rows |
|---|---|---|
| 2/3: links survive unblock | The open state keeps an optional `waitedOn` list (defaults to empty, so v1.16.0 data parses and v1.16.0 ignores it); auto-resolution and `unblock_work_item` both fill it; `get_work_item` shows it with settled page answers. The answer notices always ask to save the decisions needed in the item's details (a To-do's note is not kept, and re-blocking replaces the kept links), and add that get_work_item shows a page's answer, until the item is blocked again, if an item waited on that page. The wire state is unchanged. Merged in #3307. | error 15 |
| 3/3: worktree cleanup | Cleanup and `remove_worktree` keep a worktree while a non-retired agent's session on any profile works in it (new keep reason `otherAgentInside`, on the wire too; older apps read it as unknown). `create_worktree` text now matches the MCP rule (merged, clean, work done). Plan retired. | error 23 |

## Complexity budget

One new persisted marker file per profile (`sesori-preferences-skill-seeded`), mirroring the existing PR-format
marker. No new in-memory state.

## Verification

- `dart analyze` on `bridge/app` and `bridge/sesori_tool_pr_monitor`; `dart format` on touched files.
- Tool golden regenerated with `SESORI_UPDATE_GOLDENS=1`; unit tests for the brief, notices, seeding and the PR monitor
  updated and run.
- Budget check against the audit's §6: orchestrator resident text about +300 tokens, agent brief about +280.

## Budget outcome

Measured against origin/main: orchestrator playbook about +290 characters (about +70 tokens; audit budget about
+100); agent brief block about 1,400 characters (about 350 tokens; the audit's §1.1 text, used verbatim, is longer
than its own 1,000-character estimate); MCP instructions about net -50 characters. Tool descriptions grow about
2,400 characters (about 600 tokens) for the orchestrator, against the audit's +200 estimate, which left out most of
the tool wordings it proposes. Wording was tightened without dropping approved rows; the audit's §6 cut order
(file links, rules-in-skills, the check-in clause in the brief, the agent's preferences bullet, the short report
sentence, the orchestrator's check-before-claiming bullet) remains available if the budget must be met exactly.

## Cleanup

No cleanup found: `_skillNames` stays, because the get_guide description still names the skill variants.
