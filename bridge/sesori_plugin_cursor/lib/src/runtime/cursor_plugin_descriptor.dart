import "dart:io" as io;

import "package:acp_plugin/acp_plugin.dart";
import "package:http/http.dart" as http;
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show
        BinaryDownloadClient,
        CommandResult,
        HostProcessCommandExecutor,
        IoHostExecutableLocator,
        PlatformTarget,
        resolveUserHomeDirectory,
        stripAnsi;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";
import "package:sesori_shared/sesori_shared.dart" show Harness;

import "../api/cursor_acp_api.dart";
import "../api/cursor_session_storage_api.dart";
import "../cursor_binary.dart";
import "../cursor_plugin_impl.dart";
import "../repositories/cursor_sesori_server_name_repository.dart";
import "../repositories/cursor_session_storage_repository.dart";
import "../repositories/cursor_workspace_trust_repository.dart";
import "../services/cursor_session_cleanup_service.dart";
import "../services/cursor_workspace_trust_service.dart";
import "cursor_runtime_manifest.dart";

const int _setupProbeOutputLimit = 64 * 1024;

/// How long a start waits for `cursor-agent status` before it goes on without.
const Duration _connectStatusTimeout = Duration(seconds: 5);

/// Opening an old chat also starts Cursor, so not every start asks again.
const Duration _signInCheckInterval = Duration(minutes: 10);

/// Builds the [CursorPlugin] (the live [BridgePluginApi]) for a resolved
/// binary. The production default constructs the real plugin wired to the
/// host-backed process factory; tests inject a fake to avoid spawning the
/// Cursor CLI.
typedef CursorPluginFactory = CursorPlugin Function({
  required String binaryPath,
  required String launchDirectory,
  required String? apiEndpoint,
  required AcpProcessFactory processFactory,
  required CursorSessionCleanupService sessionCleanupService,
  required CursorWorkspaceTrustService workspaceTrust,
  required CursorSesoriServerNameRepository sesoriServerNames,
  required SesoriMcpAccess? sesoriMcp,
});

CursorPlugin _defaultBuildPlugin({
  required String binaryPath,
  required String launchDirectory,
  required String? apiEndpoint,
  required AcpProcessFactory processFactory,
  required CursorSessionCleanupService sessionCleanupService,
  required CursorWorkspaceTrustService workspaceTrust,
  required CursorSesoriServerNameRepository sesoriServerNames,
  required SesoriMcpAccess? sesoriMcp,
}) {
  return CursorPlugin(
    binaryPath: binaryPath,
    launchDirectory: launchDirectory,
    apiEndpoint: apiEndpoint,
    processFactory: processFactory,
    sessionCleanupService: sessionCleanupService,
    workspaceTrust: workspaceTrust,
    sesoriServerNames: sesoriServerNames,
    sesoriMcp: sesoriMcp,
  );
}

/// The const Cursor plugin descriptor.
///
/// Cursor drives a `cursor-agent acp` stdio subprocess over the generic ACP
/// machinery, so it needs no managed-runtime supervisor (no listening port to
/// reclaim, no ownership file). It declares its CLI surface, probes the
/// Cursor CLI binary for availability, and on [start] spawns the agent
/// through the [PluginHost] process seam and returns an [AcpBridgePlugin].
///
/// The optional constructor parameters are test seams; the registered instance
/// is `const CursorPluginDescriptor()`.
class const CursorPluginDescriptor({
  final CursorPluginFactory? _buildPlugin,
  final Duration _connectBudget = const Duration(seconds: 15),
  final Duration _versionProbeTimeout = const Duration(seconds: 20),

  /// Test seam for existing-runtime resolution. Production builds a default in
  /// [ensureRuntime] from the host's process service.
  final ManagedRuntimeProvisionService? _provisionService,
}) extends BridgePluginDescriptor implements InteractivePluginAuthenticationDescriptor {
  /// Minimum Cursor CLI build the bridge supports, owned by
  /// [CursorRuntimeManifest.minPathVersion]. Earlier builds (e.g.
  /// `2026.05.28`) advertise the `acp` model picker and `session/load` but
  /// silently no-op model switching and history replay, so the experience is
  /// broken in ways the user can't see.
  static String get minVersion => const CursorRuntimeManifest().minPathVersion.raw;

  /// CLI option naming the Cursor CLI binary (path or PATH name). Declared
  /// as the bare local name — the bridge's [PluginCliOptionsMapper] namespaces
  /// it to the public `--cursor-bin` flag.
  static const String binOption = "bin";

  /// CLI option overriding the Cursor API endpoint (passed as `-e <endpoint>`).
  /// Bare local name; surfaces publicly as `--cursor-api-endpoint`.
  static const String apiEndpointOption = "api-endpoint";

  static const List<PluginOption> cliOptions = [
    PluginValueOption(
      name: binOption,
      help: "Path to the Cursor CLI binary (cursor-agent)",
      defaultsTo: CursorBinary.defaultBinary,
      allowedValues: null,
      valueHelp: "path",
      validate: null,
    ),
    PluginValueOption(
      name: apiEndpointOption,
      help: "Override the Cursor API endpoint (passed to the Cursor CLI as -e <endpoint>)",
      defaultsTo: null,
      allowedValues: null,
      valueHelp: "url",
      validate: null,
    ),
  ];

  @override
  String get id => Harness.cursor.name;

  @override
  String get displayName => "Cursor";

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.bridgeDerived;

  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.plugin;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.stopTurn;

  /// Cursor's `session/load` replays the running turn under replay ids, not
  /// the prompt-id rows the live stream stores.
  @override
  bool get replaysHistoryDuringTurn => false;

  /// Cursor compacts through its native `/summarize`.
  @override
  bool get supportsCompactionOnRequest => true;

  @override
  bool get supportsPromptAttachments => true;

  @override
  bool get namesCommandInvocations => true;

  /// Cursor takes Sesori's server from the ACP `mcpServers` list (verified
  /// live on `2026.12.04-3564be9` and the `2026.09.23-86fc751` floor).
  @override
  bool get injectsSesoriTools => true;

  @override
  List<PluginOption> get options => cliOptions;

  /// The explicit `--cursor-bin` override, or null when unset, empty, or left
  /// at the bare default (which means "resolve via [ensureRuntime]": a
  /// recent-enough PATH CLI or the pinned managed runtime).
  String? _explicitBin(PluginConfig config) {
    final value = config.value(binOption)?.trim();
    if (value == null || value.isEmpty || value == CursorBinary.defaultBinary) return null;
    // A relative path with folders is resolved against the launch directory,
    // since Cursor processes run in project folders. A bare name stays a
    // PATH lookup.
    return p.isRelative(value) && p.split(value).length > 1 ? p.absolute(value) : value;
  }

  @override
  Set<PluginControlCapability> managementCapabilities({required PluginConfig config}) {
    return {
      ...super.managementCapabilities(config: config),
      if (_supportsManagedInstall(config: config)) PluginControlCapability.install,
      PluginControlCapability.linkAuthentication,
    };
  }

  /// Runs `cursor-agent login`, which prints the page to sign in on. The user
  /// opens it where they are, so Cursor must not open it on this computer.
  @override
  PluginAuthenticationOperation authenticate({
    required PluginAuthenticationTarget target,
    required bool acceptsBrowserReturn,
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required HostJsonStore store,
    required StartAbortSignal aborted,
  }) => PluginAuthenticationOperation.link(
    events: _authenticate(
      config: config,
      processes: processes,
      environment: environment,
      stateDirectory: stateDirectory,
      aborted: aborted,
    ),
  );

  Stream<PluginAuthenticationLinkEvent> _authenticate({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required StartAbortSignal aborted,
  }) async* {
    final selection = await _selectRuntime(
      config: config,
      processes: processes,
      environment: environment,
      stateDirectory: stateDirectory,
      aborted: aborted,
    );
    if (selection is! ManagedRuntimeSelected) {
      if (aborted.isAborted) throw const PluginStartAbortedException();
      yield const PluginAuthenticationFailed(message: "No usable Cursor CLI was found to sign in with.");
      return;
    }
    yield* LinkAuthenticationService(
      processes: processes,
      logTag: CursorPlugin.pluginId,
      executable: selection.binaryPath,
      arguments: const ["login"],
      environment: {...environment, "NO_OPEN_BROWSER": "1"},
      runInShell: io.Platform.isWindows,
      hosts: const {"cursor.com"},
      showsHost: false,
      aborted: aborted,
    ).authenticate();
  }

  Future<ManagedRuntimeSelection> _selectRuntime({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required StartAbortSignal aborted,
  }) =>
      ManagedRuntimeSelectionService(
        manifest: const CursorRuntimeManifest(),
        versionValidator: _versionValidatorFor(
          processes: processes,
          maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
        ),
        inventory: const ManagedRuntimeInventory(manifest: CursorRuntimeManifest()),
      ).select(
        explicitExecutablePath: _explicitBin(config),
        fallbackExecutableCandidates: const [],
        environment: environment,
        stateDirectory: stateDirectory,
        abortSignal: aborted,
      );

  /// Whether the pinned managed Cursor CLI can be installed on request: no
  /// explicit binary override and a published package for this platform.
  /// Cursor publishes darwin and linux only, so Windows never advertises it.
  bool _supportsManagedInstall({required PluginConfig config}) {
    if (_explicitBin(config) != null) return false;
    final PlatformTarget target;
    try {
      target = PlatformTarget.current();
    } on Object catch (error, stackTrace) {
      Log.w("[cursor] platform detection failed; managed install unavailable", error, stackTrace);
      return false;
    }
    return const CursorRuntimeManifest().supportsManagedInstallOn(target: target);
  }

  /// Resolves an existing Cursor CLI (a recent-enough PATH install or the
  /// pinned managed runtime when already installed). Skipped when an explicit
  /// `--cursor-bin` is set. The resolved path reaches [start] through
  /// [PluginHost.provisionedRuntimePath].
  @override
  Stream<RuntimeProvisionProgress> ensureRuntime({required PluginHost host}) async* {
    if (_explicitBin(host.config) != null) return;

    final injected = _provisionService;
    if (injected != null) {
      yield* injected.provision(host: host, explicitExecutablePath: null);
      return;
    }
    yield* _buildDefaultProvisionService(host: host).provision(host: host, explicitExecutablePath: null);
  }

  ManagedRuntimeProvisionService _buildDefaultProvisionService({required PluginHost host}) {
    const manifest = CursorRuntimeManifest();
    return const ManagedRuntimeComposition().createProvisioner(
      manifest: manifest,
      versionValidator: _versionValidatorFor(
        processes: host.processes,
        maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
      ),
      // Cursor has no desktop-app-bundled CLI to fall back to.
      fallbackExecutableCandidates: const [],
    );
  }

  @override
  Future<bool> needsManagedRuntimeUpgrade({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async {
    if (!managementCapabilities(config: config).contains(PluginControlCapability.install)) return false;
    const manifest = CursorRuntimeManifest();
    return await const ManagedRuntimeComposition()
        .createUpgradeService(
          manifest: manifest,
          versionValidator: _versionValidatorFor(
            processes: processes,
            maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
          ),
        )
        .shouldUpgrade(environment: environment, stateDirectory: stateDirectory);
  }

  @override
  Stream<RuntimeProvisionProgress> installRuntime({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required StartAbortSignal startAborted,
    required RuntimeInUseSignal runtimeInUse,
  }) async* {
    const manifest = CursorRuntimeManifest();
    final commandExecutor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: io.Platform.isWindows,
      maxCapturedOutputCharactersPerStream: null,
    );
    final candidateValidator = _versionValidatorFor(
      processes: processes,
      maxCapturedOutputCharactersPerStream: null,
    );
    final pathVersionValidator = _versionValidatorFor(
      processes: processes,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
    );
    final httpClient = http.Client();
    try {
      final installService = const ManagedRuntimeComposition().createInstaller(
        manifest: manifest,
        commandExecutor: commandExecutor,
        downloadClient: BinaryDownloadClient(httpClient: httpClient),
        candidateValidator: candidateValidator,
        pathAuthority: RuntimeVersionManagedRuntimePathAuthority(
          manifest: manifest,
          versionValidator: pathVersionValidator,
        ),
        assetResolver: ({required target}) async => manifest.assetFor(target: target),
      );
      yield* installService.install(
        environment: environment,
        stateDirectory: stateDirectory,
        startAborted: startAborted,
        runtimeInUse: runtimeInUse,
      );
    } finally {
      httpClient.close();
    }
  }

  /// Version probing for the Cursor CLI. Its `--version` prints a bare calendar
  /// build (`2026.08.11-e8db854`), which the shared validator parses.
  RuntimeVersionValidator _versionValidatorFor({
    required HostProcessService processes,
    required int? maxCapturedOutputCharactersPerStream,
  }) {
    return RuntimeVersionValidator(
      commandExecutor: HostProcessCommandExecutor(
        includeParentEnvironment: true,
        processes: processes,
        runInShell: io.Platform.isWindows,
        maxCapturedOutputCharactersPerStream: maxCapturedOutputCharactersPerStream,
      ),
      manifest: const CursorRuntimeManifest(),
      probeTimeout: _versionProbeTimeout,
      executableLocator: const IoHostExecutableLocator(platformIsWindows: null),
    );
  }

  @override
  bool get setupChecksLogin => true;

  @override
  Future<PluginSetupStatus> inspectSetup({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async {
    final explicitBin = _explicitBin(config);
    final selection = await _selectRuntime(
      config: config,
      processes: processes,
      environment: environment,
      stateDirectory: stateDirectory,
      aborted: StartAbortSignal.never,
    );

    /// What to tell the user when nothing usable was found and Sesori can
    /// install the runtime itself.
    String? missingRuntimeHint() {
      if (!_supportsManagedInstall(config: config)) {
        return "Install the Cursor CLI locally, then retry setup detection.";
      }
      const inventory = ManagedRuntimeInventory(manifest: CursorRuntimeManifest());
      return inventory.hasOutdatedVersion(stateDirectory: stateDirectory)
          ? "This bridge needs a newer Cursor CLI. Install it from Sesori to update the managed runtime."
          : null;
    }

    final ManagedRuntimeSelected selected;
    switch (selection) {
      case ManagedRuntimeSelected():
        selected = selection;
      case ManagedRuntimeNotSelected():
        if (selection is ManagedRuntimePathNotSelected) {
          return switch (selection.primaryRejection) {
            ManagedRuntimeVersionRejected(:final version) => PluginSetupRuntimeOutdated(
              actionHint:
                  "Update the global Cursor CLI installation to "
                  "${const CursorRuntimeManifest().minPathVersion.raw} or newer.",
              runtimeVersion: version.raw,
            ),
            // Grok Build 2.0 took over the command: its version isn't a Cursor build.
            ManagedRuntimeProbeRejected(outcome: RuntimeProbeUnrecognized()) => const PluginSetupUnknown(
              actionHint:
                  "The cursor-agent command on this computer isn't the Cursor CLI. If you switched to Grok Build, "
                  "use Grok Build in Sesori, or run `cursor-agent update --channel cursor` to get the Cursor CLI.",
            ),
            ManagedRuntimeProbeRejected() => const PluginSetupUnknown(
              actionHint: "The global Cursor CLI installation could not be verified. Check it locally and retry setup detection.",
            ),
          };
        }
        if (explicitBin != null) {
          return switch (selection.primaryRejection) {
            ManagedRuntimeProbeRejected(outcome: RuntimeProbeMissing()) => const PluginSetupRuntimeMissing(
              actionHint: "Fix the configured Cursor CLI path, then restart the bridge.",
            ),
            ManagedRuntimeVersionRejected() => const PluginSetupUnavailable(
              actionHint: "The configured Cursor CLI is too old. Update it and restart the bridge.",
            ),
            ManagedRuntimeProbeRejected() => const PluginSetupUnknown(
              actionHint: "Cursor setup could not be determined. Verify the local CLI and retry.",
            ),
          };
        }
        if (selection.primaryRejection
            case ManagedRuntimeProbeRejected(outcome: RuntimeProbeMissing()) || ManagedRuntimeVersionRejected()) {
          return PluginSetupRuntimeMissing(actionHint: missingRuntimeHint());
        }
        return const PluginSetupUnknown(
          actionHint: "Cursor setup could not be determined. Verify the local CLI and retry.",
        );
    }
    final executablePath = selected.binaryPath;
    final runtimeVersion = selected.version.raw;
    final newerRuntimeVersion = selected.newerVersion(manifest: const CursorRuntimeManifest());
    Log.d("[cursor] available: '$executablePath --version' -> $runtimeVersion");

    return switch (await _isSignedIn(
      executablePath: executablePath,
      processes: processes,
      environment: environment,
      timeout: _versionProbeTimeout,
    )) {
      true => PluginSetupReady.versioned(runtimeVersion: runtimeVersion, newerRuntimeVersion: newerRuntimeVersion),
      false => PluginSetupAuthenticationRequired.versioned(
        actionHint: CursorBinary.loginActionHint(binaryPath: executablePath),
        runtimeVersion: runtimeVersion,
        newerRuntimeVersion: newerRuntimeVersion,
      ),
      null => PluginSetupUnknown.versioned(
        actionHint:
            "Cursor authentication could not be determined. Run the Cursor CLI status command locally and retry.",
        runtimeVersion: runtimeVersion,
      ),
    };
  }

  /// What `cursor-agent status` prints about the login, or null when it gives
  /// no clear answer.
  Future<bool?> _isSignedIn({
    required String executablePath,
    required HostProcessService processes,
    required Map<String, String> environment,
    required Duration timeout,
  }) async {
    if (environment["CURSOR_API_KEY"]?.trim().isNotEmpty ?? false) return true;
    final executor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: io.Platform.isWindows,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
    );
    final CommandResult statusResult;
    try {
      statusResult = await executor.run(
        executable: executablePath,
        arguments: const ["status"],
        workingDirectory: null,
        environment: environment,
        timeout: timeout,
      );
    } on Object catch (error) {
      Log.w("[cursor] status gave no answer (${error.runtimeType})");
      return null;
    }
    final statusOutput = _normalizedStatusOutput(statusResult);
    if (statusOutput.contains("not authenticated") ||
        statusOutput.contains("unauthenticated") ||
        statusOutput.contains("not logged in") ||
        statusOutput.contains("logged out")) {
      return false;
    }
    if (statusResult.exitCode == 0 && (statusOutput.contains("authenticated") || statusOutput.contains("logged in"))) {
      return true;
    }
    return null;
  }

  /// Signed out, connecting opens Cursor's sign-in page on the computer and
  /// waits for it. So [processFactory] asks `cursor-agent status` first. Only a
  /// clear "signed out" stops the start.
  AcpProcessFactory _refusingSignedOut({
    required AcpProcessFactory processFactory,
    required String binaryPath,
    required PluginHost host,
  }) {
    final running = Stopwatch()..start();
    var nextCheck = Duration.zero;
    return (spec) async {
      if (running.elapsed >= nextCheck) {
        final signedIn = await _isSignedIn(
          executablePath: binaryPath,
          processes: host.processes,
          environment: host.environment,
          timeout: _connectStatusTimeout,
          // Ending a hung status takes longer; the start doesn't wait for that.
        ).timeout(_connectStatusTimeout, onTimeout: () => null);
        if (signedIn == false) {
          throw PluginAuthenticationRequiredException(
            operation: AcpMethods.authenticate,
            actionHint: CursorBinary.loginActionHint(binaryPath: binaryPath),
            recovery: PluginAuthenticationRecovery.login,
            message: "cursor-agent status says nobody is signed in",
          );
        }
        nextCheck = running.elapsed + _signInCheckInterval;
      }
      return await processFactory(spec);
    };
  }

  String _normalizedStatusOutput(CommandResult result) {
    final combined = "${result.stdout}\n${result.stderr}";
    return stripAnsi(value: combined).trim().toLowerCase();
  }

  @override
  Future<BridgePlugin> start(PluginHost host) async {
    if (host.startAborted.isAborted) {
      throw const PluginStartAbortedException();
    }

    final config = host.config;
    // Precedence: an explicit --cursor-bin wins, then whatever ensureRuntime
    // resolved (a recent PATH CLI or the pinned managed runtime), then the
    // bare PATH name so a failed resolution still produces a clear spawn error.
    final configuredBinary = _explicitBin(config) ?? host.provisionedRuntimePath ?? CursorBinary.defaultBinary;
    final rawEndpoint = config.value(apiEndpointOption)?.trim();
    final apiEndpoint = (rawEndpoint == null || rawEndpoint.isEmpty) ? null : rawEndpoint;

    // Route the agent subprocess through the host process seam rather than
    // io.Process.start, so the bridge owns identity capture and signalling.
    final processFactory = hostProcessAcpFactory(
      processes: host.processes,
      environment: host.environment,
      sharedHelperArguments: const <String>{},
    );
    final sessionCleanupService = CursorSessionCleanupService(
      repository: CursorSessionStorageRepository(
        api: const CursorSessionStorageApi(),
      ),
      environment: host.environment,
    );

    // The bridge seeds the launch directory as an always-present project;
    // the bridge itself owns all project/session persistence for this
    // derive-style plugin, so the plugin stores only its
    // Sesori server names.
    final launchDirectory = io.Directory.current.path;
    // Pin the binary to an absolute path while the launch folder is the cwd:
    // the trust process runs in project folders, and on Windows cmd.exe looks
    // a bare name up in the cwd first, so a repo's own cursor-agent.cmd would
    // run instead. A binary that is not found stays as given.
    final binaryPath =
        const IoHostExecutableLocator(platformIsWindows: null).resolve(
          executable: configuredBinary,
          environment: host.environment,
          workingDirectory: launchDirectory,
        ) ??
        configuredBinary;
    final cursor = (_buildPlugin ?? _defaultBuildPlugin)(
      binaryPath: binaryPath,
      launchDirectory: launchDirectory,
      apiEndpoint: apiEndpoint,
      processFactory: _refusingSignedOut(processFactory: processFactory, binaryPath: binaryPath, host: host),
      sessionCleanupService: sessionCleanupService,
      workspaceTrust: CursorWorkspaceTrustService(
        repository: CursorWorkspaceTrustRepository(
          api: CursorAcpApi(
            launchSpec: CursorBinary.launchSpec(binary: binaryPath, cwd: launchDirectory, apiEndpoint: apiEndpoint),
            processFactory: processFactory,
            pluginId: CursorPlugin.pluginId,
          ),
        ),
        homeDirectory: resolveUserHomeDirectory(environment: host.environment),
        pluginId: CursorPlugin.pluginId,
      ),
      sesoriServerNames: await CursorSesoriServerNameRepository.load(store: host.store),
      sesoriMcp: injectsSesoriTools ? host.sesoriMcp : null,
    );
    // Eagerly spawns the agent and runs the ACP handshake (bounded), so the
    // first mobile request is fast and the status reflects reality; a
    // timeout/failure leaves the plugin degraded rather than failing the bridge,
    // and an abort that lands while connecting is rolled back.
    return await AcpBridgePlugin.start(plugin: cursor, host: host, connectBudget: _connectBudget);
  }
}
