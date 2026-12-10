# Notifications

## Capability

The bridge turns session activity into push notifications so a mobile user away from the app learns that an agent asked
a question, requested permission, finished a turn, or that a bridge update exists. Mobile registers its device, honors
per-category preferences, renders foreground messages, and opens the right session on tap. Desktop never registers for
push: while the window is hidden or unfocused, it derives question and permission attention locally from its
authenticated relay stream and presents it through the desktop OS. Mobile provider delivery through Apple and Google is
external. Every mobile push's title and body travel in plaintext (for example a question's text, a permission request's
description, a To-do title, a finished turn's preview, a scheduled task's name or an urgent item's title) through
Sesori's push service (the auth server) and Apple or Google, outside the end-to-end encrypted channel. The in-app
explainer, `docs/SECURITY.md` and the store copy say so; a change to what a payload carries must keep them accurate.

## Required Behavior

- Mobile Settings places the Notifications entry first under Preferences, above Default input. Tapping it opens the
  existing notification settings page without changing notification preferences.
- Immediate notifications exist only for question-asked, permission-asked, and installation-update events. Completion
  fires after a debounced busy-to-idle transition, is blocked while a question or permission is pending, and is
  suppressed for a user abort until the group is busy again. A Claude session
  with background sub-agents stays busy until the last one and its wake-up turn
  settle, so completion fires once for the whole span; a main-agent-only stop
  (`keep`) does not suppress the completion the kept sub-agents later earn,
  while a full stop does. A Codex root likewise defers idle and completion while
  any tracked child runs, then releases them once after the last child settles.
  Codex `keep` leaves retained descendants eligible for that later completion;
  full scoped stop suppresses the next completion for the root session group,
  including when the stopped scope is a named child.
- A child prompt is attributed to its display (root) session. Question and permission notifications bypass bridge
  cooldowns: a rapid follow-up must still be sent, including after an answered permission or question and when child
  prompts share a root. Completion notifications retain their 30-second per-session cooldown. Every notification for
  a session collapses to one identity derived identically by bridge, server, and client.
- Sesori's sessions push by role. Its agents never push: no completion and no immediate question or permission
  notification. Its orchestrator pushes a completion only when the user prompted it since its last turn ended (with a
  completion or a successful stop). Notices are not user prompts, so a turn notices alone started completes silently,
  and a notice steered into the user's turn does not take that turn's push away. Questions and permissions in the
  orchestrator session still push. Ordinary sessions are unchanged.
- A send failure is logged well enough to separate auth from transport failure and never fails the session flow that
  produced it.
- Bridge push maintenance runs every ten minutes and prunes roots idle for 30 minutes, stale message roles, and
  expired cooldown keys. A failing step is logged and does not stop the other steps. Each pass logs one debug summary
  line: the pruned-root count, the tracked sessions, message roles and cooldown keys left, and the pass duration.
- On macOS, public system-power callbacks suppress only connection-status pushes while a system-sleep episode has not
  produced a completed-wake callback (`kIOMessageSystemHasPoweredOn`, not `kIOMessageSystemWillPowerOn`). DarkWake never
  gates relay transport, requests, pings, reconnects, or plugin/session
  work. A full wake updates notification eligibility on the existing socket. A socket established while normally awake
  keeps its offline-notification eligibility when sleep suppression begins, while a socket established and disconnected
  wholly during DarkWake stays quiet; same-socket full wake promotes that DarkWake socket. Unsupported or failed
  detection keeps the conservative legacy debounce. A mobile device that restores E2E connectivity reports an observation
  for the computer it targets and suppresses only its own pending online push; another phone or desktop surface cannot
  suppress it. Repeated observations of the same ready connection are deduplicated.
- Connection-status pushes come from the auth server and name the computer: "<name> is online" or "<name> went
  offline" with "AI sessions there are paused.". Each computer's status push replaces only that computer's earlier one
  in the tray.
- Mobile push targets the Firebase Installation ID (FID), not an FCM registration token. The client asks FCM to register
  when authenticated and sends every FID FCM then reports, including registrations FCM starts itself, to the server,
  replacing a previously registered FID that changed. It removes the FID from the server before logout, restores
  registration if logout fails, and never re-registers while logout is in flight. Once signed out (logout or a rejected
  session) it unregisters from FCM and then deletes the Firebase Installation. Once that deletion succeeds, the next
  start gets a new FID and any row the server still holds for the old one (a logout DELETE that failed, or a rejection
  other than signing out everywhere, which deletes every row) can never deliver. An FID FCM reports while signed out is
  never sent to the server; on a signed-out cold start FCM may register the new FID by itself, which the server never
  stored. When the deletion fails the failure is logged and logout still completes (see Known Limitations). Deleting
  the installation also gives Remote Config and Crashlytics a new installation after each sign-out. FCM rejects FID
  registration unless the app opts in (`FirebaseMessagingInstallationIdEnabled` in the iOS Info.plist,
  `firebase_messaging_installation_id_enabled` in the Android manifest); the opt-in also disables the token API, so the
  app never sends a token. On iOS, registration waits up to five seconds for the APNs token first.
- Registration sends the same device ID the preferences are stored under, so the server can associate this FID with this
  device, suppress a disabled category before it reaches the delivery provider, and delete that device's older
  registration-token rows so an upgraded install does not receive each push twice. When the device ID cannot be read the
  FID is not registered at all, since a row without one could not replace the old token row: the failure is logged and
  the next FID report, login or launch retries.
- Foreground rendering needs the category enabled plus title and body; an unknown category and a preference read
  failure both default to enabled. Preferences are per account and cleared on account switch.
- A notification opened while unauthenticated defers until authentication, then routes to its session; viewing a
  session cancels its notifications. Both apps open the session page on top of Sesori's home (`/sesori`) through one
  shared routing function, so Back from it returns to Sesori's chat. A notification is one way into a 1.x session's
  page; links inside a transcript (handoffs, sub-agents) open session pages too.
  An open for the editable session already on top leaves that screen in place instead of reloading it, except right
  after a computer switch. Desktop retains an initial open only when `AuthSession` confirms that a locally
  valid session can be restored, and routes it only when its account binding matches the restored account. Missing or
  mismatched bindings and every open after an account-ending transition are discarded rather than inherited by a later
  login.
- A mobile session push carries the id of the computer it came from. Tapping one for another computer switches to it
  (the computer switch, reported with source `notification`), lands on Sesori's home, and then opens the session over
  it, which loads once the new computer's connection is up. A push for the current computer, or one without a
  computer id (from a
  v1.9.1 bridge, or sent while the bridge was not registered, such as between a revocation and its re-registration),
  opens on the current computer as before. A foreground push keeps its computer id in the local
  notification it renders.
- A 1.x scheduled run's completion push is suppressed until the user sends their own prompt into that session; each
  new run suppresses it again, and its question and permission pushes are unchanged. A scheduled run that can't start
  (not a v1.16 app's Run now, which answers in that app's alert) pushes the task name and a short reason under the
  session-message category with event type `scheduled_task_run_failed` and the task id, limited and collapsed per task.
  These pushes exist only while 1.x tasks still run, before Sesori is set up. See [Scheduled tasks](scheduled-tasks.md).
- A push that names no session, such as a scheduled task's can't-start push or an `inbox_urgent` one, opens Sesori's
  home when tapped, from the foreground banner or the system tray. A push naming a 1.x session opens that session's
  page over Sesori's home.
- When Sesori files an urgent question page or To-do, it pushes `Sesori · <profile>` and `Urgent: <item title>`
  under the AI-interaction category with event type `inbox_urgent`, no session and no task, collapsed per item so two
  urgent items both stay on screen. Lower priorities never push. A tap opens Sesori's home; apps that predate the type
  decode it as `unknown`. See [Sesori MCP](sesori-mcp.md).
- Desktop attention listens directly to relay SSE without registering a push token. A permission-asked or
  question-asked event uses `displaySessionId` when present, resolves that session's title/project, and shows only while
  the desktop window is hidden or unfocused and the desktop-owned Settings → Notifications switch is enabled.
  Requests blocked by focus,
  preference, or restoring authentication remain pending and are reconsidered when that gate opens. Requests are
  tracked independently under the display session: per-session native writes are serialized, a matching reply or
  rejection cancels the session-scoped notification only after its last outstanding request settles, and a resolved
  request cannot reappear after an in-flight title lookup. Opening one restores/focuses the window and routes to that
  session. The attention service owns logout's fence, native-write settlement, and cancel-all sequence before
  credentials are cleared; any other account-ending auth transition clears alerts and fences a newly authenticated
  account's writes until that cleanup finishes. The preference defaults enabled, persists under desktop application
  data, and disabling it clears already-delivered alerts.
- Desktop local content is limited to the session title plus category-level permission/question copy. The hidden
  routing payload also carries session, project, and account identity so opens can be account-bound; none of that
  metadata is rendered. It never includes prompt, transcript, question, permission-description, or tool payload. The
  service subscribes before Linux initialization can emit launch callbacks and retries a transient initialization
  failure on a later eligible attention request. A failed title lookup or native notification operation is logged and
  cannot fail session work or desktop startup.
- Mobile payloads carry category, event type, session, project, and computer (bridge id) identity, and user-visible
  event content. Question and
  permission bodies use backend text; update bodies may include the version; completion uses the bounded session title
  and up to ten whitespace-delimited words of the latest assistant text. The completion title is read from the stored
  session at send time, so a session whose in-memory push state was pruned for idleness or lost to a bridge restart
  still names itself; only a session with no stored title falls back to generic completion copy.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Not included because external notification delivery is not a product heartbeat. |
| L2 Routine | Bridge-push, Codex lifecycle, and desktop attention coverage detailed below. |
| L3 Release | Mobile client end to end on the release-target platform with a fake messaging source: FID registration including the device ID, a changed FID, logout, preference-gated foreground rendering, per-account persistence, notification-open routing including deferral and a switch to another computer, cancellation on open. Desktop automated coverage: hidden/unfocused local alert, click-to-focus/session navigation, resolve cancellation, toggle silence, logout isolation, and no push registration. |
| L4 Extended | Packaged or external on the release-target client platform: real background or terminated-app delivery, disabling a category on one device suppressing its remote delivery there while another device still receives it, completion from another production plugin, account switch and logout isolation, a child prompt opening its root, a tap on another computer's push opening that computer and its session. |
| L5 Full | Both mobile platforms end to end: OS permission denied then granted, collapse and replace across repeated notifications for one session, system-update notifications, and long-run maintenance pruning under many sessions. |

L2 bridge-push coverage uses automated and headless bridge tests, a representative plugin, and a fake push client:
current event-to-payload content mapping, collapse identity, project attribution, the computer id, completion debounce,
pending-interaction blocking, abort suppression, completion cooldowns, rapid permission/question sends sharing a display
session, maintenance step isolation, scheduled-run completion suppression lifted by a user prompt, and the per-task
can't-start push.

L2 Codex live write-path lifecycle coverage: the root stays busy while children run and emits one deferred idle after
the last child settles.

L2 desktop unit/widget coverage: focused/disabled suppression and resume, asked/resolved classification, title lookup,
category-only content, serialized multi-request writes and in-flight cancellation, initialization retry/Linux callback
ordering, persisted toggle, locally-restorable and account-bound open routing, account-ending cleanup, and service-owned
logout settle-before-cancel ordering.

Native macOS L2 coverage starts and disposes the bundled observer without sleeping the machine. A separate deterministic
native-source child-process fixture checks early versus completed wake messages and forces disposal before the run loop
begins. The fixture must terminate successfully; a native join must never hang the bridge isolate during startup or shutdown.
The macOS release workflow signs every bundled dylib before the executable, then verifies each code signature again
from the extracted release archive before uploading it. Local ad-hoc signing checks archive integrity, not Developer ID
identity, timestamping, notarization, or managed-device library-validation policy.

## Exploration Guidance

Vary which event arrives first and how tightly events cluster, since debounce, blocking, and rate limits interact: a
question mid-turn, an abort just before idle, two sessions completing together, a child prompt on a busy root. Vary
app state, per-category preferences, and auth transitions around the tap. Use
benign question, permission, assistant, title, and project fixtures with a real
provider because current payload content leaves the encrypted channel.

## Failure Signals

- Native power-observer disposal hangs when shutdown races run-loop startup, or the bundled observer cannot register
  for public system-power callbacks.
- A completion arrives while a question or permission is pending, or after a
  full abort; a Claude session with a running background sub-agent fires a
  completion before the sub-agent's wake-up turn settles, or fires twice; a
  main-agent-only stop suppresses the completion of the kept sub-agents; a
  Codex `keep` suppresses retained-child completion, a full scoped stop emits
  completion for cancelled work, or a Codex root completes while a tracked
  child still runs or completes twice when its deferred idle is released.
- Notifications for one session do not collapse, a tap opens the wrong session or a child instead of its root, or a
  tap for the session already on screen reloads it.
- A tap on another computer's push opens the session on the current computer, fails to load it because the session
  screen started before the switch, or a push without a computer id switches computers.
- A question or permission is suppressed by an earlier interaction or completion cooldown.
- Delivery continues after logout, or a new account receives the prior account's notifications. A mobile FID never
  reaches the server (a missing platform opt-in or APNs token), or an upgraded install receives each push twice through
  its old token and its FID. Desktop registers for push, alerts while focused or disabled, fails to reconsider
  still-pending attention after a gate opens, leaks request payload content, lets an older concurrent write replace
  newer attention, keeps or recreates a resolved alert, cancels while another display-session request remains pending,
  accepts a missing or mismatched account binding, carries alerts across an account-ending auth transition, loses a
  Linux launch callback during initialization, never retries a transient initialization failure, or fails to focus and
  open the display session when clicked.
- A disabled category renders in the foreground, an unknown category is dropped, or a send failure surfaces as a
  failed session action.
- Payload content or routing metadata differs from the current mapping.

## Known Limitations

- Deleting the Firebase Installation at sign-out needs the network. When it fails (offline), the old FID survives,
  FCM can register it again on a later start and, if the server still holds its row, that signed-out device receives
  the account's pushes until a sign-in on it moves the row or a push sent while it was unregistered prunes it. Delivery
  after a sign-out that happened online remains a failure signal.
- Provider delivery is external and best effort; a missing notification may be throttling or OS policy. Never record
  unobserved delivery as pass or claim a delivery rate.
- Grok owned-phone QA on 2026-09-12 backgrounded the app while a natural child
  completed. No OS banner or Notification Center item appeared, while relaunch
  showed new activity in product UI. Delivery was attempted but not observed;
  no provider, foreground, background, terminated-app, or open-routing pass is
  claimed. Final focused cold-history QA also backgrounded the app but did not
  reclassify notification delivery.
- DeepSeek final phone QA exercised scoped stop and pending-input sheets only;
  it did not exercise foreground, background, or terminated-app notifications,
  completion delivery, suppression, collapse, or open routing. No DeepSeek push
  pass is claimed.
- Current provider payloads can include question or permission text, a session
  title, an assistant-response prefix, an update version, and a project identity
  that may be a local path. The ten-word completion limit has no character bound
  for one long token. This is a known privacy limitation, not the desired target.
- Desktop attention alerts carry no computer id. One clicked after the desktop switched to another computer opens on
  the computer now viewed.
- Fakes cannot prove background or terminated-app handling, OS permission behavior, or collapse rendering.
- macOS DarkWake classification is best effort. Startup during an existing DarkWake and missed native callbacks remain
  unclassifiable. Real sleep, canceled sleep, maintenance wake, clamshell, and display-only sleep tests were not run on
  the development machine; transport remains independent even when notification classification is stale.

## Sources

`bridge/app/test/push/`, `shared/sesori_shared/test/notifications/`,
`shared/sesori_shared/test/models/notification_data_test.dart`, `client/module_core/test/services/`,
`client/module_core/test/routing/`, `client/app/test/core/platform/`, `client/module_desktop_core/test/services/`,
`client/desktop/test/core/platform/`, and `client/module_app_ui/test/platform/`; production code under
`bridge/app/lib/src/push/`, `client/module_core/lib/src/services/`, `client/module_core/lib/src/routing/`,
`client/module_desktop_core/lib/src/services/`, `client/desktop/lib/core/platform/`, and the shared
notification-route dispatcher in `client/module_app_ui/lib/src/platform/`. macOS notification policy: `bridge/app/native/macos_power_observer.c`,
`bridge/app/lib/src/repositories/system_power_event_repository.dart`,
`bridge/app/lib/src/api/macos_system_power_observer_api.dart`,
`bridge/app/lib/src/services/connection_notification_policy_service.dart`, `bridge/app/test/repositories/`,
`bridge/app/test/api/macos_system_power_observer_native_test.dart`,
`bridge/app/test/native/`, and `bridge/app/test/services/connection_notification_policy_service_test.dart`.
Device observation: `client/module_core/lib/src/api/connection_notification_observation_api.dart`,
`client/module_core/lib/src/repositories/connection_notification_observation_repository.dart`, and
`client/module_core/test/capabilities/server_connection/connection_service_sse_test.dart`.
`docs/SECURITY.md` carries the push disclosure.
