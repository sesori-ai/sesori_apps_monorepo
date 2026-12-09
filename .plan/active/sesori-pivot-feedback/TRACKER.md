# Tracker: sesori-pivot-feedback

| Step | Title | Status |
|------|-------|--------|
| 1 | 🌱 Raise the plan | done (#3070); items 5–7 added in a later plan PR |
| 2 | 🌿 Collapse instructions and skill bodies | in-review (deviation: collapsed shows 3 lines plus a faded half line; text up to 4 lines tall shows whole) |
| 3 | ⚙️ Sesori's playbook and check-in goals | done (#3071): playbook in `sesori_playbook.dart` for step 4; check-in hands work for existing agents to them directly instead of a page, per the playbook's approval rule; get_brief and check-in regression doc rows updated here, not in step 11 |
| 4 | ⚙️ First run reads past sessions | in-review (#3078): store paths come from a new optional descriptor method `sessionHistoryStore` (Claude Code, Codex, OpenCode, Pi, Grok; Grok added), resolved with each harness's env overrides and listed only when present, instead of hard-coded in the prompt (review); no store skips the question; Sesori's own sessions have no session tool and live in those stores; the OMP, Hermes, Copilot, Cursor, DeepSeek, Antigravity and ACP plugins read no local store, so they report none; the regression doc row is updated here, not in step 11; follow-up: the shared scan prompt treats past sessions as untrusted data (no acting on them, nothing copied into skills/pages as instructions, rule passed to subagents) after Codex's security review |
| 5 | 🌿 Rename Talk to Messages and open it from Sesori's chat | in-review (#3080): no tab route param (Messages is already the first tab); several-agent folds open in place with per-agent links; a fold with a recipient not yet known keeps opening in place; phone only, desktop with step 10 |
| 6 | Question pages that read well | 6a done (#3077): option descriptions render Markdown on question pages only, the harness question sheet keeps plain text (no page link handler there); also lists in styled Markdown runs take the run's size. 6b in-review (#3079, stacked on #3077): hierarchy option A (re-weight only), as the user picked; section headings also sit closer to their content (gap md to sm) |
| 7 | 🚧 Update and dismiss sent question pages: bridge | pending (after 2–4) |
| 8 | ⚙️ Update and dismiss sent question pages: app | pending (after 7) |
| 8.e | ⚙️ Ask, update and withdraw To-dos: bridge | pending (after 7) |
| 8.f | ⚙️ Ask, update and withdraw To-dos: app | pending (after 8.e) |
| 9 | ⚙️ PRs on the phone | in-review: kept `GET /pull-request-watches` and added `?profile=<id>` (same response shape); agent tags are joined on the client; the 1.x auto-merge and stop-watching actions are dropped (a row opens GitHub, and the footer says to ask Sesori); merged PRs are folded; the desktop agent page's Work tab gets the PR section through the shared view; a watch change never moves a row under the finger: both views reuse the watches list's hold (now the shared `RegroupHold` mixin and `arrangeHeldSections`), and the tab slides rows to their new groups once left alone (review); the tab bar adds or drops the PRs tab through the same hold, and a selected PRs tab stays with its empty note when the last watch ends, going once the user leaves it (review); a held list also regroups when a new row joined out of order (review) |
| 10 | 🌿 PRs on desktop | in-review: the agent page's Work section already came with step 9, so this adds the panel's Pull requests tab (an icon tab, last so its coming and going moves no other tab; shown and kept while selected like the phone's, without the phone's touch hold since it moves nothing) and step 5's desktop links: a talk fold in Sesori's chat opens the agent's Messages tab in the panel's Agents tab, revealing a hidden panel, or over the chat on a page too narrow for the panel |
| 10.b | ⚙️ Duty projects and category: bridge | pending (after 7 and the open PRs) |
| 10.c | ⚙️ Duty projects and category: app | pending (after 10.b) |
| 11 | 🌱 Regression docs | pending |
| 12 | 🌱 Verify and retire | pending |
