# Session Sending

## Capability

A live root session can be merged into another session, on any harness and
across harnesses. The source's own agent writes a handoff summary in a normal
turn. The bridge saves the source's whole transcript as a Markdown file for
the target, then prompts the target with the summary and the file's path. The
source's turn folds into a one-line marker; the target shows the handoff as a
card.

The app no longer starts a merge: Sesori 2.0 step 28 removed the "Merge into…"
menu entry, its sheet, picker, alerts and the archive-after-merge switch. The
bridge backend stays for the planned `merge_agent` and `move_agent` tools and
for v1.16 apps, which still send. The app still shows what a merge leaves
behind: the source marker, the target card and the source row while the bridge
reports a send.

Clients send through `POST /session/send-to-session`. It is one long request
that answers once the target has accepted the handoff prompt, or with a
refusal code. No harness offers a native merge, so the bridge core builds the
feature the same way for every plugin. `docs/HARNESS_CAPABILITIES.md`
("Sending a session into another") records how each harness's agent treats
the file and what a prompt to a running target does.

## Required Behavior

### Refusals

The bridge answers a send that did not happen with 409 and a
`SendToSessionErrorResponse` code; a missing session answers 404. "Shown" is
what the v1.16 app shows.

| Code | Shown | When |
|---|---|---|
| `sameSession` | Couldn't merge: a session can't be merged into itself. | The ids match. |
| `sourceArchived` | Couldn't merge: “<source>” is archived. | |
| `targetArchived` | Couldn't merge: “<target>” is archived. | Including one archived between the pick and the send, or while the summary is written. |
| `sourceNotRoot` | Couldn't merge: “<source>” is a sub-agent's session. | |
| `sourceEmpty` | Couldn't merge: “<source>” has nothing to merge yet. | The source has no messages. |
| `sourceBusy` | Couldn't merge: “<source>” is still working. | It started a turn after the menu was opened. |
| `sourceAwaitingInput` | Couldn't merge: “<source>” is waiting for your answer. | A pending permission or question. |
| `sourceUnavailable` | Couldn't merge: “<source>” didn't respond. | Its running backend can't report statuses, it refused the summary request, or the bridge is shutting down. |
| `sourceOptionsUnavailable` | Couldn't merge: “<source>” uses a model or setting that's no longer available. Send it a message with another model, then try again. | The source's saved options are stale and the bridge's correction could not fix them. |
| `summaryStopped` | Couldn't merge: the summary was stopped. | The user stopped the source, archive stopped it, or the bridge shut down. |
| `summaryFailed` | Couldn't merge: the summary failed. | The summary turn ended in an error. |
| `summaryTimedOut` | Couldn't merge: the summary took too long. | No summary within 15 minutes. |
| `summaryMissing` | Couldn't merge: the summary came back empty. | |
| `transcriptUnavailable` | Couldn't merge: “<source>”'s conversation couldn't be read. | The history could not be read or the file could not be saved. |
| `targetRefused` | Couldn't merge: “<target>” didn't accept it. Or "Couldn't merge: <reason>" with the harness's own reason. | |
| `targetOptionsUnavailable` | Couldn't merge: “<target>” uses a model or setting that's no longer available. Send it a message with another model, then try again. | As for the source. |
| `unknown` | Couldn't merge “<source>” | A code from a newer bridge. |

### Bridge flow

- Validation comes first, in this order: the ids differ, both sessions exist
  and are unarchived, the source is a root, and it has messages.
- Inside one reservation of the source, the bridge refuses a source that is
  busy, retrying or awaiting input, then sends the summary request as a normal
  prompt with the source's remembered prompt defaults. A backend that is not
  running counts as idle. The reservation ends with the send, so the user can
  still stop the turn or answer its questions while the summary is written.
- The request asks the agent for the goal, what was done and decided, the
  current state, open questions, next steps and the files that matter, as the
  summary only and without tools.
- The bridge waits up to 15 minutes for the turn to end, then refreshes the
  source's history and splits it at the request. The transcript is every
  message before the request, without the summary exchanges of earlier sends.
  The summary is the agent's reply text after it, up to the next user message.
  A stop, archive or shutdown mid-summary fails the send, so a half-written
  summary never reaches the target.
- The bridge saves the transcript, then prompts the target with its own
  remembered prompt defaults. The prompt names the source's title, harness and
  directory, quotes the summary, and gives the transcript's path, to read only
  for details the summary leaves out.
- A prompt the bridge sends itself, the summary request or the handoff, goes
  through the same stale-option correction as quota continuation: when the
  harness refuses the saved agent, variant or fast mode as stale, the bridge
  rediscovers the catalog, corrects them and sends once more. It never
  replaces the model. Before accepting the prompt, OMP and Cursor refuse a
  model, mode or reasoning level missing from the catalog they last reported,
  Hermes a missing model, and DeepSeek a missing model or reasoning level (only
  the model, against the session's own list, when the project has no catalog).
  That refusal reaches this correction, or fails the send visibly, instead of
  failing the target's turn after the send reported Sent.
- A busy target behaves as a typed prompt does: it steers into the running
  turn or stops it, as the target's plugin declares.
- Logs carry ids, counts, sizes and the transcript path, never prompt,
  summary or transcript text.

### Source marker

- The summary request and the agent's reply never show as messages. The
  turn folds into one centred line: "Writing a summary for <target>…" while
  the agent writes, then "Merged into <target> · Open" or "Couldn't merge
  into <target>". "another session" stands in for an untitled target.
- The line keeps one height in every state, and only its words and icon
  cross-fade, so nothing around it moves when the turn ends.
- Once the turn has ended, tapping the line opens the agent's reply in a
  "Handoff summary" sheet; Open opens the target.
- A send that did not complete still folds its exchange, as "Couldn't merge
  into …", both live and after a reload. A summary request the bridge still
  lists as queued shows as the marker, never as a plain prompt.
- Sending fades the marker in where the request lands, with no "Working…" row
  before it and no jump in the transcript. Stop during the summary changes it
  straight from "Writing a summary…" to "Couldn't merge into …", with no
  "Working…" row in between, whether or not the harness echoed the request
  (Codex and Claude both).
- The summary request belongs to the bridge: it is never restored into the
  composer, so one tap on Send can't send it again. The bridge stamps the
  request as not sent when the update leaves it, so a harness reporting the
  request before the send marks it, or an update held behind the stop, still
  never shows it as a bubble.

### Source row in the list

- While a send is in flight, the source's row in the session list shows a
  merge-arrow glyph in place of the running sparkle, drifting up and fading on a
  1.2 s loop. Under reduce motion the glyph stands still, with no loop. Its
  meta line cross-fades to "Merging into “<target>”…" ("Session" for an untitled
  target, as in the alerts) and back when the send ends. Waiting for input
  still wins over sending.
- The row shows it while the source is active, from the bridge's projects
  summary: each active session carries `sending` (the target's title) while
  the bridge runs a send from it, and the bridge sends a fresh summary when a
  send starts and ends. A bridge that predates the field omits it, and the row
  then shows as running only.
- The row keeps its height and the title its place; only the mark and the
  meta line's words cross-fade.
- When the row goes quiet, the merge arrow or sparkle fades out where it stands
  (200 ms), then its room after the title closes over the next 200 ms, so the
  title and, under a pointer, the time ease into the space instead of snapping.
  A mark arriving opens its room first, then fades in. A quiet row reserves no
  room. Under reduce motion the mark comes and goes at once.

### Target card

- The handoff prompt shows as a card in place of a bubble: "From <source>",
  which opens the source; the first lines of the summary faded out over "Show
  all"; and the transcript's path.
- The collapsed summary ends in a fade that fully hides the cut-off line, so
  no sliver of clipped glyphs shows above "Show all". A summary that fits
  shows whole, with no "Show all".
- "Show all" opens the whole summary in a sheet on a phone and a dialog on
  desktop, titled "Handoff summary": the same "From <source>" link, the
  summary rendered as on the card and scrollable, and the selectable
  transcript path. The card never changes height, so the transcript under it
  stays still. The sheet closes by dragging down, the scrim or its close
  button; the dialog by Esc, the scrim or its close button.
- The sheet's "From <source>" closes it and opens the source, as the card's
  link does.
- A source that was archived opens read-only. One that was deleted answers
  the tap with "Couldn't open that session".

### Transcript file

- The file is saved at
  `~/.sesori/transcripts/<target session id>/<date>-<random>/<source title>.md`,
  with owner-only permissions, or `transcript.md` for an untitled source. It
  belongs to the target: deleting the target removes it, archiving keeps it,
  deleting the source leaves it, and no age sweep touches it. A target that
  refuses the handoff prompt (archived, stale options, or the harness's own
  refusal) has the file removed again, best-effort (a failed removal is
  logged and the file stays); a failure that may follow the target's
  acceptance keeps it.
- The file starts with the source's title and holds the conversation itself:
  numbered messages by role, text verbatim, one line per tool with its error
  and capped output, and markers for attachments, sub-agents and compactions.
  It leaves out reasoning, step markers, snapshots, patches, agent switches and
  retries. Times are in UTC.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Not included. |
| L2 Routine | Automated bridge tests: `session_send_service_test` (the source listed as sending until the send ends, also while a second send is refused, and marked in the projects summary; refusals before anything is sent, readiness, the summary split and earlier summary exchanges left out, stop, error, timeout and shutdown failures, the not-sent stamp before and after the echo, the request's marker held until its stored message replaces it, stale source and target options, a target archived during the summary, the transcript removed after a target refusal, a failed transcript write, no text in the log), `session_prompt_service_test` (the stale-option correction), `omp_session_options_service_test` and `omp_plugin_test` (OMP refusing a stale model, mode or thinking level before accepting the send), `cursor_plugin_test` (Cursor refusing the same before accepting the send, and failing the turn when it rejects an option it still lists), `hermes_session_options_service_test` (Hermes refusing a stale model before accepting the send), `deepseek_session_options_test` (DeepSeek refusing a stale model or reasoning level, or a stale model against the session's own list), `send_to_session_handler_test`, `session_transcript_markdown_builder_test`, `prompt_stamp_tracker_test`, `session_repository_test` (the held request listed until released), `orchestrator_emit_bridge_event_test` (a request marked while its update waits goes out stamped), `chat_history_capture_test` (the marked request announced with its text) and `message_handoff_test`. `sesori_sse_event_test` (`sending` on an active session, and its absence from an older bridge). Automated client tests: `sse_event_tracker_test` and `all_sessions_cubit_test` (the bridge's send reaching the row), `session_tile_states_test` (the sending row swapping its mark and words in place), `transcript_handoffs_test` and `handoff_rows_test` (marker height and Open, folding, an earlier request no longer written once a newer one is queued, card Show all opening the summary sheet or dialog without moving the card, its From link and selectable path, Esc and drag closing), `session_detail_bridge_queue_test` (a bridge-owned request never restored to the composer). |
| L3 Release | On a headless iOS simulator against a local bridge, send through `POST /session/send-to-session` into a session of another harness; check the source row while the summary is written, the source marker without a jump when the turn ends, the summary sheet, and the target card with Show all opening the summary sheet. |
| L4 Extended | Every installed harness as a target, through `POST /session/send-to-session`: ask the target for a detail only the transcript file holds, in Ask mode, and record whether it reads the file and whether it asks (see `docs/HARNESS_CAPABILITIES.md`). A busy source; Stop during the summary; a running steer target and a running stopTurn target. |
| L5 Full | No additional coverage. |

## Exploration Guidance

Try an untitled source and target, a source with attachments and sub-agents,
a long summary and a target in another project with the same name. Stop the
source during the summary, archive the target mid-send, and quit the app while
a send is in flight.

## Failure Signals

- The summary request or reply shows as messages in the source, or the marker
  changes height when the turn ends.
- Sending shows a "Working…" row before the marker, or the transcript jumps as
  the marker appears.
- After Stop during the summary, the request shows as a bubble, live or after
  a reload, returns to the composer, or a "Working…" row shows between
  "Writing a summary…" and "Couldn't merge into …".
- A half-written summary reaches the target, or the target receives anything
  after a refusal.
- The transcript includes an earlier send's summary exchange, or transcript
  or summary text shows in the bridge log.
- A transcript file outlives a deleted target, or is gone while an archived
  target still names it.
- Show all moves or resizes the card, or the collapsed card shows clipped glyphs between its fade and Show all.
- The source's row keeps its sparkle while the source writes its summary,
  keeps "Merging into …" after the send ends, or changes height as it swaps.

## Known Limitations

- The target's agent treats the handoff as a prompt. Every harness checked
  started on the summary's next steps at once, editing files, rather than
  waiting for the user.
- The summary request stays in the harness's own transcript and terminal UI;
  only Sesori folds it.
- An ACP harness that rejects an option its last catalog still lists, or
  before it has reported a catalog, learns that the option is gone only when
  the turn applies it. That rejection fails the target's turn after the send
  reported Sent; the target shows a session error and keeps no handoff.
- Whether the target's agent reads the file, and whether it asks first, is
  the harness's behaviour; `docs/HARNESS_CAPABILITIES.md` records it per
  harness, with the runtimes not yet checked.

## Sources

- `client/module_app_ui/lib/src/features/session_detail/widgets/handoff_marker_row.dart`
- `client/module_app_ui/lib/src/features/session_detail/widgets/handoff_card.dart`
- `client/module_app_ui/lib/src/features/session_detail/widgets/handoff_session_link.dart`
- `client/module_core/lib/src/cubits/session_detail/transcript_handoffs.dart`
- `client/module_core/lib/src/cubits/all_sessions/all_sessions_cubit.dart`
- `client/module_app_ui/lib/src/features/session_list/session_tile.dart`
- `bridge/app/lib/src/routing/send_to_session_handler.dart`
- `bridge/app/lib/src/services/session_send_service.dart`
- `bridge/app/lib/src/services/session_prompt_service.dart`
- `bridge/app/lib/src/services/session_deletion_service.dart`
- `bridge/app/lib/src/repositories/mappers/session_transcript_markdown_builder.dart`
- `bridge/app/lib/src/repositories/trackers/prompt_stamp.dart`
- `bridge/app/lib/src/orchestrator.dart`
- `bridge/sesori_plugin_claude/lib/src/api/claude_launch_spec.dart`
- `shared/sesori_shared/lib/src/models/sesori/send_to_session_request.dart`
- `shared/sesori_shared/lib/src/models/sesori/send_to_session_error_response.dart`
- `shared/sesori_shared/lib/src/models/sesori/message_handoff.dart`
