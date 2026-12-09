# Session Archiving And Deletion

> Sesori pivot step 25 removed archive, unarchive and delete in the session list, and the Archived screen from the app. Still current: archiving a sent source from send-to-session, and the bridge's routes, which v1.16 apps still call. Step 32 rewrites this document; until then, treat the removed app behaviour described here as 1.x only.

## Capability

A session can be retired permanently as a read-only audit record, or removed
entirely along with its transcript and its dedicated worktree.

## Required Behavior

- Archiving durably cancels a quota-continuation observation before the archive
  proceeds. If that cancellation cannot be saved, archiving fails without
  performing the primary action. Archived/read-only chat surfaces expose no
  continuation controls. Deleting the session removes its continuation record
  through the session foreign key. See
  [Quota auto continuation](quota-auto-continuation.md) for action races and
  cancellation-failure coverage.
- A session's stored side chats stay when it is archived, and a new side
  question on it gets the archived read-only rejection. A side question
  already in flight when the session is archived still stores its answer.
  Deleting the session deletes its side chats through the session foreign key.
- The bridge archives a new-session scheduled task's finished run sessions beyond the newest 5 through this
  same unforced archive with worktree removal. Pinned, working, waiting and unknown-state sessions stay, and a
  refused cleanup (uncommitted work) keeps the session and is only logged. Archiving a same-session task's
  session makes its next run start a fresh one. See [Scheduled tasks](scheduled-tasks.md).

- Archiving is final. An archived session can never be unarchived, prompted,
  renamed, replied to, or otherwise mutated in place; those attempts receive the
  same archived read-only rejection evaluated on the session the caller named.
  Permanent deletion remains allowed.
- An archived session never counts as running or awaiting input. The bridge drops it, and any archived
  sub-agent, from the live activity summary whatever its backend still reports, so it lights no project badge
  or needs-you mark, never lists as Running, and auto-approval skips its own requests (an active sub-agent's
  request still gets auto-approved under an archived root). Every archive publishes a fresh
  summary at once, in every harness, and the archived session itself as updated. Another device therefore
  sees the archive live: the session leaves its active lists, and an open session page turns read-only without
  a reload, in one transition: its needs-you cards fold as its composer cross-fades into the read-only pills and
  the archived notice fades in, so the transcript glides down once rather than jumping (at once under reduced
  motion). The bridge also lists no pending question, permission, form or external
  action whose own session is archived, since none can be answered. Archiving also cancels the session's own
  pending requests in every harness where nothing else could answer them (see
  `docs/HARNESS_CAPABILITIES.md`).
- Archiving a running session stops it first, the way Stop does, in every harness: the bridge stops its turn
  and the sub-agents that turn runs, waits up to five seconds, then exports and archives, so no turn keeps
  working unseen or waits on input nobody can give. Running is the Running filter's rule (the main agent
  works, the session waits to retry, or a sub-agent runs); a background command
  still running also counts as work for archive-stop, though not for the Running
  filter; an idle or already archived session is not stopped,
  and a sub-agent session is never stopped on its own archive. A stop that fails, is refused or takes longer is
  logged and the archive still completes and never hangs; the backend may then finish its cancel unseen, while
  the archived session stays out of activity and its own pending requests are cancelled as above. A worktree
  cleanup the archive would refuse is refused before the stop, so a refused archive leaves the session
  running; a forced retry stops it and archives.
- Archiving exports a versioned transcript audit record before the session flips
  to archived, then purges live history for it. When backend history is
  unavailable the export may proceed from stored content only and must record
  that honestly, never claiming completeness it lacks. The archived session
  stays readable through the same history path, served from that record.
- On the phone and the desktop alike, Archive asks nothing for an idle session: the session leaves its lists
  at once, the desktop sidebar included, and an Archived alert offers Undo for five seconds. Nothing reaches
  the bridge until that window closes, so Undo simply brings the session back. Archiving another session, or
  the window ending, sends the archive; quitting inside the window sends nothing. The window belongs to the
  app shell, not to a page, so leaving the page it started on neither cancels nor loses the
  archive. Only a running or pinned session is confirmed first, and confirming starts the same archive with
  its Undo. A running session's question says archiving stops it. A pinned session's question, "Archive a
  pinned session?", says the session is pinned and that archiving drops the pin, and offers a destructive
  Archive and Cancel; a running pinned session gets that one question, which also says archiving stops it.
  The phone's swipe pill, full swipe and row menu, both detail menus and the desktop list all archive this
  way; a full swipe that asks springs its row back while the question is open, so Cancel leaves it in place.
- A send into another session can archive its source (see [Session sending](session-sending.md)). With the
  send sheet's archive switch on, the source enters the same Undo window once the target accepts the handoff,
  removing its dedicated worktree as Archive does. The sent alert carries both Open and Undo for the five
  seconds. A pinned source is asked about in the send sheet before anything is sent, and the archive after
  the send asks nothing more. A send that fails archives nothing.
- Neither shell ever asks whether the worktree survives, and no menu, checkbox or button offers to keep it.
  Archive and Delete both request removal of a dedicated worktree, and send no worktree request for a session
  that has none. The bridge's cleanup refusal is the only thing that protects unfinished work.
- When the bridge refuses the cleanup over work the user owns — uncommitted changes in the worktree, commits
  on no branch ("Commits on no branch would be lost"), or, from v1.7.1 and older bridges only, a branch other
  than the expected one — a modal (a sheet on touch, a dialog on pointer) names those issues and offers exactly
  two ways out: Cancel, which is also what dismissing it or Escape gives and which leaves the session in its
  lists, or a destructive Delete anyway that retries the same operation with force, so the worktree and the
  work inside it are really removed. That modal is the confirmation; nothing asks again. A forced archive
  commits at once with no further Undo.
- When a live session sharing the worktree is the only issue, nothing is asked. The app retries at once
  without worktree cleanup, so the session is archived or deleted while the other session keeps its
  worktree, and says so once through the ordinary alert surface rather than a modal. A shared worktree
  reported together with any of the issues above is treated as the refusal above, because forcing there
  would remove a worktree another session is still using.
- A fork shares its origin's worktree, so archiving or deleting either one while the other is live takes the
  shared-worktree path above. An archived session can still be forked on the bridge (see
  session-edit-and-fork.md); the fork is a live session in the same worktree. When archiving removed that worktree,
  the fork recreates it at the same path; the archived origin is no sharer, so archiving or deleting the fork with worktree
  removal removes it again.
- Before archiving removes a dedicated worktree, it records where HEAD stood: the branch it is on goes on every
  session row naming the worktree (null for a detached HEAD), and the HEAD commit is pinned under
  `refs/sesori/worktrees/<path hash>` so garbage collection keeps detached commits. Uncommitted changes are not kept.
  A failure to record is logged and the archive goes on. While the ref exists, a new session never takes that worktree
  path, so a later archive cannot overwrite what an archived session kept. Deleting the last session that names the worktree deletes
  the ref once its row is gone, so a deletion the backend refuses keeps it; deleting one while another session, archived or
  not, still names it keeps the ref.
- Desktop Delete asks in a dialog titled with the session's name; Esc cancels and no button is a keyboard
  default, so Return never deletes. The phone keeps its delete sheet. Either confirmation states plainly
  that a dedicated worktree will be deleted and its branch kept, and, for a pinned session, that it is pinned.
- Deleting a "No project" session, from any entry point, adds to that confirmation that its folder and every file
  in it are deleted too, unless a fork of it still uses the folder (the bridge then keeps it, so the app needs no
  fork lookup), and only then sends `deleteSessionFolder: true` (also on a forced retry). Deleting any other session
  sends `false` and adds no such sentence.
- Deletion removes the session record immediately and is destructive and not
  recoverable. History, spilled content, and the archive record are purged
  best-effort after row deletion; a logged failure leaves residue for startup
  reconciliation. Worktree cleanup happens whenever the session has one; unsafe
  cleanup is refused with its issues and proceeds only on a forced retry.
  Session retirement never deletes a Git branch.
- Transcript files that sends saved for a session under `~/.sesori/transcripts/<session id>/` live as long
  as that session. Deleting it, or a family it belongs to, removes them best-effort with its uploads; a
  logged failure leaves only the files. Archiving keeps them, because the archived session stays readable
  and its handoff card still names the file.
- Deletion never depends on a reachable backend. A session whose plugin is
  uninstalled, disabled, or unstartable still deletes: worktree cleanup is Git
  only, the unreachable backend delete is logged and skipped, and the plugin
  tombstone keeps a surviving backend session from being re-imported. A backend
  that is reachable but fails the delete still preserves the session for retry.
- Per-session prompt defaults are live composer cache, not audit data. Archiving
  clears them from the session row and omits them from the archive snapshot;
  deletion removes them with the row. The separate last-successful New Session
  preference is plugin-scoped and survives retiring any individual session.
- Archiving drops the session's pin on the bridge, so no archived session is
  pinned.
- Once deletion cleanup starts, the bridge suppresses session-created and
  session-updated events for the named session and its persisted descendants.
  Suppression remains for the bridge lifetime after success and is removed if
  deletion fails, so late or already-queued backend events cannot re-add a
  deleted session to a client.
- For a backend that advertises session close, deleting an active session first
  cancels its turn and pending input, waits within a bounded deadline for that
  session to settle, then closes it before local plugin state is removed. A
  timeout or close failure remains observable and leaves local state retryable.
- OMP tombstone reconciliation pages its ACP catalog to exhaustion, resumes the
  matching session without replay, invokes `/session delete`, then closes it.
  OMP's resume answer carries no session id (18.15.0), so cleanup proceeds for
  the requested id and stops only when an answer echoes a different one.
  A bounded but truncated scan uses OMP's global-ID resume fallback; only an
  exhausted scan is treated as idempotent not-found.
- Antigravity does not advertise standard session close in the pinned runtime. Sesori deletion removes its own row,
  transcript and requested worktree state, then retains the plugin-scoped tombstone so the isolated profile's surviving
  Google conversation cannot be re-imported. It never mutates private conversation, SQLite, brain or profile files.
- GitHub Copilot exposes standard `session/close` but no delete/archive RPC.
  Deletion cancels and closes a resident session when possible, purges Sesori's
  row and transcript, and retains the plugin-scoped tombstone so a later explicit
  ACP import cannot resurrect the retained upstream row. Sesori never deletes
  files from Copilot's normal configuration home.
- Grok likewise exposes standard `session/close` but no delete/archive RPC.
  Active deletion orders cancel, settlement, and close before purging Sesori's
  row, transcript, and requested worktree state. A plugin-scoped tombstone keeps
  the retained upstream Grok row from explicit re-import, and Sesori never scans
  or deletes Grok's private local storage.
- Cleanup safety rejection happens before mutation. Once cleanup starts, a later
  visible failure can leave the worktree already removed; an identical retry
  accepts that missing worktree and completes session retirement. The session is
  deleted only after cleanup succeeds, and both flows serialize against
  concurrent mutations of the same session family.
- The unforced safety check reports commits on no branch when the worktree's HEAD has commits that no local
  branch, tag or remote-tracking ref reaches. When the session stored its base commit, commits that base reaches
  do not count, so a detached HEAD still at its base stays clean even after the base branch is rewritten; an
  older session without one gets no such exclusion. A HEAD on a branch is reached by that branch, so the check
  never fires for it. If this check itself fails, the cleanup fails visibly rather than passing.
- Published requests retain the retired `deleteBranch` field for mixed-version
  compatibility. New clients always send `false`, and new bridges explicitly
  reject `true` before mutation so old clients cannot mistake unperformed branch
  cleanup for success.
- A delete request with `deleteSessionFolder: true` also removes the deleted
  session's own scratch folder, after the session rows are gone and without
  holding the family lock. The bridge removes the folder only when it is a
  direct child of `~/.sesori/scratch` spelled without `..`, no remaining session
  row's directory is at or under it, and it is a real directory rather than a
  link; the removal never follows links inside it. Any other path is kept and
  the reason is logged, and a removal failure is logged with the path without
  failing the delete. An omitted flag, as older apps send, keeps the folder.
  Archiving never removes it.
- Clients present archiving as permanent, hide mutation affordances there, and
  list archived sessions. Archived row menus omit Rename and Archive but retain
  permanent Delete and read-state actions.
- Mobile shows archived sessions on one page (`/archived-sessions`)
  that lists every listed project's archives, newest first by archive time, under
  date headings. Each row names its project unless the shared project filter
  narrows the list to one project. Settings' Archived sessions row, after
  Projects in the Bridge section and disabled offline, pushes the page over
  Settings like its other pages, with Back and no close button, under the home's filter through the same filter
  the all-projects lists share; it adds no second filter. The live
  list remains active-only. The page has a search field, no new-session button
  and no bottom floating navigation. With nothing
  archived it shows the archive artwork and “No archived sessions”, but only once
  the project list has loaded and the page's first archived page has answered,
  so a session archived since the home loaded never flashes the empty state: until
  then the page shows a skeleton, which hands off to the rows or the empty state
  as the home's does ([projects and sessions](projects-and-sessions.md)), a failed
  project list shows its error with Retry, and a disconnected computer shows the
  same setup or offline page as the home. Archived sessions that fail to load show
  the one "Couldn’t load sessions" row with Retry instead of the empty state. The
  page owns its own archived list, read fresh from the bridge each time it opens
  because the bridge publishes no event on archive: most recently archived first,
  200 at a time, with the home's loader row and Retry while older archives follow
  (on a bridge without session pages, every project's archives at once).
  Pull-to-refresh reloads the projects and the loaded archives with a success or
  failure alert. Swipe and menu
  actions run on a per-row action cubit; a deleted row leaves when the bridge's
  `session.deleted` event arrives.
- Desktop shows the same list as a main-pane page (`/archived-sessions`), opened over the current page from the
  sidebar's Archived sessions row under Search or from the command palette. It uses the sidebar's shared filter,
  the archive empty state and no artwork. Its rows open the ordinary session page read-only over it, Delete asks
  in the desktop dialog, and its close returns to the page it opened over, or home when reached directly (see
  `desktop-cockpit-shell.md`). While the computer is disconnected it lists nothing.
- Archived detail (`/archived-sessions/<projectId>/<sessionId>`) is read-only
  from its first frame. In the composer's place it
  shows what the newest agent reply ran with as read-only pills (see
  [Session creation and options](session-creation-and-options.md)), from options
  read from the bridge's cache only, never discovered. Back, the edge swipe and
  system Back return to the retained archive list; the list's own Back leaves the
  whole flow for its original opener, preserving its list/scroll and draft. Back remains
  available during loading and errors, including related-session audit navigation.
  Direct archive entry falls back to the home from the list's Back and leaves the
  project filter as it was. A covered live detail stops declaring its session viewed, so new output
  stays unread; leaving the flow reasserts the retained loaded detail. Incoming
  questions, permissions and notices from the covered detail do not interrupt
  archive browsing.
- Mobile and desktop detail activity share one visibility rule: the top route
  must match the expected normal or archived detail kind and the nearest detail
  page must be current. A pushed same-kind child, root Settings/Harness settings,
  or archive flow suppresses the retained detail's viewed declaration and
  activity analytics. Late loads and refreshes while covered do not mark output
  seen. Returning reasserts only a loaded retained detail, preserving its draft;
  app background/resume handling remains owned by the existing cubit and analytics
  listener. Disposing the detail releases the owner's route and analytics listeners.
- Deletion completed in the archive flow returns to its archive list only when
  the currently open audit record is the deleted session. Stale or
  unrelated completions leave navigation unchanged; the list's Back still restores the opener.
- The phone's delete confirmation sheet identifies the action, names the worktree
  loss only when a dedicated worktree exists, and keeps its confirm action
  visually destructive. Cancelling deletes nothing.
- After successful deletion, mobile and desktop leave the deleted session's
  current detail route for the home. Deleting another session, or
  completing deletion after navigation to another session, does not change the
  current route. The callback also works from list contexts without a
  route-local `GoRouterState`.

- Sesori's own sessions (its orchestrator and its agents) cannot be archived or
  deleted: current archive and delete requests (`deleteBranch: false`) refuse them with a 403 whose message
  says the session belongs to Sesori, before any cleanup runs. The session, its
  worktree and its row stay.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Headless bridge, one representative plugin: a session archives, stays readable, and refuses a later non-deletion mutation, including a new side question, while its stored side chats still list. |
| L2 Routine | Headless bridge, representative: deletion removes the session immediately and purges its history, side chats and archive record, with a simulated purge failure logged and recovered by startup reconciliation; export and purge observed as a pair with honest completeness; cleanup rejection issues reported without deleting anything; archive keeps a removed worktree's HEAD and branch before removal and goes on when it cannot, and deleting the last session naming the worktree releases the pin (a real-git test recreates a pinned detached HEAD after `gc --prune=now`); a running session stopped before the flip, still archived when its stop fails or never answers, and left running when its worktree cleanup is refused; a close-capable ACP session orders cancel, settlement, and close, while timeout preserves retryable state. Copilot and Grok additionally retain upstream history but their exhausted explicit re-import honors the local tombstone. |
| L3 Release | Client end to end on the release-target client platform, every supporting production plugin: archive from the session list, read-only detail and archived listing, delete of a session with and without a dedicated worktree, a dirty-worktree refusal forced through from the modal, a shared-worktree refusal retried silently, branch retained. Deleting a "No project" session warns that its folder goes too and removes it; delete one that has a live fork and check its folder stays for the fork. |
| L4 Extended | Relay integration, every supporting production plugin: archive or delete with a live turn, pending requests, or a stopped plugin; competing archive/delete/mutation on one family; a second client observing retirement; shared worktree and forced retry; bridge restart between export and flip. |
| L5 Full | Headless bridge for unreadable or version-mismatched audit records, failed export, startup reconciliation, missing worktrees, and dirty or diverged repositories; packaged or external for released-client unarchive intent. Every supporting production plugin where backend export participates. |

## Exploration Guidance

Vary session shape: plain, with a dedicated worktree and branch, sharing a
worktree with another active session, and a family with children. Vary state at
retirement: idle, mid-turn, awaiting a request, or with its plugin stopped. Vary
the entry surface, and alternate archive-then-delete with direct deletion. Delete disposable sessions and remove any test worktrees
and branches that remain after the asserted cleanup behavior. For Antigravity,
compare idle and active local deletion, retained isolated-profile metadata,
bridge restart and an explicit import that honors the tombstone without touching
Google files. For Copilot,
compare idle and active deletion, verify standard close when resident, then run
an exhausted explicit import and confirm the retained upstream row stays hidden.
Repeat that matrix for Grok, including deletion with a permission pending and a
restart before explicit re-import.

## Failure Signals

- Mobile mixes active rows into archives, shows a new-session floating button on
  the Archived page, rises from the bottom or shows a close button there, loses
  the opener on the list's Back, or leaves the flow on detail Back or its edge swipe.
- Settings' Archived sessions row ignores the home's filter, filtered rows
  repeat the project name, an unfiltered row omits it, or a newly archived
  session is missing until a manual refresh.
- Archived says “No archived sessions” while the project list is loading, has
  failed, or the computer is disconnected.
- Archived orders by anything but archive time, loads every archive up front
  from a bridge that serves pages, or shows no loader row while older archives
  follow.
- A covered detail marks late output seen, reports activity, or presents a
  question, permission or notice over another page; child Back or cover dismissal
  loses the retained detail/draft or fails to restore its loaded viewed state.
- An archive failure replaces another archive's showing Undo alert, or is never
  shown after that alert's window ends or Undo is pressed.

- An archived session accepts a prohibited non-deletion mutation, or becomes
  unarchived by any path.
- An archived session counts as running or awaiting input in the activity summary, or stays listed there
  until the next unrelated summary rebuild; its pending question or permission is still listed; or it keeps a
  pending request open in a harness whose archive cancels it. Archiving a root stops auto-approval of an
  active sub-agent's request.
- Archiving a running session archives it before its stop is attempted, leaves its turn or a sub-agent that
  turn runs working with no stop attempted, stops an idle session, or fails or hangs because the stop failed
  or never answered.
- An audit record is missing or unreadable, history is purged without a durable
  record, a partial export is recorded as complete, or an archived snapshot
  retains live prompt defaults.
- Deletion residue survives startup reconciliation without an observable failure
  and later retry, or cleanup removes a worktree or branch that was not requested.
- Folder removal deletes anything outside a direct child of the scratch root,
  the scratch root itself, a folder another session still runs in or under, a
  link or its target, or a folder the request did not ask to remove; or
  archiving removes a scratch folder.
- The app sends `deleteSessionFolder: true` for a session outside "No project", or before a confirmation that
  names the folder.
- Any archive or delete surface offers to keep the worktree, or a refusal modal
  presents a third way out beyond Cancel and the destructive force.
- A shared-worktree-only refusal reaches the user as a question, or a refusal that
  also names uncommitted work is retried silently without asking.
- Antigravity deletion mutates Google-owned profile/history files, invents a close capability, omits the local
  tombstone, or lets retained metadata recreate the deleted local session.
- Copilot or Grok deletion removes private upstream files, omits the local
  tombstone, or lets a later explicit import recreate the deleted local session.
- A close-capable backend is closed while its prompt is still settling, emits
  late events after local removal, reports timeout/close failure as success, or
  a late session upsert makes a deleting or deleted session visible again.
- Unsafe cleanup proceeds without a forced retry, a refusal omits the blocking
  issues, session retirement deletes a branch, partial cleanup is reported as
  success or deletes the session, a concurrent mutation interleaves, or a client
  presents archiving as reversible.
- An unforced cleanup removes a worktree whose detached HEAD has commits that no branch, tag or remote reaches,
  or refuses one that is on a branch or detached at its base commit.

## Known Limitations

- On both shells the Undo offer lives in the single popup alert slot. Another alert shown inside the
  five-second window, such as a background session creation failing, replaces it (an archive failure waits
  instead), and the archive still commits when the window ends, as it would had the user closed the alert.
- The archive-time stop is the bridge's half of Stop; the app's own follow-up stop of busy descendants has no
  archive equivalent. Every harness's own stop already reaches its running sub-agents at any depth, except
  OpenCode v1, which reaches the direct children only, so a v1 background grandchild keeps running under an
  archived root (see `docs/HARNESS_CAPABILITIES.md`).
- A stop is not undone when the archive fails after it: a cleanup refusal that only appears once the stopped
  turn has changed the worktree, or a failed export, leaves the session listed, stopped and not archived.
- Apps before this change confirm a running archive without saying it stops the session; the bridge stops it
  anyway. Bridges before it archive a running session without stopping it, whatever the app's confirmation
  says.
- Archiving is intentionally irreversible; deletion additionally destroys the
  audit record. The read-only rule covers the named session only, not ancestors,
  descendants, or related sessions.
- Exporting stale history may start the bound plugin for one final backfill, and
  the completed archive sends a best-effort backend notification. A stopped
  plugin being touched during archive is therefore expected behavior.
- A history purge failing after a successful archive is left to the next startup
  reconciliation rather than failing the archive.
- A history purge failing after session-row deletion is logged and leaves storage
  residue for startup reconciliation rather than failing the deletion.
- Attachment behavior here will change with unfinished lazy stored-image work.
- The shared-worktree check short-circuits before the git safety check, so a
  shared worktree never arrives together with another issue. The git safety
  check can return uncommitted changes and commits on no branch together in one
  refusal. The client still treats a shared worktree mixed with any other issue
  as a refusal to ask about, because forcing it would remove a worktree another
  live session uses — the bridge's force bypasses every check, including the
  shared one, and always removes the worktree.
- v1.9.1 and older apps cannot parse the commits-on-no-branch issue, so archiving
  or deleting such a session from them shows the generic archive or delete
  failure instead of the refusal modal. The worktree is kept, so nothing is lost;
  a current app offers the forced retry.
- Commits left behind by checking out away from them before archiving are not
  detected, because only the current HEAD is inspected. They stay recoverable
  with `git fsck` until garbage collection.
- `branchMismatch` stays in the cleanup-rejection wire contract and is rendered
  by the client because v1.7.1 and older bridges still send it; current bridges
  never produce it.
- Hermes exposes no ACP close or delete operation. Sesori purges its own row and
  transcript and retains a plugin-scoped tombstone, but the corresponding ACP
  row can remain in Hermes storage until upstream provides a supported deletion
  surface; later import must not resurrect it.
- DeepSeek standard close cancels and drains a live resident session but retains
  adapter persistence because the pinned upstream owner has no delete API. Sesori
  purges its database, transcript, and requested worktree state and retains a
  plugin-scoped tombstone; it never infers and deletes private JSONL or attachment
  paths. A later explicit import must not resurrect the retained adapter row.
- Antigravity's pinned runtime advertises no standard close/delete capability. Its conversation/profile files remain
  in the isolated profile after local deletion; Sesori's tombstone prevents re-import without parsing or mutating them.
- Copilot's pinned CLI likewise has close but no delete/archive method. Its
  history can remain in the user's normal Copilot home after local deletion;
  Sesori's tombstone prevents re-import without inspecting or deleting that data.
- Grok's supported CLI also has close but no delete/archive method. Its row can
  remain in Grok storage after local deletion; Sesori's tombstone prevents
  re-import without inspecting or deleting that data.

## Sources

Bridge session lifecycle, deletion, archived-validator, and mutation dispatch
services; chat-history export and purge; archived-record completeness model;
worktree service; shared cleanup rejection model; OMP cleanup service; shared
ACP tombstone behavior used by Antigravity, Copilot and Grok; Antigravity composed deletion tests; Grok package deletion
tests; client list/detail surfaces; shared `session_detail_activity_owner_test`,
mobile `session_detail_activity_navigation_test` and
`archived_sessions_navigation_test` (filtered entry, every project's archives,
delete and read state from a row, detail and unwinding, the offline page), shared
`all_sessions_list_test` (including the failed and disconnected project list) and
`all_sessions_cubit_test`, desktop `desktop_session_detail_screen_test`, shared
`pending_archive_alerts_test`, `pending_session_archive_cubit_test` and
`session_cleanup_flow_test`, which covers the row menu, both shells' delete
confirmations, the forced refusal and the kept-worktree notice;
`session_cleanup_service_test`, the one owner of the shared-worktree retry;
bridge `session_lifecycle_service_test` for the stop before archive and the refusal ahead of it, OpenCode
`v2_service_writes_test` for a stop reaching a grandchild, `session_repository_test` for archived
activity, `orchestrator_emit_bridge_event_test` for the
summary after archive, `pending_interaction_support_test` for archived questions and permissions, and the
archive cases in Codex `codex_plugin_write_path_test`, ACP `acp_plugin_activity_test` and
`acp_step5_policy_test`, and Pi `pi_plugin_impl_test`;
bridge `git_cli_api_test`, whose real-repository cases cover commits on no
branch; and bridge `scratch_repository_test` plus the scratch-folder cases in
`delete_session_handler_test` and `update_session_archive_status_handler_test`.
