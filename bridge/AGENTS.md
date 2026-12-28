# Bridge Workspace — Agent Rules

This file covers bridge-specific guidance. For general architecture, layering, class suffixes, cohesion rules, commit discipline, and review workflow, see the repo-root `AGENTS.md`.

## Commands

From `bridge/`:
- `dart pub get` — install dependencies for the workspace
- `make codegen` — regenerate Freezed/JSON files across all modules
- `make test` — run tests in all modules that have a `test/` directory
- `make analyze` — static analysis across all modules

One-off benchmark executables belong under the owning package's
`tool/benchmarks/` directory, never under `lib/`, `bin/`, or another production
source directory.

`make analyze` and Bridge CI both run `dart analyze --fatal-infos` (CI through `tool/analyze.sh`, which also fails when the custom lint rules don't load), so info-level lints (e.g. `directives_ordering` import sorting) fail locally and in CI alike. Bridge CI also checks `dart format`; run `tool/dart_format.sh bridge` from the repository root to fix it.

From `bridge/app/`:
- `make build` — build the host-native CLI bundle
- `make build-host` — native binary only

The Makefiles resolve Dart from the Flutter SDK pinned in the repository's
`.tool-versions`; install that asdf Flutter version before using the Make
targets. Release CI installs that pin's standalone Dart SDK directly and uses
`dart build cli` on each matching OS/architecture. Dart 3.13+ can cross-compile
Linux bundles with hooks, including SQLite's prebuilt libraries; hooks that
compile native sources still need a suitable target toolchain. Native parallel
release jobs remain the default, and macOS/Windows cross targets are unsupported.

## Module Order

Dependencies flow in one direction:

1. `sesori_plugin_interface` — no internal deps; defines the contract (also the home of foundational primitives like `Log`, `Console`, `HostProcessService`)
2. `sesori_tool_interface` — depends on `sesori_plugin_interface` only, re-exporting its `Log`; the contract between the bridge and a group of Sesori MCP tools (`SesoriToolGroup`, `SesoriToolDefinition`, `SesoriToolResult`, the strict-schema argument parser, and `SesoriToolHost` with its record store, notices, session lookup and approvals). The app's in-app groups and tool packages implement it; tool packages never import harness plugins, and harness plugins never import tool packages
3. `sesori_bridge_foundation` — depends on interface; **bridge-wide** Layer-0 primitives shared by the main app AND plugins (`SemanticVersion`, `PlatformTarget`, `ChecksumValidator`, `BinaryDownloadClient`, format-keyed `ArchiveExtractor`, `CommandExecutor`/`HostProcessCommandExecutor`). NOT plugin-only.
4. `sesori_plugin_runtime` — depends on interface; **plugin-only** managed-runtime supervision and backend-neutral NDJSON subprocess transport (`ManagedProcessService`, `ManagedRuntimeMonitor`, `NdjsonProcessClient`, ownership/restart/intent). Used by plugins to supervise or communicate with backend processes; the main app does not depend on it.
5. `sesori_plugin_opencode` and `sesori_plugin_codex` — depend on interface + foundation + runtime + `sesori_shared`
6. `sesori_plugin_acp` — ACP protocol plugin base; depends on interface + foundation + runtime + `sesori_shared`
7. `sesori_plugin_cursor` — Cursor descriptor/adapter; depends on interface + foundation + runtime + ACP + `sesori_shared`
8. `sesori_plugin_omp` — Oh My Pi adapter; depends on interface + foundation + runtime + ACP
9. `sesori_plugin_claude` — Claude Code adapter; depends on interface + foundation + `sesori_shared`
10. `sesori_plugin_hermes` — Hermes ACP adapter; depends on interface + foundation + ACP
11. `sesori_plugin_grok` — Grok Build ACP adapter; depends on interface + foundation + ACP + `sesori_shared`
12. `sesori_plugin_pi` — Pi adapter; depends on interface + foundation + runtime + `sesori_shared`
13. `sesori_tool_pr_monitor` — the PR monitor tool group; depends on foundation (`CommandExecutor`), `sesori_shared` and the tool interface. Runs the user's `gh` CLI; never imports harness plugins
14. `app` — depends on interface + tool interface + foundation + registered concrete plugins + `sesori_shared` (NOT runtime)

When changing shared types, update in this order.

Decide placement by audience: a primitive used by **both** the app and plugins (download, extract, checksum, version, platform target, command execution) belongs in `sesori_bridge_foundation`, not `sesori_plugin_runtime` (which is plugin-only supervision). Do not duplicate these per consumer; map their neutral results into a consumer's own vocabulary at that consumer's boundary (e.g. `UpdateArtifactRepository` maps `DownloadException` → `UpdateResult`).

## Plugin Runtime Resolution (`ensureRuntime`)

`BridgePluginDescriptor.ensureRuntime({host})` runs immediately before a
descriptor start. It may resolve a
sufficiently recent PATH binary or an already-present pinned managed runtime,
but must never download, install, sweep, or otherwise mutate runtime files.
Missing runtimes remain setup-blocked. The stream terminates with
`ProvisionReady(binaryPath)` or `ProvisionFailed(message)`; the default is a
no-op for remote/attach plugins.

- The runner consumes the stream, renders progress (`RuntimeProvisionFormatter`), and records `ProvisionReady.binaryPath` on the host (`PluginHost.provisionedRuntimePath`) for `start()` to launch.
- **`ProvisionFailed` is non-fatal**: the bridge proceeds to `start()`, which can return a degraded plugin. A terminal `PluginFailed` removes only that plugin from operational routing; the relay, catalog, phones, and other plugins stay active. A restart re-attempts provisioning.
- A cooperative abort during provisioning surfaces as `PluginStartAbortedException` (a stream error), handled by the runner as "aborted as requested".
- When mapping a long-running primitive stream into provisioning progress, prefer `await for (...) { yield ... }` over `yield*` if you need to **catch** errors from the inner stream: `yield*` forwards the inner stream's error straight to the consumer and bypasses your surrounding `try/catch`.

### Bumping the managed OpenCode runtime

The managed runtime is pinned in `sesori_plugin_opencode/lib/src/runtime/open_code_runtime_manifest.dart`:

1. Resolve the stable `@opencode/cli` npm version and its `anomalyco/opencode` source tag. The legacy `opencode-ai` package can remain on v1; GitHub latest has selected the v2 line since 2.4.5.
2. Download all six `@opencode/cli-{darwin,linux,windows}-{arm64,x64}` versioned `.tgz` archives; verify npm integrity and independently compute SHA-256.
3. Update `targetVersion` and the six manifest hashes. Preserve `ArchiveFormat.tarGz`, `package/bin/opencode[.exe]` and the single-binary layout; verify actual archive members.
4. Regenerate v2 REST models, audit/regenerate its SSE manifest, and run focused model/API/event tests. Keep v1 outputs separate.
5. Preserve `minPathVersion` for target refreshes. Raise it only for a separately approved compatibility requirement; a PATH runtime remains authoritative. Managed v1 users undergo OpenCode's one-way database migration on their first v2 launch.

## Testing

- `dart test` from `app/`, `sesori_plugin_opencode/`, and `sesori_plugin_interface/`
- Run the packages' tests one after another, as `make test` does, or use one checkout per parallel run: they share `.dart_tool/native_assets.yaml`, and a second run rewrites it under the first

For Drift conflicts, preserve every schema version already merged to `main`.
Move branch-local schema changes to the next version and generate a new
migration/snapshot; never fold them into the merged version.

## Conventions

- Freezed models use `build.yaml` options: `format: false`, `map: false`, `when: false`
- Plugin implementations must implement the full `BridgePluginApi` surface — no partial implementations
- SSE events use sealed classes (see `bridge_sse_event.dart`)
- Pure Dart only — no Flutter dependencies anywhere in this workspace
- `plugins.disabled` is the sole persisted plugin eligibility policy. Every
  other registered plugin is eligible; setup determines whether it is blocked
  or routable. Presentation/default order is case-insensitive display name with
  plugin ID as a tie-breaker. The OpenCode legacy identity is only for released
  payloads that omit `pluginId` and must never be replaced by "first enabled".
- Project/root/detail/child catalog reads are database-only. Import is explicit,
  non-destructive, and per plugin; reads during import return the last committed
  catalog.

## Class Suffix Guidance

Root `AGENTS.md` has the full suffix vocabulary. Concrete bridge examples:

- **Tool wrappers** use `Api`: `GitCliApi` (git), `SesoriServerApi` (HTTP)
- **Transport wrappers** use `Client`: `RelayClient`, `PushNotificationClient`
- **Layer 3 orchestration** uses `Service`: `WorktreeService`, `SessionCreationService`, `PluginLifecycleService`
- **Pipeline choke points** use `Dispatcher`: `PushDispatcher` (owns only outbound push sends: immediate sends, completion sends, rate limiting, and payload building)
- **Stream-driven triggers** use `Listener`: `CompletionPushListener`, `MaintenancePushListener`
- **State derived from events** uses `Tracker`: `ActiveSessionTracker`, `PushSessionStateTracker`
- **Pure transformations** use `Builder`/`Mapper`/`Parser`: `PushNotificationContentBuilder`, `BridgeEventMapper`, `SseEventParser`

If a new class doesn't fit one of these, reconsider its responsibilities before labeling it `Manager`, `Helper`, or `Wrapper`.

Ask this before extracting any new bridge class: **Would this class still deserve to exist if the original file were under the line limit?** If the answer is no, keep the logic as cohesive private methods. File length alone never justifies a new class.

## Bridge-Specific Patterns

### No Pointless Interfaces

Only create an interface if **at least one** of these is true:

1. It has **multiple production implementations** (e.g., platform-specific variants, different backend adapters)
2. It splits a class into **semantic single-purpose use-cases** (e.g., `AccessTokenProvider` exposing read access without the refresh surface)
3. It is **defined in a shared layer** and implemented in another (e.g., `ErrorReporter` in shared, implemented by app)

**Never** create a 1:1 interface for a concrete class just for testability. In Dart 3, `implements` works on **any class**, so `class FakeFoo implements Foo` is the correct approach for test fakes.

**Exception:** If `implements` genuinely cannot be used (e.g., the class is `final` or has sealed members that make faking impractical), an interface is acceptable as a last resort.

**Forbidden:**
- Creating an interface just so tests can fake it (when `implements` would work)
- `SessionDaoLike` wrapping `SessionDao`
- `SessionRepositoryLike`

### API Classes Are Per-Tool, Not Per-Use-Case

One API class wraps one external binary/tool. Use separate classes for separate tools (for example, `GitCliApi` for
`git`, `SesoriServerApi` for the Sesori server). Do not merge tool wrappers just because features are related. Within
one tool wrapper, keep all operations together instead of splitting by use-case. This also applies to external
providers — e.g., `GitHubReleasesApi` wrapping GitHub's web API is separate from `SesoriServerApi`, even though both
use HTTP.

The root sealed-platform-capability preference is the narrow exception. When
one package-internal capability has mutually exclusive platform
implementations, keep its private implementations with the sealed capability
and let each call its platform tool directly, even when another API uses that
tool for different operations. Do not expose public per-platform tool classes
or branch in consumers merely to preserve a tool boundary. Outside this
sealed, private, factory-selected pattern, the per-tool rule still applies.

### DAOs Are Dumb

DAOs execute raw queries and return raw data. No decision-making logic, no selection algorithms, no business rules. All mapping and selection logic belongs in the Repository layer.

Durable timestamp columns should be non-null when a stable baseline can be backfilled. Prefer a migration that writes
that baseline for every existing row over nullable persistence whose only purpose is avoiding migration work.

When a durable entity has separate identity and location fields, do not infer
the location from an unknown identifier. Non-null persisted fields are
authoritative; a missing row remains missing (`null`) and the repository or
service decides whether to return 404, rather than manufacturing a path from
the id.

### No Default-Constructed Dependencies

Constructor parameters for injected dependencies (services, runners, checkers) must be `required` with no default values. Never do `ProcessRunner? processRunner` with `?? ProcessRunner()` — if a test forgets to pass the dependency, it silently uses a real implementation instead of failing fast. This ties into the class-cohesion rules in root: if defaults tempt you to avoid threading a dependency, you likely have pass-through parameters or a peer-as-child problem higher up.

### DebugServer Shares Instances

`DebugServer` must receive the same service/repository instances as the main `Orchestrator`. Never create new instances inside `DebugServer` — it must be wired with injected dependencies.

### Streams Over Callbacks

Use push-based communication (`StreamController`, `PublishSubject`) between services. Never pass `Function` callbacks for event notification. Services that produce events expose a `Stream`; consumers subscribe to it. This also unlocks symmetric trigger handling — two consumers of the same stream are structurally symmetric by construction.

### Prefer CompositeSubscription For Multiple Owned Streams

When a class owns more than one long-lived `StreamSubscription`, prefer a single `CompositeSubscription` and add each owned subscription to it. Cancel the composite in one place during teardown instead of manually tracking several nullable subscription fields.

### Honest Ownership Boundaries

Do not extract a bridge collaborator only to make a file shorter. The extracted class must own lifecycle, state or invariants, a stable domain responsibility, or a multi-caller decision boundary. If it owns none of those, keep the logic as private methods on the cohesive owner.

Name a coordinator for the full invariant it owns. A class that orders title updates against session deletion is a session-mutation dispatcher, not a title service; names that mention only one field hide lifecycle responsibilities and invite misplaced callers.

Keep bridge review fixes proportional. Do not add cross-repository locks, new lifecycle machinery, or broad routing changes for a rare timing window unless a realistic bridge/client flow demonstrates meaningful user impact that simpler existing semantics cannot handle.

In the push subsystem, `PushDispatcher` owns only outbound push sends. `CompletionPushListener` owns SSE-driven tracker/notifier bookkeeping plus abort suppression, and `MaintenancePushListener` owns the timer lifecycle, maintenance-step sequencing, and the one-line maintenance summary log.

### Backend Quirks Live In The Plugin

Backend-specific endpoint semantics and the workarounds they require (synchronous vs async endpoints, dispatch timeouts compensating for upstream API shape, retry quirks) belong inside the plugin that implements `BridgePluginApi` — never in bridge `app/` services or handlers. Bridge `app/` code must stay plugin-agnostic: it programs against the `BridgePluginApi` contract, and the contract's doc comments define the semantics (e.g., `sendCommand` completes on acceptance, not on run completion). If a fix requires knowing how a specific backend behaves, it goes in that backend's plugin.

Plugins also own presentation normalization for backend values they expose through existing shared fields. Return a display-ready agent/model name and keep the backend's stable identifier translation inside the plugin; never require a client widget or cubit to recognize one backend's capitalization, description shape, or naming convention.

Do not persist a backend edge case merely because its schema permits it. A
sentinel, presence bit, or tri-state column needs evidence that the backend
actually emits the distinction and that users observe different behavior.

Do not mutate existing rows to repair a hypothetical legacy shape. Name the
released bridge/plugin path that wrote the bad value and the concrete condition
that triggered it first; if every shipped plugin wrote the same identity and
directory, keep existing rows authoritative and seed only genuinely new rows.

Plugin-local collaborators must reuse the plugin identity supplied by their
composer instead of repeating its string literal. Prefer an injected identity
when importing the plugin implementation would create a composer/collaborator
dependency cycle.

### Orchestrator Owns SSE Decisions

No component below the Orchestrator may emit SSE events directly. The Orchestrator subscribes to streams
(`plugin.events`, `projectActivityService.changes`) and decides what to emit to phones. No `emitBridgeEvent()` or
similar public methods on the Orchestrator.

### No Magic Strings for Known Enumerations

If a concept has a fixed set of values (permission reply, session approval mode, archived-session completeness), **use an enum**. Never compare strings like `reply.toLowerCase() == "always"` in business logic. Map the raw string to an enum at the deserialization boundary (API/mapper layer), then use the enum everywhere else.

### No Swallowing Errors with Empty Defaults

API methods must **throw** on unexpected errors. Never return empty lists, `null`, or `false` to hide failures — the caller should decide how to handle the error. A single `catch` block is fine if all errors are handled identically; don't split into multiple catches that do the same thing.

### Never Silently Swallow Exceptions

The target is a `catch` that **discards an error and continues as if nothing happened, with no trace** (`catch (e) { /* no-op */ }`) — if it fails for everyone, you'd never know.

- **Swallow-and-continue must log.** A handler that recovers/degrades and keeps going (no-op and best-effort cleanup included) emits at least a `debug`/`warning` with enough context to know what failed and why continuing is safe.
- **Catch-all (`on Object catch (error)` / `catch (e)`) should generally log** — reaching it means the cause is unknown.
- **Don't double-log a surfaced failure.** When the catch already makes the failure observable — rethrow, throw a typed exception, or return/yield an explicit failure the caller renders (`ExplicitUpdateFailed`, `ProvisionFailed`, a `PluginSetupUnavailable`, etc.) — do NOT add a redundant upfront `Log`. The returned/thrown failure is the signal.
- **Pass the error as the logger argument, not inlined.** `Log.w("what failed", error, stackTrace)`, never `Log.w("what failed: $error")`. `Log.d`/`Log.i` take only a message, so use `Log.w`/`Log.e` when attaching the caught error/stack.

### No Redundant Model Layers

If a DTO and a "Record" model have the same fields and no meaningful transformation between them, **use the DTO directly**. Don't create parallel data classes just to rename things.

### No Manual JSON Parsing

Always create Freezed models with auto-generated `fromJson` when parsing JSON. Never use inline `jsonDecode` + manual field extraction. Use `jsonDecodeListMap`/`jsonDecodeMap` from `sesori_shared` as the decode step, then `Model.fromJson(map)`.

### Prefer jsonDecodeMap Helpers

When decoding JSON objects, prefer `jsonDecodeMap` / `jsonDecodeListMap` over raw `jsonDecode` plus manual type checks. Use the helper first, then `fromJson` or typed field access.

### Prefer Callback-Scoped Locks

If a lock protects a single operation, prefer a callback-scoped API like `locked<T>(...)` that acquires, runs the callback, and auto-releases in one place. Avoid manual lock bookkeeping at call sites when a scoped API can express the same flow more clearly.

### Prefer Typed Version Value Objects

If code needs to parse or compare versions, do not expose loose helpers that accept arbitrary `String` inputs like `compareVersions(String, String)`. Parse once into a small typed value object that implements `Comparable`, keep transport-layer DTO fields as raw strings, and do the string-to-type mapping in the repository layer.

### Shared Utility Placement Follows Explicit Product Choice

If a utility is intentionally meant to live in `sesori_shared`, keep it there even if the current number of consumers is temporarily one. Do not move it out solely because present-day usage is narrow when product direction or explicit reviewer feedback says it should remain shared.

### Be Conservative With Makefile Entries

Do not add maintenance scripts to a Makefile by default. Only add them when they are part of the normal repeated workspace workflow, not one-off or occasional release chores.

## Forbidden

- Don't edit `*.freezed.dart`, `*.g.dart`, or `*.steps.dart` — these are generated; run `make codegen` instead.
- Don't modify `sesori_plugin_interface` without checking all implementors (`sesori_plugin_opencode` and any others).
- Don't add Flutter dependencies — this is a pure Dart workspace.
- Don't modify `sesori_shared` from here; it lives in the monorepo root and is shared with the mobile app.

## Definition of Done

- `dart pub get` exits 0
- `make analyze` exits 0
- `make test` all pass
