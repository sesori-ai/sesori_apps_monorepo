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
   blocker to Sentry with `loge`, once per value per app session (a small in-memory set in the cubit), and the row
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
computers at once, restart support for command-line bridges, and an "Update now" on the outdated-bridge home surface.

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
  const factory failed({required String detail}) = HostUpdateFailed; // detail: the bridge's existing human-readable reason
  const factory unknown() = HostUpdateUnknown;               // a newer bridge's status
}

enum HostUpdateBlocker { developmentBuild, notManagedInstall, npmPackagePayload, unknown }
```

- `GET /host-update` returns `HostUpdateStatus`.
- `POST /host-update/check` (no body) starts a check, or joins a running one, and returns the status (`checking`).
  It never blocks on the check: a Velopack or Sparkle download can take minutes, longer than a relay request.
- SSE `hostUpdate.changed({required HostUpdateStatus status})` is added to every exhaustive SSE switch. Older phones
  skip unknown events.
- A Desktop update becoming ready still arrives as the existing `desktopUpdate.changed` offer.
- Compatibility: no existing wire field changes, so no `@Default` and no compatibility comment are needed.

### Loopback control (Desktop and its helper, lockstep in one bundle, no compatibility)

- helper → GUI `check_for_updates()`.
- GUI → helper `update_check_finished({required DesktopUpdateCheckResult result})`, with
  `enum DesktopUpdateCheckResult { ready, upToDate, systemManaged, failed }`.
- The existing `update_availability` gains `required DesktopUpdateKind kind`, with
  `enum DesktopUpdateKind { selfUpdating, systemManaged, developmentBuild }`. This lets the bridge answer `GET` before
  any check. It maps explicitly from `DesktopInstallKind`: `macosSparkle` and `velopack` are `selfUpdating`,
  `linuxPackage` is `systemManaged`, and `development` is `developmentBuild`.

### Bridge: `HostUpdateService` (`bridge/app/lib/src/services/host_update_service.dart`)

- Mutable parts: a `BehaviorSubject<HostUpdateStatus>` and one `Future<void>? _running`. A second `check()` while one
  runs returns without starting another.
- A backend interface with two implementations, chosen once in `BridgeRuntimeRunner` from `options.isSupervised`:
  - `CliHostUpdateBackend`, over the runner's existing `UpdateService` and the attempt repository from the same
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
      (`noNewerRelease`, `applied(version)`, `lockBusy`, `failed(reason)`) instead of `void`. The background caller
      keeps its quiet logging. `runNow()` shares one in-flight future with the periodic cycle, skips only the
      `SESORI_NO_UPDATE`/CI suppressors, and reuses `_handleApplied`. It also reports a transient network error or a
      rate limit as `failed`, where the background cycle stays quiet. Outcomes map explicitly:

      | `UpdateCycleOutcome` | Status |
      | --- | --- |
      | `applied(version)` | `installed(version)` |
      | `noNewerRelease` | `upToDate` |
      | `lockBusy` | `failed` ("another update is already running on this computer", e.g. `sesori-bridge update` in a terminal) |
      | `failed(reason)` | `failed(reason)` |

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
  - `DesktopHostUpdateBackend`.
    - Initial status follows the last `update_availability.kind`: `selfUpdating` gives `idle`, `systemManaged` gives
      `systemManaged`, and `developmentBuild` gives `cannotUpdate(developmentBuild)`. Before the first report it is
      `idle`.
    - A check sends `check_for_updates` and waits for `update_check_finished`, bounded by a 15-minute timeout so a
      lost answer can't hang the row.
    - Results map explicitly: `ready` gives `idle` (the restart offer row takes over), `upToDate` gives `upToDate`,
      `systemManaged` gives `systemManaged`, and `failed` gives `failed("Sesori Desktop couldn't check for updates")`.
    - A `ControlChannelNotConnectedException` gives `failed("couldn't reach Sesori Desktop")`. A supervised bridge
      exits when the channel stays down (`control_channel_loss_listener.dart`), so the timeout only covers a lost
      reply.
    - The bridge's `BridgeControlMessageDispatcher` hands `update_check_finished` and the `kind` to this backend. The
      existing `DesktopUpdateRestartService` keeps the `ready` field.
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
  - `development` gives `failed`, though that is unreachable, because the bridge reports `cannotUpdate` first.

  The dispatcher replies through `ControlCommandRepository.reportCheckFinished(...)`.
- `ControlCommandRepository.reportUpdateAvailability` adds `kind`, mapped from `installKind` with an exhaustive switch.
  It uses the install kind rather than the state, because a Linux package install shows `Ready` while an update waits
  and still needs `systemManaged`.
- Desktop's own Settings rows and Sparkle UI don't change. A remote check runs Sparkle's background check, which shows
  no window.

### Phone and shared client

- module_core follows the `DesktopUpdateOffer*` pattern: `HostUpdateApi` → `HostUpdateRepository` → `HostUpdateCubit`.
  - The repository returns sealed results: `Status(status)`, `Unsupported` for a `404`, and `Failed(error)`.
  - The cubit fetches on `ConnectionConnected`, except for a desktop client's own local bridge
    (`ActiveBridgeLocality`), which keeps Desktop's own rows. It then follows `hostUpdate.changed`. It keeps the last
    state while reconnecting or offline, and resets on a target change or disconnect.
  - It is provided at both app roots, next to `DesktopRestartOfferCubit`.
  - State is sealed: `Hidden`, `BridgeTooOld`, and `Shown({required HostUpdateStatus status, required bool requesting})`.
- module_app_ui `HostUpdateRow`, in the restart row's slot. It shows `DesktopRestartRow` while the offer is not hidden,
  and otherwise the update row. Every status maps to a subtitle and a tap, and no tap is ignored:

  | State | Subtitle (draft copy, see Q4) | Tap |
  | --- | --- | --- |
  | `idle` | "Check for updates" | start check |
  | `checking` / `requesting` | "Checking and installing…" with spinner | toast "Already checking for updates" |
  | `upToDate` | "Up to date" | check again |
  | `installed(v)` | "Sesori Bridge v installed · Restart the bridge on that computer to finish" | open the manual restart steps |
  | `systemManaged` | "Updates come through the system's software updates" | check (notices an installed package) |
  | `cannotUpdate(r)` | per-reason sentence | open the manual steps sheet |
  | `failed(detail)` | "Couldn't update" plus selectable detail | check again |
  | `BridgeTooOld` (`404`) | "Update the bridge to check from here" | open the manual steps sheet |
  | `unknown` status or blocker | "Couldn't read the update status" (reported once per value via `loge`) | open the manual steps sheet |
  | any, while offline | row dimmed as today | toast "That computer is offline" |

  A failed `POST` shows the shared error toast and keeps the prior state.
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
  - the last Desktop `kind`;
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
- A command-line bridge never restarts from the phone. The user restarts it, or its launchd/systemd service, on the
  computer.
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
| 3 | 🌿 `[phone-host-updates] Answer a remote update check in Sesori Desktop [step 3/6]` | Dispatcher case, `checkForRemote`, `kind` in availability; tests with a fake update engine |
| 4 | ⚙️ `[phone-host-updates] Check for and install computer updates from the phone [step 4/6]` | API, repository, cubit, `HostUpdateRow`, l10n, unit and widget tests, fixture screenshots |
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
  - Desktop backend with `fake_async`: every result, the 15-minute timeout, and the channel not being connected.
  - Handler and orchestrator tests, and model round-trips including the `unknown` fallbacks.
- Step 3: dispatcher and service tests over every `DesktopInstallKind`, the check result mapping, and `kind` reported on
  connect and on change.
- Step 4:
  - Cubit: hiding for a local bridge, `404` giving `BridgeTooOld`, kept while offline, reset on a target change, SSE
    following, a failed POST giving a toast with the state kept, and an unknown status or blocker logged with `loge` once per value and shown as "Couldn't read the update status".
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
| Desktop check answer and kind | Automated (Desktop) | Step 3 tests |
| Row states, taps, toasts, precedence | Automated (client) | Step 4 tests |
| CLI: check installs a newer release, row shows installed | iOS simulator, sandboxed CLI bridge | A branch bridge built with a lowered `bridgeVersion`, uncommitted, in the test worktree only. It is placed at the sandbox HOME's managed path with a managed manifest. Check → "Checking…" → installed, and the sandbox install root holds the latest stable release and an `appliedPendingActivation` record |
| CLI: up to date, then cannot update | iOS simulator, sandboxed CLI bridge | The same setup at the latest version shows up to date. A plain source run (not managed) shows cannot update, and the tap opens the manual sheet |
| Desktop: check finds an update, restart row takes over | iOS simulator, source bridge with `--control-url` and the fake Desktop control peer from `desktop-remote-restart` | The peer records `check_for_updates`, answers `update_check_finished(ready)` and pushes `update_availability`. The row switches to "Sesori Desktop X is ready · Restart to update". A second run answers `failed` and the row shows the error |
| Offline and busy taps | iOS simulator | With the bridge stopped, a tap shows the offline toast. A tap while checking shows the busy toast |
| Older bridge | iOS simulator, origin/main bridge in the sandbox | The row says the bridge must be updated first, and a tap opens the manual sheet |

A real packaged Desktop applying an update stays covered by `desktop-distribution.md`. This feature reuses that
check-and-exit path unchanged, so retirement needs no packaged cell.

## Regression docs

- `docs/regression/bridge-installation-and-updates.md`: the update row, its states and taps, CLI install from the phone,
  user-initiated semantics, the older-bridge fallback, and L2/L3 rows.
- `docs/regression/desktop-bridge-supervision.md`: `check_for_updates`, `update_check_finished`, and `kind`.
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
- **Restart for command-line bridges where safe.** For example, a bridge running under launchd/systemd with
  keep-alive could exit cleanly and let the service bring it back. That needs reliable supervisor detection, so it
  waits for evidence that users want it.
- **"Update now" on the outdated-bridge home surface.** Once most bridges serve `/host-update`, the home screen's
  "bridge must be updated" surface can offer the action directly instead of only manual steps.

## Open questions (Q1–Q4 pending with the user; Q5–Q6 decided)

- Q1. Where the control lives:
  - (a) the first row of the computer's Bridge settings section, in the restart row's slot (recommended);
  - (b) the Computers page, per computer;
  - (c) both.
- Q2. For a command-line bridge, is install a separate tap?
  - (a) one tap: "Check for updates" checks and installs, and restart stays separate where supported (recommended);
  - (b) check first, then an "Install <version>" button.
- Q3. After a command-line install (restart unsupported):
  - (a) "Sesori Bridge X installed · Restart the bridge on that computer to finish", where a tap opens the restart
    steps (recommended);
  - (b) a quiet "Installed, applies on next start" with no tap.
- Q4. Row copy (title "Updates", subtitles as in the table above):
  - (a) approve as drafted (recommended);
  - (b) shorter labels, such as "Check", "Checking…", "Up to date", "Installed, restart to finish".

Decided by Sesori on 2026-12-20 (no longer open):

- Q5. Desktop's "Automatic updates" toggle on the phone goes to a later phase.
- Q6. An installed command-line update gets no Settings-gear dot.

Q1–Q4 are pending on the user's question page; implement the recommended options until answered, and fold the answers
in when they arrive.

## Plan review

An architecture review sub-agent (opus) reviewed the first draft on 2026-12-20, and its valid findings were applied:

- Running `ManualUpdateService` inside the running bridge would share the fixed staging folder with the background
  cycle, could report "Up to date" over a pending install, and couldn't repeat `_handleApplied`. It was replaced by
  `UpdateService.runNow()` plus a pending-install read before every check.
- The `unknown` values were dropped from the lockstep control enums.
- The exhaustive switch sites are now listed.
- The `kind` mapping stays on the install kind, for Linux `Ready`.
- `developmentBuild` is marked Desktop-only.
- Its finding that a track change applies only after a restart is kept as the existing documented behavior.

The revised version was not reviewed again; routine edits don't require it.
