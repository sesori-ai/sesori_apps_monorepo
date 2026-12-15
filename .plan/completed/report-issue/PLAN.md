# Report an Issue: user- and agent-drafted reports, sent only on the user's approval

## Status

- **Plan slug:** `report-issue`
- **Created:** 2026-12-13, from origin/main `e4cd78879a`.
- **State:** active. The user answered the open choices on 2026-12-13 (recorded under
  [Decisions](#decisions)); every recommended option was chosen, so the phase-1 steps stand as written.
- **Series:** eight PRs, titles in [TRACKER](TRACKER.md). Step 2 lands in `sesori-ai/sesori_auth_server`
  (branch `master`); every other step lands here.

## Goal

The user's words: "we should support and add some report feedback / report issues tools for users/ai to be able
to report issues that they are encountering. It should always ask for user approval before sending though".

- **Agents report.** Sesori and its agents call a new `report_issue` tool on the `sesori_bridge` MCP when they hit
  a Sesori problem. The bridge removes sensitive data and files the draft in the user's To-dos.
- **Users report.** Settings → Support gets **Report an issue**, on the phone and the desktop app.
- **Nothing leaves without approval.** Both ways end in the same editor: the user sees every field that will be
  sent, can edit it, ticks each attachment separately, and then sends or discards. Only the app sends, and only from
  the user's tap on a confirmation showing the final payload. The bridge never sends a report.
- **Reports reach the team privately** and land in Sesori Eng's existing daily issue triage.

## Decisions

User decisions (2026-12-13), on the [Open Choices](#open-choices) below:

- **C1 — Destination:** option 1. The auth server `POST /issue-reports` stores reports in MongoDB and mirrors them to
  the private repo `sesori-ai/issue-reports` (E9). Chosen by the user.
- **C6 — Public issues:** option 1, as amended below. Sesori Eng follows up confirmed bugs with public issues in
  its own words. Chosen by the user.
- **Amendment (2026-12-13), user rule:** any new public communication needs the user's explicit approval. Sesori Eng
  therefore **drafts** each public issue for a confirmed bug (no user text, paths or versions copied verbatim) and
  sends the draft to Sesori for the user's approval; it opens the issue only with the exact approved text, and
  links it from the private issue. Replies on existing GitHub issues as sesori-bot need no approval.
- **Go:** the user approved implementing phase 1.
- **C2 — Attachments:** option 1. Versions ticked by default, the agent's error excerpt unticked, logs and
  screenshots in phase 2. Decided by Sesori on the recommendation.
- **C3 — Approval surface:** option 1, a report To-do whose detail opens the shared editor (E5). Decided by Sesori on
  the recommendation.
- **C4 — Callers:** option 1, `report_issue` only for Sesori and its agents (E6). Decided by Sesori on the
  recommendation.
- **C5 — Contact:** option 1, an unticked "You may email me about this report" box. Decided by Sesori on the
  recommendation.

Engineering decisions made in this plan (no user input needed):

- **E1 — Only the app sends.** The bridge drafts; the app sends with its existing authenticated auth-server client
  (`AuthenticatedHttpApiClient`, as `client/module_core/lib/src/api/feedback_api.dart` does). Approval is then a
  property of the code path, not a state the bridge has to track: there is no bridge-side sender, no approval flag,
  no retry queue.
- **E2 — One editor for both entries.** The Settings entry and the agent draft open the same report editor. An agent
  draft only pre-fills it.
- **E3 — Redaction runs twice, with the same shared code.** A pure-Dart `IssueReportRedactor` in `sesori_shared`
  runs in the bridge when an agent files a draft (the bridge knows the home directory, user name, host name,
  project paths and names, and git remotes), and in the app on the final text when the user taps Send (the user
  may have pasted something). The confirmation sheet shows the result of that second pass, so what the user
  approves is byte-for-byte what is sent.
- **E4 — Redaction targets.** Known values are replaced with stable placeholders: home directory → `~`, OS user
  name → `<user>`, host name → `<host>`, sign-in provider user name → `<user>`, each project root →
  `<project-N>/`, each project name and each git remote owner/repo → `<project-N>` / `<repo-N>`. The bridge
  covers every project it knows (`ProjectRepository.getProjects()`, not only the caller's profile: profiles hold no
  projects), with remotes from `ProjectRepository.getRemoteIdentity`. Patterns: email addresses → `<email>`; GitHub tokens (`gh[opusr]_…`,
  `github_pat_…`), `sk-…`/`sk-ant-…` keys, Slack `xox…`, AWS `AKIA…`, JWTs (`eyJ…​.…​.…`), `Bearer …`,
  `Authorization:` headers, PEM private-key blocks, URL credentials (`https://user:pass@`), and long
  secret-looking values after `key|token|secret|password=` → `<secret>`; any remaining `/Users/<x>`,
  `/home/<x>`, `C:\Users\<x>` → `~`. It folds in the two ad-hoc redactors already in the bridge
  (`bridge/app/lib/src/updater/api/update_log_api.dart` `_redact`,
  `bridge/app/lib/src/services/project_glossary_term_calculator.dart` `_redactCredentialAssignments`) as pattern
  sources; replacing those call sites is not in scope.
- **E5 — Report To-do, not a new surface.** An agent draft is a To-do with a typed `issueReport` payload, the same
  way an MCP sign-in To-do carries `mcpSignIn` (`shared/sesori_shared/lib/src/models/sesori/sesori_inbox.dart`
  `SesoriInboxTodo.mcpSignIn`, added in #3230/#3231). Its detail shows **Review and send** (opens the editor) and
  **Discard** (the existing Reject). It hides **Done** and **Refine**: the user edits the draft directly, and a
  To-do is marked done only by a successful send. The draft's title and description live in the To-do's existing
  `title` and `details`; the new column holds only the excerpt and versions, so nothing is stored twice.
  `update_todo` is refused on report To-dos, so no edit skips redaction.
- **E6 — Callers.** `report_issue` is open to Sesori's orchestrator and its agents, resolved with
  `agentForSession` (either role). The draft lands in the caller's profile. `forAgentId` is the caller's id when
  the caller is an agent, and null for the orchestrator, which hears the outcome through `deliverAnswers` like its
  own To-dos. Outside sessions get the existing `notSesori` refusal, with a text telling the agent to point the
  user at Settings → Report an issue. (Open choice C4.)
- **E6b — Report-specific notices.** The filed and settled notices say "sent to the Sesori team" or "discarded"
  instead of the generic To-do texts in `bridge/app/lib/src/services/inbox_answer_notice_builder.dart`
  (`todoFiled`, `todoRelay`, whose guidance about blocking on Sesori does not fit). No `_tellFiled` for reports:
  the tool result already tells the caller.
- **E7 — Abuse limits, without new state.** All bridge limits are queries over existing `sesori_todos` rows:
  - at most 3 waiting report To-dos per profile;
  - at most 5 report To-dos filed per profile in 24 hours;
  - a draft whose normalized title (lowercase, collapsed whitespace) matches a waiting report To-do, or one the
    user discarded in the last 7 days, is refused with that To-do's id.
  - Server side: `POST /issue-reports` is rate limited to 10 per hour per account (the `/feedback` pattern).
  - Server-side resends are deduplicated by a stable submission key, never by title: each request carries a
    `submissionId`, the report To-do's id for an agent draft and a UUID created when the Settings editor opens (kept
    for that editor's retries). A unique index on `{ userId, submissionId }` makes a resend (for example after a
    To-do settle failed, even with an edited title) answer `duplicate: true` without a new document or issue. Two
    different reports with the same title are both stored and mirrored.
- **E8 — Server shape follows `/feedback`.** New route, zod model, service, repository and collection, mirroring
  `sesori_auth_server` `src/routes/feedback.ts`, `src/models/feedback.ts`, `src/services/feedback-service.ts`,
  `src/repositories/feedback-repo.ts`. The report body is never logged.
- **E9 — Mirror to a private GitHub repo for triage.** After the insert, the auth server opens an issue in a new
  private repo `sesori-ai/issue-reports` through a dedicated GitHub App with only `issues: write` on that repo. Not
  the Sesori Bot app: that one approves PRs on public repos and must not live in a public-facing server. The issue
  body carries the report id, title, description, included attachments, source and platform; never the user id or
  email. The token setting is required configuration (no "off when unset" path). If GitHub fails, the report stays
  stored with no issue number and a periodic sweep mirrors it: at server start and every 10 minutes (no queue).
  The interval covers a crash or restart inside the 5-minute lease, which a startup-only sweep left unmirrored
  until the next restart (sesori-ai/sesori_auth_server#136).
- **E9b — One mirror claim for both paths.** The inline mirror and the periodic sweep use the same lease field,
  `mirrorClaimedUntil`. The request inserts its document already claimed (now + 5 minutes) and mirrors inline; the
  sweep claims only documents with no issue number whose lease has expired (`findOneAndUpdate` sets a new lease).
  So an old instance mid-request and a new instance's sweep in a rolling deploy never both post the same report,
  and a crash mid-mirror leaves a lease that the next sweep after expiry reclaims. Accepted: if GitHub creates the
  issue but storing its number fails, a later sweep opens a second issue.

## Open Choices

Resolved on 2026-12-13: the recommended option of each choice was taken (see [Decisions](#decisions)). The
alternatives stay here as the record of what was weighed.

- **C1 — Destination.**
  1. **Recommended:** auth server `POST /issue-reports` into a new MongoDB `issue_reports` collection, mirrored to
     a private repo `sesori-ai/issue-reports` (E9). Reuses the `/feedback` route pattern, keeps the account link
     private, and puts reports into the GitHub triage Sesori Eng already runs.
  2. Auth server into MongoDB only, plus an admin-token read endpoint a duty script polls. Smaller server change,
     but triage has nowhere to label, discuss or close a report.
  3. Public issues on `sesori-ai/sesori_apps_monorepo`. The repo is public, so any redaction miss is published.
     Sentry is not an option without adding a vendor: no repo uses it today; mobile uses Firebase Crashlytics
     (`client/app/pubspec.yaml`) and desktop has no crash reporter.
- **C2 — Phase-1 attachments and their defaults.**
  1. **Recommended:** versions (app version, platform and OS; for agent drafts also bridge version and harness
     name and version) ticked by default; the agent's error excerpt unticked but shown expanded. App log tail and
     screenshots wait for phase 2. Versions carry no personal data and every triage needs them.
  2. Same attachments, all unticked by default. Strictest consent, but most reports would arrive without versions.
  3. Also the app log tail and a screenshot picker in phase 1. More value per report, but a screenshot cannot be
     redacted and needs upload storage; roughly two more PRs.
- **C3 — Approval surface for agent drafts.**
  1. **Recommended:** a report To-do whose detail opens the shared editor (E5). One editor for both entries, the
     user edits every field in place, and the app is the only sender.
  2. A bridge action question page (the `fileActionPage` / `InboxActionDecisionListener` pattern in
     `bridge/app/lib/src/services/inbox_service.dart`): payload in the page body, attachments as a multiple-choice
     question, edits as a free-text answer, and the bridge sends on Approve. No new app screen for agents, but
     text questions cannot be pre-filled, so the user never sees the edited final payload, and the bridge would
     need its own sender.
  3. A new Reports tab in the inbox. A third inbox surface for a rare item.
- **C4 — Who may call `report_issue`.**
  1. **Recommended:** Sesori's orchestrator and agents only; outside sessions are told to point the user at
     Settings. Their drafts have a clear home (the profile's To-dos) and a relay back to the caller.
  2. Also outside sessions, filing into the computer's default profile. Wider reach, but the draft lands in an
     inbox the calling session does not belong to, and outcomes need a new relay path.
- **C5 — Follow-up contact.**
  1. **Recommended:** an unticked "You may email me about this report" box; the server stores the flag and the team
     replies from support email. One boolean, and the only way the user hears back in phase 1.
  2. No contact option: the report stays tied to the account but nobody replies.
- **C6 — Public follow-through in triage.**
  1. **Recommended:** Sesori Eng opens or updates a public issue for a confirmed bug in its own words, with no user
     text, paths or versions copied verbatim, and links it from the private issue; the reporter's text never
     leaves the private repo.
  2. Sesori Eng asks the user before every public issue it derives from a report.

## Current Behavior (origin/main `e4cd78879a`, auth server `origin/master` `9204d34`)

- **No issue reporting exists.** Settings → Support has Book a call, Email, Discord and X rows
  (`client/module_app_ui/lib/src/features/settings/settings_view.dart`, `_SupportRow`), shared by mobile
  (`client/app/lib/features/settings/settings_screen.dart`) and desktop
  (`client/desktop/lib/features/settings/desktop_general_settings_screen.dart`). Settings → Rate Sesori opens the
  rating sheet from `.plan/completed/feedback-flow/`.
- **Private feedback already reaches the auth server:** `POST /feedback` (requireAuth, 10 per hour per account,
  `buildAccountRateLimitKey`), one document per submission in `feedback`, message never logged. Mobile only
  (`feedbackPlatformSchema` allows ios/android). Client side: `FeedbackApi`, `FeedbackRepository`,
  `FeedbackSubmitRequest` in `client/module_core/lib/src/`. The team reads it from MongoDB by hand; nothing
  notifies anyone.
- **No account-deletion route exists on the auth server today** (no service deletes `feedback` documents either).
  When one lands, it must also delete `issue_reports` documents and their mirrored issues; recorded under Later
  Phases.
- **Inbox tools** (`bridge/app/lib/src/routing/sesori_mcp/groups/inbox/inbox_tool.dart`,
  `inbox_tool_group.dart`, `bridge/app/lib/src/services/inbox_service.dart`): `file_todo` and
  `file_question_page` are orchestrator-only (`InboxService._orchestrator` refuses agents with
  `orchestratorOnly`). To-dos live in drift table `sesori_todos`
  (`bridge/app/lib/src/api/database/tables/sesori_todos_table.dart`), map to the wire in
  `bridge/app/lib/src/repositories/mappers/inbox_mapper.dart`, and settle from the app through
  `InboxService.settleTodo` (`TodoOutcomeDone` / `TodoOutcomeCantDo`), which relays the outcome to the For-agent
  and to Sesori. The MCP sign-in To-do (#3230 bridge + wire, #3231 app button) is the template for a To-do kind with
  its own app action.
- **Bridge action pages** (`InboxService.fileActionPage`, `QuestionPageAction.moveAgent`,
  `bridge/app/lib/src/listeners/inbox_action_decision_listener.dart`) are the alternative surface weighed in C3.
- **App To-do detail** (`client/module_app_ui/lib/src/features/sesori/sesori_inbox_views.dart`,
  `SesoriTodoDetail`): tags, Markdown details, the MCP **Sign in** button, a note field, then **Done**, **Reject**,
  **Refine**. State comes from `InboxCubit` (`client/module_core/lib/src/cubits/inbox/inbox_cubit.dart`), which
  settles through `InboxRepository.settleTodo`.
- **Redaction today** is ad hoc: `update_log_api.dart` `_redact` (GitHub tokens, auth headers) and
  `project_glossary_term_calculator.dart` (credential assignments). Home directory resolution must go through
  `resolveUserHomeDirectory` (`bridge/sesori_bridge_foundation/lib/src/sesori_data_directory.dart`). Git remotes:
  `GitCliApi.getRemoteUrl` + `GitRemoteIdentityParser` (`bridge/app/lib/src/api/git_cli_api.dart`,
  `bridge/app/lib/src/repositories/mappers/git_remote_identity_parser.dart`).
- **Logs:** mobile writes `logs/app.log` (`client/app/lib/core/platform/io_app_log_sink.dart`); desktop writes
  `app.log` and `bridge.log` (`client/module_desktop_core/lib/src/api/app_log_storage.dart`,
  `bridge_process_log_storage.dart`). Nothing reads them back yet (phase 2).
- **Triage:** Sesori Eng's issue duty runs `/Users/alexandrudochioiu/sesori-eng-agent/check_issues.py`: new issues
  and human comments across `org:sesori-ai` since the last run. It skips bot-authored issues, so mirrored reports
  need one change there (step 2's companion task).

## Phase 1 (detailed)

### Data shapes

- **Wire (shared):** `SesoriInboxTodo.issueReport: SesoriInboxIssueReport?` with `excerpt: String?` (the agent's
  error excerpt, already redacted) and `versions: IssueReportVersions` (`bridgeVersion`, `harness`,
  `harnessVersion: String?` from `PluginSetupStatus.runtimeVersion`, `os`). The draft's title and description are
  the To-do's `title` and `details` (E5). Older bridges omit the field (COMPATIBILITY comment as for `mcpSignIn`);
  older apps ignore it and show the details, which are the redacted description. Accepted risk: an old app shows
  **Done** on a report To-do, and the agent hears "done" although nothing was sent.
  As built in step 3: the To-do carries one sealed `kind: SesoriInboxTodoKind` (ordinary, `SesoriInboxTodoMcpSignIn`
  or `SesoriInboxIssueReport`) instead of separate nullable `mcpSignIn` and `issueReport` fields; the wire keys stay
  `mcpSignIn` and `issueReport`. Step 4 mirrors it in the bridge `Todo` with a sealed `TodoKind`.
- **Bridge storage:** nullable `issue_report` column on `sesori_todos` through a typed drift converter on the
  shared model, as `bridge/app/lib/src/api/database/converters/pending_page_converter.dart` does. Description up
  to 8,000 and excerpt up to 16,000 characters are separate limits, both inside the existing `details` cap.
- **Send request (client → auth server):** Freezed `IssueReportSubmitRequest`: `title` (1–200), `description`
  (1–8,000), `source` (`settings` | `agent`), `platform` (the shared `DevicePlatform`, extended with `windows` and
  `linux` after checking its users; today it has ios, android and macos only), `contactAllowed`
  (C5), `submissionId` (E7), `versions: IssueReportVersionsAttachment?` (present only when ticked; app version + OS always, bridge and
  harness fields when the draft had them), `excerpt: String?` (present only when ticked, up to 16,000).
- **Server:** `issue_reports` documents `{ _id, userId, ...request, createdAt, mirrorClaimedUntil,
  githubIssueNumber? }`, indexes `{ userId: 1, submissionId: 1 }` unique (resend dedupe) and a regular
  `{ githubIssueNumber: 1, mirrorClaimedUntil: 1 }` for the sweep, which queries `githubIssueNumber: null` (matches
  missing). No partial index: MongoDB partial filters do not support `$exists: false`. Response
  `{ ok: true, duplicate: boolean }`.

### Steps

1. **🌱 Raise the plan** — this file and TRACKER.md, with the user's answers to the open choices recorded under
   Decisions.
2. **⚙️ Auth server `POST /issue-reports`** (`sesori_auth_server`).
   - Route, zod model, service, repository and `AuthDbCollection.IssueReports` following the `/feedback` files
     (E8); `requireAuth`; rate limit 10 per hour with `buildAccountRateLimitKey`; `submissionId` dedupe (E7).
   - A GitHub issues client in `src/clients/` (beside `src/clients/auth/github-client.ts`): GitHub App
     installation token signed with `jose` (already a dependency), then `POST /repos/sesori-ai/issue-reports/issues`
     with labels `needs-triage`, `source:<source>`, `platform:<platform>`.
   - The service decides mirroring: inline after the insert with a short timeout; a failure is logged (without the
     body) and left for the periodic sweep (E9). Inline and sweep share one lease (E9b), so a rolling deploy never
     opens the same issue twice and a crashed mirror is reclaimed after the lease expires.
   - Config: app id, private key and repo in the SOPS env, required.
   - Tests (against the local MongoDB, so index creation is exercised): route validation, rate limit,
     `submissionId` dedupe, same title with a new `submissionId` stored twice, mirror success and failure (fake
     GitHub client), sweep, a held-open inline request while the sweep runs (one create), and an expired lease
     reclaimed.
   - Companion tasks outside any PR, done before this deploys:
     - Owner To-do: create the private repo and the dedicated GitHub App, install it there, and put its key in the
       SOPS env.
     - Sesori Eng: let `check_issues.py` report issues in `sesori-ai/issue-reports` whatever their author, and add
       the triage policy (C6 as amended: draft public issues, send them to Sesori for the user's approval, open
       only the approved text) to the issue duty's prompt.
   - About 600 lines.
3. **⚙️ Shared redactor and wire model** (`shared/sesori_shared`).
   - `IssueReportRedactor({required IssueReportRedactionContext context})` with `redact({required String text})`;
     the context holds the known values from E4. Pure, no IO.
   - `SesoriInboxIssueReport`, `IssueReportVersions`, the `SesoriInboxTodo.issueReport` field, regenerated code.
   - Table-driven tests per pattern, plus idempotence (redacting twice changes nothing) and no false hits on
     ordinary prose and short hex such as commit shas.
   - About 500 lines authored.
4. **🚧 Bridge `report_issue` tool** (`bridge/app`).
   - `InboxTool.reportIssue` with `title`, `description`, `excerpt?` (up to 16,000 characters) and `priority?`.
     The description tells agents to report only Sesori problems (bridge, app, relay, Sesori tools), never bugs in
     the user's own project, and that the user reviews and may edit or discard it.
   - New `IssueReportService` (in `services/`), so `InboxService` (already 1,097 lines) does not grow: resolves
     the caller (E6), applies the E7 limits through new count and title queries on `TodoRepository` and its DAO,
     gets the redaction values from `ProjectRepository` (projects and remotes) and a small
     `sesori_bridge_foundation` provider (home via `resolveUserHomeDirectory`, user name, host name), runs the pure
     `IssueReportRedactor`, fills versions, and files through one narrow `InboxService` entry that keeps
     `_announce` and the counts.
   - `update_todo` refuses report To-dos (E5); report notices per E6b.
   - Drift migration adding the nullable `issue_report` column to `sesori_todos` with its converter, schema
     snapshot and migration test, as #3230 did for `mcp_server_key` (schema 48 → 49). Nullable is honest: only
     report To-dos have it.
   - Mapping to the wire, `sesoriToolNames` entry, `tools_list.json` golden, refusal texts, and
     `docs/regression/sesori-mcp.md`.
   - Tests: refusals (outside session, limits, duplicate, discarded duplicate), redaction applied before storage,
     relay on send and discard.
   - About 900 lines authored plus generated schema files (reported separately, as #3230 did).
5. **⚙️ App report editor and Settings entry** (`client/module_core`, `client/module_app_ui`, routes in
   `client/app` and `client/desktop`).
   - `IssueReportApi` / `IssueReportRepository`, following `FeedbackApi` / `FeedbackRepository`.
   - `IssueReportService` in `module_core` owns the coordination: builds the app-side redaction context, redacts
     the final text, submits, and (step 6) settles the To-do through `InboxRepository`. The context is the
     connected computer's project paths and names (a relay `listProjects()`; with no computer connected only the
     patterns apply) and the sign-in `AuthUser.providerUsername`. The app has no account email, and the `<email>`
     pattern covers any that appear.
   - `IssueReportCubit`, created per editor route, calls only that service. State: the editable fields, the
     attachment ticks, the `submissionId` (E7, created once per editor), and a sealed send status (editing, confirming with the final redacted payload, sending,
     sent, failed).
   - `IssueReportEditorView` (title, description, excerpt fields; attachment rows each with a tick and a full
     preview; the C5 contact box; one line saying the report goes to the Sesori team with the account).
     **Send** opens the confirmation sheet with the exact payload; **Send** there submits; errors keep the draft.
   - **Report an issue** row in the shared Support section (`settings_view.dart`), so mobile and desktop both get
     it; route by path, no `state.extra`.
   - Analytics events `issue_report_sent` (`source`, `attachments`) and `issue_report_discarded`, only if the
     `add-analytics` skill's warehouse rules allow them without a separate platform change; otherwise left out
     and named in the PR.
   - Widget tests for the editor and the confirmation, cubit tests for send and failure.
   - About 1,200 lines; split into 5.a (API, repository, cubit) and 5.b (UI, entry) if the authored diff passes
     1,500.
6. **🌿 Review and send on report To-dos** (`client/module_app_ui`, `client/module_core`, `client/app`,
   `client/desktop`).
   - `SesoriTodoDetail` shows **Review and send** and **Discard** for a To-do with `issueReport`, hiding **Done**
     and **Refine** (E5). The editor opens pre-filled with `source: agent`, through an `openIssueReportEditor`
     callback both shells pass in, the way #3231 wired `McpInventoryOpener` through
     `client/app/.../sesori_home_screen.dart` and the desktop sesori screens.
   - A successful send settles the To-do `TodoOutcomeDone(note: "Sent to the Sesori team")`. If the settle fails
     (bridge offline), the To-do stays open; sending again reuses the To-do id as `submissionId`, so
     the server answers it as a duplicate (E7) even if the title was edited; no extra state.
   - **Discard** settles `TodoOutcomeCantDo` with the user's optional note.
   - About 400 lines.
7. **🌱 Regression docs** — add `docs/regression/issue-reports.md`, reconcile `sesori-mcp.md` and
   `sesori-agents-and-calendar.md` if their inbox entries changed.
8. **🌱 L3 coverage and retire** — run the matrix below, record it here, move the plan to `.plan/completed/`.

### Verification and coverage

The delivered behavior crosses agent → bridge → relay → app → auth server → GitHub, so the authoritative boundary
is an L3 end-to-end run:

- Local bridge in an isolated sandbox (`sesori-local-testing` slot, `l3-sandbox.sh`, harness pinned to 9router).
- Local auth server against a local MongoDB, mirror pointed at the scratch repo
  `AlexDochioiu/bpm17-pr-monitor-scratch` with its test token (never the user's GitHub sign-in).
- App on a headless iOS simulator (`xcrun simctl boot`).

| Cell | Check |
|---|---|
| iOS simulator, Settings | Report an issue → edit → tick versions → confirm shows the exact payload → Send → one document and one scratch-repo issue, with no user id or email in the issue. |
| iOS simulator, agent draft | A Sesori agent calls `report_issue` with text holding a home path, a project name, an email and a `ghp_` token → the To-do shows all four redacted → Review and send → To-do settles done and the agent's notice says sent. |
| iOS simulator, discard | Discard with a note → nothing sent (no document, no issue) → agent notice says discarded; the same title is refused for 7 days. |
| Limits | 4th waiting draft refused; a duplicate draft title refused by the bridge; resend after a failed settle (title edited) → `duplicate: true`, no second issue; two Settings reports with the same title → two issues. |
| Mirror failure | GitHub unreachable at send → report stored, no issue; restart server → issue created. |

- One harness is enough: `report_issue` is a bridge MCP tool and no harness code changes.
- Desktop shares the editor and the Settings row; widget tests cover it, and there is no desktop cell (the
  platform rule allows iOS simulator only unless the behavior is platform-specific).

## Complexity Budget

- **New persistent state:**
  - `sesori_todos.issue_report` (bridge): the draft's excerpt and versions; title and description reuse the
    To-do's own columns.
  - MongoDB `issue_reports` (server): the system of record and the dedupe source.
  - `githubIssueNumber` on it: marks what still needs mirroring.
  - The private repo: the triage view.
- **New in-memory state:** `IssueReportCubit` per editor route. Nothing else.
- **Deliberately not added:**
  - a bridge-side sender or approval flag (E1);
  - a drafts table separate from To-dos;
  - dedupe caches (E7 queries existing rows);
  - a queue for the mirror (the periodic sweep at start and every 10 minutes is the only retry);
  - Sentry or any new crash SDK;
  - a Refine loop for report drafts (the user edits directly);
  - redaction of screenshots (phase 2 decides whether they ship at all).

## Evidence and Accepted Risk

- **Evidence level:** new feature from a user request; no observed failures to guard.
- **Accepted:**
  - A report whose mirror failed waits up to about 10 minutes for the next sweep before it shows in triage.
  - Redaction is pattern-based and can miss an unusual secret; the confirmation step is the backstop, and the
    destination is private.
  - A user who resends after a failed To-do settle sees a success that was a server-side duplicate.
  - An old app (before step 6) can mark a report To-do Done without sending it.

## Plan Review

`architecture-plan-review` (sub-agent, 2026-12-13) approved with fixes. Applied:

- no account email in the app;
- redaction values through `ProjectRepository` and a foundation provider, not `GitCliApi` from a service;
- all known projects, since profiles hold no projects;
- explicit caller rules;
- a separate bridge `IssueReportService` instead of growing `InboxService`;
- report-specific notices;
- no duplicated draft text, with a typed converter and `update_todo` refused;
- a client `IssueReportService` owning the coordination;
- shell wiring in step 6;
- `DevicePlatform` extended for windows and linux;
- auth-server client layering and an atomic sweep claim;
- a named harness-version source;
- the old-app Done risk.

## Cleanup Assessment

Nothing becomes obsolete. The rating sheet's private feedback (`/feedback`) stays: it answers "how do you like
Sesori", not "this broke". The two ad-hoc bridge redactors (E4) could later call the shared redactor; that is an
optional follow-up, not caused by this change.

## Later Phases (rough intent only)

- **More attachments:** the app log tail and the desktop `bridge.log` tail, redacted and previewed; a screenshot
  picker with upload storage. Triage needs logs for connection and crash reports.
- **Computer diagnostics for Settings reports:** a relay route asking the bridge for its versions and a redacted
  log tail, so a user report carries what an agent report does.
- **Report from where it broke:** a "Report this" action on failed turns and error toasts, pre-filled with the
  error.
- **Closing the loop:** let the user see that a report was triaged or fixed (contact email first, in-app later).
- **Account deletion and retention:** delete `issue_reports` and their mirrored issues when the auth server gains
  account deletion; decide a retention window.
- **Outside sessions** calling `report_issue`, if C4 option 2 is wanted later.
