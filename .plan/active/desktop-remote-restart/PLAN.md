# Restart a Desktop-supervised bridge to update, from the phone

## Goal

When Sesori Desktop has downloaded and verified an update, a phone connected to that computer's bridge can restart
Desktop into it, either now or once the computer has been idle for 15 minutes. Today the phone only shows the manual
steps sheet, so an update waits until someone is at the computer.

## Decisions aligned with the user (final)

1. Only Desktop-supervised bridges get the phone action. CLI bridges keep the existing steps sheet unchanged. An older
   bridge or Desktop that can't support it shows no new row.
2. A row in the phone's Bridge settings section, for example "Sesori Desktop 1.11.0 is ready · Restart to update".
   While an update waits, the Settings entry point carries a small, quiet, muted dot (no red). Tapping the row opens a
   confirm sheet. No new top-bar buttons. Shared `module_app_ui` widgets, so phone and desktop look alike. Desktop's
   own Settings update row stays as it is.
3. The confirm sheet says how many running sessions would be interrupted and offers **Restart now**, **Restart when
   idle** and **Cancel**. "When idle" means no session has run for a continuous 15 minutes; any activity resets the
   clock. While a restart is pending, the row shows it and lets the user cancel it.
4. The phone can only trigger a restart into an update Desktop has already downloaded and verified. It never picks a
   version or a URL. Local E2E and managed postures stay intact.

## Scope

In: the shared wire contract, the supervised bridge's idle wait and routes, Desktop publishing its ready update and
accepting a restart over the existing loopback control channel, the phone row, confirm sheet, Settings dot and one
analytics event, and regression docs.

Out: CLI bridges, choosing versions, persisting a pending restart, a Desktop acknowledgement, a dot on desktop
surfaces, and any change to Desktop's own update rows.

## Current behavior and code anchors

- Desktop owns its update engine. `DesktopUpdateService` (`client/module_desktop_core/lib/src/services/`) exposes
  `states` (`DesktopUpdateIdle | Ready(version, internalBuildNumber) | ManagedBySystem | Unavailable`) and
  `restartRequests` (today only Sparkle's menu). `BridgeControlCubit` consumes `restartRequests`, ignores them while
  controls are locked, and otherwise runs `restartToUpdate()`, the same exit Desktop's own Settings row uses.
- Desktop and its helper bridge talk over the authenticated loopback control channel: `ControlMessage`
  (`shared/sesori_shared/lib/src/protocol/control_message.dart`), decoded once on each side by
  `BridgeControlMessageDispatcher` (bridge) and `ControlMessageDispatcher` (Desktop). Both ends ship in one bundle and
  change in lockstep. Each side already ignores wrong-direction variants in a grouped case.
- `HealthResponse.bridgeKind` (`desktop` / `cli`) tells the phone what supervises the bridge; `BridgeKindCubit`
  follows it. `BridgeSettingsSection` (`client/module_app_ui/lib/src/features/settings/widgets/`) renders keyed rows
  through `PregoAnimatedList`, dims them while offline, and opens `showBridgeUpdateSheet` for the manual steps.
- The bridge's `Orchestrator._feedLocalObservers` already hands every `projects.summary` to `ControlStatusNotifier`.
  `ActiveSessionRunningCalculator` is the shared running rule. The phone's `SseEventTracker.currentSessionActivity`
  carries the same running facts.
- `ActiveBridgeLocality` tells a desktop client whether the connected bridge is its own; on the phone it never is.

## Design

### Ownership

| State | Owner | Lifetime |
| --- | --- | --- |
| Which verified update is ready | `DesktopUpdateService` (Desktop) | Desktop process |
| Last ready update Desktop reported, the pending "when idle" request and its timer | New bridge `DesktopUpdateRestartService` | Bridge process, in memory |
| What the row shows | New phone `DesktopRestartOfferCubit` (module_core) | Current connection target |

A pending "when idle" request lives only in the bridge's memory. A bridge restart drops it, and the row then shows
plain "ready" again. A Desktop restart applies the update anyway. This is documented, not persisted.

### Loopback control messages (internal, lockstep, no compatibility)

- GUI → helper `update_availability({DesktopUpdateVersion? ready})`. Desktop sends it when the channel connects and
  whenever `states` changes. `ready` is null for every non-Ready state. Repeats are harmless.
- helper → GUI `restart_to_update()`. Desktop's dispatcher calls `DesktopUpdateService.requestRemoteRestart()`, which
  emits into `restartRequests` only while `currentState is DesktopUpdateReady` and logs a drop otherwise.
  `BridgeControlCubit` keeps owning the exit and its locked-controls check, unchanged.
- `DesktopUpdateVersion({required String version, required int? internalBuildNumber})` is a shared model used by both
  the control message and the client wire, so the phone can format the version exactly like Desktop does.

### Client ↔ bridge wire contract (models in `shared/sesori_shared/lib/src/models/sesori/`)

- `DesktopUpdateOffer`, Freezed union on `status`, `fallbackUnion: "none"`:
  `none()`, `ready({required DesktopUpdateVersion update})`,
  `restartWhenIdle({required DesktopUpdateVersion update})`. A future status an old phone doesn't know reads as
  `none` and hides the row.
- `RestartToUpdateRequest({required DesktopRestartTiming timing})`, with `enum DesktopRestartTiming { now, whenIdle }`
  (`now`, `when_idle`).
- Routes, registered only when the bridge is supervised:
  - `GET /desktop-update` returns the current `DesktopUpdateOffer`.
  - `POST /desktop-update/restart` with `RestartToUpdateRequest` returns the resulting offer. It returns `409` when
    Desktop has no ready update, and `503` when a "now" request can't reach Desktop.
  - `DELETE /desktop-update/restart` (no body) cancels a pending "when idle" request and returns the offer.
- SSE `desktopUpdate.changed({required DesktopUpdateOffer offer})`, emitted on every offer change. Older phones skip
  unknown event types.
- Compatibility: a new phone against an older or CLI bridge gets `404` from `GET /desktop-update` and shows no row; an
  older phone against a new bridge never calls the routes and ignores the event. No `@Default` or compatibility
  comment is needed because no existing field changes.

### Bridge: `DesktopUpdateRestartService` (`bridge/app/lib/src/services/`)

Constructed in `BridgeRuntimeRunner`'s supervised block over the existing `ControlChannelClient`, registered with the
shutdown coordinator, passed to `BridgeControlMessageDispatcher` (inbound `update_availability`) and to `Orchestrator`
as nullable (routes, SSE, projects summary).

- Mutable parts: a `BehaviorSubject<DesktopUpdateOffer>`, a `Timer?` and the last running count.
- `handleUpdateAvailability(ready)`: null sets `none` and cancels the timer; otherwise sets `ready(update)`, or keeps a
  pending `restartWhenIdle` with the new version.
- `handleProjectsSummary(summary)`: counts running sessions with `ActiveSessionRunningCalculator`. While pending, a
  running session cancels the timer, and reaching zero starts a fresh 15-minute timer.
- `requestRestart(timing)` throws `DesktopUpdateNotReadyException` when the offer is `none`. `now` cancels any timer
  and sends `restart_to_update`. A `ControlChannelNotConnectedException` from that send propagates, and the offer is
  unchanged. `whenIdle` sets `restartWhenIdle` and starts the timer at once if nothing runs. The POST handler maps the
  first exception to `409` and the second to `503`.
- `cancelPendingRestart()` returns to `ready` and cancels the timer.
- When the timer fires, the service sends `restart_to_update` and always returns the offer to `ready`, whether or not
  the send succeeded. So a restart Desktop drops never leaves a stuck "when idle" row. A failed send is logged.
- `Orchestrator` maps offer changes to `desktopUpdate.changed` through `_enqueueWireEvent`, the same path as
  `scheduledTasks.changed`. The new SSE variant goes into every exhaustive switch.

### Desktop

- `ControlCommandRepository.reportUpdateAvailability({required DesktopUpdateState state})` maps Ready to
  `DesktopUpdateVersion` and every other state to null, then sends through `ControlChannelApi` like the other outbound
  commands.
- A new `DesktopUpdateAvailabilityNotifier` (`control/`, `@lazySingleton`, started next to the dispatcher) combines
  `ControlChannelServer.helperConnectionStream` with `DesktopUpdateService.states`. While a helper is connected it
  reports through the repository, and it logs a `ControlHelperNotConnectedException` that loses a race.
- `ControlMessageDispatcher` only gains the inbound case that sends `restart_to_update` to
  `DesktopUpdateService.requestRemoteRestart()`.
- `DesktopUpdateService` merges a private `PublishSubject<void>` for remote requests into `restartRequests`.

### Phone and shared client

- module_core `DesktopUpdateOfferApi` → `DesktopUpdateOfferRepository` → `DesktopRestartOfferCubit`, following
  `BridgeSettingsRepository`.
  - The repository returns sealed results, so the cubit never reads HTTP codes: `Offer(offer)`, `Unsupported` for a
    `404`, `NoUpdate` for a `409`, and `Failed(error)`.
- The cubit fetches on `ConnectionConnected` when `health.bridgeKind == desktop` and
  `!activeBridgeLocality.isLocalBridge(bridgeId)`, then follows `desktopUpdate.changed`. It keeps the last state for the
  same target while reconnecting or offline, so the dimmed row stays put, and resets on a target change or disconnect.
  - Sealed state:
    - `Hidden`.
    - `Ready({update, runningSessionCount, busy})` and `Scheduled({update, runningSessionCount, busy})`. `busy` is set
      only while that variant's own request is in flight, and disables its actions.
    - `Restarting({update})`, a local state after an accepted "now", which holds until the connection changes.
  - A failed request (including `503`) shows the shared error toast and keeps the prior state; it never enters
    `Restarting`. `NoUpdate` refetches.
  - `runningSessionCount` counts the entries with `isRunning` in `SseEventTracker.sessionActivity`, a live stream, so
    an open sheet reads it from the cubit state and stays current.
  - The cubit sends `desktop_restart_requested` through `ProductAnalyticsService` after an accepted POST, as
    `ScheduledTaskEditorCubit` does.
  - The cubit is provided at both app roots, next to `BridgeKindCubit`.
- module_app_ui:
  - One keyed row, first in `BridgeSettingsSection`. Ready shows "Sesori Desktop X is ready" and "Restart to update"
    with a chevron, and opens the confirm sheet. Scheduled shows "Restarts after 15 quiet minutes" with a trailing
    Cancel, and a row tap opens the sheet's pending variant with Restart now, Cancel scheduled restart and Close.
    Restarting shows a spinner and doesn't respond to taps.
  - The confirm sheet is a `showPregoModal` with the running-sessions sentence and full-width `PregoButtonsSolid`
    buttons, following the yolo-chip pattern.
  - The muted dot uses `PregoNavStatus.offline`'s `fgDisabledSubtle` at 6 px, on the Settings gear in
    `SessionsHomeView` (module_app_ui) and in the `client/app` shell widget
    `client/app/lib/features/home/home_sidebar_footer.dart`. Both read the root cubit. Desktop shows the row only for
    remote Desktop bridges, because locality hides its own bridge, and gets no dot.
- Copy goes in `app_en.arb`, run through gen-l10n and reusing `desktopUpdatesInternalBuildVersion` for the version.
- Analytics answers one product question: do people restart now or when idle? `desktop_restart_requested` with pinned
  `timing` (`now`, `when_idle`) fires after the bridge accepts the POST. It is phone-only; Desktop's delivery service
  maps it to `null`, so the auth-server allowlist doesn't change. It is added to the deferred candidates if that list
  requires it, and to `docs/regression/analytics.md` and `client/app/docs/PRODUCT_ANALYTICS_DISCLOSURE.md`. The
  `add-analytics` skill is loaded in step 4.

### Security posture

The routes go through the existing authenticated, E2E-encrypted request pipeline, with no new auth path. The only
effect a client can cause is Desktop's existing restart-to-update into the update it already verified. No version, URL
or path crosses from the phone. Desktop re-checks `DesktopUpdateReady` itself and keeps its locked-controls gate.

## Complexity budget

- New mutable parts, each with a single owner:
  - the bridge service's subject, timer and running count;
  - Desktop's remote-request subject and the availability notifier's subscription;
  - the phone cubit's state and its connection, SSE and activity subscriptions.
- Deliberately not added: persistence of a pending request, a wire "restarting" state, a Desktop acknowledgement or
  retry, DebugServer routes, CLI support, a desktop dot, a "cleared" control message (the nullable `ready` covers it),
  or a version in `restart_to_update`.

## Accepted limitations (evidence level: none observed; ordinary flows considered)

- A bridge restart while a "when idle" request waits drops it; the row returns to "ready".
- A "now" restart Desktop drops because its controls are locked (mid-login or logout) leaves the phone's local
  "Restarting" until the connection changes. Desktop logs the drop.
- A phone that was offline when the timer fired sees the bridge disappear and come back on the new version.

## Steps

| Step | Title | Content |
| --- | --- | --- |
| 1 | 🌱 `[desktop-remote-restart] Plan restarting Desktop into an update from the phone [step 1/6]` | This plan |
| 2 | 🚧 `[desktop-remote-restart] Let a supervised bridge restart Desktop into its update [step 2/6]` | Shared models, control messages and SSE variant; bridge service, routes, dispatcher, runner and orchestrator wiring, every exhaustive SSE switch; tests with `fake_async` |
| 3 | 🌿 `[desktop-remote-restart] Report Desktop's ready update to its bridge and accept restarts [step 3/6]` | Desktop dispatcher push and inbound handling, `requestRemoteRestart`; tests with a fake update engine |
| 4 | ⚙️ `[desktop-remote-restart] Restart Desktop into its update from the phone [step 4/6]` | API, repository, cubit, row, sheet, dot, l10n, analytics, unit and widget tests, fixture screenshots |
| 5 | 🌱 `[desktop-remote-restart] Reconcile the regression docs [step 5/6]` | `bridge-installation-and-updates.md`, `desktop-bridge-supervision.md`, `desktop-distribution.md` |
| 6 | 🌱 `[desktop-remote-restart] Verify and retire the plan [step 6/6]` | Run the matrix below, record it, move the plan to `.plan/completed/` |

Steps 2 and 3 can be one PR if together they stay under the soft cap. Generated Freezed output is reported separately
from authored lines. Step 4 can stack on step 2's branch once the wire models exist.

## Verification

Highest level: L3, through these boundaries.

| Cell | Boundary | Proof |
| --- | --- | --- |
| Idle clock, reset on activity, cancel, version change, clear, failed send | Automated (bridge) | `DesktopUpdateRestartService` tests with `fake_async` |
| Routes, `404` without supervision, `409` without an update, SSE emission | Automated (bridge) | Handler and orchestrator tests |
| Desktop push on connect and change, restart only while Ready, lock gate kept | Automated (Desktop) | Dispatcher and service tests with a fake update engine |
| Phone states, hiding for CLI, outdated and local bridges, keeping the row offline, error toast, analytics | Automated (client) | Cubit, repository and widget tests |
| Ready row, confirm sheet with count, schedule then cancel, restart now, settings dot | Client end to end, iOS simulator | Headless simulator against a source bridge run with `--control-url` and a small fake Desktop control peer (Bearer secret, dev-slot token, pushes `update_availability`, records `restart_to_update`), with an isolated HOME and data dir under `env -i` |

A real packaged Desktop applying an update stays covered by `desktop-distribution.md`. This feature reuses that exit
path unchanged, so retirement doesn't require a packaged cell.

## Regression docs

Update `docs/regression/bridge-installation-and-updates.md` for the phone row, sheet, dot and idle rule, and
`docs/regression/desktop-bridge-supervision.md` for the control messages and remote restart. Add a line to
`docs/regression/desktop-distribution.md` that the remote request uses the same restart path. Update
`docs/regression/analytics.md` for the event.

## Cleanup assessment

No relevant cleanup was found. The manual steps sheet still serves CLI bridges and Desktop bridges without a ready
update, and Desktop's own update rows are unchanged.

## Plan review

See `TRACKER.md`.
