# Session Turns

## Capability

Running a turn in an existing session: sending a prompt or slash command,
streaming output and status to completion, aborting a turn, and keeping prompt
defaults and queued client sends coherent.

## Required Behavior

- Opening MCP inventory or dismissing its overlays leaves the transcript scroll
  position and composer draft untouched. A live session's typed form or external
  action replies to its native owner even when displayed under a root session.
  External settlement advances the pending interaction scheduler once; dismissal
  leaves it pending. Stop/archive and native process exit use their authoritative
  lifecycle paths, without inventing OAuth cancellation for a native API that
  cannot provide it. See the [MCP matrix](mcp-management.md#regression-levels)
  for the client, concurrency and recorded feel checks.
- A reply cut off by Stop keeps the text it had, live and after reopening, once.
  Late output of the stopped turn never makes the chat busy or starts a reply.
- A terminal quota interruption can offer per-session opt-in through the chat
  hint or overflow menu. Scheduling uses the bridge's observed reset plus two
  minutes and the ordinary prompt path with existing selection and permission
  policy. Manual send and Stop durably cancel the observed wait; an enabled
  preference survives for future interruptions. See
  [Quota auto continuation](quota-auto-continuation.md) for its cumulative
  regression matrix, pause reasons and provider-specific scope.

- Staged slash-command chips use a glass-only entrance/exit transition without
  changing draft, clearing, voice, or picker behavior. Under reduced motion the slot
  keeps only the fade and takes its new height at once; presentation coverage lives in
  [Glass presentation](glass-presentation.md).

- Existing chats on mobile and desktop become read-only when harness management
  reports their exact harness unusable. The accessible live notice explains the
  reason and the bridge's hint, opens Harness Settings when setup is relevant, and
  offers Check setup when authentication is required or the harness is unavailable.
  Check setup has the bridge inspect the harness setup again, as harness settings'
  Check setup does; a still-blocked answer updates the notice's reason and hint in
  place. The notice and the composer cross-fade as they trade places while their
  room eases between their heights, held to the bottom edge. The notice stands clear
  of the home indicator and, in Sesori's chat, of the floating tab bar; at large text
  it scrolls within half the screen's height above them (two thirds at text
  sizes over 1.5x, so each button fits whole). A press of Check setup
  starts one check. If that check has not finished about 300 ms after the press,
  the same button's label cross-fades into a spinner in its own room (reduced
  motion keeps the fades), so nothing moves, and the button takes no press,
  reading to screen readers as disabled, until the check ends, which after a
  login includes the refresh that brings the composer back; a faster answer
  never shows the spinner. An old bridge that cannot report availability
  offers the shared bridge update steps instead of Harness Settings. Composer,
  voice/attachment entry, slash commands, prompt selections, stop, remote queued-
  prompt cancellation and question/permission replies cannot mutate the session.
  A recording under way when the notice takes the composer's place is cancelled,
  since its release and cancel controls are hidden; the draft and staged
  attachments stay for when the composer returns.
  A turn the block cuts off (a gateway or login failure mid-turn) ends with it:
  its Working or Retrying row stops. An unsent message is in one place, a row in
  the chat, and never also in the composer. The harness it shuts down drops the
  sends it accepted and had not shown yet, such as a follow-up still "Sending to"
  it, so as the block lands the app keeps each as its own waiting row, oldest first,
  ahead of what was sent after it, and stores it
  ([client persistence](client-persistence.md)): it survives closing the chat,
  another computer and an app restart. The composer and its draft don't change.
  Its row goes once the bridge lists that prompt id or the transcript shows its
  words, or its picture when it has none: a bridge of v2.0.0 or later lists it as
  not sent, whichever of the block and that listing comes first, and an older one
  lists nothing. The row offers no action, also after the block, until a load
  can tell, as a Cancel would only drop the app's copy of a message that may still
  run; one behind it stays so until the first is settled.
  Known limit: while the read of the bridge's queue keeps failing the row stays
  that way, and a Stop leaves it in the list too.
  Retry, Remove or Cancel on a row whose message was settled meanwhile does nothing.
  Known limit: a harness that stops exactly while it takes a message still shows
  "Couldn’t send", as the bridge answers 503 there too.
  Known limit: some failures that surely sent nothing show "May not have been
  sent", as the bridge answers them with another server error.
  The first load after the block that can tell (see below) shows a message neither
  has with "May not have been sent", Retry and Remove. It is never resent
  by itself and holds back later ones. Its Retry sends under a new prompt id, as
  the bridge answers the first without running it again; two devices that retry the
  same message use the same new id, so it still runs once, and the row on the
  other device goes once the bridge lists the resent message or the chat shows it.
  A send still in flight as the block lands becomes such a row once accepted; one
  accepted only after the block ended is stored all the same (see below). A Stop
  pressed before the block lands and answered after it leaves these rows in the
  list. A send the transcript shows stays there as its sent message.
  Known limit: with a bridge older than v2.0.0, a message it had listed before the
  chat closed is lost when the harness is blocked while the chat is closed.
  Open response dialogs close without answering when availability changes.
- Disconnects, background/resume reconnects, and the management snapshot refresh
  that follows preserve a loaded chat's last known availability. A usable chat
  keeps its composer, focus and editable draft instead of showing a checking or
  disabled-harness notice. A known block stays blocked until a new management
  result replaces it; a confirmed disable still removes input immediately. This
  uses the open chat's existing state, not a persisted plugin-status cache.
- A blocked harness does not hide history it can serve: a cold blocked chat reads
  store-only and renders whatever the bridge holds with the notice in the composer's
  place, even when that store is behind the harness. It falls back to the full-screen
  history-unavailable state only with nothing to show — the read fails, or it returns
  an empty transcript the bridge reports the harness still owes. From that state a
  Check setup also retries the read, because a store-only read can fail
  for reasons enabling the harness would not fix. The notice stays up and unmoved
  while that read runs, with no loading view; a load then cross-fades the transcript
  and composer in over it, and on a failure the error view fades in over it; neither
  view moves (under reduced motion the fades stay). The leaving notice keeps its
  Check setup spinner and takes no taps as it fades, and a read that still finds nothing
  leaves the notice as it was. The phone bar's menu, which the error view and the
  loading view have no session for, materializes and dematerializes in the same
  200 ms, taking no taps while it leaves. Both the notice and the error view scroll under
  large text instead of running past the page. A recovery refresh that restores a
  catalog the blocked load could not read replaces the placeholder agent selection
  rather than carrying it into the enabled composer.
  A live block, reload race or metadata-refresh failure preserves the rendered
  transcript and applies events buffered during loading. Restored eligibility reloads history,
  options and pending interactions before enabling input, without reopening the
  route. A failed content refresh remains read-only and directs the user to reopen
  the chat; it does not offer Check setup. Existing archive and route
  read-only restrictions remain stronger. Archived chats omit harness warnings
  and refuse Stop, including a scope confirmation left open while another surface
  archives the session.
- Pending local sends stop draining while blocked; users can still cancel those
  local-only entries, but cannot cancel a bridge-owned prompt until interaction is
  usable, nor a message the blocked harness had accepted.

- A prompt send targets one session with optional agent, model, and variant.
  Prompt and slash-command sends complete on acceptance — durably enqueued by
  the plugin or taken by the backend — never on run completion, so no client
  request is held open for a running or queued agent turn. Acceptance while
  another turn runs therefore returns in sub-seconds, and session-lane
  operations queued behind a send (abort, permission and question replies)
  are never blocked for the duration of a turn.
- An accepted prompt survives a bridge stop, pictures included. The bridge stores it before it calls the harness and
  lets go of it once the harness has it. After a normal stop or an update, the next bridge sends every prompt the
  harness reported as never taken again by itself, in order and once. After a kill nobody can say whether the harness
  took one still waiting, so it is not sent again: it stays listed as `notSent`, unless the chat already shows it. A
  prompt behind a `notSent` one of its session becomes `notSent` too, while new prompts are never blocked. Cancel,
  Stop, archiving and deleting the session remove the stored prompt with its pictures. The app shows a `notSent` prompt
  as "Couldn't send" with Retry and Remove; Retry sends the stored prompt once, and a failed Retry shows that again. Claude Code and Pi are covered;
  Codex and OpenCode hold prompts themselves. An edit and a new session's first prompt are not stored.
- A Codex turn stays Working while Codex reopens a dropped connection by itself (`error` with `willRetry: true`);
  only the error it gives up with ends the turn and shows.
- A turn that ended because the user refused a permission ends with "Stopped · You didn't allow this step" in the
  same grey style, live, after a reload and after a bridge restart. Where the agent goes on after the refusal, no line
  is added, and a user Stop or an error later in the turn keeps its own line. Apps up to 2.0.2 show plain "Stopped".
  What each harness does is listed under "Stopped turns" in [HARNESS_CAPABILITIES.md](../HARNESS_CAPABILITIES.md).
- A user Stop ends the turn with a small grey "Stopped" line in the compaction row's quiet style, never a red row
  or the harness's own abort wording. Pi, OpenCode (v1 and v2), Claude Code and Codex mark their native stop record
  stopped (Claude Code's interrupt record by its uuid, with the CLI's "No response requested." filler hidden; Codex's
  interrupted turn by its turn id), so the line shows live and after a reload as one row, with no interrupt bubble. On
  the ACP harnesses (Hermes, Cursor, DeepSeek, Grok, Copilot, Antigravity, OMP and Muse; Muse through its `muse serve`
  adapter, whose Stop interrupts the turn and ends it cancelled, verified live with a custom endpoint) the bridge adds one stopped row when
  the agent ends a turn the user's Stop cancelled; they record no stop, so the bridge keeps that line after a reload
  while the replay holds the turn's prompt. An OMP stop before the reply produced anything is recorded as
  "Interrupted by user", which replays as the same one line. A shutdown, a plugin restart, a follow-up that
  replaces the running turn, or a Stop before the prompt reached the agent adds no line on the ACP harnesses. The other
  harnesses are listed under "Stopped turns" in
  [HARNESS_CAPABILITIES](../HARNESS_CAPABILITIES.md#stopped-turns). The text and steps the turn already streamed
  stay, with the line under them where the reply ended, and both stay after a reload while the harness still holds
  the turn's prompt: the bridge's chat history keeps the rows a harness doesn't record, such as the reply Codex was
  streaming or the Stopped row of a harness that records no stop. A failed turn likewise keeps them above its red
  error. The
  Working row leaves as the stopped row arrives, before the session's idle lands, and the line grows in as it folds
  away and stands exactly as tall, so the rows above hold still. Stopped mid-stream, with no Working row showing, the
  line grows and fades in under the reply over the transcript's motion, like any new row, and a reader scrolled up
  into the reply sees nothing they read move. Failures keep their verbatim red text. An older bridge sends no
  kind, so its rows stay failures; an older app ignores the kind and keeps a red row.
- A turn that Codex's own approvals reviewer ended after refusing too many commands shows Codex's sentence ("Automatic
  approval review rejected too many approval requests for this turn ...") as a failed turn's red text, live and after a
  reload, with Continue under it. It never reads "Stopped", and the next prompt runs normally. Each refused command is
  a failed row whose details open with Codex's refusal and the reviewer's reason as plain text, also after a reload;
  only the command that ended the turn shows Codex's "aborted by user after ..." instead.
- A turn a bridge stop cut off (see session-history-and-recovery.md) ends with a grey "Interrupted · Sesori's bridge
  stopped during this turn" line in the Stopped line's style, after the turn's last loaded message: under the reply
  when it streamed one, under the prompt when the stop came before any output. The turn ends there, so the next
  prompt opens a new turn even with no reply between, in the transcript and in the bridge's prompt index alike.
  The line replaces every Stopped line in that turn, so Claude Code and Codex, which record a bridge
  shutdown like a user Stop, show only the Interrupted line, never both. While
  the turn is the latest, the session is idle and no prompt is on its way, a small "Continue" button sits under the
  line and sends "Your previous turn was interrupted because Sesori's bridge stopped. Any sub-agents, background
  tasks or processes you had running were stopped too, so restart any you still need. Then continue where you left
  off."; it folds away under the line once a later turn appears, so nothing
  above moves. While the session is idle and an edit is open or sending, Continue stays but dims like the locked
  composer, and a tap sends nothing and says why in a popup alert (while an edit is stopping or sending, in the composer's words);
  while the session works, as during an edit's
  Stop and resend, Continue folds away as it does for any working session. Every refused tap answers with an alert
  saying why, including one on a Continue folding away; a tap on a detached reader's frozen view only ever continues the
  turn it sits under, never a newer one, and when refused also returns to the newest rows. An open session view that receives a new unacknowledged interruption declares its view again, so the
  list's label clears while the user is looking. An older bridge sends no interruption and an older app ignores it.
- A turn that failed offers the same small "Continue" button under its red error text while that error is the
  transcript's last message. It sends "Continue where you stopped." like a typed prompt. It shows, dims and answers
  every refused tap by the rules above, and also folds away while auto continuation is on and will continue the turn.
  A turn the user stopped or refused a step of, a composer replaced by the Check setup notice and a read-only chat offer none; a turn a
  bridge stop cut off keeps only the Interrupted line's button. After a reload it follows the error: a harness whose
  history still ends with the failure shows it again. An older bridge sends no kind, so its stopped turns, which show
  as red errors, offer it too.
- A Hermes turn that outlived a bridge crash or kill (see [the shared gateway](../HARNESS_CAPABILITIES.md#the-shared-hermes-gateway))
  is a running turn after the restart: the session is busy with Stop and shows no Interrupted line or Continue, a new
  message waits and goes out once when it ends, and its answer then appears, in an open chat and in one opened later.
  Stop ends exactly that turn and drops the waiting messages. When Hermes does not confirm the stop, a "Session not
  stopped" dialog says the harness is still working on a turn from before Sesori restarted, and the turn and the waiting
  messages stay. An older app shows its general "couldn't safely stop" text there. If the turn is really gone, the
  Interrupted line and Continue appear as usual.
- The prompt after a Stop is answered on every harness, including a Stop pressed while the session was idle. Hermes
  refuses the next prompt when a cancel reaches its idle session, so the bridge sends Hermes no cancel then.
- Every stop the bridge attempts logs one info line, "Stopping session <id> (source: <source>)", before the stop goes
  out, so a refused, failed or timed-out stop still names its source: a client's Stop, an agent's pause, move, account
  switch or retirement, an archive, a forced plugin stop, a bridge shutdown, or a harness's own stop (an ACP
  stop-and-send for a queued prompt, or a running ACP or Codex turn stopped by deleting its session). Harnesses show the
  agent any stop as the user's, so this line is how to tell them apart. Steering (Claude Code's `next` priority, verified on CLI 2.1.348 and 2.1.353) cancels no running tool.
- A sent prompt stays on screen from send to delivered message. Scrolling while
  it is delivered, or a refresh whose fetch began before a queue event, must not
  blank its row. A wheel or trackpad touch that moves nothing at the newest edge
  leaves the list following, with no jump-to-latest pill. So does a transcript that fits once the keyboard closes,
  whether a swipe on it closed the keyboard or the reader had scrolled up before. The list rises for every send's row rather than moving in one
  frame, typed or dictated, and a send from a little way up rises and glides back as one motion. A send from far up
  moves the rows only with its glide and the composer, with no step on the send's frame or on reaching its row.
  The first prompt in an
  empty transcript shows at once, with nothing to move. A row that has fully eased in, or was there when the list opened,
  doesn't ease in again when scrolling brings it back; one dropped before it had opened does. A dictated send's words glide
  down as it rises, and its bubble is held hidden until they land (see `voice-input.md`).
- The newest row keeps its gap to the composer on every frame the bottom controls change height: through a send, a
  composer growing or shrinking with its text, a needs-you card coming or going, and the first frame of the transcript.
  Those frames move the rows through the transcript's bottom inset without rebuilding them.
- A send with the keyboard down, typed or dictated onto a draft, closes the composer as the send's row rises, on the
  rise's timing: the rows above move one way and stop with it, with no drop afterwards. The layout it leaves fades inside
  the closing box, cut along its top. Under reduced motion the composer's height lands in one frame, and the layout
  it leaves still fades. A layout change without a send, such as clearing the text, still holds the box's height
  through the cross-fade.
- DeepSeek preserves that bridge-facing acceptance contract: the shared ACP
  plugin enqueues and returns while the adapter's `session/prompt` response
  remains pending through owned work, projected output, and durability quiesce.
  The plugin keeps only one prompt in flight per DeepSeek session while allowing
  different sessions to run concurrently. A follow-up accepted during an active
  turn immediately cancels that turn, then dispatches after cancellation and
  durability settlement. Exact advertised slash commands dispatch as commands;
  unknown slash prefixes remain prose.
- A command, skill or MCP prompt run from the command picker shows in the
  transcript as an invocation card, not a chat bubble, when the session's
  harness declares `namesCommandInvocations` and the bridge names the turn
  (`MessageUser.invocation`). The card sits at the leading edge and fits its
  content up to the bubble's maximum width: a kind tag worded as in the picker
  (Command, Skill, MCP, or Custom when the kind is unknown), "You ran /name",
  then the arguments as Markdown and any attachments. It is a label, not a
  button: no ink or press state, no disclosure, no button role for screen
  readers, which hear "You ran skill {name}" (command, MCP prompt, or just
  "You ran {name}" for Custom) and the arguments; when it has
  arguments, its message menu copies or selects them as on other turns
  ([session edit and fork](session-edit-and-fork.md)). The card keeps one shape
  from "Sending…" through queued (with Cancel), failed (with Retry and Remove)
  and confirmed: only the status rail under its leading edge changes, fading
  over 240 ms (at once under reduced motion). The app decides card or bubble
  only from bridge data (the plugin capability, a bridge-queued entry's
  `commandSource`, the confirmed turn's `invocation`) or from the source of the
  command the user staged, never by parsing `/name` out of the text, and keeps
  that shape for the whole turn. A command staged with no known source sends
  as a Custom card from the start. A bridge that predates the capability, or a
  harness that doesn't declare it, shows the bubble below for the whole turn.
  Per-harness naming is in `docs/HARNESS_CAPABILITIES.md` under "Command and
  skill run names".
- The message text still carries the run as typed for older apps, which show
  the user's bubble as `/name args`, live and after history load, while the
  harness still receives its own invocation. An OpenCode 2 skill turn reaches the server as
  the typed arguments with the skill attached; the bubble shows `/skill args`
  from that attachment, and a skill mentioned inside the text keeps the text
  unchanged. A Codex skill is sent as `$name args` with a structured `skill`
  input; the bubble shows `/name args` only when the user item names that
  skill, and the injected `<skill>` body stays hidden after reload. Pi expands
  a prompt template or `/skill:name` into the stored user message; the live
  bubble takes the typed text from the pending command, and history decodes
  Pi's `<skill>` block back to `/skill:name args`. Oh My Pi lists its
  `skill:<name>` commands as skills, and history names a replayed skill prompt
  as `/skill:name args`, never the injected body. Harness
  exceptions are listed in `docs/HARNESS_CAPABILITIES.md`
  under "Command and skill bubbles".
- Every send carries a client-generated prompt id, stable across retries. The
  bridge persists each id a session accepts for 30 days and answers a repeat
  as an idempotent success without reaching the plugin, so a retry of a send
  whose response was lost never becomes a second turn on any harness, even
  after the plugin reaped its idle state or the bridge restarted. When an
  accepted prompt completes without either a bridge-queue entry or a
  transcript representation, the bridge emits the terminal
  `session.prompt-settled` event with that prompt id. Clients remove only the
  matching optimistic copy and resume FIFO delivery. Event-before-response and
  response-before-event order both settle once; pre-acceptance failure emits no
  settlement and remains retryable. The event is additive: older clients ignore
  it and retain snapshot reconciliation, while newer clients keep that same
  fallback with older bridges.
- An edited prompt sent through `POST /session/rewind` is a send like any
  other: the same prompt id dedup, attachment delivery, stale-options
  invalidation and prompt-defaults update apply. Its branch refusals answer
  `SessionBranchErrorResponse` instead of `SendPromptErrorResponse`; an
  archived session still answers the shared archived rejection
  ([session edit and fork](session-edit-and-fork.md)). Editing the first
  message moves the same session onto a new harness session; clients see one
  continuous session.
- Messages the bridge has not listed and the chat has not shown survive closing
  the app, in order, with their prompt id and picks
  ([client persistence](client-persistence.md)). One
  that never left the app and is at most a day old shows as waiting and goes out
  by itself once the chat loaded. Any other (failed, on its way when the app
  closed, or older) shows as waiting and holds back later ones until a loaded
  snapshot could tell: found by prompt id in the transcript or the bridge's
  queue it is dropped, otherwise it shows "Couldn’t send", or "May not have been
  sent" once the bridge had accepted it, with Retry and Remove
  and is never resent by itself. A snapshot whose queue read failed, or whose
  store is behind its harness, can't tell. When the newest page does not reach
  back to when the message was sent, older pages are searched too; while one
  can't be loaded the message keeps waiting. Stop leaves a message that may have
  arrived in the list, and one whose files are gone; it returns the others to
  the composer. Thirty days after its first send
  Retry is gone, as the bridge then forgets the prompt id. Attachments are not
  stored: a message that had some says how many couldn't be brought back, while
  it waits and once it is held for the user, and offers only Remove. A chat left
  mid-send and reopened in the same run shows its messages as waiting and sends
  nothing until the earlier send ended; then they are all looked up. A Stop while
  a message is still being recorded as sent keeps it from leaving and returns it
  to the composer.
  An accepted message follows the same rule: a load that can tell and has it
  nowhere shows "May not have been sent" instead of dropping it. When it turns up
  later, live, in a load or on an older page, its row goes by itself; each load
  searches back to when it was sent. The wording is the same for this app's rows
  and the bridge's: known not handed to the harness is "Couldn’t send" (refused,
  never left the device, or listed by the bridge as not sent), handed over or
  unknown is "May not have been sent" (accepted and found nowhere, sent without
  an answer because it timed out or the connection was lost while waiting, or
  listed by the bridge as maybe sent). A 503 answer is "Couldn’t send", as the
  bridge almost always gives it when it never handed the message over (harness not
  running, signed out, bridge shutting down); any other server error (5xx) is "May
  not have been sent", as the bridge doesn't know the outcome. A message from
  before a restart that was never accepted is "Couldn’t send". A launch's
  follow-ups use the same wording. A chat that has its id but not its words yet
  does not count, even when its picture is there: the message stays stored, without Retry and holding back nothing, until they
  arrive. That holds from the moment its empty message arrives, live or in a load.
  A later message that had failed goes back behind an accepted one found nowhere,
  and shows its failure again once it is first in line; a Stop meanwhile leaves
  it in the list, unsent. A picture-only message goes once its picture shows. When
  the app no longer has that picture nothing is left to keep, so any sign of its
  id is enough.
  Known limit: a command that finished without a message in the chat, whose
  listing and settlement both missed this device, also shows "May not have been
  sent", as nothing in a load says that it finished.
- Edit moves an unsent message back into the composer. It sits beside the row's
  other buttons on "Couldn’t send", on "May not have been sent" where Remove is
  offered, and beside Cancel on "Queued"; a message one session handed to another
  has none. The message's text goes in front of what the composer holds, after a
  blank line, its attachments join those already there, and the keyboard opens
  with the caret at the end of the message. The draft on the device holds both
  texts before the row goes, so closing the app can show the message twice but
  never lose it. The row then folds away, or goes at once under reduced motion.
  A message in the bridge's queue is removed there first, its row reading
  "Removing…". If that fails, gets no answer or the device can't store the draft,
  "Couldn’t take the message back. Try again." shows; if the message went out
  meanwhile, "This message was already sent."; while the composer holds an edit of
  a sent message, "Finish or cancel your other edit first." Each time the row and the composer stay as they were. A message whose
  attachments don't fit beside the composer's stays too, with the usual size
  alert, also when others were attached while it was on its way.
  After an unclear answer the row keeps "Removing…" without Edit or Cancel until
  the bridge's queue or the chat says what became of it. If the bridge has it, the
  row's buttons return; if not, the app's own copy shows as "May not have been
  sent". The bridge listing the message only hides that copy, also after an app
  restart, as the list can be from before a removal it still carries out. The copy goes once the chat shows the
  message, the bridge confirms its removal or the user removes it. The draft on the device holds the text until the
  copy is stored. Limits: while offline "Removing…" stays until there is an answer, and with a computer that can't
  tell its queue the row offers nothing until the chat shows the message. Its text can still be copied. Attachments the app no longer has are counted over the composer ("1
  attachment couldn't be brought back") until it is sent or cleared; after an app
  restart the draft holds the text only.
  An edited message is a new one, with its own prompt id. After "May not have been
  sent" the computer may have had the original after all, so both can show.
- A message whose connection was lost before its answer came waits as "Queued"
  and goes out again under its prompt id once connected. Until then its row has
  neither Edit nor Cancel, also after an app restart, as the computer may hold it
  and both would only drop the app's copy. The exception is one whose attachments
  the harness turns out not to take, which could never go out. While the harness
  is blocked no row has Edit, as there is no composer.
- A client send that fails on the connection it started on (a non-stale error
  response or a thrown failure) is held under its message with "Couldn’t send",
  or "May not have been sent" when no answer came, Retry and Remove; later local sends wait behind it. When the harness refused
  the send with a reason its plugin wrote for the user (a 409
  `SendPromptErrorResponse` with code `refused`, such as Codex's model provider
  mismatch, or a process left by a crashed bridge that
  [could not be ended](plugin-setup-and-lifecycle.md)), the reason fades in with the failure as a second line under
  "Couldn’t send", the prompt row easing its height; a long reason stops at
  four lines and tapping it shows the rest. Other failures, and older bridges'
  plain-text answers, show no reason. The reason lives only
  in this surface's memory. Retry resends the same
  prompt id, so the bridge's dedup never runs it twice. A stale-options
  rejection refreshes the options, then compares the refused prompt with them.
  What it was sent with counts as the user's pick, also when it was only the
  default on screen, and a gone pick is never replaced for them: nothing is
  sent, no "Prompt options changed" notice shows, and the message stays with
  its attachments under "Couldn’t send" and a reason that names the pick as the
  app does: "The model “<name>” is no longer available. Check the model and
  effort below, then retry.", "The effort “<name>” is no longer available. Check
  the model and effort below, then retry.", "The agent “<name>” is no longer
  available. Pick another one, then retry." or "The command “/<name>” is no
  longer available. Remove this message and send it another way." Several gone
  picks name one, in the order command, agent, model, effort. A gone command
  offers only Remove. For the others Retry sends once, under the same prompt id,
  with the composer's agent, model, effort, and fast mode at that moment; if
  that is refused too, it fails the same way again. A message waiting behind it
  keeps its own picks through an options refresh and is refused, and held, in
  its own turn. When nothing the prompt names is gone, it is sent again once by
  itself. A harness that is still starting refuses with its own reason, not
  this one. A send cut off
  by a dropped connection is still re-sent after reconnect without a failure.
  A send shows no status line for its first two seconds, its row as tall as the
  delivered message's, so that a normal send never moves the chat when it lands.
  One still in flight then says "Sending to <harness>…", or "Sending" when the
  harness name is unknown: the line fades in while the row eases its height.
  Under reduced motion the line still fades and the row takes its height at once.
- Sends to an archived session are refused in the serialized lane archiving
  uses, so a send cannot slip past a concurrent archive.
- Work enters a short per-plugin admission lane in arrival order, then execution
  is serialized only per session family. Different families can execute
  concurrently on one plugin, and one slow session or plugin must not stall other
  sessions, other plugins, the relay read loop, or catalog reads.
- An ACP agent's `session/update` that arrives before the prompt response that
  ends the turn is mapped into that turn, even when both arrive in one read. A
  fast one-chunk reply or error notice keeps its text in durable history.
  Failure signal: the reply shows live but is an empty assistant message after
  a reload.
- Streaming produces incremental message and part events and a terminal status
  transition back to idle; retry carries attempt, backend-provided message, and
  timing and returns to busy as soon as the retried request streams output again,
  and finalized messages enter durable history matching a history read. A terminal
  provider failure appears as an inline error message and remains visible after
  refresh or reopen. Backend-provided terminal and retry error text is forwarded
  verbatim for every harness; plugins may flatten an error envelope but synthesize
  text only when the backend supplied none. Error notices show as plain text, so
  the Hermes plugin unwraps the inline code spans of its recognised failure copy
  (the backticks go, the words stay). Backend-provided message timestamps
  remain present through live updates and durable-history reloads, using the
  backend's authoritative source for each path. Internal backend command records
  are not rendered as conversation messages or used as assistant model attribution.
- Reasoning uses an unboxed activity row with 14px body text, a bounded live-tail
  preview, and a one-line Markdown-stripped completed preview; the live tail
  shows rendered words too: a marker pair resolves once it closes, and the
  opening marker of an emphasis still streaming at the start of the line is
  hidden. Tap or keyboard
  activation opens the same full, selectable reasoning modal; its streaming
  follow/detach behavior is unchanged. A long finished thought shows a spinner
  until the modal's entry transition ends, so the ripple and transition never
  stall; a streaming thought shows at once, pinned to its tail. Only active reasoning and provider retry
  statuses shimmer; reduced motion leaves their labels visible without animation.
  Retry history is neutral rather than success-coloured. Active retries keep the
  complete backend error below a “Retrying” status, unless the newest message
  shows the retry itself, as on OpenCode; terminal errors remain red,
  leading-aligned and untruncated. Both themes and narrow panes with enlarged text
  must retain readable content and an accessible reasoning disclosure.
- Claude user prompts appear in the live transcript from the CLI's replayed
  stdin echo under their transcript uuid, so a follow-up prompt stays visible
  and a later transcript backfill converges on the same message instead of
  duplicating it. The bridge worktree context envelope is stripped from the
  echo, and a slash command renders one synthetic user message because its
  echo is the CLI's internal command envelope. Switching the model from the
  picker adds no `/model` message to the history or to a sent transcript, while
  a `/model` the user sends stays visible.
- Codex user prompts use the same visible content live and after rollout replay:
  the bridge worktree context envelope and the tags Codex writes around a local
  image are hidden, authored text items remain a blank line apart, and
  bounded inline images render as file parts. An attachment-only initial prompt
  therefore remains visible without exposing the generated context. A plain
  follow-up is sent immediately through `turn/start`; Codex's app server starts
  a turn while idle and steers the active turn while busy, preserving the
  client user-message id in either case. Native `compact`, which produces no
  turn or user-message identity, settles its accepted prompt explicitly instead
  of leaving the optimistic command visible. The bridge keeps the authoritative
  active turn until its terminal event even when an older app server returns a
  separate submission id for the steering request.
- Codex spawn calls render as one inline subtask card in the direct parent's
  chat and open the exact child transcript. Current persisted
  `item_completed/SubAgentActivity` identity replaces the generic
  `spawn_agent` card only by matching parent-local call id, so duplicate
  descriptions and reversed activity order cannot cross-bind. Normal encrypted
  child input keeps the exact matching spawn message; parent user history,
  labels, timing, ordering, and envelope headers are never prompt provenance.
  A complete child-owned plaintext `NEW_TASK` payload may replace that fallback
  only for the initial child turn. That same initial turn owns the first
  completed, failed, or cancelled terminal on live and replay paths; later
  resumed input and terminals cannot rewrite the tile. Completing the spawn
  call or parent turn does not stop its spinner while the child runs, and a
  later close cannot overwrite a terminal result. Readable child nicknames and
  titles are preserved; raw path fallbacks such as
  `/root/architecture_review_1271` display as `Architecture review · 1271`.
  A missing/mismatched activity leaves the generic spawn tool card.
- A Codex `wait_agent` call renders as an ordinary tool row reading "Waiting
  for N sub-agents" ("1 sub-agent" singular; "sub-agents" with no count when
  the call names no targets), then "Waited for N sub-agents" with the same
  count rules once it ends. Live and after reload render alike for calls this
  bridge projected; a transcript the bridge cached before this mapping keeps
  its raw card. It never shows the raw tool name or its JSON arguments.
  Failure signal: a "Wait_agent" row or a `{"targets":…}` detail in a session
  recorded with this bridge.
- A Codex root remains effectively busy after its own turn completes while any
  tracked descendant turn is running. The root's idle status and completion
  signal are deferred and released exactly once after the last child settles;
  the `subAgentActivity started` fact counts as work immediately even when an
  earlier pre-start status said idle. An accepted resumed turn also keeps its
  child and root provisionally busy before `turn/started` arrives.
  Active-session summaries keep `mainAgentRunning` specific to the root, list
  busy child thread ids, and roll a child's pending permission or question up
  to the root's awaiting-input state and pending-input snapshot, including a
  restored request with no live status and a request that arrives while
  metadata-only `thread/read(includeTurns: false)` is still enriching the spawn.
  A stop or deletion accepted before
  the child's `turn/started` queues its interrupt until the turn id arrives.
  Closing an active child emits its idle status before any deferred root release.
  Unloading a completed child (`notLoaded`) keeps it idle and does not make its
  parent busy again.
- Claude Code: a message the bridge fails to read or handle is dropped alone: the log names the session,
  the step, the error's type and its stack trace, never its text or the message, the next message is handled, and other
  chats go on. When the dropped message is a readable line that ends a turn, that chat's turn ends as failed, whatever
  session the message names. A dropped control reply ends its request at the usual timeout.
- Codex, OpenCode 2 and the ACP harnesses: a message the bridge fails to read or handle is dropped alone too, live and in
  a history replay, and the log never holds its text. A damaged request from Codex or an ACP harness gets an error
  answer, so the harness doesn't wait for one.
- Claude Code: a slash command sent while a background sub-agent works ends with its own result: the session goes back
  to idle, and prompts and Sesori notices sent after it settle and arrive as usual.
- Claude Code: two Sesori notices sent almost together to an idle session, or right after a bridge restart, start one turn
  that reads both. A third notice sent while that turn runs reaches it, and does not wait for its end.
- A notice that waits for the turn's end, such as the one after a bridge restart, never holds back later notices that may
  go into the running turn: they reach the agent during it, and the waiting one goes out once it ends.
- Claude Code: a notice counts as read once Claude Code reports it started. A hard kill of the bridge within about 0.1 s
  after that report can lose the notice; a Stop or an orderly shutdown keeps it.
- A plain Claude prompt sent while its resident process is working is written
  immediately with `priority: next`. Claude absorbs it at the next tool
  boundary when possible, within the active agent turn; otherwise Claude keeps
  it for its own following turn. Several absorbed prompts may share one result,
  while a prompt that starts later settles on that later result. Slash commands
  and model, effort, or permission-mode changes wait for a turn boundary
  instead of changing the active turn.
- Claude Code joins prompts that still wait as a turn ends into one and answers them together. Each prompt still shows
  exactly once, in order, with its own id and prompt id. The same text sent twice shows twice. The transcript names the
  joined prompts but not where each one ends, so a session read again from it shows them apart only when that is certain,
  as with plain text prompts. Otherwise, such as when one has text and a picture, it shows one message with all of their
  content. Failure signal: the first prompt's text also appears in the next one, or a joined prompt stays queued.
  Verified live on Claude Code 2.1.354.
- A Claude session stays busy while any background sub-agent or workflow the
  CLI reported (`task_started`) is still running, even after the launching
  turn's result, and returns to idle only after the last task notification and
  the wake-up turn it triggers settle. A shell (`local_bash`) left running
  after the turn's result does not keep it busy: the reply is done, so the
  session goes idle and the composer shows Send when the reply ends. The process stays resident (no idle reap, and a plugin
  update waits) until the shell ends. Its completion wakes the agent into a
  new busy turn, and a prompt sent while it runs
  starts a normal turn at once, neither queued nor steering. Changing effort
  restarts Claude Code, which stops its background commands; a model change
  keeps them. Failure signal: a
  session with only a shell left running stays busy, the shell dies with an
  idle reap, or a prompt sent meanwhile is held. The activity
  summary tells the work apart: a background workflow is the main agent's own
  work and keeps `mainAgentRunning` true, while a shell (`local_bash`, from
  `Bash` or `Monitor`) still running after the turn's result is listed in
  `backgroundCommands` with the main agent stopped, and stays listed while
  the session is idle. Each entry carries the
  task id, the first line of its command capped at 200 characters (null when
  no tool call named it), its start time, and `stoppable`. Mid-turn a shell
  stays main-agent work, since the CLI announces foreground shells with the
  same frame. Background sub-agents alone report as running child sessions
  with the main agent stopped. A task a sub-agent runs itself
  (`owned_by_subagent`, such as its own Bash call) is that sub-agent's work
  while any sub-agent runs. A shell it leaves running is listed as a
  background command only once no sub-agent runs, and then leaves the session
  idle like any other shell. Its completion opens no main-agent wake-up turn:
  the CLI delivers it to the sub-agent. A
  sub-agent's busy or idle status and an API retry's start or recovery each
  republish the summary, so the list's background-task count and Retrying
  label move with the transcript mid-turn. A background sub-agent's permission ask is its own work too:
  it never sets `mainAgentRunning`. While the ask waits on the user, its
  permission card stands in for the sub-agent row, as for any waiting
  question or permission; once it is answered the row is back. Under YOLO the bridge answers every ask before a client sees
  it, so the row stays up. Failure signal: the transcript's sub-agent row
  vanishes seconds after a background sub-agent starts running tools (under
  YOLO, at its first tool call that misses an allow rule), once one of its
  background shells finishes, or after one of its permission asks is
  answered. The CLI's
  `<task-notification>` delivery records are internal: they finalize the
  matching subtask and are never rendered as user messages, while user text
  that merely discusses the envelope stays visible. Forwarded sub-agent frames
  render in the sub-agent's child session, never as a root turn.
- `POST /session/background-command/stop` stops one listed command and
  answers `stopped`, or `refused` with a sentence for the user. Claude sends
  `stop_task`; the CLI ends the shell with `status: stopped`, which opens no
  wake-up turn and, after the turn already ended, no second idle. A command
  that already ended answers `stopped`. A harness without the capability
  answers `refused` with a sentence saying it cannot stop the command. Failure signal: a stopped command stays listed,
  starts a wake-up turn, or opens a second idle.
- When a resumed Claude process closes a background task its transcript left
  running (`task_notification` with `reason: unfinished_at_resume`), the CLI
  ends that notice with a result of its own (`origin.kind:
  task-notification`) before it reads the prompt that woke the process. The
  prompt stays busy until its own result. Failure signal: a prompt sent to a
  session whose last run left a background task going flashes idle before
  its reply streams, or its error never surfaces as the prompt's turn error.
- Grok's autonomous wake-up turn, which no prompt settles, finalizes its
  streamed text when its `turn_completed` releases the root hold, and a tool
  call Grok reported `completed` stays completed when it moves a shell to the
  background and streams more output as `in_progress`. Failure signal: the
  sub-agent row stays hidden behind a stale streaming reply or a finished
  command card that reopened as running.
- Grok 2 (checked on 2.0.25) no longer announces that turn with `will_wake`;
  its `_x.ai/queue/changed` names it as `remote-turn-<turn>`. The root is busy
  from then on, also when it had already gone idle, until the `turn_completed`
  of `subagent-completed-<child>#<turn>`, the queue naming another turn (one of
  Grok's own keeps it busy with a reply of its own), or the end of the Grok
  process. An empty queue doesn't end it. A turn opens once: a late or repeated
  start after its end changes nothing, until the session is deleted or the
  process ends. A message sent meanwhile cancels the turn, as on Grok 1, which
  cuts its answer off, and waits in the bridge for its completion before it goes
  out. Grok 1 keeps using `will_wake`. On both, Stop ends the turn even when Grok
  reports nothing more. Known limit: if Grok never sent the completion (not seen;
  it came for cancelled, refused and failed turns too), the chat would stay busy
  until Stop or until Grok starts another turn of its own. The user's own message
  would wait and not free it. Failure signal: the chat shows idle before the
  answer to a finished background sub-agent arrives, two replies are glued into
  one, or the chat stays busy, or a new message waits, with nothing running.
- The bridge's OpenCode session lists (read by v1.16 apps) and the chat agree on a running session. An OpenCode
  v2 session that starts while the bridge's cold start lists sessions still
  shows running in the list once the cold start reads its details. An OpenCode
  v1 status of an unknown type keeps the session's last known activity, as the
  chat does, instead of dropping it from the summary. Failure signal: the
  bridge lists the session as idle while the open chat shows Working.
- Claude tasks, OpenCode child sessions, and Grok children expose scoped stop.
  The client first asks with `confirm`; while sub-agents
  run the bridge refuses with the running count and whether the main agent is
  mid-turn, and the app shows a confirmation: with the main agent idle, "Stop N
  sub-agents"; with the main agent running, "Stop main agent and N sub-agents".
  Dismissing leaves everything running. "Stop main agent only" (`keep`) is
  offered only when the rejection declares `mainAgentOnlySupported`; none
  of these harnesses can interrupt a running main agent without its sub-agents,
  so all three report false and refuse `keep` during a live main turn with the
  running count. With the main agent idle `keep` is honored: the Claude process
  stays resident, the sub-agents continue, and their later wake-up turn renders. `stop` interrupts and tears
  down, cancelling every sub-agent. With no sub-agents running, stop behaves
  as before with no dialog. An older app stops everything; an older bridge
  ignores the scope.
  OpenCode retains legacy client fallback: its observed-child snapshot does not
  prove atomic subtree completion across separate HTTP/SSE channels. OpenCode v2
  counts, keeps and stops working sub-agents at any depth, so a background
  grandchild whose parent finished is confirmed like a child. Grok also
  reports false atomic authority: current clients receive root-first native
  cancellation plus exact per-child snapshot fanout, then retain their fallback.
  After generic JSON-RPC unwrapping, each Grok child-cancel ACK must contain the
  native application `{result: {subagentId, cancelled, outcome}}` envelope.
  Missing, non-object, malformed, or synthetic flat responses fail at the typed
  API boundary, which also validates child identity; outcome validation remains
  in the control repository. `cancelled` and `already_finished` ACKs mean work was not
  retained, but only native `subagent_finished` and turn completion settle
  lifecycle state. Named child stop excludes its root and siblings. Corrected
  Grok 1.0.5 production-composition QA after PR #1429 passed
  active-root `keep` rejection, exact named-child isolation, idle-child
  retention through autonomous wake-up, `already_finished`, root-first full
  stop with authoritative settlement, fresh-session checks, and runtime reuse.
  Root/child history replay also passed, including exact parent/child links and
  tile prompt equality with the child-owned transcript prompt.
  Root `confirm` reuses its earlier side-effect-free passing run. Zero standard
  permission requests surfaced, so live pending-input coverage remains
  unexecuted. The 2026-09-12 owned-phone run superseded its earlier setup
  blockers and passed visible creation, two-child running state, exact Stop
  copy/count, dismissal without effect, full cancellation,
  same-session/runtime reuse, natural completion, and normal one-time
  permission handling. Its cold child history exposed one stable, non-growing
  duplicate assistant/tool/final sequence after the initial user row. A later
  private structural reproduction proved the final live text was a strict
  prefix of replay around one identical typed tool-call anchor. Local ACP
  identity and repository reconciliation now fix only that exact anchored
  partial-completion shape, with negative coverage for ambiguity, multiplicity,
  order, timestamps, parts, unrelated text, and newer live suffixes. Fixed-build
  phone QA at `0187bb2b10` deduplicated the exact tool anchor, but each of two
  opens showed two pre-tool assistant rows, one tool row, and two post-tool
  assistant rows. The structure was stable and non-growing. The retained live
  final text part was empty rather than the nonempty prefix covered by tests. The exact
  anchored empty-prefix case is covered and implemented. Final owned-phone QA
  on build `493bab1483` passed exactly one initial plus assistant/tool/assistant
  sequence across two cold opens, completing the bounded Grok phone gate.
- Cursor can cancel only its root session; the cancel cascades to every
  native sub-agent. While sub-agents run, `confirm` and `keep` reject
  side-effect-free with the exact running descendant count. `stop` sends one
  root `session/cancel`, resolves pending input for the root and every
  descendant, waits up to 20 seconds, and reports the sub-agents handled; a
  timeout or a surviving sub-agent returns HTTP 502 after cancellation. A stop
  addressed to a sub-agent session returns HTTP 409 `notPerformed` with
  `subAgentStopUnsupported` before any cancel; the client asks the user to
  stop the parent session and keeps queued prompts. An older client decodes
  the reason as unknown and shows the generic refusal, also keeping its queue.
  The root stays busy while any sub-agent runs, so a follow-up prompt uses the
  shared stop-and-send and its root cancel stops every sub-agent, background
  ones included, as on Grok. Live confirmation of the cascade and of the
  refusal on an authenticated Cursor account is pending.
- Codex supports the same side-effect-free `confirm` preflight for any named
  root or child thread. It reports the exact active descendant count, including
  pending-input-only work, plus the named thread's own running state, and offers
  main-agent-only stop because one thread's native interrupt leaves descendants
  alive. `keep` stops only the named thread's active turn, admission, or pending
  input; pure pending input does not fence a later turn start. `stop` targets
  that thread plus every active, pending-admission, or pending-input descendant
  in the request snapshot, never its ancestors or siblings. Each target uses
  its own `turnId`, including a turn
  whose start arrives after Stop. Native notifications remain authoritative for
  settlement. This is per-thread fanout, not atomic subtree authority, so every
  accepted result reports `subAgentsHandled: false` even under atomic opt-in.
  Existing client fallback reads fresh direct children and aggregate statuses
  from the repository only after the root reports descendants unhandled, then
  walks nested topology with sibling branches in parallel. Missing status from
  an available plugin means idle; relevant plugin unavailability or any other
  descendant failure stays ambiguous because root cancellation already succeeded.
  Managed-0.153.4 actual-plugin QA verifies
  root and named-child confirmation, root-only `keep`, named-child subtree
  isolation, full-root snapshot fanout, and native terminal plus plugin-status
  settlement without using natural completion or runtime death. Live pending
  input did not surface; focused automation remains its coverage.
- DeepSeek 0.1.4 supports side-effect-free `confirm` rejection and child-only
  `keep`. For a current-client stop, ACP captures the named native scope plus
  every independently resident descendant root, queues all native subtree STOPs
  before awaiting responses, and waits for all of them. Persisted descendants
  clear queued-only turns without inventing native ownership; retained children
  use exact direct-parent authority. A partial native failure stays observable,
  later prompts survive STOP responses, and lifecycle alone settles busy state.
  Released clients keep named cancellation plus their own child fanout; a current
  client treats an older bridge's `{}` response as no acknowledgment and falls
  back to refreshed visible busy children or its request snapshot during reload.
  `deepseek/input/cancel` remains ordered before later reused-ID input. Other ACP
  harnesses remain unchanged. Phone QA on unchanged published adapter 0.1.4
  passed scope-dialog dismissal, main-only keep, and root stop across an
  independently resumed child and its grandchild after #1379 fixed concurrent
  NDJSON dispatch. Root, child, and grandchild settled idle while the bridge and
  native runtime survived; a later turn completed on the same runtime. Root-owned
  background shell jobs may remain after agent-turn cancellation and do not
  establish failed descendant stop or broader process-stop behavior. This gate
  did not exercise macOS desktop, cold tile/history reload, bridge restart,
  multiple clients, or alternate mobile platforms.
- Pi keeps at most one lazy resident RPC process per active session and allows
  different sessions to run concurrently. A cold resident starts with the
  turn's requested model and thinking level on Pi's command line so
  `session_start` extensions observe the same selection that the turn will use.
  Startup replays and hydrates message identity before live frames attach or a
  turn dispatches. Same-session prompts
  remain FIFO, and same-selection ordinary follow-ups dispatch with Pi's
  `steer` streaming behavior as soon as the preceding prompt is accepted, so Pi
  injects them at the next tool boundary instead of waiting for the run to
  settle. This includes an inherited selection followed by explicit model and
  thinking-level values that match Pi's effective runtime selection, and a run
  whose selection the bridge just applied through Pi's setters; the setters'
  thinking-level echoes do not invalidate that selection. A model or
  thinking-level change remains bridge-queued until the
  current run settles. A Pi stop keeps the session Working in both the session
  list and the chat until Pi acknowledges the abort and its process is torn
  down, then both go idle together. A prompt sent during the stop waits for
  that teardown, runs on a fresh process, and keeps the session busy
  throughout. Pi may run model-backed automatic compaction before it
  acknowledges a prompt, so that preflight uses a turn-scale deadline instead
  of the shorter history/control RPC deadline. The prompt remains visibly
  queued alongside the live compaction row while compaction
  runs, including in snapshots loaded by later viewers, which get the same
  start stamp. On success, Pi and Codex compaction rows keep one part id from
  start to finish, so the row settles in place to completed. A Pi compaction
  that fails or is aborted is re-keyed off its reserved id and becomes a
  failure note, without a session error (a failure whose start was missed
  reports the session error instead); aborting or losing the Pi process moves the
  running row off its reserved id for the bridge's idle sweep to end. DeepSeek
  shows the same live row from its compaction statuses. An accepted prompt remains bridge-queued
  through startup and selection until Pi echoes its correlated user message,
  including an attachment-only echo; it can be
  cancelled before dispatch, and a later send reusing the cancelled prompt id
  succeeds without resurrecting it. If a successful ordinary or
  agent-running command turn omits an echo, Pi maps its stored payload through
  the same user-message path before clearing the queue. A successfully accepted
  slash command that starts no agent work instead emits prompt settlement and
  does not invent a transcript message. Process exit settles dispatched work
  before queued work reconnects.
  A resident Pi extension may initiate a turn after the bridge queue becomes
  idle. Its visible custom message is attributed as system automation live and
  after replay, while assistant/tool output remains agent-authored. The client
  renders automation on a neutral labelled surface, and it cannot replace
  agent/model prompt defaults or completion-notification text. The complete
  busy-to-idle lifecycle still reaches clients and restarts the resident idle
  window instead of being discarded or reaped mid-turn. An older bridge's
  omitted sender decodes as agent, while an older client ignores the additive
  sender field and retains its prior assistant styling.
- Claude user-role messages with native `origin.kind: peer` render as system
  automation live and after transcript replay, including peer records marked
  `isMeta`. Attribution is independent of plugin name, message text and sender
  PID. UUIDs, part IDs and content remain intact; automation carries no
  agent/model/provider defaults. Missing or unmodelled origins remain user
  input, including human-forwarding channels. Ordinary internal metadata,
  transcript-only/sidechain records, task outcomes and tool results retain their
  existing handling. A synthetic peer message cannot consume a pending
  compaction summary. Peer provenance also prevents replay metadata and matching
  content from acknowledging a queued human prompt; the later human echo retains
  its user prompt ID and consumes the queue entry.
  Native Claude Code 2.1.281 was verified with an isolated socket sender and
  loopback model fixture: idle wake-up, peer-origin stdout and persisted history.
  This is not authenticated-provider or full app-to-relay verification.
- A Claude compaction, manual (`/compact`) or automatic, shows one live
  compaction row from its first `compacting` status. Repeated `compacting`
  statuses change nothing. A `compact_result: success` settles the row in
  place at once; the summary frame then fills in the summary, the freed tokens
  (`pre − post` when both are reported) and the trigger, under the same row,
  stamped with the summary's time. A `compact_result: failed` settles it as a
  failure note whose reason is parsed from `compact_error` (the raw error is
  logged), and the CLI's synthetic echo of that error renders nothing. A Stop or process exit mid-compaction leaves the
  running row to the bridge's idle sweep, which ends it as a failure note. An
  older CLI that sends no status frames keeps the
  settled row from the boundary and summary. History rebuilds the settled row
  with its details from the boundary and `isCompactSummary` records; a later
  re-import re-keys a live row to the summary record's id at the same place,
  leaving one row, also after the bridge's own `/compact` bubble, which the
  transcript never has. Verified live on Claude Code 2.1.291.
  An automatic compaction that runs before the CLI echoes the prompt opening
  the turn shows below that prompt: the plugin echoes the prompt first, under
  the uuid its stdin frame carried (the CLI keeps it for its own echo and the
  transcript record), and drops the CLI's later echo. Live order, a reload and
  a re-import all show prompt, then compaction row, and the prompt never
  jumps. A compaction that starts mid-turn, with the opener already echoed,
  leaves a pending mid-turn prompt to its own echo.
- A Claude `<task-notification>` user turn (native `origin.kind:
  task-notification`, or a whole envelope on CLIs without origin) never
  renders as a user bubble, live or after transcript replay. When its tool-use
  id names a known Agent or background Bash task it folds into that tile with
  no row; otherwise (a SendMessage-resumed agent, an unknown or missing
  tool-use id) it renders as one completed Automation step labelled by the
  summary, with the result as output, or failed with the summary as error.
  An unparseable envelope renders as Automation text. Live and replay produce
  the same message id, sender and parts. An unclaimed notification delivered
  while the session is idle has no echoed user frame: its Automation row is
  built from the transcript record as soon as the CLI writes it, so the card
  shows live, before the reply it wakes, and a re-import adds no duplicate.
  Failure signal: the card appears only after leaving and reopening the
  session, or shows twice. A prompt that merely quotes an envelope stays user
  input.
- An OpenCode 2.3.0 background sub-agent's report (a synthetic parent
  message with `metadata.source: subagent`) renders as an Automation row
  holding one finished sub-agent step: agent and description, a link to the
  child session, failed when the report's state is `error`, and the
  envelope's body (`<background-result kind="subagent">` from 2.4.0,
  `<subagent>` before) carried as its output, or as its error detail on
  failure. An envelope that does not parse keeps the whole text. A report
  missing its agent or description keeps the plain Automation text row. Live
  delivery and history reload produce the same message id and part.
- A Sesori notice prompt (the bridge's `[SESORI NOTICE]` frame) shows as a
  Sesori Automation row holding only its summary line, live and after a reload
  or re-import, under the same message id; the agent guidance never shows. It
  opens no prompt turn, never lists as a queued prompt (so Stop never returns
  it to the composer), and leaves the session's last user message time as it
  was. A user prompt that merely quotes a notice stays user input. While the
  agent works on a notice, the Working timer counts from the notice, not from
  the earlier user prompt.
- Some Sesori notices have their own look instead of the Sesori Automation row, live and after a reload:
  - "Sesori now runs on X · date" and "Sesori restarted on X · date" are divider lines.
  - Check-ins, duties that fired (by schedule or script), duties taken over, skills an agent learned and sent
    answers are cards. A duty whose script keeps failing shows a card with the last lines of its output.
    In Sesori's home, an answers card for one page opens that page; for several pages, or one no longer
    listed, it shows the Inbox. Elsewhere it is plain.
  - A notice about something that failed (`failure`) is the automation card in a failed step's red: the tag, with the
    failed step's icon that a screen reader reads as "Failed", and the first paragraph; the rest stays in the text's
    colour. [Sesori MCP](sesori-mcp.md) lists them. An app that predates the kind shows the plain row.
  - A harness move's notice (`harnessChanged`), in Sesori's chat and an agent's alike, is a "Moved to Codex" card
    with "Earlier conversation" and a chevron. A tap anywhere on it opens the conversation from before the move,
    read-only, in the chat's own project, on phone and desktop. A move notice without the detail (an agent's notice
    sent after a bridge restart or a resume) keeps the Sesori Automation row.
  - A one-off task shows only in the chat that asked, Sesori's or an agent's: a line "Started “Check the order
    form” · Codex" where it started, and later a card "“Check the order form” is done · Codex" with the start of its
    answer (up to 600 characters), or "… didn't finish · Codex" with the reason. A tap on either opens the task's
    session, on phone and desktop. Both wrap whole at the largest text size. With an older bridge the start stays an
    ordinary tool step; an older app shows that step and the notice's plain line.
  - A run of agent messages and Sesori's `message_agent` calls folds into one line, "Sesori talked with SEO and
    Billing · N messages". The fold spans rows and sits where the run started. Other steps between those messages
    group right after it. A user message, Sesori's text or another notice ends it.
  - Tapping the fold opens it in place, one line per message, without moving the rows above it. A message that
    arrives while it is open, or a Sending line that gets its text, eases it taller.
  - In Sesori's chat a message opens its sheet (a dialog on desktop): "Sesori → SEO" or "SEO → Sesori", its time,
    the text and, below it, "Reply from …" with the next message the other way between Sesori and that agent,
    anywhere later in the chat, when there is one. A fold holding only one message, or one and its reply, opens
    the sheet straight away; a longer fold opens in place and each known line opens its sheet. The sheet's ⋯ menu
    has "Open SEO", which closes it and opens the agent's page. A Sending, unknown-recipient or failed line opens
    no sheet and is never a reply. Sesori's own message reads its whole text: the tool's output names the stored
    message by `messageId`, and the bridge fills the detail's `text` from its store when it serves the part, live
    and on reload, past the 500 characters plugins keep of the output. For a message the store no longer keeps (it
    keeps an agent's newest 200) the sheet reads the preview, the first 200 characters, shorter when escaping
    would push its detail line past those 500. When the detail's `truncated` says the preview was cut, the
    message, as the sheet's message or as a reply, carries a "Preview" tag. When that message handed the agent a work item, the detail names it (its name cut to 60
    characters) and the sheet shows it as a chip under the text, which also closes the sheet and opens the agent's
    page on its Work tab.
  - Sesori's lines and the share card read `sesoriDetail`, which a `message_agent` or `share_skill` part carries
    only when its output starts with a valid detail line. Without it Sesori's line says Sending, Sent or Couldn't
    send, and a `share_skill` call shows as an ordinary step with no card.
  - Sesori's `share_skill` call shows a "Sesori shared a skill with everyone" card. In Sesori's home it has Undo.
    A failed Undo says so on the card and keeps the button. Undo after a reload, on a share already taken back,
    says it was already undone; on a deleted skill, that the skill is gone. No Undo tap goes unanswered.
- On Claude Code, every prompt Sesori wrote or relayed (notices, wake-ups, PR
  Monitor reports, scheduled runs, quota continuations, send-to-session
  messages) is sent as synthetic, so the model does not read it as the user's.
  It keeps its Sesori Automation look live and after a reload, whether it
  opened a turn or a running turn absorbed it, and the CLI's non-user prefix
  never shows. The expanded body of a slash command Sesori sent stays hidden.
  A prompt the user typed is never marked.
- On Claude Code, a Sesori prompt still steers into the running turn. When a Stop
  comes before the agent read it (mid-tool, so the CLI still held it), the Stop's
  interrupt drops it unread and its row goes away; the bridge then sends it again at
  the idle the Stop ends with, exactly once, as the only row, and an outbox (agent messages, one-off wake-ups) counts
  it as sent only once the agent read it. Later notices to that session wait
  behind it meanwhile and keep their order. A prompt the CLI reports still queued
  is not sent again, and a user's own prompt a Stop drops stays dropped.
- On Claude Code, a Sesori prompt the CLI never read because its process failed to
  start or resume, or exited while the prompt waited behind the running turn, stays
  unsent: its row goes away, an outbox does not count it as sent, and it goes out
  again once a turn the agent replied in ends without an error (or after a bridge
  restart for an outbox), once per such turn however many idles it reports. While
  every turn keeps failing it is not sent again. This holds when the CLI fails at
  once, before the bridge finished recording the send.
- On Pi, a Sesori prompt steered into the running turn that a Stop catches before
  Pi injected it (Pi holds steering until the turn's next step, and the Stop's
  teardown discards it) goes out again at the idle the Stop ends with, exactly once,
  and counts as sent only once Pi injected it. One Pi already injected is not sent again.
- On Pi, a Sesori prompt whose turn failed before Pi injected it (Pi rejected it, or
  its process exited) stays unsent like Claude's above: an outbox does not count it as
  sent, and it goes out again after the session's next turn that ends without an
  error. While every turn keeps failing it is not sent again.
- Pi slash commands are accepted by their correlated response or a matching
  extension dialog and remain in the request's sending state until then rather
  than exposing a cancellable bridge-queue entry. The bridge-synthesized
  `compact` command instead publishes its visible command marker before the
  running compaction row, accepts on Pi's `compaction_start`, then keeps the
  resident busy until the native RPC finishes. Pi's `compaction_end` is handled
  before that reply, even when both arrive in one read, so the row settles
  before the session goes idle. A native compaction that Pi rejects after
  `compaction_start` (for example "Nothing to compact") reports only its
  failure note: the send stays accepted and no session error is raised.
  Commands reject while that session is busy, and a successful
  ordinary command with no agent run crosses `get_state` before emitting prompt
  settlement and returning the lane idle. A notification alone does not prove
  acceptance. Post-acceptance failure, process exit, and abort also settle a
  silent command; failure before response/dialog does not. A command absent from Pi's current project
  catalog is a stale-options rejection, allowing clients to refresh and show it
  as unavailable rather than mistaking the deterministic refusal for a
  transient queued send.
  Abort rejects queued work and replaces the process so hidden steering or
  follow-up input cannot leak into the next turn. Its control acknowledgement
  has a short bound: if Pi waits for queued continuation idleness instead of
  answering, the bridge force-replaces the resident rather than holding later
  sends in the session lane for the general history/control timeout.
- Pi accepts only bounded, valid inline GIF, JPEG, PNG, and WebP data. Paths,
  URLs, non-image data, malformed base64, and oversized images fail visibly
  before admission and are never fetched, stringified, or silently omitted.
- Pi discovers models, thinking levels, and extension, prompt-template, prompt,
  and skill commands through bounded approved no-session probes in normalized
  project directories. Command discovery precedes per-model thinking hydration,
  so a later timeout retains the commands already observed in the partial catalog.
  Pi's bundled `llama` extension advertises itself over RPC but refuses non-TUI
  execution, so the plugin omits commands from that bundled source through an
  explicit exclusion set. Exclusions apply to numbered invocation aliases too;
  user extensions and prompts named `llama` remain available. The bundled `mcp`
  command stays listed because it works over RPC through notifications and
  dialogs. Because Pi omits
  its other built-in TUI commands from `get_commands`, the plugin appends one
  `compact` command and dispatches it through Pi's native `compact` RPC with optional user instructions
  rather than sending `/compact` as a prompt. If an upstream command already owns
  that name, it remains an ordinary slash command and the native action is not
  synthesized. Private instructions remain confined to the RPC while the synthetic
  user marker uses only the user-visible command text. Reuse is project-local and
  independent of per-session process residency, refresh always probes, concurrent
  requests for one project coalesce, and a failed refresh never replaces the last
  coherent snapshot. Dialogs raised during probes are cancelled and never
  enter session UI state. Empty Pi sessions remain lazy until their first prompt
  or command. Creation is published before any buffered turn output. Imported
  parent forks preserve exact lineage. Deleting a root fences descendant work
  and dialogs but physically removes only the named root session artifact.
- Hermes runs turns through ACP v1 over `hermes acp`: initialization uses the
  first non-terminal provider authentication method, image prompt parts remain
  available, streamed updates use the shared ACP normalization, and abort uses
  session cancellation. A follow-up accepted during an active turn uses that
  same cancellation path, then dispatches after the interrupted turn settles.
  Available models come from Hermes's ACP session model state, and the selected
  exact model ID is applied through Hermes's `session/set_model` extension before
  each changed-model turn. A rejected model fails before prompting. Completed
  assistant text is finalized at each tool boundary, so earlier prose in a
  multi-tool turn does not depend on the final turn snapshot. Sesori does not
  call form-elicitation or unadvertised session-close methods to complete an
  ordinary turn.
- Antigravity uses the shared ACP per-session lanes, prompt acceptance,
  cancellation, command delivery and idle recovery. Before each prompt it validates the normalized model/variant tuple,
  maps it to the exact account-advertised native model ID, applies that ID, then forces mode `default`; it never selects
  `auto_edit` or `yolo`. Live and replay assistant, tool and error envelopes carry the same normalized model plus
  High/Medium/Low variant. Updates share the bounded provider normalizer, and an agent-process exit clears
  connection-scoped catalog state before one lazy reconnect restores residency.
- GitHub Copilot runs through the same standard ACP normalization for text,
  reasoning when emitted, tools, statuses, commands, cancellation, and image
  parts. Its complete model/mode/reasoning selection is validated before
  prompt acceptance and applied before dispatch. Different Copilot sessions can
  run independently; prompts within one session remain serialized.
- Grok uses standard ACP normalization for text, reasoning, tools, statuses,
  commands, cancellation, and permission-mediated work. Initial prompts are
  text-only because its initialize result does not advertise image capability.
  The exact model/reasoning tuple is validated and applied before dispatch;
  stale or rejected selection fails visibly without prompting. Different Grok
  sessions run independently while one session remains serialized. Its ACP
  sub-agent extension renders a child subtask and status and keeps the root and
  plugin busy after the root turn settles. The child terminal event is published
  before any derived root idle. A finish with `will_wake: true` atomically swaps
  the child for an autonomous-root hold and releases that hold only on the
  matching `turn_completed` prompt `subagent-completed-<child id>`. A new user
  prompt cancels that autonomous turn and waits for the hold to clear before its
  ACP prompt frame is dispatched. Spawn and non-final finish changes invalidate
  the project summary. Scoped `confirm` and unsupported active-root `keep`
  reject before cancellation or local input mutation. Idle-root child-only
  `keep` writes nothing. Named stop fences only that child's queue and pending
  ACP interaction; full stop fences the immutable named scope before root-first
  and per-child cancellation. Deleting a running child or a root with active
  child work forgets it at once, and the process ends once no session is loaded
  in it (`session-archiving-and-deletion.md`); global interruption,
  process exit, and disposal cancel or clear child activity and holds without
  leaving the root busy or delivering tracker changes to a closed event stream.
- Cursor Task calls render no generic card. A native `subagent_spawned`
  opens one tile linked to the child session under its direct parent, with
  the Task input's prompt when present, else the spawn's `task`, and
  `subagent_state_update` settles it: `completed`, `failed` as error, `cancelled`, and `disconnected` as error;
  an unknown state leaves the child running. A resumed sub-agent run is a new
  `<agentId>.<n>` child. Each child's last text or reasoning is finalized
  when it settles, and reasoning streamed before the Task is finalized at the
  suppressed card. Replay keeps its childless tiles.
- Existing-session ACP prompts remain bridge-queued while an earlier same-session
  turn, resume, or selection blocks their `session/prompt` frame. ACP v1 has no standard steering operation, so Sesori
  never sends overlapping prompt requests. It does define `session/cancel`:
  the shared ACP plugin therefore gives every harness active-turn
  stop-and-send, immediately cancelling the active turn and
  dispatching the queued input after cancellation settles. Further already-queued
  inputs retain FIFO order; natural-completion queueing is not valid production
  behavior for the user's own prompts. A Sesori prompt (a notice, an agent message,
  a send-to-session handoff) never cancels the agent's running work and never waits in
  the harness queue: wherever a user prompt would stop-and-send, the plugin defers it
  and the bridge sends it again at the session's next idle (event-driven, no polling).
  A Stop with a notice pending sends it at the idle the Stop ends with; an agent
  message still pending at a bridge restart is sent again after it, once; a deleted or
  archived session drops it. Once a notice is deferred, later notices to that session
  wait behind it and go out in the order they came, agent messages included across
  a restart, but for a minute at most once it is its turn: then they go ahead of it. Only an agent's
  opening notice, a notice whose harness failed before the agent read it, and one refused because a process an earlier
  bridge left in the folder still runs, hold the others back for longer. The refused one goes out once the
  running attempt to end that process succeeds, and otherwise tries again every minute and at an idle; other refusals drop a notice. A one-off wake-up is removed only once it was really sent. A user's Stop
  never waits behind a notice whose steering the harness holds. When the harness still takes that notice after the Stop,
  it is not sent again; it goes out again, once, only when the harness refused or dropped it. A send-to-session
  into a busy target keeps the source listed as sending until the target's turn ends,
  then delivers, unless the target was paused, retired or moved meanwhile. Antigravity, Cursor, Hermes, DeepSeek, Copilot, Grok, and Muse (which
  advertises no steering over ACP) always use it. OMP instead steers a prompt follow-up into its running prompt turn
  through `_session/steering` when the process advertises
  `_meta.steering.supported`: the row shows Sending without Cancel, and once OMP
  reports it injected, its user message appears and the running turn continues
  without a cancel or a second `session/prompt`. OMP slash commands, a
  follow-up that changes the model, variant or agent, one behind another
  waiting prompt, and a failed or unrecognised steering reply (logged) keep
  stop-and-send for the user's prompts; Sesori's is deferred as above, and counts as
  sent only once OMP injected it. A user prompt sent while a Sesori prompt's steering
  fails still stops the turn and goes first. A user follow-up OMP does not admit returns to Queued and
  dispatches after the running turn without a cancel. From OMP 18.20.1 a
  prompt that starts a background job (or live sub-agents) stays open until
  the job ends plus a short follow-up turn, so the session stays busy and a
  follow-up in that window returns to Queued and dispatches afterwards; Stop
  ends the prompt at once but not the job, and the next prompt stays open
  until the old job finishes (verified live on 18.21.0, 2026-11-16). On OMP
  before 18.20.1, a prompt OMP rejects with `-32003` because it runs a turn
  of its own (a background-job wake) keeps its sent row and a busy session,
  and is resent every second until OMP takes it; Stop ends the wait with no
  error, and after 30 minutes the rejection shows as the inline error below.
  A second follow-up sent
  while the first is still Sending waits for it and steers only once the first
  was injected, so it never overtakes it. An abort while a follow-up is Sending
  removes it, and a late reply never publishes it. The running turn's reply to
  a steered follow-up opens a new assistant message below it. A steered
  follow-up leaves a pending permission or form request open and answerable;
  the turn continues after the reply. Their
  synthetic user transcript message is published only after its frame is
  synchronously admitted to the agent's stdin. The shared NDJSON transport
  relies on one IOSink's FIFO admission rather than per-request flushing, so
  concurrent requests and notifications preserve order without binding the sink;
  an asynchronous stdin failure is logged and fails every pending response with
  the original error. A prompt rejected after that dispatch
  renders a durable inline error, preserving the agent's diagnostic detail
  rather than transitioning silently to idle. The shared 30-minute ACP prompt
  safety bound measures same-session inactivity, not total turn duration:
  matching inbound notifications or server requests restart it, while activity
  from another concurrently running session does not. Follow-up and replayed user
  messages preserve ordered text and bounded data-backed image parts, including
  attachment-only prompts. Initial projection contains only normalized
  user-visible text plus those images; injected context, local paths, and URLs
  remain absent. OMP runs different sessions concurrently because its permission
  and form requests carry explicit session IDs.
- DeepSeek maps text, reasoning, tools, plans, title/config updates, compaction
  start and completion, and bounded warning errors through standard ACP plus its narrow
  status and sub-agent extensions. Lifecycle frames arriving while the accepted
  prompt is still writing stay buffered behind its user-message publication.
  A compaction start adds a live-only compaction row stamped by the bridge, and
  its completion settles that row in place; a completion without a recorded
  start, or after the next turn began, reports only the session compaction.
  Retry notifications are validated but intentionally emit no shared event
  because DeepSeek does not supply the timing required by the shared retry
  state and the active turn is already busy.
- Normalized user-message events feed the durable user-side activity marker used
  to order running roots. Known event times are applied monotonically. Backend
  input represented as a user message, including automatic compaction or other
  generated input, can therefore count; the marker does not claim perfect human
  provenance.
- Prompt defaults update after a successful send and are published so other
  surfaces converge. Backend-originated mode changes such as an approved plan
  exit also persist and publish their effective defaults. A defaults-write
  failure must not fail the send. Abort stops the turn with an observable
  outcome, and the next turn starts without
  recovery output from the interrupted backend process.
- Opening an existing session that required a first or externally stale history
  replay adopts and persists the latest assistant/error transcript selection,
  including an OpenCode effort variant. Other opens select valid persisted
  prompt defaults first and otherwise continue with the latest assistant/error
  transcript model before falling back to agent or catalog defaults.
- A session keeps its own model (its recorded prompt defaults, otherwise its
  transcript model) even when the harness's catalog does not list it. The pill
  shows that model, plus the recorded effort as the only variant, from the
  first frame with or without a cached catalog, and neither changes when an
  options refresh, silent refresh, reconnect, or queued-prompt revalidation
  runs. The next prompt goes to that model; if the harness cannot run it, the
  send fails through the normal failure path and the user picks another model.
  A model the user picks replaces it and is kept afterwards; once the selection
  is no longer the session's own, a refresh corrects anything the catalog does
  not offer as before. Signal: the pill opens on one model and flips to another
  without a user pick.
- Everything else the catalog is asked to supply must be something it still
  advertises as available: an agent's declared model and a queued prompt's
  model that is not the session's own are validated before being adopted, so an
  agent naming a model this catalog does not carry does not put it in the
  composer.
- The bridge owns accepted-but-not-yet-visible prompts. An entry appears in the
  session snapshot and full-list `session.queued-prompts` events, survives
  leaving the screen, locking the phone, and reconnecting, and is visible to
  every client of that bridge. A normal Claude prompt usually dispatches as
  steering immediately and remains represented only until its replayed user
  message lands; Pi similarly remains represented until its correlated echo.
  Entries still waiting for process startup, an earlier turn or command, or a
  selection boundary can be cancelled individually; cancellation after dispatch
  is refused because the prompt is then governed by Stop. A waiting entry says
  "Queued", with its outline and Cancel, only once two seconds have passed since
  it was sent, the same rule and motion as a slow send's line, so a prompt the
  harness takes promptly never moves the chat on any harness. Until then Cancel
  is not in the tree, so it cannot be tapped, focused or read by a screen reader,
  and one fading out because the entry has moved on takes no tap or focus and is
  gone for a screen reader.
  A message already showing Sending goes straight to Queued, and one showing
  Queued keeps it through rebuilds and scrolling away and back. A waiting entry
  with no local send time shows Queued at once when it was already listed as the
  transcript opened, so nothing rises as the chat settles; one arriving live from
  another surface waits two seconds from when it first appears, and a session's
  first message is timed from Send. Dispatched entries remain visible without a
  cancel action, and take a slow send's status line after two seconds. Older public
  bridges without dispatch ownership retain best-effort cancellation.
  A refused/not-found cancellation surfaces a notice; only success removes a
  row as cancelled. Existing queue events and reconnect snapshots update the
  display. Transport failure retains the row rather than implying cancellation.
  Repeated taps on one prompt share the pending cancellation attempt without
  generating a false refusal, and a failed attempt can be retried. Aborting the
  session clears every remaining plugin-owned entry.
- Stop never loses a typed message. An accepted stop, a stop whose sub-agents
  did not all stop, and an ambiguous stop failure move every queued message the
  transcript does not show yet back into the composer: bridge-queued entries
  (dispatched ones too, since Claude steering a stop interrupts may never be
  echoed), sends awaiting their listing, a failed one, and those staged
  locally, including any staged while the stop ran. They are joined
  oldest first with a blank line between each, ahead of what the composer
  already held; dictated ones keep their voice marking, a command becomes its
  literal `/name args` text, and a staged command chip becomes text too. Images
  this surface still holds come back after the composer's own, so images already
  staged are never pushed past the attachment budget; a bridge entry
  sent from another surface, or past the bounded preview budget, returns its
  words only. Their queued rows leave as the draft fills (an ambiguous failure
  keeps the bridge's rows until its queue event, accepting a possible duplicate
  over a loss). A send still in flight when the stop is answered stays in view
  instead, as the bridge may yet accept it: if it does, it counts as sent,
  stays in view until the transcript shows it, and does not come back, and a message sent after the stop waits behind it; if its
  send fails or times out, it comes back once, after what the stop returned and
  before the user's own words (inside a command staged over them), with its
  images and no Retry, and is not sent again. One the bridge's queue already
  listed, or accepted before the stop was answered, is not in flight: it
  returns with the stop, which dropped it. A refused or not-performed
  stop leaves the queue and composer untouched.
- One prompt renders as one bubble, or one invocation card for a named run,
  that transforms in place: sending (staged
  locally while the POST is in flight, and accepted but not yet listed by the
  bridge) → queued (bridge-owned) → sent (the
  transcript message). The dispatched message carries the prompt id and
  replaces the queued entry in the same client state emission, so no frame
  shows the prompt twice or not at all. A status line showing as its prompt is
  delivered fades out as the row's height eases, with the motion of the line's
  other transitions, on every path to delivery, and so does a queued outline: the
  line takes no tap or focus and is gone for a screen reader from that frame, and
  scrolling away and back doesn't replay it. Reduced motion keeps the fades and
  takes the height at once. Client-staged sends preserve order,
  survive a transient disconnection while the session-detail cubit is alive,
  retain the agent, model, and variant selected at submission, and drain with
  the same prompt id so retries stay idempotent.
- When a plugin rejects a send before acceptance because its agent, model,
  variant, or command is no longer offered, the bridge deletes that
  options-cache row and returns the typed `staleSessionOptions` rejection.
  OpenCode v1 checks a prompt's or slash command's selected agent against fresh
  project options before dispatch, because its asynchronous prompt endpoint
  reports a removed agent only after acceptance and a slow command can outlive
  its fast-fail window. When a v1 slash command or manual-compaction reservation
  collapses a rejection into a generic 500, the plugin checks fresh project
  options and classifies the failure as stale only when the requested selection
  is absent or unavailable. V2 validates explicit agent/model/variant selections
  and rechecks the native command catalog before dispatch; omitted selections
  preserve native defaults. Right after OpenCode v2 starts, it lists a folder's
  models, agents and commands only in part, until it lists the folder's plugins,
  which it does once those on disk have loaded. Nothing is judged or corrected
  by such a partial list: options discovery waits for the load, and so does a
  choice the list lacks before it counts as withdrawn. The picked agent, model
  and effort go out unchanged. After about 15 seconds the send is refused with
  "OpenCode is still starting. Try again in a moment." instead; the app keeps
  the message with that reason and Retry. The client force-refreshes the
  options and holds a prompt whose agent, model, effort or command is gone, as
  described above; a prompt that names nothing gone is retried once. Later
  prompts do not overtake a held one, and the refresh changes no waiting
  prompt's picks, order or prompt id. This decision uses the applied catalog
  even when a background options update overtakes the forced refresh. Pi only
  classifies a missing command as stale after complete catalog discovery; an
  incomplete catalog returns a transient failure and keeps the submission queued.
  A failed refresh or second stale
  rejection leaves the prompt visible and queued instead of disappearing or
  entering a retry loop.
- Each plugin stamps that prompt id onto the user-message echo of its own
  dispatch, using the link its backend exposes — Claude's queue entry, ACP's
  accepted send, Pi's dispatcher, Codex's client-supplied identifier, and
  OpenCode's bridge-generated ordered message identifier. V1 manual compaction
  reuses a server-reserved identifier; v2 prompts and fallback compaction carry
  a bridge suffix on a native sortable ID, recoverable from live events and
  history without an in-memory correlation map. OpenCode's own TUI must show a Sesori-sent
  prompt once. Claude matches an image echo by its text and block order
  only, including an image echo that omits the usual replay marker, because
  the CLI adds metadata and re-encodes large images (a large PNG echoes as a
  different JPEG); a large image prompt must not stay "Sending" once its
  message is visible. OpenCode v1 also correlates slash commands; v2 custom
  commands have the native limitation recorded below. V2 compaction settles
  only from a completed or failed native snapshot, never its running row or
  enqueue acknowledgement. A v1 manual compaction's prompt settles from its
  marker echo, not from the summary message's running row; a v1 summary message
  that errors after writing text settles as a failed compaction note instead of
  a turn error, because OpenCode sends that text before the message's final
  error update, while one that errors without text keeps its error message.
  Native commands take precedence over the fallback.
  Compaction renders only the user-entered command arguments; bridge-authored
  guidance remains backend-only. A message authored in the backend's own UI
  carries no prompt id and renders as an ordinary transcript message. A harness
  that publishes no user echo at all leaves the client's own copy to be settled
  by the next snapshot instead.
- Queued and sending text render as the newest rows inside the scrollable
  transcript. They use the same neutral bubble and Markdown rendering as settled
  user text, with local image thumbnails and remote attachment counts. A compact
  status rail and subtle queued outline carry the transient state, both absent for
  a sending or waiting message's first two seconds, while a failed send
  shows at once; reduced motion keeps their fades and drops the
  row's movement. Cancelling a pending prompt does not clear the draft
  or dismiss its keyboard. A held command for one the harness dropped retains its
  arguments, reason, and removal action.
- Read-only, archived, and harness-blocked views retain inline pending bubbles
  even without a composer. Remote cancellation is disabled there; local queued
  submissions remain removable while blocked, except those the harness had
  accepted, but not on read-only routes.
  A turn started on one client is visible to every other client of that bridge.
- Outgoing message bubbles use the neutral raised surface, 12px corners and
  10px padding, aligned right and sized against the available transcript width
  (including desktop split panes). Both user and assistant Markdown use Prego
  14px/20px regular primary text with 1% letter spacing, matching list markers
  and underlined primary-color links in light and dark themes. Streaming and
  settled responses share the same typography; code remains monospace and
  Markdown emphasis, selection, attachments and queued-state cues stay usable.
- Markdown has one structure on phone and desktop in both themes. A fenced code
  block is one quiet box holding its language label, copy button and code: on
  the phone the raised inset tool output uses, with no border; on desktop a
  quieter fill with a hairline border, so it stands off the desktop page. Inline
  code sits on the same soft translucent chip on both, contrasting with whichever
  surface carries it, so a selection highlight painted under the text still
  reads through it.
  Tables show hairline row lines under a bold, left-aligned header
  with no outer grid, and a horizontal rule is one hairline. None of these fall
  back to the SDK's purple-grey Material palette.
  A list number stays on one line, also with three or more digits or large
  text: it starts further left, so the dots stay in line. The same holds in
  questions, permission requests, question pages, To-dos, handoff summaries and
  an agent's pages.
- User and assistant message text containing a raw HTML block renders that
  markup as a literal code block, so a pasted page or error body stays visible
  and copyable instead of being swallowed by the Markdown renderer.
- A selection crossing inline code stays visibly continuous in user bubbles and
  assistant responses alike: the highlight covers the code run instead of
  leaving an unhighlighted gap in the middle of the sentence.
- The transcript shares one text selection: a mouse drag, or a touch
  selection's handle, runs from one message on into the next, reaching past
  the visible edge auto-scrolls, and copying takes every selected message's
  text in order, one line break between messages. Only message text joins it:
  timestamps, status lines and other row chrome stay unselectable. The pinned
  prompt selects on its own.
- The transcript's selection paints as one continuous highlight in the theme's
  selection colour, as a browser does: from the start point to the text's far
  edge, then whole lines, then from the near edge to the end point. It bridges
  the gaps between lines, paragraphs, list items and messages, with no patch
  per line or per bullet, and it stays on the text in the same frame while a
  drag auto-scrolls or the timestamp peek slides the rows.
- While transcript text is selected, the whole list holds still, so a streaming
  reply never moves the highlight, its handles or toolbar, or changes what Copy
  copies. Jump to latest appears as soon as anything new is held back, also at
  the bottom and also when only the streaming reply grew. The list catches up
  once the selection is gone: a tap or click elsewhere, Escape, copying from the
  toolbar or the message's menu on a phone, Jump to latest, sending a message, a
  refresh that removes the selected message, or, while following, scrolling the
  selection out of view. An open message menu hides Jump to latest, which is
  back as the menu closes on text still selected, also once the reply is over.
  Where a tall draft at a large text size leaves no room for it between the
  header and the composer, Jump to latest is gone rather than half covered, and
  is back as soon as it fits, for example once the keyboard closes.
  The reply ending keeps the selection, and so does Cmd/Ctrl+C. On desktop,
  Copy selected text in the menu keeps it too.
  Permission requests, questions and the Stop button sit outside the list and
  stay live; the working row hides as soon as the work ends. A click that selects
  nothing holds nothing.
- Selecting across user, assistant, or reasoning text copies the rendered
  content with readable structure: each transition between vertically stacked
  Markdown blocks contributes exactly one line break regardless of their visual
  spacing, while same-line fragments such as a list bullet and its text retain a
  separating space. Partial selections spanning blocks preserve the same
  boundary instead of joining paragraphs or adding empty lines. Desktop keeps
  those native selection/context-menu surfaces. In its inline composer, Enter
  sends and Shift+Enter inserts a newline, except that an active IME composing
  range retains Enter for candidate confirmation; mobile retains plain Enter as
  newline and Cmd/Ctrl+Enter as the hardware-keyboard send shortcut.
- Live message envelopes render in transcript timestamp order even when events
  arrive out of order; late envelopes append after existing envelopes with the
  same timestamp rather than reordering an established turn. Finalized parts
  that arrive before their envelope are retained and reconciled without showing
  an empty user bubble or switching the composer to follow-up wording.
- Desktop Escape first releases an active text editor; otherwise it dismisses
  only the current popup route. It never turns Escape into ordinary page Back,
  and a closer surface-specific handler such as the image viewer wins.
- Product decision (user, 2026-12-09, repeated 2026-12-23): the transcript flows
  end to end, from the top edge to the bottom edge, and no full-width band,
  surface or scrim ever stands behind the pinned prompt or the composer
  controls. Changing that needs the user's explicit yes; neither Sesori nor an
  agent can approve it. #3110 and #3190 each added such a band, and both were
  rejected. This holds in Sesori's chat and on a session page, on a phone and on
  desktop:
  - Behind the top navigation the transcript dissolves into a soft page-colour
    fade no taller than the navigation itself, with nothing extra below it.
  - Every floating bottom control (each picker, the tasks bar, the composer or
    the voice entry, a needs-you card, a notice, the edit banner, Jump to
    latest) has its own page-coloured halo in its own shape. The words between
    and beside the controls stay visible: halos of neighbours don't add up to
    one band. The halos are painted in one shared layer beneath all controls, so
    none covers the control beside it.
  - The edit banner, needs-you cards and notices are cards with an opaque
    background of their own, so their text never collides with the transcript
    under them.
  - The bottom edge has a slight fade only, as high as the gap under the
    composer, and never reaches up behind the controls. On desktop it stops
    short of the scrollbar's track.
  - A tap, long-press or right-click on a control or its halo's solid part never
    reaches the transcript it hides, while a drag, wheel or trackpad scroll
    there still scrolls it. In the gaps the transcript takes presses as usual.
  - At rest the newest row ends above the topmost control, fully readable.
- When the software keyboard opens, interactive content resizes above it while
  the page surface remains painted underneath it. Rounded or translucent iOS
  keyboards never reveal a black route or platform background around their edges.
- Transcript rows render in a plain reversed list with newest content at the
  bottom. Following stays pinned through appends and streaming growth; scrolling
  away freezes live row content until reattachment, though a live row's time
  keeps counting from its fixed start. Sending, queued, retry,
  streaming, working, and settled rows keep stable identities and transitions.
- A leftward touch, stylus, or trackpad drag across the transcript reveals all
  message timestamps together without changing vertical scroll or follow state,
  then settles closed on release. Every revealed label shares one alignment line
  at the reading column's right edge — the same line for a user bubble, an
  assistant paragraph, a tool or thought group and a code block, whatever width
  the row's own content takes — and a fully revealed label is never clipped at
  any window width. Closed, no label is painted, so none lingers in a wide
  pane's side margin. System-back edges remain reserved on iOS and Android
  gesture navigation, mouse drags remain available for text selection, and a
  horizontal drag inside a fenced code block scrolls only that block.
- A fenced code block sits on the same raised inset as tool output, visible
  against the page in both themes, with its language label and Copy. A block
  longer than 12 lines shows its first 12 under a fade and an “Open all N lines”
  action that opens the whole block in a modal (a dialog on desktop, a sheet on
  the phone), with a very long block behind a spinner until the modal's entry
  transition ends; Copy always takes the whole block.
- Mobile and desktop compose the same transcript and composer presentation for
  messages, queued prompts, tool and subtask output, errors, pending
  interactions, links, image viewing, child-session navigation, text input,
  commands, agent/model selection, abort, and declared image attachments. Each
  shell owns routing, external-link policy, image and keyboard adapters, banners,
  voice capability, and bottom-control composition. Both shells supply the same
  voice capture. Desktop always presents an effective text-first composer even
  when the saved cross-surface preference is voice-first, with the mic as a
  click-to-talk control (click to start, click to transcribe, Escape cancels).

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated shared presentation and desktop shell coverage: representative selectable transcript content renders through the shared session-detail view, the desktop session route is present, and desktop renders the text-first composer and declared attachment actions with the click-to-talk mic. A loaded blocked fixture shows its reason in the composer's place with the transcript still rendered, an unavailable-history fixture shows it full-screen, and neither shows pending-input banners; setup-relevant fixtures retain Harness Settings, authentication-required and unavailable fixtures alone additionally show Check setup, and local queue cancellation remains available. Live plugin, representative: a prompt streams assistant output and returns the session to idle. |
| L2 Routine | Automated core and shared UI: blocked-state calculation covers every reason; reconnect/loading retains the last decision and composer focus/draft until a new result arrives; blocked cubit coverage refuses send, stop, bridge-owned queued-prompt cancellation, question answers and permission replies without remote dispatch; an already-open response dialog closes; local cancellation remains local; loaded transcript/events survive reload overlap and metadata/content failure; restoration refreshes prerequisites before controls return; Check setup sends the setup refresh command for the chat's harness, falls back to a status read when the bridge refuses it, clears the block when the inspection finds the harness ready and shows the new hint when it does not; the notice cross-fades into the composer; Check setup shows its spinner only when the check has not answered within about 300 ms, never on a faster answer, ignores repeat presses and reads as disabled while it checks, keeps the notice and button rects still, swaps at once under reduced motion, and after a login waits for the refresh that brings the composer back, including one queued behind a refresh already in flight; from the full-screen unavailable notice it keeps the notice up through its reload on every outcome, including a dropped connection, and the transcript cross-fades in over it. A send with the keyboard down closes the composer as its row rises, with the rows above moving one way, at once under reduced motion, a tap back into typing during it eases on without a step, and clearing the text still holds the height. Ready dormant/degraded and existing busy queue behavior remain interactive. Live plugin, representative: slash command returns on acceptance; prompt defaults update; first and stale transcript replay reconciles prompt defaults before the opening snapshot is applied; abort stops a turn and reports its outcome; finalized messages are immediately readable from history; a recognized stale option returns the typed rejection only after cache invalidation. Automated bridge coverage proves a repeated accepted prompt or command id succeeds without reaching the plugin, a plugin-rejected send stays retryable with the same id, and accepted ids expire after 30 days. Automated ACP coverage proves same-session activity extends the prompt inactivity deadline while concurrent-session activity does not. Automated Cursor coverage proves that `initialize` enables native sub-agents, Task calls render no generic card, spawn and state frames open and settle one linked child tile (nested, resumed, every known state, unknown state ignored, malformed frames dropped), `cursor/task` is acknowledged but not mapped, root-only stop counts tracked descendants, cascades with one root cancel and reports the sub-agents handled, fails with HTTP 502 on a survivor, and refuses a stop addressed to a sub-agent before any cancel. Automated Pi coverage keeps visible custom messages system-attributed across live and replay without changing agent defaults or completion text, proves inherited-to-explicit and freshly setter-applied matching selections keep steering while real selection changes wait, and covers notification-only command settlement, agent-running command synthesis, pre-acceptance failure, post-acceptance process exit, and abort. Automated client queue coverage proves prompt settlement before and after the send response, including resumed FIFO drain; inline queue bubbles in both input modes, Markdown and attachment previews, transcript scrolling and detached viewport stability, correct local/remote cancellation, dispatched read-only state, legacy best-effort cancellation, repeated-tap coalescing, retry after cancellation failure, a held failed send with same-id Retry and the delayed harness-named sending status, authoritative queue events and failure notices, draft/focus preservation, read-only and blocked visibility, and acceptance/delivery deduplication; a send still in flight at an accepted or ambiguous Stop stays in view and counts as sent once accepted, with a message sent after the Stop waiting behind it, or comes back once after what the Stop returned when its send is refused, times out or names stale options, with its images, after the returned words even under a command staged over them, and is not sent again, while one the bridge already listed, or accepted before the Stop was answered, returns with the Stop and never shows as sent. Automated Claude coverage proves one compaction row from the first `compacting` status through the summary, a failure note with the CLI's echo suppressed, history details from the compact boundary record, and a replay re-keying the live row to its history id with one row left, also behind the bridge's own `/compact` bubbles in the transcript's record order, with a failure note kept through that first re-import. Automated Codex coverage includes native-compaction settlement and holds root idle through a running child, releases it once, rolls child pending input into the root summary, reconciles an already-idle child abort, and proves scoped-stop preflight, named-child isolation, pending-admission fencing, pending-input cancellation, false atomic acknowledgment, and complete attempted fanout on failure. Live Codex plugin coverage exercises side-effect-free confirmation, root-only `keep`, named-child subtree isolation, root full-stop fanout, authoritative terminal evidence plus plugin status, false atomic acknowledgment, and runtime survival. Include pending-input preservation/cancellation when requests are present; plugin-only evidence does not establish client end-to-end coverage. Shared/desktop widget coverage proves Enter versus Shift+Enter policy, active-IME candidate confirmation, unchanged mobile modifier-send behavior, safe Escape popup dismissal, and selectable transcript content. Prego and transcript widget tests paint a selection across messages as one highlight that fills to the text's edges and bridges paragraph, bullet and message gaps, with the text painting no boxes of its own, and repaint it in the layout pass of a scroll rather than a frame later. Automated coverage also proves a sent prompt keeps its row when delivered mid-scroll and across a refresh racing a queue event, and that wheel or trackpad input moving nothing at the newest edge stays following. Prego and session-detail widget tests prove the floating controls stand on one page-coloured surface spanning the pane with the newest row above it on phone and wide panes, that the surface takes taps, long-presses and right-clicks while a wheel or drag beside the controls still scrolls the content, and that it leaves a desktop scrollbar's track clear. It also proves a typed, queued or dictated send's row eases in, a refresh's history twin doesn't, a send from a little way up rises as one motion, and scrolling back to a queued row doesn't ease it in again. It also proves a waiting message's Queued line and Cancel stay absent for two seconds from its send, and that those two seconds neither restart nor blink on a rebuild or after scrolling away and back. Automated turn-end coverage places the Interrupted line after the cut-off turn's last loaded message, ends a turn cut off before any reply so Continue's prompt opens a new turn, draws no Stopped line in the cut-off turn while other turns keep theirs, and offers Continue only while the session is idle with nothing queued, dimmed during an open or sending edit. |
| L3 Release | Client end to end on phone: an existing chat blocked by a representative setup/runtime state keeps navigation, selection/copy and rendered history, opens shared Harness Settings, shows a slow Check setup's spinner in place on the device with nothing moving, and restores controls only after a successful refresh, the notice cross-fading into the composer; a Claude Code gateway auth failure fixed outside Sesori clears with Check setup alone; from the full-screen unavailable notice, a Check setup that loads cross-fades into the transcript with no loading flash. Every supporting production plugin: text, reasoning, tool, and status events stream with consistent normalization and the shared output bound; agent, model, and variant apply per send; streaming and queued feedback, text composer, sending, and abort controls render on both surfaces; voice capture is hold-to-talk on phone and click-to-talk on desktop; a stale selection refreshes, warns, and retries once without losing the queued prompt; and a removed command becomes visibly unavailable and removable without being retried or overtaken. Claude: a stop while a background sub-agent runs shows the scope dialog, cancelling it leaves the tile running and its wake-up turn later arrives, confirming cancels it, and a stop with no sub-agents shows no dialog; the session stays busy until the last sub-agent's wake-up turn settles. OpenCode: a stop while a delegated child session runs shows the scope dialog, cancelling it leaves the child running, confirming aborts the root and the child, and a stop with no running child shows no dialog. Codex: exercise `confirm`, `keep`, and `stop` through the client scope dialog, including named-child scope and client fallback; plugin-only QA does not satisfy this boundary. DeepSeek, Copilot, and Grok cover busy stop-and-send. Copilot additionally covers an exact advertised slash command and reasoning only when its selected model emits it. Grok covers exact model/effort application, accepted-send timing, abort, visible failure, and idle completion without claiming image input. A Pi custom message renders as labelled automation rather than agent output. Every production plugin that names runs: a command and a skill (or MCP prompt where offered), with and without text, show as one invocation card live, after reopening and after a bridge restart; on one representative harness the card keeps its shape through sending, queued with Cancel, and confirmed. Every supporting production plugin: a Stop mid-reply shows the grey Stopped line fading in with nothing above it moving, and the line and the streamed reply stay after a follow-up prompt and an app relaunch. Representative plugin with a headless bridge: `kill -9` and SIGTERM mid-turn, restart, and see the Interrupted line with no Stopped line, the list's "Interrupted" label, Continue sending the prompt that says the turn was interrupted and asks to restart stopped work and continue, and opening the session clearing the label. |
| L4 Extended | Client end to end on macOS desktop and iOS, plus one Android unavailable-to-usable variation against a macOS bridge: cold and live blocks, settings recovery, successful post-recovery send, archive/route-read-only precedence, a second harness remaining usable, and a block triggered from another surface while input or a response dialog is active. Relay integration, every supporting production plugin: a slow or unresponsive plugin leaves other sessions, plugins, and the relay responsive; archived sends and queued-prompt cancels are refused without racing archiving; disconnect and reconnect mid-turn resumes without lost or duplicated parts; bridge-owned prompts survive leaving and reopening in order and appear on a second client; a prompt waiting at a dispatch boundary can be cancelled; a permission reply lands while a command or selection-changing prompt waits behind the running turn; a second client observes the same turn and steering prompt. Two Copilot sessions and two Grok sessions run concurrently while each preserves its own ordering and selection. A named run keeps one card after an event-stream reconnect backfill and an archived-session read; a new app against the previous production bridge, and the previous production app against the new bridge, both show the `/name args` bubble. |
| L5 Full | Client end to end, every supporting production plugin: retry status surfaces with attempt and timing; concurrent sends across sessions and plugins interleave without ordering damage; background and resume mid-turn recovers live state. |

## Exploration Guidance

Vary prompt shape, prompt versus slash command, explicit versus default
agent/model, aborting early versus late, sending while busy to steer at a tool
boundary where supported (including OMP over ACP) or stop-and-send over other
ACP harnesses, sending a command or
selection change that must wait, cancelling before dispatch, leaving and
reopening while an entry is visible, turn length, and client count. Where a
busy follow-up lands also decides its transcript turn; run the busy send with
`transcript-turn-navigation.md`'s follow-up check. For
Antigravity, vary first-turn account defaults, normalized model plus High/Medium/Low variants, exact native dispatch,
live/replay metadata, slash commands, early and late abort, two sessions, process exit and lazy reconnect. For Hermes,
include text and image prompts, tool updates, a permission decision, cold history
replay, and abort after output has started. For DeepSeek, include busy
stop-and-send around tool use or pending input. For Copilot, include prose, an
advertised command, tool use, a selected-option change, a queued follow-up
cancellation, abort, and two independent sessions. For Grok, include text,
reasoning and tool updates, default and changed model/effort, stale selection,
provider failure, early and late abort, busy stop-and-send, and two sessions.
For Grok scoped stop, inspect outbound frames separately from inbound native
progress, exercise both cancel outcomes through the nested application envelope,
and require authoritative lifecycle plus plugin settlement before claiming pass.

## Failure Signals

- A Sesori notice shows its frame or agent guidance, shows as a user bubble or
  queued prompt, returns to the composer on Stop, or changes into a different
  row on reload.
- A user Stop on Pi or OpenCode shows a red row or the harness's abort text ("Pi response aborted", an OpenCode
  abort message) instead of the grey "Stopped" line, live or after a reload; a Claude Code Stop shows an interrupt
  bubble or "No response requested."; a Stop on an ACP harness or OMP shows no
  line or two lines live, a reloaded OMP stop of a reply that produced nothing shows no line, two lines or a red
  "Interrupted by user", or a shutdown reads
  "Stopped"; a real failure reads "Stopped"; a Stopped line shown live is gone after a follow-up prompt and a reload
  while the harness still holds the turn's prompt; a stopped or failed turn loses the text or steps it streamed,
  or a stopped turn loses them after such a reload (Codex's interrupted reply included); or the rows above the line move when it replaces
  the Working row.
- A turn a refused permission ended shows no line, plain "Stopped" or a red row, or loses its line after a reload or a
  bridge restart; or the line shows although the agent went on, after a user Stop, or beside an error.
- A turn a bridge stop cut off shows no Interrupted line, shows it beside a Stopped line, or offers Continue while
  the session works, a prompt is queued or a later turn follows; Continue sends during an open edit, or a refused tap
  shows no alert; Continue sends nothing or sends twice; the prompt
  after a turn cut off before any output joins that turn; a failed turn that ends the transcript offers no Continue, or
  offers it beside a counting auto continuation, under a stopped turn or above a later message; or the list keeps "Interrupted" after the session is opened.
- A Claude compaction shows two rows, a row that stays running after its
  turn, a failure with no note or with the error repeated as a reply, or
  successful-compaction details missing after a reload.
- A known-unusable chat exposes or accepts composer, attachment, command,
  selection, stop, remote-cancel or pending-response mutations; refusal emits
  accepted-send analytics; an open dialog answers instead of closing; or a local
  queued item cannot be cancelled without restoring the harness.
- A cold block hides a servable transcript behind a full-screen notice, renders an
  empty transcript as if history loaded, marks unseen
  content read, or omits its reason/settings path. A live block blanks already
  rendered content, drops buffered events, or allows pagination to trigger a
  backend read while blocked.
- A normal send shows a status line, or the chat moves when its message lands.
- A status line vanishes in one frame as its message is delivered, or fades again after scrolling back.
- "Queued" or Cancel flashes on a prompt the harness takes promptly, on any harness; the chat rises and drops 48 px
  for it; Cancel can be tapped, focused or read while hidden; the two seconds restart or the line blinks on a rebuild
  or after scrolling away and back; a gap shows between Sending and Queued; a row listed as the transcript opens rises
  as it settles; or a dictated message lands anywhere but the row's resting place in a busy session.
- Edit on an unsent row takes another row with the same text, changes the composer without the row leaving, loses
  half-typed text or an attachment without saying so, leaves the message in the bridge's queue, or makes its row vanish
  in one frame; a row the computer may still hold offers Edit or Cancel; a message is there twice, sends twice or is
  gone after a restart once its removal got no answer.
- A failed send silently returns to "Queued", sends a later message ahead of
  it, gets a new prompt id on Retry, or shows "Couldn’t send" for a send that
  only lost its connection or had stale options.
- The harness notice's Check setup only re-reads the status instead of re-inspecting
  setup, so a fix made outside Sesori stays blocked; shows nothing while a slow check
  runs, takes a second press, or reads to screen readers as enabled; its spinner
  flashes on a fast answer, outlives the check, turns back into "Check setup" before
  the composer replaces the notice, or moves the button or the notice; or the notice
  and composer swap in one frame instead of cross-fading.
- A Check setup from the full-screen history-unavailable notice flashes the loading
  view, moves or blinks the notice while it reads, snaps to the transcript or the
  error view in one frame instead of cross-fading, pops the bar's menu in or out,
  shifts the notice or cuts off the error view under large text, or disturbs the
  notice when the harness is still blocked.
- Reconnecting a usable loaded chat replaces the composer with a harness notice,
  drops keyboard focus or interrupts typing while management is still loading;
  a known block disappears merely because its live snapshot was invalidated.
- Controls return after a known block before management and session prerequisites refresh, require a
  route reopen after successful recovery, override archive/route read-only mode,
  or describe a content-load failure as a harness-status failure.
- A slash command holds the client request open for the whole run, a successfully
  accepted silent command remains as an optimistic bubble, settlement removes a
  different prompt or fails to resume FIFO delivery, a pre-acceptance failure is
  incorrectly settled, or a slow plugin blocks unrelated sessions, other plugins,
  or relay traffic.
- An accepted ACP prompt rejection returns the session to idle without a durable
  inline error containing the backend's diagnostic detail. An active ACP turn
  times out after 30 total minutes despite continuing same-session updates, or
  unrelated concurrent-session traffic keeps a silent turn alive.
- Streaming stalls, duplicates or loses parts, shows an empty user bubble,
  orders a fast assistant envelope before its accepted user message, exposes a
  permission before that user or its preceding tool card, or orders a late
  envelope at the wrong transcript position; the session never
  returns to idle. A terminal provider failure returns to idle without showing
  its error, a harness replaces backend-provided terminal or retry error text,
  a plugin status serializes with a private discriminator and is dropped at the
  shared SSE boundary, the error disappears after refresh or reopen, or a live update
  removes a backend-provided message timestamp. An OpenCode v1 prompt, slash
  command, or manual compaction—or a v2 prompt or fallback compaction—leaves
  both its local bubble and backend echo in the transcript.
- Internal backend command records or synthetic model attribution appear in
  the conversation or replayed history. A visible Pi custom message or Claude
  peer-origin message renders as user/agent output, loses its automation
  attribution between live and replay, changes agent/model defaults, or becomes
  completion-notification text. A Claude peer report disappears on history load
  solely because it carries `isMeta`, or ordinary user text is reclassified by
  matching an automation-looking prefix. A Claude task notification appears as
  a user bubble, disappears on history load, or differs between live and
  replay.
- Prompt defaults regress, an approved plan exit does not restore Agent
  across clients and restart, or a defaults-write failure fails the send.
- Reopening or importing a session silently switches its latest transcript
  model to a stale catalog default on the next send.
- A send or cancel succeeds against an archived session, or queued sends reorder, vanish, or
  resend. A stop drops a queued or still-sending message instead of returning
  it to the composer, returns one the transcript already shows, reorders them,
  or overwrites what the composer held. A message sent from the session screen and still
  sending at Stop comes back although the bridge then accepted it, or is
  retried or lost when its send then fails. A follow-up still "Sending to" a
  harness that a gateway or login failure blocks is missing from the composer
  after Check setup, or a delivered one comes back as a draft. A plain Claude prompt sent to a busy resident process waits for the
  running turn to finish before reaching stdin, carries a priority other than
  `next`, or incorrectly reports idle between an active turn and its queued
  continuation. A bridge-queued prompt disappears after leaving and reopening
  the session, a
  retried send with an already-accepted prompt id becomes a duplicate turn
  (including after a plugin idle reap or bridge restart), or the
  queued bubble and its dispatched message render simultaneously. Submitted
  text disappears while bridge acceptance or backend startup is still pending,
  queued feedback becomes composer-pinned rather than scrolling with the transcript,
  or cancellation targets another prompt or clears the draft. A prompt reported
  as dispatched still offers cancellation, an older public bridge loses best-effort
  cancellation, repeated taps produce a false refusal, or a refused cancellation
  hides work as successfully cancelled before it later appears in the transcript.
  Message text renders authored Markdown as literal syntax, or text that embeds
  a raw HTML block loses everything from the first block-level tag onward.
- A stale-option rejection retains the rejected cache row, waits on an
  unrelated options discovery before answering, remains silent, drops the
  staged prompt, changes FIFO order or prompt identity, refreshes and retries
  without a bound, or leaves a corrected selection on a variant the picker does
  not display. A command absent from the refreshed catalog still reads as
  queued, retries automatically, disappears with its authored arguments, or
  allows a later prompt to overtake it. Failed or partial Pi catalog discovery
  presents an unconfirmed command as permanently unavailable.
- Copied chat text runs headings, paragraphs, list bullets, table cells, or
  separate message parts together, or inserts empty lines based on their visual
  spacing instead of one structural line break. Desktop Enter inserts a newline,
  Shift+Enter sends, active IME candidate confirmation submits the draft, Escape
  pops an ordinary cockpit page or bypasses a closer surface handler, or
  transcript context-menu selection disappears.
- A cold Pi process exposes a stale default model or thinking level to startup
  extensions instead of the pending turn's selection, or a cold follow-up wakes
  the process but times out in pre-prompt automatic compaction before reaching
  the agent; an initial or later viewer exposes only
  the queued prompt while compaction is underway; the running row is replaced
  instead of updated when compaction ends, restarts its timer when Pi retries,
  keeps running on its reserved id after an abort or process exit, or a failed
  compaction shows a session error instead of the failure note; a successful
  manual `/compact` flashes "Compaction failed" before it completes, or a
  rejected one also fails the send.
- An abort, permission reply, or question reply stalls behind a send to a
  busy session on the same session lane; concurrent NDJSON dispatch binds stdin,
  reorders control frames and prompts, or loses an asynchronous sink failure; or
  a stop-and-send ACP follow-up waits
  for the active turn to finish naturally instead of cancelling it before dispatch.
  An OMP follow-up steered into a running turn cancels it, is sent twice, or
  never shows its user message; a failed steering request leaves the follow-up
  waiting instead of falling back to stop-and-send; a second follow-up
  overtakes the first; a follow-up aborted while Sending still appears; the
  reply to a steered follow-up lands above it; or a steered follow-up
  dismisses a pending permission or form request.
  A Pi abort waits for the general history/control timeout, lets hidden steering
  resume after Stop, or leaves later sends stuck in their sending state. A
  stopping Pi session reads idle in the bridge's session list while its chat still
  shows Working, or a prompt sent during the stop fails on the stopped process
  or reads idle in the chat while it runs.
- Recovery or interruption artifacts from an aborted turn appear in the next
  user turn.
- One damaged Claude Code message ends the bridge, or leaves its chat busy after the turn ended.
- One damaged message of another harness ends the bridge, or a damaged request leaves the harness waiting forever.
- A Claude session reports idle while a background sub-agent still runs, or
  shows a transient idle between the task notification and its wake-up turn;
  a shell still running after the turn's result, including one a finished
  sub-agent left running, is missing from `backgroundCommands` or keeps
  `mainAgentRunning` true, or keeps the session busy once the turn ended; a
  foreground shell mid-turn is listed as a background command; the list's background-task count or Retrying label lags the
  transcript until the turn ends; a
  `<task-notification>` envelope renders as a user bubble, or a prompt that
  quotes the envelope disappears; sub-agent text appears in the root transcript.
- An OpenCode sub-agent report shows only its description, as a user bubble,
  or without its child link, or differs between live delivery and reload.
- A Codex spawn is absent from the parent chat, appears twice as both a tool
  and a subtask, loses its child link after reload, or stops spinning just
  because the spawn call returned. Machine task paths appear unformatted, or
  formatting changes which child a card opens.
- A Codex root reports idle while a child is starting or still runs, never
  releases its deferred idle after the child settles, emits completion more
  than once, omits a busy child id, omits an awaiting-input root after reconnect,
  reports awaiting input without returning the child's actionable request from
  the root snapshot, accepts a pre-start child stop or deletion without
  interrupting the arriving turn, re-announces deleted child activity, or leaves
  a closed or unloaded child's visible status busy. Scoped-stop confirmation
  mutates input or transport state, counts inactive persisted children, derives the named
  thread's running flag from descendants, touches an ancestor or sibling,
  prevents later snapshot targets after one interrupt fails, claims atomic
  descendant handling, or lets a selected late `turn/started` escape.
- A plain stop kills running Claude sub-agents or OpenCode child sessions
  without asking, the scope dialog appears when none run, a confirmed stop leaves a sub-agent running or the
  session stuck busy, a killed sub-agent leaves the session busy or the stop
  request hanging, or dismissing the dialog stops anything. For DeepSeek, a
  stopped independent descendant or grandchild remains busy without an
  authoritative terminal, concurrent native STOP dispatch crashes the bridge,
  or later accepted input is removed by the earlier Stop.
- An Antigravity turn accepts a stale or mismatched model/variant tuple, sends a normalized rather than exact native
  model ID, omits `default` mode, dispatches after failed selection, applies an unsafe mode, loses normalized
  model/variant or output between live and replay, or reconnects without clearing connection state.
- A Grok turn dispatches before exact model/effort selection settles, accepts a
  stale tuple, overlaps same-session prompts, serializes unrelated sessions, or
  loses text, reasoning, tool, status, or terminal failure output. Child-cancel
  parsing skips the required application `result`, accepts a flat synthetic
  response, loses requested-child identity, or bypasses outcome validation. A child lets
  its root report idle while still running, finishes after the derived root idle,
  fails to invalidate the project summary, drops root busy state between a waking
  child's finish and its autonomous completion, dispatches a user prompt before
  that completion, releases a hold for an unrelated prompt, survives global
  interruption/process exit, or
  leaves tracker events subscribed after plugin disposal.
- A normalized user message fails to advance the existing activity marker, or
  assistant/tool/title-only updates replace an established marker and move the
  running session as if they were user activity.
- Scrolled transcript text collides with the navigation title or a floating
  composer control, or stays clearly legible where it passes under the fade or a
  control's halo; transcript words show beside, between or behind the edit
  banner, the pickers row or any other floating control; a halo paints over a
  neighbouring control; or a halo lags behind its control as it moves, resizes,
  or fades. A press beside the controls opens or follows something in the hidden
  transcript, a wheel, trackpad or drag in the gutters beside the composer
  no longer scrolls it, Jump to latest sits in the fade, or the desktop
  scrollbar's thumb hides behind the surface.
- A live append or streaming update moves a detached viewport, an outgoing
  prompt blanks or duplicates during its sending-to-sent transition, keyboard
  and composer insets obscure newest content, or the keyboard reveals a black
  background around its rounded or translucent edges.
- The transcript trails the composer's height by a frame: the newest row steps too far on a send, then back after a
  slow frame, or the composer closes over it for a frame as it grows.
- The chat rises for a send with the keyboard down and then comes back down as the composer shrinks, or the layout the
  send left paints above the closing box or overflows it.
- A timestamp peek responds from a reserved system-back edge, detaches or
  vertically scrolls the transcript, captures a mouse selection drag, or moves
  while a fenced code block is handling the horizontal drag.
- Revealed timestamps step between rows, follow each message's own right edge
  instead of the reading column's, or a fully revealed label is cut short.
- A command, skill or MCP prompt run on a harness that names runs shows as a
  `/name args` bubble, as a bubble that turns into a card (or back) between
  sending, queued and confirmed, or as a card whose size changes between those
  states; the card takes a tap, shows ink, or is announced as a button; the
  card shows the expanded template or `/name args` instead of the arguments;
  the kind tag doesn't match the picker's kind; or an older bridge or a harness
  without the capability shows a card at all.

## Known Limitations

- Kept unsent messages have three rare gaps. When two devices each send to the same chat while its harness is still
  being checked, and the harness is then turned off, its check fails or the bridge stops, only the first is kept. After
  a kill, the second of two identical Claude Code messages can show as "May not have been sent" although it was. When
  Claude Code's history can't be read and it ignores a repeated message, a Retry leaves the chat looking busy until Stop.
- Invocation cards are accepted with these gaps: turns recorded before the
  bridge named runs keep their bubbles; a command sent by an older app shows
  as a Custom card on a newer surface; a run the harness accepted just before
  a bridge restart, whose user turn reached the bridge only after it, shows
  as a bubble, since the bridge keeps the sent names in memory until the turn
  is stored; and a harness run started outside Sesori is named only where
  the harness's own record names it (see `docs/HARNESS_CAPABILITIES.md`).
- A failed Claude compaction writes no dedicated compaction record, so its
  failure note survives the first history re-import and is gone after the
  next.
- Flutter's selection and clipboard APIs expose selected content as plain text
  only, so chat copy preserves document structure but not Markdown styling or
  metadata such as bold, italics, and hyperlink destinations
  (`flutter/flutter#104206`).
- Harness availability is bounded management evidence, not continuous credential
  validation. A ready provider can reject a turn before setup refresh changes.
  This gate does not recover or persist staged/queued input.
- L3 and above need live backends; an omitted plugin is partial coverage. The
  final DeepSeek phone gate covered scoped stop and ordered pending input only;
  it did not execute the rest of the cross-plugin L3 turn matrix or any desktop
  case.
- Session-detail refresh behavior is under active investigation, so refresh
  churn is recorded as evidence rather than judged pass or fail.
- The bridge's queued prompts live in plugin memory and do not survive a
  bridge restart (the backend process dies with the bridge). Claude, Pi, and
  the ACP family surface adapter-owned entries; OpenCode and Codex hand prompts
  to their backends immediately and therefore do not.
- A send staged locally (POST not yet accepted) is dropped if the session
  screen is left inside that sub-second window; while disconnected, staged
  sends survive only as long as the session-detail cubit is alive.
- The bridge keeps accepted prompt ids for 30 days; a retry delayed past that
  window runs again.
- Pi persists a slash command it did not expand (for example a `pi -p
  "/skill:name args"` run whose skill Pi did not load) exactly as typed, so cold
  replay shows the command with its arguments. The only bridge-owned argument
  text, a dedicated worktree's note after the command token, is stripped by
  bridge core; live API-command presentation retains only the exact
  user-authored arguments.
- Beyond the bounded 2026-09-12 authenticated ACP sub-agent projection probe, Antigravity native turn behavior,
  personal OAuth and cross-target reconnect remain unverified; synthetic ACP composition does not substitute for them.
  The probe establishes no inline-subtask, child-session, descendant-lifecycle, or scoped-stop support.
- Grok inline prompt images and their `session/load` replay are verified only
  against a loopback fake endpoint on 1.0.30 and 1.0.100; see
  [attachments and images](attachments-and-images.md) for the unverified cases.
- Copilot reasoning is model/account dependent; absence is not a failure unless
  the selected advertised configuration is known to emit reasoning. Standard
  ACP plan updates currently produce only an internal todo invalidation that the
  session client ignores and cold replay does not collect, so plan presentation
  is not supported Copilot release coverage.
- A Claude task that never reports a notification keeps the session busy and
  its process resident until a stop, delete, or exit; `background_tasks_changed`
  is not used to reconcile because it precedes the frames it would race.
- Claude Code's only stop primitive (`interrupt`, observed on 2.1.257) stops
  background sub-agents along with a running main turn, so a main-agent-only
  stop exists only while the main agent is idle; interrupting a live main turn
  always stops its sub-agents.
- OpenCode v2 custom commands accept no caller message ID and return no result
  ID, so dispatch can confirm acceptance but cannot correlate a transcript echo
  or fabricate prompt settlement. This includes a native `compact` command if
  advertised; the bridge's fallback compaction has the ID seam described above.
- OpenCode aborts a foreground task child together with its root (the task
  tool cancels it), while background children outlive a root abort; `stop`
  therefore aborts each running child explicitly, and the tracker cannot tell
  the two kinds apart, so main-agent-only is not offered while the root runs.
- Untested Hermes gap (remove this entry once verified): reasoning streaming
  was never observed from Hermes. An explicit chain-of-thought prompt produced
  no `agent_thought_chunk` against the tested model, so thought-part
  normalization is unverified for this harness.

## Sources

- Bridge: `bridge/app/lib/src/services/` (prompt, abort, dispatcher, event,
  chat history), `bridge/app/lib/src/sse/`, and their tests
- Contract: `bridge/sesori_plugin_interface/lib/src/bridge_plugin.dart`;
  `shared/sesori_shared/lib/src/models/sesori/send_prompt_error_response.dart`;
  `shared/sesori_shared/lib/src/models/sesori/sesori_sse_event.dart`;
  `shared/sesori_shared/lib/src/models/sesori/abort_session_request.dart`
- Claude: `bridge/sesori_plugin_claude/lib/src/services/claude_session_service.dart`
  (running tasks, scoped abort) and
  `bridge/sesori_plugin_claude/test/claude_session_service_test.dart`;
  `client/module_app_ui/lib/src/features/session_detail/widgets/session_abort_scope_dialog.dart`
- OpenCode v2: `bridge/sesori_plugin_opencode/lib/src/v2/services/opencode_v2_service.dart`,
  `bridge/sesori_plugin_opencode/lib/src/v2/repositories/v2_message_mapper.dart`,
  `bridge/sesori_plugin_opencode/lib/src/v2/sse/v2_event_mapper.dart`, and the
  write, event-mapper and composed-plugin suites under `bridge/sesori_plugin_opencode/test/v2/`
- Hermes: `bridge/sesori_plugin_hermes/` and the shared ACP plugin implementation
- DeepSeek: `bridge/sesori_plugin_deepseek/` and the shared ACP plugin implementation
- Copilot: `bridge/sesori_plugin_copilot/` and the shared ACP plugin implementation
- Antigravity: `bridge/sesori_plugin_antigravity/` and the shared ACP plugin implementation
- Grok: `bridge/sesori_plugin_grok/` and the shared ACP plugin implementation
- Muse: `bridge/sesori_plugin_muse/` and the shared ACP plugin implementation
- Client gate and shared presentation:
  `client/module_core/lib/src/cubits/session_detail/`,
  `client/module_core/lib/src/services/session_interaction_calculator.dart`,
  `client/module_app_ui/lib/src/features/session_detail/`, and focused session-
  detail/calculator/widget tests
- Product shells: `client/app/lib/features/session_detail/` and
  `client/desktop/lib/features/sessions/desktop_session_detail_screen.dart`
- Plans (discovery only): `.plan/completed/relay-request-concurrency`,
  `internal-chat-history`, `session-refresh-reconnects`
