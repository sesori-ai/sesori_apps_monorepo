# report-issue tracker

The open choices were answered on 2026-12-13 (all recommended options); see [PLAN.md](PLAN.md#decisions).

| Step | Repo | Title | Status |
|---|---|---|---|
| 1 | monorepo | 🌱 [report-issue] Raise the plan [step 1/8] | merged (#3282) |
| 2 | auth server | ⚙️ [report-issue] POST /issue-reports with private-repo mirror [step 2/8] | deployed (sesori_auth_server#136, prod at 49caf049) |
| 3 | monorepo | ⚙️ [report-issue] Shared issue-report redactor and wire model [step 3/8] | merged (#3283) |
| 4 | monorepo | 🚧 [report-issue] report_issue MCP tool files a redacted report To-do [step 4/8] | merged (#3289) |
| 5 | monorepo | ⚙️ [report-issue] Report an issue editor and Settings entry [step 5/8] | merged (#3293, #3294) |
| 6 | monorepo | 🌿 [report-issue] Review and send on report To-dos [step 6/8] | merged (#3298) |
| 7 | monorepo | 🌱 [report-issue] Regression docs for issue reports [step 7/8] | merged (#3300) |
| 8 | monorepo | 🌱 [report-issue] Turn on issue reports [step 8a/8]; Record the L3 run and retire the plan [step 8b/8] | #3372 (flag on), #3373 (L3 record, retire) |

Companion tasks (no PR, before step 2 deploys): owner creates `sesori-ai/issue-reports` (private) and a dedicated
GitHub App with `issues: write` on it only, key into the auth server SOPS env; Sesori Eng updates
`check_issues.py` and the issue duty prompt.

Gate: #3304 hid Settings › Report an issue and the `report_issue` tool behind `issueReportsEnabled` while prod
had no `POST /issue-reports`; #3372 turned it on once sesori_auth_server#136 deployed.

L3 and L4 run (2026-12-15, #3372's build, headless iOS simulator, dev accounts): every matrix row ran live and
passed; results in [docs/regression/issue-reports.md](../../../docs/regression/issue-reports.md#last-l3-and-l4-run).
- On prod, with a sandboxed bridge and Claude Code on the local test model:
  - Settings send;
  - agent draft Send and Discard, with the agent's notices;
  - bridge limits;
  - resend after a failed settle.
- On a local auth server with a fake GitHub API:
  - two same-title Settings reports;
  - mirror failure then recovery;
  - the 11th send in an hour.
- Prod test issues `sesori-ai/issue-reports#2`–`#4` were closed.
- Deviation: the mirror check used a fake GitHub API instead of the scratch repo, since the issue-reports GitHub App's
  keys stay in prod SOPS.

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
