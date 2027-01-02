# Analytics

## Capability

The mobile client reports a closed set of privacy-safe product events answering activation, retention, and feature
adoption questions. Account-linked events carry a server-derived pseudonymous key and are governed by an account
preference; five bounded account-less authentication events are the only exception: a three-event attempt funnel and
Firebase's recommended `sign_up`/`login` outcomes. Separately, eligible Android/iOS release builds start Singular for
install/session attribution, standard authentication conversion events, and two parameter-free activation milestones
(`bridge_paired`, `sesori_first_reply`) with release-injected credentials. Desktop release builds report account-linked
product events directly to an authenticated auth-server route. Packaged macOS releases additionally use Firebase for
native usage/session metrics and the five approved account-less authentication events; Windows/Linux have no native
Firebase Analytics support. Desktop does not use Singular. The bridge reports one event, `harness_turn_usage`, straight
to the auth server. The warehouse is external.

## Required Behavior

- The contract is closed: only declared sealed variants and pinned enum parameters, never an arbitrary event name or
  parameter map. No account-linked event may carry code, prompts, transcripts, coding-provider, model, agent, tool, or
  command names, paths, repository, project, session, branch or worktree names, raw error text, OAuth identity, email,
  or raw or hashed project, session, bridge, or device identifiers. The account-less authentication catalog's pinned
  provider/method enum is the explicit provider-name exception, and the pinned `harness` on the two message outcomes and
  on `side_question_asked`, `session_message_edited` and `harness_turn_usage` is the explicit
  harness-name exception.
- Account-linked events require an enabled runtime capability (release build, supported platform, sink present),
  authentication, and a server preference resolved to enabled for that generation; anything else suppresses them.
  They carry the validated server-derived key, never a raw account ID, and never set Firebase's global SDK identity.
- Desktop's capability is enabled only in release builds with a compiled bundle identity, so debug, profile and source
  builds send nothing. Each event goes to `POST /product-analytics/events`, and the server rechecks the account's
  preference when it arrives. A transient failure retries at most twice, after 5 and 30 seconds, and stops on a sign-out or
  account change. There is no durable queue: an event still unsent after that, or when the app quits, is lost, which is
  accepted.
- The bridge sends `harness_turn_usage` once per finished turn (completed, failed or interrupted) of a harness that
  reports usage, to the same `POST /product-analytics/events` route. It carries the pinned `harness`, the bridge's OS
  and version, and four token counts as decimal strings: `input_tokens`, `cache_read_tokens`, `cache_write_tokens` and
  `output_tokens`. The parts never overlap, so their sum is the turn's total. A cache count is absent when the harness
  doesn't report it, which differs from 0. No model, agent, session, project or computer is named.
  Which harnesses count, and what each one can miss, is in
  [Token usage per turn](../HARNESS_CAPABILITIES.md#token-usage-per-turn).
- Only a stable release build sends that event, only from an install Sesori ships (the managed one, or the one inside
  the desktop app), only with a plain `x.y.z` version, and only when the account's preference, read from the auth server
  for each turn, is exactly enabled. Anything else, including being offline, signed out or a failed request, drops the count
  for good: nothing is queued or retried. The failure is one local log line and never affects the turn.
- Desktop Firebase initializes only on macOS, after primary-process admission, in a release build with a compiled bundle
  identity. It uses the `com.sesori.desktop` app registered in the same Firebase project as mobile, not the mobile app's
  stream. The macOS-only native channel loads explicit options from `DesktopFirebase-Info.plist` only when initialization
  is invoked; channel registration never configures Firebase. No FlutterFire desktop dependency or default-named
  `GoogleService-Info.plist` is bundled, so Windows ARM64 does not inherit Firebase's unsupported C++ SDK and no process
  initializes Firebase eagerly. Native collection and automatic screen reporting default off; advertising consent stays
  denied when usage collection is enabled. Unsupported platforms and debug/profile/source builds never initialize the
  SDK. Initialization and authentication-event failures are logged without blocking desktop startup, login, or server
  product reporting.
  Account-linked product events are not mirrored into Firebase, avoiding duplicate warehouse rows. The account
  preference still governs those product events, not native usage or the approved account-less authentication events.
- Desktop Crashlytics uses the same build gate, decided independently of the analytics service: macOS only, after primary-process admission, in a release build with a
  compiled bundle identity, through its own native channel. The failure reporter still writes every failure to the local
  log and, once Crashlytics initializes, also reports it with the mobile reporter's rules: fatal reports always, each
  non-fatal identifier once. Failure `information` reaches Crashlytics as type/shape only, like the local log, so
  event payloads such as transcript text never leave the device. Uncaught framework and asynchronous errors are fatal reports; Crashlytics records them as
  non-fatal exceptions because they do not end the process, while native crashes are true crashes. Windows, Linux,
  debug, profile and source builds keep the local log only. Release packaging uploads the product's dSYMs before the
  probe build replaces them; an upload failure fails packaging.
- Disable applies immediately here and records durable local intent before any network work; a failed sync shows
  pending, never saved, and survives logout and restart. Enable activates only after server success plus local
  persistence.
- When the request for the account's preference gets no answer, the app asks again when it comes back to the front or
  its connection returns, never on a timer, until it has an answer. Until then nothing is sent, and nothing seen between
  the failed request and the answer is sent later. An answer at once means one request only, and an answer for a
  signed-out or switched account is ignored.
- Account preferences are scoped typed SQL values. Production-mobile import
  preserves opaque preference JSON, including pending disable, before analytics
  runtime preparation or consent reads. Failed import resets local state before
  normal logged-out startup. The user-approved recovery policy uses normal account/
  server preferences after login; pending local-only opt-out may be lost in this
  destructive recovery, with no additional consent flag or activation path. See
  [client persistence](client-persistence.md) for the native upgrade proof boundary.
- Account-less authentication events carry only a pinned provider or method plus the attempt funnel's bounded failure
  kind, and no user key. Settings copy must not claim the switch stops vendor automatic events, these authentication
  events, or older installed binaries.
- Screens use the pinned route mapping with vendor automatic reporting disabled. Events fire at authoritative
  outcomes, not taps, capture occurrence time at their seam, and deferred candidates emit at most once, dropping on
  disable, logout, or account switch. Results state SDK acceptance, not delivery. On the phone, Sesori's home
  (`/sesori`) and its pages (Agents, an agent page, Calendar, New profile) report the `sessions` screen, since the
  warehouse accepts a closed screen set; a session page reports `session_detail`. The desktop reports no screens.
- Switching computers reports `computer_switched` with a pinned `source` (`menu`, `offline_screen`, `settings`,
  `alert`, `notification`, `computers_page`, `command_palette`) and `target_online`, never a computer name or identifier. It fires when
  the switch is made, before the new connection's outcome is known.
- Renaming or removing a computer reports `computer_managed` with a pinned `action` (`renamed`, `removed`) only after
  the auth server confirms the change, never a name, nickname or identifier. A failed change reports nothing.
- v1.16 apps send `session_pin_changed` with a pinned `pinned` (`true`, `false`), so the auth server keeps accepting
  it.
- The desktop sends `computer_switched`, `computer_managed`, `side_question_asked`,
  `harness_install_finished`, `transcript_prompts_opened`, `voice_transcription_completed`, `session_message_edited`
  `question_page_finished`, the 2.0 funnel steps and the inbox events to the auth server with the same pinned
  parameters as the phone. It never sends the desktop-link, CEO-call or Desktop-restart events, which only the phone
  sends.
- The auth server accepts only the closed event set in `sesori_auth_server`'s `src/types/product-analytics.ts` and
  rejects any other event name, param or value. `auth_server_analytics_contract_test.dart` in `module_desktop_core`
  checks every event the desktop sends, with every value of its params, against that file on the server's `master`
  (or a local copy named by `SESORI_AUTH_SERVER_ANALYTICS_SCHEMA`), and fails until the server accepts it. A new or
  changed event therefore needs its server PR merged, and deployed before the client release, first.
- A side question reports `side_question_asked` once per ask, when the bridge's result arrives, even if the side chat
  has closed meanwhile. It carries the session's pinned `harness` and an `outcome`: `answered` when the bridge stored
  an answer, `no_answer` when the model gave no usable one or repeated its running reply, `unavailable` for any other
  refusal (the harness can't, the session has no turn yet, the question is too long, or a reason the app doesn't know),
  and `failed` for a failed or timed-out request or a response kind the app doesn't know. It never carries the question,
  the answer, the session, the side chat, or a count. An ask the app never sends (an archived or unavailable session,
  blank text, or one asked while another waits) reports nothing. Reporting reads it from the raw export: no curated view
  consumes it, so adoption is read as asks per harness and the share of each outcome.
- Edit and resend reports `session_message_edited` once per Resend that reaches an outcome, even if the session screen
  closed meanwhile, with the session's pinned `harness` and an `outcome`: `succeeded` when the bridge accepted the
  edit, `refused_busy` when the session ran when it arrived, `branch_point_unavailable` when the harness cannot cut
  the conversation at that message, `refused` for stale options or another refusal, and `failed` for a failed or lost
  request. It never carries the prompt, the message, the session, or a count. A Resend the app never sends (a busy
  session caught locally, which offers Stop and resend instead, or a cancelled edit) reports nothing. Reporting reads
  it from the raw export: adoption is read as edits per harness and the share of each outcome.
- v1.16 apps send `session_forked` with the origin's pinned `harness` and a bounded `outcome`, so the auth server keeps
  accepting it.
- v1.16 apps send `session_sent_to_session` with the source's pinned `harness` and a bounded `outcome`, so the auth
  server keeps accepting it.
- An agent's question page reports `question_page_finished` once per outcome the bridge confirms: `outcome=answered`
  when it accepts a Submit, and `outcome=dismissed` when it confirms a dismiss. It carries `question_count` (`0`, `1`,
  `2_5` or `6_plus`) and `has_images` (`true` when any section, question or option carried an image). A Submit refused
  for unanswered required questions, one the bridge finds already settled or invalid, a failed request, and a page
  settled on another device report nothing. It never carries the page's title, text, images, answers, notes or ids.
  Reporting reads it from the raw export: adoption is read as finished pages and the share answered versus dismissed.
- The CEO call invitation reports `founder_call_shown` and `founder_call_declined` with `surface`
  `computer_connected_sheet`, and `founder_call_link_opened` with `computer_connected_sheet` or `settings`; see
  [founder call](founder-call.md).
- Restarting a remote Sesori Desktop into its ready update from the phone's Bridge settings reports
  `desktop_restart_requested` with a pinned `timing` (`now`, `when_idle`) once the bridge accepts the request. It never
  carries the version, the computer, or the running-session count; a refused, failed or cancelled request reports
  nothing.
- The 2.0 funnel reports four parameter-free steps, each at most once per installation (a persisted marker per step; an
  event that is not taken waits, and is tried again when product analytics becomes active): `sesori_first_message_sent`
  when the bridge accepts the user's first message in Sesori's chat, `sesori_first_reply_received` when Sesori's chat
  holds a finished agent reply with text answering a prompt this installation sent there (it keeps the prompt ids of its
  latest 50 sends per profile, loaded before any transcript is judged). The reply must come before the turn ends at the
  next user message, an error or any assistant message not from the agent (Sesori's notices, system or unknown
  senders); empty user messages are no prompt, and tool-only steps,
  opening briefs, check-ins, history opened on a new phone or a reinstall, and replies to another device's prompts do
  not count. `sesori_first_agent_created` when the computer's Sesori state shows a profile with an agent, and
  `sesori_first_agent_work_completed` when it shows an agent that completed a work item. The last two are seen only when
  the Sesori state loads, mainly on connect, so they can be stamped late. Sesori's first reply is activation:
  `analytics_activation_ready` carries `activation_schema_version` `2`, and reporting reads activation from
  `sesori_first_reply_received`. `session_message_sent` and `session_created_with_message` stay plain product events.
- Sesori's inbox reports four events, each only once the bridge confirms the action. `inbox_question_page_opened` with
  `question_count` (`0`, `1`, `2_5`, `6_plus`) when opening a waiting page the first time succeeds; reopening it, or a
  failed open, reports nothing. An open before the analytics preference resolves is deferred and sent once it
  resolves; only the first such open is kept. `inbox_question_page_finished` with `outcome` (`answered`, `dismissed`), `surface`
  (`page` for the full page; builds before the unified Inbox also sent `one_tap` from a Questions card) and `question_count` when the bridge
  accepts the answers or the rejection. `inbox_todo_finished` with `outcome` (`done`, `dismissed`) when the bridge
  accepts Done or Reject. `inbox_todo_refine_requested`, with no parameters, when it accepts a request to refine an open
  To-do. A changed, already settled, refused or failed send reports nothing, and none carries a question, answer, note,
  To-do text, agent or profile name, or any id. Opening a To-do has no bridge seam and reports nothing. Reporting reads
  them from the raw export: engagement is read as opened versus finished pages, and To-dos done
  versus dismissed or sent back.
- v1.16 apps send `session_created_with_message` and `session_creation_failed` from their New session screen, with a
  pinned `workspace_kind` (`no_project`, `dedicated_worktree` or `project`), so the auth server keeps accepting them.
- `session_message_sent` (and a v1.16 app's `session_created_with_message`) report a pinned `harness` for the
  session's backend plugin: `opencode`, `codex`, `github_copilot`, `cursor`, `claude_code`, `hermes_agent`, `pi`,
  `oh_my_pi`, `deepseek`, `grok_build`, `antigravity`, `muse_code` (accepted by the auth server since
  sesori_auth_server#135), or `other` for a plugin ID no built-in harness claims. The raw
  plugin ID never reaches the wire, and no model, provider, agent, tool or command name rides with it. Reporting infers
  each account's first-session harness from its earliest such outcome. The desktop sends `harness` to the auth server,
  like the mobile app.
- An accepted prompt that carries at least one file the bridge saves also reports `prompt_files_sent`, right after its
  `session_message_sent`, from a session page's send, Sesori's chat included. It carries only a pinned `file_count`
  (`1`, `2_4`, `5_plus`) and `source` (`picker`, `drop`, `paste`, or `mixed` when the files came more than one way),
  never a file name, type, size, path or exact count. Inline images don't count, so an image-only prompt reports
  nothing; nor does a failed send or one still in the screen's local queue. Once the bridge accepts it, it reports
  even if the prompt waits on the bridge. The desktop sends it to the auth server like the other product events.
- A successful Android production submission publishes its exact build number to Firebase Remote Config as the
  analytics release cutoff before stable tagging can proceed. The publisher is callable only from the production
  submission workflow, verifies the immutable build tag, preserves unrelated Remote Config parameters, validates with
  the current ETag, rejects regressions, and treats an equal value as an idempotent no-op. Publication failure blocks
  stable tagging rather than silently leaving the cutoff stale.
- Firebase Analytics collection defaults off at native startup and is enabled only after consent in an eligible release
  process. Debug/profile runs emit neither automatic nor Sesori-defined analytics events. An unauthenticated Android
  release build newer than the production-submission cutoff keeps the SDK's own collection suspended as a possible
  Play pre-launch crawl; a build at or below the cutoff, or any device with a locally valid session, reports. A missing,
  invalid, throttled, or failed cutoff fetch fails open so control-plane failure cannot suppress real users. The remote
  decision is not awaited by first-frame startup: native collection stays off while it resolves, and SDK collection is
  enabled or left suspended afterward. The Sesori runtime stays operational during suspension: pre-authentication
  events are accepted but discarded by the suspended SDK, and a server-confirmed interactive authentication lifts a
  pending or resolved suspension before the one-time login outcome events are logged. Logged-in testing builds
  therefore report intentionally. Crawls of a production-submitted build and
  crawls admitted by fail-open behavior can still register; the L5 pre-launch check measures that residue.
- Singular starts only on Android/iOS, in the same eligible release-build population, with required credentials
  injected outside Git. SDK configuration is prepared without starting Singular, then an unauthenticated Android build
  newer than the production-submission cutoff defers startup until successful interactive authentication reports its
  first conversion event; a crawler that never authenticates remains off. Authentication may start Singular while the
  remote decision is still pending. Startup and event reporting are best-effort and must not block the app. The
  configuration limits advertising identifiers, removes Android advertising-ID permissions, permits attribution-data
  sharing with advertising partners, and sets no custom user ID, event properties, deep-link handler, or uninstall
  token. The Basic Usage Analytics preference does not control this separate attribution scope.
- A successful interactive authentication always reports Firebase's `login_attempt_completed`. A server-confirmed
  `created` status additionally reports the recommended `sign_up` event; `existing` reports the recommended `login`
  event; and forward-unknown status reports neither recommended event. `sign_up` and `login` are mutually exclusive,
  carry only the pinned `method`, remain account-less, and are not sent for restore, refresh, failure, cancellation, or
  a stale/displaced attempt. GA4 uses `sign_up` as an acquisition key event and leaves recurring `login` unmarked;
  neither event replaces the auth-server account record as the canonical registration metric.
- The same successful authentication reports Singular's parameter-free standard `sng_login` event. It first reports
  parameter-free `sng_complete_registration` only when the auth server's operation-scoped account status is `created`;
  `existing` and forward-unknown statuses report Singular login only. The client never infers creation from local state.
- Authentication and product-outcome services select their closed attribution events and depend downward on the raw
  attribution repository rather than on a peer service. A successful encrypted `ConnectionConnected` transition reports
  parameter-free `bridge_paired`; seeing Sesori's first reply reports parameter-free `sesori_first_reply` outside the
  product preference gate, offered at a sighting once the sink is ready, until it takes it. 1.x installs that already
  claimed `first_session_run` still report `sesori_first_reply` once. The connection listener starts only after the
  asynchronous crawl-gate result is applied; replayed status recovers an already-established connection. When the sink
  is not ready at a qualifying outcome, the repository declines without claiming and the next reconnect or message
  reports it. The module-core attribution repository claims each one-shot event in app-support storage only after the
  SDK takes it, holding it in memory meanwhile so concurrent offers send it once; a failed or timed-out delivery leaves
  it unclaimed for the next offer. This storage survives process restart and upgrade, is removed with the app, and may
  be carried over by a platform backup restore, which only undercounts that reinstall. Once its claim is persisted, each event is
  sent at most once across repeated transitions, sessions, and accounts within that installation. Startup unavailability and an unreadable
  claim fail closed without SDK delivery; a claim write that fails after delivery keeps the event claimed for that run
  only, so it can be sent again after a restart. Pairing, opening/creating an empty session, offline queueing, permissions/questions, and failed outcomes do not
  accidentally broaden full activation.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Not included because analytics must never gate the product heartbeat. |
| L2 Desktop Firebase | Automated, no plugin: macOS-only initialization, release/source capability gating, native collection and screens default off, advertising consent denied before collection, exact approved authentication channel payloads without identity, native errors preserved, startup/event failure isolation, product events staying on their server path, DI resolution without initializing Firebase, and no transitive Firebase native plugin on Windows. |
| L2 Routine | Automated, mobile client, no plugin: wire names and pinned parameters, exhaustive route-to-screen, provider and plugin-to-harness mappings, a check that no variant can carry a free-form string, preference storage state transitions, imported pending-disable ordering through real SQL/DI with fake native ports, native default-off configuration, typed Remote Config and installed-build source/API/repository mapping, monotonic ETag-safe cutoff publication wired only after Android production submission, typed account-status parsing, Firebase recommended authentication-event mapping, and Singular eligibility/deferred-start configuration, partner-sharing posture, standard/custom event mapping, app-container claim persistence, and restart deduplication with fake adapters. Desktop, with fakes: event-to-wire mapping, bundle OS to platform, source builds sending nothing, and the debug side of the capability. |
| L3 Release | Automated with fake sinks: suppression while unknown, disabled, unauthenticated, or non-release; first-frame and notification startup proceeding while the crawl gate is unresolved; the crawl gate suspending only an unauthenticated eligible release build newer than the production-submission cutoff; authenticated, at-cutoff, older, unavailable-cutoff, and unavailable-build paths allowing analytics; interactive authentication lifting a pending or resolved gate for both SDKs; activation only after readiness and enabled preference; bounded deferral emitted once with preserved occurrence time; generation change dropping stale work; outcome seams firing on success only; mutually exclusive Firebase signup/existing-account login classification; Singular registration-before-login only for server-confirmed account creation; bridge pairing only from a connected E2E outcome; and first-session attribution from the canonical successful message outcomes even while product analytics is preference-disabled. Desktop, against a fake route: a transient failure retries at most twice and stops on a sign-out or account change, a permanent failure is dropped, and neither blocks the caller. |
| L3 Token usage | Claude Code, Codex, Grok and OpenCode v2, each on one isolated bridge with a local stand-in for the auth server: one finished turn that uses a tool sends exactly one `harness_turn_usage`, and its counts equal the harness's own report. On Grok also a background sub-agent, whose tokens arrive once with the next turn that ends after it, and the first turn after a bridge restart, which counts only itself. An unmodified source or internal build sends nothing. |
| L4 Extended | Client end to end on the release-target client platform against the real auth-server preference endpoint: disable and re-enable, pending state after a sync failure, persistence across restart, logout with a pending disable, account switch isolation, and no product event while disabled. Desktop release build: the same switch stops events on that installation, and the server drops an event sent while the preference is off. |
| L5 Desktop Firebase | Packaged macOS release against the real Firebase project: `com.sesori.desktop` usage/session and version visible upstream, approved authentication outcomes observed, no automatic screens, and no second copy of account product events. Debug/profile, source builds, and secondary process launches produce no Firebase events. Windows/Linux keep server product reporting without invoking Firebase Analytics. Desktop crash-free metrics are not claimed. |
| L5 Full | Release build against the real analytics properties and Firebase Remote Config: expected pinned events and parameters observed upstream, `sign_up` configured as a GA4 key event while `login` remains a normal event, automatic screen reporting confirmed off at runtime, an ahead-of-production Play pre-launch report producing no Firebase or Singular rows while the cutoff fetch succeeds, the production submission workflow publishing its exact build cutoff, Singular install/session attribution plus standard login/registration and one-shot `bridge_paired`/`sesori_first_reply` events observed without an advertising ID, custom user identity, or event attributes, repeat pairing/sessions producing no additional custom events, and warehouse checks that exported rows carry no prohibited field and internal accounts are excluded. Desktop release build: an event reaches Mongo with its platform, then `desktop_product_events` the next day, then `events_flattened` and `daily_messages`, and leaves all of them through the deletion path. |

## Exploration Guidance

Vary the preference and auth lifecycle rather than one path: cold start disabled, disable while offline, disable then
kill the app before sync, log out with a pending change, switch accounts in one process, toggle during an in-flight
event. Vary outcomes too: cancel a send, reject a permission, abort a turn. Prefer a disposable
account against a real property.

## Failure Signals

- `harness_turn_usage` fires twice for one turn, counts tokens from before the bridge saw the turn start, counts cached
  input twice, or leaves a source, internal or unofficial install, or an account whose preference isn't enabled. A turn
  that ended while the preference was off adds its tokens to a later event.
- After a failed preference request, account-linked events stay off until the next start although the app came back or
  reconnected, the app asks on a timer, or something seen before the answer is sent.
- `desktop_restart_requested` is reported before the bridge accepts the restart, for a cancel, or from the desktop app.
- Any event carries a prohibited field, a free-form string, or an entity identifier including a hashed one; or a login
  event carries a user key.
- An Android production submission reaches stable tagging without publishing its exact Remote Config cutoff; a beta,
  internal-only, iOS-only, or bridge-only release can publish it; publication regresses the build number, overwrites an
  unrelated parameter, skips ETag validation, or exposes a standalone manual trigger.
- Firebase reports `sign_up` and `login` for the same completed attempt, reports either for a forward-unknown account
  status, omits the status-appropriate event, adds parameters beyond pinned `method` and shared schema, marks recurring
  `login` as a GA4 key event, or treats installation-level `sign_up` as the canonical account-registration count.
- An account-linked event is emitted while unknown, disabled, unauthenticated, or in a debug or profile build.
- Any automatic or Sesori-defined event reaches Firebase from a debug/profile process, or from an unauthenticated
  eligible Android release build newer than a successfully fetched production-submission cutoff.
- Disable is delayed, reported saved while sync failed, or lost across restart, logout or successful native-storage upgrade;
  consent reads precede import completion; enable activates before server success plus local persistence.
- An event fires on a tap or failed operation, is duplicated after deferral, has a rewritten occurrence time, or
  carries a route path instead of a pinned screen, or Sesori's home or its pages report a screen other than
  `sessions`.
- `side_question_asked` fires more than once for one ask, fires for an ask the app never sent, or carries anything
  beyond `harness` and `outcome`.
- `session_message_edited` fires for an edit the app never sent, or carries anything beyond `harness` and `outcome`.
- `question_page_finished` fires for a Submit or dismiss the bridge didn't confirm, fires twice for one page on one
  surface, or carries anything beyond `outcome`, `question_count` and `has_images`.
- An inbox event fires for a send the bridge didn't accept, `inbox_question_page_opened` fires on a reopen, or any of
  them carries anything beyond its pinned parameters.
- The desktop sends an event the auth server rejects with 400: a client event landed before its server schema change.
- `prompt_files_sent` fires for a failed, locally queued or image-only prompt, fires twice for one accepted prompt, or
  carries anything beyond its two pinned parameters.
- A delayed Remote Config response holds the native splash or first product frame; automatic screen reporting is
  observed; an analytics failure blocks a product outcome; or copy overclaims.
- Singular starts in debug/profile/unsupported builds or before successful interactive authentication while an
  unauthenticated Android build is newer than a successfully fetched production-submission cutoff; requests an
  advertising-ID permission, sets a custom user identity, attaches event properties, disables the owner-approved
  partner-sharing posture, omits login after successful interactive authentication, reports registration without a
  server-confirmed `created` status, reports either authentication event for a non-interactive or unsuccessful flow,
  reports either activation event more than once per installation, or reports activation from any non-qualifying seam.

## Known Limitations

- The Firebase overview can show macOS usage and app versions, but mobile-only release-monitoring cards need not include
  macOS identically. Desktop crash-free metrics cover macOS only. Windows/Linux product
  metrics remain available through server reporting, not Firebase. Do not combine Firebase app-instance counts with
  account counts or count the same macOS authentication outcomes twice across reports.
- The vendor SDK, property, warehouse, and dashboards are external; their correctness is never passed from client
  evidence. SDK acceptance is not delivery: a missing upstream row may be sampling, latency, retention, or exclusion.
- Firebase's Active users report counts active app instances, not authenticated Sesori accounts. Logged-in testing
  builds report intentionally, and cutoff-fetch failures fail open, so internal/test traffic can still appear there.
  Account-less `sign_up`/`login` outcomes can also include that traffic; use the auth export for registration counts and
  curated account-keyed reporting for product user counts.
- The preference governs account-linked events here and server reporting only, and a remote change applies on the next
  authenticated generation, process start, or explicit settings action. It does not stop Singular install/session,
  authentication, bridge-pairing, or first-session attribution. Warehouse rollout remains an active plan.
- Singular's bundled iOS privacy manifest declares linked device-ID tracking and advertising/analytics purposes, so
  store-metadata review is a release gate. Vendor-side retention, deletion, and campaign setup are external and cannot
  be proven from this repository.

## Sources

Desktop native Firebase initialization/configuration lives in `client/desktop/macos/Runner/`, with its Dart SDK boundary
and release/platform admission adapter in `client/desktop/lib/core/platform/desktop_firebase_*.dart` and regression
coverage in `client/desktop/test/core/platform/desktop_firebase_analytics_test.dart`.

`client/module_core/test/foundation/`, `client/module_core/test/services/`,
`client/module_core/test/cubits/product_analytics_preference/`, `client/app/test/core/platform/`, and
`.github/scripts/test_publish_firebase_analytics_release_cutoff.py`; production contracts under
`client/module_core/lib/src/foundation/models/product_analytics/`; cutoff publication lives in
`.github/workflows/submit-release.yml`, `.github/workflows/publish-firebase-analytics-release-cutoff.yml`, and
`.github/scripts/publish_firebase_analytics_release_cutoff.py`; crawl policy lives in
`client/module_core/lib/src/services/analytics_crawl_gate_service.dart`; attribution trigger ownership lives in
`client/module_core/lib/src/services/attribution_service.dart`, and authentication analytics orchestration lives in
`client/module_core/lib/src/services/installation_analytics_service.dart`; Firebase cutoff access and delivery live
under `client/app/lib/core/platform/`; mobile admission coverage lives in
`client/app/test/core/di/persistence_admission_test.dart`; Singular startup and delivery live under
`client/app/lib/core/platform/singular/` and `client/app/lib/core/platform/singular_attribution_startup.dart`.
