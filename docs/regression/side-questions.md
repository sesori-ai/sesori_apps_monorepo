# Side Questions

## Capability

A side question asks the session's harness something about the session
without touching it. The answer comes from what the session already knows: it
runs no tools, leaves a running main turn alone and never reaches the main
transcript or the harness's own session files. Questions and answers live in
side chats: a session can hold several, and each passes its earlier exchanges
to the harness as history.

The bridge serves `POST /session/side-chats` (a session's stored side chats)
and `POST /session/side-question` (ask, in a new or an existing side chat). It
stores each answered exchange in `side_chat_exchanges`; a refused or failed
ask is not stored. Each plugin answers through `SideQuestionPluginApi`. Claude
Code and Codex answer natively; see the Side questions section of
[HARNESS_CAPABILITIES.md](../HARNESS_CAPABILITIES.md) for the seams, versions
and every other harness. Bridge logs never contain question or answer text.

`POST /session/side-chats/merge` sends a side chat into its session (Merge into
chat). It answers once it has validated the request. The bridge then asks the
harness one more side question for a short summary of what matters for the
main chat now, and delivers it as a Sesori notice. A newer bridge lists side
chats with `supportsMerge: true`.

Clients read `PluginListResponse.supportsSideQuestions` and the harness's
declaration into a `SideQuestionAvailability`: `available`,
`bridgeUpdateRequired`, `harnessUnsupported` or `unresolved`.

## Required Behavior

### Bridge

- An ask runs while the main turn streams and does not queue, delay or
  interrupt it. The main turn's messages, the Claude Code `.jsonl` and the
  Codex rollout never contain the question or answer.
- A follow-up passes the side chat's earlier exchanges, oldest first, as
  history. Codex 0.172.0 and later get them all in the prompt; older Codex
  caps the prompt at 4,000 bytes, so Sesori trims the oldest text first.
- An answer is stored with its question and optional notice and returned with
  its side chat id. A refusal (`harnessUnsupported`, `harnessUpdateRequired`,
  `noTurnYet`, `tooLong`, `noAnswer`, `repeatedRunningReply`) and a failure
  store nothing. A refusal
  reason from a newer bridge reads as `unknown` on an older app.
- Closing the client while an ask waits does not cancel it: the answer is
  still stored. Claude Code's ask ends with a cancel after Sesori's 3-minute
  wait.
- A merge validates like an ask (unknown, archived or sub-agent session, or a
  chat with no exchanges, fails), answers, then works on without the client.
  The summary ask stores no exchange. A refusal or error falls back to the raw
  exchanges, oldest first, dropping the oldest and then cutting the newest
  short to fit 6,000 characters.
  The notice is delivered with `derived` timing: it joins a running turn on a
  harness that steers, otherwise it waits for the turn to end; a 1.x
  scheduled run's session always gets it after the turn. Logs carry ids, counts and the
  path taken, never question, answer or summary text. A side chat is not marked
  merged and can be merged again.
- Moving an agent or Sesori to another harness asks its old session one side
  question for the hand-off summary, after the transcript file
  (`earlier-conversation.md`) is saved for the new session. The ask stores no
  exchange and reaches no side chat, transcript or app event; a refusal
  (as `harnessUnsupported` on harnesses other than Claude Code and Codex), an
  error such as a sign-out or exhausted quota, an empty answer or the
  3-minute cap leaves the new session the transcript path alone.
- Side chats list newest first, each titled by its first question. An
  archived session keeps its side chats readable and refuses a new ask.
  Deleting a session deletes its side chats.

### Entry points

- The composer's options pill holds a side-question button beside `+` and
  `/`, on phone and desktop. On a phone it folds behind the chevron while
  typing, like its neighbours. Sub-agent sessions have no button.
- On a session that is not `available` the button still shows, and a tap
  answers with the reason: "Update Sesori on this computer to ask side
  questions." for an older bridge, or "<Harness> can't answer side questions
  in Sesori yet." While `unresolved` it holds its place, disabled.
- Typing "/btw " (any letter case) at the start of the composer, on an
  `available` session, enters side-question mode. The prefix leaves the field
  with the caret after the remaining text; the strip above the input shows a
  "Side question" label with ✕ and the field's border darkens, eased, without
  the transcript moving. ✕, or Backspace in an empty field, returns to the
  normal composer with the text kept; picking a command or an attachment also
  leaves the mode.
- Send in the mode sends no prompt. It clears the composer and opens the sheet
  or panel on a new side chat asking the text.
- The `/` picker lists "btw: ask a side question" first for an empty query and
  after the matching commands once a search is typed. Picking it enters the
  mode and keeps the field's text. While a command or images are staged,
  neither way enters the mode and the row is hidden.
- On a session that is not `available`, "/btw " is plain text sent to the
  harness and the picker has no btw row.
- A restored draft comes back as plain text, never in the mode.
- An archived session with stored side chats shows a "Side chats (N)" link in
  its archived notice, fading in without moving the notice's text. It opens the
  newest chat read-only. With none, a failed listing or an older bridge, there
  is no link.

### Phone sheet

- The sheet rests at half or full height (below the status bar), follows the
  finger while dragged, and on release snaps by position and velocity: up to
  full, down to half, and down from half closes it. Reduced motion changes
  height without the spring.
- The scrim is light at half height and deepens toward full; a tap on it
  closes the sheet. The session page stays mounted, streaming and at its
  scroll position.
- The keyboard lifts the sheet's input. A keyboard already closing as the
  sheet opens slides away beneath it, and the composer behind stays where it
  was while the sheet is open and as it closes, with no creep or dip.

### Desktop panel

- The panel floats over the session page's trailing edge and slides in by
  transform; the transcript and composer neither move nor reflow, and the page
  beside it keeps taking clicks, scrolls and typing. Escape and its close
  button close it, and leaving for another session's page closes it. A `/btw` question
  replaces an open panel's chat with a new one asking it. See
  [desktop-cockpit-shell.md](desktop-cockpit-shell.md) for focus, the
  connection pill and pushed pages.
- It runs from 12 pt under the toolbar to 12 pt above the controls docked at
  the page's bottom (the composer, and any card or notice above it), so the
  composer's Send and Stop stay clickable. Its bottom edge follows the
  composer as a draft grows or folds, after a frame. Where that leaves it
  shorter than 300 pt, it keeps 300 pt and runs over the composer's top, by
  design: a usable side chat wins over the top of a tall draft, and Send, at
  the composer's bottom, stays clear down to the 560×480 minimum window. With
  no composer (read-only or archived) it runs to the page's bottom.

### Side chat

- The header reads "Side question", or a reopened chat's first question.
  "Earlier (n)" opens this session's earlier side chats in place, newest first;
  "New" starts a new chat.
- A question is a compact bubble and its answer renders as transcript Markdown,
  with Copy; a notice is a small caption.
- Questions and answers are selectable as in the transcript: a mouse drag runs
  from a question into its answer and on, and a long press selects a word on
  phone; the footnote, notices and buttons stay out of the selection. Links,
  scrolling and the sheet's drag still work.
- While waiting it shows "Thinking…", then the whole answer at once. A refusal
  or failure replaces that row in place with its reason and Retry, and the
  question stays in the field.
- A question typed and not sent is in the field again after the side chat or the
  app was closed, in that session only. Failure signals: the field opens empty,
  shows another session's text, or shows a question that was answered.
- A new exchange slides in at the bottom; the list follows only a reader
  already at the bottom.
- A thread that fits neither scrolls nor bounces, also while the earlier chats
  cover it, and a macOS trackpad overscroll of a longer one stretches steadily.
- Closing the sheet or panel while waiting, then reopening the chat, shows the
  answer.
- "Merge into chat" in the header shows on an existing chat with an answer,
  wherever asking is possible. While an answer is on its way it looks disabled
  and says why. A tap sends the chat once, and Merge looks disabled until the bridge answers: on success the side chat closes and
  a short alert confirms it. An older bridge answers the tap with "Update
  Sesori on this computer to merge side chats.", and a failure says so; neither
  closes the side chat.
- The transcript shows a merged notice as a folded "Side chat merged · N
  exchanges" line that expands in place to the summary that was sent.
- An archived session's chats are read-only: "This session is archived. Its
  side chats are read-only." replaces the input.
- Each ask reports one `side_question_asked`; see [analytics.md](analytics.md).

## Regression Levels

| Level | Additional coverage |
| --- | --- |
| L1 Smoke | Not included. |
| L2 Routine | Automated: bridge route, repository and migration tests (`side_question_handlers_test`, `side_chat_repository_test`, `side_chat_exchanges_migration_test`) cover the routes, refusals, storage, history order, archived read-only and delete cascade; `side_chat_merge_service_test` and `merge_side_chat_handler_test` cover a merge's validation, summary, fallback, size cap and derived delivery, and `system_context_test` covers the notice's side-chat reference; Claude Code (`claude_stream_client_test`, `claude_side_answer_mapper_test`, `claude_session_process_repository_test` for the running-reply echo) and Codex (`codex_side_questions_test`, `codex_side_question_prompt_builder_test`) plugin tests against fakes; client `side_chat_cubit_test`, `session_detail_side_question_test`, `side_chat_view_test` (including Merge into chat), `side_chat_merged_row_test`, `prego_detent_sheet_test`, `side_chat_keyboard_hold_test`, `command_picker_test` and `desktop_session_detail_screen_test`; one `side_question_asked` per ask with bounded parameters. |
| L3 Release | Live Claude Code and Codex: ask while the main turn streams and check it finishes normally; a follow-up uses the history; an ask after a cold resume answers; the `.jsonl` and the rollout are unchanged, a long Codex side chat arrives whole on 0.172.0 and later and is trimmed to 4,000 bytes on an older PATH Codex. On a headless iOS simulator, against Claude Code and Codex: both entries (button, and "/btw " with ✕ back keeping the text, and the picker row); sheet heights and drag; ask during streaming and follow up; reopen an earlier chat; close while waiting and reopen to see the answer; no main-transcript jump; the tap reason on an unsupported harness and on an older bridge; with a word of an answer selected, a link tap, a thread scroll and the sheet's drag still work; expanding a merged line while scrolled up in the transcript leaves the text under the reader in place. Live Claude Code and Codex: merge a side chat while the main turn streams and between turns; the summary arrives once, reflects where the main chat stands, and the main turn is not cut off; the merged line follows the alert after the summary ask, and the wait feels reasonable. On macOS: the panel slides in without the transcript moving, stops above the composer with Send clickable and follows a growing draft, answers a question and a follow-up, and closes on Escape and on opening another session's page; a mouse drag selects from a question into its answer, and a link click and a scroll still work while text is selected. |
| L4 Extended | Very long questions and answers, the largest text size, a reopened chat with many exchanges, and an ask on a session with no turn yet. |
| L5 Full | No additional coverage. |

## Exploration Guidance

Ask while the main turn is mid-tool-call and while it streams a long reply.
Close and reopen the sheet repeatedly while an answer is pending. Type "/btw"
without the space, "/BTW " and "/btw " in the middle of text. Send from the
mode with the keyboard up, and drag the sheet while the keyboard is open.

Setup: two bridges signed in to the same account share a bridge id, so the
second replaces the first (close code 4007). To check the update reason
against an older bridge, give it its own dev account or stop the current
bridge first.

## Failure Signals

- The main turn is interrupted, delayed or queued by an ask.
- Side question or answer text shows in the main transcript, the harness's
  session file or the bridge log.
- An ask runs a tool.
- An answer is lost after closing the sheet or panel while waiting.
- The main transcript scrolls or jumps when the sheet or panel opens, closes or
  receives an answer, or the composer behind the sheet creeps or dips.
- A tap on the side-question button, or on Send in the mode, does nothing.
- The open desktop panel covers the composer's Send or Stop in a normal-size
  window, or its bottom edge snaps or lags visibly behind a growing draft.
- "/btw " is sent to the harness as a prompt on an `available` session, or
  composer text is lost when leaving the mode.
- A refused or failed ask is stored, or loses the typed question.
- A Claude Code side answer shows the main turn's reply word for word.
- A merge never reaches the session, reaches it twice from one tap, cuts off
  the running turn on a harness that steers, or puts question, answer or
  summary text in the bridge log.
- Side-chat question or answer text cannot be selected, or selecting it
  blocks a link tap, a scroll or the sheet's drag.
- The merged line shows the raw notice frame, or expanding it moves the
  transcript under the reader.
- An archived session accepts a new ask, or a deleted session leaves side
  chats behind.

## Known Limitations

- Only Claude Code and Codex answer side questions. Other harnesses answer the
  button tap with the reason; a fork-based fallback is a later phase.
- Answers never stream: every harness returns the whole answer at once.
- On Claude Code, a mid-turn ask fails occasionally, also with a real Claude
  model (verified on 2.1.325, 2026-11-16, upstream
  [anthropics/claude-code#110490](https://github.com/anthropics/claude-code/issues/110490)):
  an ask sent early in the stream comes back after the main turn ends,
  holding the main turn's reply. Sesori catches that echo (an answer equal,
  after trimming, to the reply of a turn that ended while the ask was out) and
  shows "Couldn't answer while Claude Code was busy. Ask again." with Retry,
  instead of the reply. A real answer equal to that reply is refused the same
  way, which costs only a re-ask. A non-Claude model behind a proxy hits it more often,
  and can also answer the running turn's prompt in its own words, which
  Sesori can't tell from an answer (see HARNESS_CAPABILITIES.md).
- The side chat input takes no voice, attachments or commands.

## Sources

- `docs/HARNESS_CAPABILITIES.md`
- `shared/sesori_shared/lib/src/models/sesori/side_chat.dart`
- `bridge/sesori_plugin_interface/lib/src/side_question_plugin_api.dart`
- `bridge/sesori_plugin_interface/lib/src/models/plugin_side_question.dart`
- `bridge/app/lib/src/routing/ask_side_question_handler.dart`
- `bridge/app/lib/src/routing/get_side_chats_handler.dart`
- `bridge/app/lib/src/services/side_question_service.dart`
- `bridge/app/lib/src/repositories/side_chat_repository.dart`
- `bridge/app/lib/src/api/database/tables/side_chat_exchanges_table.dart`
- `bridge/sesori_plugin_claude/lib/src/api/claude_stream_client.dart`
- `bridge/sesori_plugin_claude/lib/src/repositories/mappers/claude_side_answer_mapper.dart`
- `bridge/sesori_plugin_codex/lib/src/services/codex_side_question_prompt_builder.dart`
- `client/module_core/lib/src/foundation/models/side_question_availability.dart`
- `client/module_core/lib/src/cubits/side_chat/side_chat_cubit.dart`
- `client/module_core/lib/src/repositories/side_chat_repository.dart`
- `client/module_prego/lib/components/surfaces/prego_detent_sheet.dart`
- `client/module_app_ui/lib/src/features/side_chat/show_side_chat_sheet.dart`
- `client/module_app_ui/lib/src/features/side_chat/side_chat_view.dart`
- `client/module_app_ui/lib/src/features/session_detail/widgets/command_picker.dart`
- `client/desktop/lib/features/sessions/desktop_side_chat_panel.dart`
