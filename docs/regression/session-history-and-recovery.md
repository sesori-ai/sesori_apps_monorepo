# Session History And Recovery

## Capability

The bridge supplies the durable transcript boundary. History is served from its
own store, with an owning plugin's bounded replay used as the backfill source,
paged on demand, kept honest against backend-side changes, and rejoined after
reconnect or restart.

## Required Behavior

- Quota-continuation preferences and observed waits survive bridge restart;
  the client restores the authoritative view through normal session reads and
  updates. Reading or importing old quota history must never arm a new wait.
  A consumed/unconfirmed attempt cannot send again after recovery. Reconnect
  shows the saved setting without a client timer or inferred reset. See
  [Quota auto continuation](quota-auto-continuation.md) for restart, sleep and
  multi-client coverage.

- Reading an already-synced session serves from the bridge store and
  never starts a stopped backend. Only a first backfill or a re-read after the
  backend advanced may start it; the open-time activity check below is the only
  other plugin read, and it never starts the backend. Backfill is lazy and per
  session, and a session advanced outside Sesori is detected as stale, re-read,
  and re-cached.
- Opening a synced session (a full or newest-page read that is not store-only)
  from an app that sends `backgroundRefresh` first asks the dormant plugin for
  that one session's backend activity time (a file stat, transcript tail or
  database row; never a process start or a catalog scan). A time newer than the
  store's watermark marks the session stale, so a turn run in the harness's own
  terminal while Sesori was away appears without a pull. An unchanged time, a
  harness that cannot answer cheaply (every ACP harness, OpenCode attach mode),
  a failed check, an archived session, a store-only read and an older page all
  serve the store with the harness untouched. Failure signal: an outside turn
  missing after reopening a Pi, Claude Code, Codex or OpenCode session, or an
  unchanged session waking its harness on every open. A first backfill stamps
  the same activity time, read before its fetch, so the open after it does not
  re-read the session again. Per-harness rules are in
  [Harness capabilities](../HARNESS_CAPABILITIES.md#opening-a-session).
- A turn another client sent can stream into the bridge's own ACP process
  without its prompt (Hermes, whose clients share one gateway). Its text marks
  the stored transcript incomplete until the next full re-read, whatever later
  live events store, so reopening the session shows the prompt and the whole
  answer. Failure signals: an answer without its prompt after reopening, or an
  empty answer after a bridge restart.
- For an app that sends `backgroundRefresh`, any read of a session that was
  backfilled before but is now behind its harness (found by the open check or
  marked by a pull) returns the stored page at once, flagged
  `awaitingHarnessSync`. An open then re-reads the session in the background;
  an older page or load-through does not, so the refresh announcement never
  drops history the reader just paged back to. A read that arrives while that
  re-read runs is also served from the store.
  A re-read writes only the rows that changed and hands over to other work every
  few milliseconds while it compares, so opening the chat, and every other
  request to the bridge, never waits for a long one. Failure signals: a chat of
  many thousand messages opening only after seconds, or the bridge answering
  nothing, while its harness is re-read.
  When the re-read lands, the bridge sends `session.history-refreshed`, and the
  open view runs its silent refresh, so the new turns are appended at the end
  of the transcript without a loading state. An agent or model the re-read
  found the outside turn used is sent first as `session.prompt-defaults-changed`,
  so the composer follows it as it would after a blocking read. A reader
  scrolled back from the newest message keeps the frozen transcript they are
  reading, and sees the new turns on returning to it. A failed re-read is logged, and the
  session stays behind, so the next read retries it. A backend that cannot
  restore the session is announced once, and its stored pages then carry the
  plugin's `cannotContinueMessage`. A first open with nothing stored still waits
  for its backfill. An app without the field gets no open check, and a read
  behind the harness waits for the re-read as before. Failure signals: a stale
  open showing a loading state, re-read turns not appearing while the session
  is open, or the transcript jumping when they do.
- When a backfill fails because the plugin reports that the backend cannot
  restore the session as stored (`PluginSessionUnrestorableException`; today
  OMP's "Could not restore model", and Pi when the session's recorded folder
  was deleted), an ordinary page or load-through read
  serves what the store holds instead of failing: flagged `awaitingHarnessSync`
  and carrying the plugin's `cannotContinueMessage`. An empty store serves an
  empty page with that message when the bridge has the session's row but no
  message rows; a session the bridge has no row for still fails. Nothing is written, so the store stays stale
  and the next open retries the backfill; once it succeeds the message is
  gone. The app shows the message under a "Can't continue this session" banner
  that floats above the transcript and fades in and out without moving it; the
  composer stays enabled. Any other backfill failure still fails the read.
- OMP replays history for a session its live `omp acp` process holds on that
  process (`session/load` returns the in-memory session and writes nothing),
  never through a second process: on 18.19.0 and 18.20.0 a second process
  that loads a held session writes an "open-elsewhere" copy when it exits,
  which shows up as a duplicate "Untitled session" (fixed upstream in 18.20.1,
  `cb8eb7ac`; the rule stays for those PATH versions). A session the live process does not hold
  still replays on a short-lived process. While a turn on a held session runs,
  the plugin reports `PluginSessionHistoryBusyException`. The read then serves
  the store with `awaitingHarnessSync` and no `cannotContinueMessage`, and writes nothing, so
  the first read after the turn backfills. The open transcript is not reloaded
  when the turn ends, so rows already on screen stay where they are. A prompt
  sent during an idle replay waits behind it. Failure signals: a second OMP
  session file or an "open-elsewhere" line in the OMP log after a history
  reload; a duplicate untitled session in the bridge's session list; a mid-turn reload
  failing or spinning until the turn ends; replayed messages showing up again
  in the live stream.
- A command, skill or MCP prompt run the bridge named keeps its card after
  reopening the session, a reconnect backfill and a bridge restart. The name
  (`MessageUser.invocation`) is part of the stored message, in
  `chat_history.db` and in an archived session's audit file, with no table of
  its own. A later update of the same message without a name keeps the stored
  one. A re-import gives the stored name to the replayed row the store matches
  it to, by exact id or by its existing content match, and a name the plugin
  read from the harness's own record wins. The name doesn't count in the
  replay match, so a named live row still matches its replay and is never kept
  twice. The bridge keeps the names of commands it sent in memory only until
  their user turn is stored. Where a harness records a run's arguments as a
  plain user turn of their own and no command line (Hermes `/queue <text>`,
  DeepSeek `/plan <text>`), a re-import folds that turn into the stored card
  when exactly one stored card and one replayed turn pair up, so the card is
  the only row for it and stays in front of the row that followed it live.
  Failure signals after a reload, a forced re-import (clearing the session's
  sync mark) or a bridge restart: a card turned back into a bubble, a card and
  a bubble for the same run, the argument turn shown beside its card, or a
  reply duplicated.
- A command or skill run the bridge stored keeps one card row in its place
  when a replay records it in another shape or not at all, on its first
  backfill and on every later re-import, including one after the backend advanced outside Sesori. The card
  goes to the replayed user turn between the same neighbors (an OMP prompt
  template's expanded text), or stays where it was when the replay has no row
  for it (an OMP skill run), and its neighbors still match their replayed
  rows. A run the harness handles itself and records nowhere, reply included
  (Hermes `/compress` and `/help`, OMP `/session`), keeps its card and reply
  in place, and the turns before and after it still match their replayed
  rows. Failure signals after an OMP command or skill run, or a Hermes
  `/compress` or `/help` followed by another prompt, and a reload or forced
  re-import: the card and the expanded text both shown, a reply shown twice,
  the next prompt shown both above and below the card, the card below the
  last reply, or the card or its reply gone.
- A replay under fresh ids on every load (OMP) still matches each live turn
  once on a later re-import, including a turn sent after an earlier import:
  the earlier imported rows around it shape its match. A turn whose content and
  neighbors repeat elsewhere in the session has no unique match without
  matching creation times, so its live rows are kept. A live reply the replay
  never holds (OMP drops a reply whose model call failed) stays after its own
  turn and does not separate the replayed turns around it. Failure signals
  after a reload or forced re-import: a live prompt shown twice, or all
  replayed prompts first and the live turns repeated below them.
- When a Grok sub-agent finishes after its turn, Grok tells the model with a
  user message of its own, which its replay marks as hidden. That message never
  shows, and the replies before and after it stay two messages, as they were
  live. A message the user sent always shows, even with the same text. Failure
  signals when such a chat is opened for the first time after the sub-agent
  finished: a `<system_notification>` bubble, or the replies shown twice.
- Every ACP harness replays each tool call as its own message, the shape the
  live stream captured, also after reasoning or text chunks stamped with a
  message id (Oh My Pi and DeepSeek stamp them). Text the stamped message
  continues after the tool follows as its own segment. A re-import or the first
  read after a bridge restart therefore matches the live tool row by id.
  Failure signal: after a forced re-import or a restart mid-turn, a tool turn
  shows its reasoning or tool call twice.
- A Copilot or Antigravity prompt whose turn was killed before any output stays
  its own message beside the next one after a restart, although their replay
  sends the two back to back without message ids. An Antigravity saved-file note
  stays with the text it was sent with. Failure signal: after a restart, two
  sent messages show as one.
- A store-only read (`storedOnly` on `POST /session/messages`) never backfills.
  It serves the store even when that store is behind the harness and reports
  that through `awaitingHarnessSync`, so a caller that cannot wake the harness
  still receives whatever transcript exists. A session for which the bridge
  holds no row reads as an empty transcript that the harness still owes. It
  also stays off the session write queue, so another reader's slow or failing
  backfill can neither delay it nor fail it; its rows and its sync marker come
  from one database snapshot instead, so a concurrent backfill or purge lands
  wholly before or wholly after the page. Every other read keeps the
  backfilling behavior, and an older app or bridge on either side of the
  contract keeps it too.
- The prompt index (`POST /session/prompts`) lists every rendered user prompt
  in the session's history, oldest first, whether or not the app has loaded
  it. Each entry carries its message id and `seq`, its kind (opener or
  follow-up, by the shared `splitPromptTurns` rule the client also uses), its
  number among all the session's user messages (hidden ones count but get no
  entry, matching `userMessagesBefore`), its creation time when the harness
  gave one, a preview of at most 300 UTF-16 code units, null rather than
  empty when there is nothing to show, and the stored message's `invocation`
  for a named run (the preview keeps the text, so an older app lists
  `/name args`). It reads like a store-only read: from
  the store in one snapshot, or from an archived session's audit file, outside
  the session queue, never backfilling. An image-only prompt is listed by its
  stored file name without reading the spill file. An unknown session, or one
  with no rendered prompts, lists none, and an empty session id is a 400, so
  the route never answers 404 and a 404 means a bridge that predates it. It does the same for every harness, since it reads only
  normalized history.
- A page of the prompt index (`POST /session/prompts/page`) holds up to
  `limit` of the same entries, oldest first: the newest ones, the closest
  before or after a `seq`, or the first one written at or after a date and
  the ones after it (the newest ones when nothing was written since). It is
  exactly that stretch of the whole index, its follow-ups and numbers
  included, also when a prompt's opener lies before the page. It carries a
  cursor each way, null where the prompts end, and how many the session has.
  It reads like the index does, but only the user messages' index and the
  messages since the last prompts before the page, so its cost doesn't grow
  with the replies of a long chat. The index in the history store is made when
  the store opens and has no schema version, so an older bridge still opens the
  file. An unknown position kind, an empty session id and a limit below one are
  400s; the route never answers 404, so a 404 means a bridge that predates it
  and the app asks for the whole index instead.
- A window of messages (`POST /session/messages/window`) holds up to `limit`
  stored messages around a chosen `seq`, or after one, without the messages
  between them and the newest one. Its `olderCursor` continues with
  `POST /session/messages`, its `newerCursor` with the next window, null once
  it reaches the newest message. When the chosen message is gone, the window
  opens where it was. It never waits for the harness or asks it for anything,
  and includes the text so far of a running reply. The same 400s apply and the
  route never answers 404.
- Prompt search (`POST /session/prompts/search`) finds a query in the whole
  text of every rendered user prompt, oldest first, whether or not the app has
  loaded it. The query matches literally and case-insensitively against the
  prompt's text, or an image-only prompt's file name, by the shared
  `promptSearchPattern` rule; each match carries its message id and a short
  excerpt (`before`, `match`, `after`) cut by the shared `promptExcerpt` rule
  the app also uses for loaded prompts. The store read selects only user rows,
  in one snapshot; an archived session's audit file is read whole and its user
  messages kept. Either read runs outside the session queue and never
  backfills. A blank query, an unknown session or a
  session with no match finds none, and an empty session id is a 400; the
  route never answers 404. The app asks only a bridge that sent the prompt
  index, so a v1.9.0 bridge, which has neither route, is never asked, and the
  app treats any search error, a 404 included, as an ordinary failure with
  Retry.
- Chat search (`POST /session/search`) finds a query in the whole text of the
  user's messages and the agent's replies in one of Sesori's own chats, newest
  first, in pages with a cursor, the total, and each match's author, date and
  excerpt. It can be limited to one author. Notices, automation, errors,
  thinking and tool output are never found; an image-only prompt is found by
  its file name. The query matches literally, ignoring case and accents; one
  of one or two letters ignores only the case of ASCII letters. The searched
  texts are the stored ones, so a value masked there stays masked, and the
  query is never logged. An empty session id, a limit below one and an unknown
  author are 400s; the route never answers 404.
- The bridge keeps a copy of those texts and a trigram index over them in the
  history store. After a start it compares each of Sesori's chats with them in
  the background, 250 messages at a time, without delaying the start; later it
  compares only the messages written since, right before a search reads. So an
  edited, deleted or re-read message is right in the next search, also one that
  an older bridge wrote in between, which knows nothing of the copy. A search
  whose texts aren't ready within 25 seconds, and one in an agent's, another
  session's or an archived chat, answers `notIndexed`, and the app searches the
  prompts instead. Deleting a chat deletes its texts and index entries with it.
- The load-through (`POST /session/messages/through`) returns, in one
  response, every message from a chosen prompt's `seq` (`throughSeq`) up to
  the app's oldest loaded cursor (`before`), through the same read path as a
  page: freshness, backfill, `storedOnly`, the archived audit file and the
  attachment projection behave exactly as they do for a page. Its cursor is
  `throughSeq` while an older message exists and null at the start of
  history, and its `userMessagesBefore` counts the users before `throughSeq`.
  `throughSeq >= before` and an empty session id are 400s. The app asks only
  a bridge that sent the prompt index, and every such bridge has the route,
  so any error, a 404 included, is an ordinary failure. A load asked for while
  a refresh is in flight is not sent. The app prepends the range like an
  older page, and its cursor and count only ever move toward older history,
  so a page that lands after a farther load-through cannot restore a newer
  pair. A load that lands after a refresh is discarded. It does the same for
  every harness, since it reads only normalized history.
- Session detail resolves canonical catalog metadata before the history request.
  A block does not itself withhold history: a cold blocked open reads store-only
  and renders whatever the bridge holds, with the block reported in the composer's
  place, whether or not that store is behind the harness. The chat falls back to an
  honest history-unavailable state only when there is genuinely nothing to show —
  the read fails, or it comes back empty and awaiting harness sync, so the
  transcript exists only behind the harness the user must enable. An empty store
  the bridge reports as current is an ordinary empty chat.
- A blocked load never requires harness-owned options and never asks for them
  dynamically: option discovery is served through the bridge's may-activate path,
  so a blocked open reads options cache-only rather than stalling behind a start
  attempt the block cannot complete. That cache-only read declines both the
  stale-options refresh and the legacy-bridge option fallback, which capture
  through the runtime the same way. A load that ran blocked also never opens the
  composer on that degraded catalog: eligibility arriving mid-load keeps
  interaction blocked until a strict refresh applies complete options, and a
  failure is classified against the interaction as it stands when the load lands.
- If a block arrives during reload, or metadata refresh fails, the loaded
  transcript remains and buffered session/global/part events are applied. That
  holds when the block also fails the content request: only a session with no
  rendered transcript to keep falls back to the unavailable-history state. Paging
  older messages is not gated on eligibility: a blocked chat pages store-only, the
  same way it opened, so scrolling back through a rendered transcript never waits
  on the harness. A page that fails keeps the cursor for retry.
- A chat showing "Failed to load messages" reloads once on each reconnect, as Retry does, even when the load failed while the app still showed as connected (a relay timeout just before the disconnect).
- A blocked chat that stays on screen keeps its bridge-side view declaration. A
  resume or reconnect that released it re-declares it even though the refresh
  itself is a no-op while blocked, so the visible chat does not mark its own
  updates unread in the bridge's unseen state, which only v1.16 apps show.
- On restored eligibility, the client refreshes history, options and pending input
  before interaction resumes. Failed content restoration keeps the transcript
  read-only, directs the user to reopen the chat, and does not misreport a successful
  availability check or offer a Check setup action.
- A first or externally stale backend replay adopts the latest assistant/error
  message's agent, provider, model, and available variant as the session's prompt
  defaults. The bridge persists that selection and returns it with the replay so
  the opening client cannot retain older session metadata fetched in parallel.
  A replay with no assistant/error attribution leaves existing defaults intact.
- OpenCode v2 replays its flat native content with the same message/part identity
  used by live updates, including tool cards, retry errors and agent-switch
  notices. Switch notices are system-authored and agent labels are display-ready.
  Live tool readback hydrates the named tool only; terminal assistant readback
  must not replay unrelated text ahead of queued deltas. Inbox acceptance is not
  delivery, and delivered control entries need not create a transcript bubble.
  A history failure remains a failure, not a successful empty transcript.
  Native reconnect refreshes metadata, activity and pending input before later
  events; failed refresh preserves useful state without claiming trusted idle.
- When DeepSeek needs a first or stale backfill, its plugin calls
  `deepseek/session/history` through the one long-lived adapter connection and
  reads isolated persistence without resuming an agent or starting a scratch
  process. Native session observations preserve seeded-child inherited boundaries
  and parent lineage. Released JSONL sessions use the harness's native format
  migration; history reads leave source bytes unchanged, and resuming may create
  a new native generation. It pages at complete message boundaries, returns at
  most 100 messages per page, rejects non-progressing or over-100-page traversal, and reuses the
  shared ACP replay collector. Direct user message IDs remain exact; assistant
  IDs use the deterministic ACP projection. Known DeepSeek history metadata is
  decoded once into typed fields and validated at the API boundary; malformed
  timestamps or sub-agent metadata fail the read rather than reaching replay.
  Unrecognized additive metadata remains intact when envelopes are serialized.
  Replay replaces a delegation's generic tool part using its enclosing tool-call
  ID and the latest typed metadata in chronological page order, without reading
  or mutating live child/delegation trackers. Child-linked tiles use the same
  direct-parent message/part IDs as live updates. Ordinary parts before, between,
  and after tiles preserve their order: the first ordinary run retains its IDs,
  and later runs get deterministic unique IDs with parts referencing their owning
  envelope, so database import cannot collapse separated runs.
- Antigravity history uses standard ACP `session/load` for replay and resume-first residency for live continuation when
  the exact capability is advertised, falling back to load only when resume is unavailable. Both paths run through the
  same bounded update normalizer and isolated profile. Session cwds come only from bridge/live bindings and standard
  `session/list`; Sesori reads no Google profile files and never mutates Google-owned history. Conversations made with
  the earlier `1.5.2` pin are not migrated.
- GitHub Copilot history uses standard ACP `session/load` on a dedicated
  short-lived connection. Replayed updates backfill the bridge transcript, while
  reopening a prior session after plugin, process, or bridge restart loads it
  before the next prompt without duplicating replay into the live stream. Sesori
  uses the public protocol and never reads Copilot credential or history files.
- Muse Code history uses the shared ACP path (`session/load` replay,
  `session/list` for import, load-first residency) through its `muse serve`
  adapter. The live process takes a session with `session/resume` (again when
  Sesori's tool headers change) and replays a session it already holds with
  `session/read`; any other session is read on a separate read-only process
  (`session/read` only, never resumed). History Muse can't return inline fails
  the load, so the phone can retry. Replayed user messages carry their text, not
  their images. Imports wait for a running turn to end. Verified live on 1.4.28
  with a custom endpoint: history after a bridge restart, for new sessions and
  for sessions created under `muse acp`, and a turn on a stored session after
  the restart.
- Grok history uses standard ACP `session/load` on a dedicated short-lived
  connection. Historical `_x.ai/session/update` and standard `session/update`
  frames are suppressed from the live stream only during the load window;
  extension frames received outside it remain live. The plugin reads only typed
  `summary.json` and `updates.jsonl` session data under the known Grok sessions
  tree for catalog attribution and child-owned prompt context; credential and
  configuration files remain outside the API. Root replay suppresses exact
  metadata-identified `spawn_subagent` cards and inserts one child-linked tile
  at the persisted lifecycle position only when that exact child's first
  user-message run is nonblank. A blank or missing first run produces no tile;
  later runs never substitute. Child ids use the same inherited load transport
  and replay their own standard prompt/tool/text history. Replay initialization validates Grok
  identity without changing live process defaults; after load, the session's
  complete model/provider/effort selection stamps all assistant/error/tile
  envelopes. Both persisted `_x.ai/session/update` facts and late
  `_x.ai/session_notification` settlement remain inside the existing quiet drain
  and never read or mutate live child state or the event stream. Corrected
  production-composition QA after PR #1429 verified one exact root/child catalog
  link, one root tile linked to that child, and a nonblank child-owned prompt in
  child replay. Owned-phone QA reached cold read-only child history. Fixed build
  `0187bb2b10` retained one tool row but two adjacent assistant rows on each side
  across two opens and another backfill. Structural inspection found replay's
  final text nonempty while live retained an empty text part. Anchored
  reconciliation now treats that empty retained snapshot as a strict prefix
  only when replay text is nonempty and every existing window guard passes.
  Final owned-phone QA on build `493bab1483` and two private backend reads each
  converged to one imported four-message sequence with no retained live
  assistant identities.
- Cursor `session/load` replaces only a fully typed completed foreground Task's
  generic card, preserving its replay-local part identity, title, output,
  attachments, and transcript order. Its typed replay input's
  `subagentType.unspecified` maps to one closed presentation value. Background,
  incomplete, malformed, unknown, nonterminal, unmatched, and update-only facts
  remain generic; an omitted cancelled Task remains absent. Replayed native
  sub-agent frames are ignored, so a reloaded tile stays childless even when its
  live tile linked a child session. Bounded production-composition QA
  passed two fresh cold loads with one equivalent completed childless tile and
  stable replay-local identity, without requiring equality with the live id.
  That QA predates native child sessions. On an authenticated account, these
  remain pending: whether loading a child id returns its transcript (needed
  before reloaded tiles can link children), whether `session/list` lists child
  sessions as top-level sessions, and whether pre-capability transcripts carry
  `agentId`.
- A failed Hermes turn shows exactly one error notice after any number of
  reloads, never none and never two, for every Hermes failure kind. Unless the
  model already streamed part of a reply, Hermes also sends its reason live, as
  its final text, and then fails the prompt with `admitted_turn_failed`, which
  adds no second notice. Hermes closes that live reason with its generic "Your
  request was not processed…" row; the live notice drops it, so the notice
  reads the same before and after a reload. After a streamed partial reply it sends no failure
  text, so the failed prompt shows live as Hermes's own "Your request was not
  processed…" notice. Hermes saves a different fixed row ("Your request was not processed…", or "This turn
  did not complete. Some actions may already have run…" after a tool ran, or
  "An automated delivery was interrupted…" for a lost cron or webhook turn) in
  its own history, or "This message was refused by the model's safety
  filter…" for a refused turn. That row replays as the turn's notice, so a turn that failed
  outside Sesori, or whose live notice an earlier re-import dropped, still shows
  one. When the live notice was seen, the reloaded notice shows only Hermes's
  live reason in place of the generic "Your request was not processed…" row,
  which says nothing more; the partial-turn warning still follows the live
  reason, because it says that actions may already have run. A notice an older
  bridge stored with the generic row appended after the live reason loses that
  appended row on the next reload or re-import. Accepted limit: live Hermes
  notices saved by v1.12.0 under the old name `hermes_turn_failure` keep the
  repeated generic line after a reload. An assistant message whose whole text is
  one of Hermes's notices is that notice. A reply that quotes one inside other
  text, adds to it or carries a tool or reasoning stays a reply, and so does a
  reasoning-only stop, which carries the model's last thoughts. Live and on
  replay, a notice shows Hermes's inline code without backticks
  (``run `hermes setup` `` reads "run hermes setup").
- An OMP reply that was aborted before it produced anything replays as one
  row, never as a reply bubble: "Interrupted by user" after a stop as the grey
  Stopped line, folded into the live stop's line, and "Request was aborted"
  otherwise as an error notice with that text. A reply that only mentions those
  words stays a reply.
- A DeepSeek turn refused by DeepSeek's content safety review (adapter 0.2.4+)
  shows exactly one error notice with DeepSeek's explanation, live and after any
  number of reloads. The adapter sends that explanation as one message under a
  `deepseek-refusal-` id and ends the prompt with `refusal`, which adds no second
  notice. A reply in the same words under any other id stays a reply, and so
  does other text under a `deepseek-refusal-` id.
- For any harness, a live error notice and the replayed error notice in the
  same place of the transcript are one notice even when they are worded
  differently. The error name is the notice's kind. A replayed notice of the
  same kind is a stand-in, so the live wording stands alone; one of another
  kind with another message id follows the live wording, which stays first. A
  replayed notice under the live notice's own id is an update from the
  backend, so with another kind and other wording it replaces the live
  wording. Notices in different places
  stay separate.
- Messages visible live but absent from the backend's replay remain visible
  after a stale re-read. Exact identities satisfy their replay occurrences
  first and anchor neighboring order by identity even when replay revises their
  payload. Among the remaining rows, replay replaces a live row only when it has
  the same normalized message and nearest-distinct visible-message context,
  up to the remaining replay multiplicity. A picture in a user's message counts
  only by being there: Oh My Pi replays it without its file name and may encode
  it anew. When either side contains repeated
  occurrences in one context, equal creation times align them even at equal
  cardinality; ambiguous rows with absent or different times remain. Conflicting
  known creation times also keep a singleton pair distinct. Equal content in
  another ordered context and additional repeated occurrences remain, while
  stored rows already stale at this import do not shape the comparison context.
  A compaction row with a known creation time, whose parts the fingerprint
  ignores, is matched by its content and that time without its context, so a
  live compaction row
  pairs with its replayed row even beside a live-only row such as the
  bridge's own `/compact` bubble, while distinct compactions, which never
  share a time, stay apart. A compaction row is no neighbour in any other
  row's context, so the live prompt and reply around a live-only compaction
  row (DeepSeek, OMP, Hermes's `/compress`) still pair with their replayed
  rows and the row stays between them, without duplicating the turn. Hermes's
  live-only session-split row follows its turn's reply and stays after it the
  same way. Grok's
  replay names its compaction rows as the live mapper does, so exact identity
  keeps one row across every re-import; Hermes's replayed summary row is named
  by its position in the replay. Hermes streams a reply that follows a tool
  round after a paragraph break it neither saves nor replays, so the live reply
  drops its leading whitespace; that reply and the tool cards before it show
  once after a reload, never twice with a copy that starts with a blank line.
  The content fingerprint ignores identity, time, agent/model attribution, and
  internal parts hidden from transcripts; alignment still uses available
  creation times as above, normalizes spilled attachments, and keeps replay
  metadata authoritative. One narrower boundary case also reconciles
  atomically: a standalone tool row with one exact deterministic identity may
  anchor immediately adjacent assistant rows when the preceding row is exactly
  equal and replay's following `MessagePartText.text` strictly extends live text
  as its only difference. An empty retained snapshot is a valid strict prefix
  only when replay text is nonempty and every window guard passes. Both
  three-row windows must be uniquely consumed, ordered identically, and free of
  conflicting known timestamps;
  ambiguity, a reverse prefix, changed reasoning/parts, or unrelated text keeps
  retained rows. Other retained rows rejoin at their recorded creation time
  while preserving relative order, so a
  catalog re-import cannot move old rows to the newest edge. A retained row
  the import cannot order by time, because it has no usable creation time
  (for example a live row the harness streamed untimed and later recorded
  under another identity) or the imported row it meets has none, keeps its
  stored place
  before the closest stored row the import holds below it; only a row with no
  such row below it stays at the newest edge. Failure signal: old automation or
  peer rows appear after the latest reply once a restart forces a re-import.
  A message a backend
  replay once contained is the opposite case: its later absence is a removal,
  so a re-read drops it. That is how a session rolled back outside Sesori — an
  edited message in the backend's own client, with no removal events reaching
  this bridge — stops showing the messages it replaced.
  A turn holding a stopped row (`kind: stopped`) is the exception: its rows the
  replay lacks, up to its last stopped row, stay while the replay still holds
  the turn's prompt, so a Codex reply the rollout never recorded and the
  Stopped row of a harness that records no stop survive re-imports. A rollback
  that removes the prompt removes them too.
  The start of a chat is the other exception: when the replay begins at a turn
  the store already holds, with no other user message before it, the harness
  compacted the session and replays what came after, so the turns stored
  before it stay. Failure signal: a chat loses its first messages after a
  compaction and a bridge restart.
- For the harnesses whose replay names its messages otherwise than the live
  stream (Antigravity, Copilot, Cursor, Grok, Hermes, Muse and Oh My Pi), a user
  message the store holds never goes because a re-read lacks it, wherever it
  stood, and it keeps its replies. Antigravity, Copilot, Cursor, Grok and Hermes
  replay without message ids, so their messages are numbered by place and a
  compaction moves the numbers; stored rows are matched by the user's texts
  first. A message deleted or rolled back in such a harness's own app therefore
  stays in Sesori. Failure signals: a message the user sent disappears or shows
  another message's text after a compaction, or a message sent once shows twice.
- Live streamed messages and parts become queryable immediately after they
  finalize, with the same visibility filtering and tool-output bound a backend
  fetch returns. Reasoning finalizes when the stream advances to assistant or
  tool output rather than remaining active for the rest of the turn, and an idle
  boundary still finalizes it when a backend omits its explicit end snapshot.
  Final text and reasoning snapshots are retained whether a backend emits them
  before or after its stream block-stop event. Clients request the latest page
  and page older messages on demand; a client predating pagination gets the full
  transcript.
- An ACP harness session compacted before its first read can replay from the
  compaction on (seen on Muse `1.5.1` and `1.5.5`). The opening prompt Sesori
  stored stays as sent, above the replayed messages. Failure signal: a later
  message shows as the chat's first one and the opening prompt is gone.
- A chat opened or refreshed while a reply is being written shows the text and
  reasoning streamed so far, on every harness, and the rest continues it. The
  store holds only finished parts, so the bridge keeps the running text in
  memory until the part is finished or the turn ends, puts it into the newest
  page, and sends the same text as a part update. That update corrects a client
  that replays the deltas it received while loading onto that page.
- Client history uses a reversed list. Nearing its oldest edge prefetches the
  next page, one request at a time, so paging back through history rarely stops
  dead at the edge. The check also runs after layout without any scroll: a
  first page, rows that shrink, or a taller window that leaves the oldest edge within
  reach loads the next page, and pages keep loading until the screen fills or
  the start of the transcript is loaded. A failed page is not retried on its
  own; the next scroll, layout change or finished refresh asks again. A page a
  silent refresh dropped or discarded is asked for again when the refresh ends. Prepended rows become visible without shifting the detached
  reading position or admitting messages and streaming changes that arrived at
  the newest edge while detached.
- After a reconnect inside the replay window, buffered events are delivered;
  after a longer gap, a refresh reconciles without losing finalized content.
  Text or reasoning still streaming through a client refresh keeps its
  accumulated content: the refreshed transcript replaces it only when the same
  part's fetched text starts or ends with everything streamed so far (the
  latter after a reconnect that missed the part's beginning), and a later delta
  continues from that fetched text. History supplies no completion signal for
  every backend, so this is decided by content, never by timestamps or status.
  After a backend event-stream gap, that plugin's stored transcripts stay marked
  incomplete until a full re-sync; later captures do not mark them complete.
  When OpenCode's event stream reconnects, a turn that ended during the gap
  settles idle and the session's newest reply follows it with all its parts, so
  an open session shows the final reply without a manual refresh.
- A client refresh reconciles the fetched page with the message and part events
  that arrived while the fetch was in flight instead of replacing the transcript
  wholesale: messages and parts added or changed live survive, removals seen
  live are honored, and a fetched replacement of an older part still lands. The
  model shown for the session comes from that installed transcript. An
  older-history page cannot start during a refresh, and one already in flight is
  dropped rather than spliced onto the refreshed transcript.
- Binary and attachment payloads are never stored inline in database tables; they
  round-trip through spill storage and still render. A slow or stuck request
  never blocks unrelated requests, other plugins, key exchange, or reconnects.
- Database rows and audit files written with the released flattened message-part
  contract remain readable after the in-memory model becomes sealed variants,
  including known part types whose variant-specific fields were omitted. Those
  omissions become temporary non-null compatibility defaults when decoded.
- A tool part stranded in `pending`/`running` after its turn ended is finalized
  to a terminal error, for every backend. The sweep runs when the session goes
  idle (finalized parts are also delivered live as part updates) and on a
  history read whose page still holds an open tool part while the session is
  neither busy nor retrying (a stored-only read never sweeps) — whether the
  page came from a backfill or from a store
  kept fresh across an abrupt bridge death — including when the status is
  unobservable, since a stopped backend hosts no live tool. Finalization never
  advances the session's freshness marks, and a genuinely running tool swept by
  the turn-start race is corrected by its next live capture. An open subtask
  part is swept the same way but to `cancelled` with no error text; because a
  root stays busy while any of its sub-agents runs, a live background
  sub-agent is never swept, only one whose bridge died. A compaction part still
  running is swept the same way to a failed compaction with the `turnEnded`
  reason, shown as "Compaction stopped · the turn ended first", also when it is
  the page's only
  unfinished part; completed and failed compactions are left alone.
- Codex parent history joins a `spawn_agent` only to the exact nested
  `item_completed/SubAgentActivity` id and replaces that generic card with one
  child-linked subtask tile. Child replay first trims any copied parent prefix,
  then uses only the initial child-owned turn for plaintext `NEW_TASK` prompt
  precedence and first-terminal selection; resumed turns cannot rewrite either.
  Encrypted input keeps the exact matching spawn message and never exposes its
  envelope header. Missing or mismatched activity leaves the generic card.
- Live Codex assistant and error messages carry the thread's model and
  reasoning effort (as the message variant), matching what replay reads from
  `turn_context`: a root takes them from `thread/start`/`thread/resume` and the
  effort each turn selects; a sub-agent takes the model and effort its started
  `subAgentActivity` resolved (codex-cli 0.167+), else its `thread/read`.
- A Codex thread started on another model provider that is still defined in
  the Codex config resumes on its own provider from codex-cli 0.168.0. It is
  refused on `thread/resume` with structured `error.data` when that provider is
  no longer defined (`modelProviderNotConfigured`), a policy requires another
  (`modelProviderPolicyConflict`), or, on a 0.166.0 to 0.167.x PATH install,
  it merely differs from the default (`modelProviderMismatch`). The send fails
  as a 409, never as a generic 500, and no `turn/start` is sent. A mismatch
  names both providers and says to switch back; a provider no longer configured
  is named with a hint to add it back to the Codex config; a policy conflict
  names the thread's and the required provider and says the session can't be
  continued.
- Codex rollout replay applies each `thread_rolled_back` marker to the history
  surviving before it. `num_turns` counts user turns; each removed turn includes
  its user, assistant, reasoning, tool, and terminal records, while earlier
  turns and content appended after rollback remain visible. Repeated markers
  therefore compose cumulatively. A child rollout created with `fork_turns`
  first omits the copied parent prefix from its transcript. Trimming requires
  the child's leading `thread_source == subagent` metadata followed by the
  copied parent `session_meta`; root sessions, ordinary forks, malformed
  headers, and copies whose first child-turn boundary is unresolved remain
  untouched.
- Codex history follows reverted and forked rollouts. From `0.167.2`,
  `thread/revert` (also the Codex TUI's backtrack) writes the thread's next
  rollout as `rollout-<ts>-<threadId>_<rolloutId>.jsonl` and keeps the old
  file; a paginated `thread/fork` writes `rollout-<ts>-<forkId>.jsonl`. Either
  starts with `session_meta.history_base = {thread_id: <a rollout id>,
  end_byte_offset}` instead of copying the kept prefix. The catalog lists a
  thread once, at its newest rollout (file-name timestamp, then rollout id),
  with the thread's original creation time. Replay prepends each base's first
  `end_byte_offset` bytes, following the chain (a fork of a reverted thread,
  a revert of a fork), and finds a base by rollout id under `sessions/` or
  `archived_sessions/`. A missing base, or a chain that loops back to a
  rollout already read, leaves only the later history, with a warning in the
  bridge log. A fork keeps the source's turn and item ids for
  the inherited turns. Deleting a reverted thread removes every rollout it
  owns except those another thread's `history_base` still builds on, such as a
  fork's base, which it keeps and `thread/archive`s, so the fork reads the same
  before and after its origin is deleted. Legacy rollouts keep their
  single-file layout and `thread_rolled_back` replay.
- Codex replay keys a user prompt by the `item_completed/UserMessage` item
  written after its response item, with that item's start time, which is the
  id and time the live `userMessage` row carries. A re-import therefore
  replaces the live prompt row instead of adding a second copy. Rollouts
  without that item keep the response-item id.
- When only the Codex app-server socket drops, the plugin idles the sessions
  that were active and resumes them on the next connection. When an
  established connection drops while such a session awaits its resume and the
  process still runs, the plugin reconnects at once, without waiting for a user
  action; a resume cut off by another drop waits for the following connection,
  and the work state stays unknown until every session's resume either
  succeeds or is rejected by the live server. A rejected resume leaves its
  session idle. A drop during a handshake, or
  with no session to resume, reconnects on the next request. When the process
  has exited, the plugin does not reconnect on its own; the runtime monitor
  handles the exit. A session whose turn `thread/resume` still reports in
  progress turns busy again and keeps its turn id for stop. A session whose
  turn ended during the outage stays idle and receives its newest assistant
  reply from the rollout.
- Claude's CLI-authored API-failure assistant frame and its terminal result
  render as one error with the persisted assistant message identity. Transcript
  records marked `isApiErrorMessage` replay as that same error rather than as a
  synthetic assistant reply, so live capture, cold open, and stale re-read do
  not show the backend text twice. Claude sub-agent transcripts
  (`<root>/subagents/agent-<agentId>.jsonl`) replay as child sessions with stable
  message and part identities, so an open child screen converges after a reload
  without duplicates; nested sub-agents replay under the root. A command Claude
  queued mid-turn (a follow-up, a peer message or a task outcome, persisted as
  a `queued_command` attachment) replays where the model received it with the
  live frame's id, sender and parts: follow-ups as user messages, peers and
  unabsorbed task outcomes as Automation, and a known task's outcome folded into
  its tile, so reload and re-import keep it in the same turn as live.
- A `user` frame Claude's CLI generated itself never renders as a user turn,
  live or replayed. The CLI flags it `isSynthetic` on the stream and `isMeta` in
  the transcript; both spellings mean the same thing and are normalized at the
  parse boundary, so an injected skill body, an image caption, a continuation
  nudge and sub-agent plumbing are dropped instead of rendering the whole text
  as a user bubble. Invoking a skill therefore shows only its `Skill / <name>`
  step row. Sesori's own peer injections carry the same flag and stay visible as
  Automation, as do tool results, task-notification outcomes and the summary
  that follows a compaction boundary. Material failure signals: a skill body,
  image caption or automation preamble appearing as a user bubble during a live
  turn, a peer message disappearing, or live and replay disagreeing about which
  user turns are visible.
- An Oh My Pi notice the harness wrote to the model (such as the leftover
  background-process reminder) never renders as a user turn after a reload.
  OMP replays its developer-role messages as plain user chunks, so a replayed
  user turn whose every text part is one whole `<system-…>`, `<tangent-notice>`
  or `<irc>` block is dropped; the replies around it stay. Material failure
  signals: a `<system-reminder>` bubble appearing after reopening an OMP
  session, or a user's own message that quotes such a block disappearing.
- Claude history follows the active branch of a rewound transcript. A rewind in
  the Claude Code terminal (Esc Esc) or a resume with `--resume-session-at`
  leaves the old turns in the `.jsonl` and parents the next prompt to an earlier
  record, so history keeps only the chain from the active leaf: a later
  `last-prompt` record's `leafUuid` when it names a record, otherwise the newest
  main-chain record (sub-agent records never become the leaf). A branch dropped
  this way always starts with a user prompt; parallel
  tool calls, whose results hang off separate records of one assistant message,
  sub-agent records and the turns before a compaction (followed through the
  boundary's `logicalParentUuid`) all stay. A rewind to before the first message
  also drops the old first prompt from the fallback title when the new first
  prompt sits within the catalog's bounded header read. A linear transcript
  reads exactly as before. A store that imported both branches before this
  converges on the next re-read of the session.
- A first-message edit moves the session onto a new harness session and
  tombstones the old one with its sub-agents, so catalog import and startup
  cleanup never bring the old conversation back as a second session
  ([session edit and fork](session-edit-and-fork.md)).
- Pi history follows the active `leafId` branch while retaining visible
  pre-compaction messages, applies thinking-level changes to later assistant and
  error messages on that branch, and omits compaction and branch-summary
  payloads. File fallback is allowed only for Pi's exact no-model startup
  failure, applies v1-v3 migration in memory, and never exposes persisted paths
  or execution-only prompt context to remote clients.
- Pi live assistant finals use the same message identities, parts, bounded tool
  results, terminal failures, and settled compaction row as cold replay; only
  the live row carries Pi's trigger, because history entries record no reason.
  Streaming text and reasoning follow their content indices, tool progress
  replaces cumulative output, and `toolcall_start` metadata
  announces a pending tool before execution begins without duplicating it at
  `toolcall_end`; a start without metadata waits for the terminal tool-call metadata.
  `message_end` remains authoritative, and only `agent_settled` marks the session idle.
- A turn a bridge stop cut off is recorded, for every harness. The bridge keeps a
  durable running row for each session with a turn in flight (busy or retry
  marks it, idle clears it). Once shutdown begins, idles no longer clear rows,
  so a stop by signal records the same turns as `kill -9`. When a plugin becomes
  ready, each row an earlier run left is resolved against the plugin's statuses,
  starting the plugin for a short-lived generation when it is not running yet:
  a turn still running is adopted, and an idle or unknown session gets an
  unacknowledged interruption after its newest stored message, delivered as the
  session's `interruption` with a session update. A session with no stored
  message only loses the row. A failed status read keeps every row for the next
  readiness or run. Conversion and adoption act only while the row still holds
  the time they read, so a turn this run started meanwhile is left alone. A
  re-import that replaces the anchor message moves the interruption onto its
  replacement. The row a cut-off turn ends on lacks the next row its replay
  holds, so while it is still the store's newest row a re-import matches it by
  its previous row and its content, which the replay may complete when the stop
  landed mid-stream (an empty Oh My Pi reasoning row, for example), provided
  their known times agree and exactly one replayed row qualifies. The first
  read after a restart, before the plugin resolves the running row, matches it
  the same way, so it shows once. Opening the session, or the bridge accepting
  a prompt for it, acknowledges the interruption with one session update; an
  acknowledged one stays stored. Sessions from a bridge without this report no interruption.
- A bridge that stops by signal or restarts for an update keeps the text a reply
  had streamed so far, also for a harness that records no interrupted message
  (Codex) or hands it over only once interrupted (Oh My Pi, Claude Code). Claude Code
  with a running sub-agent is ended without an interrupt (see the restart notice
  below), so there the bridge keeps the text it streamed itself. The bridge takes
  messages and their parts from the plugins until the shutdown's interrupts end;
  nothing else those turns end with, error rows included, reaches the stopping
  bridge. A chat opened mid-reply keeps the text too, above the stopped row.
- A harness that stops, whether a refused sign-in, a forced turn-off or a crash stops
  it, still hands over what reached the bridge before the stop: messages, error rows,
  their parts and the end of a turn, in order. So the last message and its error row
  stay in the chat, also when another message runs before anyone opens it, and a turn
  that had ended counts as ended. Nothing else that waited gets through, so no status
  shows the stopped harness as busy. The one exception from during the stop: the row
  of a Sesori notice Claude Code dropped unread is removed, so the chat never shows a
  notice the agent did not get, nor two rows once it is sent again.
- After `kill -9` or a crash of the bridge, the unfinished reply shows as far as
  the harness itself saved it, once and above the cut-off line. A harness that is
  still running when the bridge starts again gets an interrupt (Ctrl-C), not
  SIGTERM: Claude Code saves its unfinished reply only on an interrupt, and
  saves the whole reply when it finishes before the next start. Codex saves a
  reply only if it finishes within the 10 s it gets to end. Pi saves the text by
  itself. Oh My Pi does too, but leaves it out of the history it hands over, and
  Grok saves nothing, so for these two that text stays missing. When the
  harness dies with the bridge (power loss), the unfinished message is missing.
  Failure signal: after `kill -9` and a quick restart, a Claude Code reply cut
  off mid-text shows an empty row instead of its text.
- A message Claude Code held when the bridge or Claude Code stopped, and took
  after all, shows once. A re-import gives it back the prompt id it was sent
  with, found by the id Claude Code records it under, never by its text or
  time. Failure signal: the message in the chat and a "May not have been sent"
  row for it, or that row gone for a same-text message that was not sent.
- A prompt the bridge captured no reply for before it stopped shows once after
  a re-import, also when the harness finished its turn on its own (Hermes runs
  turns on its shared gateway). It takes the first replayed user message after
  the row before it when their content, attachments included, is identical.
  Pairs are one to one and in order: "continue" sent twice shows twice, and
  stays so when the harness recorded only one. A prompt whose reply was
  captured never pairs by order, and neither does one that follows a row an
  earlier import wrote under an id the harness no longer uses (Oh My Pi replays
  under fresh ids). Failure signal: after a bridge stop and the
  end of the turn, one sent prompt shows next to its replayed copy, or two
  equal ones become one.
- A stopped or cut-off Hermes turn shows once after a re-import. Hermes saves a
  turn stopped before any output with a failed-turn row of its own; the prompt
  and its "stopped" row still show once each, as stopped, also after later
  imports. The same holds when the bridge ended in the middle of the reply (the
  empty reply row it left goes once the turn is over), and for a second message
  sent while the first ran, when Hermes failed the first and answered only the
  second. An answered prompt pairs only when the replay holds one of its replies
  under a prompt of identical content; otherwise it stays visible. "continue"
  sent and stopped twice shows twice. Failure signal: a sent message, a
  "stopped" row or an empty reply beside its replayed copy.
- After a bridge restart, Sesori and its agents pick their work up again by
  themselves. Once a plugin's left running turns are resolved, at its first
  readiness in the run whose session statuses could be read (a failed read
  keeps the notice for the next readiness), each orchestrator and each agent on
  it that is not paused or retired and has open work items, or whose own turn
  or sub-agent the restart cut off, or whose background command it stopped, gets
  one Sesori notice (`bridgeRestarted`, summary
  "Sesori restarted") after its turn. It says to check which sub-agents and
  background tasks still run, to resume the sub-agents the restart stopped, and to
  relaunch only what can't be resumed. It lists each of the session's own cut-off
  sub-agents by name with the harness's own id and the way to resume it:
  SendMessage in Claude Code, `resume_agent` before `send_input` in Codex. On any
  other harness it says Sesori doesn't know the id and to start that one again. It
  tells the agent never to write to another session it finds in the folder, and not to
  start a second sub-agent for work a resumed one goes on with.
  It also names each command the session or one of its direct sub-agents left running in the
  background that the stop ended, in the short form of the restart question
  (`npm run dev`), and counts those without one. It says they don't start again by
  themselves and to start only the ones still needed. Each is told once, at the
  next start. The names are read before the bridge interrupts anything, within two
  seconds; a killed or crashed bridge names none, a paused agent doesn't hear them
  later, and OpenCode 2's commands, which run on, aren't named. Failure signal: any
  part of a key or address in the notice; a command named that still runs. A
  sub-agent started by another sub-agent isn't listed. Claude Code's sub-agents can be
  resumed after a restart of the bridge, an update included: they keep their history,
  and are told which command was cut off; neither it nor the rest of its shell line runs
  on, and it isn't run again by itself. No process of theirs stays behind. A sub-agent the user stopped stays stopped. Failure signal:
  "was stopped and won't be resumed" after a restart nobody pressed Stop in.
  For a cut-off turn that notice is the continuation, so the
  session gets no second message and the bridge accepting it acknowledges the
  interruption. An idle orchestrator or agent with no open work, no cut-off own
  turn or sub-agent, and no background command stopped by the restart gets
  nothing: reopening the desktop app starts no turn in it. An agent paused while
  the notice waits gets nothing. Ordinary
  sessions keep the interruption and the manual Continue. An agent that stays
  idle with open, unblocked items afterwards is also woken by Sesori's work
  loop (see `sesori-mcp.md`), counting its idle time from the pass after its
  left running turn was resolved.
<a id="a-refused-turn-goes-on"></a>

- A turn of Sesori or an agent that Claude Code's refused sign-in ended goes on by itself once a check finds the
  login fine, seconds later or after the user signed in. The same holds, on every harness, for a turn that was
  running when a confirmed refusal stopped the harness. The session gets one Sesori notice, "Sign-in works again ·
  continuing", below the "Not logged in" line; its message is not sent again, as the harness has it in its history.
  - The notice tells it to check what is already done, and what may have changed something outside the computer,
    before it continues. An agent's ends with "Don't ask Sesori first."; Sesori's own doesn't.
  - What already waits for that session goes on with the turn alone, so while something waits or is on its way there is
    no "Sign-in works again" notice: a stored notice; for an agent, a message to it, such as the user's answer; for
    Sesori's own chat, a page or To-do the user answered, settled or sent back that Sesori hasn't heard about. A page
    or To-do still open for the user, one Sesori withdrew, and an approval page the bridge acts on hold nothing back.
    When the bridge can't read what waits, no notice goes out. An answer given just as the notice goes out follows it.
  - The same holds after a usage limit's reset, also when the reset passed while the bridge was off: while something
    waits for Sesori or an agent, no "Continue." goes out (`quota-auto-continuation.md`).
  - In Sesori's own chat a waiting answer holds the notice back even when that answer can't be sent. It stays stored
    and goes out with the next answer, when Claude Code next turns ready, or after a bridge restart.
  - A stored notice the harness surely never read goes out again once the refused turn ended. One nobody knows about
    is not sent again: the next waiting answer goes on with the turn, or the notice when there is none.
  - No notice goes to a session that got a new message or a Retry since, that the user stopped (also when the refusal
    arrives after the Stop), whose turn had ended before the harness stopped, or that is paused, retired or archived.
  - Refused again before a turn ends well, the session gets no second notice; the sign-in card shows instead.
  - It is kept in memory: after a bridge restart in between, only the restart notice continues a cut-off turn, and a
    refused turn without open work waits for a message. Ordinary sessions keep the error line and get no notice.
    A sub-agent cut off while the session that started it is idle isn't reported.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Headless bridge, one representative plugin: a previously synced session's transcript is served with every backend stopped, and an unsynced session's store-only read serves its stored rows flagged as awaiting harness sync without starting one. Automated client: a cold management block resolves canonical metadata, requests the transcript store-only, renders it with the block reported in the composer's place even when the store is behind the harness, and falls back to the history-unavailable state when the read fails or comes back empty and awaiting sync. |
| L2 Routine | Headless bridge, one representative plugin: stop the bridge mid-turn with `kill -9` and again with SIGTERM, restart, and confirm the session reports an unacknowledged interruption that a view declaration acknowledges. Automated client: a live block preserves messages; a block or metadata failure during reload restores the transcript and replays buffered events; content restoration failure stays read-only with guidance to reopen the chat. Live plugin, representative: first backfill, replayed prompt-default persistence and response precedence, live capture that becomes immediately queryable, semantic identity reconciliation with ordered-context and multiplicity preservation (including normalized attachments), stale re-read ordering for retained live-only rows, and paging older messages on a transcript longer than one page. Automated OpenCode, Codex, Claude, and Pi coverage preserves available historical effort or thinking-level variants from assistant/error messages; Codex also covers live assistant/error messages carrying the thread's model and effort variant for roots and sub-agents (activity values over `thread/read`, also when that read fails), and the provider-refused resume as a 409 with no `turn/start` (fake-transport plugin tests), trims only verified sub-agent copied prefixes while preserving root and ordinary-fork history, and replays rollback markers to remove reverted turn content and subtasks while retaining prior and subsequently appended turns, including cumulative rollbacks and fork-prefix boundaries, and after a mid-turn socket drop reconnects without a user action, also past a second drop during the resume, and turns the session busy again when `thread/resume` reports its turn still running, or sends the final reply when the turn ended during the outage, while a drop during that reconnect's handshake starts no further attempt and a resume the live server rejects releases the work state, which stays unknown while another session's resume is pending; Claude also covers one stable live/replay identity for a CLI-authored API failure and suppression of its duplicate terminal result, plus live/replay parity for queued follow-ups, peer messages and task outcomes, and hiding harness-generated user frames under either flag spelling while keeping peer injections, tool results and task outcomes, and following the active branch of transcripts recorded live on Claude Code 2.1.322 (terminal rewinds, including to before the first message and its fallback title, a resume at an earlier record, parallel tool calls and compaction), while Pi covers active-branch attribution and file fallback. Automated Hermes coverage maps every Hermes failure-copy family to an error notice live and on replay, replays the saved failed-turn rows (full and partial) as the turn's notice without merging adjacent prompts, and keeps replies that quote a notice and reasoning-only stops as replies; bridge-store coverage keeps one notice per failed turn across re-imports: the live reason alone over a same-kind saved row, the live reason then a saved row of another kind, an earlier appended same-kind row dropped again, and the saved row alone for turns that failed outside Sesori. Automated Pi coverage also includes v1-v3 fallback migration, compaction visibility, hidden-context decoding, bounded tool/image mapping, content-index streaming, early tool-call metadata with the missing-metadata fallback, duplicate terminal suppression, cumulative tool updates, and live/replay final parity. Automated DeepSeek coverage checks direct-parent live/replay tile identity, multiple ordered storage-safe content runs, latest metadata across pages, unbound startup errors, live-state isolation, and a content refusal shown as exactly one error notice live and on replay, while the same words under an ordinary id stay a reply. Automated Codex plugin: recorded revert and fork rollouts replay their kept prefix, including a base in `archived_sessions/`, a missing base, and a reverted thread whose delete removes every rollout. |
| L3 Release | Client end to end on the release-target client platform: compare cold blocked history, a live block after history renders, and restored eligibility without route reopening. Every supporting production plugin: open a long session, page back, continue a live turn, reopen cold, and confirm live and replayed content converge including tool parts and image parts where declared. Grok additionally retains its exact loaded model/effort attribution across first load, cold reopen, plugin restart, and bridge restart. |
| L4 Extended | Client end to end on macOS desktop and iOS, plus an Android variation: change availability from a second client while history is visible and while reload is in flight, page back through an older page on a blocked session whose store is behind the harness, and confirm a blocked session the bridge stored nothing for reports the block instead of an empty transcript; reconnect inside/outside replay and switch bridge identity without losing retained or buffered content. Relay integration plus owning client automated coverage, every supporting production plugin: session advanced through the backend's own CLI, plugin restart and event-stream-gap invalidation, bridge restart, client reconnect inside and outside the replay window without refresh losing concurrently finalized content, two clients on one session, a slow request beside unrelated traffic. Copilot and Grok additionally replace their ACP process, reload the same session, and converge standard replay with the bridge transcript without duplicate live delivery. |
| L5 Full | Automated and headless bridge for the prompt index (store and archive reads, hidden and image-only prompts, empty-id validation), prompt search (store and archive reads agree, case-insensitive literal match in a prompt's text or an image-only prompt's attachment name, blank query and unknown session find nothing, empty-id validation), the load-through (store, store-only and archive reads of one range, the cursor ending at the first message, range and empty-id validation) with the app's older-only cursor and count, unreadable or partial store artifacts, interrupted backfill, and startup reconciliation; packaged or external for pagination's released-client shape; live plugin for very large transcripts. Every supporting production plugin. |

## Exploration Guidance

Vary transcript size relative to page size and how far back you page. Vary the
disruption: stop the plugin, restart the bridge, drop the client link briefly and
then beyond the replay window, or advance the session from the backend's own CLI
between reads. For Antigravity, compare load replay with resume-first live
residency, plugin/process/bridge restart, and import through `session/list`. For
Copilot and Grok,
compare ordinary reopen, plugin restart,
bridge restart, and forced ACP process replacement for the same imported
session. For Grok, also vary a changed loaded model/effort and confirm replay
uses the loaded tuple without replacing live defaults. Vary root versus child
sessions and content types, since tool and image parts converge by their own
rules where supported.

## Failure Signals

- A cold blocked chat hides a stored transcript behind a full-screen notice,
  renders an empty chat for a session whose history the bridge says the harness
  still owes, fails to load because harness-owned options were required, or
  reports a blocked read failure as a generic error instead of the block. A blocked
  open or a blocked page-back requests the harness-backed read. A live
  block/reload race blanks messages, loses buffered events or turns a metadata
  refresh failure into a cold shell.
- A blocked open waits on dynamic option discovery, a stale-options refresh, or
  the legacy option fallback, or lets any of them start the harness. A block that
  races a reload replaces the rendered transcript with the unavailable shell.
  A blocked load opens the composer on its degraded option catalog when eligibility
  arrives mid-load, or reports a mid-load eligibility change against the stale
  interaction the load began with. A resumed blocked chat stays undeclared and
  marks its own updates unread. Interaction returns before a successful content/options refresh. A failed restoration erases the retained
  transcript or tells the user that availability itself could not be checked. A
  blocked state other than authentication-required or unavailable offers Check setup.
- The prompt index misses a prompt or lists a hidden one, kinds a prompt
  differently from the app's loaded-range turns, numbers prompts differently
  from `userMessagesBefore`, drops an image-only prompt, answers 404 for a
  session it does not know, starts the harness, or reads an archived session's
  purged store instead of its audit file.
- Prompt search misses a prompt whose text, or an image-only prompt whose
  attachment name, contains the query, matches assistant text or a hidden prompt, treats the query as a
  pattern, answers 404 for a session it does not know, or cuts an excerpt
  differently from the app's loaded-prompt search; the app asks a bridge that
  sent no index, or reads a search error as an older bridge.
- The load-through misses or duplicates a message at either end of its
  range, reports a cursor or count that differs from paging back to the
  same prompt, reads differently from a page on the store, store-only or
  archive path, splices a range read from a cursor that a refresh was
  replacing, or lets a late older page move the app's cursor back toward newer
  history.
- An unrestorable session's history open returns a load failure instead of
  the stored transcript, the banner is missing or persists after a successful
  backfill, the fallback marks the store synced, or the banner moves the
  transcript or disables the composer.
- A store-only read reaches the harness, waits on or fails with another reader's
  backfill, fails instead of serving what the store holds, returns parts that
  belong to a different transcript than its messages, or misreports freshness in
  either direction — a current store flagged as awaiting sync, or a stale one
  served as complete.
- Cursor replay duplicates a generic Task card and tile, changes replay-local
  identity or order across loads, or turns incomplete/background facts into a
  completed subtask.
- A failed Hermes turn shows its error as plain assistant text, shows no notice
  after a reload, shows two notices or a notice beside Hermes's saved "Your
  request was not processed…" text, loses the partial-turn warning or the live
  reason, repeats the generic saved row after the live reason, merges the
  failed prompt into the next one, or hides a reply.
- A reloaded OMP session shows "Request was aborted" or "Interrupted by user"
  as a normal assistant reply, or a stop as a red row or two Stopped lines.
- DeepSeek replay duplicates a generic delegation card and child tile, attributes
  a nested tile to the root instead of its direct parent, changes live child
  activity, loses latest terminal metadata across pages, or collapses/reorders
  ordinary-content runs when imported by message/part identity.

- Opening synced history starts a stopped backend, or content visible live
  disappears after a refresh or reopen.
- Reasoning still says `Thinking...` after answer or tool output has started, or
  disappears after reopening because only its empty start snapshot was retained.
- A refresh during a streaming answer drops the text streamed before it, so the
  next delta renders alone, or shows a shorter fetched part over longer live
  text.
- A chat opened mid-reply lacks the words written before it was opened, or
  shows some of them twice.
- A message or part that arrived while a refresh was fetching disappears when
  the refresh lands, or the session's agent/model label lags behind an assistant
  message already on screen.
- A page boundary duplicates, drops, or reorders messages, or history ends early.
- An id-less ACP reply reuses a pre-restart fallback identity and overwrites an
  earlier answer instead of remaining distinct.
- Loading an older page shifts the reader's viewport, remains hidden until
  reattachment, or triggers repeated requests while one page is in flight.
- A session advanced outside Sesori keeps serving the old transcript, or stored
  transcripts are marked complete after a gap without a full re-sync.
- A stale re-read moves an older retained message to the newest edge, keeps a
  second copy of one visible message solely because replay changed its identity,
  collapses equal content from a different ordered context or beyond replay's
  multiplicity, or keeps showing a message the backend removed — a rolled-back
  turn reappearing above the edited one that replaced it.
- Replay reconciliation logs malformed persisted prompt, transcript, or tool
  content instead of a privacy-safe decode failure with message/session context.
- A released database row or audit file is rejected because a known message-part
  payload omitted variant-specific data, or a decoded known variant still carries
  null variant data.
- Pi falls back after an arbitrary RPC failure, shows an abandoned branch or
  summary payload, exposes a private persisted path or hidden prompt prefix, or
  rewrites backend-provided error text in mapped history.
- A Pi streamed part changes identity when finalized, a tool remains invisible
  until execution ends despite valid start metadata, a duplicate terminal tool
  event repeats the pending card, or `agent_end` marks
  the session idle before `agent_settled`.
- Buffered events are lost after a reconnect inside the replay window, or a slow
  request stalls other requests, plugins, or reconnects.
- After an OpenCode event-stream reconnect, a session whose turn ended during
  the gap stays busy, or an open session misses the final reply.
- A Codex rollback leaves reverted user, assistant, reasoning, tool, or subtask
  content visible; removes an earlier retained turn; drops content added after
  the marker; or applies a repeated marker to the original instead of already-
  rolled-back history. A Codex child transcript repeats copied parent turns, or
  a root, ordinary fork, or malformed rollout loses its own first turn because
  it resembled a copied sub-agent prefix.
- After a Codex revert, Sesori still shows the reverted turns, misses turns sent
  after the revert, or lists the thread twice; a Codex fork shows only its own
  turns, or repeats or loses inherited ones; a deleted reverted thread comes
  back with its pre-revert history.
- A Codex prompt sent from Sesori appears twice after a reload or reconnect.
- A live Codex sub-agent message shows the config default model or no effort
  while its reloaded copy shows the child's own model and effort.
- A Codex send on a thread from another model provider fails as a 5xx or with
  a message that does not name the providers.
- After a Codex app-server socket drop, a session whose turn kept running
  shows idle until the user acts, or a turn that ended during the outage
  leaves its final reply missing until the page reloads.
- A Claude API failure appears once as ordinary assistant text and again as an
  error, or changes identity between live delivery and transcript replay. After
  a bridge restart an idle Claude root still shows a running subtask tile, or a
  busy root's live background sub-agent tile is swept to cancelled; a child
  transcript duplicates its parts after reload. A mid-turn Claude follow-up,
  queued peer message or task outcome disappears, changes identity or moves to
  another turn after reload or re-import, or a finished background task tile
  shows cancelled after reload. A Claude session rewound in the terminal shows
  the abandoned turns beside the new ones, or loses one of two parallel tool
  calls or the turns before a compaction.
- A stored compaction stays running after its turn went idle or after an
  ordinary history read of an idle session (a store-only read skips the sweep,
  as it does for tools), or the sweep rewrites a completed or failed
  compaction.
- Antigravity reads Google profile files for session metadata, scans private SQLite/brain/token content, writes Google
  history, retries an arbitrary resume failure through load, or normalizes live and replay differently.
- A Copilot restart prompts before `session/load`, duplicates replay as new live
  output, or reads private history files instead of the ACP replay boundary.
- Grok replay mutates live defaults or child state, stamps messages from an
  incomplete tuple, loses loaded effort/model attribution, duplicates replay as
  live output, prompts before cold load, reads credential/configuration files,
  merges child prompt chunks across the first non-user boundary, renders both a
  generic spawn card and subtask tile, or fabricates a tile without a child-owned
  prompt.

- A bridge stop mid-turn reports no interruption after restart (by `kill -9` or
  by signal), a running turn the plugin still reports busy is reported
  interrupted, a turn OpenCode 2 finished meanwhile shows Interrupted, misses
  its answer or is told to an agent as cut off, one OpenCode 2 didn't finish
  counts as finished, a failed status read drops the rows, a turn started after the
  restart is converted, the anchor names a message the store no longer holds,
  the row the cut-off turn ended on shows next to its replayed copy, or opening
  or sending to the session leaves it unacknowledged or announces it more than
  once.
- After a stop by signal mid-reply, the text streamed before the stop is missing
  or shows twice.
- After a refused sign-in stops a harness, the refused message or its error row is
  missing once another message ran, or shows twice when the chat is opened first; or
  a turn that had just ended in another of its chats is announced as cut off.
- After a restart, a cut-off sub-agent of Claude Code or Codex is missing from the
  notice or has a wrong id, or the agent writes to another session in the folder.
- After a restart, Sesori or an active agent with open work, a cut-off turn or a
  cut-off sub-agent gets no restart notice; one session gets it twice in a run;
  a paused or retired agent, Sesori or an agent with none of these, or an
  ordinary session gets it; or a cut-off agent turn still shows Continue after
  the notice went out.

## Known Limitations

- A run the bridge never stored has only the backend's record. With an empty
  bridge store, an OMP prompt template run shows its expanded text without a
  name and a text-only OMP skill run has no row, since OMP records neither
  name.
- OMP omits a reply whose model call failed from its replay, so a later forced
  re-import drops those failed replies stored before the previous import.
- A running row records only the session's own busy status, so an orchestrator
  or agent that ended its turn while background commands kept working is not
  recorded as cut off, nor is one whose harness reports it idle while its
  sub-agents work without sessions of their own. The restart notice covers it
  through its open work items instead; such a session with an empty work list
  is not told.
- A turn that finished while the bridge was down, which only OpenCode 2 on its
  shared background server can do, counts as finished only when OpenCode says it
  succeeded. One that ended there with an error or a stop shows Interrupted.
  A harness process that dies mid-turn
  while the bridge stays up and never reports idle keeps its running row until
  the next bridge restart, which then reports it interrupted.
- A first-ever open or a stale re-read still needs the backend; if it is
  unavailable and cannot auto-start, that read fails. A store-only read avoids
  that at the cost of a possibly incomplete transcript. A store-only read also
  skips the open-tool-part sweep, because that sweep is a queued write; a tool
  tile left spinning by an abrupt bridge death stays that way until the next
  ordinary read.
- An independently owned backend can outlive a bridge restart holding state an
  inactive runtime slot cannot see, so bridge inactivity and backend
  unavailability are not fully distinguished. Agent, provider, and command
  discovery can also still start a stopped backend.
- The open-time activity check compares harness-written times with a watermark
  that live capture stamps on the bridge clock, so a harness write landing just
  after Sesori's last captured event (a title or summary update, a trailing
  record) can cost one extra re-read on the next open of a Sesori-run session.
  The re-read moves the watermark to that time, so it converges. Measured live
  on 2026-11-12 with Pi `1.5.2` and Codex `0.167.2`: no extra re-read after a
  Sesori-run turn. Measured on 2026-12-31 with Claude Code: none after six turns
  and four restarts, one after each bridge that was killed in a running turn.
  OpenCode is not measured for that case.
- A Codex revert made outside Sesori is picked up at the next catalog scan;
  until then the catalog reads the thread's previous rollout.
- A session already open on screen picks up an outside turn on the next app
  resume or reopen, not while it sits open.
- Client session-detail refresh triggers are still under diagnosis; only the
  diagnostic logging is in place and any refresh correction is unfinished.
- Antigravity's native personal-authenticated history beyond the bounded 2026-09-12 ACP sub-agent replay probe, cold
  bridge restart, retained-history import/tombstone behavior, and cross-target runtimes remain unverified. That probe found
  contradictory generic live/replay invocation status and no child history seam; it is not bridge-history coverage.
- The final DeepSeek phone gate did not cold-reload a root or child, open a
  read-only child transcript, restart the bridge/plugin, or test reconnect
  convergence. Existing package tests remain the evidence for replay identity
  and ordering; no client E2E history pass is claimed from scoped-stop QA.
- Grok permission denial persistence remains unverified because the unchanged
  1.0.5 runtime auto-resolved probe interactions without exposing a permission
  request. Replay therefore has no permission-outcome model; a denied generic
  spawn card may be absent. An early-cancelled child with no persisted prompt
  intentionally has no replayed tile.

## Sources

Bridge chat-history service, repository, reconcile service, history listeners,
SSE replay window, and routed request dispatch; database and audit compatibility
tests under `bridge/app/test/bridge/services/`; the prompt index in
`bridge/app/lib/src/repositories/mappers/prompt_index_mapper.dart` and
`bridge/app/lib/src/routing/get_session_prompt_index_handler.dart`, with
`chat_history_prompt_index_test.dart`, `prompt_index_mapper_test.dart`,
`get_session_prompt_index_handler_test.dart` and
`bridge/app/tool/benchmarks/prompt_index_benchmark.dart`; prompt search in
`bridge/app/lib/src/repositories/mappers/prompt_search_mapper.dart`,
`bridge/app/lib/src/routing/search_session_prompts_handler.dart` and the shared
`shared/sesori_shared/lib/src/transcript/prompt_search.dart`, with
`chat_history_prompt_index_test.dart`, `search_session_prompts_handler_test.dart`,
`shared/sesori_shared/test/transcript/prompt_search_test.dart` and
`bridge/app/tool/benchmarks/prompt_search_benchmark.dart`; the load-through in
`bridge/app/lib/src/routing/get_session_messages_through_handler.dart` and the
`HistoryWindow` read of `ChatHistoryRepository`, with
`chat_history_pagination_test.dart`, `get_session_messages_through_handler_test.dart`
and `bridge/app/tool/benchmarks/load_through_benchmark.dart`, and in the app
`SessionRepository.getMessagesThrough` and `SessionDetailCubit.loadMessagesThrough`
with `session_repository_test.dart` and `session_detail_paging_test.dart`; client session-detail load/cubit
code and focused metadata, blocking, reload-race and event-buffer tests; Pi
session process repository, storage API, and history mapper; shared ACP event mapper, turn serialization,
and session loader plus Antigravity, Copilot, Cursor, Grok, and Muse plugins and package tests; shared
pagination cursor; client detail load service and cubit. Claude's active-branch read in
`bridge/sesori_plugin_claude/lib/src/repositories/claude_transcript_catalog_repository.dart`, with
`claude_transcript_active_branch_test.dart` over transcripts recorded live on Claude Code 2.1.322 in
`bridge/sesori_plugin_claude/test/fixtures/transcripts/`.

Interrupted turns: `RunningTurnListener` and `InterruptedTurnListener` in `bridge/app/lib/src/listeners/`,
`InterruptedTurnService` and `RestartNoticeService` in `bridge/app/lib/src/services/` and
`SessionInterruptionRepository` in `bridge/app/lib/src/repositories/`,
with `running_turn_listener_test.dart`, `interrupted_turn_listener_test.dart`, `interrupted_turn_service_test.dart`,
`restart_notice_service_test.dart`,
`session_interruption_repository_test.dart`, the anchor group in
`chat_history_capture_test.dart` and `session_interruptions_migration_test.dart`.
OpenCode v2: `bridge/sesori_plugin_opencode/lib/src/v2/repositories/v2_message_mapper.dart`,
`bridge/sesori_plugin_opencode/lib/src/v2/sse/v2_event_mapper.dart`,
`bridge/sesori_plugin_opencode/lib/src/v2/services/opencode_v2_service.dart`, and
`v2_message_mapper_test.dart`, `v2_event_mapper_test.dart`, `v2_activity_service_test.dart`
and `opencode_v2_plugin_test.dart` under `bridge/sesori_plugin_opencode/test/v2/`.
