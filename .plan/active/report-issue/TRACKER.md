# report-issue tracker

Waiting on the user's answers to the open choices in [PLAN.md](PLAN.md#open-choices) before step 1 opens.

| Step | Repo | Title | Status |
|---|---|---|---|
| 1 | monorepo | 🌱 [report-issue] Raise the plan [step 1/8] | branch `plan/report-issue` pushed, no PR |
| 2 | auth server | ⚙️ [report-issue] POST /issue-reports with private-repo mirror [step 2/8] | not started |
| 3 | monorepo | ⚙️ [report-issue] Shared issue-report redactor and wire model [step 3/8] | not started |
| 4 | monorepo | 🚧 [report-issue] report_issue MCP tool files a redacted report To-do [step 4/8] | not started |
| 5 | monorepo | ⚙️ [report-issue] Report an issue editor and Settings entry [step 5/8] | not started |
| 6 | monorepo | 🌿 [report-issue] Review and send on report To-dos [step 6/8] | not started |
| 7 | monorepo | 🌱 [report-issue] Regression docs for issue reports [step 7/8] | not started |
| 8 | monorepo | 🌱 [report-issue] Record the L3 run and retire the plan [step 8/8] | not started |

Companion tasks (no PR, before step 2 deploys): owner creates `sesori-ai/issue-reports` (private) and a dedicated
GitHub App with `issues: write` on it only, key into the auth server SOPS env; Sesori Eng updates
`check_issues.py` and the issue duty prompt.

Steps 3 and 4 can run in parallel with step 2. Step 5 needs 2 and 3; step 6 needs 4 and 5.
