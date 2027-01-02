# Bridge Installation And Updates

## Capability

Getting the bridge onto a machine and keeping it current: the installers, the npm
bootstrap, the managed install, the release track, self update with its startup
reconciliation, periodic check, in-place apply, and explicit update command, and the
client's update steps shown wherever a feature needs a newer bridge.

## Required Behavior

- Internal releases check main hourly at `:45` UTC and build one immutable commit
  across TestFlight, Play internal, and bridge archives. They are triggered by Alex's
  Google Cloud Scheduler job `sesori-internal-release` in project `sesori-ai`, location
  `europe-west1` ([Scheduler console](https://console.cloud.google.com/cloudscheduler?project=sesori-ai)),
  through a private Cloud Run dispatcher and repository-limited GitHub App. Released or
  already-attempted commits skip before store queries. Desktop joins the product cycle:
  desktop-only changes qualify, while unrelated documentation batches skip. Product
  changes before an unrelated tip commit still qualify. A rolling `internal-release-attempt`
  tag is written before version validation or builds, preventing automatic retries after failure or cancellation.
  Manual GitHub dispatch from `main` with `automatic=false` can retry. Non-main dispatches fail before
  build-number queries or mobile uploads so the main-only macOS signing environment
  cannot leave partial store uploads. Release tags, serialized release concurrency and
  mobile/bridge success requirements stay unchanged. Native macOS desktop builds share
  the resolved source/build, but their failure does not alter core finalization.
  Desktop assets attach afterward without replacing bridge archives,
  `checksums.txt`, tags, prerelease status or Latest. Explicit `bridge-only` remains CLI-only.
- A production `submit-release.yml` run waits for one `release-approval` before anything is
  sent, tagged or published, and asks nothing after it, also when failed jobs are rerun. The
  release goes live only with verified files and is then published to npm exactly once. A
  hand-started npm publish waits for its own approval; naming another run, version or commit
  never skips it. An older version can't be sent or published again by rerunning its old run.
- Bridge archives use `dart build cli` on six parallel native OS/architecture
  runners, retaining the executable and native libraries together. Every runner
  installs the standalone Dart SDK matching the checked-out source's Flutter pin
  in `.tool-versions`; bridge builds do not bootstrap Flutter or asdf. Workflow
  helper actions come from the workflow revision, including when production
  submissions rebuild an older source commit.
- The macOS CLI binary is signed as `sesori-bridge` with the hardened runtime and the
  helper's executable-memory entitlement; the desktop helper uses the same identifier,
  so both pass the keychain's release check and read each other's persistent secrets.
  The build then runs the hidden `secret-store-probe`, which targets only the keychain
  file passed as `--keychain` (CI's throwaway `build.keychain-db`), with prompts off:
  the archived binary writes an item, a copy signed as `bridge` must be refused
  (errSecInteractionNotAllowed or errSecAuthFailed) without writing anything, and a
  re-signed copy with the same identity and a different cdhash (asserted in the step)
  must read and delete it. Any failure fails the release. Older tags rebuilt for
  submission whose source has no probe command skip it with a warning. The first internal
  release after this change confirms it on users' keychains by keeping secrets saved by the
  release before it.
- Both Linux CLI archives get detached OpenPGP signatures through the main-only
  `linux-signing` environment after the native builds. Secrets are scoped to the signing
  step's runner environment and passed into its network-disabled container, with a pinned
  primary fingerprint and public-only verification. Internal/production releases include
  both `.tar.gz.asc` files and the public key; anonymous retrieval must match the signed
  archive and signature bytes.
  The one-off existing-release action preserves archive/checksum bytes and release
  metadata, refuses changed inputs/conflicting assets, and can retry a failed publishing
  job using its original signatures. Signing failure fails the Bridge build and blocks
  core release creation. Core release owners retain their existing replacement and
  promotion behavior; their later read-only delivery check never uploads or repairs assets.
  Installers/updaters still verify SHA-256, not OpenPGP. Partial delivery fails manual
  signature verification. Delivery verification does not stage, promote or roll back releases.
- TestFlight and Play internal notes list commit subjects since the nearest
  `v*` release tag on the build's first-parent history, newest first, and retain
  the build SHA. Failed attempts do not reset this range. With no release tag,
  notes cover all history; rebuilding an already-tagged commit shows its SHA only.
  Store checkouts include full history and tags. Notes keep complete entries
  within 4,000 characters for TestFlight and the existing conservative 400 for
  Play, ending with `+ X others` when entries are omitted (including an oversized
  first entry). Production store copy and GitHub's stable-release-based notes
  remain unchanged.
- Installers and the npm bootstrap produce the same managed install, expose the
  `sesori-bridge` launcher, and report the version; installers take the newest
  non-prerelease release carrying the platform archive and its basename-keyed checksum
  manifest, and verify artifacts before installing them. Both installer scripts use the
  canonical GitHub and GitHub API hosts and accept only exact `vX.Y.Z` stable tags when
  scanning releases; environment variables cannot redirect artifact downloads.
- When the terminal that ran `install.sh`, or `npx @sesori/bridge` on macOS and Linux, doesn't know `sesori-bridge`
  yet, the final box prints `~/.local/bin/sesori-bridge`, which works in that window, and says that `sesori-bridge` is
  enough in new ones. On Windows, `npx @sesori/bridge` asks for a new terminal window.
  When the PATH couldn't be saved, every installer says so and the box makes no promise about new terminals; on Windows
  it then prints the full path. The npm bootstrap reports the link only when it made it.
- `install.sh` run with a shell that can't read it (dash, zsh, macOS's `sh`) stops before anything is downloaded or
  changed, and names the command to run with bash.
- `install.ps1` pasted into a PowerShell window leaves it open after an error, so the error can be read; run with
  `-File` or `-Command` it ends with exit code 1.
- A command we print has its line to itself, with any note on the line above: an interactive zsh passes
  a trailing `# note` on as arguments, and the bridge then stops with a usage error.
- An interactive standalone `run` on a sufficiently wide terminal identifies the bridge
  with the installer wordmark and current version. It uses the shared color and Unicode
  capability rules plus a compact ASCII fallback, while supervised starts, redirected
  output, `--version`, and non-run subcommands stay banner-free.
- The npm package is bootstrap-only: it installs or refreshes the managed runtime and
  points at the managed launcher. Direct execution from an npm payload is unsupported,
  its removal leaves the managed install, and full uninstall is manual.
- Auto-update applies only to a managed install and is skipped for supervised runs, npm
  payloads, CI, and the opt-out. Startup and periodic cycles download and apply a newer
  release in place; the running process stays on its old code until the next start. Its
  track is stable by default, internal also takes pre-releases, and a change applies after restart.
  `config track` sets it on the host; for a bridge that updates itself, the app's bridge
  settings (phone and desktop) show it as "Internal builds" and save it through PATCH
  `/settings`. A bridge that does not update itself, or one older than the setting, leaves
  the track out of GET `/settings`, and the app shows no row. The row stays in place
  through a reload or dropped connection, and an unknown track is refused with a 400.
  Transient auto-update outages stay quiet and retry on the next cycle.
- Self-update archive extraction supplies an explicit two-minute per-command budget to the
  shared extractor, covering both member listing and extraction where separate. Traversal,
  symlink rejection and timeout diagnostics remain enforced before an update can be adopted.
- Applying happens in place under a cross-process lock with a durable attempt record and
  log, and can roll back; a failed rollback step is logged with its error and stack.
  Startup reconciliation is local and network-free, reports the
  prior attempt, and never fails startup. Residue sweeping is best-effort: lock
  contention skips it, deletion failure is observable, and a later launch retries.
- `npx @sesori/bridge` replaces only the runtime's own entries in the install root (`bin`, `lib` and the manifest):
  on a first install, an update and `--force`. Everything else there stays untouched, also files the installer doesn't
  know, because the bridge keeps its sign-in and database in the same folder. A failed swap puts the old runtime back,
  and the next run repairs one that was killed halfway.
- The update command moves to the newest release on the track and exits, with force
  reinstalling the current version and able to return an internal build to stable.
  A transient or real manual failure returns immediately with reinstall guidance.
- Every client notice that the connected bridge is too old for a feature offers one
  shared "Update Sesori Bridge" sheet (phone bottom sheet, desktop dialog) over the
  current screen: run `sesori-bridge update`, stop with Ctrl+C and start
  `sesori-bridge` again, and an always-visible reinstall fallback (shell installers,
  `npx`/`bunx @sesori/bridge`) for bridges that predate the update command. Every
  command has a copy button that briefly turns into a check. Entry points: the
  session's old-bridge notice (in place of Harness Settings; blocked harnesses keep
  Harness Settings), the YOLO settings row, the Harnesses screen, a harness
  login refused as unsupported, the new-folder
  alert, and the session menu's auto-continuation entry.
- The bridge reports its kind in `/global/health` as `bridgeKind`: `desktop` when
  Sesori Desktop supervises it (`--control-url`), otherwise `cli`. A missing or
  unrecognised value means `cli`. The app reads it on every fresh connect and on the
  first resumed connect after a cold launch, and keeps the last reported kind through
  reconnecting, lost and bridge-offline states. When that kind is `desktop`, the same
  entry points open "Update Sesori Desktop" instead, matching Desktop's manual update:
  download the latest from a copyable `sesori.com/desktop`, Quit Sesori Desktop
  (closing the window may not quit it), install the new version and reopen it, with
  no terminal commands. The CLI steps show for a `cli` bridge, and before any bridge
  has reported health or after an explicit disconnect or sign-out.
- A client connected to a Desktop-supervised bridge on another computer can restart
  Sesori Desktop into an update Desktop has already downloaded and verified. The client
  never names a version or a URL, and Desktop restarts only while that update is still
  ready and its controls aren't locked.
  - While an update is ready, the Bridge settings section's first row says "Sesori
    Desktop <version> is ready" under **Restart to update**. Internal builds show the
    build number, as on Desktop. The phone's Settings gear, or the chat header's three
    dots and their Settings row, show a small muted dot. The row appears and leaves with an animation.
  - No row appears for a `cli` bridge, for a bridge or Desktop too old to report it
    (`GET /desktop-update` answers 404), or for the Desktop surface's own local bridge,
    which keeps Desktop's own update row. The row stays, dimmed, while the connection is
    reconnecting or offline, and clears when the client changes computer or disconnects.
  - Tapping the row shows it busy while the computer says what a restart stops
    (`GET /restart-impact`, at most 5 seconds). When nothing would be lost, the restart
    starts at once, without a sheet; a running agent turn is no loss. Otherwise a sheet
    lists what stops as it was at the tap, with **Restart now**, **Restart when idle**
    and **Cancel**. With a restart already scheduled the sheet always opens.
    - One line each, only for what there is, in this order: background commands (at most two
      by name, then "and 3 more"), sub-agents and whether their agents may resume them, chats in the
      middle of a turn that aren't Sesori's agents ("1 older chat stops before it has finished."),
      requests waiting for an answer, secrets kept only until a restart, running scheduled jobs,
      and the working tools whose commands Sesori can't see. The last line says Sesori's agents
      go on by themselves, or repeat the step they were in while one is mid-turn.
    - A computer too old to say, that doesn't answer in time, or with a running harness that
      didn't say what it runs, gets the sheet with "Commands that are still running may stop."
    - Failure signal: a restart without a sheet while a background command runs; an answer that
      arrives after switching computers opening a sheet or restarting anything.
    - **Restart now** asks Desktop to restart at once. The row's title then eases from
      **Restart to update** to "Restarting to update", and the row's height stays. If the
      restart fails, **Restart to update** comes back. The subtitle names each
      stage: "Stopping 2 agents and 2 commands…" while the bridge is still connected (agents
      count down live, the commands are those the restart question counted; either is left out
      at 0, and "Restarting Sesori Desktop…" shows with neither; the title line and Settings
      of the restarting computer count the same way, without commands when another client asked),
      "Installing <version> and
      restarting…" while it is offline, "Reconnecting…" once it is back until the offer
      reloads. Then the title alone, "Updated to <version>", stands next to a check mark for 10 seconds before the row
      goes. A Desktop that comes back still offering the same update shows it as ready
      again. If the computer never goes (Desktop dropped the restart, for example on a
      locked Mac), the row gives up stopping after 60 seconds, or at once when the offer
      changes to anything but the update it restarts into, and offers the update again. It
      then says "Sesori Desktop didn't restart. Try again, or restart it on <computer>."
      until the next try, until that computer's bridge goes offline or until Desktop no longer
      offers that update. A later update never shows it.
    - While that restart keeps the bridge offline, and while the app reconnects to it, the
      connection banner says "<computer> is restarting to update" (loading) instead of
      "Bridge disconnected" or "Reconnecting", so Settings never shows "Connect to a bridge to
      change these settings." mid-restart. It clears once the computer is back. After 60 seconds
      without the new version it turns into a warning, "This is taking longer than usual",
      with "If Sesori Desktop doesn't come back, open it on <computer>." After 5 minutes it says
      "<computer> hasn't come back since the restart" with "The app can't see why from here.
      Open Sesori Desktop on <computer> to check." (for a command-line bridge: "Check the
      bridge on <computer>."). No text names a cause, which the app can't know. Other
      disconnects, and a Restart now another client asked for, still show "Bridge disconnected".
    - The restart stays known while the app is closed. An app the system ended meanwhile shows
      the same three steps on its waiting page instead of "<computer> is offline", by the time
      since the restart was accepted. It is forgotten once the computer connects, on sign-out,
      on a switch to another computer, and reads as an ordinary offline computer when that
      computer was last seen more than 2 minutes after the restart started.
    - **Restart when idle** waits until a restart loses nothing: no background command, no
      sub-agent, waiting request, scheduled job or unrelated chat turn that the restart would
      stop. Turns of Sesori and its agents don't hold it up, since they go on afterwards, and
      neither do secrets kept only until a restart, which
      would hold it up for good. A tool that can't tell about its commands (Cursor, for example)
      must also be quiet for 15 minutes, counted from the request or from its last work.
      With nothing in the way it restarts as soon as the bridge has recorded that the last turns
      ended, or after 5 seconds without that record. Failure signal: a chat that finished before
      the restart shows "Interrupted". The bridge looks at the request, whenever a
      session starts or stops working, and every 15 seconds. A look that fails keeps waiting.
      It never stops a command by itself and never restarts after a maximum wait.
      The sheet promises only what the connected bridge does: "Restart when idle waits until nothing
      would be lost." A bridge before 2.0.4 waits for a fixed time instead, whatever is open, so its
      sheet says "Restart when idle waits until no session has run for 15 minutes." Failure signal:
      an older computer's sheet promises to wait for an open question or a scheduled job.
      Once nothing is in the way and the restart reaches Desktop, the bridge sends
      `desktopUpdate.restartStarted` before the offer reads ready again. Every client then
      walks the same stages as **Restart now** and shows the same banner, whichever client
      scheduled it. A drop before that event, or a send that fails, is an ordinary
      disconnect and never reads as a restart or as "Updated".
  - While a restart is pending, the row names what it waits for, such as "Waiting for npm run
    dev", "Waiting for 1 session to finish" or "Waiting for 15 quiet minutes in Cursor": the
    first of commands, sub-agents, requests, scheduled jobs, chats and quiet tools. A bridge that
    doesn't say gets "Restarts when idle". **Restart now** on the row, or a tap on it, opens the
    sheet with what stops, **Restart now**, **Cancel scheduled restart** and **Keep waiting**.
    Until the bridge has said what it waits for, the sheet says "Sesori Desktop restarts into 2.0.5
    once nothing would be lost."; for a bridge before 2.0.4, "once no session has run for 15 minutes."
    While a secret is kept only until a restart, that sheet and the one that offers **Restart when
    idle** say "It doesn't wait for secrets kept only until a restart."
    Above 1.5 times the text size the row shows a chevron instead of the button. Every client of
    that bridge sees the same pending state through `desktopUpdate.changed`.
  - On the computer itself, the question also counts the files attached to unsent messages in
    its open chats, those of messages still on their way included: "2 files you attached but
    haven't sent are removed. The text stays." Files alone are enough to ask, also when the
    bridge is off. **Restart when idle** is offered whenever the bridge would wait for something,
    a running chat or a tool that must be quiet first included, and that tool is named. With only
    files or secrets in the way, or the bridge off, it isn't offered, as it would restart at once.
    Failure signal: a chat runs beside the unsent files and the sheet offers only **Restart now**.
    Where it is offered or waits, the sheet says "It doesn't wait for files you haven't sent.",
    or with secrets too "It doesn't wait for secrets kept only until a restart or files you
    haven't sent."
    Another client's sheet can't know of them. Failure signal: attached files gone after a
    restart from that computer that didn't name them.
  - The pending request lives only in the bridge's memory. A bridge restart drops it,
    and the row returns to ready.
  - A request with no ready update answers 409, and the row refetches. A request that
    can't reach Desktop answers 503: the client shows an error and the row keeps its
    state.
  - The phone reports `desktop_restart_requested` with its timing once the bridge
    accepts the request.
- A client can check for, and install, the connected computer's update. Every bridge
  answers `GET /host-update` with its status and `POST /host-update/check`, which starts
  a check or joins the one running, with a bodiless 202. The status reaches clients
  only through that `GET` (on connect) and the `hostUpdate.changed` event, never from
  the POST, and the bridge emits `checking` as a check starts. No version, URL, path,
  track or `--force` crosses from the client.
  - The Bridge settings section's first row slot shows the **Updates** row whenever the
    Desktop restart row is hidden. The row is absent for the Desktop surface's own local
    bridge, which keeps Desktop's own rows. It keeps its state, dimmed, while reconnecting
    or offline, and resets when the client changes computer or disconnects. It changes
    height with an animation, except under reduced motion. Every state has a tap:

    | State | Subtitle | Tap |
    |---|---|---|
    | idle | "Check for updates" | starts a check |
    | checking, or the POST in flight | "Checking and installing…" with a spinner | toast "Already checking for updates" |
    | up to date | "Up to date" | checks again |
    | installed | "Sesori Bridge {version} installed · Restart the bridge on that computer to finish" | opens the restart-only sheet |
    | installed, restartable (Linux systemd) | "Sesori Bridge {version} installed · Restart to update" | opens the restart confirmation |
    | system managed (Desktop DEB/RPM) | "Updates come through the system's software updates" | checks again |
    | needs action on the computer (Desktop on a Mac that needs a password) | "Installing this update needs a password on that Mac. Choose Check for updates in Sesori there." | checks again |
    | can't update (development build, not installed by the installer, npm package) | one sentence per reason | opens the manual update sheet |
    | failed | "Couldn't update: {detail}", with the detail selectable | checks again |
    | the status `GET` failed | "Couldn't load the update status. Tap to try again." | reloads the status |
    | bridge too old (`GET /host-update` answers 404) | "Update the bridge to check from here" | opens the manual update sheet |
    | an unknown status or reason | "Couldn't read the update status", reported once per kind | opens the manual update sheet |
    | any state while offline | dimmed | toast "That computer is offline" |

    A POST that fails shows "Couldn't reach that computer. Try again." and keeps the
    state. A newer status always replaces a stale `GET` answer.
  - The restart-only sheet ("Restart Sesori Bridge") names the installed version and
    the computer, says sessions running there stop on restart, and shows the terminal
    step (Ctrl+C, then a copyable `sesori-bridge`) and the service step, with **Done**.
    It never offers `sesori-bridge update`, which would apply the same release again.
  - On a command-line bridge, a check is the background cycle run on request. It
    resolves releases fresh instead of from the 10-minute cache, shares a cycle already
    running (a cached cycle finishes first, then a fresh one runs unless it installed
    something), and ignores the `SESORI_NO_UPDATE` and CI suppressors, but never the
    managed-install gate. A pending install, from the background cycle, a client check
    or a terminal `sesori-bridge update` (read from the attempt record, or held in memory
    when that record couldn't be written), answers `installed` without running anything,
    so nothing re-applies over it. A background install reaches clients as `installed`
    too. Outcomes map one to one: no newer release is up to date; lock contention,
    a transient failure, shutdown mid-cycle and a real failure are each `failed` with
    their reason. An outcome lasts until the next check or a bridge restart.
  - Startup reconciliation runs on the managed, unsupervised install even under
    `SESORI_NO_UPDATE` or CI, since a client check can install there. The periodic
    cycle keeps its own gate.
  - Under Sesori Desktop the check runs Desktop's own check (see
    `desktop-bridge-supervision.md`). A ready update then shows the Desktop restart row
    instead of the Updates row.
  - Linux systemd restart: a command-line bridge whose environment has `INVOCATION_ID` or
    `NOTIFY_SOCKET` reads its unit from the unified cgroup line, which must end in that
    `.service`, and runs one `systemctl [--user] show`. It reports `installed` as
    restartable only when all of these hold: `MainPID` is the bridge itself,
    `RemainAfterExit=no`, exit status 0 is not in `RestartPreventExitStatus`, and
    `Restart=` is `always` or `on-success`. Every other known value answers no; an
    unknown `Restart=` or `RemainAfterExit=` value is logged as an error and answers no;
    a scope, a sub-cgroup, a missing unit or a failing `systemctl` (logged with its
    exit code and stderr) answers no. A supervised bridge never qualifies.
    - The restartable row asks what a restart stops and restarts at once when that is
      nothing, like the Sesori Desktop row above. Otherwise its sheet lists the same lines and
      says systemd starts the bridge again on the new version, with **Restart now** and
      **Cancel**. **Restart now** sends
      `POST /host-update/restart`, which answers 202 and exits the bridge with code 0
      a second later, so the 202 leaves first. A bridge that can't restart answers 409
      (or an older one 404) and the client shows "This bridge can't restart from here
      any more. Restart it on that computer."; any other failure shows "Couldn't
      restart the bridge. Try again."
    - macOS (launchd), Windows and terminal bridges keep the restart-only sheet.
- `GET /restart-impact` answers what a restart of the bridge would stop right now, for the two restart sheets above;
  a bridge older than it answers 404. It answers 503 when a running harness failed to say what it runs or which
  commands it has; one that is off, not installed, not signed in or still starting isn't asked, and one without a list
  of its commands (OpenCode 2, an old Codex) hasn't failed. It stops and changes nothing.
  - Background commands are counted, and at most two named in a short form: the program's name, plus a known
    harmless task ("flutter test") or the project script it runs ("npm run dev", "make release"). Nothing after
    that gets into a name, nor do variables, flags, headers, addresses and paths; `docker login` shows as
    "docker", and a command without a safe name is only counted. A command a turn waits for is left out.
  - Claude Code's come from its running tasks, also while its main agent works; Codex's from its own list of
    background commands, which can include one a working turn still polls. Pi and OpenCode 1 have none.
  - It counts running sub-agents and says whether all of them can be resumed (Claude Code and Codex; a
    working one-off task counts as one that can't), the other chats in the middle of a turn that aren't Sesori's or an
    agent's (nobody goes on with those; a side question isn't a turn and doesn't count), open approvals and questions, secrets kept only until a
    restart, and running duty scripts, at most two by name.
  - It says whether Sesori or one of its agents is mid-turn.
  - An OpenCode server the bridge attached to and OpenCode 2's shared one run on, so nothing of them is
    counted, except the shared one when systemd runs the bridge.
  - A harness that can't tell is listed only while one of its sessions works.
  - Failure signal: any part of a key or address in a name; a running background command missing from the count;
    the request failing because one harness doesn't answer.
- A restart a client asked a systemd-run command-line bridge for (**Restart now** in its
  updates sheet) gets the same banner while the bridge is offline, and after 60 seconds the
  warning "If the bridge doesn't come back, check it on <computer>." The banner clears once
  the bridge connects again.
  - Its Updates row walks the restart's stages and takes no taps until it ends:
    "Restarting Sesori Bridge…" while the bridge stops, "Starting Sesori Bridge <version>…"
    while it is offline, then "Reconnecting…". After 60 seconds any stage reads "This is
    taking longer than usual".
  - Once the bridge is connected again, the client reads `GET /global/health` fresh (a
    resumed connection can keep health from before the restart). Only a running version
    equal to the target shows "Updated to <version>" with a check mark for 10 seconds.
    Any other version, or a failed read, ends the restart without claiming success, and
    the row shows the bridge's status again.
  - A bridge that accepted the restart but stays connected for 60 seconds is taken to have
    never restarted: the row offers the update again, saying "The bridge didn't restart. Try
    again, or restart it on <computer>." until the next try, until the bridge goes offline or until it
    no longer offers that update, and the banner clears. A later update never shows it.
  - The row keeps its height through every stage, including at large text sizes. Screen
    readers hear only the visible line, and selecting the row on desktop copies only that
    line. The Desktop restart row behaves the same.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Not included. Distribution work is expensive and is not a per-run heartbeat. |
| L2 Routine | Update-skip policy and startup reconciliation on a non-managed run: a build-tree or opted-out bridge neither rewrites itself nor fails startup, and reconciliation is silent with no pending attempt, and its GET `/settings` carries no release track. Headless bridge; no plugin. Automated shared UI: the Internal builds row appears only for a reported track, toggles it, and keeps its place while an unreconciled save's retry reloads; the update sheet lists every command with a copy button and copies the update command, a desktop-kind bridge gets the Sesori Desktop steps with a copyable download link and no commands, and the session old-bridge notice, auto-continuation menu and settings rows open it. Desktop remote restart: automated bridge coverage of a restart when idle (each thing it waits for, at once with nothing to lose, the quiet window of a tool that can't tell, a failed look, cancel), a version change or clearing while pending, a sent restart returning to ready, and 409/503 mapping; automated client coverage of the hiding rules, the row kept while reconnecting, row and sheet states with the live running count, the gear dot, the error toast and the analytics event. Host updates: automated bridge coverage of every cycle outcome's status, the pending install answered without running, joining a running check, fresh resolution, the CI/opt-out override, the reconciliation gate, the Desktop result mapping and its timeout, and the systemd decision for every `Restart=` value, `RemainAfterExit`, `MainPID`, `RestartPreventExitStatus`, a failing `systemctl` and doubtful cgroups, plus the restart route's 202/409; automated client coverage of every row state and tap, the stale-`GET` ordering, the load-failure retry, the restart-only and restartable sheets and their toasts, and reduced-motion sizing; the systemd restart service's stages, its fresh-health check on both the target and the old version, a failed read, the abandon timeout and a switch; and both restart rows' sizing lines kept out of semantics and selection. Restart impact: automated bridge coverage of the counts, the short names with made-up keys left out, a harness that runs on, and one that can't answer. Unsent files: automated client coverage of the count over an open chat's composer and its in-flight messages with host files the bridge already holds left out, the files-only question that still asks while the bridge is off and does not offer **Restart when idle** then, that offer beside files for a running chat, a tool that must be quiet and a failed activity read, the older bridge's fixed-time sentence, and the sheet's wait line for files alone and for secrets and files together. |
| L3 Release | Release gates, artifacts, managed startup and automatic macOS signing. Packaged/external. Desktop remote restart: client end to end on the release-target iOS simulator against a source bridge supervised by a fake Desktop control peer: the ready row and gear dot, the sheet's running count, scheduling then cancelling, and Restart now reaching Desktop as `restart_to_update`. Host updates: on the release-target iOS simulator against a sandboxed bridge, a check from the row reaching up to date or installed, the restart-only sheet, the busy and offline toasts, and an older bridge's manual sheet. The installed, up-to-date and restart-only checks need the built CLI binary, its `lib/` and the managed manifest in the managed layout under the sandbox HOME (`.local/share/sesori/bin/sesori-bridge`, `.local/share/sesori/lib/`, `.local/share/sesori/.managed-runtime.json`), with the HOME given as its real path (`/private/tmp/...`, not `/tmp/...`, on macOS). A source run fails `managedInstallBlocker`, so it only reaches cannot-update and the manual steps sheet. `client/app/integration_test/host_update_sim_test.dart` drives each scenario; the Desktop ready and failed answers come from `bridge/app/tool/fake_desktop_control_peer.dart`, which refuses to run unless HOME is an `l3-sandbox.sh` HOME and its `--data-dir` and `--token-file` sit inside it. Give the test bridge a synthetic nickname so screenshots show no real computer name. Linux systemd restart: in a systemd container, the managed bridge under `Restart=always` and `Restart=on-success` reports restartable, and `POST /host-update/restart` brings it back on the new version; `RemainAfterExit=yes`, `RestartPreventExitStatus=0`, `Restart=no` and a bridge started by a shell (MainPID mismatch) report not restartable and answer 409. |
| L4 Extended | Interrupted or failed apply reconciled at a later start, including lock-contended and deletion-failed residue retained observably for another retry; rollback; refused checksum mismatch; unavailable release service staying quiet; track switch; periodic cycle applying in place and reporting pending activation; and an alternate bridge host. Packaged or external for the install; headless bridge for policy. |
| L5 Full | Both installers and the npm bootstrap on every supported platform and architecture, the npm fallback to the tagged release asset, an end-to-end upgrade from a prior release on both tracks, the update command including force, and the documented uninstall contract. Packaged or external. |

L3 release coverage includes scheduled-gate tests for batched changes,
tagged/attempted skips, failure suppression, main-only manual retries and marker-write
failure without store calls. Store-note tests cover release ranges, failed attempts,
immutable targets, Unicode and exact omission counts at both length limits. The release
artifact set and checksum manifest are complete and basename-keyed, and a managed
install reports the expected version and starts. The native signing probe must also
show approval-free `macos-signing` admission and valid x64/arm64 signatures from the
actual reusable bridge build. Linux signing coverage includes disposable-key tamper
refusal for both archives, protected main-only signing, and independent public verification
against the known primary fingerprint. Bootstrap must preserve existing release metadata
and archive/checksum digests. This does not qualify Linux desktop packages or their GUI.
Static workflow contracts remain L2 evidence and cannot
replace this packaged/external L3 proof.

## Exploration Guidance

Vary the entry path: hosted installer, local script, npm bootstrap. Vary the starting
state: no install, older managed install, same-version install, internal build returning
to stable. Vary the interruption point: during download, between staging and apply, or
after apply. Use a throwaway machine when mutating an install root.

## Failure Signals

- The Updates row shows no state change after a check, says up to date after a failed or
  cancelled check, re-applies over a pending install, or ignores a tap.
- A client check runs on a non-managed or supervised command-line bridge, or a cached answer
  hides a release published minutes earlier.
- The restart is offered for a systemd unit that would not start the bridge again, or the
  bridge exits before its 202 leaves.
- Store builds starting on every merge, repeated automatic uploads for the same
  attempted commit, an unrelated batch consuming uploads, or a relevant change
  hidden behind an unrelated tip commit being missed.
- A build starting before its attempt marker is persisted, a manual branch run
  moving main's marker, or an incomplete all-platform build being promoted as a release.
- Store notes showing only the tip commit of a batch, losing commits after a failed
  attempt, exceeding store limits, cutting entries mid-message, or reporting an
  incorrect omitted-commit count.
- Bridge SDK setup drifting from the checked-out source's pin, restoring Flutter
  for a Dart-only build, dropping a target, or archiving the executable without
  its native libraries.
- An installer selecting a pre-release, a release missing or mis-keying its manifest, or
  an artifact installed without verification.
- A printed command followed by a note on its line, or an installer reporting a PATH change or
  link it couldn't make.
- Auto-update running for a supervised run, npm payload, CI, or opted-out process, or a
  managed install never checking at all.
- The app offering Internal builds for a bridge that does not update itself, the row
  closing and reopening during a reload, or a saved track not taking effect at the next start.
- An apply without the lock, a swap leaving a mixed-version install, a failed rollback
  step going unlogged, residue becoming permanently untracked or an unsuccessful sweep
  going unreported, or reconciliation doing network work or failing startup.
- The npm package presenting itself as the long-lived runtime, its removal deleting the
  managed install, an auto-update transient reported as a hard failure, or a manual
  failure hidden instead of returned with guidance.
- An old-bridge notice without a way to the update steps, the session notice
  sending an old bridge to Harness Settings, a missing or collapsed reinstall fallback,
  or a copy button copying anything but its own command.

## Automatic macOS signing boundary

The reusable bridge release build consumes `macos-signing` environment credentials.
That environment admits only main-branch workflows and has no required reviewer or
wait timer: scheduled internal and production CLI build jobs must not acquire a new
manual approval. The one approval of a production release remains separate and unchanged.
TestFlight/Android credentials and build-number resolution do not move with these
macOS credentials. Production release source may still be checked out by the existing
validated `ref` input; dispatch the owning workflow from main. GitHub reusable-workflow
callers must use `secrets: inherit` for the called job to receive its selected environment's
secrets. The callers do not map macOS values, and the called workflow declares and uses
only the three CLI-signing names; review it as secret-bearing code.

The manual `verify-macos-signing.yml` route exercises the actual reusable six-target
build and both native macOS signing legs without mobile uploads, tags or publication.
Private desktop credential checks use `desktop-qualification.yml` mode
`macos-signing-preflight`. Environment admission without approval and successful native
signing are required cutover evidence; static workflow tests alone do not establish it.
Desktop publication must retain a separate human approval gate, never one on routine
CLI signing. Missing environment credentials, unexpected approval waits, or skipped
macOS signing are material failures.

## Known Limitations

- Cloud Scheduler delivery and GitHub dispatch acceptance do not report build
  completion. Google Cloud alert policy `2058247532448449377` covers Scheduler and
  dispatcher error logs, not GitHub build failures; GitHub Actions owns build status and
  failed-action notifications. Hourly opportunities are not a strict daily upload quota;
  manual runs and delayed uploads can still hit store limits.
- Genuine distribution claims need real published artifacts; a local build proves policy
  and reconciliation only, and signing is verifiable only against CI-produced binaries.
- The bootstrap and the updater share no lock; an apply-window collision is accepted.
- Windows keeps a running binary's backup until the next launch, so chained applies
  differ by design.

## Sources

- `.github/scripts/linux_signing.py`, `.github/scripts/sign_bridge_linux.py`,
  `.github/scripts/publish_bridge_linux_signatures.py`, `.github/scripts/test_bridge_linux_signatures.py`,
  `.github/workflows/_reusable-linux-cli-signing.yml`, `.github/workflows/sign-linux-release.yml`,
  `docs/desktop/linux-signing.md`

- `.github/workflows/release-all-platforms.yml`, `.github/scripts/check_internal_release.sh`,
  `.github/scripts/test_check_internal_release.py`, `tool/release_scheduler/README.md`
- `.github/workflows/_reusable-bridge-build.yml`, `.github/scripts/test_bridge_build_workflow.py`,
  `.github/actions/resolve-flutter-dart-version/action.yml`
- `client/app/fastlane/build_changelog.rb`, `client/app/fastlane/test_build_changelog.rb`,
  `client/app/{ios,android}/fastlane/Fastfile`
- `bridge/RELEASING.md`, `bridge/INSTALL.md`, `install.sh`, `install.ps1`, `bridge/app/npm/`
- `.github/workflows/windows-installer-ci.yml`, `.github/scripts/check_windows_installers.ps1`: both Windows installers
  on Windows, in Windows PowerShell 5.1 and PowerShell 7
- `bridge/app/lib/src/foundation/bridge_startup_banner_formatter.dart`
- `bridge/app/lib/src/updater/` policy, track, lock, repositories, services;
  `bridge/app/bin/bridge.dart` (`update`, `config track`),
  `bridge/app/lib/src/services/release_track_settings_service.dart`
- App track setting: `client/module_app_ui/lib/src/features/settings/widgets/bridge_settings_section.dart`,
  `client/module_core/lib/src/cubits/bridge_settings/`
- Client update steps: `client/module_app_ui/lib/src/widgets/bridge_update_sheet.dart`,
  `client/module_app_ui/lib/src/utils/bridge_install.dart`,
  `client/module_core/lib/src/cubits/bridge_kind/bridge_kind_cubit.dart`, and
  `client/module_app_ui/test/widgets/bridge_update_sheet_test.dart`
- Bridge kind: `shared/sesori_shared/lib/src/models/sesori/health_response.dart`,
  `bridge/app/lib/src/runtime/bridge_cli_options.dart`,
  `bridge/app/lib/src/repositories/health_repository.dart`, and their focused tests
- Desktop remote restart: `shared/sesori_shared/lib/src/models/sesori/desktop_update.dart`,
  `bridge/app/lib/src/services/desktop_update_restart_service.dart`,
  `bridge/app/lib/src/routing/desktop_update_handlers.dart`,
  `client/module_core/lib/src/cubits/desktop_restart_offer/`,
  `client/module_app_ui/lib/src/features/settings/widgets/desktop_restart_row.dart`,
  `client/module_app_ui/lib/src/widgets/settings_gear_button.dart`, their focused tests, and
  `.plan/completed/desktop-remote-restart/PLAN.md`
- Tests: `bridge/app/test/updater/`, notably policy and release-contract suites;
  `bridge/app/test/tool/installers_test.dart`
