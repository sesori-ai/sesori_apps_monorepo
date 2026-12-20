# Check for, install and restart into a computer's update from the phone

## Goal

From the phone, the user can check whether the connected computer's Sesori has an update, install it, and restart into
it. "The computer's Sesori" is the bridge, plus Sesori Desktop when the bridge runs inside it. Restart-to-update keeps
showing only where it is supported today (a Desktop-supervised bridge with a verified, downloaded update); this plan
does not widen that. It also serves the standing rule that every host setting and action can be reached from the phone.

User request (2026-12-20): "we should add the option to check for bridge/app update from phone app too and install +
restart to update. I think the restart to update options is shown only when supported..this should stay this way"

## Decisions

Engineering decisions made here (user-facing choices are open questions, listed at the end until answered):

1. **Restart stays where it is.** The existing `desktop-remote-restart` feature (`GET /desktop-update`,
   `POST/DELETE /desktop-update/restart`, `desktopUpdate.changed`, `DesktopRestartOfferCubit`, `DesktopRestartRow`) is
   reused unchanged. A command-line bridge gets no restart action: nothing supervises it, so it can't restart itself
   safely. After an install it tells the user to restart it on the computer.
2. **Reuse the host engines.** Desktop: the phone's check runs `DesktopUpdateService.check()`, the same single check
   Settings and the background timer use. That check already downloads and verifies (Sparkle background check,
   Velopack download, Linux package probe), and a found update reaches the phone as the existing `ready` offer. CLI: the
   phone's check runs the bridge's own background `UpdateService` cycle on demand (`runNow()`). It shares the in-flight
   cycle, the staging paths, the lock, checksum, swap, attempt record, log and `_handleApplied` bookkeeping. A separate
   `ManualUpdateService` inside the running bridge would race the background cycle on the fixed staging folder, and it
   can't repeat `_handleApplied` (see the plan review).
3. **One status model for both hosts.** The new `HostUpdateStatus` wire union covers checking, its outcome, and whether
   the host can update itself. The ready/restart state stays in `DesktopUpdateOffer`. On the phone, one row slot shows
   the restart row while Desktop offers a restart, and the new update row otherwise.
4. **User-initiated semantics.** A phone check is a user action, like `sesori-bridge update`. It overrides
   `SESORI_NO_UPDATE` and CI, as the manual command does, but still requires the managed install and an unsupervised
   bridge. It uses the track the bridge started with; the "Internal builds" row already says a change applies on the
   next start.
5. **Older bridges** answer `GET /host-update` with `404`. The row then says the bridge must be updated first, and a tap
   opens the existing "Update Sesori Bridge"/"Update Sesori Desktop" steps sheet, the same pattern the YOLO row uses
   (`BridgeUpdateRowTrailing`).
6. **Known values are matched explicitly.** Every switch over install kind, status, blocker and Desktop check result
   lists every value. Phone ↔ bridge wire enums get an `unknown` entry through `@JsonKey(unknownEnumValue: ...)` (never
   `@Default(X.unknown)`), and the union gets `fallbackUnion: "unknown"`. The phone reports an unknown status or
   blocker to Sentry with `loge`, once per kind (status or blocker) per app session, since the fallback drops the raw
   value (review item 6: two booleans in the cubit), and the row
   shows a generic "Couldn't read the update status" whose tap opens the manual steps sheet. An unknown value never
   reads as "bridge too old"; only the `404` does. The loopback control enums get no `unknown`, because Desktop and its helper ship in
   lockstep (`control_message.dart:104,135`). No null assertions, named parameters throughout, and no magic strings.

## Scope

In scope:

- shared wire models;
- the bridge `HostUpdateService` with CLI and Desktop backends, routes and SSE;
- two loopback control messages, plus one field on an existing one;
- Desktop answering a remote check;
- the phone row with progress, outcome, errors and never-ignored taps;
- tests, regression docs, and an iOS-simulator L3 run.

Out of scope (later phases below): real download progress and stages, auto-update policy settings, updating several
computers at once, restart support for command-line bridges outside Linux systemd (step 4b), and an "Update now"
on the outdated-bridge home surface.

## Current behavior and code anchors

- **Desktop engine.** `DesktopUpdateService` (`client/module_desktop_core/lib/src/services/desktop_update_service.dart`)
  owns `states` (`DesktopUpdateIdle | Ready | ManagedBySystem | Unavailable(developmentBuild)`,
  `foundation/models/desktop_update_state.dart:2-22`). It runs one joined `check()` (`:115`) and
  `requestRemoteRestart()` (`:61`).
  - Install kinds: `macosSparkle`, `velopack`, `linuxPackage` and `development` (`:73-76`).
  - Desktop Settings shows "Restart to update" only for `DesktopUpdateReady`, and "Check for updates" otherwise
    (`client/desktop/lib/features/settings/desktop_update_section.dart:22-24,84-85`). Ready is the "supported" condition.
  - `BridgeControlCubit.restartToUpdate()` owns the exit and drops requests while controls are locked
    (`bridge_control_cubit.dart:139,425`).
- **Remote restart (built in plan `desktop-remote-restart`, completed).** The pieces:
  - the bridge's `DesktopUpdateRestartService` (`bridge/app/lib/src/services/desktop_update_restart_service.dart`);
  - its routes (`routing/desktop_update_handlers.dart`, registered at `orchestrator.dart:1711`) and the
    `desktopUpdate.changed` event (`sesori_sse_event.dart:113`);
  - the control messages `update_availability` / `restart_to_update`
    (`shared/sesori_shared/lib/src/protocol/control_message.dart:90-98`);
  - on the phone, `DesktopRestartOfferCubit` (`client/module_core/lib/src/cubits/desktop_restart_offer/`) and
    `DesktopRestartRow`, first in `BridgeSettingsSection` (`bridge_settings_section.dart:65-68`).
- **CLI self-update.**
  - Background `UpdateService` (`bridge/app/lib/src/updater/services/update_service.dart`) checks at start and every
    4 h, then stages and swaps in place. It never relaunches (`:24`), and runs only for the managed install
    (`shouldSkipUpdates`, `foundation/update_policy.dart:61`): never supervised, npm payload, CI or `SESORI_NO_UPDATE`.
  - The background cycle stages into fixed paths (`workspaceLabel: null`, `bridge_runtime_runner.dart:1300`). The lock
    covers only the swap.
  - `ManualUpdateService.runUpdate` (`manual_update_service.dart:38`) is `sesori-bridge update` (`bin/bridge.dart:624`).
    It returns a pure `ExplicitUpdateOutcome`: `Applied`, `AlreadyLatest`, `TrackMismatch`, `NoEligibleRelease`,
    `NotManaged`, `NpmDirect`, `LockBusy` or `Failed`.
  - A durable `UpdateAttempt` (`models/update_attempt.dart`) records `appliedPendingActivation` with `toVersion`.
  - The npm/npx wrapper only bootstraps the managed install. The managed binary updates itself; a direct npm payload,
    a dev build or a copied binary can't.
- **Phone today.**
  - No update check or install exists. `showBridgeUpdateSheet` (`client/module_app_ui/lib/src/widgets/bridge_update_sheet.dart:19-24`)
    shows manual steps, picked by `BridgeKindCubit` from `HealthResponse.bridgeKind`
    (`shared/.../health_response.dart:33`).
  - The "Internal builds" row (release track) is the only update-related host setting on the phone. The bridge reports
    it only when `updatesItself` is true (`release_track_settings_service.dart:18`).
  - Desktop's "Automatic updates" toggle is not reachable from the phone (decided: a later phase, see Decisions).
- **Existing plans.** No plan covers checking or installing from the phone. `desktop-remote-restart` covers only
  restarting into an already-ready Desktop update. `desktop-auto-update` covers Desktop's own engine. The "Post-v2: app
  update flow shows real stages with progress" work item exists only as a work item, not a plan; it is Phase 2 below.
- **Regression docs.** `docs/regression/bridge-installation-and-updates.md` covers auto-update, the manual sheet and the
  remote restart. `desktop-bridge-supervision.md` covers the control messages. `desktop-distribution.md` covers the
  packaged update paths. None cover a remote check or install.

## Design (Phase 1)

### Wire contract (`shared/sesori_shared/lib/src/models/sesori/host_update.dart`)

```dart
@Freezed(unionKey: "status", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class HostUpdateStatus {
  const factory idle() = HostUpdateIdle;                     // can check; nothing to report
  const factory checking() = HostUpdateChecking;             // a client-started check/download/install runs
  @FreezedUnionValue("up_to_date")
  const factory upToDate() = HostUpdateUpToDate;             // last client-started check found nothing newer
  const factory installed({required String version}) = HostUpdateInstalled; // CLI: swapped in, starts on next bridge start
  @FreezedUnionValue("system_managed")
  const factory systemManaged() = HostUpdateSystemManaged;   // Desktop DEB/RPM: system software updates deliver it
  @FreezedUnionValue("cannot_update")
  const factory cannotUpdate({required HostUpdateBlocker reason}) = HostUpdateCannotUpdate;
  @FreezedUnionValue("needs_action_on_computer")
  const factory needsActionOnComputer() = HostUpdateNeedsActionOnComputer; // installing needs a password on the Mac
  const factory failed({required String detail}) = HostUpdateFailed; // detail: the bridge's existing human-readable reason
  const factory unknown() = HostUpdateUnknown;               // a newer bridge's status
}

enum HostUpdateBlocker { developmentBuild, notManagedInstall, npmPackagePayload, unknown }
```

- `GET /host-update` returns `HostUpdateStatus`.
- `POST /host-update/check` (no body) starts a check, or joins a running one, and answers `202` with no body (review
  item 2, decided by Sesori). It never blocks on the check: a Velopack or Sparkle download can take minutes, longer
  than a relay request. A cached or pending answer can finish in milliseconds, so its `hostUpdate.changed` may reach
  the phone before the POST response. The phone therefore takes status only from `hostUpdate.changed` and the `GET` on
  connect, never from the POST, and the bridge emits `checking` when a check starts.
- SSE `hostUpdate.changed({required HostUpdateStatus status})` is added to every exhaustive SSE switch. Older phones
  skip unknown events.
- A Desktop update becoming ready still arrives as the existing `desktopUpdate.changed` offer.
- Compatibility: no existing wire field changes, so no `@Default` and no compatibility comment are needed.

### Loopback control (Desktop and its helper, lockstep in one bundle, no compatibility)

- helper → GUI `check_for_updates()`.
- GUI → helper `update_check_finished({required DesktopUpdateCheckResult result})`, with
  `enum DesktopUpdateCheckResult { ready, upToDate, systemManaged, developmentBuild, needsAuthorization, failed }`.
- `update_availability` doesn't change (review item 7). The install kind reaches the bridge only through the first
  check's result, so a Linux-package or development Desktop shows "Check for updates" until its first tap. That's
  accepted.
- For a `ready` result, Desktop sends `update_availability(ready)` before `update_check_finished(ready)`. The restart
  row then appears before the update row leaves `checking`, so the phone never flashes "Check for updates" (review
  item 8).

### Bridge: `HostUpdateService` (`bridge/app/lib/src/services/host_update_service.dart`)

- Mutable parts: one `Future<void>? _running`, the last outcome, and a `PublishSubject` of status changes. A second
  `check()` while one runs returns without starting another.
- A backend interface with two implementations, chosen once in `BridgeRuntimeRunner` from `options.isSupervised`:
  - `CliHostUpdateCheckAdapter`, over the runner's existing `UpdateService` and the attempt repository from the same
    `composeUpdater` result.
    - Blockers come from the manual gate, pulled out of `ManualUpdateService._gate()` as a pure function in
      `update_policy.dart`, so both callers share it. `NpmDirect` maps to `cannotUpdate(npmPackagePayload)`, and
      `NotManaged` (a dev build, a source run or a copied binary) maps to `cannotUpdate(notManagedInstall)`.
      `developmentBuild` is Desktop-only.
    - Pending install: when `GET` is answered, and before every check, the durable `UpdateAttempt` is read.
      `appliedPendingActivation` with a `toVersion` newer than `bridgeVersion` gives `installed(toVersion)` without
      running anything. This covers a swap made by the background cycle or by a phone check. A check never re-applies
      over a pending install, which would collide with the locked `.sesori-bridge.old` on Windows. Startup
      reconciliation clears the record once the new version runs, so `installed` ends with the restart.
    - A check runs the new `UpdateService.runNow()`. `_runCycle` is changed to return a sealed `UpdateCycleOutcome`
      (`noNewerRelease`, `applied(version)`, `lockBusy`, `transientFailure(reason)`, `cancelled`, `failed(reason)`)
      instead of `void`. Every silent exit becomes explicit (review item 3): a rate limit, a transient network error
      and a stage `networkError` are `transientFailure`, and disposal mid-cycle is `cancelled`. The background caller
      keeps its quiet logging. `runNow()` shares one in-flight future with the periodic cycle, skips only the
      `SESORI_NO_UPDATE`/CI suppressors, and reuses `_handleApplied`. Outcomes map explicitly, and never to `upToDate`
      except for `noNewerRelease`:

      | `UpdateCycleOutcome` | Status |
      | --- | --- |
      | `applied(version)` | `installed(version)` |
      | `noNewerRelease` | `upToDate` |
      | `lockBusy` | `failed` ("another update is already running on this computer", e.g. `sesori-bridge update` in a terminal) |
      | `transientFailure(reason)` | `failed(reason)` |
      | `cancelled` | `failed` ("the bridge is shutting down") |
      | `failed(reason)` | `failed(reason)` |
    - **Background installs reach the phone (review item 1).** `UpdateService` publishes every cycle's outcome,
      background runs included, on an `outcomes` stream. The CLI backend maps `applied(v)` to `installed(v)`, and
      `HostUpdateService` emits `hostUpdate.changed`. A terminal `sesori-bridge update` is another process; the
      attempt-record read on `GET` and before each check covers it.
    - **Reconciliation gate (review item 5).** Startup `reconcile()` is gated on the manual-update gate (managed install
      and not supervised) instead of the background gate, so installs made under `SESORI_NO_UPDATE` or CI, which a
      phone check can now do, are reconciled on the next start. The periodic cycle keeps the background gate.

      Decline offering `--force` or a track switch from the phone; rare internal-track case.
    - **Pending install held in memory (PR review, #3497).** A swap can succeed while its
      `appliedPendingActivation` write fails: `_recordPendingActivation` then clears the record and returns
      `durablyRecorded: false`, and `_handleApplied` only stops polling. So `UpdateService` keeps the last installed
      version in memory until the process exits. While it is set, `runNow()` runs nothing and reports
      `applied(version)`, so the row says `installed`; the backend's pending-install read checks it before the attempt
      record. This also stops a second swap against the locked backup on Windows.
    - **Fresh resolution for a user check (PR review, #3497).** The background cycle's
      `checkForNewerRelease()` may answer from the 10-minute release cache. `runNow()` instead resolves releases
      fresh through a new `ReleaseRepository.fetchNewerRelease()`, which skips the cache read but keeps the cache
      write and the shared staging and apply path. If a cached background cycle is in flight, `runNow()` waits for
      it and then runs its own fresh cycle unless that one installed something.
  - `DesktopHostUpdateCheckService`.
    - Its resting status is `idle`. The install kind arrives only with the first check's result.
    - A check sends `check_for_updates` and waits for `update_check_finished`, bounded by a 15-minute timeout so a
      lost answer can't hang the row.
    - Results map explicitly: `ready` gives `idle` (the restart offer row takes over), `upToDate` gives `upToDate`,
      `systemManaged` gives `systemManaged`, `developmentBuild` gives `cannotUpdate(developmentBuild)`,
      `needsAuthorization` gives `needsActionOnComputer`, and `failed`
      gives `failed("Sesori Desktop couldn't check for updates")`.
    - A `ControlChannelNotConnectedException` gives `failed("couldn't reach Sesori Desktop")`. A supervised bridge
      exits when the channel stays down (`control_channel_loss_listener.dart`), so the timeout only covers a lost
      reply.
    - The bridge's `BridgeControlMessageDispatcher` hands `update_check_finished` to this backend. The existing
      `DesktopUpdateRestartService` keeps `update_availability`.
- `Orchestrator` registers `GetHostUpdateHandler` and `PostHostUpdateCheckHandler` for every bridge, and maps status
  changes to `hostUpdate.changed` through `_enqueueWireEvent`, the same way as `desktopUpdate.changed`.
- Exhaustive switch sites that step 2 must extend:
  - SSE on the bridge: `orchestrator.dart:3315,3626`, `push_session_state_tracker.dart`,
    `push_notification_content_builder.dart` and `project_activity_service.dart`;
  - SSE in the client: `module_core/.../server_connection/models/sse_event.dart:47`, `session_detail_cubit.dart` and
    `sse_event_tracker.dart`;
  - control messages: `bridge_control_message_dispatcher.dart`, Desktop's `control_message_dispatcher.dart`, and the
    fake peer in `bridge/app/test/integration/supervised_e2e_test.dart`.
- An outcome (`upToDate`, `failed`, `installed`) stays until the next check or a bridge restart. It is in memory only,
  except `installed`, which is re-derived from the attempt record.

### Desktop (`client/module_desktop_core`)

- `ControlMessageDispatcher` gains the inbound `check_for_updates` case. It calls a new
  `DesktopUpdateService.checkForRemote()`, which runs the existing `check()` and maps the result explicitly:
  - `Ready` gives `ready`;
  - a finished check on `linuxPackage` gives `systemManaged`;
  - a finished check gives `upToDate`, and an unfinished one gives `failed`;
  - `development` gives `developmentBuild` without running a check.

  The dispatcher replies through `ControlCommandRepository.reportCheckFinished(...)`, after re-sending
  `update_availability` for a `ready` result through `reportUpdateAvailability`.
- Desktop's own Settings rows and Sparkle UI don't change.
- **Remote checks avoid the interactive path (review item 9, settled from source).**
  - The phone's check reaches `SparkleUpdater.check`, which calls `updater.checkForUpdatesInBackground()`
    (`client/desktop/macos/Runner/SparkleUpdater.swift:103-117`). It never calls the user-driven `checkForUpdates()`.
    `checkNow` returns its outcome over the channel without the menu path's `showResult` alert.
  - In Sparkle 2.11.0 (`SPUUpdater.m` `_checkForUpdatesInBackground`), a background check uses the silent
    `SPUAutomaticUpdateDriver` whenever `automaticallyDownloadsUpdates` is true. Otherwise it uses the UI-showing
    `SPUScheduledUpdateDriver`.
  - That flag (`SPUUpdaterSettings.m` `currentAutomaticallyDownloadsUpdates`) is
    `allowsAutomaticUpdates && SUAutomaticallyUpdate`. `allowsAutomaticUpdates` follows Info.plist's explicit
    `SUAllowsAutomaticUpdates = true` and doesn't depend on `automaticallyChecksForUpdates`. `SUAutomaticallyUpdate` is
    `true` in Info.plist, and the app never changes it. Desktop's "Automatic updates" toggle only sets
    `automaticallyChecksForUpdates` (`SparkleUpdater.swift:55`).
  - So with that toggle off, the phone's check still downloads silently. The delegate's `willInstallUpdateOnQuit`
    returns true, so no "update ready" window appears either.
  - Sparkle still shows UI for an informational-only item, a major upgrade, a failed signature check, or a resumable
    update left from an earlier session. Our appcast (`.github/scripts/publish_desktop_update_feed.py`) emits none of
    the first three. The last two are the same as Sparkle's own unattended scheduled checks today, so they're
    accepted.
  - **Authorization-required installs (PR review r4992446652).** On an account that can't write the app bundle or
    its parent (a standard user with `/Applications/Sesori.app` owned by an admin), Sparkle's launcher answers
    `AuthorizeLater` (`InstallerLauncher/SUInstallerLauncher.m:468-472`, only when `inSystemDomain`, not root, and
    the driver allows no interaction). The automatic driver then keeps the download and immediately resumes through
    the UI driver, even with scheduling off, which shows an alert on the Mac. That transition never reaches
    `willInstallUpdateOnQuit` or the check completion, so the phone would wait out the full timeout.
    - Before calling Sparkle, `DesktopUpdateService.checkForRemote` asks `SparkleUpdater`'s
      `installNeedsAuthorization` channel method, which approximates Sparkle's predicate
      `SPUSystemNeedsAuthorizationAccessForBundlePath` (`SUInstallerLauncher.m:339-374`):
      - the bundle and its parent must be writable;
      - the current user must be able to set a file's owner and group to match the bundle's, approximated as owning
        the bundle and being a member of its group, since only root can chown to another user.
    - If authorization would be needed, Desktop answers `needsAuthorization` at once, without checking or
      downloading. The phone row says the update has to be installed on that computer.
    - The probe fails closed: any probe error, or an attribute it can't read, answers `needsAuthorization`. It only
      approximates Sparkle's predicate, so a mismatch can still reach Sparkle's alert. The delegate hook
      `updater:mayPerformUpdateCheck:error:` was considered and rejected, because it runs before the download, when
      the launcher's answer isn't known yet.
    - The phone's wait always ends: the precheck answers at once, and if Sparkle still reaches `AuthorizeLater` (a
      predicate mismatch), the bridge's 15-minute answer timeout ends the wait as `failed`.
    - Settings' "Check for updates" and the app menu keep the interactive path, since someone is at the Mac.
  - The desktop path is not blocked.

### Phone and shared client

- module_core follows the `DesktopUpdateOffer*` pattern: `HostUpdateApi` → `HostUpdateRepository` → `HostUpdateCubit`.
  - The repository returns sealed results: `Status(status)`, `Unsupported` for a `404`, and `Failed(error)`.
  - The cubit fetches on `ConnectionConnected`, except for a desktop client's own local bridge
    (`ActiveBridgeLocality`), which keeps Desktop's own rows. It then follows `hostUpdate.changed`. It keeps the last
    state while reconnecting or offline, and resets on a target change or disconnect.
  - It is provided at both app roots, next to `DesktopRestartOfferCubit`.
  - State is sealed: `Hidden`, `BridgeTooOld`, and `Shown({required HostUpdateStatus status, required bool requesting})`.
    `requesting` only covers the POST in flight and never changes `status`, which comes only from SSE and the `GET`
    (review item 2).
- module_app_ui `HostUpdateRow`, in the restart row's slot. It shows `DesktopRestartRow` while the offer is not hidden,
  and otherwise the update row. Every status maps to a subtitle and a tap, and no tap is ignored:

  | State | Subtitle (draft copy, see Q4) | Tap |
  | --- | --- | --- |
  | `idle` | "Check for updates" | start check |
  | `checking` / `requesting` | "Checking and installing…" with spinner | toast "Already checking for updates" |
  | `upToDate` | "Up to date" | check again |
  | `installed(v)` | "Sesori Bridge v installed · Restart the bridge on that computer to finish" | open the new restart-only sheet |
  | `systemManaged` | "Updates come through the system's software updates" | check (notices an installed package) |
  | `needsActionOnComputer` | "Installing this update needs a password on that Mac. Choose Check for updates in Sesori there." | check again |
  | `cannotUpdate(r)` | per-reason sentence | open the manual steps sheet |
  | `failed(detail)` | "Couldn't update" plus selectable detail | check again |
  | `BridgeTooOld` (`404`) | "Update the bridge to check from here" | open the manual steps sheet |
  | `unknown` status or blocker | "Couldn't read the update status" (reported once per kind per session via `loge`) | open the manual steps sheet |
  | any, while offline | row dimmed as today | toast "That computer is offline" |

  A failed `POST` shows the shared error toast and keeps the prior state.
- **Restart-only sheet (review item 4).** The `installed` tap opens a new small sheet. It doesn't reuse
  `showBridgeUpdateSheet`, whose `sesori-bridge update` step would apply again (`ManualUpdateService.runUpdate` never
  reads the pending record). Draft copy, on the user's page with "approve as drafted" recommended:
  - Title: "Restart Sesori Bridge".
  - Intro: "Sesori Bridge {version} is installed on {computerName}. It starts the next time the bridge restarts.
    Sessions running on that computer stop when it restarts."
  - Terminal step (reuses `bridgeUpdateStepRestart`): "In the bridge's terminal, press Ctrl+C, then run:", with a
    copyable `sesori-bridge`.
  - Service step (reuses `bridgeUpdateRestartService`): "Running it as a service (launchd, systemd)? Restart the
    service instead."
  - Button: "Done".
- Copy lives in `app_en.arb` and goes through gen-l10n. On desktop surfaces, row text is selectable where the row is
  not itself the tap target, following the desktop-text rule.

### Security posture

The routes use the existing authenticated, E2E-encrypted pipeline. A client can only start the host's own check.
No version, URL, path or `--force` crosses from the phone. Releases are still verified by the existing checksum
manifest (CLI) and EdDSA/Ed25519 feeds (Desktop).

## Complexity budget

- New mutable parts:
  - the bridge service's status subject and its running future;
  - `UpdateService`'s in-flight cycle (with whether it resolved fresh) and its in-memory installed version;
  - the Desktop backend's pending-check completer and timeout;
  - the phone cubit's state and its connection and SSE subscriptions.
- Deliberately not added:
  - persisted outcomes (except the existing attempt record);
  - download percentages;
  - a cancel action;
  - CLI restart or re-exec;
  - version selection or `--force`;
  - analytics (no product question yet);
  - a Settings-gear dot for CLI `installed` (decided: no dot);
  - a merged restart and update wire model.

## Accepted limitations (evidence level: none observed; ordinary flows considered)

- Bridges released before this feature can't be updated from the phone. They get the manual steps sheet.
- A command-line bridge restarts from the phone only under a Linux systemd unit with `Restart=always` or
  `Restart=on-success` (step 4b). Elsewhere the user restarts it, or its launchd service, on the computer.
- A bridge restart forgets `upToDate`/`failed` and returns to `idle`.
- Turning on "Internal builds" and then checking before the bridge restarts still checks the stable track. The row
  already says the change applies on the next start.
- A Desktop check that runs longer than 15 minutes reports `failed`, even if Sparkle finishes later. A later `ready`
  offer still shows the restart row.
- Checks started by Desktop's own Settings or the background timer don't show as `checking` on the phone.

## Steps

| Step | Title | Content |
| --- | --- | --- |
| 1 | 🌱 `[phone-host-updates] Plan checking for and installing computer updates from the phone [step 1/6]` | This plan |
| 2 | 🚧 `[phone-host-updates] Let the bridge check for and install updates on request [step 2/6]` | Shared models, SSE variant and control messages with generated code; `HostUpdateService`, both backends, the extracted gate, `UpdateCycleOutcome` and `UpdateService.runNow()`, routes, dispatcher, runner and orchestrator wiring, every exhaustive SSE/control switch; tests |
| 3 | 🌿 `[phone-host-updates] Answer a remote update check in Sesori Desktop [step 3/6]` | Dispatcher case, `checkForRemote`, availability before a `ready` answer; tests with a fake update engine |
| 4 | ⚙️ `[phone-host-updates] Check for and install computer updates from the phone [step 4/6]` | API, repository, cubit, `HostUpdateRow`, l10n, unit and widget tests, fixture screenshots |
| 4b | 🌿 `[phone-host-updates] Restart a Linux systemd bridge into its update from the phone [step 4b/6]` | systemd detection (`SystemdUnitApi`, `SystemdRestartRepository`), `installed.restartable`, `POST /host-update/restart` with a clean exit, the phone's restart sheet; tests |
| 5 | 🌱 `[phone-host-updates] Reconcile the regression docs [step 5/6]` | `bridge-installation-and-updates.md`, `desktop-bridge-supervision.md`, `desktop-distribution.md` |
| 6 | 🌱 `[phone-host-updates] Verify and retire the plan [step 6/6]` | Run the matrix below, record it, move the plan to `.plan/completed/` |

- Steps 2 and 3 are one PR if they stay under the soft cap (about 1,500 authored lines; generated Freezed/l10n output is
  reported separately). Otherwise step 2 splits into 2a (shared models and control messages) and 2b (bridge service,
  routes and wiring).
- Step 4 can stack on step 2 once the wire models exist.
- Run `architecture-implementation-review` through a sub-agent before opening step 2 and step 4.

### Tests per step

- Step 2:
  - `HostUpdateService` with fake backends: join a running check, keep the outcome, emit SSE.
  - CLI backend: every `UpdateCycleOutcome` mapping; `installed` from a pending attempt record with no check run; the
    gate reasons.
  - `UpdateService.runNow()`: it joins a running periodic cycle, overrides `SESORI_NO_UPDATE`/CI but not the managed
    gate, reports transient errors as `failed`, and reuses `_handleApplied`. The background cycle stays quiet.
  - A swap whose record write fails (`durablyRecorded: false`), then `runNow()`: no second apply, and it reports the
    installed version.
  - A warm cache saying "up to date", with a newer release published, then `runNow()`: it resolves fresh and installs
    the newer release. `ReleaseRepository.fetchNewerRelease()` ignores a warm cache.
  - A background-applied cycle moves the host status to `installed` and emits `hostUpdate.changed`.
  - `transientFailure` and `cancelled` map to `failed`, never `upToDate`; rate limit, transient network, stage
    `networkError` and disposal each produce them.
  - Reconciliation runs under `SESORI_NO_UPDATE` and CI on the managed install, and still never for a supervised run.
  - `POST /host-update/check` answers `202` with no body, and `checking` is emitted on SSE when a check starts.
  - Desktop backend with `fake_async`: every result including `developmentBuild` and `needsAuthorization` (answered
    promptly, mapped to `needsActionOnComputer`), the 15-minute timeout, and the channel not being connected.
  - Handler and orchestrator tests, and model round-trips including the `unknown` fallbacks.
- Step 3: dispatcher and service tests over every `DesktopInstallKind` and the check result mapping. An
  authorization-required Sparkle install, with Automatic updates off, answers `needsAuthorization` promptly through
  the fake engine and never calls the interactive check. Swift has no unit tests here, so the predicate is a small
  pure function reviewed against Sparkle's source. For a `ready`
  result, `update_availability(ready)` is sent before `update_check_finished(ready)`.
- Step 4:
  - Cubit: hiding for a local bridge, `404` giving `BridgeTooOld`, kept while offline, reset on a target change, SSE
    following, a failed POST giving a toast with the state kept, and an unknown status or blocker logged with `loge` once per kind per session and shown as "Couldn't read the update status".
  - An SSE status that arrives before the POST response: the row ends in that newer state, not `checking`.
  - The restart-only sheet: its copy, the copy button, and no update command.
  - Widget tests for every row state and every tap, including the offline and busy toasts.
  - Restart row precedence.

## Verification

Highest level: L3. Device checks run only on a headless iOS simulator (`xcrun simctl boot`, never Simulator.app) on
the slot the `sesori-local-testing` skill assigns, against fixture or dev data. Every live bridge runs inside an
`l3-sandbox.sh init` sandbox (`check` all PASS) under `env -i $(l3-sandbox.sh env DIR) ...`, with its own HOME and data
dir. It never touches the real `~/.config/sesori`, `~/.local/share/sesori` or `/Applications/Sesori.app`. Simulators
and bridges are shut down after each cell.

| Cell | Boundary | Proof |
| --- | --- | --- |
| Service, backends, mappings, timeout, gate | Automated (bridge) | Step 2 tests |
| Desktop check answer, availability before a `ready` answer | Automated (Desktop) | Step 3 tests |
| Row states, taps, toasts, precedence | Automated (client) | Step 4 tests |
| CLI: check installs a newer release, row shows installed | iOS simulator, sandboxed CLI bridge | A branch bridge built with a lowered `bridgeVersion` (uncommitted, test worktree only) via `make build`. The full managed layout goes into the sandbox HOME: binary plus `lib/` under `.local/share/sesori`, and a managed manifest. It runs against live GitHub without a token (60 requests an hour, so keep runs few). Check → "Checking…" → installed. The sandbox install root then holds the latest stable release and an `appliedPendingActivation` record; the restart-only sheet opens from the row |
| CLI: up to date, then cannot update | iOS simulator, sandboxed CLI bridge | The same setup at the latest version shows up to date. A plain source run (not managed) shows cannot update, and the tap opens the manual sheet |
| Desktop: check finds an update, restart row takes over | iOS simulator, source bridge with `--control-url` and a fake Desktop control peer. The `desktop-remote-restart` peer was never committed, and only `bridge/app/test/helpers/fake_control_channel_client.dart` exists, so step 6 writes one and commits it as `bridge/app/tool/fake_desktop_control_peer.dart` for later runs | The peer records `check_for_updates`, answers `update_check_finished(ready)` and pushes `update_availability`. The row switches to "Sesori Desktop X is ready · Restart to update". A second run answers `failed` and the row shows the error |
| Offline and busy taps | iOS simulator | With the bridge stopped, a tap shows the offline toast. A tap while checking shows the busy toast |
| Older bridge | iOS simulator, origin/main bridge in the sandbox | The row says the bridge must be updated first, and a tap opens the manual sheet |
| Linux systemd restart (step 4b, added in step 6) | Linux container with real systemd, managed bridge as a system service, HTTP API driven in the container | `Restart=always` and `Restart=on-success` report `restartable`, and `POST /host-update/restart` brings the bridge back under systemd on the new version. `RemainAfterExit=yes`, `RestartPreventExitStatus=0`, `Restart=no` and a bridge started by a shell (MainPID mismatch) report not restartable and answer 409 |

Results for every cell are in [TRACKER.md](TRACKER.md#verification-results) (step 6, 2026-12-20).

A real packaged Desktop applying an update stays covered by `desktop-distribution.md`. This feature reuses that
check-and-exit path unchanged, so retirement needs no packaged cell.

## Regression docs

- `docs/regression/bridge-installation-and-updates.md`: the update row, its states and taps, CLI install from the phone,
  user-initiated semantics, the older-bridge fallback, and L2/L3 rows.
- `docs/regression/desktop-bridge-supervision.md`: `check_for_updates`, `update_check_finished`, and availability sent
  before a `ready` answer.
- `docs/regression/bridge-installation-and-updates.md` also: reconciliation now runs under `SESORI_NO_UPDATE`/CI on
  the managed install.
- `docs/regression/desktop-distribution.md`: one line saying a remote check uses the same single `check()`.

## Cleanup assessment

No relevant cleanup was found. The manual steps sheet still serves older bridges and cannot-update installs. The
restart routes and row are reused. Desktop's own Settings rows are unchanged.

## Later phases (rough what and why; each gets its own plan when it starts)

- **Real stages with progress (post first public v2 release, the existing work item).** Show checking, downloading
  with a percentage, verifying, installing and ready on both phone and Desktop. The CLI updater already emits
  `DownloadProgress`, and Velopack and Sparkle report progress, so the phone can stop guessing at a long spinner.
- **Auto-update policies from the phone.** Desktop's "Automatic updates" toggle (decided 2026-12-20: later phase), and
  possibly "install and restart when idle" for Desktop, follow the host-settings-from-phone rule.
- **Several computers at once.** The Computers page shows each computer's update state, with one "update all" action,
  so multi-computer users don't switch computers to update each one.
- **"Update now" on the outdated-bridge home surface.** Once most bridges serve `/host-update`, the home screen's
  "bridge must be updated" surface can offer the action directly instead of only manual steps.

## Decided questions

All answered on 2026-12-20, each matching the recommendation:

- Q1. The control lives at the top of the computer's Bridge settings, in the restart row's slot (user).
- Q2. On a command-line bridge, one tap checks and installs; restart stays separate where supported (user).
- Q3. After an install, the row says "Installed · Restart the bridge on that computer to finish", and a tap opens the
  restart-only sheet (user).
- Q4. Row copy and the restart-only sheet are approved as drafted (user).
- Q5. Desktop's "Automatic updates" toggle on the phone goes to a later phase (Sesori).
- Q6. An installed command-line update gets no Settings-gear dot (Sesori).
- The `needsActionOnComputer` row string is on the user's page, with the draft recommended. Build with the draft; a
  different pick is a string swap.

## Service restart

The user asked whether the bridge can tell it runs as a service, and restart that service itself. Answer: not
reliably on macOS and Windows, so those stay manual. Linux systemd is step 4b (the user asked for it on 2026-12-20).

- **No service of our own.** The bridge installs no launchd, systemd or Windows service. The only template is the
  headless-VM doc's hand-written systemd unit (`docs/SETUP_HEADLESS_VM.md:149-151`, `Restart=always`); macOS and
  Windows users write their own.
- **Detection is partial.**
  - systemd sets `INVOCATION_ID` (and `NOTIFY_SOCKET` only for `Type=notify`), which reliably says "under systemd".
  - launchd sets `XPC_SERVICE_NAME`, but Terminal shells inherit a value too, so it can't tell a LaunchAgent from a
    terminal run.
  - A Windows service has no signal we use.
- **Restart-on-exit depends on config we can't read reliably.** Exiting cleanly only brings the bridge back under
  systemd `Restart=always` or `Restart=on-success`, not the default `Restart=no` or `on-failure`. Under launchd it
  needs `KeepAlive` true, not `KeepAlive {SuccessfulExit=false}`.
  - On Linux the unit's policy could be read (`systemctl show -p Restart` for the unit named in `/proc/self/cgroup`).
  - macOS offers no equivalent for an arbitrary user plist.
  - A wrong guess exits the bridge and leaves the computer unreachable from the phone. That is the one failure the
    phone can't recover from.
- **Running sessions.** An exit stops every running session, as the Desktop restart does, so the confirm sheet says so.
- **Step 4b.** On Linux only, a bridge under systemd (`INVOCATION_ID` or `NOTIFY_SOCKET`) reads its unit from the
  unified cgroup line, which must end in that `.service`, then one `systemctl [--user] show` of `Restart`,
  `RemainAfterExit`, `RestartPreventExitStatus` and `MainPID`. All platform reads sit behind `SystemdUnitApi`.
  - The restart is offered only when `MainPID` is this process, `RemainAfterExit=no`, exit status 0 isn't in
    `RestartPreventExitStatus`, and `Restart=` is `always` or `on-success`.
  - Every known `Restart=` and `RemainAfterExit=` value is matched explicitly; an unknown one goes to `Log.e`.
  - Any other doubt (no unit, a scope, a sub-cgroup, `systemctl` exiting nonzero, which is logged with its exit code
    and stderr) answers no.
  - `installed` then carries `restartable: true`. The row says "Restart to update", and its sheet's "Restart now"
    calls `POST /host-update/restart`. That answers 202 and exits cleanly with code 0 a second later, so the 202
    leaves first. It answers 409 where the bridge can't restart.
  - macOS and Windows keep the manual restart sheet.

## Plan review

An architecture review sub-agent (opus) reviewed the first draft on 2026-12-20, and its valid findings were applied:

- Running `ManualUpdateService` inside the running bridge would share the fixed staging folder with the background
  cycle, could report "Up to date" over a pending install, and couldn't repeat `_handleApplied`. It was replaced by
  `UpdateService.runNow()` plus a pending-install read before every check.
- The `unknown` values were dropped from the lockstep control enums.
- The exhaustive switch sites are now listed.
- The `kind` mapping was later dropped entirely (independent review item 7).
- `developmentBuild` is marked Desktop-only.
- Its finding that a track change applies only after a restart is kept as the existing documented behavior.

The PR Reviewer and an independent review of #3497 at 0d58b0b01a found more. All of it is folded in above:

- a second apply after a failed record write, and a false "Up to date" from the release cache (fac6152102);
- background installs not reaching the phone;
- a row that could stick on "Checking…" (POST now answers `202`; status only from SSE and `GET`);
- explicit outcomes for silent exits;
- a restart-only sheet;
- the reconciliation gate;
- unknown values reported once per kind;
- dropping `kind`;
- availability sent before a `ready` answer;
- the Sparkle no-UI analysis;
- verification setup notes.
