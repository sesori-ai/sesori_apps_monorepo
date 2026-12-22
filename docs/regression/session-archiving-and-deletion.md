# Session Archiving And Deletion

## Capability

The bridge retires a session permanently as a read-only audit record (archive), or removes it with its transcript
and its dedicated worktree (delete). v1.16 apps call `PATCH /session/update/archive` and `DELETE /session/delete`
(compatibility; the current app sends neither), and the bridge archives and deletes on its own for 1.x
scheduled-task runs and refused creations. Sesori's own sessions, its orchestrators and agents, can never be archived
or deleted. The current app shows an archived session read-only when a 1.x session page, opened from its
notification, a handoff link or a sub-agent row, belongs to an archived session or is archived while open.

## Required Behavior

### Sesori's sessions and callers

- Archive and delete requests for an orchestrator's or an agent's session (an adopted outside session included) are
  refused with a 403 whose message reads "This session belongs to Sesori, so it can't be archived or deleted.", before
  any stop, export or cleanup. The check runs again under the session's lock, so a session Sesori took over while the
  request waited is refused too. The session, its worktree and its roster row stay.
- `create_agent_from_session` refuses an archived session ("That session is archived."), and the adoption takes the
  same session lock as archive and delete, so an archive and a takeover never interleave.
- No Sesori tool archives or deletes a session. A pull request watch whose session is archived or deleted ends on the
  pull request monitor's next poll pass, before it polls GitHub (see [Pull request monitor](pull-request-monitor.md)).
- While 1.x scheduled tasks still run (until a Sesori profile adopts them as duties), the bridge archives a
  new-session task's finished run sessions beyond the newest 5 through the unforced archive with worktree removal.
  Pinned, working, waiting and unknown-state sessions stay, and a refused cleanup keeps the session and is only
  logged. Archiving a same-session task's session makes its next run start a fresh one (see
  [Scheduled tasks](scheduled-tasks.md)).
- A creation whose first command the harness refuses as stale deletes the session it just made, forced, removing a
  project-less session's own folder, before answering with the stale-options rejection (see
  [Session creation and options](session-creation-and-options.md)).

### Archive

- Archiving is final. An archived session can never be unarchived, prompted, renamed, replied to, or otherwise mutated
  in place; those attempts get the archived read-only rejection evaluated on the session the caller named. `archived:
  false` stays accepted on the wire for v1.7.0 apps: refused for an archived session, an unchanged no-op otherwise.
  Permanent deletion stays allowed.
- Archiving durably cancels a quota-continuation observation first; if that cannot be saved, the archive fails without
  its primary action (see [Quota auto continuation](quota-auto-continuation.md)). Stored side chats stay readable, a new
  side question gets the archived rejection, and one already in flight still stores its answer (see
  [Side questions](side-questions.md)).
- An archived session, and any archived sub-agent, never counts as running or awaiting input: the bridge drops it from
  the live activity summary whatever its backend reports, and auto-approval skips its own requests (an active
  sub-agent's request under an archived root is still auto-approved). Every archive publishes a fresh summary at once,
  in every harness, and the archived session as updated. The bridge lists no pending question, permission, form or
  external action whose own session is archived, and cancels the session's pending requests in every harness where
  nothing else could answer them (see `docs/HARNESS_CAPABILITIES.md`).
- Archiving a running session stops it first, as Stop does, in every harness: its turn and the sub-agents that turn
  runs, waiting up to five seconds, then exports and archives. A background command still running counts as work here.
  An idle or already archived session is not stopped, and a sub-agent is never stopped on its own archive. A stop that
  fails, is refused or takes longer is logged and the archive still completes. A cleanup the archive would refuse is
  refused before the stop, so a refused archive leaves the session running; a forced retry stops it and archives.
- Archiving exports a versioned transcript audit record before the session flips to archived, then purges live
  history. When backend history is unavailable the export may proceed from stored content only and must say so,
  never claiming completeness it lacks. The archived session stays readable through the same history path.
- Archiving drops the session's pin, clears its per-session prompt defaults from the row and the archive snapshot, and
  keeps the transcript files sends saved under `~/.sesori/transcripts/<session id>/`. It never removes a project-less
  session's folder.
- Before archiving removes a dedicated worktree, it records the branch HEAD is on on every session row naming the
  worktree (null when detached) and pins the HEAD commit under `refs/sesori/worktrees/<path hash>`; uncommitted
  changes are not kept. A failure to record is logged and the archive goes on. While the ref exists, no new session
  takes that worktree path. Deleting the last session that names the worktree deletes the ref once its row is gone.

### Delete

- Deletion removes the session record immediately and is not recoverable. History, spilled content, side chats,
  transcript files, uploads, the archive record and the continuation record go with it (best-effort after the row; a
  logged failure leaves residue for startup reconciliation). Session retirement never deletes a Git branch.
- Deletion never depends on a reachable backend: with the plugin uninstalled, disabled or unstartable, worktree cleanup
  is Git only, the backend delete is logged and skipped, and the plugin tombstone keeps a surviving backend session from
  re-import. A reachable backend that fails the delete preserves the session for retry.
- Deleting an ACP session returns at once and never fails on the harness's account: it cancels the turn and pending
  input and forgets the session. In the background it waits up to 5 s for the turn to end, then sends `session/close`
  where the harness offers it (up to 15 s). A refusal other than "unknown session" is logged with its details. When
  the turn, a sub-agent of a session that was not closed, or an unanswered close shows that work may go on, the
  harness process ends, but only once no other session is loaded in it: an idle session can still own a background
  command that ACP does not report. Ending the process also ends the commands it started, background ones included,
  unless they detached from its process tree. A Hermes turn runs in a gateway shared with the user's own turns, so
  ending the process is not enough: unless the close ended the turn, Sesori stops that turn alone on the gateway, also
  when the session ran in an earlier bridge run, and only for sessions it started. Where it can't, it logs the reason
  and the turn runs on (see [the shared gateway](../HARNESS_CAPABILITIES.md#the-shared-hermes-gateway)). The wait has
  no limit of its own and is logged when it starts and ends. Until then the deleted session's updates are dropped and
  its permission and question requests are answered with cancel. A prompt sent while the process ends runs on the next
  one.
- Once deletion cleanup starts, the bridge suppresses session-created and session-updated events for the session and
  its persisted descendants, for the bridge lifetime after success; a failed deletion lifts it.
- `deleteSessionFolder: true` also removes the session's own scratch folder after the rows are gone, only when it is a
  direct child of `~/.sesori/scratch` spelled without `..`, no remaining session row's directory is at or under it, and
  it is a real directory rather than a link; removal never follows links. Anything else is kept and the reason logged; a
  removal failure is logged without failing the delete. An omitted flag, as apps before v1.9.2 send, keeps the folder.
- Per-harness retirement: OMP tombstone reconciliation pages its ACP catalog to exhaustion, resumes the session without
  replay, invokes `/session delete`, then closes it, proceeding for the requested id since OMP's resume answer carries
  none, and only an exhausted scan counts as not-found. Antigravity, Copilot, Grok, Hermes and DeepSeek have no
  backend delete: Sesori removes its own row, transcript and requested worktree, closes a resident session where the
  harness offers close, and keeps a plugin-scoped tombstone so an explicit import cannot resurrect it. It never mutates
  their private storage.

### Worktree cleanup

- Archive and delete request removal of a dedicated worktree through `deleteWorktree`; a session without one has
  nothing to remove. Unsafe cleanup is refused with a 409 naming its issues before any mutation, and proceeds only on a
  forced retry, which bypasses every check, the shared-worktree one included, and always removes the worktree.
- The unforced check reports, in this order: a live session sharing the worktree (alone, since it short-circuits),
  else uncommitted changes and commits on no branch, which can come together. Commits on no branch means HEAD has
  commits no local branch, tag or remote-tracking ref reaches; commits the session's stored base commit reaches do not
  count, so a detached HEAD at its base stays clean. If the check itself fails, the cleanup fails visibly.
  `branchMismatch` stays in the wire contract for v1.7.1 and older bridges; current bridges never send it.
- A fork shares its origin's worktree, so archiving or deleting either while the other is live reports the shared
  worktree. When archiving removed a worktree an archived session's fork recreates it at the same path.
- Once cleanup starts, a later visible failure can leave the worktree removed; an identical retry accepts the missing
  worktree and completes. Both flows serialize against concurrent mutations of the same session family.
- Deleting a session without running work removes the worktree first: a failed removal fails the delete, and the session
  stays usable and can be deleted again.
- Deleting a session with a running turn, sub-agent or background command checks the cleanup first (a refusal leaves the
  session and its turn alone), then stops and deletes the session and answers. Its worktree and scratch folder go in the
  background once that work ended, after 45 s at the latest. Work that outlives those 45 s gets one more pass when it
  ends, which removes a worktree folder it wrote back only on a forced delete. No prompt can start a turn in between.
- That background removal checks again and keeps the worktree when another session took it meanwhile, forced or not, or,
  on an unforced delete, when it gained uncommitted changes or commits on no branch. A kept folder or a failed removal
  shows only in the bridge log, with the path and reason. It then stays until someone deletes it by hand, as does the
  folder when the bridge stops before the removal.
- Requests keep the retired `deleteBranch` field for mixed versions; the bridge rejects `true` with a 422 before any
  mutation.

### Archived session page (current app)

- A session page shows an archived session read-only from its first frame, on phone and desktop: no composer, an
  archived notice in its place that offers the session's side chats when it has any, and the read-only pills of what
  the newest reply ran with, from options read from the bridge's cache only, never discovered (see
  [Session creation and options](session-creation-and-options.md)). Its questions, permissions, forms and external
  actions cannot be answered, and the side chat opens read-only.
- A session archived elsewhere (a v1.16 app, or a scheduled task's cleanup) while its page is open turns read-only
  without a reload in one transition: its needs-you cards fold as the composer cross-fades into the notice and pills, so
  the transcript glides once (at once under reduced motion). A request already open is dismissed.
- The cubit refuses sends, queue drains, edits, replies and Stop on an archived session, logging the refusal.

## Regression Levels

| Level | Boundary | Plugins | Platforms | Added coverage |
|---|---|---|---|---|
| L1 Smoke | Headless bridge | Representative | Release-target bridge host | A session archives, stays readable and refuses a later prompt and side question while its side chats still list; archiving or deleting an orchestrator's session answers 403 with the Sesori message and leaves it intact. |
| L2 Routine | Automated; headless bridge | Representative | Release-target bridge host | Bridge tests: lifecycle (stop before the flip, archive despite a failed or silent stop, running left when cleanup is refused, Sesori refusal), delete and archive handlers (403, 409 issues, 422 `deleteBranch`, scratch folder rules, files removed before the session when idle and after its work ended when running, a stuck turn, a worktree changed or taken meanwhile), `git_cli_api_test` commits on no branch with a real repository, kept HEAD ref surviving `gc --prune=now`, archived activity and pending requests, PR watches ending on archive and delete. Headless: deletion purges history, side chats and the archive record with a simulated purge failure recovered at startup; export and purge as a pair with honest completeness; a close-capable ACP session orders cancel, settle and close; a stalled turn is deleted at once and its harness process ends only after the last other loaded session is gone; a deleted session whose close failed or is unanswered stays deleted after a restart. |
| L3 Release | Headless bridge; client end to end | Every supporting production plugin | Release-target bridge host; headless iOS simulator | Through the routes as a v1.16 app calls them: archive and delete with and without a dedicated worktree, a dirty-worktree refusal forced through, a shared-worktree refusal, branch kept, a project-less session's folder removed on delete and kept for a live fork. On the simulator, a 1.x session page open while the bridge archives it turns read-only in place with its pills and notice; an archived session's page opened from a handoff link is read-only from its first frame. |
| L4 Extended | Relay integration; live plugin | Every supporting production plugin | Release-target bridge host | Archive or delete with a live turn, pending requests or a stopped plugin; competing archive, delete, takeover and mutation on one family; a second client observing the archive; bridge restart between export and flip; Antigravity, Copilot and Grok tombstones surviving restart and explicit re-import. |
| L5 Full | Headless bridge; packaged or external | Every supporting production plugin | Release-target bridge host | Unreadable or version-mismatched audit records, failed export, startup reconciliation, missing worktrees, dirty or diverged repositories; a released v1.16 app archiving, deleting and seeing the Sesori refusal against the current bridge. |

## Exploration Guidance

Vary session shape: plain, a dedicated worktree, a worktree shared with a live fork, a family with children, a
project-less session, and a session one profile adopted with `create_agent_from_session`. Vary the state at
retirement: idle, mid-turn, a background command running, awaiting a request, or with its plugin stopped. Alternate
archive-then-delete with direct deletion, and race an archive against a takeover of the same session. For the archived
page, archive with the page open, with a question card showing and with a side chat open. Delete disposable sessions
and remove leftover test worktrees and branches after the asserted cleanup.

## Failure Signals

- An orchestrator's or agent's session is archived, deleted, stopped or exported, or its refusal is not a 403 with
  the Sesori message.
- An archived session accepts a non-deletion mutation, becomes unarchived, counts as running or awaiting input, keeps
  a pending request listed or open where archive cancels it, or stops auto-approval of an active sub-agent's request.
- Archiving a running session archives it before the stop is attempted, leaves its turn working, stops an idle
  session, or hangs on a stop that never answers.
- An audit record is missing or unreadable, history is purged without a durable record, a partial export is recorded
  as complete, or an archived snapshot keeps live prompt defaults.
- Unsafe cleanup proceeds without force, a refusal omits its issues, a worktree or branch nobody asked to remove goes,
  partial cleanup reports success, or an unforced cleanup removes a detached HEAD with unreachable commits.
- Folder removal touches anything but a direct child of the scratch root that no other session uses, follows a link,
  or happens on archive.
- A deleted session reappears through a late backend event or an explicit import, or a tombstoned harness's private
  files are deleted.
- A PR watch keeps polling for an archived or deleted session.
- An archived session's page shows a composer, an answerable request card, a caret on its pills, or discovers options;
  an archive landing while the page is open needs a reload or jumps the transcript.

## Known Limitations

- The current app cannot archive or delete; a 1.x session can be retired only from a v1.16 app (accepted with the
  pivot). No route retires Sesori's own sessions; the bridge owns their lifetime.
- The archive-time stop is the bridge's half of Stop. OpenCode v1's stop reaches direct children only, so a v1
  background grandchild keeps running under an archived root (see `docs/HARNESS_CAPABILITIES.md`).
- A stop is not undone when the archive fails after it: a cleanup refusal that only appears once the stopped turn
  changed the worktree, or a failed export, leaves the session listed, stopped and not archived.
- Exporting stale history may start the bound plugin for one final backfill. History purge failures after archive or
  deletion are left to startup reconciliation.
- Commits left behind by checking out away from them before archiving are not detected; only the current HEAD is
  inspected. They stay recoverable with `git fsck` until garbage collection.
- v1.9.1 and older apps cannot parse the commits-on-no-branch issue and show a generic failure; the worktree is kept.
- Harnesses without a backend delete (Antigravity, Copilot, Grok, Hermes, DeepSeek) keep their own upstream rows after
  local deletion; Sesori's tombstone only prevents re-import.

## Sources

- Bridge: `bridge/app/lib/src/services/session_lifecycle_service.dart`, `session_deletion_service.dart`,
  `sesori_session_protected_exception.dart`, `archived_session_validator.dart`, `worktree_service.dart`,
  `scheduled_task_run_service.dart`, `sesori_agent_service.dart`, `outside_session_service.dart`;
  `bridge/app/lib/src/routing/update_session_archive_status_handler.dart` and `delete_session_handler.dart`;
  `bridge/sesori_tool_pr_monitor/lib/src/services/pull_request_watch_service.dart`;
  `shared/sesori_shared/lib/src/models/sesori/update_session_archive_request.dart` and `delete_session_request.dart`.
- Bridge tests: `session_lifecycle_service_test`, `delete_session_handler_test`,
  `update_session_archive_status_handler_test`, `scratch_repository_test`, `session_repository_test` (archived
  activity), `orchestrator_emit_bridge_event_test`, `pending_interaction_support_test`, `git_cli_api_test`,
  `pull_request_watch_service_test`, OpenCode `v2_service_writes_test`, Codex `codex_plugin_write_path_test`, ACP
  `acp_plugin_activity_test` and `acp_step5_policy_test`, Pi `pi_plugin_impl_test`.
- Client: `client/module_core/lib/src/cubits/session_detail/session_detail_cubit.dart` and `session_detail_state.dart`,
  `client/module_core/lib/src/services/session_detail_load_service.dart`,
  `client/module_app_ui/lib/src/features/session_detail/widgets/session_detail_loaded_view.dart`,
  `session_detail_body.dart` and `session_detail_scaffold_sections.dart`; tests `session_detail_body_test`,
  `desktop_session_detail_screen_test`, `session_detail_cubit_test`, `side_chat_cubit_test`.
- Plans: `.plan/completed/sesori-pivot/TRACKER.md` rows 25 and 30, `.plan/active/sesori-1x-removal/CLEANUP.md`.
