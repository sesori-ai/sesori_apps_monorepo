# Plugin Runtime Installation

## Capability

Installing a harness's pinned, bridge-managed runtime only when no authoritative PATH runtime exists — on request
from the app or management API, or at bridge start when Sesori manages an older version and PATH is verified absent.

## Required Behavior

- Install is offered only where the bridge advertises the capability for that harness in
  its configuration and platform; a binary override or a platform with no pinned asset
  removes the offer. The app offers it only for runtimeMissing or unavailable setup with advertised install support, never for
  ready, authentication-required, or unknown states. Install-ready missing runtimes use
  the dedicated installation content; manual setup hints remain for externally installed
  harnesses and other setup failures.
- PATH is authoritative for standard single-command runtimes. Every result except verified absence—including outdated,
  malformed, timed-out, nonzero, permission-denied, unlaunchable, or ambiguous evidence—blocks managed fallback and
  mutation without exposing managed Install. Installation revalidates before cleanup, download, scratch preparation,
  validation, activation, and final cleanup, preserving managed copies while PATH is present.
- A positively identified outdated default PATH runtime reports `runtimeOutdated` with only its sanitized parsed version
  and descriptor-authored guidance. Updating a PATH runtime stays with the user: the bridge never runs a
  harness updater, except Claude Code's for the copy Anthropic's installer manages (below).
- When the user's own copy (PATH, a configured path, or the CLI inside the Codex desktop app) is usable but older than
  the version the harness's plugin targets, a ready or authentication-required setup also carries that target as
  `newerRuntimeVersion`. The comparison makes no network request and uses the harness's own version scheme (Cursor:
  by date). Nothing is sent for the copy Sesori installed, which it updates itself, for OpenCode 1.x and Grok Build 1.x,
  which are release lines of their own, or for Antigravity, whose version is exact.
- Antigravity never consults PATH: without an explicit `--antigravity-bin`, only the managed binary is used, since an
  `antigravity` on PATH is usually the Antigravity IDE launcher. Setup runs only bounded sanitized `--version`; it
  never initializes ACP and retains verified version metadata when isolated profile inspection fails.
- Artifact installation writes the pinned version into the harness's own managed state
  area; placement preserves a published bare executable, an archived executable, or its
  required package directory, never installs system-wide, touches files elsewhere, or starts the backend.
  OpenCode selects six integrity-pinned npm `@opencode/cli-<target>` `.tgz` archives,
  finds `package/bin/opencode[.exe]`, and installs only the self-contained executable
  under its canonical name. The host's Node/npm installation is not involved.
  OMP selects its official Linux glibc or musl executable from bounded Alpine-marker and
  `ldd` evidence; macOS and Windows use direct target mapping, including the official
  `omp-windows-arm64.exe` on Windows ARM64. OMP has eight pinned direct-binary mappings;
  Windows ARM64 uses the existing install capability and `omp.exe` placement, selecting
  the ARM64 artifact rather than the x64 asset.
  Pi installs its complete official package tree on all six published targets and keeps the
  `pi`/`pi.exe` entry beside its assets, native modules, and package metadata.
  Codex installs its canonical package tree on all six targets, preserving
  `bin/codex` (or `bin/codex.exe`), the adjacent `codex-code-mode-host`, and the
  package's runtime resources as one checksum-verified unit.
  DeepSeek likewise installs its complete adapter package on macOS, Linux, and
  Windows for arm64 and x64. Its launcher remains beside the bundled Node runtime
  and package tree, so installation never depends on system Node or npm.
  GitHub Copilot installs the official bare `copilot`/`copilot.exe` from exactly
  six arm64/x64 macOS, Linux, and Windows archives for the pinned release.
  Muse Code installs Meta's raw `muse`/`muse.exe` executable for `1.5.5` (build `1.5.5-R11585.1`) from
  `lookaside.facebook.com`, with six sha256-pinned direct-binary mappings for macOS, Linux, and Windows on arm64 and
  x64. `1.4.28` is also the minimum PATH version. A configured `--muse-bin` remains authoritative and removes Install.
  Antigravity installs Google's proprietary official `antigravity`/`antigravity.exe` CLI on macOS x64/arm64, Linux
  x64/arm64, and Windows x64/arm64 (single-binary `.tar.gz` on macOS/Linux, bare `.exe` on Windows). The user must
  review
  [Google's terms](https://antigravity.google/terms) and
  [Antigravity documentation](https://antigravity.google/docs/) before explicitly choosing Install. A configured
  `--antigravity-bin` remains authoritative and removes the managed action. In the client, the overview download icon
  opens harness detail without issuing Install; detail shows Google's terms before its explicit installation button.
  See [operator setup](../ANTIGRAVITY.md).
  Artifacts are checksum-verified, and no partial binary or package is adopted.
- Fixed requirement: installing Claude Code directly from Sesori, with Anthropic's official installer, stays in the
  first setup and on Claude Code's settings page, on phone and desktop. Never remove it, hide it or replace it with a
  command to copy.
- Claude Code has no Sesori-managed copy. Install runs Anthropic's official installer unmodified on the computer
  (`https://claude.ai/install.sh` through bash, `install.ps1` through PowerShell), which verifies its own download,
  picks the current version and places `claude` in `~/.local/bin`. The bridge gives it 20 minutes, reports no size, and
  stops it with the bridge. A failed download or a nonzero exit fails the install and leaves Install available. The
  installer doesn't put that folder on PATH, so when `claude` is absent from PATH the bridge uses the copy there, for
  setup, sign-in and sessions, without a restart; a `claude` on PATH wins. Sesori never removes it. A
  configured `--claude-bin` removes Install.
- Claude Code doesn't update itself in the mode the bridge runs it in, so once per start, in the background upgrade step,
  the bridge runs Anthropic's own `claude update`, unmodified, when all of this holds: no `--claude-bin`; the `claude` it
  would start is `~/.local/bin/claude`, linking straight into `~/.local/share/claude/versions/<version>` (on Windows
  `claude.exe`, as large as a file in that folder); it is older than the plugin's target; and automatic updates are on.
  They are off when the bridge's environment, the user's `settings.json` or the organization's `managed-settings.json`
  sets `DISABLE_AUTOUPDATER` or `DISABLE_UPDATES` to anything but `0`, `false`, `no`, `off` or nothing, or
  `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` to anything at all, `0` included. Settings that can't be read count as
  off; the log names the file and the problem without quoting it. So does an organization managing Claude Code in a place the bridge only checks for, without reading it: the macOS
  managed preferences `com.anthropic.claudecode.plist` (device or user), the `Settings` value under
  `SOFTWARE\Policies\ClaudeCode` in the Windows registry (HKLM or HKCU), a `managed-settings.d` folder that isn't empty,
  or a `remote-settings.json` in Claude Code's config directory with more in it than `{}`.
  They also count as off when Sesori Desktop couldn't read the shell profile, or only its PATH, and says so with
  `SESORI_SHELL_ENVIRONMENT_INCOMPLETE`. The bridge doesn't ask `claude doctor`, which writes a test entry to the login keychain. Any other copy (npm,
  Homebrew, WinGet, a replaced launcher) is never started for this or touched. A copy below the minimum version is
  updated on macOS and Linux. On Windows it is skipped, because a failed update before `2.1.217` could leave no
  `claude.exe`.
- That update never waits for chats and never ends one. The updater installs next to the version in use and then
  switches the launcher, so a running process, also of a terminal or another bridge, keeps its version until it next
  starts. It follows the user's release channel, so it can end below the target; that is no failure. Nor is a second updater
  that finds another one running (another bridge, or one still going from before a restart): it ends without a change. It outlives a bridge
  that stops meanwhile. After 20 minutes the bridge stops waiting: on macOS and Linux the updater still goes on, with
  its output in `claude-update.log` in the plugin's state folder; on Windows the limit ends it. The bridge
  never changes Claude Code's settings.
- While it runs, a sign-in, Add account, restart, refresh or switch-off is refused with "Claude Code is being updated. Try again
  in a few minutes." Apps before v2.0.4 show their general refusal.
- After a successful update the shown version refreshes without a restart; the "is available" line goes once that version
  reaches the target. After a failed
  one the old version stays in use, and the harness's page alone adds one text: "Sesori couldn't update Claude Code:
  Anthropic's updater reported an error. It tries again the next time Sesori starts." or the same with "took too long".
  A copy below the minimum keeps its own hint instead.
- Every downloaded candidate is validated before placement or sentinel creation. The shared installer first completes
  checksum verification, archive traversal/symlink checks, extraction and executable hardening, then invokes the
  harness's required backend-neutral validator. Existing harnesses retain their exact bundled `--version` check through
  an explicit adapter; a rejected candidate cannot replace the prior package or sentinel.
- The shared runtime version validator (PATH, managed, and version-validated install candidates; not Antigravity's
  initialize-only ACP candidate check) runs with the arguments the harness's manifest declares. GitHub Copilot probes with `--no-auto-update --version`, matching its `--no-auto-update --acp` launch, so a
  newer package cached by the launcher cannot answer for the pinned or PATH binary.
- Validation uses disposable cwd and state directories beneath an owner-only managed-staging parent. Archive extraction
  receives a child of that parent because the extractor recreates its supplied directory. Cached candidates use the
  same private context. Validation and context cleanup are awaited; the cwd/state are removed before placement, and
  the entire staging parent is removed on success, rejection or shutdown. POSIX applies mode `700`; Windows relies on
  the managed directory's inherited private user-profile ACL.
- The validator receives the install's cooperative abort signal. Validators that own cancellable processes must await
  teardown; existing bounded run-to-completion `--version` commands observe abort before and after the command and do
  not claim instant cancellation of an uninterruptible call.
- Every archive asset declares a required per-command extraction budget. The same value bounds
  member listing and extraction for tar.gz/POSIX zip; Windows zip passes it to `Expand-Archive`,
  whose existing traversal validation remains in use. This is not a total install deadline.
  Existing archived runtimes and the four Antigravity `.tar.gz` archives declare a conservative two-minute per-command budget:
  extraction keeps its previous bound while listing uses that same explicit budget instead of the former fixed
  30 seconds. The policy is bounded and intentionally not derived from host timings. Bare binaries are unaffected. A
  larger budget never skips traversal or symlink checks; command timeouts remain observable failures with rejected
  staging cleanup.
- The command is accepted immediately because an install can outlast a request budget;
  progress reports phases, with bytes downloaded, the total when known, and a percentage while downloading.
  Completion re-inspects setup;
  a setup snapshot alone is not evidence of a historical installation failure.
- Success then implies enable: the harness is persisted enabled, setup is re-inspected,
  and the post-install enable phase starts it when ready. Authentication-required after successful provisioning reports
  installation completed, while setup remains blocked and offers login; it is not a reason to reinstall. Other unresolved
  runtime/setup failures remain failures. Failure text sent to the client is sanitized while paths and command output
  stay in the log.
- A duplicate request joins the running install, another command for the same harness
  conflicts, and a shutdown mid-install ends it as interrupted so a retry redoes it.
- Startup upgrades of managed runtimes run only when an outdated or incomplete pinned runtime exists and PATH is verified absent. An exact
  pin suppresses repair only when its canonical binary and last-written non-empty sentinel are present. PATH presence, a
  completed pin, or any newer-version directory blocks an unasked download or downgrade. Concurrent probes
  follow ownership settlement and finish before downloads, so downloads never delay startup. Each upgrade occupies the
  slot exactly like a manual install, so an overlapping request joins it and another
  command conflicts. An explicit Install that joins a running upgrade carries the user's
  intent with it: the joined install enables and starts the harness on success, even
  though the upgrade alone would not have.
- A managed version at or above the harness's minimum stays selectable and startable
  while the target downloads; below the minimum it is never selected. Unlike a manual
  install, a startup upgrade re-inspects but never starts a harness, so a blocked harness
  becomes ready and selectable without a bridge restart and a running one keeps its
  current generation until it stops.
- Cleanup follows what is still usable. A below-minimum version directory is removed
  before the download begins, because it can never be selected either way. A superseded
  but still supported one survives until the pinned version is installed and verified,
  and is kept when the harness has a live generation; a later install reclaims it. Candidate rejection or abort before
  placement leaves retained supported prior packages and their sentinels untouched and removes staging. Placement itself is not claimed to be
  rollback-capable: the package directory rename happens before the sentinel write, so interruption there leaves an
  unverified pinned directory that the next install replaces.
- A failed upgrade changes nothing: an older supported runtime stays selected and ready,
  and a harness whose only managed runtime was below the minimum stays runtime-missing
  with the hint that the bridge needs a newer runtime. Failure detail stays in the bridge log.
- While an install runs, the management row reports it as in progress, so a client that
  connected after its progress events still shows the harness as installing with no
  Install action, and its open sessions say "<Harness> is installing…" instead of asking
  for an install. A startup upgrade of a harness that already runs (ready, or installed
  but waiting for sign-in) stays silent: no progress events and no in-progress row, so the
  harness keeps its state while the replacement downloads. An explicit Install that joins
  it makes it visible from then on.
- The row also carries the install's progress. Its change notification fires only when the
  phase changes, but every fetch reads the latest download bytes, so a client that joins
  mid-download (even while the download stalls) shows the same "Downloading 20 / 164 MB"
  and bar as the one that started it; later progress events keep it moving. A progress
  event this connection saw is never replaced by the snapshot.

- The client marks a requested installation busy immediately, before its command response or
  first progress event. Only a download with a reported total (or, from an older bridge, its
  percentage) is determinate; the label shows decimal megabytes, or megabytes alone when the
  total is unknown. The overview row's ring fills over a pale circle, so a download that has just
  begun still reads as a ring. Verification,
  extraction, finalization and unknown phases remain indeterminate rather than claiming
  total-install completion. No install pause/stop menu or stopped outcome is invented.
- Harness detail Back returns to overview without recreating its flow-owned cubit. Settings-opened
  pages offer Back only; New Session modal X dismisses the entire harness modal from either
  page while retaining the composer and draft.
- Failed terminal SSE is retained in connection-scoped client memory and replayed across
  overview/detail navigation and cubit recreation. Retry starts immediately and clears it;
  observed progress from another surface replaces it. An unchanged missing/unavailable
  snapshot preserves failure; a newly applied ready or authentication-required snapshot, or completed SSE, clears it.
  Login-required reconciliation removes stale installation failure without starting authentication or claiming readiness.
  Connection/bridge invalidation clears all retained installation state.
- Failure detail offers Restart installation where install remains eligible. Status still
  follows actual setup: a missing runtime is Not installed, unavailable remains Unavailable,
  and a recovered runtime is never relabelled missing. A definite command rejection is an
  action error on that harness, not evidence that an installation ran and failed. Uncertain
  acceptance stays busy. Pending or retained install feedback does not block unrelated
  harness toggles or disappear when another harness command settles; the installing
  harness's conflicting controls remain blocked until its install settles.
- Terminal events racing accepted, uncertain or rejected command responses settle correctly:
  retained failure is not replaced by synthetic progress or removed on response settlement.
  Analytics reports each locally authored outcome once; merely observing another surface's
  installation or navigating its detail never reports another outcome.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Not included. Installation is a deliberate network-bound action, not a heartbeat. |
| L2 Routine | Capability declaration is honest for every registered harness on the release-target bridge host: those with a pinned asset and no override advertise install and automatic upgrade, the rest do neither. A start with no managed version directory triggers no upgrade. Automated manifest coverage includes Codex's and Copilot's exact six platform/architecture mappings and digests, Antigravity's six official targets including macOS x64, OMP's eight direct-binary mappings including Windows ARM64 capability/hash/URL and asset-service routing without a Linux libc probe, plus preservation of nested package entries and sibling resources. Headless bridge; every supporting production harness. |
| L3 Release | One complete install on the release-target bridge host from missing runtime through verification and extraction to enabled, re-inspected, and selectable, with progress shown on the release-target client platform. Plus a start with a raised target over an older supported managed version: the harness stays selectable throughout, startup does not block, and the new version is used by the next generation; and over a below-minimum version: the harness is blocked briefly, then becomes selectable without a bridge restart or an Install press. Client end to end; every harness advertising install. |
| L4 Extended | Checksum mismatch or interrupted download failing safely, shutdown mid-install, duplicate join, competing-command rejection, authentication-required outcome, too-old runtime, and an alternate bridge host. An Install pressed while a startup upgrade downloads, which joins it and still leaves the harness enabled and started. A forced upgrade failure over each of an older supported and a below-minimum version, leaving the documented fallback state. A session running on the older supported runtime during an upgrade continuing uninterrupted, with its version directory surviving until the generation stops and the next start resolving the pinned version. Live plugin for bridge outcome, client end to end for card state. Separate cubit/shared-widget automation proves retained progress/failure and same-harness exclusion while peer toggles remain usable, without claiming a real installation. |
| L5 Full | Install on every supported platform and architecture where the harness publishes an asset, a superseded managed version swept after success, and pinned digests matching the upstream release assets. Copilot's complete matrix is its six official arm64/x64 macOS, Linux, and Windows archives. Antigravity's is all six arm64/x64 macOS, Linux and Windows archives. Packaged or external, since real upstream artifacts are part of the claim. |

## Exploration Guidance

Vary the starting state: no runtime, a superseded but still supported managed runtime, a
below-minimum managed runtime, the pinned version already installed, a too-old runtime on
the path, and a previously disabled harness. Vary the trigger between the app, the
management API, and a bridge start; whether the harness is running, idle, or blocked when
an upgrade completes; whether another harness is busy; and the interruption point during
download, verification, or placement. Use a disposable data directory and a disposable
home directory: managed runtimes install under `~/.local/share/sesori/`
(`%LOCALAPPDATA%\sesori\` on Windows), which `--data-dir` does not move.

## Failure Signals

- Losing a failed terminal event on navigation or unchanged setup refresh, treating command
  rejection as failed installation, retry leaving stale failure, or attributing remote installs locally.
- Displaying download percentage as total progress or enabling conflicting controls between
  acceptance and the first progress event.

- Install offered where it cannot apply, or hidden where it genuinely can.
- Anything written outside the managed state area, a system-wide install, or an
  unverified or partly extracted binary adopted.
- The request blocking on the download, progress stalling or moving backwards, a busy
  state that never clears, or a duplicate request starting a second install.
- A completed install leaving the harness disabled, not re-inspected, or unselectable
  while reporting success, a Codex install missing `codex-code-mode-host` or package
  resources, or raw paths and command output reaching the client.
- Bridge startup blocking on an upgrade download, an upgrade running for a harness with no
  managed runtime directory or an explicit binary override, or a startup upgrade starting
  a harness the user had not enabled.
- An Install pressed while an upgrade is downloading reporting success but leaving the
  harness stopped.
- A failed install taking the bridge process down instead of failing that one harness.
  An unwritable managed runtime directory, a read-only volume, or a disk that fills
  mid-download must end as a reported failure with every other harness untouched.
- A superseded but still supported runtime removed before its replacement is verified, or
  removed while a generation is running from it; a candidate validator running after destructive placement; validator
  cwd/state escaping managed staging or surviving completion; a rejected/aborted candidate changing the prior package
  or sentinel; or a below-minimum directory still present once a download has begun.
- A harness dropping out of the selectable set while its upgrade downloads, or a
  below-minimum harness staying blocked after a successful upgrade until the bridge is
  restarted.
- A failed upgrade downgrading a harness that was ready on an older supported runtime, or
  its failure detail reaching the client instead of the log.
- A Claude Code update ending or breaking a running chat, terminal session or second bridge; touching an npm, Homebrew,
  WinGet or configured copy; running with automatic updates off; repeating within one bridge start; or leaving a
  `claude` that no longer starts after a failed download.
- A harness reading as runtime-missing with an Install action while an upgrade is already
  installing it, or a ready harness reading as installing (or as a failed install) during
  a background update.

## Known Limitations

- `DISABLE_AUTOUPDATER` from a Windows policy the user may not read, or from server-managed settings Claude Code hasn't
  saved on this computer, isn't seen before a Claude Code update. `DISABLE_UPDATES` is: the updater itself obeys it.
- Retained client failure is not persisted or historical: a new surface cannot reconstruct an
  earlier failure from runtimeMissing alone.

- Only harnesses declaring the capability with a pinned per-platform asset can install; a
  registered harness without one is correctly not installable.
- Backend authentication is out of scope; an install may end needing a machine-local
  login, and it never supersedes a configured binary path. Copilot authentication remains
  an out-of-band `copilot login`, supported token environment, or BYOK configuration.
- Pinned digests are release-engineering state, checked upstream externally.
- OMP's Windows ARM64 mapping has an independently downloaded hash matching the
  pinned release's official digest and checksum list. Native Windows ARM64
  installation, version, ACP initialize and teardown have not been
  exercised; they remain required coverage rather than inferred from metadata,
  simulated platform tests or macOS/x64 runs.
- Antigravity's managed manifest pins CLI `1.5.29` from Google's
  `storage.googleapis.com/antigravity-public/antigravity-cli/1.5.29-4984632496750592` bucket: macOS and Linux assets
  are `.tar.gz` archives whose only entry is `antigravity`, Windows assets are a bare `.exe`. The binary lands at
  `<stateDir>/antigravity/1.5.29/antigravity(.exe)`; no Linux `unzip` is needed. The initialize-only validator uses
  disposable managed state, a sanitized false-inheritance environment, and the shared abort signal, requires
  `agentInfo.version` `1.5.29`, and neither authenticates nor creates a session. All six asset hashes and sizes are
  pinned; native managed runs per target and authenticated behavior remain unverified.
- Muse Code's managed install ran on macOS arm64 in an isolated HOME: `1.4.28` on 2026-12-11 and `1.5.1` on
  2026-12-21. Other native
  targets have not been run; the full regression pass is pending the step 7 live run.
- Startup upgrade replaces only an existing Sesori-managed runtime; otherwise Install remains explicit. A PATH runtime
  preserves managed directories and suppresses automatic managed downloads.
- There is no hot swap: a generation started on the older supported runtime keeps it until
  it stops. A harness that is running when its upgrade completes keeps that version
  directory until a later install reclaims it.
- A below-minimum upgrade whose download fails does not retry on the next start, because
  its obsolete directory was already removed; the harness stays runtime-missing until the
  user presses Install.
- The trigger is bridge start only. There is no periodic or relay-driven update check, and
  a headless startup upgrade shows no console progress — the log records start, outcome,
  and failure detail.

## Sources

- `bridge/sesori_plugin_interface/lib/src/lifecycle/bridge_plugin_descriptor.dart`,
  `bridge/sesori_plugin_runtime/lib/src/provisioning/`, OpenCode, Codex, Cursor, Pi, and OMP manifests
- `bridge/app/lib/src/services/plugin_lifecycle_service.dart`,
  `bridge/app/lib/src/runtime/plugin_registry.dart`,
  `bridge/app/lib/src/runtime/plugin_runtime.dart`,
  `bridge/app/lib/src/runtime/bridge_runtime_runner.dart`,
  `bridge/sesori_plugin_deepseek/lib/src/runtime/deepseek_runtime_manifest.dart`,
  `bridge/sesori_plugin_copilot/lib/src/runtime/copilot_runtime_manifest.dart`,
  `bridge/sesori_plugin_antigravity/lib/src/runtime/antigravity_runtime_manifest.dart`,
  `bridge/sesori_plugin_muse/lib/src/runtime/muse_runtime_manifest.dart`
- `client/module_core/lib/src/services/plugin_management_service.dart`,
  `client/app/lib/features/settings/harnesses_settings_screen.dart`
- Tests: `bridge/app/test/services/plugin_lifecycle_service_test.dart`, per-plugin
  descriptor tests, client management and harness suites
- `bridge/sesori_bridge_foundation/lib/src/archive_extractor.dart` and its test cover
  explicit budgets, simulated slow commands, timeout cleanup and real tar/zip hardening;
  `bridge/sesori_plugin_runtime/test/provisioning/runtime_install_service_test.dart`
  verifies that the selected asset's budget reaches extraction and covers pre-placement validation ordering, private
  context containment/cleanup, cached validation and prior-runtime retention on rejection or abort; the adjacent
  managed-install and version-validator suites cover cache reuse and the existing exact-version adapter. Antigravity's
  release, manifest, descriptor, runtime-service and candidate-validator suites cover all six immutable artifact
  mappings, install availability/override/failure, and isolated initialize-only environment, cwd, exact-contract,
  timeout and abort forwarding.
