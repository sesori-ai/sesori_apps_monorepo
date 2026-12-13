# report-issue tracker

The open choices were answered on 2026-12-13 (all recommended options); see [PLAN.md](PLAN.md#decisions).

| Step | Repo | Title | Status |
|---|---|---|---|
| 1 | monorepo | 🌱 [report-issue] Raise the plan [step 1/8] | merged (#3282) |
| 2 | auth server | ⚙️ [report-issue] POST /issue-reports with private-repo mirror [step 2/8] | approved, held until the GitHub App keys are set (sesori_auth_server#136) |
| 3 | monorepo | ⚙️ [report-issue] Shared issue-report redactor and wire model [step 3/8] | merged (#3283) |
| 4 | monorepo | 🚧 [report-issue] report_issue MCP tool files a redacted report To-do [step 4/8] | merged (#3289) |
| 5 | monorepo | ⚙️ [report-issue] Report an issue editor and Settings entry [step 5/8] | merged (#3293, #3294) |
| 6 | monorepo | 🌿 [report-issue] Review and send on report To-dos [step 6/8] | merged (#3298) |
| 7 | monorepo | 🌱 [report-issue] Regression docs for issue reports [step 7/8] | merged (#3300) |
| 8 | monorepo | 🌱 [report-issue] Record the L3 run and retire the plan [step 8/8] | not started |

Companion tasks (no PR, before step 2 deploys): owner creates `sesori-ai/issue-reports` (private) and a dedicated
GitHub App with `issues: write` on it only, key into the auth server SOPS env; Sesori Eng updates
`check_issues.py` and the issue duty prompt.

Gate: until sesori_auth_server#136 is deployed, `issueReportsEnabled` in
`shared/sesori_shared/lib/src/issue_report/issue_reports_enabled.dart` is false, hiding Settings › Report an issue
and the `report_issue` tool. Once #136 deploys, set it to true (regenerate the bridge `tools_list.json` golden with
`SESORI_UPDATE_GOLDENS=1`), then run step 8.

Steps 3 and 4 can run in parallel with step 2. Step 5 needs 2 and 3; step 6 needs 4 and 5.

Deviations:

- Step 2: the mirror sweep runs at start and every 10 minutes, not only at start (PLAN E9).
- Step 3: one sealed `SesoriInboxTodoKind` on the wire model instead of two nullable fields (PLAN Data shapes).
- Step 4: bridge schema 48 → 49 (the `issue_report` column); the bridge `Todo` gets a sealed `TodoKind`; the 7-day
  duplicate rule counts reports the user rejected (discarded), not ones Sesori withdrew.
- Step 5: split into stacked 5.a (API, repository, service, cubit) and 5.b (editor, confirmation, Settings entry)
  for size. Desktop settings has no routes, so its editor opens as an in-window page over the General tab; mobile
  gets `/settings/report-issue`. The OS line comes from the OAuth device descriptor; an agent draft's `os` joins
  the app's and the computer's OS. Submission ids are `isr_` plus 32 random hex. No analytics events (they need an
  auth-server schema change); the route counts as the Settings screen.
