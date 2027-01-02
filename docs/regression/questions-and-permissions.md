# Questions And Permissions

## Capability

A backend asks for a tool permission or a structured question, the request
reaches every connected surface under the right session, and the user's answer
reaches the backend so the turn continues.

## Required Behavior

- MCP server context can enrich a tool permission; authentication does not grant
  permission to execute it. Typed forms preserve native keys, values, optional
  omission and original-owner settlement. External-action consent uses its own
  request and opens no browser until explicitly requested. It is not an ordinary
  tool approval or a fabricated question. An older released client's legacy
  question reply and reject paths both cancel the typed request; they do not
  submit typed acceptance or semantic decline. The supported
  adapters and cumulative client/relay matrix are in
  [MCP management](mcp-management.md#regression-levels).
- A pending permission carries its tool, description, owning session, display
  root session, and whether an "always" answer is offered. A pending question
  carries its header, prompt, options, which options are the harness's default
  answer, and whether multiple or custom answers are allowed. An older bridge
  omits the default flag and its options arrive unselected.
- The question sheet shows default options selected on arrival, so the user can
  submit at once. A custom answer on an option list is a last "Other" option;
  picking it grows a text field below it and focuses it, and picking another
  single-choice option collapses it. A free-text-only question shows its field
  directly. Submit never ignores a tap: with "Other" picked and its field empty
  the field shows the reason; with a question unanswered the sheet moves to it
  and says why.
- Codex synchronous `request_user_input` requests preserve every question,
  header, ordered option and description. Replies preserve the original
  question IDs and answer ordering, including custom answers and declined rows.
- Codex `request_user_input_async` assistant messages create the same pending
  questions on mobile and desktop. Their options remain selectable and custom
  answers remain available. The tool's immediate `accepted` acknowledgement
  is not shown as a completed question/answer tool card and never counts as
  user input or permission approval.
- An async Codex question remains pending after its originating turn completes.
  Reply and reject send contextual user input to the owning conversation through
  normal turn submission, steering a running turn or starting a turn while idle
  without overriding its model or collaboration mode. A child question appears
  under its display root but the answer goes to that child.
- A question settles only after its backend submission succeeds; a failed async
  submission remains pending for retry. Competing replies or rejections submit
  only once while backend acceptance is pending. Explicit rejection tells Codex
  which questions were declined. Abort, thread close, disconnect and disposal retire
  connection-local async cards without starting new work to report cleanup.
  Historical transcript reads do not recreate already-finished question cards.
- Codex requests containing a secret-input question fail explicitly before any
  card is presented. Masked secret entry is not yet supported; these requests
  must never appear as ordinary plain-text input.
- A Claude Code approval shows what will really run, from the tool's own input:
  a command whole and first, then "Claude's description: …" in ordinary text; a
  file's path, for an edit with the old and new lines; for an MCP or any other
  tool its name and every input value whole, and only the name of a field
  that is called a secret, such as `password`. Without a
  readable input it says "Claude didn't say what it wants to run". A command
  Claude runs without its sandbox has "Runs outside Claude's sandbox." above it,
  and the needs-you card still starts with the command. A sub-agent's
  approval does the same. Failure signal: a Claude approval showing only a
  description, or a command ending in "…".
- Allow once, allow always, and reject each reach the backend with the meaning
  the user chose. Once is never escalated to a broader grant.
- A DeepSeek approval names the command it is about, or the file of an edit, on
  the needs-you card and in the dialog. DeepSeek sends only a step
  id, so the bridge takes the text from the step with that id. When it can't be
  sure, it says "DeepSeek didn't say what it wants to run". From adapter 0.3.2,
  a step that asks for full access says "Runs outside DeepSeek's sandbox." above
  it, and DeepSeek's own reason stands below. Failure signal: an
  approval naming an internal id such as `call_15`, or another step's command.
- Permission dialogs use the shared Prego action sheet in both themes. Like
  the question form, it floats on phone and is a centred dialog on desktop. It
  shows a generic action heading, the complete backend tool label and selectable,
  copyable Markdown description, then full-width stacked **Allow**, optional
  **Always approve**, and **Don’t allow** actions. **Allow** means once only.
  Code blocks in the description wrap rather than side-scroll, so no part of
  an approved command sits off-screen. What a harness asks to run or change is
  such a block (OpenCode, Codex, Antigravity and the ACP harnesses), so it shows
  character for character and never as formatting. Hidden characters, such as
  zero-width and text direction marks, and spaces other than the ordinary one are
  written out as `⟨U+202E⟩`, in Codex's reason and working directory too. So are
  the `|` of a table divider such as `-|-` in the first two lines, and a line
  break in Codex's working directory. Failure
  signal: `*`, `_` or a backtick missing from a command. The needs-you card shows
  the first line and ends in "…" when more follows. A Codex command approval shows the
  exact command verbatim in such a block, then its working directory when
  sent, then "Codex's reason: …"; the needs-you card leads with the command's
  first line. The push of any approval names only who asks and the kind of step
  (see `notifications.md`). Failure signal: a Codex approval showing only
  `exec` and a reason. An OpenCode v2 shell approval shows the whole command as it
  runs, with every `cd`, pipe and line, read from the chat step the request names,
  also after a reload. When that step can't be read, the block is headed
  "OpenCode's summary of the command:", because the request itself lists only
  parts of the command. An OpenCode v2 approval of an added server's
  tool shows `server: tool` and each argument, secret-named ones as
  `[REDACTED]`; when the server can't be told for sure, OpenCode's joined name
  `server_tool` stands there instead. Long details normally scroll above visible actions,
  with a scrollbar and, while more follows, a fade at the lower edge. When the viewport is
  cramped relative to the text scale, the whole sheet scrolls so every decision
  remains reachable; enlarged text can cause this breakpoint to be crossed.
  Keyboard and safe-area insets keep the floating surface clear of system UI.
  Scrim, swipe, or Escape dismissal leaves the request pending; external settlement closes
  it without a reply.
- A Codex file change approval lists every file it touches, one per line, as
  `Create: `, `Edit: ` or `Delete: ` and the path, or `Move: old → new`, which is
  `Move and edit: ` when the content changes too (a kind the bridge doesn't know
  leaves only the path), then "Codex's reason: …"; when Codex named no files it says
  "Codex didn't say which files it wants to change", and lists the ones it did name
  under "Files it named:". Failure signal: an internal method name on the card.
- A Codex request for more access says what it wants (the internet, reading or
  writing), lists every folder and file, and says how long Allow and Always approve
  last: until the answer ends, and for that chat until it has been idle for a while
  or Codex restarts. A command that asks for more access shows the same below its
  working directory, without how long: it holds for that command only. When Codex
  asked for nothing the card says "Codex didn't say which access it wants". Failure
  signal: an internal method name on the card.
- A Codex approval for an added server's tool is labelled `server: tool`. It shows
  Codex's question, then the tool and every argument, whole, with secret-named ones
  as `[REDACTED]`. When Codex offers to remember the tool for good (`persist` has
  `always`), the card also says: "Always approve lets Codex use this tool in every
  chat without asking, until you remove it in Codex's settings (config.toml)." No other
  Codex card says so, a tool of Codex's own apps (`codex_apps`) included. Failure signal:
  `mcpServer/elicitation/request` on the card, or a question without the arguments.
- MCP typed form requests use one shared overlay on both shells. Numeric typing
  remains raw until submission; optional omission stays distinct from false, zero
  and empty text. Validation retains drafts and focus, while closing sends no reply.
  Original-owner settlement advances the existing pending-list scheduler, including
  when SSE arrives before HTTP. See [MCP forms](mcp-management.md#session-forms).
- OpenCode v2 permissions offer Always approve only when the request carries
  non-empty `save` patterns, as OpenCode Desktop does. Without them (a URL with
  no savable site, or a managed `experimental.permission.save` policy that
  forbids saving) OpenCode would treat Always as once, so the sheet shows
  Allow and Don't allow only. This holds for both pending-list and live
  `permission.asked` requests. Failure signal: Always approve on such a
  request, after which OpenCode asks again.
- OpenCode v2 forms keep visible supported fields in native order. Replies use
  each field's native key and typed value: string/choice, string list, boolean,
  number or integer. String and multiselect answers matching an option label
  map to its native value; unmatched custom text is preserved. An unanswered
  field is omitted rather than invented.
  Numeric replies must be finite, integral for integer fields, and within native
  inclusive bounds. An invalid local conversion makes no reply request.
  A child form may display under its root, but the reply targets its native
  owner. Only successful replies consume pending constraints; a failure remains
  observable and is reconciled by native events or a full refresh.
- A plugin advertising ACP form elicitation maps supported string, string-enum,
  boolean, and finite string-choice array properties to questions and returns
  typed content under the backend's original property keys. An array whose
  `items.anyOf` entries carry string `const` values, or whose string `items`
  list an `enum`, becomes an options-only checkbox question; selected display
  labels encode back to an array of those values. Duplicate titles remain distinguishable. Unsupported array shapes,
  including unconstrained, nested, and non-string choices, are declined without
  exposing labels or defaults in diagnostics.
- An ACP form with a field declared `writeOnly`, or with a text `format` other
  than `email`, `uri`, `date` and `date-time`, is declined as a whole, so a
  secret field never shows as a readable one.
- When Claude, Codex or an ACP harness asks with a form Sesori declines without
  showing it, or Codex asks a secret question, the chat gets one Sesori notice.
  It says which server asked, where the harness names it, and whether the form
  asked for something secret or for something Sesori can't show. It never holds
  the form's texts, field names or values, and neither does the log. The agent
  reads that Sesori declined, not the user, and not to send the form again.
  - A turn gets one line per server and reason. What is declined before the
    notice goes out shares it, one line each.
  - A harness that takes no message into a running turn starts one more turn for
    the notice. The same form sent again in that turn adds no other notice.
  - The app shows each form as a quiet line like "Stopped", not as a card, and in
    full at every text size: "Sesori declined a form · Team Notes asked for
    something secret". For a reason it doesn't know, it says only the first part.
  - The line stays after a reload. An app that doesn't know this notice shows
    its text on the "Sesori Automation" card.
- An ACP `number` or `integer` property becomes a custom-text question whose
  text shows its `minimum`/`maximum` bounds and whose numeric `default` is the
  suggested text. The trimmed answer encodes as a finite JSON number; text that
  does not parse (including a fraction for `integer`) or is not finite (`NaN`,
  `Infinity`, `1e999`) omits an optional property and
  declines the form when the property is required. OMP 18.18.3+ sends these
  from its built-in `ask` HTML forms (`<input type="number|range">`); declining
  them aborts the OMP turn, so a regression shows as a vanished question.
- Every ACP schema property remains a separate question in property order,
  unless the plugin pairs a choice property with a plain string "other"
  property: the pair is one question with a custom answer. A listed choice
  fills the choice property; custom text fills the paired property and
  satisfies a required choice. Only the OMP plugin pairs, by its `qN`/`qN__other`
  (ask tool) and `name`/`name__other` (HTML form from 18.20.0; `name_other` in
  18.18.3 to 18.19.0) naming; shared mapping knows no
  naming convention. Other ACP plugins keep a separate string property as its
  own custom-text question.
- GitHub Copilot 1.0.115+ sends its `ask_user` tool as a standard ACP form
  when the plugin advertises form support. Its tool tells the model that every
  choice field accepts a free-form answer, so the model lists no "Other"
  choice. Every Copilot choice question (enum, `oneOf`, and both array shapes)
  therefore takes custom text, sent as that property's own value: a string for
  a single choice, one extra array item for a multi-select. Decline tells the
  model the user is unavailable and it carries on.
- An ACP schema `default` marks the matching option as the default: a
  string-choice value, the values of a choice array, `Yes`/`No` for a boolean,
  and "Use suggested text" for a string or number. OpenCode v2 form fields
  mark their native `default` the same way (choice values, multiselect values,
  boolean).
- In a multi-question ACP form, declining an optional question submits an empty
  answer slot and omits only that property. Each property's required flag is
  enforced independently: omitting a required property declines the form.
  A single-question decline still rejects the whole request. Reject returns
  `decline`; abort, process exit, and disposal return `cancel`.
- OMP and Copilot advertise form support only on their live plugin
  connection. Their catalog and cleanup scratch connections keep form
  elicitation disabled. Supporting arrays in the shared mapper does not enable
  another plugin's advertisement.
- Pi extension `select`, `confirm`, `input`, and `editor` dialogs map to one
  single-select, Yes/No, or custom-answer question and return the exact Pi value,
  confirmation, or cancellation shape. For select, input, and editor dialogs,
  Pi's title is the user-facing prompt, so it remains fully readable in the
  scrollable question body instead of the ellipsized sheet heading. Confirm
  dialogs preserve their distinct title and message, while input hints and
  editor guidance remain visible with the prompt. Editor answers replace the full
  value; a bounded labelled prefill excerpt never implies that omitted text is
  retained.
- Pi mirrors upstream dialog expiry to retire the card, owns editor expiry,
  rejects pending cards on process/session cleanup, indexes imported children
  under their top-most display root and owning worktree project, and does not
  persist process-local dialog promises. Decorative extension UI is ignored;
  bounded `notify` messages use the existing toast event attributed to their
  owning session, so another session or an unrelated route does not present them.
- Antigravity converts valid `interaction_` permission requests into one single-choice question while preserving exact
  advertised labels and opaque option IDs; duplicate labels fail closed. Ordinary permissions expose exactly one
  unambiguous warning-free `allow_once` and an optional warning-free `reject_once`. Persistent `allow_always` choices
  are always excluded as a separate policy, and any choice of any kind with non-null `agy.security.warning` metadata is
  independently excluded. Invalid or ambiguous input cancels instead of guessing, escalating, or leaving hidden work.
- An ACP approval, Antigravity's included, shows the harness's own title. Below it, one line each, stand
  the files and folders the request names and the title doesn't, such as the
  path below Copilot's "Create file". A command gets no such line; one that the
  title doesn't hold in full is shown instead of the title. A tool of an added
  MCP server shows what it is called with, one line per argument, the values of
  secret-named ones hidden; for Copilot the server's name comes first. An edit
  whose request holds the old and the new text shows the lines it takes out
  (`-`) and puts in (`+`), as Claude Code's does; a new file only its path.
  Where that text is the whole file or holds lines around the change, only the
  lines that differ show, with two equal ones around them and `@@` between
  separate places. Every harness's approval shows at most 200 removed and 200
  added lines, 1,000 characters of a line and 15,000 in all (about 20,000 with
  the title and the paths of an ACP request). A cut one says where it left out
  how many changed lines, and ends with the counts of the whole change ("up to"
  when the file has too many changes to compare to its end).
  Failure signal: a file approval that names no file although the request does,
  a cut command, a server's tool without its arguments, an edit of an existing
  file by Copilot, Grok or Hermes without its change, or a shortened change
  that doesn't say so.
- GitHub Copilot uses standard ACP permission requests correlated to their tool
  call. The client always presents Once and Reject for a pending permission and
  presents Always only when the request offers `allow_always`. The registry maps
  a choice to an exact offered ACP option; if Once or Reject has no matching
  option, it cancels rather than escalating or selecting another scope.
- A Claude Code approval that offers Always ends with what it covers: every rule
  by its own text under "Always approve covers:" (reads of a whole folder as
  "Read files in <folder>"), "Always approve covers every Bash command." for a
  rule without a pattern, or for an edit "Always approve covers every file
  change in this chat's folder, and some commands there, such as deleting files
  (rm).". On desktop it stays above the final Always approve button, and that
  step says that the approval lasts for this chat (for Codex it says nothing
  about how long). Failure signal: an offered
  Always without that text, or a rule missing from it.
- Claude Code offers Always only when its `can_use_tool` request does not set
  `suppress_always_allow_rule` and carries either at least one `addRules`
  suggestion with rules or a `setMode` suggestion to `acceptEdits`. It is not
  offered when the request also suggests a folder outside the chat's folder
  (`addDirectories`, a command that writes to a file there), because Claude
  would ask again; in the chat's folder it stays. Always sends
  the rules back with the `session`
  destination, even when Claude suggested a settings file (Bash and Skill rules
  arrive as `localSettings`), so the same command runs again in that session
  without a request and Sesori never writes the user's settings files. When
  there is no rule but a `setMode` suggestion to `acceptEdits` (a file edit),
  Always sends that mode switch with the `session` destination: Claude switches
  the session to accept-edits, later edits in it run without a request, and a
  relaunched process starts in accept-edits. Choosing Plan still applies; the
  next Agent turn, or a bridge-started turn with no agent, returns to
  accept-edits. The grant lives in bridge memory, like the session rules, so a
  bridge restart ends it. While the grant holds, a grey "Accepting edits · Turn
  off" line fades in above the composer of that session, on the phone and the
  desktop, without moving the composer. The session's
  `POST /session/permissions` snapshot carries `editsAutoAccepted` and each
  change arrives as `session.edits-auto-accepted`, so opening or reconnecting
  shows the bridge's current value and a bridge restart clears it. Turn off
  hides the line at once and calls `POST /session/stop-accepting-edits`: the
  bridge first switches the running process back to asking (`default`) without
  waiting for queued prompts, then drops the grant, so the next edit, even in
  the same turn, asks again, and every surface's line fades out. If the switch
  fails, the grant stays, the route fails, and the line comes back with an
  error alert, so Turn off can be tried again. An older app never shows the line; a newer app on an older
  bridge reads the missing field as false and shows nothing. If the plugin
  stops after its idle timeout, the grant ends without an event, so a connected
  app keeps the line until its next snapshot. Any other mode (`bypassPermissions`,
  `plan`, `default`) and other suggestion types are never sent. A request with
  nothing to grant (an absent or empty suggestion list, or only such other
  suggestions) offers Once and Reject only.
- DeepSeek standard ACP permissions use explicit session IDs or exact tracked
  tool-call attribution, retained across parent turns. Ambiguity cancels; only
  unattributed requests use the ACP active-turn fallback. These permissions
  preserve the exact tool call ID and expose only the scopes the adapter offers;
  v1 does not offer allow-always.
  DeepSeek extension questions preserve ordered question IDs, single/multiple/
  custom answer variants, plan-review fixed choices, and supplemental free-form
  detail. Native input cancellation clears only earlier requests on the ordered
  stream; later requests survive even when they reuse a question ID. Abort,
  process exit, and disposal cancel pending requests and reject late replies.
  Phone QA on unchanged published adapter 0.1.4 proved two bounded live cases:
  API-triggered Stop rejected an earlier real permission and removed its open
  sheet, and a real question was cancelled while a distinct prompt submitted
  after Stop was written produced a new question that remained visible,
  answerable on the phone, and cleared normally. The permission sheet showed a generic tool label and opaque call ID,
  so cancellation passed but complete permission presentation did not. Desktop,
  cross-client observation, restart/reconnect, and alternate mobile platforms
  were not run.
- Grok runs in its normal ask mode without `--always-approve` or `--yolo`.
  Standard ACP permissions preserve the exact session, tool call, and offered
  option IDs; Once, Reject, and every scope the request actually advertises stay
  phone-mediated unless an existing explicit bridge auto-approval rule applies.
  Scoped-stop preflight preserves pending Grok requests when `confirm` rejects,
  when active-root `keep` is unsupported, and when idle-root child-only `keep`
  succeeds. Accepted named-child stop cancels only that child's pending ACP
  interaction; full snapshot stop cancels root and selected-child interactions.
  This input cleanup stays scoped; completion suppression for a fully stopped
  named child records the root ID and applies to the root session group.
  Process exit and disposal also cancel pending Grok requests rather than
  broadening or silently approving them. These guarantees have automated
  fixture coverage only: production-composition QA emitted zero standard
  permission requests under unchanged configuration, so live permission
  preservation, isolation, and cleanup remain unexecuted. Phone automation was
  blocked before any visible interaction, so no phone permission result is
  claimed. No native Grok question channel is claimed.
- Muse Code sessions keep Muse's default approval posture, which Sesori does
  not offer as a picker. Muse `approval/request`s become ACP
  `session/request_permission` through the shared ACP permission path; a
  dismissed question picks Muse's deny choice, and an approval Muse settles
  itself is withdrawn. Muse's user-input requests are refused, so no Muse
  question channel is claimed. Not verified live.
- A sessionless ACP request first resolves its top-level or nested
  `toolCall.toolCallId` against tracked calls. An exact match retains its session;
  an ambiguous match cancels rather than falling back to another active turn.
  Without tool-call attribution, a sessionless backend request uses the most
  recently dispatched active turn, or the last dispatched turn at its settlement
  boundary. Turns of different sessions run concurrently, so a backend that
  needs exact form correlation must attribute its requests by session ID or
  tool call. OMP supplies explicit session IDs on permissions and forms, so its
  independent session turns remain attributable while running concurrently.
- Deleting a tracked ACP parent retires pending input for its full descendant
  subtree, including a running grandchild of a finished child, so removed
  sessions cannot leave unanswered requests holding the plugin busy.
- Resolving a request retires it in the pending list, on every open surface, and
  in completion-notification suppression. Raising and resolving a request also
  refreshes the activity summary, so the session's awaiting-input state appears
  and clears without waiting for the turn to end. Each resolution is announced
  once; OpenCode v1 announces a reply the bridge cleared at once, even when
  OpenCode's own event never arrives, and drops that event when it does.
- A request the harness withdrew itself retires through the same clearing event
  as a cancellation, sends the harness nothing, and a late Sesori answer to it
  is refused. Codex `serverRequest/resolved`, ACP `$/cancel_request` (sent by
  OMP when steering supersedes a pending approval) and Claude
  `control_cancel_request` each retire only the request with that exact id; a
  JSON-RPC id may be an int or a string. OpenCode v2 sends no reply event when
  an interrupt drops a pending permission, so its `session.execution.interrupted`
  (reason user, superseded or inactivity) retires every pending permission of
  that session, including after Sesori's own Stop. When an ACP agent answers a
  `session/prompt` (any stop reason, or a JSON-RPC error), its turn is over, so
  every request still pending for that exact session retires the same way, before
  the session goes idle; children and other sessions keep theirs. A local prompt
  timeout retires nothing, because the agent may still be waiting.
  When nobody answers a Hermes command approval within its 300 s timeout, the
  card goes at once and the step reads "Not run: nobody answered in time", live
  and after a restart; it stays when another open approval of the session is for
  the same command. A Hermes file edit does the same with "Not run: refused or
  not answered in time". A Hermes command or file edit the user refused in Sesori
  reads "You didn't allow this step", live, after a reload and after a bridge
  restart. An answer that comes after such an end says so: "Too
  late: nobody answered in time, so this step wasn't run", "Too late: refused or
  not answered in time, so this step wasn't run", or "This approval is already
  answered." when another Hermes window answered. An older bridge sends no
  reason, and then nothing is said; an older app ignores the reason. Failure
  signal: such an approval left open past its timeout
  stays on screen while the turn goes on, or a command that only prints Hermes's
  sentence closes a card. Every harness is listed in
  [Requests the harness withdrew](../HARNESS_CAPABILITIES.md#requests-the-harness-withdrew).
- A step the user refused in Sesori reads "You didn't allow this step" in place of the
  harness's own wording (the harness fails the step and returns, for example, "User
  denied permission." or "rejected by user"; that text would otherwise show on the
  card). The bridge replaces it only where it is sure:
  - **ACP harnesses** (Copilot, Grok, Oh My Pi, Hermes, Cursor, Antigravity, Muse, and
    DeepSeek over its ACP adapter): where the bridge knows it replied reject for that
    exact step id. When the refusal request named no step id, or for a different step
    that fails in the same turn, the card keeps the harness's own words.
  - **Claude Code**: the bridge sends its own deny message ("User denied permission.")
    when the user rejects, and Claude returns it as the refused tool's error; the card
    recognizes exactly that message and shows "You didn't allow this step", live and in
    history. The model still reads "User denied permission." — only the card's display
    changes. A failure Claude words any other way keeps its own text.
  - **Codex**: when the user rejects a command or file change, the bridge records that
    step's own app-server item id and shows the text once Codex reports exactly that step
    declined, never because of Codex's words. A refusal the bridge has not stored, such
    as one given in another Codex client, keeps Codex's own reason ("rejected by user"),
    and so does a policy or reviewer decline the user never saw, which is never blamed on
    the user. A refusal that can't be matched to its tool call keeps Codex's output.
  The text shows on every kind of refused step, commands included, next to the command.
  It stays when the user then allows another step, when the refused step updates again
  after the agent wrote on, and after a reload, where the bridge's stored words win over
  the harness's. Hermes asks under an id of its own, so the bridge finds the running step
  with the same command or file; of two running edits of one file it can't tell which was
  refused, so they keep "Not run: refused or not answered in time".
  Failure signal: a refused step shows the harness's raw denial instead of "You didn't
  allow this step", an unrelated failed step is mislabelled as refused, or a Codex chat
  shows the user wording over a policy or reviewer decline.
- ACP and Codex teardown attempts every pending backend resolution independently,
  logs responder or request-subscription failures, and still clears each stale
  client prompt. One failed resolution never skips later pending entries.
- Cursor acknowledges `generate_image` and `update_todos` extension requests
  before reinjecting them as notifications. A notification-mapping failure is
  logged and does not break later permission or question routing.
- Normalized question and permission replies or rejections feed the existing
  durable user-side activity marker. Lifecycle cleanup that emits those events
  to retire pending UI on abort, archive, thread close, process exit, disposal or
  a harness withdrawal can
  therefore advance the marker. Permission replies consumed by bridge
  auto-approval before normal event routing do not advance it.
- Child or sub-agent requests surface under their display root.
- Per-session pending lists are empty while a plugin is stopped or terminally
  failed and never start it. After restart, pending state is read from the newly
  active backend.
- An archived session refuses replies with the archived read-only rejection, and
  pending lists drop every request whose own session is archived. A request
  from an active sub-agent stays listed under an archived display root. Archiving
  a running root stops its sub-agents first, so that leaves only a sub-agent the
  stop did not reach (see [archiving](session-archiving-and-deletion.md)).
- Question rejection carries the owning session ID. Missing or null ownership is
  a malformed request rather than triggering a cross-session owner search.
- Question choices preserve their distinct selected styling, per-question
  decline semantics, and custom-answer focus/input behavior when their shared
  tappable sheet chrome changes.
- Mobile and desktop use the same session-detail pending-question and permission
  presentation. Opening a session on either surface presents the request over
  that session, sends replies through the owning session cubit, and dismisses it
  when the pending request settles; shell routing must not duplicate or bypass
  that ownership.
- While a session waits on the user, a pale amber needs-you card docks above
  its composer, as wide as the composer. There is one card per request type:
  questions, then permissions. Each names the pending count, shows the first
  request's opening line in ordinary text, a command included, with its Markdown
  resolved (a `**bold**` warning shows without its asterisks), and a tap anywhere
  on it, like its Answer or Review button, opens the existing modal. The card itself looks the same on phone
  and desktop: light uses a cream warning fill and dark a faint amber tint, each
  with a soft amber border, an amber icon and a darker amber label that clears
  4.5:1, over primary text. The buttons differ. On the phone every card's button is bright: the white secondary button
  in light, the white solid one in dark. On desktop only the first card's button
  is solid (black in light, white in dark) and a second card's is the quieter
  secondary button. Stacked buttons share a left edge.
  A card grows in above the composer and folds away when answered, holding the
  newest row's gap to the composer on every frame; reduced motion shows it at
  once. Read-only, archived and blocked sessions show no card.
- A request's card steps aside while its sheet or dialog is open: it folds away
  as the sheet rises (a sheet that opens on arrival never shows it), so the
  transcript has settled before the user answers. When the sheet closes because
  the request was answered, answered elsewhere or withdrawn, nothing in the
  transcript moves while it leaves. While another request of the same kind is
  still pending, such as parallel sub-agent permissions, the card stays folded
  and that request's sheet opens next, after an answer and after a withdrawal
  alike. Only dismissing a sheet without answering, a failed reply, or a next
  sheet that cannot open brings the card back, with a glide. A permission reply
  the harness answers with 404 (no longer pending, such as one another surface
  answered first) counts as answered, not failed: no toast and no reload, and
  the next pending request opens.
- When a request goes away together with a change to the transcript, such as an
  interrupted turn folding its running step, the transcript holds still while
  the card folds or the sheet leaves (200 ms) and then applies the change, so
  the two motions run one after the other rather than stacking. While the card
  folds, the transcript follows by its bottom inset alone and its rows are not
  rebuilt. With reduced motion, the card goes and the change applies at once,
  with no glide and no hold.
- These glides apply at the newest edge only. Scrolled away from it, a card
  growing or folding, the composer or any other bottom control changing
  height, or the keyboard opening or closing leaves the rows being read where
  they are on screen and painted on every frame. A shrink larger than the distance scrolled settles the
  list at the newest edge, where it follows the latest messages again and Jump
  to latest goes away. A glide back to the newest edge is not held.
- When management blocks the session's harness, needs-you cards and new response
  dialogs are hidden. A dialog already open on either surface closes without
  answering or rejecting; its pending model remains until an authoritative
  refresh or settlement event. Cubit reply and rejection seams independently
  refuse stale callbacks,
  including completions from another surface, until interaction is usable again.

### Questions from Sesori's agents

Sesori's agents reach the user only through Sesori. A harness question raised in
an agent's session, or in one of its sub-agents, is rejected at once (keyed on
the root session) and the agent gets an after-turn notice telling it to ask
through `message_sesori`. The guidance still arrives when the rejection fails;
that failure is logged. Questions in Sesori's orchestrator session and in
ordinary sessions are untouched, and an agent's question sends no push.

### Agent question pages

An agent's `send_page` call ([Sesori MCP](sesori-mcp.md)) becomes a pending
request of kind `page` on the session that shows it, which is the root session
for a sub-agent's page.

- The session needs the user as it does for a harness question. The needs-you
  card grows in with the generic wording, "1 request · <title> · Review",
  the session's activity reads as awaiting input, and push says "Question
  requires input" with the title as its body. The page never opens by itself,
  either on arrival or after another request is answered. Only a tap on the
  card or its Review button opens it.
- The page slides up from the bottom over the session, covering it on a narrow
  window or as a wide panel over the dimmed session from 960 px. Reduced motion
  shows and hides it at once. A fixed header holds the title, "From <harness ·
  session>", Close and a Page actions menu with Reject page. The intro and the
  sections scroll below it. A sticky bar shows a "<n> left" pill beside Submit,
  counting unanswered required and optional questions (a question whose note
  has text is answered, even with no option picked), which cross-fades to a
  check mark ("All answered" to screen readers) once none is left, at once
  under reduced motion; a change in the pill never moves Submit. A page with
  no questions offers Done and no pill. The bar keeps one height in every
  state. Close, Escape or a tap on the dimmed area slides the page down and
  leaves it pending, and the card comes back. Picks and notes stay in memory
  per surface until the page settles, so reopening keeps them. They are not
  synced.
- These pages have one Submit: the agent's tool waits for exactly one reply. Refine and sending part of the answers
  (`POST /inbox/page/return`) are for pages in [the Inbox](sesori-questions-and-todos.md#sending-a-page-back), and that
  route answers 404 for these.
- Questions are single choice, multiple choice or text, and each choice
  question has an optional note. The page ends with an "Anything else?" note. A recommended
  option shows "Recommended" and is never preselected. A question of a kind the
  app doesn't know says "This question needs an updated Sesori app. You can
  submit without it." and never blocks Submit.
- Option descriptions render as Markdown on question pages; the harness
  question sheet keeps them plain text. The page title is bold, and the
  questions lead below it. The intro and the section and question bodies are
  muted and smaller than a question's title at every text scale. A section
  heading is a small bold muted label that sits close to its content.
  Markdown in a body keeps one size: paragraphs, inline runs, headings,
  tables, quotes and checkboxes take the body's size, and inline code keeps
  the chat's ratio to its text.
- Each question title starts with its number in the accent colour. Each
  heading starts a section, and questions before the first heading form their
  own; sections holding questions are numbered 1, 2, 3 and their questions
  restart in each ("1.1", "2.1"). A page with one section of questions numbers
  them plainly ("1", "2").
- Submit with every required question answered but an optional one left asks
  first in the dismiss question's floating sheet: "Submit with <n> unanswered
  question(s)?" and 'The agent sees them as skipped and may ask again.'
  "Go to first" closes it and smoothly scrolls the first unanswered question
  into view; "Submit anyway" sends. A page with a required question unanswered
  goes straight to the refusal below, and a fully answered one submits at once.
- Each image sits in a box at the size its file declared, with a height cap
  that narrows a tall image. It shimmers while loading and then fades in, so
  nothing below it moves. An image that can't load shows a neutral placeholder
  in the same box: a crossed-out photo icon that screen readers announce as
  "Image unavailable". Tapping a loaded image opens it in
  the chat's image viewer. Option images sit under the option's description.
- Submit with a required question unanswered (text in its note alone answers it)
  is refused in the app without asking the bridge. The page scrolls to the first
  flagged question, which says "Answer this question to submit.", and the bar
  says "1 question needs your attention". Answers the bridge refuses as invalid
  say "This answer wasn't accepted. Check it and submit again.", or "Pick an
  option to submit. Your note is kept." when only a note was sent and the page
  needs a pick. While Submit is
  in flight its button spins and the controls are disabled. The moment the
  bridge accepts it the page slides down as it was, with nothing on it folding
  or changing, and the needs-you card does not come back while it leaves. The
  chat behind holds still, and a line with what the user answered confirms it.
  Every other outcome keeps the page open with its reason: a failed or invalid
  Submit, one refused because the page settled elsewhere, and an archived
  session's refusal.
- On an agent's session page, Reject page rejects the page through `/question/reject` (stored as the
  `dismissed` wire state); it takes no note, because the agent's reject carries none, and the page then reads
  "Rejected". A page Sesori filed in Questions instead opens a sheet with an optional note for Sesori (at most
  4000 characters once trimmed; a longer one keeps the sheet open with the limit under the field), sends it
  through `/inbox/page/reject`, and reads "Rejected · note"; tapping it shows the full note. Once
  the bridge accepts it, the page slides down at once as it was, like an
  accepted Submit, and the "You closed … without answering" line confirms it.
  A reject refused because the page settled elsewhere keeps the page open,
  read-only. On a page with a pick, a typed answer or any note, Reject page
  first asks "Reject without sending your answers?" in a floating sheet whose
  question wraps rather than being cut, with Cancel and a destructive Reject;
  Cancel leaves everything as it was. An untouched page is rejected in one tap. Close, Escape, Android back and a tap on the dimmed
  area only hide the page, so they never ask.
- The first submit or dismiss on any surface wins. A page open on another
  surface turns read-only: with the answers sent and "Answered on another
  device", or with its own unsent picks and "Rejected". Until the sent answers
  have loaded it reads "Closed on another device". A later Submit there gets the same
  result. A failed submit or dismiss looks the page up again before it shows
  "Couldn't send your answers. Try again." or "Couldn't reject the page. Try
  again.", so a page settled meanwhile turns read-only without flashing the
  failure first; when that lookup finds the page changed, the failure
  line also says so ("Couldn't send, and the page was updated. Check
  your answers." or "Couldn't reject, and the page was updated. Check it
  first."). A submit or reject refused because the
  page settled, whose lookup can't yet say how, reads "Closed on another
  device" until a reconnect finds the true outcome. An open page also looks
  itself up again after a reconnect.
- Archiving a session withdraws its pending pages for good, since archiving is
  permanent. Their needs-you markers go away, a pending page reads as missing,
  and the agent gets no notice, because an archived session gets nothing. On a
  page that is open when the session is archived, Submit and dismiss get the
  archived refusal (409). The app then looks the page up, the lookup reports it
  missing, and the page drops its draft and shows "This page is no longer
  available." without a failure line. Answered and rejected pages of an archived session still reopen
  read-only from their transcript line.
- An accepted Submit adds one Sesori Automation line to the session that shows the page. A page with one question
  repeats the answer: "You picked “Label”.", with every pick of a multiple choice, or "You wrote “text”." for typed
  text, also under a question with options. A pick with a note reads "You picked “Label” and added a note.", without
  the note's text. A web or email address in the line shows as typed and is no link. A page with several says "You answered 3 questions on “Title”.". About
  four lines of an answer show, then "…" or "and 2 more". A secret question's answer and note never show; it reads
  "You answered “Title”.", as does a page with nothing to repeat. A page submitted with every question skipped reads
  "You skipped “Title”.", or "You left a note on “Title”." when "Anything else?" was filled in. A dismissal adds "You closed “Title”
  without answering." Either line shows a chevron, gives press feedback and has
  button semantics, with no extra screen-reader hint. On Android its text can't
  be selected while it is tappable. Tapping the line slides the same page up
  read-only, both live and after a reload, with the user's picks and notes
  filled in. A read-only page hides an empty question note and an empty
  "Anything else?" note, and on a page that settles elsewhere while open they
  fade as they fold away (200 ms; at once with reduced motion). If the bridge no longer has the page, for example because the sub-agent session that sent it
  was deleted, the page reads "This page is no longer available." An open page
  reads the same while the app is on another computer; back on its own computer
  it shows again by itself, with the picks and notes kept, and can be sent.
  If it was answered on another device meanwhile, it shows the answers sent,
  also in its text fields, and a closed page too shows only on its computer.
  Apps without
  the reopen tap show the line as plain text.
- Released apps read the `page` kind as unknown. From v1.10.1 they show the
  "MCP request" sheet ("This client cannot complete this MCP request. You can
  cancel it here.") with Cancel request. Apps before v1.10.1 show a plain
  question titled with the page title, with one Cancel option whose description
  says that answering needs an updated app. Either answer dismisses the page.
- Pages live in the bridge database, whether pending, answered or dismissed.
  After a bridge restart or a desktop relaunch, a pending page comes back on
  the card and answering it delivers as usual. An answered page still reopens
  with its images. Deleting a session deletes its pages and their image copies.
- Each Submit or dismiss the bridge confirms reports `question_page_finished`
  once, as described in [analytics](analytics.md#required-behavior).
- An approval option of a kind Sesori doesn't know, from an ACP harness or Muse, leaves one warning in the bridge's log
  per kind and bridge start. It names the harness and the shortened kind, never the option's label or id.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated shared presentation and desktop shell coverage: question and permission modals render through the shared session-detail owner, and a pending desktop question opens over its session. A blocked fixture exposes no needs-you card or dialog; changing a loaded state to blocked closes an open dialog without a response. Live plugin, one representative plugin: a permission raised by a real turn appears as pending and one reply lets the turn proceed. |
| L2 Routine | Automated client: blocked question-answer and permission-reply entry points return refusal without remote dispatch. Live plugin, representative: question variants (single, multiple, custom, reject), typed ACP scalar and finite string-choice array forms where supported, unsupported-form decline, abort cancellation, per-session pending listing, repeated or unknown request ids answered without corrupting state. Automated Codex coverage: structured multi-question choices, explicit secret-input refusal, async answers during a turn and after completion, retry after failed submission, child routing, teardown, async acknowledgement omission from history, `serverRequest/resolved` withdrawal by exact request id with a late reply refused, a user-refused command or file change relabelled live from its own item id while a policy or reviewer decline the user never saw keeps Codex's reason, and a later rollout result never merging Codex's denial back over the refusal label. Automated Pi coverage: select/confirm/input/editor prompt placement, exact replies, and timeout cleanup. Automated DeepSeek coverage: exact two-session question correlation, permission once/reject, ordered multi/custom/free-form and plan-review answers, invalid-answer settlement, old-input → cancel → later-input ordering with reused question IDs and held prompt writes, abort, late reply, and disposal. Automated Claude accepting-edits coverage: the permissions snapshot and `session.edits-auto-accepted` event keep the line in sync, Turn off mid-turn switches the running process to `default`, and a failed switch keeps the grant and brings the line back with an alert. Automated question pages: `pending_page_service_test.dart` (required questions refused in the app, analytics only for confirmed outcomes), `pending_page_cubit_test.dart` (each lookup state, drafts kept across a close, settled elsewhere, a failed submit looking up first, reconnect lookups, images loaded once), `question_page_screen_test.dart` (validation scroll and reason, read-only reasons, the missing page, Done, an accepted Submit or dismiss closing the page and settling its request while a refused or failed one keeps it open, the dismiss confirmation only with input and its question wrapping, notes fading as they fold, the slide and the wide overlay, a macOS trackpad overscroll stretching steadily while fields slide under a resting cursor), `session_detail_body_test.dart` (no auto-open, Review opens the page), `session_detail_message_list_test.dart` (the reopen tap), and in the bridge `agent_page_repository_test.dart` (first settle wins, cascade on delete) and `page_handlers_test.dart`. Automated bridge: a harness question in a Sesori agent's session or its sub-agent's is rejected and followed by the after-turn `message_sesori` guidance, also when the rejection fails; questions in Sesori's orchestrator and ordinary sessions are untouched; an agent's question sends no push. |
| L3 Release | Client end to end on each release-target client surface that exposes session detail, every supporting production plugin: every request kind the plugin exposes, per-plugin "always" availability, child attribution, and archived-session refusal. Copilot covers the always-visible Once/Reject actions, Always only when advertised, exact selected-or-cancelled ACP outcomes, and an honestly absent question capability. Grok covers a real ask-mode tool request, Once and Reject plus every advertised scope, exact session/tool correlation, abort cleanup, and no implicit auto-approval. Claude covers Always on a file edit showing the "Accepting edits · Turn off" line on phone and desktop, Turn off during a running turn fading it on both, and the next edit in that turn asking again. Question pages on a headless iOS simulator: a page with text and images arrives and the card grows in without the page opening; open, answer and submit, and the page slides down onto the chat as the transcript line appears with nothing jumping; dismiss a started page, Cancel the confirmation, then confirm it and the page slides down onto the "You closed" line; Submit with a required question unanswered; dismiss, and its line appears; tap the answered line to reopen it read-only with the answers; restart the bridge with a page pending, then answer it. |
| L4 Extended | Client end to end on both product surfaces: disable/restart or invalidate authentication from the other surface while a question or permission dialog is open; no answer is sent, both surfaces converge on read-only, and refreshed pending state returns only after recovery. Relay integration, every supporting production plugin: per-session empty lists while stopped or terminally failed, pending state re-read after restart, competing replies to one request, two logical clients observing one request and its retirement, and reconnect inside the replay window. Question pages: a second surface submits first and the open page shows "Answered on another device"; archive while a page is open, then Submit is refused, the page shows "This page is no longer available." and no notice arrives; a deleted sub-agent's page shows "This page is no longer available." from its line on the root. |
| L5 Full | Headless bridge and live plugin for malformed requests and degenerate option sets; packaged or external on alternate client platforms for an older bridge not declaring "always". Every supporting production plugin where applicable. Claude accepting-edits compatibility: an older app on a newer bridge shows no line and keeps working, and a newer app on an older bridge shows no line. Question pages on released apps: the v1.14.1 app's "MCP request" sheet and Cancel request dismiss the page, and the Cancel option of an app before v1.10.1 does the same. |

### OMP ACP multi-select focus

For L2, exercise a live OMP `askDialog` through at least one supported client:
each question is one choice with an "Other" option. Select two options plus
"Other" text and confirm `qN` carries the array and `qN__other` the text; answer
a single choice with a listed option and with "Other" text. Also exercise
optional omission, required-field omission/rejection, and cancellation. Mapper, fake-ACP plugin, bridge shared
mapping/serialization, and widget tests cover the constituent paths; they do
not replace this live roundtrip.

## Exploration Guidance

Vary which backend raises the request and how it is provoked, the answer kind,
the answer order when several are outstanding, and whether the answer comes from
the request's own session view, a parent view, or a second client. Vary whether
the session is fresh, resumed after a bridge restart, or reopened cold. Prefer a
different combination than the previous recorded run. For Antigravity, vary an
ordinary permission and `interaction_` question, warning-bearing once/reject
options, persistent options without warnings, duplicate labels/IDs, malformed
answers, two sessions and process cleanup. For Copilot, provoke a
real tool permission, exercise Once and Reject plus Always when surfaced, include
an upstream option set lacking `allow_once` or reject to confirm safe
cancellation, abort with a request pending, and confirm the management/session
capability surfaces do not claim questions. For Grok, provoke permissions from
an ordinary text turn, exercise Once and Reject plus every scope actually
advertised, vary two sessions and tool calls, abort with a request pending, and
repeat after process restart without enabling approval-bypass launch flags.
For DeepSeek, abort with input pending, immediately provoke another question,
and confirm the later request remains answerable. Automated stream fixtures also
exercise reused question IDs and old-input → cancel → later-input ordering while
the prompt write is held, proving cancellation does not remove the later request.

## Failure Signals

- A needs-you card floats at the top of the chat, hides the composer or the
  newest message, or a tap on its body or button fails to open the modal.
- The transcript jumps, glides or closes a gap while an answered, withdrawn or
  interrupted request's sheet leaves, or an interrupted turn's step fold runs at
  the same time as the card's fold.
- A blocked chat shows a needs-you card, opens a response dialog, or accepts a
  late answer/rejection callback. A dialog remains open through the transition,
  closes by answering, clears pending data before either an authoritative
  settlement event or refresh, or reappears before interaction prerequisites
  recover.
- A permission or question reply stalls behind a prompt sent to the same busy
  session instead of the accepted bridge send releasing its session lane
  immediately. For DeepSeek, the underlying `session/prompt` remains pending
  through turn settlement, but ACP server requests and replies continue
  concurrently on the same transport.
- A request never appears, appears under the wrong session, omits options the
  backend actually offered, races ahead of its accepted user message and
  preceding tool card while the prompt frame is still flushing, or surfaces as
  pending after that writing turn was aborted.
- An answer does not reach the backend, arrives with a different scope than the
  user chose, or leaves the turn blocked.
- A permission dialog clips request details, makes decision actions unreachable
  on a small screen or with enlarged text, offers Always when unavailable, or
  treats a passive dismissal as approval/rejection.
- An ACP form answer changes scalar type, uses a display label instead of the
  backend value, reaches the wrong session, or remains pending after abort.
- An ACP array form loses a selected value, encodes only the first selection,
  merges identical custom/option text, changes property order, inserts an
  unanswered optional field, or accepts omission of a required property.
  An OMP scratch connection advertises interactive forms.
- A Pi select, input, or editor dialog leaves its user-facing prompt only in the
  ellipsized sheet heading, or any Pi dialog loses its confirm message, input
  hint, multiline input, or editor guidance; silently retains truncated editor
  prefill; replies with the wrong wire variant; survives timeout/process cleanup;
  or appears outside its imported display root or owning project.
- A DeepSeek question loses supplemental detail, changes answer ordering or
  scope, accepts custom plan-review input, survives abort/process cleanup, or
  an ordered input cancellation clears a later reused-ID question. A Stop that
  clears an earlier request also removes a later admitted request, or a cleared
  permission/question sheet remains actionable.
- A resolved request stays visible, keeps suppressing notifications, or returns
  after reconnect, or one reply is announced twice.
- One failed backend resolution prevents another pending prompt from clearing,
  or a Cursor notification-mapping failure breaks later approval routing.
- Clearing prompts during a transport drop leaves the plugin reporting idle
  instead of unknown work state, so a safe stop proceeds where it should be
  refused.
- A reply routed with the wrong request kind (a question id sent as a
  permission, or the reverse) discards the still-pending prompt instead of
  being rejected, leaving the turn blocked with no clearable prompt.
- A manually routed reply/rejection fails to advance the existing activity
  marker, or an auto-approved permission reply advances it.
- Reading pending state starts an intentionally stopped backend.
- An archived session accepts a reply, or its own pending question or permission
  is still listed.
- A question page opens by itself, shifts content as its images load, or
  accepts a Submit with a required question unanswered. It stays open after
  its own accepted Submit or dismiss, closes after a failed or refused one or
  one settled elsewhere, changes or folds anything while it slides down, or
  its needs-you card flashes back as it leaves. Reject page throws away picks
  or notes without asking, asks on an untouched page, or cuts its question
  short. A note vanishes in one frame when the page settles elsewhere. A page answered on
  another surface stays editable, or a second submit sends a second notice.
- An archived session's page accepts answers, sends a notice, keeps its
  needs-you marker, or opens as pending.
- The transcript line of an answered or closed page ignores a tap, reopens the
  page editable or without its answers, or a missing page gives no reason.
- A released app offers no way to cancel a page, or a pending page is gone after
  a bridge restart.
- Antigravity displays or dispatches a persistent choice, displays any warning-bearing choice, escalates Once, changes
  an opaque option ID, guesses an ambiguous label, or leaves malformed input pending after cancellation/cleanup.
- A Copilot `ask_user` form is declined unseen, loses a free-form answer to a
  choice field, or sends a listed choice as its label instead of its value.
- A Grok request is silently approved by launch policy, loses its session or tool
  correlation, maps to an unoffered scope, survives abort/process cleanup, or
  one session's answer resolves another session's request.

## Known Limitations

- "Always" scope is backend defined; some backends persist it only for the
  current session, and some expose it only when the backend offers it.
- No bridge policy auto-answers questions; only permissions can be auto-approved.
- OpenCode v2 hidden/external fields are not rendered, and conditional `when`
  rules are not evaluated by the shared question UI. Numeric fields use text
  entry, not specialized controls. Native required/conditional/external
  validation remains authoritative; a form needing those native interactions
  may need to be completed in OpenCode's own interface. A form with no supported
  visible fields, such as one that only opens a link, is declined so its agent
  goes on.
- OpenCode v2 names only the folder of an MCP server's form, not the session.
  It shows in the one chat at work in that folder, whose sub-agents count as the
  chat, and its reply or decline names the folder. With several chats at work it
  is declined, never guessed. It stays open, and unlisted, unless Sesori sent
  every message of the turns at work there, and when it opened while the bridge
  reconnected or in a turn that ran through that: a shared server's other clients
  can answer it. OpenCode keeps such a form open after a Stop, so the bridge
  declines one it shows once its chat stops working.
- A live OMP 18.19.0 single-choice `askDialog` roundtrip (default, listed
  option, "Other" text, decline) has run on the iOS simulator. OMP multi-select
  has automated mapper/plugin/bridge/widget coverage but no live roundtrip yet;
  that check remains required before claiming complete L2 coverage.
- Plugin scope follows currently registered plugins and their declared
  capabilities, not a fixed list. A plugin that does not expose a request kind
  is not a failure.
- Copilot `ask_user` forms were verified live on 1.0.115 at the ACP wire
  (titled and plain choices, both multi-select shapes, free text, off-list
  answers, decline); no on-device roundtrip has run yet. Copilot before 1.0.115
  does not send `ask_user` over ACP.
- Antigravity intentionally omits persistent approvals and independently filters every non-null security-warning
  choice. This is a Sesori safety policy, not a claim that the upstream method or scope is unsupported.
- Grok permission scopes are tool/account dependent. A scope not advertised by
  the live request is absent capability, not failed coverage; Once and Reject
  remain required.
- The shared client models only whether Always is available. Once and Reject stay
  visible even when an unusual ACP request omits their exact option; choosing one
  then cancels safely rather than selecting a broader or different scope.
- Untested Hermes gap (remove this entry once verified): no Hermes permission
  request was ever observed. The tested provider completed file tools without
  emitting an ACP permission request, so once/reject/always handling and
  two-session correlation are unexercised for this harness.

## Sources

- Bridge pending-interaction and archived-validator services; per-plugin
  approval registries; shared pending permission/question and reply models.
- Shared client permission and question surfaces, availability gating and
  auto-dismiss behavior: `client/module_core/lib/src/cubits/session_detail/` and
  `client/module_app_ui/lib/src/features/session_detail/`, composed by
  `client/app/lib/features/session_detail/` and
  `client/desktop/lib/features/sessions/desktop_session_detail_screen.dart`.
- OpenCode v2: `bridge/sesori_plugin_opencode/lib/src/v2/mappers/v2_form_answer_mapper.dart`,
  `bridge/sesori_plugin_opencode/lib/src/v2/mappers/v2_form_answer_validator.dart`,
  `bridge/sesori_plugin_opencode/lib/src/v2/repositories/v2_model_mapper.dart`,
  `bridge/sesori_plugin_opencode/test/v2/v2_form_answer_test.dart`, and
  `bridge/sesori_plugin_opencode/test/v2/v2_service_writes_test.dart`.
- `bridge/sesori_plugin_antigravity/lib/src/services/antigravity_interaction_service.dart`, its mapper/registry tests,
  and the shared ACP pending registry.
- `bridge/sesori_plugin_copilot/lib/src/copilot_plugin_impl.dart`,
  `bridge/sesori_plugin_grok/`, `bridge/sesori_plugin_muse/`, and the shared ACP approval registry.
- ACP array ownership and focused tests:
  `bridge/sesori_plugin_acp/lib/src/repositories/mappers/acp_elicitation_mapper.dart`,
  `bridge/sesori_plugin_acp/test/acp_elicitation_test.dart`,
  `bridge/sesori_plugin_omp/test/omp_plugin_test.dart`,
  `bridge/app/test/bridge/repositories/question_repository_test.dart`, and
  `client/module_app_ui/test/features/session_detail/widgets/question_modal_test.dart`.
- Question pages: `AgentPageService`, `AgentPageRepository` and
  `lookup_page_handler.dart`/`submit_page_handler.dart` under `bridge/app/lib/src/`;
  `PendingPageService` and `PendingPageCubit` in `client/module_core`; and
  `client/module_app_ui/lib/src/features/session_detail/question_page/`.
- Owning tests for pending interaction, reply routes, and pending state without
  a started backend.
