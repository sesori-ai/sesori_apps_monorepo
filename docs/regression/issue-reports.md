# Issue Reports

## Capability

A user reports a Sesori problem (bridge, app, relay or a Sesori tool) to the Sesori team, either from
Settings → **Report an issue** or by reviewing a draft an agent filed with the `report_issue` MCP tool. Only the
app sends, and only after the user approves the exact, redacted payload. The auth server stores the report and
mirrors it to the private triage repo `sesori-ai/issue-reports`.

The bridge side of `report_issue` (callers, limits, storage, notices) is specified in `sesori-mcp.md`; this file
covers the user's journey and the send.

## Required Behavior

### Entry points

- Settings has a **Report an issue** row in the Support section, on mobile and desktop. It opens an empty editor:
  a page on mobile, a subpage inside the desktop settings window.
- An issue report To-do (a To-do with `issueReport`) reads as an **Agent bug report for Sesori**, not as the
  user's work, on mobile and desktop:
  - While open and not snoozed it waits in its own Inbox section, **Agent bug reports for Sesori**, with its count,
    below the priority sections. Its row has a bug glyph, no priority bar, an accent **Agent bug report for Sesori**
    chip and **Filed by <agent>** (**Filed by Sesori** for Sesori's own). With only reports waiting, the Inbox still
    says "Nothing waits for you." above them.
  - It counts as no To-do: the Inbox heading's open count, the tab badge, the profile counts
    (`sesori.inbox.counts`, `GET /inbox` `unread`, the profile summary's open count) leave it out.
  - Snoozed, it waits under Snoozed like any item, and its row keeps the chip and Filed by tag beside its return
    time. Its snooze-expiry reminder push says only "Reminder: An agent bug report for Sesori is ready to review",
    never the report's title.
  - Its detail is titled **Agent bug report for Sesori** and shows the chip and Filed by tag above its title.
  - Once closed, its row says **Sent to Sesori** or **Not sent** (with the user's note).
- An open report shows **Send report to Sesori** and **Don't send** under its optional note, with "Nothing reaches
  Sesori until you review and confirm the report. Don't send closes it and passes your note to the agent." It never
  offers Done, Reject or Refine.
  - **Send report to Sesori** opens the same editor in a sheet on the phone and a dialog under a pointer,
    pre-filled with the To-do's title, details and excerpt.
  - **Don't send** is the To-do's Reject: it settles it "can't do" with the note, sends nothing, and closes the
    detail as Reject does.
- Older apps show a report To-do as an ordinary To-do; `POST /todo/ask` answers 409 for it.

### Editor

- Fields: **Title** (required, at most 200 characters), **Description** (required, at most 8,000), and, for an
  agent draft only, **Error excerpt** (at most 16,000). An empty or too long field is pointed out under it on
  **Send** and nothing is sent.
- **Attachments:** **Versions**, ticked by default, with its full preview (App, OS, and for an agent draft also
  Bridge and Harness; the OS line holds the phone's and the agent's computer's, as `iOS …; computer: …`). An agent
  draft's **Error excerpt** is unticked by default and shows its full text.
- "You may email me about this report" is unticked by default. "Your report goes to the Sesori team with your
  account." is always shown.
  - Ticked on an account the auth server says has no email address, it opens **Your email address** with "Your account
    has no email address, so we can only answer if you add one here." Empty is fine. An address the server would
    refuse is pointed out under the field ("Please enter a valid email") and nothing is sent. If the server can't be
    asked, no field shows and the report sends as before.
  - The address is never redacted. It stays with the stored report: never in the GitHub issue or a log.
- **Send** opens "Send this report?" with exactly what will be posted: the text redacted again on the phone (the
  connected computer's project paths and names, the sign-in user name, and the shared patterns: emails, tokens,
  keys, home folders), the platform, the ticked attachments only, and the email choice ("You may email me", "You may email
  me at <address>", "No email address given" or "Don't email me"). Only that sheet's **Send** posts; **Keep editing** returns to the draft unchanged.
- Sent: "Report sent" and "Thank you. The Sesori team reads every report." with **Done**, which leaves the editor.
- Failures keep the draft and say why: a 429 "You've sent several reports in the last hour. Try again later.", a
  400 "The report wasn't accepted. Shorten its fields and try again.", anything else "The report wasn't sent. Check
  your connection and try again."

### Send and settle

- Every request carries a `submissionId`: a new id per Settings editor (kept across its retries) or the report
  To-do's id for an agent draft. The server answers a repeated `submissionId` for the same account as a duplicate,
  with no second document or issue, and the app shows it as sent.
- After an agent draft is sent, the app settles its To-do done with the note "Sent to the Sesori team" (the
  agent and Sesori hear that it was sent, per `sesori-mcp.md`) and counts it as a finished To-do in analytics. The
  settle happens even if the user closed the editor. The To-do detail underneath turns read-only on the next inbox
  reload; it does not close itself.
- If that settle fails (computer offline) the report still counts as sent and the To-do stays open; sending it
  again is answered as a duplicate, even with an edited title.
- The auth server rate limits `POST /issue-reports` to 10 per hour per account, never logs the report's text,
  and mirrors each report to one private issue carrying the report id, title, description, included attachments,
  source and platform, never the user id, the account's email or a typed address. If GitHub fails, the report stays stored and a sweep at start
  and every 10 minutes mirrors it.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated. `shared/sesori_shared` redactor tests prove each pattern, idempotence and no false hits on prose or short hex. Bridge tests (`issue_report_service_test.dart`, the migration test) prove the refusals, redaction before storage and the stored column. `client/module_core` service, repository, API and cubit tests prove the second redaction, the clamp to the server limits, the attachment ticks, the `submissionId` per origin, the failure mapping, a duplicate answered as sent, and the To-do settle (and its analytics event) only after a sent agent draft. `client/module_app_ui` tests prove the editor, the confirmation, the sent panel, the failures, and the To-do detail's Review and send / Discard with Done, Reject and Refine hidden. `client/desktop` tests resolve the report service from the real desktop registrations, and prove that everything the desktop shell looks up has all its parts registered. |
| L2 Routine | Client end to end on a headless iOS simulator against a dev auth server: Settings → Report an issue → edit → the confirmation shows the exact payload → Send → one stored document. In the desktop app, Settings → Report an issue and a report To-do's **Send report to Sesori** both open the editor with the app and OS versions filled in. |
| L3 Release | Client end to end on a headless iOS simulator with a local bridge and auth server, mirror pointed at a scratch repo: an agent's `report_issue` with a home path, a project name, an email and a `ghp_` token shows all four redacted; "Send report to Sesori" settles the To-do done and the agent hears it was sent; "Don't send" with a note sends nothing and the agent hears it was discarded; a resend after a failed settle with an edited title answers `duplicate: true` with no second issue; two Settings reports with the same title make two issues; no issue holds the user id or email. |
| L4 Extended | GitHub unreachable at send: the report is stored with no issue, and a server restart (or the 10-minute sweep) mirrors it once. The 11th send in an hour shows the rate-limit failure and keeps the draft. |
| L5 Full | No additional coverage. |

## Last L3 and L4 Run

2026-12-15, app and bridge built from #3372, headless iOS simulator, dev accounts only. Test issues were closed.

| Check | Setup | Result |
|---|---|---|
| Settings → Send | Prod auth | Pass. The email and `ghp_` token show redacted in the confirmation; `sesori-ai/issue-reports#2` holds source, platform and versions, with no user id or email. |
| Agent draft → Review and send | Sandboxed bridge, Claude Code on the local test model, prod auth | Pass. `report_issue` stored the home path as `~`, the email and token as placeholders, and the bridge and harness versions. Send settled the To-do "Done · Sent to the Sesori team", the agent heard it was sent, and `#3` was created. |
| Agent draft → Discard with a note | Same | Pass. No issue. The agent's notice says discarded, carries the note and says not to file it again; refiling the same title is refused for 7 days. |
| Bridge limits | Same | Pass. With 3 drafts waiting, a 4th is refused, and so is a new draft whose title matches a waiting one. |
| Resend after a failed settle | Same; bridge stopped before Send | Pass. The send created `#4` and the To-do stayed open. After a restart, resending with an edited title made no second issue and settled the To-do. |
| Two Settings reports with one title | Local auth server, fake GitHub API | Pass. Two documents, then two issues. |
| GitHub mirror fails, then recovers | Local auth server started with an unusable GitHub App key, then restarted with a valid key | Pass. Both reports were stored with no issue ("Mirror failed" logged), and the start sweep mirrored both once ("Sweep mirrored 2 reports"). |
| 11th send in an hour | Local auth server, reached through the LAN address | Pass. The editor shows "You've sent several reports in the last hour. Try again later." |

The project-name redaction was not run live: a fresh bridge knows no projects. Redactor and bridge tests cover it.

## Failure Signals

- Anything reaches the auth server before the user taps **Send** in the confirmation, or the bridge posts a report
  itself.
- The confirmation shows text that differs from what is posted, or an unticked attachment is posted.
- A home path, project path or name, user name, email or token reaches the server or the private issue.
- The excerpt is ticked by default, or the email box is.
- A report To-do offers Done, Reject or Refine, or Don't send sends the report.
- A waiting report sits among the user's To-dos or adds to an open count or badge.
- A sent agent draft leaves its To-do open while the computer is online, or a failed settle shows the send as
  failed.
- A resend creates a second document or issue.
- A private issue holds the user id or email, or the report text appears in a log.
- A failed send clears the draft.
- Either way in shows an error page instead of the editor, on mobile or desktop.

## Known Limitations

- Logs and screenshots are not attachable (phase 2).
- The hourly cap skips loopback callers (the server's rate-limit allow list), so a local check of it must reach the
  auth server through a non-loopback address.
- If reading the versions fails, the Versions preview keeps showing "Reading versions…".
- `issue_report_sent` and `issue_report_discarded` analytics events are not reported; they need an auth-server
  analytics schema change.

## Sources

- `client/module_app_ui/lib/src/features/issue_report/`
- `client/module_app_ui/lib/src/features/sesori/sesori_inbox_views.dart` (`SesoriTodoDetail`)
- `client/module_core/lib/src/services/issue_report_service.dart`
- `client/module_core/lib/src/cubits/issue_report/`
- `shared/sesori_shared/lib/src/issue_report/`
- `bridge/app/lib/src/services/issue_report_service.dart`
- `sesori_auth_server` `src/routes/issue-reports.ts`, `src/services/issue-report-service.ts`,
  `src/clients/github-issues-client.ts` (sesori-ai/sesori_auth_server#136)
- `.plan/completed/report-issue/PLAN.md`
