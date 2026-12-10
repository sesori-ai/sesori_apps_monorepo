# Tracker: orchestrator-reliability

| Step | Title | Depends on | Status |
|------|-------|------------|--------|
| 1 | 🌱 Raise the plan | – | in-review |
| 2 | 🌿 Privacy wording in the app | – | pending |
| 3 | 🚧 Blocked items with typed links (bridge) | 1 | pending |
| 4 | 🌿 PR links | 3 | pending |
| 5 | ⚙️ Blocked items in the app | 3 | pending |
| 6 | ⚙️ Delegation lands on the list, and Sesori's waits | 3 | pending |
| 7 | 🚧 Auto-wake loop | 3 | pending |
| 8 | ⚙️ Small check-in digest and a compact `list_work` | 3, 7 | pending |
| 9 | 🌱 Regression docs | 2–8 | pending |
| 10 | 🌱 Verify and retire | 9 | pending |

Steps 2 and 3 can run in parallel. After step 3, steps 4, 5, 6 and 7 touch mostly different files and can run in
parallel. Steps 6 and 7 both edit `orchestrator.dart` wiring, so whichever merges second resolves an ordinary conflict.

## Open questions

1. Should auto-wakes share the check-in budget (quiet hours, the 120-minute per-agent cadence as backoff, and the
   computer-wide cap of 24 proactive turns a day), or get their own? The plan shares it. A busy day could then use up
   Sesori's own check-ins.
2. A PR link resolves only on merged or closed, so "when #607 is approved" can't be a wait in phase 1. It waits on the
   agent's work item instead. Should step 4 also resolve on approval? The PR monitor already tracks reviews, so this
   is a small addition.
