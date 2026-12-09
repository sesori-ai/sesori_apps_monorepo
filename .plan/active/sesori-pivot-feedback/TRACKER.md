# Tracker: sesori-pivot-feedback

| Step | Title | Status |
|------|-------|--------|
| 1 | 🌱 Raise the plan | done (#3070); items 5–7 added in a later plan PR |
| 2 | 🌿 Collapse instructions and skill bodies | in-review (deviation: collapsed shows 3 lines plus a faded half line; text up to 4 lines tall shows whole) |
| 3 | ⚙️ Sesori's playbook and check-in goals | done (#3071): playbook in `sesori_playbook.dart` for step 4; check-in hands work for existing agents to them directly instead of a page, per the playbook's approval rule; get_brief and check-in regression doc rows updated here, not in step 11 |
| 4 | ⚙️ First run reads past sessions | in-review (#3078): store paths come from a new optional descriptor method `sessionHistoryStore` (Claude Code, Codex, OpenCode, Pi, Grok; Grok added), resolved with each harness's env overrides and listed only when present, instead of hard-coded in the prompt (review); no store skips the question; Sesori's own sessions have no session tool and live in those stores; the OMP, Hermes, Copilot, Cursor, DeepSeek, Antigravity and ACP plugins read no local store, so they report none; the regression doc row is updated here, not in step 11 |
| 5 | 🌿 Rename Talk to Messages and open it from Sesori's chat | in-review (#3080): no tab route param (Messages is already the first tab); several-agent folds open in place with per-agent links; a fold with a recipient not yet known keeps opening in place; phone only, desktop with step 10 |
| 6 | Question pages that read well | 6a done (#3077): option descriptions render Markdown on question pages only, the harness question sheet keeps plain text (no page link handler there); also lists in styled Markdown runs take the run's size. 6b in-review (#3079, stacked on #3077): hierarchy option A (re-weight only), as the user picked; section headings also sit closer to their content (gap md to sm) |
| 7 | 🚧 Update and dismiss sent question pages: bridge | in-review: one PR, no 7.a/7.b split (~750 authored lines). The user's reject is a sibling route `POST /inbox/page/reject` ({pageId, note}, answered with `PageSubmitResult`), shaped like 1.x `/question/reject`, rather than a variant of the submit body. Rejections go in the existing combined answers notice (`pagesAnswered`; its pageIds now include rejected pages), not a new notice kind. The reason or note lives in `outcome_json`, shaped by `status`, so v39 only adds `updated_at`. A withdrawn page is stamped as told, so Sesori never hears of its own withdrawal. Draft answers are kept by the app (step 8): the bridge keeps no drafts. The app only maps withdrawn and rejected to the existing dismissed lookup so it compiles |
| 8 | ⚙️ Update and dismiss sent question pages: app | pending (after 7) |
| 9 | ⚙️ PRs on the phone | pending |
| 10 | 🌿 PRs on desktop | pending (after pivot step 23) |
| 11 | 🌱 Regression docs | pending |
| 12 | 🌱 Verify and retire | pending |
