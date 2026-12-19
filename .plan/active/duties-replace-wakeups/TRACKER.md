# Duties replace wake-ups, phase 1: tracker

| Step | Status | PR | Notes |
| --- | --- | --- | --- |
| 1/7 🌱 Plan | Done | #3461 | Sesori reviewed it (2026-12-19). Open questions 1–5 are settled; 4 changed: agent-owned one-offs honour quiet hours. Question 6 is on a page for the user. |
| 2/7 ⚙️ Agents keep their own duties, one-offs clean up, fires steer | Done | #3462 | Agents create and delete their own duties; a left-out owner means the caller. A fired one-off deletes itself in its fire's transaction, and old fired one-offs (enabled, no next fire) are deleted once per start in `_recoverSesori`. Every duty fire uses `derived` timing; script-failure notices stay after-turn. An agent-owned one-off due in quiet hours stays due, checked before it fires or starts its command, via `CheckInService.isQuietHours()` injected into `DutyService`. No schema change. |
| 3/7 ⚙️ Relative one-off and pre-run command | In review | | `schedule` kind `in` (1–10080 min) for duties only, via `dutyScheduleSchema`/`dutyScheduleKindFields` beside the shared schema; resolved in `DutyService` to the next whole UTC minute, stored as `nextDueAt`, with `TaskSchedule.once` in `time_zone` (default the bridge zone, else UTC) for display. The request types (`DutyCadenceRequest`, `DutyCadenceEditRelative`, `DutyCommandEdit`) sit beside `DutyEdit` in `repositories/models/sesori_duty.dart`, not a new file in `services/`. `command` on create/update for scheduled duties; update clears it with `"none"` (as `secret_id`), not a blank, since strict-schema providers send blanks for left-out fields. Claim before run: the duty is advanced or a one-off deleted before its command runs. |
| 4/7 🚧 Sesori's wake-ups become duties | Not started | | Merges after step 3. Its app-visible part waits for the user's answer on open question 6. |
| 5/7 🌱 Agent page: one heading for duties | Not started | | Client only; any time after step 2. |
| 6/7 🌱 Regression docs | Not started | | |
| 7/7 🌿 Verify and retire | Not started | | |
