# Antigravity Runtime Activation

## Status and supported behavior

Registered local and managed-runtime support. Antigravity appears through the existing generic plugin inventory under
its plugin-owned opaque ID. This activation adds no database/wire migration or analytics event and its verification
performs no real OAuth or Google history access. For user/operator instructions and the consolidated supported-runtime
contract, see [Google Antigravity in Sesori](../ANTIGRAVITY.md).

- Shared client harness presentation shows Antigravity's official full-colour mark in both themes and the display
  name `Antigravity`. Asset provenance lives in `client/module_prego/BRAND_ASSETS.md`; brand-logo widget tests cover
  bundled image loading, sizing and decorative semantics. Harness behavior still uses the opaque plugin ID.
- Setup inspection is bounded and inert. It resolves the binary, runs only its `--version` command (ten seconds, 60 on
  Windows) in the sanitized false-inheritance environment, and checks that
  `<stateDir>/profile/antigravity-cli/antigravity-oauth-token` exists without reading it. It does not create files,
  initialize ACP or authenticate.
- Runtime precedence is the authoritative explicit `bin`, else the managed binary at
  `<stateDir>/antigravity/1.5.29/antigravity` (`antigravity.exe` on Windows). PATH is never searched: an `antigravity`
  there is usually the Antigravity IDE launcher. Explicit binaries never fall through to managed.
- The pin is `1.5.29`, ACP 1. `--version` prints bare `1.5.29`; only an exact match reports ready. Any other version or
  a `--version` that exits non-zero is invalid ("The configured Antigravity runtime is not version 1.5.29. Fix it, then restart the
  bridge." for an explicit binary, "The managed Antigravity runtime is invalid." for managed, plus reinstall guidance
  when Install is available). A version probe that cannot run leaves managed setup install-blocked unknown ("The managed Antigravity runtime
  could not be verified. Restart the bridge and retry."), which
  suppresses Install in snapshots, direct command admission and startup-upgrade admission.
- Setup states and hints: a missing explicit binary reports "Fix the configured Antigravity runtime, then restart the
  bridge."; a missing managed binary offers Install with Google's terms and documentation links, or "Configure the
  official Antigravity CLI binary, then retry setup detection." where Install is unavailable; storage failures report
  "Antigravity setup could not be determined. Check the local runtime and retry."; a valid runtime without the token
  file reports sign-in required with "Log in from Sesori."
- Install is advertised only without an explicit override on macOS x64/arm64, Linux x64/arm64 and Windows x64/arm64.
  The overview download icon opens detail; detail keeps the guidance visible before the explicit Install button. The
  app registry exposes `Antigravity` and namespaces the descriptor's bare `bin` option as `--antigravity-bin`; OpenCode
  remains the preferred default.
- Provisioning and start prepare the same isolated profile before exact runtime probing. Every probe, login and live
  process receives the sanitized environment with parent inheritance disabled, plus
  `AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1` and `AGY_CLI_DISABLE_AUTO_UPDATE=1`. No ambient Google/Gemini credential or
  browser override reaches those processes. The profile is passed as `--gemini-dir`, since `1.5.29` ignores
  `GEMINI_HOME`.
- The descriptor reuses the existing ACP bridge lifecycle. Agent exit resets the connection and pending state, lazy
  reconnect re-arms the existing exit watch, and shutdown awaits process cleanup. No second manager or lock is added.
- The existing ACP configuration tracker is shared by options and the event mapper. Fresh sessions establish process
  defaults plus their session override; load/resume establish only a session override. Successful acknowledged model
  changes stamp that session. Valid opaque model IDs remain byte-for-byte exact, including surrounding whitespace.
  Connection reset clears both catalog and configuration state before residency restores the selected session, and
  live/replay messages use the same restored model/provider metadata.
- Known catalogs reject stale explicit models before queue admission. An absent catalog after reset permits admission;
  real resume/load restores the catalog and strict validation still happens before model/mode/prompt dispatch.

## Failure signals and coverage

Setup inspection writing state, reading token contents, launching anything except bounded `--version`, initializing ACP,
selecting an `antigravity` from PATH, weakening explicit-binary authority, inheriting ambient credentials, silently
authenticating,
retaining stale configuration after reset,
terminating best-effort provisioning on timeout, or omitting Antigravity from inventory are regressions. Advertising
managed install with an explicit override, first installation without an explicit action,
or replacing generic client behavior with Antigravity-specific logic is also a regression. Existing Sesori-managed runtimes may
upgrade at bridge start. Preparation or probe timeouts
preserve local diagnostics and settle as `ProvisionFailed`; explicit startup abort still propagates.

- **L1/L2:** app `plugin_registry_test.dart` and `run_command_catalog_import_test.dart` cover the exact registered ID,
  display name, plugin-owned identity, current-target management capabilities, OpenCode default, inert
  declaration and namespaced CLI option. `antigravity_plugin_descriptor_test.dart` owns target/override gating.
  Active-runtime tests use a synthetic current-release initialize fixture; `antigravity_initialize_fixture_test.dart`
  decodes the captured `official_initialize_1_5_29.json`.
  Client `harnesses_settings_screen_test.dart` covers overview-to-detail navigation without an install request and
  visible missing/invalid-runtime guidance before explicit installation. `antigravity_runtime_manifest_test.dart` covers
  all six official assets (single-binary `.tar.gz` on macOS/Linux, raw `.exe` on Windows), checksums, conservative
  two-minute archive-command budget and version directory. Release tests require an artifact for every host
  OS/architecture and verify the live and login launch arguments.
  `antigravity_profile_service_test.dart` covers read-only token-presence inspection and isolated preparation. `antigravity_session_options_service_test.dart` covers exact opaque fresh/existing defaults, acknowledged
  selection stamping, contradictory replies and atomic catalog/configuration reset. Shared ACP tracker coverage retains
  blank-as-absent behavior without normalizing valid opaque values.
- **L3/L4:** `antigravity_plugin_descriptor_test.dart` covers inert explicit/managed inspection, sanitized
  setup/profile/probe/live inputs, the short setup-probe budget, exact-version readiness, managed
  capability/override/failure behavior, abort and download ordering, exit reset/reconnect and shutdown. The API,
  version-repository, setup-service, managed authority and runtime-service suites cover bare version parsing, domain
  mapping, explicit-over-managed precedence and that PATH is never consulted. `antigravity_plugin_test.dart` covers
  exact whitespace-bearing live/replay stamping and cold-reset resume before strict dispatch.
- **L5 Full:** all six `1.5.29` assets were downloaded and their sha256 and sizes pinned. Live `1.5.29` checks
  confirmed bare `--version` output, the initialize identity and capabilities (`official_initialize_1_5_29.json`), and
  `-32000` on an unauthenticated `session/new`. Native Linux/Windows managed installs, a completed personal sign-in,
  cross-target launch/permissions, bridge import and tombstone behavior remain unverified. Automated registration/composition
  evidence does not replace them.
