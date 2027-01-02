# Notifications

## Capability

The bridge turns session activity into push notifications so a mobile user away from the app learns that an agent asked
a question or requested permission. A finished turn never pushes. Mobile registers its device, honors
per-category preferences, renders foreground messages, and opens the right session on tap. Desktop never registers for
push: while the window is hidden or unfocused, it derives question and permission attention locally from its
authenticated relay stream and presents it through the desktop OS. Mobile provider delivery through Apple and Google is
external. Every mobile push's title and body travel in plaintext (for example a question's text, a To-do title, a scheduled task's name, a question page's or To-do's title, or a `notify_user`
notification's title, body and sender name) outside the end-to-end encrypted channel. The bridge sends every push to
Sesori's push service (the auth server) whatever the user's settings or devices; the server forwards each push that
passes its per-device filters to Apple or Google, even if it never reaches the phone (for example a stale token). The
in-app
explainer, `docs/SECURITY.md` and the store copy say so; a change to what a payload carries must keep them accurate.

## Required Behavior

- Mobile Settings places the Notifications entry first under Preferences, above Default input. Tapping it opens the
  existing notification settings page without changing notification preferences.
- The System section's switch reads Setup reminders and controls the `system_update` category, whose stored preference
  key is `systemUpdate`.
- Session notifications exist only for question-asked and permission-asked events. OpenCode 1.x's own
  update event sends none, and a bridge update shows in the app and terminal, never as a push.
  No session, 1.x or Sesori's, pushes when a turn finishes, and the app has no "Session messages" setting. Pushes an
  older bridge still sends under the retired `session_message` category decode as `unknown` in the app.
- A child prompt is attributed to its display (root) session. The bridge has no push cooldown: a rapid
  question or permission follow-up must still be sent, including after an answered permission or question and when child
  prompts share a root. Every notification for a session collapses to one identity derived identically by bridge,
  server, and client.
- Sesori's agents push no question or permission notification; questions and permissions in Sesori's own session
  still push.
- A permission push names only who asks and the kind of step, for every tool: "Claude Code wants to run a command. Open
  Sesori to see it.", "… wants to change a file …" or, when the kind isn't certain, "… wants to use a tool …". A request
  through Sesori's own tools names the agent and, unless it runs a command, says "… needs your approval …". Failure
  signal: a command, path, file name, description, server name or the harness's tool name in the push.
- A send failure is logged well enough to separate auth from transport failure and never fails the session flow that
  produced it.
- Bridge push maintenance runs every ten minutes and prunes roots idle for 30 minutes. A failing step is
  logged and does not stop the other steps. Each pass logs one debug summary line: the pruned-root count, the
  tracked sessions left, and the pass duration.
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
- Registration also sends the OS notification permission as `notificationPermission`: `granted` (iOS provisional
  counts as granted), `denied`, or `unknown` (not asked yet, or the read failed). The server keeps it per device to tell
  a send nobody can see from a delivered one. On every resume the app re-reads it and re-sends the registration when it
  changed or the last send is over 24 hours old, which also keeps the server's "last seen" for the device fresh. When
  the registration itself failed while signed in, the next resume retries that FID without asking FCM again. A resume
  while signed out or during logout sends nothing, and an FID retired at sign-out is never retried for the next
  sign-in.
- With the app open, a push shows one banner, the app's own, on Android and iOS alike. A push for the session or agent
  whose page is in front shows none: with a live connection to its computer, with no other page, sheet or dialog over
  it, and the app in focus. The same goes for Sesori's own chat on the home, such as its harness's question or
  permission request, while the Chat tab of that profile is in front. The sheet that asks that question or permission
  does not count as lying over it. Everything else shows the banner, also a push
  that names another computer or none, or one that arrives without a live connection. Foreground rendering needs the category enabled plus title and body; an
  unknown category and a preference read failure both default to enabled. Preferences are per account and cleared on
  account switch.
- The mobile notification settings page starts with a **Sesori** section: a **Questions and To-dos** row showing this
  device's inbox threshold, which opens a sheet with Off / Urgent only / High and urgent (marked Default) / Normal and
  above / All, then the **Alerts you asked for** (`agentRequested`) and **Urgent alerts**
  (`agentUrgent`) switches, both on by default. Picking a threshold closes the sheet, shows a spinner on the row until
  the server confirms, and then shows the confirmed choice; a failed write keeps the previous one. A threshold the app
  does not know (from a newer server) shows no choice. The settings response's retired `sessionMessage` is ignored.
- While the OS blocks Sesori's notifications, the settings page shows one notice above the Sesori section: "Notifications
  are off for Sesori" / "If you'd like alerts on this phone, you can turn them on in Settings." with **Open settings**,
  which opens the OS notification settings for Sesori. The page re-reads the permission when it opens and on every
  resume, so the notice leaves once the user allows notifications and comes back. The notice grows and fades in and
  out, so the preferences below slide instead of jumping. The preferences stay usable below it.
- The phone never asks for the OS notification permission at startup. It asks once, a second after the computer accepted
  a message the user sent in Sesori's chat. A small sheet, "Turn on notifications?" / "So I can tell you when I have a
  question or need your OK.", comes first. **Continue** is its only button (no close button), and the system prompt
  follows however the sheet closes. The sheet opens only with the Chat tab in front, nothing over home and an empty
  composer, all still true when that second is over; otherwise the next sent message is the next chance. A failed send
  never asks.
- Only someone who was never asked sees that sheet. A refusal in this or an earlier version, 1.x included, counts as
  asked on iOS and Android. Android 12 and older has no system prompt, so the sheet never shows there. After the answer
  a changed permission is sent to the server at once.
- A notification opened while unauthenticated defers until authentication, then routes to its session; viewing a
  session cancels its notifications. Both apps open the session page on top of Sesori's home (`/sesori`) through one
  shared routing function, so Back from it returns to Sesori's chat. A notification is one way into a 1.x session's
  page; links inside a transcript (handoffs, sub-agents) open session pages too.
  An open for the editable session already on top leaves that screen in place instead of reloading it, except right
  after a computer switch. Desktop retains an initial open only when `AuthSession` confirms that a locally
  valid session can be restored, and routes it only when its account binding matches the restored account. Missing or
  mismatched bindings and every open after an account-ending transition are discarded rather than inherited by a later
  login.
- A notification from the session behind Sesori's own chat, on mobile and desktop, never opens that session as a page:
  it opens the chat's profile and shows the Chat tab of Sesori's home, closing any page, menu or sheet over it. When
  that chat is already in front, also under the sheet of its own question or permission, the tap changes nothing, so
  answers already picked in the sheet stay. A tap that goes elsewhere, such as another profile's chat, closes that
  sheet; its unsent picks and typed words are back when the question is opened again, until it is settled, the app
  quits or the user signs out. After a
  cold start or a switch to another computer, a session notification waits for Sesori there to load before it opens, to
  tell its chat from other sessions; if it does not load within 10 seconds, or the app ends up on another computer
  meanwhile (mobile), the session's page opens. A newer tap always wins.
- A mobile session push carries the id of the computer it came from. Tapping one for another computer switches to it
  (the computer switch, reported with source `notification`), lands on Sesori's home, and then opens the session over
  it, which loads once the new computer's connection is up. This also holds for a tap that
  starts the closed app, whatever became of its first connection. A push for the current computer, or one without a
  computer id (from a
  v1.9.1 bridge, or sent while the bridge was not registered, such as between a revocation and its re-registration),
  opens on the current computer as before. A foreground push keeps its computer id in the local
  notification it renders.
- A 1.x scheduled run that can't start (not a v1.16 app's Run now, which answers in that app's alert) pushes the task
  name and a short reason under the AI-interaction category with event type `scheduled_task_run_failed` and the task
  id, collapsed per task.
  These pushes exist only while 1.x tasks still run, before Sesori is set up. See [Scheduled tasks](scheduled-tasks.md).
- A push that names no session, agent or Inbox item, such as a scheduled task's can't-start push, opens Sesori's
  home when tapped, from the foreground banner or the system tray. A push naming a 1.x session opens that session's
  page over Sesori's home.
- An agent notification push (`agent_requested` / `agent_urgent`, event type `agent_notification`) carries the sending
  agent's `agentId`; a tap opens that agent's page over Sesori's home, from the system tray or from the foreground
  banner (the local banner's payload keeps `agentId`). When the agent belongs to another profile on that computer, the
  app opens that profile first (it checks the open profile's agents, then the others'); if Sesori there does not load
  within 10 seconds, the page opens in the open profile. A session id in the same push wins over the agent. Sesori's own
  notification has no `agentId` and opens Sesori's home.
- A question or permission of Sesori's own chat pushes the title `Sesori · <profile>`, shortened like an Inbox item's,
  or `Sesori` when the profile can't be read. Its body is as in any chat. Every other chat's pushes keep the titles
  `Question requires input` and `Permission requested`.
- An approval To-do pushes only who asks and for what kind of thing, when it is filed: "<agent> wants to use a saved secret", "… wants to save a command's output as a secret",
  "… wants to set up an MCP server", "… wants to change how it replies on pull requests", or "… needs your approval" for
  a kind this bridge doesn't know. Its own title stays in the app. Failure signal: a secret's, server's or command's name
  in the push.
- When Sesori files a question page or To-do, at any priority, it pushes `Sesori · <profile>` and the item title
  (`Urgent: <item title>` for an urgent one) under the `sesori_inbox` category with event type `inbox_item`, no
  session and no task. It names the item (`inboxItemId`, `inboxItemKind`: `page` or `todo`) and its `profileId`. It is
  collapsed per announcement: two items both stay on screen, and an item announced again, because
  Sesori gave it back, gets a new numeric key made from its id and that time. The item's priority travels as the send
  body's top-level `priority`; the bridge never filters, and the auth server sends it only to devices whose inbox
  threshold (`off`, `urgent`, `high` by default, `normal`, `all`) lets that priority through. The send is fire and
  forget: the bridge ignores the server's `outcome`. Apps that predate the category or type
  decode them as `unknown`. The app shows an inbox push in the foreground without its own preference check, since the
  server already filtered it. See [Sesori MCP](sesori-mcp.md).
- A tap on an `inbox_item` push, from the system tray or the foreground banner, switches to its computer and profile
  when needed, closes the menus and sheets over the home, shows the Inbox tab and opens the item over it once the Inbox
  has loaded anew. Until then, also after a cold start or offline, the home and then the Inbox show their own spinner or
  Retry. A newer tap, another tab, profile or computer, or opening something else drops the item. One already in front
  stays as it is, with the note being written; one under another sheet or page, such as the report editor, opens again.
  A question page of another item stays open under the new one. While the profiles can't load, an item of a profile the
  app doesn't know yet waits for the next load instead of being called gone.
  - One that no longer waits opens read-only under a line: "This page is already answered.", "This page is already
    closed." (rejected or withdrawn), "This To-do is already closed.", "This approval is already answered." or "Sesori is
    already working on this.". It is also found among the older settled items not loaded yet.
  - A failed load with the Inbox already showing says "Couldn't load them from your computer." and opens nothing.
  - One that is gone, or whose profile is gone, leaves the Inbox under "This is no longer waiting in your Inbox.".
  - A push without `inboxItemId`, `inboxItemKind` or `profileId` (an older bridge or auth server), or with a kind the
    app doesn't know, opens Sesori's home.
- Once the user dealt with an item, the bridge takes its last announcement back with `POST /notifications/dismiss` and
  that announcement's key, also after a restart. Dealt with means answered, done, rejected, withdrawn, sent back or
  snoozed; reading it is not enough. A silent change by Sesori keeps the key. The auth server turns it into a silent push,
  with which the app clears that notification, open or in the background, and shows nothing; apps up to v2.0.3 ignore it.
  A failure is only logged, for an auth server without the route once. A notification sent before the bridge had these
  keys is not taken back.
- iOS can delay or drop a silent push, so the app also clears the notifications of the handled items an Inbox load
  brings: that of the filing and that of the last announcement (`notificationId`, which older bridges don't send). Each
  load clears only what is new since the one before; the first load after a connect clears them all again. Only the
  profile being viewed and the settled items of its first load are covered, and a notification from between the filing
  and the last announcement can stay. On Android the app's own banner of an item uses the number its push was sent
  under. iOS doesn't tell the app that number, so there it uses the filing's: with the app open, a late silent push for
  the filing can clear the banner of an item that came back, and the one for its return leaves it until the next load.
  The banner of a `notify_user` notification stays.
- Android folds several of the app's notifications into one entry, across profiles. A tap on the folded entry opens the
  Inbox of the profile of the newest one that names a profile, or of the open profile when none does, and removes none
  of them; a tap on a single row opens its own item.
  Dealt-with items leave the fold, the others stay, and the fold goes with the last one. This holds with the app open,
  in the background and closed. Before Android 12, a tap or swipe on the last notification can leave an empty Sesori
  entry, which goes when the app opens. Regrouping never rings again. Failure signal: the tap only opens the app or
  clears all notifications, a cleared one comes back, or an empty Sesori entry stays once the app is open.
- When something waits for Sesori itself for 10 minutes and its harness is ready, the phone gets one `agent_urgent` push,
  "Sesori isn't answering on <computer>", without a sender's name. The body says whether the harness doesn't start, an
  old process of it still runs, or it isn't responding, and never what waits. One per blocked stretch, also across a
  bridge restart; the next notice that reaches Sesori ends the stretch. Only a push that failed is tried again, 10
  minutes later. None while Sesori's turn runs or waits for the user, its allowance is used up, or its harness is signed
  out, turned off, outdated or not installed.
- While Sesori's harness fails before Sesori has a notice, as when it doesn't start, that notice is tried again 1, 3 and
  8 minutes after the first try, then every 30 minutes, and at once when the harness turns ready or a turn ends well.
  Notices behind it wait and start nothing themselves. One the harness may already have is never tried by the clock, so
  nothing arrives twice. An agent's notices are not tried by the clock either: Sesori is told about those.
- A Claude Code that doesn't start for a turn leaves one row, "Claude Code didn't start on this computer.", with the
  reason when it is an option that version doesn't know or no answer in time, and otherwise a pointer to the bridge log.
  What the process printed is never in the chat. The bridge's own further tries add no second row; a message from the
  user does.
- A `notify_user` notification pushes `<sender>: <title>` (the agent's name, or `Sesori`) and its body under the
  `agent_urgent` or `agent_requested` category with event type `agent_notification`, the sending agent's id (none for
  Sesori) and no session, collapsed per To-do. Unlike other pushes, the bridge waits for the send and reads the
  server's `outcome`: `sent` is delivered; `no_device`, `permission_denied`, `turned_off`, `inactive_devices` and
  `push_error` (also a failed request, no answer within 15 seconds, or an unknown outcome with no device notified) are
  not, and the tool says why.
- Low disk space: the bridge checks the free space on the volume holding the user's home folder at start and every 5
  minutes (`df -Pk` on macOS and Linux, PowerShell `PSDrive` on Windows). The low line is 5 GiB, or a tenth of a disk
  smaller than 50 GiB; the critical line is a fifth of the low line (1 GiB from 50 GiB up). Falling below the low line sends each live
  profile's orchestrator one after-turn notice; falling below the critical line sends one more, plus an urgent push as Sesori in
  the first orchestrator's profile, then kept as an urgent ordinary To-do on a best-effort basis (a full disk can fail
  the write; the push and notice still go out). Push and To-do share one id, so handling the To-do takes the notification back. That alert stays out of `notify_user`'s urgent cap, the critical notice
  says whether the push reached a device, and a push that failed to send is sent again at the next check. A fall straight past both lines sends only the
  critical one. Each warning goes out once per fall and re-arms only once free space is back a tenth of the low line above
  its line. Both notices let the orchestrator remove only build outputs and caches on its own; it asks the user, with a
  list and sizes, before removing a worktree or anything else.
  A fall with no orchestrator yet stays pending for the next check, and a queued notice is dropped when space
  recovered or the fall went critical before delivery. The state is not persisted, so a bridge started on a low disk
  warns again.
- Desktop attention listens directly to relay SSE without registering a push token. A permission-asked or
  question-asked event uses `displaySessionId` when present, resolves that session's title/project, and shows only while
  the desktop window is hidden or unfocused and the desktop-owned Settings → Notifications switch is enabled.
  Requests blocked by focus,
  preference, or restoring authentication remain pending and are reconsidered when that gate opens. A request already
  alerted about is not alerted again because the window lost focus, also after its notification was clicked. Requests are
  tracked independently under the display session: per-session native writes are serialized, a matching reply or
  rejection cancels the session-scoped notification only after its last outstanding request settles, and a resolved
  request cannot reappear after an in-flight title lookup. Opening one restores/focuses the window and routes to that
  session. The attention service owns logout's fence, native-write settlement, and cancel-all sequence before
  credentials are cleared; any other account-ending auth transition clears alerts and fences a newly authenticated
  account's writes until that cleanup finishes. The preference defaults enabled, persists under desktop application
  data, and disabling it clears already-delivered alerts.
- Desktop local content is limited to a title plus category-level permission/question copy. The title is the session's,
  or `Sesori · <profile>` for Sesori's own chat once Sesori on that computer has loaded. The hidden
  routing payload also carries session, project, and account identity so opens can be account-bound; none of that
  metadata is rendered. It never includes prompt, transcript, question, permission-description, or tool payload. The
  service subscribes before Linux initialization can emit launch callbacks and retries a transient initialization
  failure on a later eligible attention request. A failed title lookup or native notification operation is logged and
  cannot fail session work or desktop startup.
- Mobile payloads carry category, event type, session, project, computer (bridge id) and, for an agent notification,
  agent identity, and user-visible event content (for an agent notification, its title, body and sender name). Question
  bodies use backend text, permission bodies never do; update bodies may include the version. The bridge shortens every push title to
  200 and body to 500 characters with "...", the auth server's limits, so a long question still sends.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Not included because external notification delivery is not a product heartbeat. |
| L2 Routine | Bridge-push and desktop attention coverage detailed below. |
| L3 Release | Mobile client end to end on the release-target platform with a fake messaging source: FID registration including the device ID, a changed FID, logout, preference-gated foreground rendering, per-account persistence, notification-open routing including deferral and a switch to another computer, cancellation on open. Desktop automated coverage: hidden/unfocused local alert, click-to-focus/session navigation, resolve cancellation, toggle silence, logout isolation, and no push registration. |
| L4 Extended | Packaged or external on the release-target client platform: real background or terminated-app delivery, disabling a category on one device suppressing its remote delivery there while another device still receives it, a question from another production plugin, account switch and logout isolation, a child prompt opening its root, a tap on another computer's push opening that computer and its session, a tap on an Inbox push opening its item from the closed, background and open app, on Android the folded entry and its rows across two profiles, and on Android 11 no empty entry once the app is open. |
| L5 Full | Both mobile platforms end to end: OS permission denied then granted, collapse and replace across repeated notifications for one session, and long-run maintenance pruning under many sessions. |

L2 bridge-push coverage uses automated and headless bridge tests, a representative plugin, and a fake push client:
current event-to-payload content mapping, collapse identity, project attribution, the computer id, rapid
permission/question sends sharing a display session, no push for a finished turn, maintenance step isolation, and the
per-task can't-start push.

L2 desktop unit/widget coverage: focused/disabled suppression and resume, asked/resolved classification, title lookup,
category-only content, serialized multi-request writes and in-flight cancellation, initialization retry/Linux callback
ordering, persisted toggle, locally-restorable and account-bound open routing, account-ending cleanup, and service-owned
logout settle-before-cancel ordering.

L2 mobile settings coverage (module_core and widget tests): the settings record parses `inboxThreshold` (an unknown
value as `unknown`) and the agent toggles, the threshold patch sends its wire value, the cubit shows a pending threshold
write and keeps the previous value when it fails, and the screen's Sesori section toggles `agentUrgent` and saves a
picked threshold. Permission coverage: the Firebase status maps to `granted`/`denied`/`unknown`, registration sends the
permission read at that time (`unknown` when the read fails), a resume re-sends only a changed permission or a day-old
registration and nothing while signed out, the home's question shows once after an accepted message and never after a
failed send, in the first run, on another tab, under another page or while the user types again, every way of closing it leads to the system prompt, its answer re-sends the registration, and the
settings notice appears only while denied, calls Open settings, and
leaves after a resume with permission granted.

Native macOS L2 coverage starts and disposes the bundled observer without sleeping the machine. A separate deterministic
native-source child-process fixture checks early versus completed wake messages and forces disposal before the run loop
begins. The fixture must terminate successfully; a native join must never hang the bridge isolate during startup or shutdown.
The macOS release workflow signs every bundled dylib before the executable, then verifies each code signature again
from the extracted release archive before uploading it. Local ad-hoc signing checks archive integrity, not Developer ID
identity, timestamping, notarization, or managed-device library-validation policy.

## Exploration Guidance

Vary which event arrives first and how tightly events cluster: a question mid-turn, two sessions asking together, a
child prompt on a busy root. Vary app state, per-category preferences, and auth transitions around the tap. Use
benign question, permission, assistant, title, and project fixtures with a real
provider because current payload content leaves the encrypted channel.

## Failure Signals

- Native power-observer disposal hangs when shutdown races run-loop startup, or the bundled observer cannot register
  for public system-power callbacks.
- The system's notification prompt shows at startup, without Sesori's own question first, or a second time.
- **Continue** in the notifications question leads to no system prompt.
- Any session pushes when a turn finishes, or the app shows a "Session messages" setting.
- Notifications for one session do not collapse, a tap opens the wrong session or a child instead of its root, or a
  tap for the session already on screen reloads it.
- A tap on another computer's push opens the session on the current computer, fails to load it because the session
  screen started before the switch, or a push without a computer id switches computers.
- A rapid question or permission follow-up is not sent.
- Delivery continues after logout, or a new account receives the prior account's notifications. A mobile FID never
  reaches the server (a missing platform opt-in or APNs token), or an upgraded install receives each push twice through
  its old token and its FID. Desktop registers for push, alerts while focused or disabled, fails to reconsider
  still-pending attention after a gate opens, leaks request payload content, lets an older concurrent write replace
  newer attention, keeps or recreates a resolved alert, cancels while another display-session request remains pending,
  accepts a missing or mismatched account binding, carries alerts across an account-ending auth transition, loses a
  Linux launch callback during initialization, never retries a transient initialization failure, or fails to focus and
  open the display session when clicked.
- A push with the app open shows no banner or two, or a banner covers the chat it is about,
  Sesori's own chat included.
- A tap on a notification from Sesori's own chat opens the chat a second time as a session page, or leaves the Inbox
  or Pull requests tab in front.
- A tap on a notification closes the question or permission sheet it is about, or does nothing visible at all while
  another page is in front.
- A tap on an Inbox notification leaves the chat in front, opens another profile's Inbox, says an item is gone that
  waits, closes that item's own page or To-do, or opens an item after the user moved on.
- The end of a snooze sends a push.
- A handled Inbox item's notification stays after the Inbox loaded, that of an item still waiting disappears, or a
  silent push shows a banner.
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
  title, an update version, an agent notification's title, body and sender name, and a project identity that may be a
  local path. This
  is a known privacy limitation, not the desired target.
- Sesori's own notification carries no profile id, so a tap opens Sesori's home in the profile open on
  that computer, which may not be the one that sent it.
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
