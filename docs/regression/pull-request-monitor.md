# Pull Request Monitor

## Capability

An agent in a Sesori session can hand a GitHub pull request to the bridge to watch. The bridge's `pr_monitor` tool
group on the [Sesori MCP](sesori-mcp.md) polls each watched PR through the user's own `gh` CLI, once a minute per PR
however many sessions watch it, and messages every watching session a `[PR Monitor]` report, shown as a Sesori row,
when CI, reviews, comments, mergeability or the PR's state change. Watches are stored per session and resume after a
bridge restart. When a PR is ready the bridge adds the `agent-ready` label, handing it to a human, and with
auto-merge on it makes one squash merge pinned to the head. The app shows the PRs watched by the open Sesori
profile's orchestrator and agents on Sesori's PRs tab, where a row opens a card with Open on GitHub, an Auto-merge
switch and Stop watching, and an agent's own PRs on its Work tab.

`gh` is an optional dependency: the group's tools are listed without it, and a call that needs GitHub answers with
what to do ("Install it from https://cli.github.com, then run `gh auth login`", or "Run `gh auth login`, or check
`gh auth status`"). The bridge never reads or passes a GitHub token; `gh` uses its own sign-in.

| Tool | Read-only | Effect |
|---|---|---|
| `watch_pr` | no | Starts this session's watch of `owner/repo#N` or a PR URL, with optional `auto_merge` and `required_reviewers`; the result is the PR's first report. |
| `unwatch_pr` | no | Ends this session's watch only. |
| `pr_watch_status` | yes | This session's watches (buffered or held report, time since the last report, poll failures, readiness), the number of PRs this computer polls, and the settings. |
| `get_pr_report` | yes | Fetches the PR now and returns this session's report, which then counts as reported to it. |
| `get_pr_feedback` | yes | The feedback still awaiting a reply, with bodies and review-thread ids. Needs no watch. |
| `reply_on_pr` | no | Posts a reply starting with the hidden `<!-- sesori-reply -->` marker, in a thread with `thread_id`, else as a PR comment, as the reply token command's account or else the local `gh` account. Needs no watch. |
| `mark_pr_ready`, `unmark_pr_ready` | no | Adds or removes `agent-ready`; on a watched PR with auto-merge, a mark is the merge approval. |
| `set_pr_auto_merge` | no | Turns auto-merge on or off for this session's watch. |
| `configure_pr_monitor` | no | The bridge-wide auto-merge default, per-repository overrides, report timings, reply logins, required reviewers and ignored checks. |

The how-to lives in the group's guide, served as the `sesori-pr-monitor` skill where the harness takes one and through
`get_guide` everywhere (see [Sesori MCP](sesori-mcp.md)).

## Required Behavior

### Bridge

- The group is `pr_monitor`, and every session gets it: nothing turns it off, and an "off" a v1.16 bridge stored no
  longer counts. Reports advance per PR, so another session watching the same PR hears it too.
- A watch belongs to the caller's root session, as wake-ups do, so a sub-agent's watch reports to its root. The
  bridge resolves its `gh api user` login once, retrying after a failure, before the first watch. `watch_pr` refuses
  a merged or closed PR, and a second watch from the same session answers with the first one's status. The first
  report counts every existing comment as new.
- A 30-second tick polls each watched PR whose last poll is at least 60 seconds old, one PR at a time through that
  PR's queue, skipping a PR whose operation is still running. Each `gh` call has a 60-second limit; a timeout is an
  ordinary poll failure. Before the polls, one cheap request looks at up to 20 of the due PRs together (1 GraphQL point,
  where a full read costs 3 per PR). A PR where only the checks or mergeability differ from its last look is polled from
  its last full read with those two replaced; any other difference, a tool call on the PR meanwhile, or a last full read
  30 minutes old reads it in full. A PR missing from the answer or answered with errors, and one whose last poll
  failed, is read alone; when the whole request fails, that is one failed poll of each of its PRs. One poll serves every watcher of the PR, and each watcher keeps its own baseline (comment,
  review and thread ids with their signatures, CI, state and mergeability, never comment bodies), so a watcher the
  snapshot already covers gets nothing.
- Activity (a state or head change, a definite mergeable change, a review change, new or changed threads, new
  comments, CI concluding or its failures changing) makes a report due after the quiet window (default 2 minutes after
  the latest activity, rolling). While CI runs on an open PR a due report waits, up to the CI wait (default 30
  minutes), then goes out with a line saying CI is still running. A newly failing check (once per head), a new
  conflict, a merge or a close, and a withdrawn ready label report at once. CI starting or progressing is quiet unless
  it withdraws the label, and a marked reply is never activity.
- Reports use the notice's derived timing: a steering harness takes one into its running turn, the others after the
  turn, and a scheduled run's session always after the turn. The summary reads `PR monitor: owner/repo#12 — <reason>`
  and the report is the agent's guidance. Reports leave comment bodies out; the agent reads them with
  `get_pr_feedback`.
- An idle reminder goes to each watcher of an open PR with no activity and no report for the idle delay (default 25
  minutes), after the turn, once until there is new activity; a restart may cost one extra. It never goes out while
  reminders are off, while the PR carries the ready label without auto-merge, or while all that blocks the PR is a
  missing approval of a required reviewer or its base not being the default branch. While Codex holds readiness, the
  reminder waits for the hold to end.
- A change of the base branch is activity. Its report has a `Retargeted from "X" to "Y"` line, also for a PR that was
  not ready.
- Each watch has at most one delivery in flight; activity meanwhile goes into the next report. Right before the send,
  the session's lane checks the watch still stands with the baseline the report was built on; otherwise the report is
  dropped. A sent report advances that watcher's baseline. A delivery the bridge drops is sent again at the next
  poll, and one to an archived or deleted session ends that watch. `get_pr_report` advances only the caller's
  baseline and changes nothing on GitHub: labelling and merging wait for the next due report.
- A watch ends on `unwatch_pr` or the app's Stop watching (no notice), when its session is archived or deleted or
  belongs to an agent Sesori retired or merged (at the next poll), and, with a stop notice, when GitHub says the PR is
  not found or not visible to the account. Any other poll failure (network, GitHub 5xx, rate limit, timeout, `gh` signed
  out or missing) keeps the watch and its schedule: after 10 failed polls in a row (about 10 minutes) each watcher gets
  one "GitHub can't be reached; still watching" notice with the last error's first line, and no other during that
  streak. A poll that fails while the computer is offline (a DNS lookup made only after the failure finds no network)
  neither counts nor sends that notice; polling goes on each minute, and the log notes the offline spell once. The
  first successful poll ends the streak, and the next report covers what changed meanwhile. The streak lives
  in memory, so a restart starts it again. The log records a streak's first error, its notice and its end, not every
  failed poll. A closed PR's report is its last, and its record is deleted. A merged PR's stored status turns `merged`
  with its time at the poll that sees the merge, even while its report still waits for the agent's turn; a restart in
  that wait resumes the watch and still sends the report. Once the report is sent the record stays as `merged`, unpolled
  and across restarts, as long as its session. Deleting a session deletes its records.
- At start the bridge loads every stored watch. Each PR's first poll compares each watcher's stored baseline with
  GitHub: a difference counts as activity at that moment, so a merge, close, conflict or new CI failure while the
  bridge was off reports at once and anything else after the quiet window, in a report that opens "Resumed after the
  bridge restarted; this covers changes since the last report." An unchanged PR stays quiet.
- Readiness: a PR is eligible when it is open, its CI has no checks or all of them passed, it is mergeable, and every
  review thread and the PR's comments and review summaries since the last reply are answered with a marked reply
  from the local `gh` account or a reply login, and every required reviewer's latest approving or change-requesting
  review is an APPROVE whose commit is the PR's current head. A later comment-only review does not hide the approval,
  as on GitHub. A push therefore needs a new approval. Each missing one shows in the report's blockers as
  "waiting for <login> approval". A review summary is the text in a review's own box. Each one a person writes counts,
  also from the PR author's account (agents open PRs with the user's) and also when they approve right after; only
  a bot's newer review replaces its older one. The required reviewers are the union of each watch's own `required_reviewers`, or
  the default from `configure_pr_monitor` for a watch without them; an empty default, the built-in one, waits for
  none. A required approval newly missing on an unchanged head, as when the list grows, withdraws a present label.
  An eligible PR gets `agent-ready` (created with its colour when the repository lacks it) only as a quiet report goes
  out. A push, a retarget to another base branch, a new conflict, a new failure, checks running again or new feedback withdraws a present
  label at once with an urgent report, which names the old and new base for a retarget;
  a resolution-only change or an approval does not. A failed label change reports at once, is retried each poll, and
  reports again once it works. A merged or closed PR is never labelled. `mark_pr_ready` and `unmark_pr_ready` on a PR
  nobody watches change only the label, after the stacked-base and Codex checks below. On a watched PR, `unmark_pr_ready` holds automatic readiness off: the PR is
  not labelled again until a new head commit arrives or `mark_pr_ready` is called. The hold reads the PR fresh from
  GitHub at the unmark, ends for good at the first new head, and is stored with each watch, so it survives a bridge
  restart. The tool's answer says so, also when the PR had no label; on a PR nobody watches it says that nothing holds it.
  To hold a PR across new commits, until a date or an event, an agent blocks a work item (next point) on both the PR and
  what it waits for, also when the PR is approved already. `pr_watch_status` names every hold on a PR: the unmark, and
  each blocked work item with its owner, read afresh from the work lists.
- Linked work holds the merge: a blocked work item on any member's list whose block has a `pull_request` link to the
  PR (resolved or not) and that still has an open subtask holds both the ready label and the merge. `mark_pr_ready`
  refuses, on a watched PR or not, and names each item (title and id) with its owner (name and id), saying to finish
  or complete it, or unblock it to unlink the PR, and call `mark_pr_ready` again. Automatic readiness, including a
  merge retry under the label and the retry of a failed label add, does not run while it holds; the report names the
  items on its "Automatic readiness blocked by:" line, and each idle reminder reads them afresh, since work-list edits
  change nothing on GitHub. An item whose subtasks are all done, or that has none, only waits
  for the PR (it is completed once the PR merges) and holds nothing; an open item has no links, and a completed one
  none either. The user's auto-merge switch in the app is their own approval and is not held. Nothing re-runs
  readiness when the item later closes: the agent calls `mark_pr_ready` again, or the next activity's report does it.
- `block_work_item` on a PR with no open subtask on the item answers that this does not hold the PR.
- A stacked PR, whose base branch is not the repository's default branch (`baseRefName` against
  `repository.defaultBranchRef`, read by the poll query), is never eligible: the report's "Automatic readiness blocked
  by:" line says `the PR is stacked on "<base>" and can merge once retargeted to "<default>"`. `mark_pr_ready`, on a
  watched PR or not, refuses with the same text after a fresh read, and on a watched PR also when the last poll, which
  the mark and its merge use, saw the PR stacked. After a restart the first poll withdraws a stored grant and its label
  on a stacked PR, and a merge retry never reuses a grant on one. A retarget to the default branch lifts the hold: the
  next quiet report labels the PR and, with auto-merge on, merges it.
- Codex holds readiness on a PR it is active on, meaning one of the latest 100 issue comments by
  `chatgpt-codex-connector[bot]` embeds `<!-- codex-review-state:v1 {...} -->`; on any other PR nothing changes. The
  newest such summary (by its last edit) must say `code_review.status` `completed` for `code_review.commit_sha` equal to
  the head, and then Codex must stay quiet for 3 minutes after its last activity: the summary's last edit, its latest
  review, or its latest inline comment. Until then automatic readiness neither labels nor merges, the report's
  "Automatic readiness blocked by:" line says "waiting for Codex to finish reviewing <sha7> (lifts at HH:MM UTC if it
  hangs)" or "waiting 3 minutes after Codex's last comment (until HH:MM UTC)", and `mark_pr_ready`, on a watched PR or
  not, reads the PR fresh and refuses with the same text. Hang override: once 30 minutes have passed since the head
  commit's committed date without a finished review of the head (still running, an unknown status, malformed JSON,
  or only an older head reviewed), the Codex hold lifts; CI, approvals, answered threads and linked work still apply.
  A summary saying `failed` for the head (for example after Codex's usage limits) lifts the hold at once, with no
  3-minute quiet, since no review will follow; a failure on an older head still waits for the window.
  Each poll judges the windows at its own time, so a window ending with nothing new on GitHub makes the PR eligible at
  the next poll and the quiet report after it labels and merges. Codex's inline comments are review threads, so an
  unanswered one holds like any other.
- Ignored checks: checks named in `configure_pr_monitor`'s `ignored_checks` (default `cla`, matched
  case-insensitively) are dropped from each poll, so they never hold CI, readiness, withdrawal or reports.
- Auto-merge is stored per watch and applies to the PR while any watcher has it on; one watcher turning it off never
  vetoes another. With it on, the ready label (added on a quiet report or by `mark_pr_ready`) is the merge approval:
  one squash merge pinned to the head
  last polled, titled with the PR title and an empty body, then the `automatically-merged` label. HTTP 409 means the
  head changed (GitHub may instead answer 405 "not mergeable" for a moved head; reconciliation then finds the PR
  open at another head); an indeterminate answer is reconciled against the PR (merged at that head is success, open at another
  head is a changed head, anything else unknown). A rejected or unknown merge keeps the label and is not retried on an
  unchanged PR; the result goes to every watcher once. Until a merge succeeds the PR is listed as To merge, not
  Merges automatically. Activity that keeps the label (an approval, finished checks) retries the merge in the report
  that follows; a push or new feedback first withdraws the label, and the quiet report that labels it again makes a
  fresh attempt. A pending label change holds the retry back. Failure signal: a PR whose auto-merge failed shows as
  Merges automatically, or is merged again without any change. A merge stays a success when the merged label cannot
  be added.
  GitHub refuses that call (HTTP 403) for a PR in a GitHub stack, also the bottom one. The monitor then reads the
  stack, starts GitHub's asynchronous merge pinned to the same head, and reads it every 2 seconds for about 24
  seconds: only GitHub's "merged" counts as merged, a failure gives GitHub's reason, and one still running or queued is
  unknown. GitHub merges every open PR below along with it, so with one there the monitor merges nothing and names it.
  Failure signal: a stacked PR marked ready stays open with "use the asynchronous merge endpoint", or a second PR of
  the stack is merged too.
  An agent turning auto-merge on removes a ready label the PR already carries, so it merges only after a fresh
  judgment. The bridge keeps a readiness grant for each label it adds (on a quiet report or by `mark_pr_ready`): the
  head and base the label was given at, and whether its merge failed. The grant is stored with each watch, so it
  survives a restart, and it goes when the label goes, is withdrawn, the PR changes head or base, auto-merge is reset,
  or the PR closes. The user turning
  auto-merge on from the app for a PR whose label has a grant for its current head and base, while no watch
  auto-merges it yet, is their merge approval instead: the label stays, the one squash merge at the last polled head
  happens at once, and a fresh poll follows, so a merged PR is listed as merged and the agent hears of it. A label
  without one (added by hand or by anyone else, or left from an earlier watch), or one on a PR whose last poll shows a
  failed check or a conflict, is removed instead, as for an agent,
  and waits for a fresh judgment. When that merge fails, auto-merge stays off and the route answers 409 with the
  reason (refused with GitHub's explanation, new commits, or no clear answer). Failure signal: the card's Auto-merge
  switch on a To merge PR the bridge labelled removes the label or shows it as Agent on it or Waiting, before or after
  a restart;
  or a label the bridge did not add, or one given for an older head or base, merges at once.
- An agent turning auto-merge on for one PR (`watch_pr` with `auto_merge: true`, or `set_pr_auto_merge` turning it
  on) asks the calling session's user with an Allow card while the repository's default is off, unless that session
  approves everything. `watch_pr` starts the watch at once without auto-merge. The root session hears the answer
  through a notice; an Allow for a watch that ended or was replaced meanwhile applies nothing and says so. Turning
  auto-merge off never asks, and neither does the app's Auto-merge switch.
- `configure_pr_monitor` sets the bridge-wide settings, stored in the group's bridge record and kept across restarts:
  auto-merge by default (off unless changed, with per-repository `owner/repo` overrides a call can set or clear), the
  quiet window (1–60 min, default 2), the CI wait (5–240 min, default 30), the idle reminder (5–240 min, default
  25, or 0 for off), the reply logins (default `sesori-bot[bot]`), the required reviewers (default
  none) and the ignored checks (default `cla`). An empty `reply_logins`, `required_reviewers` or `ignored_checks`
  leaves that list unchanged, so a set list of required reviewers or ignored checks cannot be cleared again. A change that turns auto-merge on by default
  anywhere, including clearing a repository's off override while the default is on, asks the calling session's user
  with an Allow card, unless that session approves everything. The call's timings and narrowing changes apply at once.
  Its root session hears the answer through a notice. If the auto-merge settings changed while the card was open, an
  Allow applies nothing and says so.
  `watch_pr` without `auto_merge` takes the repository override, else the default, whatever the case or form
  (`owner/repo#N` or URL) of the PR reference; `auto_merge: false` turns it off whatever the settings say. Watches
  already running keep their choice, while new timings, reply logins and required reviewers apply to them from their
  next poll.
- `watch_pr` with `auto_merge` on a PR the session already watches changes that watch as `set_pr_auto_merge` does
  (turning it on may ask for an Allow), and answers with the outcome and the watch's status line. Without
  `auto_merge` it leaves the watch's auto-merge unchanged and returns its current status line. A non-empty
  `required_reviewers` replaces the watch's own list, new or existing, from the PR's next poll; the status line shows
  the required approvals in effect.
- Each watch stores where its auto-merge came from: an agent's choice (`watch_pr` with `auto_merge` or
  `set_pr_auto_merge`), the repository's setting, the default setting, or the user's app switch. Every report, idle
  reminder and stop notice has an `Auto-merge: ENABLED (source: …)` or `Auto-merge: OFF (source: …)` line, including
  a stop notice with no successful poll; for an open PR the line also says what readiness then does, and for a
  merged or closed PR it only names the value and its source. `pr_watch_status` and the `watch_pr` result show
  `auto-merge: on|off (source: …)`. When this session's watch does not enable auto-merge but another session's watch
  of the PR does, the source names that other watch. Watches saved before sources
  were recorded show "not recorded for this watch".
- `reply_on_pr` adds the hidden `<!-- sesori-reply -->` marker once, and a thread reply goes to that thread. A reply
  starting with the marker, or with the older visible `[Sesori reply]` prefix, makes
  its thread or comment count as answered when it comes from the local `gh` account or a reply login; matching
  takes both the REST `name[bot]` and the GraphQL `name` form of an app's login. An unmarked comment from a reply
  login is ordinary feedback.
- Several thread replies sent at once are all published, none is left as a draft. When GitHub refuses one (422, as
  while the account has an unsubmitted draft review), `reply_on_pr` fails with "not posted" and the reason.
- With a reply token command set (`configure_pr_monitor` `reply_token_command`, `{owner}` replaced by the PR's
  owner), `reply_on_pr` runs it and posts with the token it prints through `GH_TOKEN`, so the reply comes from that
  account, such as `sesori-bot[bot]`. With no command the reply posts as the local `gh` account. Once a command is
  set it never falls back to the local account: when the command fails, times out or prints nothing, or GitHub
  refuses the token (401, 403, 404 or a GraphQL error), nothing is posted and `reply_on_pr` fails with "reply not
  posted:" and the reason. The token's account must be a reply login. Setting the command goes in a call of
  its own and asks the calling session's user to allow it, as turning auto-merge on by default does; clearing it
  (`clear_reply_token_command`) does not. The token is never logged or stored.
- Sessions carry their watches (`Session.pullRequestWatches`: repository, number, title, url, the session's
  auto-merge, and a status). The status is `needsYou` with its reasons (CI concluded and failing, a merge conflict,
  review feedback without a marked reply from the local account or a reply login, or ready while no watch
  auto-merges it), otherwise `ready` when labelled ready, otherwise `waiting`, or `merged` with its time and
  `autoMerged` when the bridge's own squash merge made it; older bridges omit `autoMerged`, which reads as false.
  The bridge stores the status after every poll, watch, unwatch and auto-merge change, and republishes each session
  whose watches changed plus a `pullRequestWatches.changed` event. `GET /pull-request-watches?profile=<id>` lists
  the watches of that Sesori profile's orchestrator and agents with each session's id, title and project, merged ones
  included and deleted sessions skipped; an empty value answers 400. Without `?profile` it lists every watch on the
  bridge, kept for v1.16 apps.
  `POST /session/pull-request-watch/stop` and `/session/pull-request-watch/auto-merge` end
  a watch or set its auto-merge without an Allow card or a notice to the agent, answer with the updated session (also
  when the watch was already gone), and refuse a repository that is not `owner/repo` with 400. Older bridges omit
  the list, which reads as no watches; an unknown status, reason or merge failure reason from a newer bridge reads as
  `unknown`. An older app reads the auto-merge route's 409 as a failed change.

### App

- The app lists only the open Sesori profile's PRs: `GET /pull-request-watches?profile=<id>` joined with the
  profile's agents, so each PR is tagged with the agent whose session watches it, else Sesori. Watches are per
  session, so when several sessions of one owner watch the same PR it lists once, carrying each of them; it shows the
  watch of a session with auto-merge on, since the bridge merges while any watcher has it. Nothing shows before Sesori
  is set up on the computer, and PRs watched only by 1.x sessions outside a profile show nowhere in the app (v1.16
  apps still list them). The list loads when a profile opens, again on every reconnect and on each
  `pullRequestWatches.changed` event; a profile switch clears it until the new profile's loads.
- The app reads each watch's status as one of five stages, with no wire change. **To merge** (green, merge glyph) is
  a PR ready while no watch auto-merges it, and is the only stage that needs the user. **Agent on it** (the accent,
  with the reasons in words: CI failing, a merge conflict, review comments the agent hasn't answered) wins over To
  merge for CI and conflicts. Unanswered comments count only without the ready label: marking ready accepts the
  comments seen so far, so a labelled PR whose last comment is an unanswered bot summary stays To merge, and only
  later feedback withdraws the label. **Waiting** (grey, "Waiting for checks or review", unknown statuses too),
  **Merges automatically** (a quiet green, labelled ready, with no failed merge still waiting for a successful retry)
  and **Merged** (GitHub's merged purple, merge glyph) need nothing. Nothing in the PR UI is red.
- **PRs tab.** On the phone it is the last tab of Sesori's home tab bar (Chat, Questions, To-dos, PRs); on desktop it
  is the last tab, "PRs", of the side panel beside Sesori's chat (see
  [desktop cockpit shell](desktop-cockpit-shell.md)). It shows only once the profile has a watched PR, merged ones
  included, so people who don't use Sesori for code never see it. While it is selected it stays when the last PR
  ends, saying "No watched pull requests."; it goes once the user leaves it, or when another profile without PRs
  opens, giving way to Chat on the phone and Questions on desktop. A failed load keeps the tab only where it already
  showed.
- The tab, titled "Pull requests", groups the PRs under **Needs you** (To merge), **In review** (Agent on it and
  Waiting), **Ready** (Merges automatically) and **Merged · N**, folded at first behind Show and Hide. Open
  ones are ordered by repository and number, merged ones newest first; every merged PR the bridge still keeps for the
  profile's sessions is listed. Each row shows the stage glyph in its colour, the PR title, `owner/repo#N` with the
  stage words and any reasons, and who watches it (Sesori with a sparkle, or the agent's name). Under a non-empty list
  a footer reads "Agents watch these and fix what comes up. Open one to turn on auto-merge or stop watching it."
  Pull to refresh reloads; a failed refresh while a list shows says "Couldn't refresh the pull requests", and a failed
  first load shows "Couldn't load the pull requests." with Retry.
- While the tab stays open a PR whose stage changes keeps its group and place and only its content changes; once
  nothing has touched or scrolled the tab for a moment it slides to its new group. Rows never move under a finger or
  a scroll. A new watch joins the end of its group and an ended one leaves. Failure signal: a heading over a row whose
  own stage says another group, left there after the tab has been left alone.
- **The card.** Tapping a row opens its detail card (a modal titled with the PR title): the stage and
  `owner/repo#N`, and each agent reason with a line on what it means, all selectable; Waiting with auto-merge on reads
  "Waiting for checks or review, then merges automatically". Its actions are Open on GitHub (the watch's URL in the
  browser), an Auto-merge switch ("Merge once checks and reviews pass"; absent once merged) and Stop watching in red.
  The card follows the list while open, so a status or auto-merge change shows in place, and it closes when another
  profile opens. If the watch ends meanwhile the card says "This pull request is no longer watched." and drops Stop
  watching; while the list is loading or failed to load, the switch and Stop watching are disabled and a tap says
  why.
- **Auto-merge** moves at once. The change goes to each of the owner's sessions that watch the PR, one after another,
  and stops at the first that refuses; earlier sessions keep the change. Changes of one PR go one after another, and a
  newer change stops an older one from sending further. When some sessions took an "on" the switch shows on, since
  the bridge merges while any has it, and a change that stopped partway reloads the list to show where each stands.
  On a To merge PR turning it on merges the PR, which moves to Merged; a refused merge puts the switch back and shows
  "Could not merge the pull request" with GitHub's explanation, or the new-commits or no-clear-answer reason. A
  failed request shows "Could not change auto-merge. Reconnect and try again.", and an answer from a session that no
  longer watches the PR says it is no longer watched.
- **Stop watching** closes the card and stops every owner session's watch at once; the row leaves at once. If the
  bridge refuses any of them the row comes back with "Could not stop watching the pull request. Reconnect and try
  again." and the list reloads. A session that started watching the PR after the stop was sent keeps it listed.
- **Agent's Work tab.** An agent's page lists the PRs that agent watches on its Work tab, open ones under "Pull
  requests" and merged ones under a folded "Merged · N", without the owner line. A row opens the same detail card as
  on the PRs tab, with the same actions (see [Sesori agents and calendar](sesori-agents-and-calendar.md)). A card
  opened while the profile's list failed to load reloads it, and waits for it before allowing a change.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Not included. |
| L2 Routine | Automated, in `bridge/sesori_tool_pr_monitor/test/`: `api/gh_cli_api_test.dart` (the poll query and its 60 s limit, page queries, not found, a GraphQL `errors` array, a missing `gh`, a timeout, unauthenticated), `repositories/pull_request_snapshot_repository_test.dart` (normalization and pagination on synthetic fixtures; reply logins' prefixed replies versus their unprefixed comments, other accounts and same-named users, readiness across polls after a reply login's reply, and Codex's review state from its summary, reviews and inline comments), `services/pull_request_activity_calculator_test.dart`, `services/pull_request_readiness_calculator_test.dart` (also the Codex hold: none without Codex, an older head until the 30-minute window, a failed review on the head lifting at once, the 3-minute quiet, an unanswered Codex thread), `services/pull_request_report_builder_test.dart` and `services/pull_request_feedback_builder_test.dart` (the ported plugin cases), `repositories/pull_request_action_repository_test.dart` (the pinned title-only squash, 409, reconciliation, the merged label, the ready label's preflight, the reply prefix and thread replies), `services/pull_request_watch_service_test.dart` (one poll for two sessions, per-watcher baselines, the quiet window, the CI hold, urgent reports, a merge stored at once while its report waits and that report sent after a restart, a reported merged watch kept unpolled across restarts and days, a bridge merge stored as auto-merged and a merge by hand not, claim lost and dropped deliveries, restart resume, an open linked work item refusing `mark_pr_ready` and holding automatic readiness with the item named in the report, Codex reviewing the head holding readiness until its window ends with nothing new on GitHub and refusing `mark_pr_ready`, a stacked PR holding readiness until its retarget, refusing `mark_pr_ready` on a fresh read or the last poll, and a stored grant on one withdrawn after a restart, archived and deleted sessions, an outage notice once per failure streak, not found ending the watch, idle reminders, the group toggle; readiness and auto-merge across watchers; the readiness grant across a restart and the user's switch merging only on a grant for the current head and base; `configure`), `repositories/pull_request_monitor_config_test.dart`, `models/pull_request_target_test.dart`, `group/pull_request_monitor_tool_group_test.dart` (argument checks, the agent's per-PR auto-merge cards, the linked-work and Codex and stacked-base refusal texts) and `services/pull_request_config_description_builder_test.dart`. Bridge app: `server/host/bridge_pull_request_linked_work_repository_impl_test.dart` (which work items hold a PR), `pull_request_watch_handlers_test.dart` (stop, auto-merge, a bad repository, the list route scoped to a profile and an empty profile refused), `session_view_service_test.dart` (watches on sessions, left out while the group or agent tools are off) and `goldens/tools_list.json`. Wire: `pull_request_watch_test.dart` in `sesori_shared` (older bridges, a merged status without `autoMerged`, unknown status and reason). App: `pull_request_watch_stage_test.dart` (each status's stage, agent reasons winning over To merge); `sesori_pull_requests_cubit_test.dart` (owner tagging and one row per owner, reloads on the changed event, a failed first load and Retry, a profile switch keeping the tab until the list loads, held groups and regrouping, merged newest first; auto-merge moving at once, serialized per PR with a newer change stopping an older one, applied to each owner session and stopping at the first refusal, shown on while any session has it, a failed merge reverted with its reason; stop leaving at once, coming back when refused, and a session that started watching meanwhile kept); `sesori_pull_requests_view_test.dart` (the groups, owner tags, folded Merged and the card from a row; an ended watch on the card; the card closing on a profile switch; Stop watching; the footer only under a non-empty list; failure alerts; a row sliding to its group once the tab is left alone; an agent's Work tab rows opening the same card; a failed refresh); `sesori_home_screen_test.dart` (the phone PRs tab staying while selected and giving way to Chat) and `desktop_sesori_screen_test.dart` (the side panel's tab showing once the profile has PRs). |
| L3 Release | Headless bridge with GitHub, on a private scratch repository with no real code and `gh` signed in: a report about 2 minutes after a comment, and at once after a failing check and after a merge; `reply_on_pr` makes its thread count as answered and the label lands with the next quiet report; `mark_pr_ready` with auto-merge squash-merges at the head with the title only and adds `automatically-merged`; a push after the mark cancels a stale merge; a restart mid-watch resumes it, and a merge during the downtime reports at once; two sessions on one PR cause one poll a minute and both get reports; archiving a session ends its watch. `configure_pr_monitor`: widening shows the card and applies on Allow, applies with no card under Approve everything, and narrowing applies at once. Live plugin, on every harness that gets the Sesori MCP, through the local test proxy: the tools are listed, `watch_pr` works, a report arrives and the agent acts on it, the skill loads where its seam is wired and `get_guide` works everywhere, and a mid-turn report steers on Claude Code and waits on Grok. Client on a headless iOS simulator, with Sesori set up and an agent watching scratch PRs: the PRs tab appearing with the first watch, its four groups, owner tags and footer, in light and dark mode; a row's card with Open on GitHub, the Auto-merge switch (a To merge PR merging and moving to Merged) and Stop watching (the row leaving); a stage change sliding the row once the tab is left alone; the same card from the agent's Work tab. |
| L4 Extended | A PR watched by both Sesori and an agent, and by two sessions of one owner: auto-merge and stop reach each session, and a refusal partway shows where each stands after the reload. |
| L5 Full | No additional coverage. |

### L3 run, 2026-11-26 (bridge, before Sesori's PRs tab)

This run used a headless bridge, an isolated home, the local test proxy and a private scratch repository with no
real code. Per-harness delivery timing is recorded in [harness capabilities](../HARNESS_CAPABILITIES.md). Its client
checks were run before the PRs tab existed, so they are not repeated here.

- **Passed, bridge:** a comment reported after 2.5 to 3 minutes (the quiet window plus the next poll); a failing
  check and a merge at the next poll, or 4 seconds after a restart for a merge while the bridge was stopped. A
  restart resumed the watch. Two, and later seven, sessions on one PR caused one GraphQL poll a minute, each
  report reaching each session once. `reply_on_pr` posted with the prefix once and `agent-ready` landed with the
  next quiet report. An agent's per-PR auto-merge showed the Allow card and removed the existing label; a mark then
  squash-merged at the head with the title as the whole message and `automatically-merged` added; a push between a
  poll and a mark got GitHub's 409, the merge was cancelled and the label removed. The group toggle, archiving,
  `configure_pr_monitor` and the idle reminder behaved as specified.
- **Passed, stacked merge (2026-12-23):** the merge code run directly, without a bridge, on a stack of two in the
  scratch repository: the upper PR was refused naming the lower one, a wrong head gave GitHub's reason, and the lower
  one merged alone in about 6 seconds with its title and label, leaving the upper one open.
- **Passed, privacy:** the `gh` token was absent from the bridge log, every `gh` argv and harness argv; `gh`'s
  errors for a rejected reply carried only stderr, without the body.
- **Passed, harnesses:** Claude Code, Codex, Pi, Oh My Pi, Grok, GitHub Copilot and OpenCode each watched, got a
  report and acted on it; the skill loaded where its seam is wired; a mid-turn report steered on Claude Code and
  waited on Grok; two OpenCode sessions in one folder each got their own report.
- **Not run:** Hermes, which did not get the Sesori MCP then.

## Exploration Guidance

Vary who watches (Sesori, an agent, both, a sub-agent and its root), when activity lands (during the quiet window,
while CI runs, mid-turn, while the bridge is stopped), and the ending (merge, close, a deleted repository, `gh`
signed out). On the app, flip the Auto-merge switch quickly several times, stop a PR while a reload lands, switch
profiles with a card open, and reconnect with the PRs tab open. Use only scratch repositories and fixture text.

## Failure Signals

- A report is duplicated, delivered to the wrong session, lost on an ordinary restart, or delayed by the quiet window
  when it should be urgent; running-CI progress produces reports.
- A PR is polled twice a minute, or a session offers `watch_pr` while its watches never poll.
- A watched PR gets `agent-ready` again after `unmark_pr_ready` at the same head, with no new commit, no
  `mark_pr_ready`, including after a bridge restart; or a check listed in `ignored_checks` still holds CI,
  readiness, withdrawal or a report.
- A PR is labelled or merged, by `mark_pr_ready` or automatically, while a blocked item linked to it has an open
  subtask; or the hold is silent: the refusal or the report's "Automatic readiness blocked by:" line does not name the
  item and its owner; or an item with no open subtask that only waits for the PR holds it.
- A failed delivery advances the baseline, or a marked reply shows as new feedback.
- A marked comment from an account that is neither the local one nor a reply login, including a user named like a
  reply login's app, counts as an answer; or an unmarked comment from a reply login does not count as feedback.
- Text the user wrote in a review of an agent's PR ("Comment", with no comment on a line) is not reported or not
  listed by `get_pr_feedback`, or the PR stays `agent-ready` or merges past it.
- A PR turns ready while a required reviewer has not approved its current head, an approval of an older head counts,
  or a watch's own `required_reviewers` does not replace the default.
- A merge is not pinned to the head, goes ahead after a poll saw the PR retargeted to another base, carries a body,
  is retried on an unchanged PR, or an unknown outcome is retried without reconciling.
- An agent turns auto-merge on for a PR where the default is off without the calling session's Allow outside Approve
  everything, or an Allow applies to a later watch of the PR or after auto-merge was set again for the watch while
  its card was open.
- Auto-merge turns on by default anywhere without the calling session's Allow outside Approve everything, an Allow
  applies after the auto-merge settings changed under its card, or a settings change alters an existing watch's
  auto-merge.
- A new watch without `auto_merge` in a repository whose own setting is off gets auto-merge from the default, for any
  case or URL form of the PR reference; `watch_pr` with `auto_merge` on an existing watch neither applies nor reports
  it; or a report, idle reminder, stop notice or status line lacks the effective auto-merge and its source.
- A failed label change hands off the PR, a resolution-only change withdraws readiness, or an idle reminder fires
  while a report waits, soon after a report, for a ready PR without auto-merge, or with reminders off.
- An open watch outlives its archived or deleted session or its retired agent, or a merged PR stays Merges automatically
  while its report waits.
- A network outage or other passing poll failure ends a watch, the outage notice repeats within one streak, polls
  that fail while the computer is offline send it, or the log gains a line for every failed poll.
- A GitHub token or the Sesori MCP token reaches logs or argv.
- The PRs tab shows another profile's PRs or a 1.x session's, shows before the profile has any, or vanishes while
  selected; a PR is listed twice for one owner.
- The Auto-merge switch settles off while a session still has it on, an older change lands after a newer one, a
  refused merge leaves the switch on, or a refusal gives no reason.
- A stopped row stays, or a refused stop leaves the row gone without an alert.
- A row jumps groups while touched or scrolled, or any PR UI shows red.

- A PR whose base is not the default branch is labelled or merged automatically, by `mark_pr_ready`, or by a merge
  retry under a grant stored before a restart; or it stays held after a retarget to the default branch.
- A PR Codex is active on is labelled or merged automatically, or by `mark_pr_ready`, before Codex finished the head
  and stayed quiet for 3 minutes, unless 30 minutes passed since the head commit; a PR without Codex is held at all;
  or a Codex hold never lifts once its window ends with nothing new on GitHub.

## Known Limitations

- After its one idle reminder, or with none while only an approval or the base is missing, an unchanged PR stays
  silent: a check that hangs, a review that never comes, or a parent that merged without its child being retargeted
  starts no report, and neither does the end of the linked work that held its readiness. A PR aimed at a long-lived
  branch counts as stacked.
- An edited review-thread comment, or a change past the first 100 reviews, threads or labels that leaves the PR's
  `updatedAt` as it was, shows up at the next full read, at most 30 minutes later.
- Codex's 30-minute review window starts at the head commit's committed date, not its push: a commit pushed long
  after it was made gets a shorter Codex hold, or none.
- Codex's summary is found among the latest 100 issue comments by creation time. On a PR with 100 or more comments
  newer than the summary, Codex counts as inactive and holds nothing, as before this hold existed.
- A merge retry under a label granted after Codex's 30-minute override does not wait for a later Codex review of
  that head to go quiet: the override already accepted the head without Codex.
- PR comments, reviews and each review thread's comments are read from the latest 100, and review requests from the first 50;
  older ones are not seen, as in the plugin this ports.
- Readiness retries and the last merge attempt live in memory; only the readiness grant is stored. After a restart
  the first poll withdraws a label whose grant names another head or base (a push or a retarget while the bridge was
  off) or that now has a failed check or a conflict. A failed auto-merge stays To merge until new activity retries it,
  but when the PR changed at all while the bridge was off, its label is withdrawn for a fresh judgment instead, so no
  retry merges past a change the bridge did not see. New feedback that arrived while it was off is otherwise not
  weighed: a label without a failed merge keeps its grant, and the user's switch can still merge. At most one extra
  idle reminder goes out.
- Whether the bridge made a merge is also held in memory: a restart between its merge and the poll that stores it
  stores the merge without the `autoMerged` flag.
- Readiness compares the base with the last poll, while GitHub merges into the PR's current base: a retarget after
  that poll and before the merge request can still merge into the new base.
- An Allow card for an agent's per-PR auto-merge still applies when that watch's auto-merge went on and back off while
  the card was open.
- Polling, not webhooks: a report waits for the next 60-second poll, and each poll costs about one GraphQL point, so
  50 watched PRs use about 3,000 of the 5,000 points an hour.
- `gh` must be on the bridge's PATH; a supervised desktop bridge gets the user's login-shell environment.
- The labels and the `<!-- sesori-reply -->` marker are fixed, and the plugin's config files are not read. Only agents change
  the settings, through `configure_pr_monitor`.
- The app shows only the open profile on the current computer, and no "checked N ago": the wire carries no poll time.
- PRs watched by a 1.x session outside a Sesori profile, or watched before Sesori was set up, show nowhere in the new
  app, so their auto-merge can't be changed or their watch stopped there (accepted 2026-12-09).
- Changing auto-merge across several sessions of one owner is best effort: a refusal partway leaves earlier sessions
  changed.
- GitHub Copilot asks its own permission before each tool that is not read-only. OpenCode gets no MCP `instructions`
  and has no skill seam, so `get_guide` is its only guide path.
- With the separate `pr-monitor` harness plugin also installed, a session has two monitors; the guide tells the agent
  to use only Sesori's tools.

## Harness Scope

The group is harness-neutral (`bridge/sesori_tool_pr_monitor`), so it covers every supporting production plugin: each
harness that gets the Sesori MCP (Claude Code, Codex, Pi, Oh My Pi, Grok, GitHub Copilot, Cursor and OpenCode 2.2.0
and newer). Delivery timing and skill seams differ per harness; see [harness capabilities](../HARNESS_CAPABILITIES.md).

## Sources

- [Sesori MCP](sesori-mcp.md) (tool groups, gating, guides, notices),
  [Sesori home and first run](sesori-home-and-first-run.md) (the phone tabs),
  [Sesori agents and calendar](sesori-agents-and-calendar.md) (an agent's Work tab) and
  [desktop cockpit shell](desktop-cockpit-shell.md) (the side panel).
- Bridge: `GhCliApi`, `PullRequestSnapshotRepository`, `PullRequestActionRepository`, `PullRequestWatchRepository`,
  `PullRequestWatchService`, `PullRequestMergeService`, `PullRequestPollListener`, `PullRequestMonitorToolGroup` and
  `pullRequestMonitorGuide` in `bridge/sesori_tool_pr_monitor`;
  [`SessionViewService`](../../bridge/app/lib/src/services/session_view_service.dart) and the handlers
  [`get_pull_request_watches_handler.dart`](../../bridge/app/lib/src/routing/get_pull_request_watches_handler.dart),
  [`stop_pull_request_watch_handler.dart`](../../bridge/app/lib/src/routing/stop_pull_request_watch_handler.dart) and
  [`set_pull_request_watch_auto_merge_handler.dart`](../../bridge/app/lib/src/routing/set_pull_request_watch_auto_merge_handler.dart);
  the wire in [`pull_request_watch.dart`](../../shared/sesori_shared/lib/src/models/sesori/pull_request_watch.dart).
- App:
  [`SesoriPullRequestsCubit`](../../client/module_core/lib/src/cubits/sesori_pull_requests/sesori_pull_requests_cubit.dart),
  `SesoriAgentsService.loadPullRequests`,
  [`sesori_pull_request.dart`](../../client/module_core/lib/src/services/models/sesori_pull_request.dart) (groups and
  order),
  [`pull_request_watch_stage.dart`](../../client/module_core/lib/src/services/models/pull_request_watch_stage.dart),
  [`PullRequestWatchApi`](../../client/module_core/lib/src/api/pull_request_watch_api.dart) and the stop and auto-merge
  calls in `SessionRepository`;
  [`sesori_pull_requests_view.dart`](../../client/module_app_ui/lib/src/features/sesori/sesori_pull_requests_view.dart),
  [`sesori_pull_request_detail.dart`](../../client/module_app_ui/lib/src/features/sesori/sesori_pull_request_detail.dart)
  and [`pull_request_watch_look.dart`](../../client/module_app_ui/lib/src/widgets/pull_request_watch_look.dart); the
  tab hosts in `client/app/lib/features/sesori/sesori_home_screen.dart` and
  `client/desktop/lib/features/sesori/desktop_sesori_side_panel.dart`.
- Tests:
  [`sesori_pull_requests_cubit_test.dart`](../../client/module_core/test/cubits/sesori_pull_requests/sesori_pull_requests_cubit_test.dart),
  [`sesori_pull_requests_view_test.dart`](../../client/module_app_ui/test/features/sesori/sesori_pull_requests_view_test.dart),
  [`pull_request_watch_handlers_test.dart`](../../bridge/app/test/bridge/routing/pull_request_watch_handlers_test.dart) and
  [`pull_request_watch_service_test.dart`](../../bridge/sesori_tool_pr_monitor/test/services/pull_request_watch_service_test.dart).
- Plan: [.plan/completed/bridge-pr-monitor/PLAN.md](../../.plan/completed/bridge-pr-monitor/PLAN.md), with the plugin
  behaviour it ports in `PR_MONITOR_SPEC.md`; Sesori pivot
  [TRACKER.md](../../.plan/completed/sesori-pivot/TRACKER.md) row 30 and
  [CLEANUP.md](../../.plan/active/sesori-1x-removal/CLEANUP.md) (the profile-less list route kept for v1.16 apps).
