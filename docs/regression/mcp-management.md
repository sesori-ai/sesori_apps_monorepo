# MCP Management

## Capability

Phone and desktop share configured-server inventory, details, declared controls,
native sign-in, credential forgetting, typed forms and external-action overlays.
Headless and relay requests use the same bridge owners. Server connection,
authorization, tool permission and connector setup are independent facts.

| Adapter | Inventory scope | Existing-server controls | Native sign-in / forgetting | Offered connectors |
|---|---|---|---|---|
| Claude Code | Live resident session | Reconnect, enable, disable; session effect | Configured HTTP OAuth / native credentials | Not implemented |
| Codex | Exact live session or attached harness | Native per-server controls unavailable | Native OAuth; forgetting unsupported | Native paginated catalog and explicit setup handoff |
| OpenCode v2 | Project or exact native session location | Reconnect, enable, disable; project effect | Eligible native integration / credential IDs | Not supported by the native seam |
| OpenCode v1 | Project or exact native session directory | Reconnect, enable, disable; project effect | Remote OAuth with eligible URL/callback / native credentials | Not supported by the native seam |
| Pi and ACP adapters | Structured inventory unavailable | Structured controls unavailable | Structured management unavailable | Structured catalog unavailable |

Eligibility, cancellation, host and native-version limitations are detailed
below and in [harness capabilities](../HARNESS_CAPABILITIES.md#mcp-management-native-evidence).
Existing servers and offered connectors are managed; arbitrary server creation,
removal or configuration editing is outside this feature. Reads do not start a
session, run a tool or consent to setup; only an MCP sign-in To-do's Sign in
sheet starts its session first, explicitly ([Sesori MCP for agents](sesori-mcp.md)). Read-only archived/sub-agent surfaces
retain inspection when native data is available and grant no session mutation.

## Required Behavior

- Sesori's own `sesori_bridge` server ([Sesori MCP for agents](sesori-mcp.md)) reaches sessions through each
  harness's launch seam, never through configuration this feature reads or edits. Where a session inventory lists it
  (Claude Code, Codex), it shows without controls, sign-in or actions, and a user's own servers still load beside it.
- Codex inventory reads all native pages for the exact session or harness on
  the attached app-server connection. A project scope is explicitly unsupported;
  inspection issues no app-server connect, session start/resume, tool call or
  configuration mutation. Native MCP discovery may establish its own connection. Detached
  plugins return live-session-required instead of reconnecting implicitly.
- Codex minimum-version omissions and unknown enums remain unknown. A connected
  empty tool map is a successful empty catalog; otherwise missing discovery stays
  unavailable, and a native discovery error remains a distinct safe failure.
  Malformed pages and later-page RPC failures return a complete read failure,
  retaining the original typed cause locally rather than partial success.
- Codex server names remain opaque target keys. Only declared tool names and
  descriptions, native server titles/descriptions, safe endpoint origins and separate native auth/runtime state
  reach neutral consumers. No config provenance or per-server control is guessed.
  Config reload is not advertised as resident reconnect. Native OAuth uses the
  existing attempt owner. Offered-connector inventory is implemented through
  app/list; catalog-resolved setup uses a distinct offer/browser handoff. Toggles/forgetting
  are unsupported.
  Coverage: `codex_mcp_repository_test.dart` and `codex_mcp_plugin_test.dart`
  in `bridge/sesori_plugin_codex/test/`, including exact scope/pagination,
  malformed payloads, typed failure causes and detached/disconnected lifecycle.
  Cold threads return live-session-required without resuming them. Native tool
  discovery errors retain original local diagnostics with server/thread context;
  remote failure text stays generic. Tool rows use stable native-key ordering.

- Request-scoped GET recovers the current native attempt on identity establishment,
  reconnect, explicit refresh and `mcp.authentication.changed`, which also re-reads
  the open inventory, so Server details shows the new sign-in. SSE carries no
  challenge or callback URL, and recovery never opens a browser automatically.
- GET remains usable while the original start POST waits for preparation. The
  reserved attempt can be cancelled; a late start acknowledgement cannot replace
  a newer terminal read. Likewise, a read begun before a mutation cannot overwrite
  that mutation's newer response. Transport uncertainty preserves its typed cause
  and triggers recovery rather than asserting native rejection or success.
- Native observation, request progress and browser presentation are independent.
  Failed refreshes retain the known challenge. Browser busy retains it for explicit
  retry; matching listener retry uses the exact accepted owner and challenge.
- Browser callbacks are bound to the computer and its native attempt. A dropped
  connection, also the one after 20 seconds in another app, ends neither the
  sign-in nor its listener: the app keeps the returned address in memory only and
  hands it over once, when the same computer is back and the same attempt still
  waits. Another computer or attempt never gets it. Losing the listener on a drop
  shows as a dead localhost page after approving.
- The phone listens until the computer no longer waits, without a limit of its
  own, and starts the listener again when the app returns from another app. A
  `localhost` callback listens on 127.0.0.1 and ::1, or on the only one the phone
  has; a port in use on either ends the start before the page opens. If the
  listener can't start again, the To-do's sheet says that the page lost its
  connection to Sesori and offers it again.
- A page can still be open once the computer gave up (Claude Code ends its own
  sign-in after five minutes). Its return then only leads back to the sheet, with
  the reason and Try again; the address is dropped at once. That lasts until the
  page or the sheet closes, a new sign-in, signing out or another computer, and at
  most 15 minutes. After that the app can't close the page, so approving on it ends
  on a dead page; the sheet behind it still offers Try again.
- A return with another state than the page was opened with gets a 404 and doesn't
  use the sign-in up, so an old page never answers a new Try again.
- A To-do's sheet never waits without a word: once the page returned and the
  computer is away, it says so and offers Cancel, also when the connection
  drops while the address is being sent. That address is never sent twice: if the
  computer still waits after the reconnect, the sign-in ends with Try again; a computer that no longer knows
  the sign-in ends it with Try again.
- Recovered attempts require explicit browser intent. Local direct
  browser ownership lasts through native settlement. Closing a Cubit does not
  cancel the shared operation; service disposal waits for already-started cleanup.
- Missing bridge-identity support is an explicit limitation while connected;
  missing authentication routes, unknown results and original API failures stay
  distinct. Browser launch requires HTTPS without user info and an HTTP loopback
  callback. No client credential store or server-configuration writer is added.
- Harness, project, and session scopes are explicit variants. Plugin scope IDs
  are native bindings; shared scope IDs belong to the bridge catalog.
- A configured server and an offered connector have distinct target types,
  including when their opaque keys happen to match.
- Server connection, authorization, configuration origin, and tool discovery
  are separate values. Authentication alone grants no tool permission.
- Server and connector sections report availability independently; failure of
  one section never turns into a successful empty catalog or hides the other.
- Unknown response states degrade to unknown/unavailable variants. Request scope
  and target variants remain closed and invalid requests are rejected.
- Unavailable or failed discovery is distinct from a successfully discovered
  empty tool catalog. Connector-catalog unavailability leaves server inventory
  readable; an offer has no invented server status or tool list.
- Wire metadata contains no native commands, arguments, environment, headers,
  credentials, or full endpoint URL. An endpoint origin is presentation metadata.
- Known native control rejection, process-exit and timeout failures produce a
  typed read-failed state. Original causes and stacks remain in local bridge logs;
  native error payloads are not returned as inventory metadata.
- An inventory read does not launch or resume an agent, authenticate a server,
  execute a tool, or write configuration. The optional API declares this contract;
  Claude reads only the named resident process and reports live-session-required
  when none exists. The bridge uses active lifecycle access without starting a plugin.
- Each server declares supported controls and their effect scope separately from
  configuration source/access. Claude controls affect only the resident session;
  they do not rewrite configuration or grant authentication/tool permission.
- Server-control/forgetting requests carry a server target; connector setup carries
  an offer target. Mismatched variants reject even with equal key text. The bridge
  validates stored session ownership and rejects archived
  mutations. Unsupported/inactive scopes do not activate a plugin or agent session.
- Completed controls return an authoritative inventory read. A failed read after
  completion remains read-failed; an acknowledgement never implies connection.
  Known native control failures keep original causes/stacks in local logs and
  produce a typed failure without raw native error data on the wire.
- The bridge emits `mcp.inventory.changed` after native completion. Open client
  views refresh only when the selected plugin and scope match, using their existing
  reconnect/coalescing lifecycle. No background polling or configuration writer.
- Session requests must name the owning integration; the bridge resolves the
  native session ID from its durable binding. Project reads resolve the current
  catalog path; missing IDs never become native paths. Claude supports session
  inventory only, with explicit unsupported states for project/harness reads.
- Each client inventory view owns its loading service. Scope changes and changed
  connection configuration clear prior inventory and discard older responses.
- Refresh errors and reconnects with the same connection configuration preserve
  readable details, with a separate refresh state. Staleness signals wait while
  offline and coalesce into reads after reconnect; no background polling occurs.
- A staleness signal arriving during a read still triggers a follow-up read, even
  if the first read fails. Closing the view cancels listeners and fences its read.
- HTTP 404 retains a missing-route-or-entity result; it does not assert that the
  bridge is old. A 404 refresh preserves readable inventory with a distinct
  refresh result. Native read failures remain distinct from unsupported inventory.
- Unrecognized inventory results are explicit read states, never loaded catalogs.
  An unrecognized refresh preserves the last readable snapshot.

- Session menus request the session scope; harness settings request harness scope.
  Unsupported scope/integration messages do not imply empty inventory.
- Each harness's management row reports the MCP scopes its plugin descriptor
  declares (`mcpScopes`; empty without MCP). Harness settings offer the MCP entry
  only when that includes harness scope, so Claude Code (session only), OpenCode
  (project and session) and harnesses without MCP, such as Hermes, show none;
  Codex keeps it. Plugin discovery (`GET /plugin`) carries the same `mcpScopes`,
  and the phone and desktop session menus offer MCP only when they include
  session scope, so a Hermes session shows no MCP entry. A bridge that omits the
  field, or a listing that fails or lacks the harness, keeps the entry visible.
  When MCP was the menu's only entry, as in an archived audit view, the More
  button is hidden rather than opening an empty menu.
- The inventory opens above the underlying session/settings page. Server details
  use a separate presentation layer; closing either returns to the previous view.
- Refresh feedback occupies a stable header area. Existing inventory remains
  scrollable, with stable target keys and no offset reset during refresh failure.
- Several refreshes in quick succession only fade the status text; the server sheet
  and the list still close normally afterwards. A screen reader gets only the
  current status, never the ones fading out.
- Archived and sub-agent sessions of a harness with session MCP retain the
  read-only MCP menu entry; session mutations stay hidden.
- Archived control requests return HTTP 409 with the canonical session ID and
  `archived_read_only` reason, without accessing the native plugin.
- Unknown entries show an upgrade hint instead of claiming an empty available catalog.
- Offline refresh controls are disabled. Server details retain the fixed refresh
  status header and distinguish a removed server from a failed inventory read.
- Connection, authentication, configuration origin/access, and tools are shown
  separately. Endpoint origins are plain text, not browser-launch actions.

## Connection controls and sign-in presentation

- Mutable inventory views open “Manage connection” as a separate modal layer.
  Inventory and server details keep their scroll position beneath it. Read-only,
  audit, child and archived session surfaces retain inspection only.
- Only declared native capabilities expose sign-in, reconnect, enable/disable or
  credential forgetting. Every action explains its native effect scope. Unknown
  or unavailable capabilities show the corresponding handoff or limitation.
- Sign-in from the inventory does not open a browser automatically. A matching
  native challenge exposes an explicit Open browser action; a busy or failed
  launch retains the challenge for retry. The To-do's sign-in sheet opens it once
  by itself, as the result of the user's Sign in tap. Opening it while the page is
  already open shows the same page again, since the app can't tell whether the user closed it. A dimmed Open browser or
  Cancel sign-in answers a tap with why it can't act. Private callback destinations and attempt IDs are absent
  from the presentation. A provider-owned browser is never cancelled by MCP.
- Native observation, request uncertainty and browser state remain independent.
  Native completion remains primary after a lost request response. Fixed status
  slots and reduced-motion-aware text transitions leave controls in place.
- Cancel sign-in targets the observed attempt and respects native-settlement-only
  cancellation. Check sign-in performs an explicit read. Closing a layer or the
  inventory stops observing without cancelling the shared authentication owner;
  reopening reads its current state.
- Credential forgetting requires confirmation explaining native effect scope,
  preserved server definitions and the possibility of an existing live connection.
  Cancelling the confirmation dispatches nothing. Pending entry actions disable
  repeated management requests. An active or observed busy authentication operation
  disables sign-in and credential forgetting; reconnect, enable and disable remain
  available through their independent native path.
- An action result retains its server target and is not presented as another
  server's outcome. Large text on a phone-sized surface remains scrollable.
- Focused widget coverage: `mcp_inventory_view_test.dart` and
  `mcp_server_controls_view_test.dart` in the shared UI MCP feature tests.

## Native authentication boundary

The shared client entry-action API/repository and per-view owner expose native
server controls and credential forgetting. Shell composition supplies the
read-only posture. Pending actions retain inventory;
completed results apply the native read and supersede earlier inventory requests.
Staleness received during an action still requires a fresh read. API failure
retains the original cause and requires a fresh inventory read, including when an
earlier read is still in flight, without resending the action. Reconnecting the
same bridge restores idle actions while inventory refreshes. An unrecognized
result retains a readable snapshot or reports an unrecognized inventory when
there is no snapshot. Entry actions have a bounded 210-second request budget for
native management and its subsequent inventory discovery.
Late responses after connection replacement, disconnect or view disposal cannot
replace the current snapshot. Result state retains its request/target so later
presentation can distinguish actions on different servers in one inventory view.
The action Cubit observes the inventory owner and does not dispose it. Closing
the inventory view sends no native action cancellation. No action registry,
queue, timer, configuration writer or credential store is added. Focused cases:
`client/module_core/test/services/mcp_service_test.dart` and
`client/module_core/test/repositories/mcp_repository_test.dart` and
`client/module_core/test/api/mcp_api_test.dart`.

The shared authentication wire contract carries one attempt's ID, plugin and
server target, native cancellation availability, and sealed current states.
Callback-challenge state carries the authorization and expected callback URLs;
the continue request carries the submitted `callbackUrl` and matching attempt ID.
These URL values are request-scoped, never SSE replay or persistence. The cancel
request also carries the matching attempt ID. Unknown response,
state and enum values degrade explicitly. Callback request presentation and
malformed-body errors do not reflect credential input, while errors retain a
typed original cause. Codec and privacy coverage lives in
`shared/sesori_shared/test/models/mcp_authentication_test.dart`.
Headless read/start/continue/cancel routes and shared client authentication actions
use this contract.

The optional plugin API can sign in to an existing live Claude session's
native-configured HTTP server and clear its native credentials. This is a
native plugin boundary used by the headless attempt owner and shared client controls.

- Resolve the exact server and resident directory without starting a session.
  Dynamic/unknown configuration returns a handoff instead of addressing a
  possibly different CLI configuration with the same name.
- Login runs in a terminal through the host process seam. Native exit and cleanup
  establish completion; browser opening alone does not.
- Callback origin, path and OAuth state must match the native challenge. Reject
  invalid callbacks without writing to the child; provider denial stops it.
- URL/completion deadlines and cancellation, including an in-flight spawn, stop
  the owned child and release subscriptions. Errors retain their causes without
  printing authentication URLs or callbacks. A simultaneous native and cleanup
  failure retains both causes/stacks and the original failure classification.
- Credential clearing uses the native CLI and leaves MCP server definitions
  unchanged. It does not disable or remove a server. The headless entry action
  accepts only a server target, resolves catalog ownership/archive eligibility
  before native access, and never activates an inactive integration.
  Login and credential forgetting reserve the same native owner in both start
  orders; GET reports busy during forgetting, and shutdown awaits native settlement.
  Successful forgetting invalidates the native declared effect scope and returns
  an authoritative inventory read. A resident may remain connected; no local
  logged-out/disconnected state is invented.
- Servers declare independent sign-in and credential-forgetting availability;
  authorization and configuration mutability do not imply either capability.
  Claude declarations and context resolution use the same eligibility mapping:
  native-configured HTTP servers on terminal-supported hosts are available with
  harness credential effects; stdio is unsupported, SSE/Windows are not implemented,
  and dynamic/unknown/missing configuration requires native setup.
- Public v1.9.1 bridges omit these availability fields: current clients retain
  inventory and decode capability availability as unknown. Exact released
  v1.9.1 MCP codecs accept the added fields without losing existing inventory
  or server-control tags. Preserve both directions of this wire compatibility.
- Native fixture checks passed on macOS arm64 with Claude 2.1.221 and 2.1.291
  and Codex 0.139.0 and 0.160.1, not on later targets; provider, packaged,
  relay/client and full L4 qualification stay pending. Linux qualification, Windows terminal
  integration and SSE authentication remain pending; retain explicit unavailable
  results until those boundaries land and pass their native checks.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Live plugin/headless bridge, every inventory-supporting adapter: inspect configured servers, compare native status and execute a declared control where available without changing persisted configuration. Unsupported scopes/catalogs remain explicit. |
| L2 Routine | Automated codecs, adapters, canonical routes and client/widget owners: distinct target types, full pagination, unknown/missing metadata, typed form validation, fresh target checks, privacy, supported/unsupported methods, native settlement and failures. Exact minimum/target native fixtures or an honest unavailable result for each declared capability. |
| L3 Release | Client end to end, Claude and Codex separately on macOS desktop with a local bridge and iOS/Android with a remote bridge: inspect tools, declared controls, approve/reject, correct and submit forms, URL/connector setup, sign-in completion/denial/cancellation where supported, and recovery of pending state. OpenCode v1/v2 run their shared supported journey on desktop plus one mobile platform. Existing non-MCP permissions/questions remain usable. |
| L4 Extended | Relay integration in local E2E and managed trusted modes: two clients, reconnect, bridge switching with colliding server names, foreign/stale callbacks, session archive/stop, process exit, provider/MCP browser overlap in both orders, unsupported forms/trust/entitlement, released/current client interaction and external settlement. Native inventory/control/auth on every supported macOS arm64, Linux x64 and Windows x64 host at minimum/target versions. Record overlay opening/closing mid-scroll, status transitions, browser return/cancellation and another client settling a request; no content jump, draft loss or unexpected sound. |
| L5 Full | Packaged/external: one packaged build per client platform verifies browser return/link registration; each priority harness uses a real OAuth MCP provider and a real offered connector where exposed, followed by a harmless native tool use. Verify native credential persistence across restart with dev accounts. |

The implementation plan requires cumulative L4 **plus the named L5 packaged/
external checks above**. Fixture success does not qualify providers, packaging,
relay modes or unexecuted platforms. Record each boundary/version/build as Pass,
Partial, Fail, Blocked or Not run; an unavailable account, device or native artifact
does not lower the matrix. Native recordings remain deferred, not waived.

Permission to use a tool never grants sign-in or installation consent. Form
variations include required booleans/numbers, labels distinct from choice values,
omitted optional fields and invalid submission followed by correction without
draft loss. Run old-client-only and mixed released/current clients on the same
native request; one completion clears both views. A released client using legacy
question reply/reject APIs cancels the typed request; it cannot submit typed
acceptance or semantic decline through that view.
Catalog setup from harness/project settings works without a live session, never
fabricates a pending question or connection success, and refreshes on reopening.

Automated codec checks preserve distinct targets, empty/unavailable/failed tool
states, authorization without grants, independent section availability, and
unknown response states. These require no plugin or native process. Adapter and
route tests prove safe metadata, resident-only reads, owner validation, scope
rebinding, and inactive/unsupported states. Client tests cover refresh failures,
offline staleness, reconnect, scope/connection changes, and disposal in flight.

## Exploration Guidance

Vary scopes, equal server/offer keys, missing nullable metadata, and discovery
states. Verify the decoded type as well as the serialized discriminator. Read
an inactive session without spawning a process, reject a mismatched plugin, and
compare a project ID with its moved catalog path. Live route smoke remains a
manual qualification; unit tests do not prove a real relay or native runtime.

## Failure Signals

- A connector offer becomes a server target or gains server-only state.
- Discovery failure becomes an empty catalog, or an unavailable connector
  catalog hides otherwise readable servers.
- Authorization implies a permission grant or native configuration enters a
  shared inventory payload.
- Old responses appear under a changed scope or connection, a refresh failure
  removes readable details, or an offline client polls for inventory.

## Evidence

The owning automated coverage is `shared/sesori_shared/test/models/mcp_test.dart`.
Pinned native protocol evidence is recorded in
[HARNESS_CAPABILITIES.md](../HARNESS_CAPABILITIES.md); it does not qualify a
full Sesori management flow on its own; native protocol evidence, adapter tests,
and real route/client qualification are distinct.

Native authentication lifecycle, callback validation, denial and expiry coverage
is in `bridge/sesori_plugin_claude/test/claude_mcp_login_repository_test.dart`.
Resident context coverage remains in the process-repository tests below.

Automated adapter/route coverage:

- `bridge/sesori_plugin_claude/test/claude_mcp_mapper_test.dart`
- `bridge/sesori_plugin_claude/test/claude_session_process_repository_test.dart`
- `bridge/app/test/bridge/routing/post_mcp_inventory_handler_test.dart`
- `client/module_core/test/services/mcp_service_test.dart`
- `client/module_core/test/repositories/mcp_repository_test.dart`
- `client/module_app_ui/test/features/mcp/mcp_inventory_view_test.dart`

### Headless attempt ownership

- One attempt per bridge is reserved before native preparation. A competing start
  returns busy and leaves its native process, target and challenge untouched.
- Existing runtime generations stay leased through native stream settlement;
  stopped integrations are not activated by authentication. Scope resolution
  checks exact session ownership and canonical archive rejection before starting
  or forwarding a callback. Cancellation remains available for cleanup after archive.
- GET recovers only the current state across client reconnects. Challenge URLs
  remain request-scoped; `mcp.authentication.changed` contains only its event type.
- Authorization launch destinations must be absolute HTTPS with a nonempty host
  and no user info. HTTP, relative, file, data, javascript and custom schemes are
  rejected before any challenge reaches a client. Native callbacks are distinct
  and validated by the owning plugin; they are never arbitrary HTTP forwarding.
- A callback needs the active attempt ID and current challenge. Rejected native
  callbacks preserve the challenge for retry. Unexpected native submission errors
  retain settling because delivery may have occurred. Submitted callbacks enter settling;
  a browser return alone does not complete authentication.
- Read-only preparation can be cancelled without waiting for a stalled native
  status request. A late prepared operation is discarded without subscribing,
  and native effects start only after the owner knows cancellation availability.
- Cancellation waits for native resource cleanup and releases the leased stream;
  it does not depend on the native stream voluntarily emitting done. Duplicate
  cancel requests return settling, while cancellation after callback submission
  remains available when the native API supports it. An API
  without cancellation returns an explicit unavailable result and retains the
  attempt until native settlement; dismissing client UI does not cancel it.
  Forced runtime/bridge teardown interrupts the owner before routed request drain,
  resolves request waiters even on cleanup failure, and does not claim native
  cancellation on such APIs.
- Native completion invalidates the declared affected inventory. Harness-wide
  credential changes refresh open session inventories for that plugin. Connection
  and tool discovery remain separate native facts requiring refreshed inventory.
- Route/ownership/privacy coverage is in
  `bridge/app/test/bridge/routing/mcp_authentication_handler_test.dart`; active-only
  lease coverage is in the runtime suite and harness-wide client invalidation is
  covered by `client/module_core/test/services/mcp_service_test.dart`.

### Client browser sharing

The existing browser transport now accepts bridge/connection/purpose-bound owner handles and returns typed busy for a
competing flow. Matching retry/cancel protects provider and MCP callback listeners in both start orders. Provider busy
presentation retains its issued challenge for explicit retry. The transport seam and shared MCP client lifecycle are
implemented, including request-scoped recovery and explicit browser intent. Visible MCP authentication controls expose
these intents. The headless owner and final qualification matrix are unchanged.

On a headless iOS simulator, with a made-up OAuth server, sign in from the To-do and from the MCP list, then again with
the relay cut while the page is open and with the app in the background for 25 seconds and 2 minutes. Each ends back in
the app with the server signed in. The simulator shares the Mac's ports, so move the harness's own callback listener off
the port first; otherwise the browser may reach the harness directly.

## Codex offered connector catalog

Codex inventory reads native `app/list` after its scoped server snapshot, using
all pages and the exact thread or harness context. Offers remain distinct from
configured servers, including identical native key text. Native enabled/access
defaults determine unavailable, available or setup-required status. Offers sort
by trimmed, case-insensitive display name with native ID as the tie-breaker;
blank names fall back to the ID. The full catalog remains available, while the
shared inventory builds only rows near the viewport, including large public
directories. Rounded groups, independent section status and refresh scroll
position remain intact. Reads request fresh native catalog data, including after
browser setup. A server transport/decoder error retains local diagnostics and
still reads the independent connector section. Unsupported/live-session-required
scopes retain their explicit result without requesting a fallback catalog.
A catalog error logs original context locally and leaves server
entries visible with a generic unavailable catalog section. Partial catalog pages
are not presented as complete. Unsupported/cold server scope retains its existing
result without activating native work or falling back to harness scope.

Server authentication uses a server-only read, never a connector catalog fetch.
No setup destination, provider credential, native installation API, configuration
writer or connector-to-server conversion is introduced by discovery. Setup uses
the separate explicit action below. Existing clients consume the already released
connector variants; peers without setup declarations expose no setup action.

Coverage: `codex_mcp_repository_test.dart` exercises pagination, defaults, exact
scope, stable identity/order, same-name server/offer distinction and catalog
failure preserving servers and useful local logs. Authentication and plugin
regressions retain server-only validation and no implicit connection/mutation.
Shared inventory widget coverage uses 2,000 offers to check bounded row
construction, access to the final offer and retained scroll position on refresh.
Both exact native pins passed the production catalog API/repository read as an
available empty catalog in isolated homes; authentication issued no `app/list`.
Real authenticated offers, entitlement and setup remain unqualified.

## Connector setup handoff

The optional connector setup API resolves an existing offer in its native scope;
it does not install, authenticate, start/resume a session or write configuration.
Codex refreshes all app/list pages and rechecks the exact offer's enabled/access
policy and native installUrl. It never constructs a URL from a connector ID.
Only enabled inaccessible offers with an eligible HTTPS destination declare the
setup action. Missing destinations give a native-tool handoff; changed entitlement,
missing offers and unsupported/inactive scopes return explicit unavailable state.

The existing entry/action route accepts a distinct connector target, verifies
stored session/plugin ownership and rejects archived mutations. The bridge service
requires an absolute HTTPS destination with a nonempty host and no user info.
Relative, HTTP, file, data, javascript, custom-scheme and user-info destinations
are rejected before browser forwarding. Server control/authentication targets
remain distinct. No native authentication attempt or browser callback is created.

The client view's existing action owner launches only after an explicit setup
action resolves on the same live connection/binding. Setup URLs remain local
response data, absent from observed action states, inventory, SSE, replay,
persistence and analytics. Connector setup responses use the existing sensitive
decoder, omitting raw setup destinations from parse and HTTP-error diagnostics.
Server controls and credential forgetting retain ordinary response diagnostics
and compressed-response support.
False/throwing launchers show failure and permit retry.
Disconnect, rebind or disposal fences late resolution/launch results. Lost setup
resolution is a retryable read failure, not an uncertain native mutation; its
original cause and target context remain in local diagnostics. Server controls
filter pending feedback by target while retaining the shared action-blocking gate.

Opened feedback says to finish in the browser and refresh. It does not set any
connected/available state. Automatic invalidation reads preserve setup feedback;
explicit refresh clears it and reads fresh native catalog truth.
Offer controls honor read-only/offline/pending gates; fixed
header feedback crossfades without changing the catalog scroll position. Reduced
motion uses no animation. Narrow/large-text layouts place the setup control below
its offer metadata; capability changes animate the row height. Shared phone/desktop
widgets use the same owner.

Coverage: shared MCP codecs verify strict target types, released missing-action
defaults, unknown actions and request-scoped setup results. Codex repository/plugin
tests cover first-page-only refetch, policy/missing/unsafe URLs, typed failures and cold
runtime refusal. Headless route tests exercise native target binding, archive/owner
guards and the full destination policy. Client/widget tests cover explicit launch,
retry, URL-free state, stale-result fencing, native-tool handoff and stable feedback.
Exact pinned binaries pass fresh empty catalog reads; real offered connector
entitlements/setup, native motion, packaged return and the final L4 matrix remain
unqualified. Fixture success does not establish provider completion.

## OpenCode v2 MCP management

The v2 adapter implements configured-server inventory and connection controls
through its existing API, repository, service and concrete plugin. Project scope
uses its native directory; session scope resolves the native session's exact
location. Harness scope is explicitly unavailable and performs no native work.
Targets remain distinct across locations even when server names match.

Native connected, pending, disabled, needs-auth, failed and unknown states remain
distinct. Unknown tools, endpoints, configuration and authentication are not
inferred. The MCP API exposes no offered-connector inventory. Native integration
OAuth/forgetting are implemented for servers declaring an `integrationID`, and
unsupported for servers without one. Authentication requires exactly one
form-free OAuth method, as registered by the pinned native MCP core; preparation
validates fresh metadata. Forgetting is independent of OAuth method eligibility.
Read-only preparation precedes subscription; native attempt creation starts only
on subscription. Cancellation before subscription starts no native work. Runtime
teardown waits within its cleanup budget for a pending start's returned handle.
Confirmed native attempt disappearance settles as unresolved failure outside
acknowledged cancellation; unknown status retains ownership. Callback validation
rejects both `code` and `error` keys even if either value is empty. Native failure
logs preserve endpoint context while redacting OAuth query secrets.
Connect/reconnect and disable
use only the named existing server's location-scoped native controls; they do not
write server configuration or create/resume sessions. Headless orchestration
performs the existing authoritative refresh after native completion.
The plugin service owns scope resolution, fresh-target validation and action
dispatch; the repository maps native directory reads and mutations. Native
connect/disconnect writes remain unbounded because abandoning HTTP does not
cancel their native mutation. Client response loss retains its existing uncertain
action posture. MCP HTTP failures propagate to the headless logging owner with
their original cause rather than logging at both API and headless layers.
Project effects invalidate every open inventory for that plugin, including other
session/project views; the authoritative completion still reads the requested scope.

Coverage: `opencode_v2_mcp_test.dart` exercises exact project/session attribution,
independent locations, all states, missing targets, typed read failures and the
concrete plugin HTTP seam. The 69 affected v2 API/repository/plugin cases pass;
package analysis is clean. Integrity-verified native 2.0.11 and 2.0.24 pass
inventory, enable, resident-process reconnect, disable and exact session lookup
through the production adapter. A test-only native override seeds the isolated
existing-server fixture; production exposes no add/remove/configuration route.
Both native runs replace the resident fixture process on reconnect and leave the
configuration file unchanged. No model/tool execution or provider sign-in occurs.
Provider, client, package and final L4 coverage remain pending.

### OpenCode v2 authentication contracts

The location-scoped API can read native integration metadata, start a declared
OAuth method, observe its attempt, cancel that exact attempt, and remove an exact
credential ID. The plugin implements the existing authentication interface using
these contracts. IDs come from native metadata; no integration hash is recreated.
Only secret-free integration connections are read; the secret credential-list
endpoint is never needed. Every operation retains the requested native directory.
Cancellation uses the attempt endpoint and never deletes a credential.

`opencode_v2_mcp_authentication_api_test.dart` covers encoded native IDs, Unicode
directory attribution, method-only start bodies, distinct native attempt states
and unknown variants, malformed payload causes, original transport failures and
unbounded native start. The inventory regression distinguishes servers with and
without a native integration ID. Isolated native 2.0.11 and 2.0.24 OAuth fixtures
prove cancellation, native automatic callback settlement and credential removal
with unchanged configuration. Provider and client journeys remain pending.
The minimum 2.0.11 credential metadata omits `method`; its generated field is
nullable through a documented surface override, while target 2.0.24's enum
still decodes. Both versions pass the typed production API probe, including a
post-removal integration read that confirms no credential connection remains.

The general service retains project/session directory resolution. The stateless
repository prepares fresh targets and maps native states; a focused service owns
the native attempt, polling and retirement. Preparation performs no mutation and
discarding it starts nothing. Only subscription starts OAuth. Native pending,
unknown and read failures retain ownership; native terminal states or confirmed
attempt absence settle.
Callback HTTP acknowledgement is delivery evidence only. Invalid callback host,
port, path, state, duplicate response values and fragments fail before HTTP.
Delivery follows no redirects and sends no native server Basic-auth header.

Cancellation first preserves an already-terminal result, then deletes the exact
attempt and checks native status. A 404 after acknowledged deletion confirms
removal; surviving pending state can be credential persistence, whose eventual
native outcome wins. Cancellation failure cannot release ownership. An invalid
challenge retains its returned handle for cleanup. A start that is refused, lost
or malformed, or has no answer after 90 seconds, ends as failed with Try again,
and other sign-ins can start at once. An attempt OpenCode still returns later is
deleted and never shown; a callback with its state is rejected by the next
sign-in. Disposal interrupts
local observation and attempts native cleanup within a three-second teardown
budget before transport closes; unresolved cleanup remains logged. This is not
an authentication deadline or proof of native cancellation.

Forgetting resolves fresh native credential connections and never environment
values or the secret credential list. It returns harness effects for existing
headless invalidation. Synthetic controls show sign-in and forgetting with that
effect scope. Recording remains deferred. Both exact native versions pass through
production service/repository/API using an exact native session: confirmed
cancellation, callback, native completion, forgetting and another sign-in, with
configuration unchanged. Provider/client/package/relay/device/L4 remain pending.

## OpenCode v1 MCP management

The v1 adapter uses its separate native name-keyed status map. Project scope
uses the project directory; session scope resolves that exact native session's
directory without creating or resuming it. Harness scope is explicitly unavailable
before HTTP. Native status and controls use the established directory header,
including non-ASCII encoding. Same-name servers in different directories retain
independent targets.

Connected, disabled, failed and unknown connection states remain distinct.
Needs-auth and needs-client-registration require authentication; registration
also declares a native-configuration requirement. Endpoints, configuration
ownership, tools and authenticated state are not inferred from status alone.
The status map has no offered-connector catalog. Authentication and forgetting
are available for configured remote servers with OAuth enabled. A minimal native
configuration projection discards headers, OAuth secrets and unrelated fields.
Local, OAuth-disabled and unknown types are unsupported; client registration
requires native configuration before sign-in. Forgetting remains independent of
that registration requirement and affects the native harness profile. The minimal
OAuth configuration keeps only redirect metadata; an unsupported configured
callback is unavailable before mutation, without disabling credential forgetting.
Configured callbacks cannot predefine OAuth response keys `state`, `code` or
`error`; those are supplied by the authentication flow.
Remote sign-in requires an absolute HTTP(S) server URL with a host. Empty or
malformed URLs require native configuration before authentication starts;
credential forgetting remains independently available. At 1.17.7 the malformed
URL otherwise reaches native authentication and returns HTTP 500 without a
settled operation; 1.14.17 rejects that configuration during inventory instead.

Fresh target lookup precedes each enable/reconnect/disable request. Only the
native named connect/disconnect route is used, with project effect scope and
the existing headless authoritative refresh. No server-configuration mutation,
server addition/removal or tool execution is added. HTTP errors retain their response
diagnostics; malformed native status/session payloads retain original errors and
stacks through typed failures, rather than appearing as empty success.
The repository resolves MCP scopes and maps native directory reads and mutations.
The service validates fresh control targets before dispatch. Native
writes remain unbounded because HTTP abandonment does not cancel a native
mutation. Project effects use the shared plugin-wide inventory invalidation.

Coverage: `opencode_mcp_test.dart` plus the affected v1 API/repository/plugin
suites pass 118 cases; owning package analysis is clean. Tests cover all native
statuses, scope resolution/isolation, encoded names/directories, missing targets,
empty inventory, malformed payloads, HTTP failures and the concrete plugin seam.
Exact floor 1.14.0 has no published tag/npm artifact; native qualification uses
the earliest published 1.14.x version, 1.14.17, and target 1.17.7 without changing
the existing runtime floor. Both pass isolated production-adapter inventory,
enable, resident reconnect, disable and exact session lookup; configuration bytes
remain unchanged and reconnect replaces the fixture process. Fixture success
does not qualify provider/package/client/L4 or deferred native recording.

V1 authentication starts only when its prepared operation is subscribed. It uses
the existing project/session directory resolver and validates fresh status and
configuration before mutation. The native start response's OAuth state must
match its authorization URI. The shared plugin validator checks the exact
loopback scheme/origin/port/path/state and rejects duplicate or conflicting
result keys. V1 sends only the authorization code to the native callback API;
it does not request the callback URI or open a browser on the bridge. The native
callback's connected or disabled status completes sign-in; disabled is returned
after native token persistence without enabling the server. Known failure states settle as
failure. A start without a usable answer within 90 seconds fails too, while an
unknown or lost callback response retains uncertainty. The 1.17.7 explicit
no-challenge result maps to already-authorized completion. On 1.14.17 the same
native path returns a serialization failure; Sesori ends the sign-in as failed
instead of guessing from inventory or retrying.

No safe cancellation or pending-status/expiry endpoint exists for this native
flow. Its DELETE auth endpoint also erases credentials and is reserved for
explicit forgetting, with a fresh target read. Provider-denial callbacks are
rejected without deleting credentials or claiming native settlement. Runtime
retirement closes local observation and logs unavailable native cleanup; attached
servers can retain pending transports. Neither browser return nor request
timeout is authentication completion. No native auth files are read or written.

Coverage: 26 new v1 authentication cases plus affected controls and shared v2
callback regressions pass (83 cases), plus affected v1 API/repository/plugin
cases (178 unique across affected runs), with owning analysis clean. Both exact v1
pins pass the production service/repository/API fixture using an exact native
session: manual callback, completion, harness-profile forgetting and another
sign-in, unchanged configuration and two verified fixture token exchanges.
Both pins also pass that journey while disabled, preserving disabled connection
state, and reject a configured non-loopback redirect before any native mutation.
OAuth diagnostics redact known query and fragment secrets while preserving useful
endpoint paths and failure context under the repository's local-log policy.
The extracted callback validator preserves v2 behavior. Synthetic product-widget
captures show available controls; native recording remains deferred. Real
provider, packaged client, relay/device and original final L4 remain unqualified.

## Secondary harness capability boundaries

Pi and the ACP family retain existing command, permission and bounded-form
flows. They do not implement the optional structured MCP inventory/authentication
interfaces, and their descriptors declare no `mcpCapabilities`. Once a request
passes validation and its session or project scope resolves, every MCP route
answers `unsupportedHarness` for them, whether the adapter is running or
dormant. Invalid requests and unresolvable scopes fail earlier, as before, and
an unknown plugin id still gets a 503. `pluginInactive` is reserved for a
harness that declares the capability but is not running. Neither read
creates/resumes a session, executes a command, opens a browser or writes
configuration. Generic approvals still select only native offered
options; supported legacy ACP forms still preserve native reply encoding and
unsupported forms decline. This audit changes no production behavior.

The versioned [secondary source/adapter audit][secondary-mcp-audit] distinguishes
missing integration from native protocol limits. Pi's pinned RPC method set has
no structured MCP management request. Preserve its offered `/mcp` command through
normal command dispatch; do not parse text into server identities or actions.
The separate native JSON list starts fresh connections and cannot substitute for
resident inventory. Native login can open the bridge host's browser; it is not a
Sesori-owned OAuth challenge. ACP server transport flags and session activation
server definitions likewise do not declare inventory or authentication controls.
Vendor management extensions remain unqualified rather than assumed absent.

Material failure signals: an inventory read launches a native process, connects
a server, executes a slash command or opens a browser; an ACP transport flag
enables Sign in; an MCP UI path bypasses existing permission/form ownership; a
generic account-auth method is used for server OAuth. Recheck the native seam
before adding any future capability. Source inspection does not prove external
provider policy, packaged behavior or platform runtime compatibility. Original
final L4 and deferred recording requirements remain pending.

[secondary-mcp-audit]: ../HARNESS_CAPABILITIES.md#secondary-mcp-source-and-adapter-audit

## Codex native authentication

Codex sign-in uses the attached app-server and the existing canonical headless
authentication owner. Preparation validates the exact configured target and starts
no login until the returned operation is observed. Session sign-in requires an
initialized native version of at least 0.160.1; its exact thread context is sent
to native login. Older or unknown versions require native configuration/handoff
for session targets, before issuing OAuth. Codex 0.139.0 ignores the login thread
and can select a same-name harness server instead of the session override.
Harness sign-in remains available and omits thread context. Minimum completion
has no thread identity; session completion must match the exact thread, including
rejecting absent context. Harness completion must omit thread context. Both match
the exact native server.
Credential effects are harness-scoped. Project/unsupported targets and detached
runtimes return explicit limitations without connecting or inventing native work.
Unknown or omitted native authentication status never enables sign-in or issues
an OAuth request; its authorization state remains unknown.

The operation declares native settlement, with no cancellation RPC or synthetic
attempt identity. The shared owner keeps its lease through native expiry,
provider denial or completion. Unknown/lost login responses and malformed native
completions retain ownership until native settlement or teardown, with typed local
diagnostics; they do not free a later attempt to consume a delayed completion.
Known RPC rejection settles failure. Teardown retires the old operation before
replacement. A completion already received suppresses a stale challenge.

Callbacks match the exact native HTTP loopback origin, path and unique state,
with one code or provider error and no user info/fragment. HTTP delivery disables
redirects and discards response bodies. Its delivery deadline aborts underlying
HTTP work before headers or during the body. HTTP success is not authentication success;
the native notification supplies the outcome. Both pinned versions consume provider
denial with HTTP 400, then emit failure; this is completed callback delivery.
The native owns credentials and callback state. Browser URLs remain request-only;
the headless HTTPS destination policy is unchanged. No provider-account login,
new credential storage, reconnect, configuration writer or credential forgetting.

Coverage: `codex_mcp_authentication_test.dart` exercises lazy/early/foreign/native
settlement, denial/expiry, exact callback validation, no redirects, uncertain
responses and teardown through production API/repository/service objects.
`codex_mcp_plugin_test.dart` also covers a real WebSocket disconnect during sign-in,
detached reads/start, explicit unsupported forgetting and no implicit connection.
Both exact Codex binaries passed production-adapter loopback fixtures for expiry,
denial, success and authenticated inventory on macOS arm64: harness scope on
0.139.0, session scope on 0.160.1. The minimum session request was refused with
no OAuth RPC. A same-name override probe verifies minimum wrong-issuer selection
and target correct-issuer selection. These fixtures exercise
the plugin below the headless browser-policy boundary. The production HTTPS browser
policy remains unchanged. Real provider,
relay/client, other native hosts and packaged browser return remain unqualified.

## Codex typed native requests

Codex form/URL elicitation uses the existing pending registry and the shared
form/external-action interfaces. A form snapshot carries typed fields, constraints
and defaults only on request. Submitted IDs use opaque aliases for native property
names and choice values; visible labels may fall back to those native names or
values when the schema supplies no title. Valid responses encode native content with
scalar types preserved and omitted optional values absent. Invalid values leave
the same request pending for correction. Codex serializes integer bounds as JSON
numbers; integral values and fractional bounds retain their integer semantics.

URL snapshots retain the native destination and available accept/decline/cancel
choices. Opening the browser does not accept the native request; accepting its
reply does not confirm OAuth completion. Shared destination policy is unchanged.
Both variants broadcast only a typed interaction notice with a cancel-only legacy
question, never URL/schema/default/answer data. Legacy answers and rejection cancel
the native request. Typed and legacy plugin replies require its exact owning
session. Session-tree reads retain source attribution. Native tool approvals and
declared persistent grants remain permissions rather than forms.

Unsupported schemas/modes explicitly decline with a capability warning. The
bounded schema subset supports text, integer, number, boolean, string choice and
string-choice arrays; unsupported formats/constraints are not silently dropped.
Legacy titled enums use matching native `enumNames` as labels. Ambiguous field
headings or complete option labels explicitly decline instead of presenting
indistinguishable inputs. Blank headings/option labels and choice-array minima
above the available options decline before presentation. Unsupported child
requests warn on the display/root
session; requests without an owner retain a global warning.
Cancellation, disconnect and disposal retire the same native owner, with no second
map or subscription. Two clients cannot send two native replies to one entry.

Coverage: `codex_mcp_requests_test.dart`, the updated `approval_registry_test.dart`
and real-WebSocket `codex_mcp_plugin_test.dart` cover encoding, correction, scope,
legacy cancellation and teardown. Exact 0.139.0/0.160.1 native fixtures passed
form/URL accept/decline/cancel, legacy cancellation and session teardown through
the production parser/schema/registry, including typed native content and optional
omission. These isolated macOS arm64 fixtures do not qualify providers, native
motion, packaged clients, other hosts or the final L4 matrix.

## Session forms

Typed form transport codecs preserve original/display session ownership, typed
defaults and constraints, and explicit optional-field omission. Text, integers,
finite numbers, booleans and single/multiple opaque choice IDs remain distinct.
Integer decoding rejects fractional values instead of truncating them. Number
values/defaults/bounds reject nonfinite values, including overflowing JSON
exponents. Unknown schemas, values, formats, dismissal choices and validation
issues remain explicit unsupported/unknown values. Form contents are excluded
from generated diagnostic strings.

Claude normalizes native flat plain text, integer, finite number, boolean, string
choices and choice arrays into typed plugin fields. The plugin keeps native keys
and choice values beside the original pending request; opaque IDs and labels are
separate. Supported defaults and inclusive bounds are validated before insertion.
Native format constraints, nested/secret fields and unsupported keywords decline
with a visible warning. Optional omission remains distinct from false, zero and
empty text; choice labels never become native answer values.

Known limit: a form field that asks for a key or password is typed as readable
text. The form schema of MCP has no format for secrets, and its rules don't let a
server ask for them in a form, so such a field can't be told from any other.

Validation errors and failed writes keep the native request pending. Accepted or
negative replies settle it once. Existing stop/archive notification/process-exit
and teardown paths cancel waits. A failed archive cancellation retains the request
and emits no settled event; a later cancellation or teardown can retry the write.
Choice descriptions remain visible in their normalized labels, with native values
kept separately. Static form notices contain no fields/defaults;
legacy question routes can only cancel, never submit flattened string answers.
Verified native MCP server context enriches tool permission detail without
changing tool names or grant rules.

`POST /session/forms`, `/form/reply` and `/form/decline` expose the same optional
plugin API headlessly. Snapshots map canonical original/display IDs, hide archived
actual owners and deleted owners/display parents, and never start inactive plugins.
An archived display parent alone does not retire an active child's form; archive
enforcement belongs to the actual owner, whose original ID is required for replies.
Replies require the original owner and reuse existing session ordering and archive
validation. Unknown answer variants produce keyed invalid-type errors; unknown
dismissals and unsupported APIs cannot mutate native requests. Missing/settled
requests remain explicitly settled. Native write failure returns 503 and retains
pending state. The shared client foundation reads exact request/original-owner
matches and retains typed drafts in one modal-scoped Cubit. Only explicit defaults
initialize answers; clearing an optional answer omits it without restoring its
default. Empty text, false, zero and opaque choices remain distinct. Raw numeric
input survives validation errors; missing required or invalid numeric drafts never
reach transport. Native field constraints remain authoritative. Unknown schema or
text-format variants block submission while explicit negative choices remain usable.
Validation/transport failure preserves drafts; disconnect or bridge replacement
retires controls while retaining visible drafts, and late replies cannot settle
the replacement connection. Closing the owner sends no native intent. Form API
responses use existing sensitive-body redaction while retaining typed error causes.
Current clients open a shared typed modal from the form marker on both shells.
Text/numeric editors keep their controllers, focus and selection through busy and
validation transitions. Boolean Yes/No choices distinguish an unanswered field
from false; single/multiple choices submit opaque IDs. Clear answer removes the
draft explicitly. Per-field error space stays reserved; large text scrolls and
status transitions honor reduced motion. Submission feedback stays pinned above
the scrolling fields, including failures after scrolling to the response buttons;
status changes preserve the reading position. Closing leaves the native request pending.
These layout/motion properties have widget coverage; native feel checks and the
user-deferred recording remain required by the final qualification matrix.
Accepted or authoritative settlement closes the observer through the existing
pending-list owner, which advances the next question even before a late HTTP reply.
Retired connections show the connection-changed explanation ahead of any retained
submission snapshot, with all editors read-only and response controls disabled.

Coverage includes `bridge/app/test/bridge/repositories/form_repository_test.dart`
with real JSON route round trips and concurrent reply/cancel ordering, existing
pending-interaction/permission/question regressions, Claude schema, pending-owner
and legacy-client fixtures, plus:
`shared/sesori_shared/test/models/pending_form_test.dart`, client
`pending_form_service_test.dart`, `session_forms_api_test.dart` and
`pending_form_cubit_test.dart`, shared `pending_form_modal_test.dart`, the mobile
form/URL settlement scheduler and desktop session composition. Failure signals
include defaults reappearing after
clearing, numeric text coercion, draft loss after validation, answer-bearing error
diagnostics and stale-connection replies advancing the active request.

## Session external actions

Neutral pending URL-action snapshot and reply codecs retain the original session
owner, optional display parent, explanatory text, destination, purpose and declared
choices. Accepting the native reply does not claim OAuth completion. Unknown
purpose/choice/result values remain explicit unknowns; destination-bearing snapshots
do not include their contents in generated presentation. Destinations remain
request-scoped and are excluded from future invalidation broadcasts.

Question snapshots and asked events carry an additive interaction marker. An
omitted marker remains an ordinary question for public v1.9.1 bridges. Marked
form/external notices can retain cancel-only, custom-disabled legacy projection;
exact released v1.9.1 snapshot and SSE question codecs tolerate these added fields.

Claude's existing pending-input owner retains native URL requests. Headless
`POST /session/external-actions` reads request-scoped destinations without starting
an inactive integration. `POST /external-action/reply` preserves native accept,
decline and cancel, validates the original owning session and runs through the
existing archive/operation boundary. A display parent cannot answer for a child.
Deleted and archived owners are hidden, including a child surfaced through a
display parent; settled requests are idempotent. Failed native writes
retain the pending request. Teardown sends native cancellation.

The pending-interaction service requires absolute HTTPS destinations with a host
and no user information before snapshot exposure or acceptance. Decline and cancel remain usable for an unsafe
destination. URLs never enter question broadcasts, replay or persistence.
Snapshot response-error bodies are redacted while retaining typed parse causes.
Legacy question replies accept only Cancel or rejection and send native `action: cancel`.
Current clients preserve the interaction marker through cold loading and open a
typed modal above the transcript. Browser launch requires an explicit tap and
displays only the HTTPS destination origin. Browser launch and native acceptance
are separate outcomes; neither confirms OAuth completion. Only declared known
choices are offered, with distinct accept, decline and cancel semantics. Unknown
purpose or unsafe destination cannot be opened or accepted; declared decline and
cancel responses remain available. Unknown interaction markers retain an explicit
cancel-only handoff. Form markers open the typed form modal described above.
After dismissal, the pending card retains neutral request wording and a Review
action. Typed cancellation does not emit ordinary-question analytics.

Closing the layer only disposes its observer. Reopening reads the current native
request. A disconnect or bridge replacement retires that modal's controls and
fences late reads, launches and reply results, even after reconnection. Native
settlement dismisses the layer through the existing pending-request owner and
advances to the next request even when SSE precedes the reply response. Late
results cannot repopulate the list. A failed read retains an explicit legacy
cancel path. A failed browser launch retains its request for retry; thrown launch
failures retain their original cause/stack, while false returns have a synthetic
failure. Submission failure does not imply cancellation or trigger automatic
resubmission. Status space stays fixed during changes; large text scrolls and
transitions respect reduced motion. Native presentation recording is deferred
at the user's request and remains part of final qualification.
Unsupported native forms receive a decline attempt and a session-attributed
warning through the existing desktop/mobile toast presenter. A successful native
write settles the request. A failed write is logged with the native request and
session IDs; the unsupported request is not retained or retried and may remain
unresolved until native teardown.

Coverage: `shared/sesori_shared/test/models/pending_external_action_test.dart`,
`shared/sesori_shared/test/models/sesori_sse_event_test.dart`,
`bridge/app/test/bridge/repositories/external_action_repository_test.dart`, the
Claude registry/stream-client/plugin tests, the core session-detail permission
tests, `client/module_core/test/api/session_external_actions_api_test.dart`,
`client/module_core/test/services/session_external_action_service_test.dart`,
`client/module_core/test/cubits/session_detail/session_external_action_cubit_test.dart`
and shared UI question/external-action modal tests. Native and mixed-peer qualification
remain in the active plan.
