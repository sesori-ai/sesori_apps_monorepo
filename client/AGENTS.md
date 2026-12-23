# Client Workspace — Agent Rules

This file covers client-specific guidance for the mobile and desktop apps,
and shared client modules. For general architecture, layering, class suffixes,
cohesion rules, commit discipline, and review workflow, see the repo-root
`AGENTS.md`.

## Commands

```bash
dart pub get                                              # from client/ — installs all modules
dart analyze                                              # run per workspace member
cd app && flutter test                                    # mobile shell tests
cd desktop && flutter test                                # desktop shell tests
cd module_app_ui && flutter test                          # shared Flutter UI tests
cd module_core && dart test                               # pure Dart tests
cd module_auth && dart test                               # pure Dart tests
cd module_persistence && dart test                        # typed persistence contract tests
cd module_prego && flutter test                           # shared Flutter design-system tests
cd module_desktop_core && dart test                       # pure Dart desktop tests
dart run build_runner build --delete-conflicting-outputs  # per module, after modifying annotated classes
```

## Module Dependency Direction

```
client/app ───────────────→ module_app_ui ─┐
     │                         │            │
     └→ module_prego ←─────────┘            ├→ module_core → module_auth → sesori_shared
                                            │
client/desktop ───────────→ module_app_ui ───┤
     │                                      │
     ├→ module_desktop_core ─────────────────┘
     │                         │
     │                         └→ sesori_shared
     └→ module_prego

module_core ──────────→ module_persistence ←────────── module_auth
client/app, client/desktop ────┘
```

`module_persistence` is lower-level pure-Dart infrastructure for the shared
mobile/desktop persistence implementation: typed key contracts, Drift schema and
APIs, cryptography and the key-owning secure repository. It must not depend on
auth, core, desktop-core or Flutter. Domain keys/serialization stay in auth/core;
shells supply native master-key access, storage scope and a persistent directory
with the appropriate backup policy. Temporary public-mobile data migration stays
isolated and explicitly deprecated in core, never inside normal repositories.
Auth/core consume its typed repositories on both clients. Shells register the
build-mode scope and lazy native master/directory capabilities before shared
persistence. Production mobile awaits the deprecated importer before consumers;
development and desktop never resolve it. Failed import attempts a scoped reset
before normal startup: clear destination data, replace its master, clear the old
namespace and mark migration handled after reset succeeds. The existing completion
key uses absence for import, false for pending destructive recovery and true for
handled. Persist false before destruction and preserve it atomically during
preference clearing. Incomplete recovery blocks secret use in the cache owner;
cold launch retries reset, never legacy import. Recovery failures reach the app
log. Normal account analytics rules
apply after login; there is no separate recovery-consent state.

`module_app_ui` owns shared Flutter localization, context, route-presentation,
settings/harness-management screens, and adaptive-screen foundations above
`module_core`. Product shells own DI, platform adapters, navigation callbacks,
and surface-specific composition. The one exception: a Flutter implementation
of a `module_core` platform interface that both shells use unchanged may live in
`module_app_ui/lib/src/platform/` with the platform plugins it needs, exported
only as a composition entry point (a factory such as `createFlutterVoiceCapture`
or `createFlutterImageClipboard`, or the adapter class itself when it has no
internal seam, such as `GoRouterRouteDispatcher`). Its plugin seams stay
private. Shells still register it in DI and own any shell-specific native code.

NEVER reverse this. NEVER skip layers. `client/app` and `client/desktop` may
have `module_auth` as a pubspec dependency solely for the
`configureAuthDependencies(getIt)` DI call — they MUST NOT import `module_auth`
types in source code outside that DI call. All auth functionality is accessed
through `module_core` interfaces. `module_core` MUST NOT depend on
`module_desktop_core`. Product shells may import `module_prego` directly for
shell-owned presentation. `module_app_ui` may depend on `module_core`,
`module_prego`, `sesori_shared`, direct Flutter UI dependencies, and the
platform plugins of shared platform implementations; it must not
import product shells or `module_desktop_core`.

Reusable visual primitives belong in `module_prego`, including any native
plugin renderer they require. Keep registration automatic through the package's
Flutter plugin metadata; mobile and desktop shells consume the exported widget
and must not duplicate it or register its platform view manually.

Before shipping a platform-view-backed visual primitive, profile its real
lifecycle on every target it enables: repeated insertion/removal, clipping, and
scrolling into and out of view. Verify surrounding blur, glass, and composited
content as well as the native view itself. A static fixture, successful build,
or idle power result is insufficient when the production UI changes the view
hierarchy; use the Flutter renderer if platform-view lifecycle destabilizes the
scene or lowers visible animation cadence.

Plugin identity is non-null inside client APIs, repositories, services, and
cubits. `legacyMissingPluginId` is the concrete OpenCode identity because only
OpenCode predates plugin attribution; use it only at flows that genuinely have
no plugin identity context. Otherwise pass the selected or session-derived id
through unchanged. Project-only request DTOs carry only `projectId`; composer
operations use the dedicated plugin-scoped request DTO.

## Testing

- `flutter test` from `app/`
- `dart test` from `module_core/`, `module_auth/`, and `module_persistence/`
- `flutter test` from `module_prego/` and `module_app_ui/`
- `flutter test` from `desktop/` and `dart test` from `module_desktop_core/`
- Cubits in `module_core/` and `module_desktop_core/` must be testable without Flutter. Use fake streams and fake services, not `WidgetTester`.

## DI

Mobile init in `app/lib/core/di/injection.dart`:

1. Register the build-mode scope and `getIt.init()` — platform capabilities
2. `configurePersistenceDependencies(getIt: getIt)` — shared SQL/crypto repositories
3. `configureAuthDependencies(getIt)` — auth module
4. `configureCoreDependencies(getIt)` — core module
5. Production only: await deprecated native import before resolving consumers
6. Prepare/register analytics runtime, then resolve thumbnail and normal consumers

New services register in their module's `configure*Dependencies()` function, not in `app/`. Respect the init order — a core service cannot depend on something that hasn't been registered yet.

Desktop uses five phases, without mobile migration:

1. Desktop platform capabilities and build-mode scope
2. `configurePersistenceDependencies(getIt: getIt)`
3. `configureAuthDependencies(getIt)`
4. `configureCoreDependencies(getIt)`
5. `configureDesktopCoreDependencies(getIt)`

Retain primary-process admission before storage I/O. Desktop analytics is enabled only in release builds with a compiled
bundle identity.

Desktop services register in `module_desktop_core`, not in `client/desktop`.

## State Management

BLoC/Cubit only. Mobile cubits live in `module_core/lib/src/cubits/`; desktop
cubits live in `module_desktop_core/lib/src/cubits/`. Cubits never live in
Flutter product shells (`client/app` or `client/desktop`). Cubits are NOT
registered in DI — construct them in `BlocProvider(create:)`, resolving their
service dependencies via `getIt<>()` inside the create closure.

Splash/startup cubits must stay local-only and fast. Do not call auth-server validation (`/auth/me`), token refresh, relay connection, or any other network operation from splash. Splash may only inspect locally stored auth state/tokens to choose the initial route; destination screens/services own network validation and error handling.

Cubits orchestrate: they call services/repositories and emit state. They MUST NOT:

- Import from `api/` (go through a repository or service)
- Perform HTTP calls directly
- Depend on other cubits
- Hold business logic that belongs in a Service

Shared widgets and cubits must remain backend-neutral. Do not add plugin-name checks or infer display semantics from capitalization, description length, whitespace, or similar payload-shape heuristics; concrete plugins normalize those fields before they cross the bridge contract.

For reactive state (connection, SSE events), mobile/shared cubits subscribe to
streams exposed by `ConnectionService`. Desktop control cubits may subscribe to
`module_desktop_core` tracker streams such as `BridgeStatusTracker` and
`BridgePromptTracker` while relay transport remains deferred. Never poll.

## Class Suffix Guidance

Root `AGENTS.md` has the full suffix vocabulary. Concrete client examples:

- **Platform abstractions** (in `module_core/lib/src/platform/` and `module_core/lib/src/foundation/platform/`) are interfaces named by capability: `UrlLauncher`, `LifecycleSource`, `RouteSource`, `NotificationCanceller`
- **Platform implementations** (in each shell's `lib/core/platform/`, or once in `module_app_ui/lib/src/platform/`
  when both shells use them unchanged) use `Adapter` or `Flutter*` prefix for the concrete Flutter version:
  `FlutterMasterKeyStore`, `FlutterUrlLauncher`, `AppLifecycleObserver`, shared `FlutterImageClipboard`
- **Transport Layer 0** uses `Client` / `Service`: `RelayClient` (raw WebSocket), `ConnectionService` (lifecycle + reconnect), `RelayHttpApiClient` (HTTP-over-relay)
- **Layer 1 APIs** use `Api`: `SessionApi`, `ProjectApi`, `VoiceApi`, `NotificationApi`
- **Layer 2 Repositories** use `Repository`: `SessionRepository`, `ProjectRepository`, `NotificationPreferencesRepository`
- **Layer 3 Services** use `Service`: `SessionLaunchService`, `SelectedComputerService`, `NotificationRegistrationService`
- **Layer 4 State** uses `Cubit`: `AllSessionsCubit`, `ProjectListCubit`, `LoginCubit`
- **Desktop Layer 0 capabilities** live in `module_desktop_core/lib/src/foundation/platform/`: `SystemTray`, `WindowHost`, `LaunchAtLogin`, `SparkleUpdateEngine`
- **Desktop process supervision** lives in `module_desktop_core`: `BridgeProcessRepository`, `BridgeProcessService`, `BridgeStatusTracker`, `BridgeControlCubit`

If a class doesn't fit one of these, reconsider its responsibilities before labeling it `Manager`, `Helper`, or `Wrapper`.

## Feature Checklist

Adding a new mobile feature follows the same shape every time:

1. **API** (if new endpoint): add a class in `module_core/lib/src/api/<thing>_api.dart` using the correct transport (`RelayHttpApiClient` for bridge, `AuthenticatedHttpApiClient` for auth server).
2. **Repository**: add `module_core/lib/src/repositories/<thing>_repository.dart`, even if it only delegates to one API. Map API DTOs to internal models here.
3. **Service** (only if there's real orchestration or business logic): add in `module_core/lib/src/services/`. Otherwise, the Cubit talks to the repository directly.
4. **Cubit**: add a folder under `module_core/lib/src/cubits/<feature>/` with the cubit and its state class. Subscribe to streams in the constructor, cancel subscriptions in `close()`.
5. **DI**: register new services/repositories/APIs in `module_core`'s `configureCoreDependencies`.
6. **Screen**: add `app/lib/features/<feature>/` with the screen widget. Wire the cubit via `BlocProvider(create: (_) => MyCubit(getIt(), getIt()))`.
7. **Route** (if new route): add the enum value to `AppRoute` in `module_core/lib/src/routing/`, then the route config in `app/lib/core/routing/`.

Screens NEVER instantiate services or call APIs directly. They consume cubit state via `BlocBuilder` / `BlocListener` and dispatch intents via cubit methods.

Adding a desktop-specific feature follows the same shape inside
`module_desktop_core`: API/storage/process boundary → repository/tracker →
service when orchestration is needed → cubit. `client/desktop` only wires the
cubit into Flutter widgets and provides concrete platform adapters.

## Pointer Cursor And Text Selection

Every new widget follows these two rules:

- **A tappable element shows the click cursor on desktop.** Material's
  `InkWell` and `InkResponse` default to the arrow on desktop, so give each one
  `mouseCursor: WidgetStateMouseCursor.clickable`; it falls back to the arrow
  while disabled. A raw `GestureDetector` that taps sits in a
  `MouseRegion(cursor: SystemMouseCursors.click)`, with
  `SystemMouseCursors.basic` while it has no tap. Prefer the shared primitives (`PregoTappable`, Prego
  buttons, `PregoGroupedRow`/surface tiles with `onTap`, composer chips), which
  already do this. Scrims and dismiss layers keep the arrow.
- **Read-only content text is selectable; controls are not.**
  - Desktop: the router gives every routed page one
    `PregoReadableSelectionArea(page: true)`, and so do pointer dialogs
    (`showPregoModal`, `showPregoModalRoute`) and the Settings window, so their
    text is selectable without per-widget wrapping. A click on blank space
    clears the selection, the enclosing page's too when it lands on an island's blank space.
    Controls stay out, or their label would be copied and
    show the text cursor over the hand, and a disabled or loading control's
    label stays out too: the shared tappable primitives and
    Material buttons (through the Prego theme) wrap their label in
    `SelectionContainer.disabled`, and every custom `InkWell` or tapping
    `GestureDetector` around text does the same. The toolbar band is not
    selectable, so a drag from it moves the window. A whole-row tap target
    whose text is worth copying (a To-do row, an option, a card) is no plain
    control: wrap it in `PregoSelectableTapTarget`, or pass
    `selectableText: true` to `PregoTappable` or `PregoGroupedRow`. On desktop a
    drag selects its text and a click still taps it with the hand cursor; on
    mobile its text stays out. A feature with its own selection (the
    chat transcript, side chat, question page, file preview) stands under
    `SelectionContainer.disabled` as an island, never as a second area nested
    in the page's. Text that stays built but hidden, as a kept-alive tab or a
    page covered by another, joins no selection: it lies under the shown text,
    and a drag there would select it.
  - Mobile: only content where copying makes sense is selectable, such as
    messages, To-do and page bodies, and detail text. Wrap it in
    `PregoReadableSelectionArea`. Lists and controls never answer a long press
    with a selection. On desktop such an area joins the page's area.

## Platform Abstraction

If a mobile feature needs a platform capability not already abstracted:

1. Define an abstract interface in `module_core/lib/src/foundation/platform/<capability>.dart`
2. Implement it in `app/lib/core/platform/flutter_<capability>.dart`, or once in `module_app_ui/lib/src/platform/` when desktop needs the same implementation
3. Register the implementation in DI phase 1 (`getIt.init()`)
4. Consume it from `module_core` via the interface — never reach for `package:flutter` from `module_core`

There is ONE production implementation per interface **per product/platform**.
Mobile adapters live in `client/app`; desktop adapters for shared `module_core`
interfaces live in `client/desktop`. An adapter both shells use unchanged lives
once in `module_app_ui/lib/src/platform/` (see above). Do not add factories, alternatives, or
abstract factories unless there is a real second production implementor for the
same product/platform (e.g., a test fake is NOT a second implementor — see "No
Pointless Interfaces" philosophy in the bridge AGENTS.md; `implements` works on
any class in Dart 3).

Desktop-only platform capabilities are defined in
`module_desktop_core/lib/src/foundation/platform/` and implemented in
`desktop/lib/core/platform/`. Do not put tray, window, updater, bridge-process,
or single-instance business logic in `client/desktop`.

Shared widgets in `module_app_ui` and `module_prego` don't branch on desktop vs
touch inline: a difference lives in metrics, in a behaviour wrapper in
`module_prego/lib/interactions/`, or in a desktop variant of the component. The
`avoid_interaction_mode_reads` lint reports any other read of
`PregoInteractionScope`, `PregoInteractionMode`, `isDesktopScale` or
`ComposerPresentation`; the shells, tests and the files that define a mode
(`module_prego/lib/interactions/`, `prego_design_system.dart`,
`composer_presentation_scope.dart`) are free to read it. A read not yet moved carries
`// ignore: no_slop_linter/avoid_interaction_mode_reads, pending: <home>`, so a
change that removes a read deletes its marker too (`unnecessary_ignore` doesn't
report a stale plugin ignore).

## Error Handling

**Never silently swallow.** The target is a `catch` that discards an error and continues with no trace (`catch (e) { /* no-op */ }`). A handler that swallows and continues (no-op/best-effort cleanup included) must log, and a catch-all (`on Object catch`/`catch (e)`) especially, since the cause is unknown. But do NOT add a redundant log when the catch already surfaces the failure — rethrows, throws a typed exception, or returns/yields an explicit failure the caller renders — that just double-logs. When you log a caught error, pass it as the logger argument (`Log.w("msg", error, stackTrace)`), don't string-interpolate it.

## Forbidden

- `module_core` MUST NOT import `package:flutter`. It is pure Dart and must remain testable without Flutter.
- `module_desktop_core` MUST NOT import `package:flutter`. It is pure Dart and must remain testable without Flutter.
- `module_auth` MUST NOT import `module_core`. Dependencies never flow upward.
- `app` and `desktop` MUST NOT import `module_auth` types in source code outside DI wiring.
- `client/desktop` MUST NOT contain bridge process services, repositories, control dispatchers, or cubits; those belong in `module_desktop_core`.
- Do NOT edit `*.freezed.dart`, `*.g.dart`, or `*.config.dart` — these are generated.
- Do NOT instantiate cubits in DI. Construct them in `BlocProvider(create:)`.
- Do NOT add state-management libraries other than BLoC/Cubit.
- Do NOT put a full-width band, surface or scrim behind the chat's pinned prompt or composer controls; each has its own halo (`docs/regression/session-turns.md`). Changing that needs the user's explicit yes, which neither Sesori nor an agent can give for them.

## Git

- Never use `git commit --amend` in the client workspace. If follow-up changes are needed after a commit, create a new commit instead.

## Definition of Done

- `dart pub get` exits 0 from `client/`
- `dart analyze` exits 0 in touched modules
- All relevant tests pass (`flutter test` for product shells, `dart test` for pure Dart modules)
- Shared-module changes also validate affected downstream product shells: mobile
  for `module_core`/`module_auth`/`module_prego`, and desktop for
  `client/desktop` or `module_desktop_core` changes.

## Per-Module Details

- [`app/AGENTS.md`](app/AGENTS.md) — Flutter shell conventions, routing, widget patterns
- [`module_core/AGENTS.md`](module_core/AGENTS.md) — pure Dart conventions, cubit/service patterns
- [`module_auth/AGENTS.md`](module_auth/AGENTS.md) — auth package public API, token lifecycle
- [`desktop/AGENTS.md`](desktop/AGENTS.md) — desktop Flutter shell conventions, 5-phase DI
- [`module_desktop_core/AGENTS.md`](module_desktop_core/AGENTS.md) — pure Dart desktop business module, target layer structure
