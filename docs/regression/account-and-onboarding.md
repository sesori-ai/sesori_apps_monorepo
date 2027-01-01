# Account And Onboarding

## Capability

Signing into a Sesori account from the app, restoring or ending that session, and
the first-run guidance that reaches a working bridge: Sesori's home's
connect-a-computer onboarding and the bridge's standalone install/open-app prompt. No coding plugin
participates.

## Required Behavior

- The native launch screen on iOS and Android is the Halo field's plain colour
  (`#F5F7FB` light, `#030407` dark, following the system appearance) with no
  image or icon, so it hands over to the Flutter splash without a flash.
- The phone splash and sign-in, and the desktop sign-in's brand panel, sit on
  the Halo field with Sesori's ring resting, in light and dark. The splash and
  the desktop brand panel show "Sesori" and "Your agents, in one conversation";
  the phone sign-in shows
  "Welcome to Sesori", "Your computer's AI, / in your pocket." and says plainly
  that Sesori runs on the user's Mac, Linux or Windows computer with an AI tool
  they have, and that they connect it next. Text enters label → headline →
  body → actions; buttons take taps while still fading in. Reduced motion
  shows everything in place with the ring and field still, and screen readers
  skip the ring and field and hear the capitalised lines in plain case.
- Every sign-in option the build offers reaches an authenticated session; failure
  gives a typed recoverable reason, and leaving the app mid sign-in is not terminal.
- A failed sign-in is titled "Sign-in failed" on phone and desktop. One whose
  request never got an answer (no connection, or none within 35 seconds) says
  "Couldn't reach Sesori. Check your connection and try again."; an error answer
  from the server says "Please try again.", a wrong email or password "That email
  and password don't match.", and too many email tries in a minute "Too many
  tries. Wait a minute and try again."
- While a browser sign-in waits, a failed request to the login server is tried
  again until the sign-in's time is up. An app or desktop restarted in the
  meantime shows the same waiting sign-in again, without opening the browser,
  and finishes it once the page is confirmed.
- A browser sign-in waiting for the user can always be cancelled, on the phone
  and the desktop, and its page can be opened again. Cancel returns to idle at once, and a later confirmation of
  that browser page can never save tokens here; a sign-in started right after
  Cancel is unaffected. A browser that fails to open keeps the attempt waiting
  and says so instead of failing. A declined page fails as declined and a
  server-expired session ends as timed out.
- Email sign-in uses one shared form on every shell that offers it: it
  validates before submitting, shows a failure inline next to the fields, and
  marks no field with a required asterisk. Every shell shows the same message
  for each login failure reason, except a declined browser page, which the
  desktop words as a call to choose another way.
- Email sign-in in the terminal bridge says "Wrong email or password. Try again." and asks again, three tries in all;
  an address or password with the wrong form counts as wrong too. In a terminal, an account that has used the app
  before then reads "Open Sesori on your phone to continue."; a new account gets the QR code and the waiting line
  instead. When the first phone connects, both read "Connected. Continue on your phone, and keep this window open
  while you use Sesori.", once per run. The desktop app's bridge and one without a terminal print neither line.
- A person's terminal shows only text meant for them: the banner, sign-in, the running and phone lines, and warnings
  they can act on. Shutdown phases, catalog imports, "Authenticated as" and "Waiting for relay events..." go to
  `logs/bridge.log` in the data directory: at most two 5 MiB files, readable by the user only, secrets redacted. A
  failed start (wrong password three times, no network, a cancelled or unfinished browser sign-in, another running
  bridge) ends with one sentence that says what to do and "Details: <path>", without a stack trace; a cause the bridge
  doesn't know gets a general sentence. The file holds the typed cause and stack trace. A log file that can't be
  written never stops the bridge: one line says so, once, and the hint then names `--log-level debug`. Ctrl+C in a
  running bridge prints nothing.
- A browser sign-in started in the terminal waits as long as the login server says it is valid. A failed request in
  that time is tried again and doesn't end it.
- Ctrl+C at a sign-in question (method, email, password) or at the question whether to stop or replace a running bridge
  ends the program right away without a message and with the terminal's echo on. The text after a hidden password starts
  on its own line.
- After about five minutes without reaching Sesori, a person's terminal prints "Can't reach Sesori. Still trying." with
  the details path, once, and "Connected to Sesori again." when it is back. Shorter breaks and time asleep print nothing.
- The desktop app's bridge, a service, redirected output and an explicit `--log-level` keep the log on stderr and write
  no file. The desktop upgrade checks in `.github/scripts` read "Authenticated as " and "Waiting for relay events..."
  from the desktop bridge's output.
- The desktop offers GitHub, Apple and Google through the browser and email
  inline, above a legal line whose Terms of Use and Privacy Policy links open in
  the browser. From 820 points wide a brand panel sits beside the sign-in column;
  narrower, it folds away and the logo tops the column, which keeps what was
  typed across the change and scrolls at the 560×480 minimum. While a provider
  starts, its button spins and the other options are disabled. Switching between
  the providers and the email form clears a pending failure, so a provider
  failure never shows inside the form and an email failure never outlives it.
- On the desktop, a waiting browser sign-in replaces the options with a card
  that names the provider and the device the page will ask to confirm, and
  counts down to the link's expiry. Open again reopens the same link without
  restarting the countdown. Copy link copies it with an informational
  confirmation, and finishing it in any browser signs in this app. Cancel and
  choose another way returns to the options. When the browser fails to open, the
  card offers Copy link and Try again instead. An expired link, a declined page
  or another failure shows its notice in place of the "Sign in" heading, above
  the re-enabled options, which stay put as it appears and clears.
- The desktop marks the method this device last signed in with: a "Last used"
  chip on that provider's button, or a quiet marker on the email link. Only the
  provider key is stored, on this device, and it survives logout. Signing in
  brings the desktop window forward; a startup restore never does, so a
  `--hidden` launch with a restored session stays hidden.
- Startup routing uses local session state only, with no network work at splash.
- Startup never waits forever. If the work before the first frame has not
  finished within 15 seconds, or fails, the client shows "Sesori couldn't finish
  starting." with Retry instead of keeping the native splash. After a timeout,
  Retry keeps waiting on the same attempt, so storage migration never runs
  twice. After a failure, Retry resets dependency setup and starts again. A
  splash session check that takes over 10 seconds shows the same message on
  the splash. Its Retry starts a fresh native key read instead of waiting on
  the stalled one. These cases are reported to Crashlytics as non-fatal.
- Client tokens are encrypted rows in shared persistence with an OS-protected
  master; auth owns runtime mutations. Tokens refresh before expiry and are
  cleared on logout; the connection follows logout. Logout also drops every
  unsent composer draft (text, images, files and a staged command), so the
  next account's composers open empty. Startup reads stored tokens
  once before deciding whether validation or a fresh login is needed. Logout
  fences in-flight login, refresh, and restore results, so none can re-save
  credentials or emit authenticated after local sign-out. The auth server's
  definitive `/auth/refresh` 401 invalid/revoked response clears persisted
  tokens and user data before emitting unauthenticated and keeps only the
  account's id until the next sign-in, which can so tell whether it is the same
  account; non-definitive 4xx,
  transport, and other server failures leave credentials intact. When the relay
  refuses the access token (4001/4002), the app asks for a new one once even if
  the old one still looks valid, so an account that ended elsewhere signs out
  within seconds, or on return when the app was in the background. Any sign-out
  closes every open page, sheet and dialog and shows the sign-in screen, on the
  phone and on the desktop. When the session ended by itself, what the user had
  not sent waits for them: chat text with its images and files, a question
  page's picks and texts, a To-do's note and messages still queued. It is there
  after the same account signs in again and never shown to another account, also
  when the app was restarted in between (images and files only without a
  restart) or closed right as the other account signed in. Text on the New
  Session page, a secret answer, a staged command and words not yet written out from
  a recording are gone. A terminal bridge then stops with "You're signed out
  of Sesori. Run `sesori-bridge` again to sign in." Standalone
  bridge logout remains clean and idempotent when tokens are
  already absent or the saved authentication session has expired. A bridge token
  file that does not hold both tokens and a known last provider, including one
  written before the provider was saved, is cleared and asks for a fresh login
  instead of failing startup. Non-sandboxed
  macOS desktop builds protect the master through flutter_secure_storage's classic
  Keychain mode, without a provisioned Data Protection Keychain access group.
  Android plugin-level destructive reset stays disabled.
- A standalone (command-line) `sesori-bridge` on macOS without Full Disk Access tells its user once it is signed
  in, naming who needs the grant: "your terminal app" (stdin and stdout are TTYs), "Remote Login
  (sshd-keygen-wrapper)" (`SSH_CONNECTION`, `SSH_CLIENT` or `SSH_TTY` is set, with or without a TTY) or
  "sesori-bridge (~/.local/share/sesori/bin/sesori-bridge)" (no terminal).
  - Right after an interactive login in that run (a fresh browser or email login, never stored or refreshed tokens)
    with a terminal attached, it prints "Full Disk Access is off for ‹subject›.", "Without it, macOS stops agents at
    folder prompts you can't answer from your phone.", the steps, and asks "Open System Settings now? [y/N]". Below
    macOS 27.3, or when the version can't be read, the steps are "Turn it on in ‹settings path› (not in the list?
    press + and choose it), then ‹restart›."; from 27.3, "In ‹settings path›, press + and choose ‹subject›, then
    "Bypass System Protections" (the red warning is normal). Then ‹restart›." Only y or yes opens Privacy & Security ›
    Full Disk Access; Enter, any other answer and EOF go on. The settings path is "System Settings › Privacy &
    Security › Full Disk Access", and the restart is "reopen the terminal and sesori-bridge".
  - Over SSH, after a fresh interactive login with a TTY, on every macOS version it prints the same first two lines,
    then "Turn it on in ‹settings path›, then ‹restart›." with the path "System Settings › General › Sharing › Remote
    Login › Allow full disk access for remote users" and "start sesori-bridge again", but asks nothing and opens
    nothing: the pane would open on a screen the user can't see.
  - Ctrl+C or SIGTERM at the question stops the bridge at once, without Enter; a y typed as shutdown starts opens
    nothing, and a start already being stopped skips the question.
  - Every other start without access prints one line and never waits: "Full Disk Access is off for ‹subject›: agents
    may wait at macOS prompts. ‹steps›." The steps are "Turn it on (or add it with +) in ‹settings path›." below macOS
    27.3, "Add it with +, then "Bypass System Protections", in ‹settings path›." from 27.3, and "Turn it on in
    ‹settings path›." for Remote Login on every version. That covers stored or refreshed tokens, SSH without a TTY,
    and a bridge with no terminal.
  - Granted access, the desktop's supervised bridge (its own screen asks), Linux and Windows print nothing.
- Production mobile imports released native auth/OAuth state before restoration,
  preserving encodings and cleaning only successfully copied items after all
  copies commit. Failed import instead attempts scoped local reset and continues
  through normal logged-out startup, with cleanup errors logged. Persistent storage
  denial can still reject login writes. Development leaves that source untouched. See
  [client persistence](client-persistence.md) for the complete upgrade/restore matrix.
- Log out asks first on both apps; only its confirmation starts logout, and
  Cancel or dismissal leaves the session untouched. Once confirmed, Account
  keeps showing what it showed (account row, analytics switch, Log out spinner)
  until a successful logout leaves it; a failed logout brings it back to life
  and shows an error. A tap on a control that can't act (Log out while it
  runs, the analytics preference while signing out, loading or saving) shows a
  notice saying why. On the phone, removing this device's push registration
  holds logout for at most 5 seconds and never blocks later push work.
- The account row in Settings and on the Account page wraps the name and
  "Signed in with …" at large text sizes instead of cutting them.
- Account shows "Delete account" in red below Log out, on phone and desktop, only once the login server says it can
  delete the account; before that, and with an older server, there is no row. It opens one sheet that goes through
  these steps, with a transition between them:
  - "Delete account" says what is deleted, what stays on the computer and what is deleted afterwards.
  - "Sign in again" names the account and its provider. GitHub, Google and Apple confirm in the browser, Apple on an
    iPhone in Apple's own sheet, an email account with its password. While the browser waits, the button spins and
    Cancel still works; a confirmation after Cancel deletes nothing. Another account, or a wrong password, is said on
    red and asked again. A declined or expired page asks again without a message.
  - "Deleting account" has no close button. Closing the sheet by tapping beside it doesn't stop the deletion: while
    the Account page stays open, the row opens it again and a failure brings it back.
  - "Not deleted" offers Try again, which sends the same confirmation again or asks for a new one if that ran out.
    A request without an answer is first sent again by itself, four times in all. If none was answered, by the login
    server itself and not by a gateway or a Wi-Fi page, the sheet says "We couldn't reach Sesori" and "Your account may
    already be deleted. Try again to find out." instead. "Your account is still there." is only said when that is sure.
- After a deletion this device signs out like after Log out and also forgets the last sign-in provider, the analytics
  choice and the device key; the desktop turns its bridge off and forgets its registration, but not the record of
  another account. If the session then ends by itself, on Try again or later while the app runs, the account counts as deleted. The
  sign-in screen says "Account deleted" for six seconds. On the phone it starts below the note, so the ring stays
  visible, and moves back up; the desktop shows its usual alert. If Apple didn't confirm that Sesori's access was
  removed, the note says so and stays until the user closes it, signs in or, on the desktop, another alert replaces it. It never shows at a later sign-out.
- Mobile Settings runs Account, Bridge, Preferences, Appearance, Support,
  Legal. Bridge opens with the current computer's entry (platform,
  name, presence), in a card of its own under the caption, as on desktop, above
  the computer-scoped card, which leads with Harnesses; Preferences holds Notifications and Default
  input. The entry opens the same computer menu as Sesori's home, ending in "Manage
  computers…" ([multi-computer](multi-computer.md)), and picking another
  computer lands on Sesori's home there; picking the current one only closes the
  menu. The entry and its card appear only once the computer list names the
  current computer, and grow in without a jump (with reduced motion they appear
  at once); no empty card shows while it loads. The whole card, its edges
  included, opens the menu.
  Offline, Harnesses and the YOLO row dim and do not respond to taps.
  The Legal section (shared with desktop's General tab) opens with the note "Sesori doesn't collect or store your
  session histories. The AI providers you choose process what your agents send them." above its rows.
- The "Why is this needed?" explainer's picture fades out into the sheet at its right and bottom edges, in light and dark
  mode; the laptop in it is never cut off hard.
- The "Why is this needed?" explainer's FAQ ends with "Does Sesori keep my session histories?", answered with
  the same two sentences plus "Our privacy policy lists who processes what." The "Can Sesori's servers read my
  chats?" answer ends with "The AI providers you choose process what your agents send them." These sentences are
  the locked 2.0 privacy wording: no in-app copy says "nothing leaves your computer", or anything implying that
  no readable data leaves the devices.
- The desktop Bridge settings tab shows the same entry above its description;
  switching closes the settings window and then switches. Its card leads with the
  same Harnesses row, which opens harness management inside the tab.
- Auth-server URLs behave identically with or without trailing slashes, and
  deadline expiry actively aborts registration and token-refresh transport,
  including response-body consumption.
- Shared client bodyless DELETE requests, including bridge removal and desktop
  logout unregistration, do not implicitly declare a JSON request body. Keep
  authorization and explicit content types intact, and retain JSON defaults for
  JSON-writing methods; an empty DELETE must not fail as malformed JSON.
- Bridge registration sends a host key, a salted SHA-256 of the operating
  system's machine identifier (never the raw identifier), so a reinstall on the
  same computer that lost its stored bridge id reuses that computer's existing
  entry instead of adding a duplicate. Without a readable identifier the bridge
  registers without a host key and logs the failure.
- Signed-in launch opens Sesori's home (`/sesori`) on both apps (see
  [Sesori home and first run](sesori-home-and-first-run.md)). With no computer ever registered it shows the
  connect-a-computer onboarding instead, under the header's computer and Settings buttons, with pull to reconnect; a
  registered computer that is offline shows its offline status inside Sesori's chat.
- With no bridge, the phone's home is the Halo connect screen: the Halo field behind it, the presence ring
  waiting, "Connect your computer" above the two-tone "Open Sesori on your computer.", "Signed in as ‹email›
  with ‹provider›" ("Signed in with ‹provider›" while the account has no email: an auth server that does not
  send it yet, or a user stored before it did), and "Listening for your computer". Sesori Desktop leads: the
  `sesori.com/desktop` address above "Send link to my computer" (share sheet) and "Copy link", both handing off
  `https://sesori.com/desktop/`, then "Email me the link", then one line sending Windows to the terminal command.
  "Email me the link" asks the auth server to email the link to the account's own address (at most 3 a day per
  account); the button waits while sending and every answer shows inline under it: "Email sent" naming the
  address the server used, "No email on your account" or "Daily limit reached" (each pointing to send or copy
  instead), or "Couldn't send the email" for a provider or network failure. Any other answer shows the same
  "Couldn't send" and is reported to failure reporting; only a sent email logs `desktop_link_emailed`. Then come
  "Why is this needed?", the install/start commands behind a collapsed "Prefer the terminal?" disclosure, and
  "Need help?" at the bottom; copy/share hand off the command unchanged. After about two minutes on the screen a
  quiet "Still waiting?" checklist appears last, below the terminal commands so it never moves them (Sesori open on the computer, the same account
  there, the computer online, pull down to check again). It goes away once the computer connects.
- When the computer connects, the same screen says so in place: the ring arrives, the field flares once, the
  label and headline turn to "Connected" and "Your computer is connected.", and "Listening for your computer" to
  "Connected", with one light haptic. About 1.6
  seconds later the home moves on to Sesori's first run or chat. Under reduced motion the ring and field hold
  still frames, the text changes without a cross-fade, and the hold still shows. The desktop's home instead
  offers supervised local bridge recovery (`DesktopDisconnectedStatus`) inside Sesori's chat.
- The signed-in account (`AuthUser`) carries an optional `email`, sent by newer auth servers on sign-in and
  `/auth/me` and stored with the user in the encrypted auth store. A user stored before it, or an older
  server's response, decodes with no email; `/auth/me` fills it in. Older apps and bridges ignore the key.
- With the target computer offline, the phone's home names the computer in the
  header's computer button label and in a
  "<name> is offline" heading when the name is known
  ("Bridge offline" otherwise), with when it was last seen when that is known, centred in Sesori's chat with Try
  again and How to start it. That sheet lists the account's other online computers to switch to,
  and then how to start that computer's bridge above quiet explainer, install and help links. The
  instruction follows the bridge's registered kind: Sesori Desktop gets "Open Sesori Desktop on <name>." with
  no command box (it puts no `sesori-bridge` on PATH); the command-line bridge gets "Make sure the Bridge is
  running" and the `sesori-bridge` box; an unknown kind (an older auth server, a bridge registered before
  kind existed, an unrecognised value, or no named computer) gets both, labelled "Sesori Desktop: open the
  app." and "Terminal:" over the box. The install link follows the kind too: Sesori Desktop gets
  "Reinstall Sesori Desktop", which opens the Sesori Desktop download card and no CLI installers; the
  command-line bridge gets "Install commands" with the CLI installers only; an unknown kind gets "Install
  options" with the download card above the CLI installers. The card's copy and share log the offline
  screen's surface, not onboarding's.
- Desktop first-run startup preferences and optional macOS file-access guidance follow the
  [cockpit contract](desktop-cockpit-shell.md) and [supervision contract](desktop-bridge-supervision.md).
  Dismissing guidance does not grant permission or block reaching Sesori's home.
- Copying install or start commands on onboarding or bridge-disconnected pages
  shows the informational "Command copied to clipboard" popup, not the success
  variant.
- An account that never registered a bridge parks offline silently; the
  bridge-offline banner is reserved for accounts that have one.
- A persisted registered-bridge read that completes after logout cannot restore
  the signed-out account's latch or leak it to the next account.
- The bridge prompt appears only once the bridge is locally ready to serve, never
  after a failed or cancelled start, and never for an account known to have the app.
- The prompt costs one immediate registration check and never polls; push
  registration and an unavailable status endpoint never gate relay readiness.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Signed-in launch restores the local session and reaches Sesori's home with no network work at splash; the macOS desktop restores a shared-store token using its classic-Keychain master; a bridge start reaches readiness. Client end to end plus headless bridge; no plugin. |
| L2 Routine | One provider through sign-in and logout on the release-target client platform, including an in-flight restore/refresh race and definitive refresh rejection, plus the prompt decision for marker-present, already-registered, and absent accounts. Client end to end plus headless bridge; no plugin. Automated: browser sign-in cancel, reopen, failed launch, pick-up after a restart, repeated requests, declined and expired outcomes, and last-method recording through logout in the auth manager and login cubit; the shared email form and the phone's waiting line; the desktop's layouts, handoff card, countdown, notices, stale-failure switches and "Last used" marker; the gate bringing the window forward only after a sign-in from the login screen; the splash's ring, name and tagline over the field in both themes, and its retry panel clearing them at 2× text; the sign-in intro's A2 copy, its label → headline → body entrance, reduced motion and plain-case label; the phone's no-bridge home leading with Sesori Desktop (its address above the buttons, the shared and copied `https://sesori.com/desktop/` link and their success-only analytics, "Email me the link" with each server answer through the real repository, service and cubit, its success-only `desktop_link_emailed` and the reported unknown answer, the Windows line) over the collapsed terminal-commands disclosure, its account line with and without an email, "Still waiting?" only after two minutes, and the arrival hold with its haptic before the next surface; `AuthUser` decoding with and without `email` (stored user, sign-in response, `/auth/me` in the app and the bridge); the bridge registration host key, hashed with its salt as lowercase hex, omitted from the request when no machine id is readable, and never carrying the raw machine id; and the phone offline screen's start instruction for a Sesori Desktop, CLI and unknown-kind computer (and no computer named) and its install disclosure per kind (the Sesori Desktop download card, the CLI installers, or the card above them, its link copy logged on the offline surface), with the bridge summary parsing a missing, null or unrecognised kind as unknown. |
| L3 Release | Every sign-in option on a headless iOS simulator and on the macOS desktop, the no-bridge and offline home states, and prompt ordering proved by a real client joining, completing key exchange, and issuing a request while the prompt shows. On the macOS desktop, also Cancel then another provider, Open again, Copy link finished in another browser, a declined page, expiry at five minutes, a browser that fails to open (launcher stubbed in a dev build), "Last used" after sign-out, the window coming forward, both layouts across 820 points and at 560×480, and dragging the window by its top band. On the headless iOS simulator, also the Halo splash, sign-in and connect screen in light, dark and reduced motion, the arrival when a computer signs in, "Still waiting?" after about two minutes, and "Email me the link" against a local auth server with a fake sender, including the daily limit. Client end to end plus relay integration; no plugin. |
| L4 Extended | Android native storage failure without an automatic data reset, a startup step or splash session check held past its deadline (local-only injected hang) reaching the retry screen and then the app through Retry, background/resume mid sign-in, unreachable or rejecting auth server, expiry refresh, logout while connected, logout during restore/login persistence, refresh rejection followed by relaunch, withheld push registration, delayed status check, second mobile platform including the shared email form and one browser provider. Windows and Linux desktops: Apple and one other provider through the browser, and Copy link; the folded layout on Windows, and Copy link without a working browser opener on Linux. Client end to end where the app observes it, headless where the bridge owns it. |
| L5 Full | Store builds: native Apple sign-in on a real device, email flow, legal and analytics-preference surfaces, marker rewrite after a fresh install, and the status-endpoint-unavailable path against an older auth deployment. Packaged or external; no plugin. |

## Exploration Guidance

Vary the provider, whether the account is new or already marked, whether app or
bridge is set up first, and where sign-in is interrupted. Vary copy versus share,
OS group, and install method. Prefer a fresh bridge data directory when testing
the prompt and a reused one when testing suppression. On the desktop, vary the
window width across 820 points, the method used last, whether the browser opens,
and how the wait goes: reopened, copied, confirmed, cancelled, declined or expired.

## Failure Signals

- The How to start it sheet telling a Sesori Desktop computer to run `sesori-bridge` or
  offering it the CLI installers, or a missing or unrecognised bridge kind failing the bridge list instead of
  reading as unknown.
- Splash doing network work, or routing a valid session to sign-in.
- The native launch screen showing an image, an icon or a colour other than the
  field's, or the splash or sign-in showing the 1.x landscape, logo or tagline, the ring or
  field moving under reduced motion, text entering out of order or replaying on
  rebuild, or a sign-in button ignoring a tap while it fades in.
- The splash's retry message overlapping the name or tagline in landscape or at
  large text sizes, or its Retry out of reach.
- Startup left on the native splash or the logo with no message, or a Retry
  that repeats the same stalled wait, replays a failure without restarting
  setup, or runs storage migration twice.
- A recoverable interruption surfacing as terminal, or a real failure as silent.
- The command-line bridge's Full Disk Access question waiting on a start without a fresh interactive login, without
  a terminal or over SSH, ignoring Ctrl+C, opening System Settings without an explicit y or yes, or naming the wrong app or path
  for how the bridge runs.
- A confirmed browser sign-in lost because the app was restarted or one request
  failed while it waited.
- A trapped browser sign-in: a wait without Cancel, a card still waiting after
  its link expired, a failed browser launch ending the attempt or leaving no link
  to copy, or options left disabled with nothing waiting.
- A cancelled attempt later signing in, or Cancel clearing a sign-in started
  after it.
- A declined page or expired link reported as a generic failure, a failure from
  one sign-in method showing under another, or the card naming a device other
  than the one the browser page asks to confirm.
- Tokens surviving logout, an in-flight login/refresh/restore re-saving tokens or
  emitting authenticated after logout, a malformed or non-2xx login response
  persisting tokens, a rejected refresh leaving credentials
  restorable after relaunch, a transport failure clearing a usable session, or
  macOS OAuth completion failing with a missing Keychain entitlement (`-34018`),
  or an Android storage error silently resetting credentials/preferences.
- Migration losing auth/OAuth fields, starting restoration before copy/cleanup
  completes, or presenting ordinary sign-in after a failed import.
- A delayed persisted registered-bridge read restoring the previous account's
  offline banner or recovery flow after logout.
- The prompt appearing before readiness, after a failed start, on an account that
  already has the app, or driving repeated status requests.
- Relay availability or key exchange waiting on push registration or the check.
- The bridge-offline banner alarming an account with no registered bridge.
- The connect screen jumping straight to the next screen when the computer connects, with no arrival or
  haptic, or holding the arrival forever; an arrival for a computer registered while still offline, or one
  that keeps saying "connected" after the connection dropped during the hold; "Still waiting?" showing before about two minutes; or a stored user
  without `email` failing to restore the session.
- "Email me the link" swallowing a tap (no answer after sending, or a second send while one is under way),
  naming an address other than the one the server returned, showing a refusal as sent, or logging
  `desktop_link_emailed` for a send that did not go out; an empty success body leaving the button spinning, or
  one with a blank address showing as sent; or the address or a response body reaching the logs or failure
  reporting (unknown answers are described by status and known error name only).
- Deleting the bridge id file and restarting the bridge adding a second entry
  for the same computer, or a registration body carrying the raw machine id.
- One tap on Log out signing the user out without the confirmation.
- Account changing while logout clears the session (the account row vanishing,
  the analytics switch turning off, "Loading preference…"), or a stalled push
  unregistration keeping the Log out spinner past its deadline.
- A Settings computer switch leaving Settings on top of the old computer's
  pages, the entry naming a computer other than the target, or the Bridge
  section jumping when the entry appears.
- The "Last used" marker on a method other than this device's last sign-in,
  gone after logout, or showing or storing anything beyond the provider, such as
  an email address or account name.
- A desktop sign-in leaving the window behind, or a startup restore showing a
  `--hidden` launch.
- Privacy copy in Settings or the explainer FAQ that differs from the locked sentences, or any copy saying
  "nothing leaves your computer".

## Known Limitations

- Readiness is local; the relay never acknowledges bridge auth, so a pass does not
  prove relay acceptance.
- The prompt's QR and link are account-generic and cannot prove pairing with one bridge.
- An app installed during a bridge run is marked only at a later start.
- Supervised desktop starts do not show the standalone bridge's install/open-app prompt.
- Cancel is local: the server keeps the pending sign-in until its five-minute
  expiry, and finishing it in the browser does not sign this app in.
- Once the provider has used a link, Open again shows an error page instead of
  the sign-in; Cancel starts over.
- "Last used" records only the method, so it cannot tell which account used it.
- Cloned machine images share a machine identifier, so a fresh install on a
  clone joins the original computer's entry and the two displace each other;
  containers without an identifier keep one entry per install.

## Sources

- Client auth, login, splash, registered-bridge, and home onboarding code
  (`client/app/lib/features/sesori/onboarding/`) and tests.
- Desktop sign-in: `client/desktop/lib/features/login/`, `AuthGateCubit`,
  `LastSignInStorage`, and `client/desktop/test/features/login/login_view_test.dart`.
- Bridge app-client onboarding service and runtime runner, plus their owning tests.
- Bridge registration: `bridge/app/lib/src/auth/machine_id_api.dart`,
  `bridge_registration_repository.dart`, and their tests.
- Plan: `.plan/completed/desktop-sign-in/PLAN.md` (decisions, approved copy, regression matrix).
- Halo splash and sign-in: `client/app/lib/features/splash/splash_screen.dart`,
  `client/app/lib/features/login/login_intro.dart`, `PregoStagger`, and
  `.plan/completed/first-run-halo/PLAN.md` (A2 copy).
- Halo connect screen: `onboarding_view.dart`, `connect_arrival_hold.dart` and
  `desktop_link_email_action.dart` in the onboarding folder, and
  `DesktopLinkEmailService`, `DesktopLinkEmailRepository` and
  `DesktopLinkEmailCubit` in `client/module_core`.
- Historical: `.plan/completed/bridge-ready-onboarding/`
