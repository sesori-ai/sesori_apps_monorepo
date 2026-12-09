# Tracker: sesori-pivot-feedback

| Step | Title | Status |
|------|-------|--------|
| 1 | 🌱 Raise the plan | done (#3070); items 5–7 added in a later plan PR |
| 2 | 🌿 Collapse instructions and skill bodies | in-progress |
| 3 | ⚙️ Sesori's playbook and check-in goals | in-review (#3071): playbook in `sesori_playbook.dart` for step 4; check-in hands work for existing agents to them directly instead of a page, per the playbook's approval rule; get_brief and check-in regression doc rows updated here, not in step 11 |
| 4 | ⚙️ First run reads past sessions | in-review (#3078): store paths come from a new optional descriptor method `sessionHistoryStore` (Claude Code, Codex, OpenCode, Pi, Grok; Grok added), resolved with each harness's env overrides and listed only when present, instead of hard-coded in the prompt (review); no store skips the question; Sesori's own sessions have no session tool and live in those stores; the OMP, Hermes, Copilot, Cursor, DeepSeek, Antigravity and ACP plugins read no local store, so they report none; the regression doc row is updated here, not in step 11 |
| 5 | Talk tab | blocked: waiting on the user's answer |
| 6 | Question pages that read well | investigating |
| 7 | 🚧 Update and dismiss sent question pages: bridge | pending (after 2–4) |
| 8 | ⚙️ Update and dismiss sent question pages: app | pending (after 7) |
| 9 | ⚙️ PRs on the phone | pending |
| 10 | 🌿 PRs on desktop | pending (after pivot step 23) |
| 11 | 🌱 Regression docs | pending |
| 12 | 🌱 Verify and retire | pending |
