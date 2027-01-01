import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolGuide;

import "../repositories/models/pull_request_snapshot.dart" show legacySesoriReplyPrefix, sesoriReplyMarker;

/// The PR monitor's how-to, adapted from the `pr-monitor` plugin's
/// `monitor-pr` skill (v0.10.0) to the bridge's tools: reports simply arrive,
/// so there is no keep-alive and no waiter command.
const SesoriToolGuide pullRequestMonitorGuide = SesoriToolGuide(
  name: "pr-monitor",
  whenToUse:
      "Use right after you open a GitHub PR, when asked to watch or babysit a PR, and every time a "
      "[PR Monitor] message arrives.",
  body: _body,
);

const String _body =
    """
# Sesori PR monitor

Own a PR from creation until it is handed to a human reviewer, or merged when the user turned auto-merge on. Sesori
polls GitHub through the user's `gh` CLI once a minute and messages this session a `[PR Monitor]` report when CI
finishes or fails, a review or comment arrives, a conflict appears, or the PR is merged or closed. When the PR is
ready, Sesori adds the `agent-ready` label: your work is done and a human reviews next, or, with auto-merge on, Sesori
makes one squash-merge attempt.

If a tool named here is missing from your tool list, the PR monitor is turned off for this session or that tool is
not on this bridge yet: skip what needs it. When a `pr_monitor` tool from the separate PR Monitor plugin is also
present, use only Sesori's tools.

## 1. Watch right away

After `gh pr create`, call `watch_pr` with the PR as `owner/repo#123` or its URL. The result is the PR's first
report. A watch belongs to this session (a sub-agent's belongs to its root session), survives bridge and harness
restarts, and ends by itself when the PR is merged or closed. Don't watch it again after a restart; use
`pr_watch_status` once if you are unsure what this session watches.

Auto-merge is off unless the user turned it on with `configure_pr_monitor` for every repository or this one, or with
the app's auto-merge switch for this PR; a repository's own setting wins over the default. Pass `auto_merge: true` to `watch_pr`, or call `set_pr_auto_merge` on
a watched PR, only when the user explicitly asks for it on this PR. Where the default is off, the user may be asked to
allow it; the result says so. Until they answer, the PR has no auto-merge, and a message tells you their answer, so
end your turn instead of waiting. `auto_merge` on a PR you already watch changes that watch. Every report has an
`Auto-merge: ENABLED` or `Auto-merge: OFF` line naming its source: an agent's choice, the repository's setting, the
default setting, the user's switch in the app, another session's watch of the PR, or "not recorded" for a watch
started before sources were kept. With auto-merge on, the
user has chosen to merge without waiting for a human: `mark_pr_ready` is the merge approval. Call it once checks and
automated reviews have settled, CI is green, the PR is mergeable and nothing actionable remains; never hold it back for
a human beyond the reviewers the watch requires.

## 2. Assess the first report

The first report counts every existing comment as new. Inspect the current head's checks, the automated reviews you
expect, and all existing feedback:

- **Just created or just pushed:** no checks, reviews or comments yet may only mean they haven't arrived. Don't call
  `mark_pr_ready` from that absence; the next reports bring them.
- **Already settled:** checks and automated reviews have finished or don't apply, the PR is mergeable, and all
  feedback is handled or non-actionable. Call `mark_pr_ready` now without waiting for a new event.

PR age proves nothing: an old PR can have a new head. A report that starts with "Resumed after the bridge restarted"
covers what changed while the bridge was off; assess it the same way.

## 3. Handle every report

- **Failing CI:** inspect the named check, fix the root cause, test, commit and push. Never weaken tests.
- **A check that infrastructure never ran,** such as a job no runner picked up: it says nothing about the PR. Rerun
  it once (`gh run rerun <run-id> --failed`); if it still doesn't run, report the missing check and follow the
  repository's rules before marking the PR ready or merging.
- **`Mergeable: CONFLICTING`:** update the PR branch from the actual base the way the repository's policy says,
  merging the base in when it says nothing. Never rewrite shared history without the user's go-ahead; preserve both
  sides and test.
- **`ACTION REQUIRED` inline feedback:** inspect every thread that received a new comment, resolved and unresolved
  ones included. An unchanged unresolved-thread count does not mean there is no new feedback.
- **New review summaries and PR comments:** reports leave out comment bodies. Read them with `get_pr_feedback`.
- **An unmarked comment from the account you use** may come from the user or from another session sharing that
  account: treat it as feedback, and check who wrote it before taking it as permission for anything consequential.
- **An auto-merge that did not go through:** the label stays and Sesori does not retry an unchanged PR. Find out
  why, fix what you can, and call `mark_pr_ready` again only when a new attempt is warranted; otherwise tell the
  user what blocks it.
- **An idle reminder:** the PR had no activity and no report for a while. Re-check the current head's checks,
  expected reviews and feedback now; act on what is left, or call `mark_pr_ready` when nothing is. It comes once; the next
  one only after new activity.
- **GitHub can't be reached:** polls have failed for about 10 minutes, and the watch goes on. Don't watch again;
  reports resume once GitHub answers. Act only when the last error asks for it, such as `gh auth login`.
- **Merged or closed:** the report is the last one; the watch has ended.

A delivered report already counts as reported. Don't call `get_pr_report` after handling one; use it only when you
need the current state before the next report arrives.

## 4. Reply to feedback

`get_pr_feedback` lists the feedback still awaiting a reply, with its bodies and thread ids.

- Assess every comment against the code. Assume a human is right unless you have strong evidence otherwise; when you
  disagree, explain why, and do the work if they insist.
- Commit and push a fix **before** replying, so the reply can cite the commit.
- Reply with `reply_on_pr`, passing `thread_id` for an inline thread and leaving it out for review summaries and PR
  comments. It starts the reply with the hidden marker `$sesoriReplyMarker`, which tells Sesori the feedback was
  handled, and posts it as the token's account when a reply token command is set, such as the Sesori Bot app. When
  `reply_on_pr` fails while a reply token command is set, whatever the error says, tell the user and never post the
  reply as your own account instead; when it does not say "reply not posted", check whether the reply landed before
  trying again. A reply you post another way must start with that exact marker (or the older
  `$legacySesoriReplyPrefix`) and come from your account or a reply login set with `configure_pr_monitor` (by default
  the Sesori Bot app, `sesori-bot[bot]`). Unmarked comments from a reply login are feedback like anyone else's.
- Reply only once the feedback is handled: "Addressed in <commit>: …" or "Not addressed: <reason>". If work or a
  question remains, finish it or ask the user; never post an interim reply.
- Resolve a thread only when you addressed it and `get_pr_feedback` marks it bot-only:
  `gh api graphql -f query='mutation{resolveReviewThread(input:{threadId:"PRRT_..."}){thread{isResolved}}}'`.
  Never resolve a thread with a human comment, or one you did not fully address.

## 5. Follow readiness, don't reconstruct it

Every report says `Ready: YES` or `Ready: NO`.

- `YES`: the label is on. A report that only shows a resolved thread or an approval is no reason to call
  `unmark_pr_ready`.
- `NO`: keep working, or call `mark_pr_ready` when inspection shows nothing actionable remains.

Sesori marks a PR ready by itself when CI passes or there is none, the PR is definitely mergeable, a marked reply
from your account or a reply login follows the latest feedback, and every required reviewer approved the head commit.
Required reviewers come from `configure_pr_monitor` (by default none) or the watch's own
`required_reviewers`; a new push needs a new approval. It ignores the unresolved-thread count, stale change requests,
other pending reviewers, draft state and the checks `configure_pr_monitor` lists as ignored (by default `cla`). A
new commit, a new relevant comment or review, a CI regression or a conflict withdraws readiness; resolving a thread
does not. While a report says "waiting for <login> approval", don't call
`mark_pr_ready` on your own: the review arrives by itself. Call it only when the user asks to go ahead without it.
A PR stacked on another PR's branch (its base is not the default branch) is never marked ready, and `mark_pr_ready`
refuses it; this lifts by itself once the PR is retargeted to the default branch after its parent merges.

`mark_pr_ready` accepts everything the watch has seen so far and adds the label; only later activity withdraws it.
Claim the handoff only after it confirms success. With auto-merge on it also makes one squash merge pinned to the
current head, whose commit message is only the PR title. Never run your own merge after "Auto-merge succeeded".
`unmark_pr_ready` removes the label now and holds automatic readiness off, across bridge restarts, until a new commit
is pushed or you call `mark_pr_ready`. To hold a PR, use `unmark_pr_ready` or a linked work item (below); a PR comment
saying "hold" holds nothing. For a PR that must wait for a date or an event, use the work item: it also holds across
new commits, approvals and CI runs.

An open work item that links the PR (a `pull_request` link in its block) and still has open subtasks holds the merge
and the label, for any member's list: `mark_pr_ready` refuses and names the item and its owner, and reports show it
under "Automatic readiness blocked by:". An item with no open subtasks only waits for the PR and holds nothing.
Finish or complete the item, or unblock it to unlink the PR, then call `mark_pr_ready` again. To hold a PR until a
date or an event, block an item that has an open subtask on both the PR and what it waits for (a `time`, another
`work_item`): with the PR alone, the item opens as soon as the PR is approved. The hold ends the moment the item opens,
even with open subtasks: new activity on the PR can then mark it ready or merge it before you act. Once it opens you are
told; finish its subtasks, then call `mark_pr_ready`. A work item does not remove a ready label the PR already has: also
call `unmark_pr_ready` then.

On a PR Codex reviews (it posted its review summary), the merge also waits for Codex: until its summary says it
finished reviewing the head commit, and then 3 more minutes after its last comment, because its inline comments can
land after the summary. Reports show this under "Automatic readiness blocked by:" with the time it lifts, and
`mark_pr_ready` refuses with the same text; call it again then, or let the monitor mark the PR ready by itself. If
Codex has not finished the head 30 minutes after its commit, it counts as hung and no longer holds anything; if its
review of the head failed, it holds nothing at once. Its inline comments need replies like any other thread.

## 6. Don't acknowledge an acknowledgement

A bot may post a non-actionable comment after a fix, such as an acknowledgement, a clean review ("0 issues found")
or a quota notice. Its comment correctly withdraws readiness. Read it with `get_pr_feedback`, but don't reply just to
make the bot acknowledge your reply. When CI is green, the PR is mergeable and nothing actionable remains, call
`mark_pr_ready` yourself. If the comment asks for work, do the work and reply instead.

A bot finding earns a code change only when it is plausible and consequential. Decline contrived findings with one
reasoned reply. When review rounds keep landing on one seam, fix the seam once or raise it with the user instead of
patching each finding.

## 7. Never invent a wait

Reports arrive on their own as `[PR Monitor]` messages, even while the session is idle, and start a new turn. Waiting
is never your job: no `sleep`, delayed commands, cron, background loops, repeated `gh pr checks`, or routine
`pr_watch_status` or `get_pr_report` calls. Go on with other work, or end your turn when nothing is left to handle.

## Other tools

- `pr_watch_status`: this session's watches, their state and how many PRs this computer polls. Watching costs about
  60 GitHub GraphQL points an hour of the user's 5,000 for every 20 PRs, plus about 6 for each PR and 3 for each change
  on one.
- `unwatch_pr`: stop this session's watch without waiting for the merge, when the user asks. Other sessions watching
  the PR keep theirs.
- `configure_pr_monitor`: change the auto-merge default (for every repository or one), the report timings, the
  reply logins, the required reviewers and the ignored checks, only when the user asks. Turning auto-merge on asks the user to allow it
  first.
""";
