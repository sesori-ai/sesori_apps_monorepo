# Quota Auto Continuation

## Capability

Plugins report a terminal quota interruption with the visible error's identity,
original observation time, and either an absolute UTC reset or an explicit
unknown reset. The headless bridge persists session opt-in, exposes
`PATCH /session/auto-continuation`, and sends one ordinary `Continue.` after
a known reset plus two minutes. Phone and desktop chat share an inline opt-in
hint, a notice shown only while a continuation is due or needs explaining, a
quiet model-row chip while it is merely enabled, and a top-right menu toggle.
Live-provider
recovery and macOS desktop QA were never verified; the
[retired plan's verification record](../../.plan/completed/quota-auto-continuation/VERIFICATION.md)
lists the rows that stayed unexecuted.

## Required Behavior

- Existing visible error messages and their live/history IDs remain unchanged.
- Claude Code reports only a tagged root session- or weekly-limit error followed by a
  failed, non-aborted result. Forwarded child errors and progress do not arm or
  replace root observations. Process-wide rate-limit frames alone do not report.
  Trailing stream frames preserve a complete error; a new root message clears it.
- The process's last `rate_limit_event`, when its status is `rejected` and its reset has not passed by the message's
  time nor by the bridge's clock, gives a tagged root error its reset and its kind of limit, also when the error's
  text names no limit. Opus's and Sonnet's weekly limits are that model's; every other known kind is the whole
  login's. An event of an unknown or missing kind is logged and not used: with no limit in the text the turn is an
  ordinary failure. A missing, damaged or implausible reset (more than 32 days ahead, or in milliseconds) is no reset;
  the limit is still told. When the error names another scope than the event, the error counts and a line is logged.
  Without a usable event the error's text is all there is. An event of an exited process is never used, so none
  outlives an account change, nor is a one-model event after the session's model changed.
- Claude's recognized clock-time/IANA-zone format is accepted only when it
  denotes one future instant. A date-less time (`6pm`) must fall on the original
  local date; a dated time (`Nov 19 at 6pm`, `Jan 2, 2027 at 6pm`) uses that date,
  inferring the next year when an undated day already passed (Dec→Jan). Stale
  times, unresolved day boundaries, invalid dates, malformed times, unknown zones
  and DST gaps/ambiguity remain unknown. Session and weekly limits share the rule;
  unrecognized reset text reports an unknown reset rather than leaving the
  preference idle. More text after the reset (`· out of usage credits`) does not hide it.
- Pi reports only recognized `openai-codex` assistant errors after native
  `agent_settled`. Intermediate `agent_end`, retry status and a subsequently
  successful response never report a terminal quota interruption.
- Pi's approximate retry minutes are anchored to the original error timestamp.
  Missing timestamps, absent resets, zero or malformed durations remain unknown.
- Codex reports a failed turn whose `codexErrorInfo` is `usageLimitExceeded`. The reset is that of the used-up window
  (the later one of two) in the `account/rateLimits/updated` right before it, only when its `rateLimitReachedType` is
  `rate_limit_reached`, the window has a duration Codex names, and the reset is still ahead and at most 32 days away;
  used-up credits, spend caps, unknown types or durations and damaged values have none. An update counts only for the
  next turn that ends, however it ends, so a refusal without its own update has an unknown reset. An added
  account's updates count only for turns of that account's running server, never for the computer's own login. Codex
  never schedules a continuation, and its chats show no continuation card. Rate and spend limits do not report.
- Stop/cancellation and process exit discard unsettled candidates. Each settled
  candidate is emitted at most once. History reads do not emit quota events.
- Core session-ID translation preserves the error identity. Internal quota
  events are never serialized as client SSE messages.
- Harnesses other than Claude Code and Pi advertise unavailable reporting, Codex too: its reset time is only told.
  Generic 429s, billing, authentication and connection-reset text cannot infer a quota reset.
- Claude/Pi named-session readiness distinguishes idle from native retries,
  queued work and pending input. A recognized nonresident persisted session is
  idle without spawning a process; an unknown session is not evidence of idle.
  Other harnesses return unavailable readiness.
- Continuation storage keeps the session preference independent of its latest
  observation/outcome. Reset and pause deadlines survive a database reopen;
  a cancelled or consumed error cannot rearm on replay. A later error retains
  the session's preference. Session deletion cascades the record.
- Stale runtime generations cannot persist observations or cancel current ones.
  Due-record selection uses the caller's reset and pause cutoffs consistently
  for batch and named-session reads; repositories do not choose a retry policy.
- An omitted `Session.autoContinuation` remains unavailable to clients. Unknown
  future status/enum values decode conservatively. New bridge session responses
  and updates carry the durable preference and outcome. Enabling an unavailable
  harness returns 501; disabling remains possible. Repeating the same setting
  succeeds without another mutation.
- A `Continue.` the harness refuses because it no longer offers the session's
  remembered agent, variant or fast mode is resent once with them corrected
  against the rediscovered catalog, by the rules the app applies to a stale
  selection. A model the harness no longer offers is never replaced; that
  continuation fails, as does one whose catalog can't be read or whose
  correction changes nothing.
- History-derived model/agent/variant defaults preserve the stored fast-mode
  preference; missing history selection falls back to stored defaults, and a
  history model no cached catalog offers gives way to the stored one.
- Pi's history can record the native thinking level `off` for a model without
  a thinking selector. Restoring that default must still allow an ordinary
  prompt when native model discovery identifies it as non-reasoning, even when
  command discovery fails. Reasoning models still require an advertised level;
  an empty variant list after failed thinking discovery cannot establish `off`.
- The continuation resends the latest agent-authored message's agent without
  catalog filtering, so every plugin must record a selectable agent on its
  assistant and error messages. Claude records `Agent`; a quota error replayed
  from Claude history must be accepted as the continuation's selection.
- A single bridge timer checks due records every 30 seconds and on startup.
  Reset plus buffer, rather than time since observation, determines eligibility.
  A failed tick remains observable and rearms; disposal drains an in-flight tick.
- Readiness is checked before history and again before consuming the attempt.
  Busy, retrying, queued, pending-input, unknown and unavailable sessions pause
  for five minutes before rechecking; history failure also pauses. The latest
  history entry must still be the observed error.
- The attempt is persisted as consumed before ordinary prompt submission, with
  the existing selection preserved. Rejection does not retry. Failure to record
  acceptance leaves an unconfirmed attempt and cannot cause a duplicate send.
- Disable suppresses sending while preserving the observation. Manual send,
  Stop and archive durably cancel it before their primary operation; failure to
  save that cancellation blocks the action. A failed notification is logged and
  does not fail a successfully saved cancellation or its primary action.
- Quota observations and newer native user activity/default changes are awaited
  in the existing source-event order before a subsequent terminal handoff.
  Native prompt-default events remain internal; only committed defaults publish.
- Both chat controls use the same acknowledged setting request. While saving,
  controls are disabled and the last confirmed preference stays visible. A
  failure explains that the change could not be confirmed; it never invents a
  local schedule. Session updates from another client refresh the same view.
  An acknowledgement received during reload survives failed metadata/history
  reads and the unavailable-history shell; saving controls become usable again.
- A known reset offers opt-in; the scheduled notice shows the bridge's buffered
  date/time in the viewer's local zone and says the bridge must remain running.
- The card above the composer shows only for a known or unknown reset (offer
  or schedule), and, while enabled, for paused, unconfirmed, failed and unknown
  statuses. An enabled idle or already-submitted continuation shows no card:
  a quiet "Auto-continue" chip joins the composer's model row beside YOLO, with
  its label on pointer and only the clock on touch (where YOLO shows only its
  glyph, and pickers too narrow for a label show only theirs, so a 320-point
  row never overflows), and its anchored menu offers Disable (with the send time
  after a submission). In an interactive chat with a composer, exactly one of
  the card and the chip is visible for an enabled preference. Without a
  composer (blocked harness), an enabled idle or submitted preference shows
  neither, and the top-right menu remains the way to disable it.
- Unknown reset, paused, submitted, unconfirmed and failed attempts have distinct
  explanations. Unavailable harnesses cannot enable, but can disable an existing
  preference. An already-submitted prompt cannot be retracted by disabling.
- An older bridge without the view exposes a menu entry with an update explanation
  that opens the shared bridge update steps. Read-only and archived chats do not expose mutation controls.
- Sesori's orchestrator and agent sessions follow the computer's one switch,
  Continue after usage limits reset in Settings › Check-ins (`autoContinueAfterQuota`,
  on by default; a stored or sent check-in block without it reads as on). The
  session's own preference is ignored for them, and the view says so with
  `followsComputerSetting`. Every other session keeps its own preference.
  A retired agent's session keeps its own preference, which retiring turned off.
- For a session that follows the computer's switch, the card, chip and session
  menu (phone, desktop, and an agent's session opened outside Sesori's chat) offer
  no session Enable/Disable. While the switch is off, the card shows the real reset
  time, not the continuation time, and points to the setting.
- The switch is read again right before the attempt is consumed. Changing it
  republishes Sesori's sessions whose card shows only while they continue (known
  or unknown reset, paused, a rejected send or an unconfirmed one), each read
  again on its session lane, so a cancelled or sent continuation never shows
  again. A retirement that rolls back leaves the agent following the switch.
- A continuation for Sesori's sessions counts toward the daily check-in cap
  (`dailyCheckInCap`) shared with check-ins and work-loop wakes,
  right before the send. Quiet hours never hold it (one constant,
  `CheckInService.quotaContinuationWaitsOutQuietHours`). Plain sessions are never
  limited by the cap and never count.
- A used-up cap holds the continuation: the real reset stays, and the next local
  midnight shows as its continuation time ("Continues at"), with no new pause
  reason. Every pass checks it again, so raising the cap or the new day lets it go.
- What already waits for Sesori or an agent goes on with the turn alone, by the rule for a refused sign-in in
  [session-history-and-recovery.md](session-history-and-recovery.md#a-refused-turn-goes-on), also when the reset
  passed while the bridge was off. "Continue." is then paused as queued work and checked again five minutes later:
  the answer that went out cancels it, one that stopped waiting without reaching the chat lets it go. When the
  bridge can't read what waits, nothing goes out and the next pass checks again. Plain sessions, and a retired
  agent's, get their "Continue." whatever waits. Failure signal: "Continue." beside the user's answer in one chat.
- When recording the attempt fails before anything is sent, its slot goes back,
  but only on the day it was taken; a slot from before midnight never frees one of
  the new day.

## Coverage Worth Running

- **L1:** Claude/Pi quota mapper tests; their existing session-service suites;
  core session-event and SSE mapper suites. Include terminal failure, retry
  recovery/exhaustion/cancellation, forwarded subagents, original timestamps,
  stable IDs, missing resets and timezone ambiguity. Cover Claude's weekly-limit
  wording and a Los Angeles local date that differs from UTC. The Claude plugin test
  sends a continuation with the selection replayed on a history quota error.
- **L1:** Shared continuation wire tests; bridge continuation repository and
  v17→v18 migration tests; session repository defaults tests. Cover actual file
  close/reopen, deduplication, preference retention, generation rejection, named
  versus batch cutoffs, and foreign-key deletion.
- **L1:** Pi prompt-selection tests restore `off` for a non-reasoning model
  through command-discovery failure while preserving variant validation for
  reasoning models and failed thinking discovery. Catalog refresh/reuse retains
  model capabilities with the corresponding options snapshot.
- **L2:** Pi managed-target and minimum-PATH RPC probes with a synthetic provider:
  terminal quota text with known/unknown resets, transient recovery and retry exhaustion must each end in
  exactly one final settlement. See the dated
  [evidence record](../../.plan/completed/quota-auto-continuation/EVIDENCE.md).
- **L1/L2:** Scheduler, timer, mutation and route suites plus the composed bridge
  event/handoff test. Cover opt-in persistence, reset buffer, recheck backoff,
  disable/re-enable, future interruptions, normal prompt selection, durable
  cancellation failures, and consumed/unconfirmed attempts without resend.
- **L1:** Bridge continuation service and listener tests for the computer's
  switch: default on, plain sessions unaffected, retired agents, the recheck
  before sending, republishing only sessions whose card follows the switch, and triggers that never overlap.
  For the cap: counting, the midnight hold with the real reset, quiet hours,
  plain sessions, a raised cap, and a refund that crosses midnight.
- **L1:** Client service/cubit and shared notice tests: acknowledgement, failed
  mutations, legacy route errors, incoming session updates, unavailable disable,
  all outcome explanations, local dates, and enlarged text at narrow widths.
  The notice visibility table per status and preference, the chip menu's
  Disable and subtitles, and the phone body test's chip-to-card handoff.
  Phone and desktop screen tests exercise their actual top-right menu wiring.
- **L3 — live plugin:** For each advertised harness/provider case, use a naturally
  observed terminal quota and usable reset to verify opt-in → post-reset ordinary
  `Continue.` acceptance. Never deliberately exhaust an account. Synthetic
  protocol fixtures do not prove that the real provider recovers after reset;
  no suitable observation/account means this portion is blocked.
- **L3 — client end to end:** iOS simulator and macOS desktop each show opt-in,
  the acknowledged enabled/scheduled state, local date/time, menu, chip and inline
  disable, unavailable/unknown-reset explanations, and the ordinary user-message
  echo. One Android smoke checks the shared notice layout and menu wiring.
- **L4 — headless/relay recovery:** Run the real route, durable repository/DAO and
  normal prompt pipeline with controlled time. Two connected clients observe the
  same preference; disabling on one prevents the pending send. Closing all
  clients does not stop the headless scheduler. Restart/reconnect restore one
  eligible attempt; host wake catches an overdue attempt without a duplicate.
  Race due work with manual send, Stop, archive and disable. Pause on native
  retry/queued work, pending input or unavailable readiness, then recover.
- **L4 — compatibility:** A new client with an older released bridge shows an
  unavailable control without an enabled illusion; an older released client
  ignores the new view while ordinary send/Stop and error decoding still work.
  Use public-release wire fixtures, not an internal build as a compatibility
  baseline. Preserve unknown future status/enum decoding.

These levels are cumulative. Missing live-provider, relay or platform evidence
stays partial/blocked; a widget render or synthetic protocol result cannot be
reported as a client end-to-end or live-provider pass.

## Material Failure Signals

- A warning, retry, successful recovery or child error creates a root quota event.
- The observation references a different error ID than live/history projection.
- Redelivery moves a relative reset forward, or an ambiguous time becomes known.
- A cancelled turn leaves a candidate that a later result can publish.
- An internal reporting event leaks into client transport or sends without opt-in.
- A restart loses an opt-in or pause deadline, or replays a consumed observation.
- Non-idle/unknown readiness is treated as permission to send.
- A prompt is sent before the reset buffer, twice for one observation, or after
  disable/manual cancellation; failed acceptance recording causes a retry.
- History replay silently clears a session's fast-mode preference.
- A continuation is rejected as a stale selection because history recorded an
  agent the plugin does not accept.
- A failed setting request makes the UI appear enabled, a second client keeps
  stale state after a session update, or an unsupported bridge appears schedulable.
- A date is displayed in the wrong local day, pending input is shown as a ready
  schedule, or an unconfirmed/failed attempt is presented as a successful send.
- The card floats while nothing is due, a due/paused/failed state hides it, or
  an enabled preference in an interactive chat with a composer shows neither
  the card nor the chip.
- Turning the computer's switch off while a send is being prepared still sends,
  an open card keeps the old switch state after it changes, or a late switch
  change brings back a cancelled card. A retired agent continues by itself.
- A held continuation shows its old time or a moved reset, waits past a raised
  cap, or a failed write refunds a slot to a later day than the one it took.
- The checked menu state cannot be disabled after support becomes unavailable,
  or archived/route-read-only chat surfaces expose mutation controls. An
  unavailable-harness chat must still allow disabling an existing preference.

## Harness Scope

See [Harness capabilities](../HARNESS_CAPABILITIES.md#quota-reset-auto-continuation)
for the current provider/format/version scope and unverified adapters.
## Related Coverage and Sources

- [Session turns](session-turns.md): ordinary prompt, Stop and pending input.
- [History and recovery](session-history-and-recovery.md): replay and reconnect.
- [Archiving and deletion](session-archiving-and-deletion.md): durable cancellation.
- [Plugin lifecycle](plugin-setup-and-lifecycle.md): readiness and generation fences.
- Bridge: `SessionContinuationService`, `SessionContinuationListener`,
  `SessionContinuationRepository`, `SessionViewService`, the setting route and
  composed event/handoff tests under `bridge/app`.
- Client: `SessionAutoContinuationService`, `SessionDetailCubit`, shared
  `SessionAutoContinuationNotice`, `SessionAutoContinuationChip` and menu,
  with focused service/cubit/widget
  tests under `client/module_core` and `client/module_app_ui`.
