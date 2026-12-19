# Duties replace wake-ups, phase 1: tracker

| Step | Status | PR | Notes |
| --- | --- | --- | --- |
| 1/7 🌱 Plan | Done | #3461 | Sesori reviewed it (2026-12-19). Open questions 1–5 are settled; 4 changed: agent-owned one-offs honour quiet hours. Question 6 is on a page for the user. |
| 2/7 ⚙️ Agents keep their own duties, one-offs clean up, fires steer | In review | #3462 | Agents create and delete their own duties; a left-out owner means the caller. A fired one-off deletes itself in its fire's transaction, and old fired one-offs (enabled, no next fire) are deleted once per start in `_recoverSesori`. Every duty fire uses `derived` timing; script-failure notices stay after-turn. An agent-owned one-off due in quiet hours stays due, checked before it fires or starts its command, via `CheckInService.isQuietHours()` injected into `DutyService`. No schema change. |
| 3/7 ⚙️ Relative one-off and pre-run command | Not started | | |
| 4/7 🚧 Sesori's wake-ups become duties | Not started | | Merges after step 3. Its app-visible part waits for the user's answer on open question 6. |
| 5/7 🌱 Agent page: one heading for duties | Not started | | Client only; any time after step 2. |
| 6/7 🌱 Regression docs | Not started | | |
| 7/7 🌿 Verify and retire | Not started | | |
