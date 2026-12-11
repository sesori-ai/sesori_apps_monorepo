# Bridge Connectivity

## Capability

The live link between a client and a bridge: registration, the authenticated relay
socket and its reconnect policy, encrypted key exchange, several live bridges per
account and per-bridge ownership, and the connection states the app presents.

## Required Behavior

- MCP inventory, actions and authentication bind to the current bridge identity
  and connection epoch. Reconnect reads current state without launching a browser
  or retrying a mutation. Switching bridges with equal native server keys cannot
  transfer a target, callback, form draft or browser owner. Two clients share
  native settlement through the authoritative owners; global invalidation events
  contain no challenge or callback URL. Run both relay trust modes and released/
  current clients under the [MCP matrix](mcp-management.md#regression-levels).
- A start is ready only after registration, socket open, auth frame sent, listeners and
  initial summary set up, and the first inbound read armed. During startup, temporary
  authentication, registration and relay connection failures keep the process alive
  and retry after one minute, without an attempt limit. Every failed attempt prints
  a Console warning that the server could not be reached and the internet connection
  may be unavailable; local diagnostics retain the original error and stack trace.
  Shutdown interrupts the retry wait. Rejected credentials still use the normal login
  flow, and non-network startup failures surface normally.
- Relay traffic is end-to-end encrypted and a joining client completes key exchange
  before it is served; one room-key encryptor is shared across that bridge
  session while every encrypted frame receives a fresh nonce.
- The app asks for deflated responses on every routed request except the
  connection health check and the attachment fetch. For an asking request the
  bridge deflates the response plaintext inside the encryption, behind a
  leading `0x00` marker byte; the outer frame and its version byte are
  unchanged. Shutdown rejections stay plain. Key exchange, rekey and resume
  messages, and app-to-bridge requests are never compressed.
  The app reads both deflated and plain responses. Compatibility: a v1.9.0
  bridge ignores the ask and replies plain, which the app reads as before; a
  v1.9.0 app never asks and receives plain responses byte for byte as before.
  The app decrypts every response on the calling isolate, then inflates and
  parses one that may hold about 256 KB of JSON or more (2 KB of deflated
  plaintext, 256 KB of plain) on a short-lived isolate, so a whole-session
  response does not stall the UI; smaller responses decode in place.
- Live events are deflated the same way when the app asks. The app's
  `sse_subscribe` sets `acceptsDeflatedEvents: true`. For such a subscription
  the bridge deflates every event it sends on that connection, backlog included,
  behind the same `0x00` marker inside the encryption. A subscription without
  the field (v1.9.0 and older apps) gets plain events byte for byte as before.
  The app reads events through the same decoder as responses, so it reads
  deflated and plain events alike; an older bridge ignores the field and sends
  plain events.
- Frames are handled sequentially per connection, but a slow route or unresponsive
  harness must not stall key exchange, disconnect detection, or further requests.
- Matched handler failures are mapped at one route boundary: unmatched routes
  remain 404, status-bearing plugin failures preserve their status, statusless
  plugin-operation failures remain 502, and unexpected handler or router
  failures return 500.
- Drops reconnect with bounded backoff and a fresh read iterator; takeover backs off on
  a longer jittered curve, a revoked bridge re-registers, and a token change re-auths.
  A standalone bridge whose refresh token the auth server rejects (401) stops with a
  sign-in-expired message instead of reconnecting; transient refresh failures keep the backoff.
- Ordered mutation and event lanes continue processing later work after one operation fails, and graceful shutdown drains work accepted before shutdown began.
- The bridge forwards only event kinds something consumes. OpenCode editor and
  runtime housekeeping (PTY, file-watcher, LSP, MCP, installation-updated,
  workspace and worktree notifications) and Codex MCP startup notices stop
  inside their plugins; toast, VCS, file-edited, installation-update-available
  (which feeds the immediate push), command-catalog and lifecycle signals still
  reach clients. A client ignores an unknown event type from an older bridge.
- Deliberate shutdown is not an outage; a handshake cancelled mid-flight closes at
  once and can never later authenticate.
- Client relay disconnect closes active SSE streams and the socket without
  attempting encrypted sends after disposal. The bridge releases the connection's
  SSE subscription when it receives the phone-disconnected notification.
  The bridge logs and ignores a relay control frame of a type it does not know
  and drops a malformed one, so a newer relay does not break this bridge.
- An account keeps up to 10 bridges live at once, one per registered computer;
  a different bridge id never displaces another. The relay routes each app to
  the bridge it names, or, for an app that names none, to the most recently
  connected bridge. A reconnect with the same bridge id still replaces the
  previous connection, which closes with `4007`; a second start on the same
  computer resolves ownership explicitly. The capability as a whole is in
  [multi-computer](multi-computer.md).
- The relay names the bridge in `bridge_connected` and, when it knows one, in
  `bridge_disconnected`; the app still accepts either notice without an id.
  It also sends every app of the account `bridge_presence {bridgeId, online}`
  whenever any of the account's bridges connects or disconnects. The app
  decodes these notices into typed messages and still logs and ignores a notice
  type it does not know.
- The registered-bridge list carries each bridge's `status` (`active` or
  `inactive`, the connectivity the relay last reported) and its `platform`. A
  platform the app does not know decodes as unknown instead of failing the
  list; a missing `status` fails the list, because the auth server ships it
  before any app that reads it. The app publishes the list as a stream, most recently seen first; a
  live connection marks it stale so the next read refetches, a failed fetch
  keeps the last list, and logout empties it.
- A `bridge_presence` notice updates that computer's status in the list at once,
  without a fetch, and a notice for a computer the list does not know refetches
  the list, again after any fetch already running, which may predate the link.
  The latest notice per computer on the live connection wins over any fetched
  list, including a fetch that started before the notice or the refetch it
  triggered, because the auth server learns of the change asynchronously.
  Those notices are forgotten when the connection drops, so the next fetch
  decides. A notice never changes the app's own connection state.
- The app owns one target computer. It names the stored target in its relay
  `auth`, so reconnects stay on the same computer; with none stored it adopts
  the bridge the relay reports at join without reconnecting, unless a
  computer was chosen while that connection was joining. The desktop pins its
  own supervised bridge when nothing is stored and that bridge's id is known;
  on a fresh install the id is unknown until the helper first registers, so the
  first connection follows the relay's default computer, and the desktop retargets to
  its own bridge once that id appears. It does the same when the id changes (a new
  login or a re-registration), unless the user picked another computer in this
  sign-in.
  Retargeting stores the id,
  detaches the previous computer's socket before announcing the new target, and
  reconnects; the single room key either resumes or is cleared by
  `rekey_required` and replaced through a fresh key exchange. Bridge-scoped
  caches (the project inventory and live activity) reset from their
  connection-status subscription when the target moves from one known computer
  to another (learning the first target is not a change), and a late answer from the
  previous computer never repopulates them. The bar names the target by id from
  the registered list, or the list head while no target is known.
- Bridge registration uses a stable machine name. On macOS, transient
  network-derived numeric hostnames must not replace the machine's LocalHostName.
- The client distinguishes connected, reconnecting, connection lost, bridge offline, and
  disconnected, and returns to connected when the bridge is back. A first connection
  that fails, such as a launch at login before the network is up, retries through the
  same reconnect cycle unless the relay closed it with a terminal code. The desktop shell
  roots the same `ConnectionService` beside the supervised control channel, shows
  its relay-client state separately from helper relay status, and overlays a connection pill on the main pane
  without moving its contents. The bridge section of the title-line computer button's menu describes only the
  supervised local helper.
  When project loading reports either no
  registered bridge or a registered-but-offline bridge while the desktop views
  this computer, desktop recovery (Sesori's disconnected pane and the docked recovery card) asks the supervisor to
  Start and establishes an
  authenticated relay client; it never falls through to mobile CLI installation
  or relay-only reconnect guidance. Another computer that is offline gets the
  offline body without Start.
- Mobile inline connection alerts use a theme-aware rounded card: 16px outer and inner
  padding, 16px corners, a subtle border and status tint, and a readable medium
  title. The bridge-disconnected warning remains informational, with its
  broadcast-off icon and live-region announcement. Its entire padded height
  participates in the navigation's show/hide animation so the bar and content
  stay clear of the card and return to their original positions on recovery.
  The rounded fill, tint, and border paint outside the action/content clip so
  their antialiased edges remain smooth on Impeller and Skia; action ink still
  clips to the card. Check light/dark themes at 1x and Retina scale, including
  macOS Impeller, without disabling Impeller or adding a saveLayer.
- The client relay socket pings on an interval, so a silently dead network path
  (Wi-Fi drop, VPN toggle, sleep/wake) surfaces as a socket close and enters
  reconnect within roughly two ping intervals instead of waiting on request
  timeouts or relay-side reaping.
- A reconnect that outlasts the overlay grace window surfaces the mobile banner or desktop pill;
  reconnects that resolve within the window (foreground resume, bridge handover) stay quiet.
  A relay drop observed while the phone is backgrounded (common on Android) parks in connection lost; the
  resume reconnect clears that banner before the first foreground frame, so a normal resume shows nothing,
  while a relay that stays unreachable shows Reconnecting after the window and a terminal failure shows
  connection lost again. A still-offline bridge keeps its banner through the resume reconnect.
  Desktop recovery, intentional-Off behavior and local-control scope follow the
  [cockpit contract](desktop-cockpit-shell.md).
- The desktop root constructs `ConnectionOverlayCubit` and `SseToastCubit` outside
  the auth-gated content. Backend `tui.toast.show` events reach the desktop Prego
  popup listener rather than being silently consumed; handled shared failures are
  retained in local logs through a privacy-safe reporter that records error/stack
  and operation/event context while reducing payload-bearing information to shape
  metadata. A token-only local restore entering the signed-in desktop destination
  hands off one fresh auth-backed connection to the desktop auth/connection
  coordinator even while the auth session remains provisionally `AuthInitial`;
  the overlay cubit remains stream-derived.
- Fresh connections require the typed health body, including explicit filesystem-access
  degradation state; missing or malformed fields fail the connection rather than being
  treated as healthy. Resumed connections retain the last validated health state.
- The configured sleep policy applies at bridge startup, standalone or supervised, and
  releases its wake lock on shutdown; unsupported lid-close prevention and wake-lock
  failures warn without aborting. "Keep computer awake" in the app's bridge settings
  stores the policy and takes or releases the wake lock right away. The bridge reports
  whether the wake lock actually holds; while the setting is on but the computer refused
  it, the row says so instead of its description. A bridge that does not report the
  setting shows no row.
- In supervised mode, the authenticated local control channel answers helper token
  pulls, reports aggregate status, resolves prompts, unregisters, and accepts clean
  shutdown; loss of its owner exits after the grace period without orphaning backend
  processes.
  The desktop persists the registered bridge ID with its account owner, restores it
  before supervision, and performs idempotent GUI-side deletion only after owner
  verification; token-only local sessions are verified through `/auth/me` when
  connectivity is available.
- Aggregate plugin health is degraded iff any eligible plugin is degraded or failed;
  dormant, not-installed, and zero-eligible snapshots are healthy because eligibility
  is independent from runtime residency. The wire emits healthy/degraded while unknown
  remains the forward-parse fallback.
- A GUI `shutdown` performs the same ordered graceful teardown as standalone stop,
  exits 0 without unregistering, and cannot be reclassified as auth-required when
  teardown cancels an in-flight bootstrap token request.
- The supervised bridge leads a dedicated POSIX process group before starting
  sleep prevention or any other long-lived child; force-stop signals that
  complete live group atomically. Windows uses
  `taskkill /T /F` for the equivalent descendant-tree guarantee.
- Desktop supervision continuously drains both helper pipes with malformed-UTF-8
  tolerance, bounds partial lines and pending persistence, retains the latest 200
  entries, and rotates owner-only local logs. Storage failures and queue overflow
  remain observable without stopping either pipe drain.
- Desktop spawn is authenticated-session-gated. Each attempt starts a fresh
  loopback control server, passes only its URL in argv, writes the fresh secret
  through child stdin, attaches both log pipes, and observes the repository exit
  stream. Any startup failure expected-stops a created child, stops the server,
  restores retryable state, and rethrows the original failure.
- The desktop's single inbound control dispatcher subscribes during shell
  bootstrap, before any helper spawn, so the first token request is answered.
- Desktop exit policy treats 87 as login-required
  until a later successful sign-in when desired On, 88 as machine contention,
  and clean or expected exits as stopped. Other exits retry after 1, 2, 4, 8,
  and 16 seconds, then give up with the latest 20 helper log lines. Five minutes
  of control-connected runtime resets that crash budget; every manual Start or
  Off cancels a pending timer before acting.
- Conversational GUI prompt answers are sent only for a prompt still owned by
  the connected helper and clear that prompt only after the frame is accepted
  by the live control socket. Expected shutdown remains repository-owned.
- The desktop tray derives its status, active-session count, and On/Off action
  from the process service and control-status tracker. Quit expected-stops the
  helper before process exit; a stop failure keeps the desktop alive.
- Tray initialization failure keeps the desktop window visible. Linux claims a
  usable tray only when the session bus has a live StatusNotifier watcher, so a
  stock GNOME session without an AppIndicator host cannot become tray-only.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | A started bridge reaches readiness and answers a health request; a connected client reports connected. Headless bridge plus relay integration for the client-visible state; no plugin. |
| L2 Routine | Relay integration for key exchange, a normal drop and reconnect, and clean shutdown; automated minute-spaced startup outage recovery, cancellation, and definitive auth/protocol failure handling; automated and headless bridge for stable machine-name registration plus sleep-policy enable, disable, live change from the app, failed-wake-lock reporting, warning, and wake-lock release; automated target ownership (stored target in `auth`, adoption without reconnect, retarget reconnect, logout clearing, initial-target precedence) and bridge-scoped cache resets that drop a late answer from the previous computer; automated presence notices updating a listed computer in place, refetching for an unknown one (again after a fetch already running), winning over an older in-flight fetch, and being forgotten on a drop. No plugin. |
| L3 Release | Session pages load through the relay for the new app with the new bridge (deflated), the new app with a v1.9.0 bridge (plain), and a v1.9.0 app with the new bridge (plain). The full connection state machine as presented, second-start ownership resolution, and a slow in-flight request not blocking key exchange or further requests. Client end to end plus headless bridge; a representative harness supplies the slow operation. |
| L4 Extended | Relay integration or client end to end for takeover, revocation, pull-driven live token re-authentication, handshake shutdown, app/network recovery, several clients, several live bridges per account (per-app routing, presence notices, same-id replacement, the 10-bridge cap), and alternate client platforms; the cross-platform supervised E2E suite builds and runs a real helper against fake auth/relay/control endpoints for control authentication, token pulls, registration, a stop and fresh start on the same data directory, unregister, and process cleanup; desktop tests for authenticated spawn gating, first-token handshake, transactional spawn rollback/retry, every supervised exit class, bounded crash retry/give-up, stable-runtime budget reset, manual retry cancellation, prompt-answer ownership, account-bound persisted registration, concurrent logout/stop ordering, token-only deletion verification, tray menu/status updates, Linux host detection, ordered Quit, malformed/newline-free output, bounded persistence, rotation, permissions, and transient storage-path failure recovery. |
| L5 Full | Store-distributed app against a released bridge over production relay, older app against newer bridge and the reverse for the client/bridge wire contract, and a long-lived headless VM run over repeated reconnects. Packaged or external. |

## Exploration Guidance

Vary how the connection breaks: process kill, network drop, relay-side close,
backgrounding, token expiry, competing bridge. Vary whether a client is connected before
the bridge starts, how many clients and bridges are present, and whether the bridges share
an id.

## Failure Signals

- A temporary startup outage exits the process or exhausts the supervisor crash
  budget; retries stop, run faster than one minute, or fail to recover when the
  server returns. Rejected credentials or a permanent WebSocket upgrade error
  retry forever. Shutdown during a retry wait fails to stop promptly.

- Readiness claimed before registration, auth send, listener setup, or read arming.
- Plaintext session content crossing the relay, or a client served without key exchange.
- A new app failing to load pages from a v1.9.0 bridge, a v1.9.0 app receiving
  a deflated response, an attachment fetch arriving deflated, a live event
  arriving deflated on a subscription that didn't send `acceptsDeflatedEvents`
  (v1.9.0 and older apps), a current app's subscription receiving plain events
  from a current bridge, or
  a deflated response that the app cannot read. A large response decoding on
  the UI isolate, or decoding differently off it.
- Health keeps responding while clients cannot reach the bridge after relay
  acceptance or client reachability was independently established, or one slow
  route freezes all traffic.
- Equivalent route failures produce different statuses depending on the handler
  type, or an unexpected bridge failure is reported as an upstream 502.
- Reconnect tight-looping, an exhausted iterator reused, or two bridges displacing each
  other without backoff. A bridge with a different id closing another bridge's
  connection, or one app's traffic reaching a bridge it did not target.
- A registered-bridge list that fails to load because a bridge reports an
  unrecognised platform, a `bridge_presence` notice changing the
  app's own connection state, or an old account's bridge list surviving logout.
- A computer's status that lags a presence notice until the next fetch, a fetch
  that started before a notice reverting the status it set, or a newly linked
  computer still missing from the list once the refetch its first presence
  notice triggered has landed.
- A reconnect landing on a different computer than the one in use, a stored
  target surviving logout, a desktop launch with no stored target connecting to
  another computer while its own bridge is registered, or Sesori's home, computer status
  or activity from the previous computer showing after a switch.
- A bridge registering a network-derived numeric hostname as its machine name.
- A clean shutdown producing reconnects, a cancelled handshake later sending auth, or an
  app stuck reconnecting after the bridge returns. A desktop disconnected
  pane on Sesori's home for this computer offers mobile CLI setup/reconnect instead of supervised Start,
  Start applies toggle semantics and turns a desired-On bridge Off, or helper
  startup never establishes the desktop relay client.
- A dead network path leaving the app claiming connected for minutes, or the
  reconnecting banner flashing on every routine foreground resume.
- An inline connection alert touching the screen edges, showing jagged or
  uneven rounded borders, losing its content clipping or theme contrast,
  overlapping navigation/content, clipping the
  disconnected title at standard phone text size, or leaving space after recovery.
- GUI shutdown unregistering the bridge or exiting with the auth-required
  sentinel because teardown cancelled the bootstrap token request.
- A forced stop leaving a backend alive, targeting only one process-table snapshot,
  or reporting success after process-group/tree termination was rejected.
- Helper output blocking a child pipe, an unterminated line or persistence backlog
  growing without bound, log files losing owner-only permissions, or one transient
  application-support lookup failure permanently disabling persisted diagnostics.
- A signed-out desktop spawning a helper, the control dispatcher starting after
  the helper, the control secret appearing in argv, a first token request going
  unread, an unsolicited token write bypassing pull correlation, or a failed spawn
  leaving its server or child alive and blocking retry.
- A persisted bridge ID being submitted with a different account, token-only local
  sign-out skipping a verifiable owner, a late unregister following an ordinary
  shutdown, or an undelivered unregister leaving the helper waiting for an avoidable
  full graceful deadline.
- A dormant, not-installed, or zero-eligible plugin snapshot degrading aggregate
  health; or one eligible degraded/failed plugin still reporting healthy.
- Exit 87 retrying before auth changes, exit 88 entering
  crash backoff, an expected/clean exit respawning, an unbounded crash loop,
  stable runtime failing to reset the budget, or a cancelled retry later
  spawning a second helper after manual Start or Off.
- A stale prompt answer reaching a newer helper, a failed prompt send removing
  the pending prompt, or conversational sends bypassing the command service.
- A stale tray menu, an invisible Linux tray causing the only window to hide,
  Quit exiting before helper teardown, or a failed stop still terminating the app.

## Known Limitations

- The relay does not acknowledge bridge auth, so local readiness is the strongest
  available claim.
- Takeover backoff is minutes-order and jittered; the full curve belongs at L4 or above.
- The real supervised helper E2E suite uses fake loopback auth/relay/control services;
  it validates outbound relay authentication and local control sequencing, but does
  not claim production-service or server-side JWT coverage.
- Relay capacity and provider outages are out of scope.

## Sources

- Bridge orchestrator, relay, key exchange, server ownership, auth, sleep, and control code.
- Client relay and connection-overlay capabilities and their owning tests.
- Shared contracts: `bridge_summary_test.dart`, `relay_notice_message_test.dart`;
  `registered_bridges_service_test.dart` for the list stream and presence notices.
- Deflate negotiation: `relay_plaintext_codec_test.dart`,
  `orchestrator_request_concurrency_test.dart`, `relay_request_test.dart`,
  `relay_http_client_test.dart`, `relay_client_handshake_replay_test.dart`, and `sse_manager_test.dart`
  (deflated events).
- Bridge orchestrator, `client_test.dart`, `key_exchange_test.dart`, sleep, and control suites.
- `bridge/app/test/integration/supervised_e2e_test.dart` (native helper + fake auth/relay/control).
- Historical: `.plan/completed/relay-request-concurrency/`
