import "dart:async";
import "dart:io" as io;

import "package:http/http.dart" as http;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";

import "../api/pi_process_factory.dart";
import "../api/pi_rpc_client.dart";
import "../api/pi_session_storage_api.dart";
import "../pi_identity.dart";
import "../pi_plugin_impl.dart";
import "pi_bridge_plugin.dart";
import "pi_runtime_manifest.dart";

typedef PiPluginFactory = PiPlugin Function({
  required String binaryPath,
  required Map<String, String> storageEnvironment,
  required Map<String, String> processEnvironment,
  required PiProcessFactory processFactory,
  required SesoriMcpAccess sesoriMcp,
  required ServerClock clock,
  required String launchDirectory,
  required Duration startupExitTimeout,
  required Duration historyRpcTimeout,
  required Duration catalogTimeout,
  required Duration? Function() resolveIdleTimeout,
  required Stream<Duration?> idleTimeoutChanges,
  required Duration editorTimeout,
  required PathAccessGuard pathAccess,
});

PiPlugin _buildPiPlugin({
  required String binaryPath,
  required Map<String, String> storageEnvironment,
  required Map<String, String> processEnvironment,
  required PiProcessFactory processFactory,
  required SesoriMcpAccess sesoriMcp,
  required ServerClock clock,
  required String launchDirectory,
  required Duration startupExitTimeout,
  required Duration historyRpcTimeout,
  required Duration catalogTimeout,
  required Duration? Function() resolveIdleTimeout,
  required Stream<Duration?> idleTimeoutChanges,
  required Duration editorTimeout,
  required PathAccessGuard pathAccess,
}) => PiPlugin(
  binaryPath: binaryPath,
  storageEnvironment: storageEnvironment,
  processEnvironment: processEnvironment,
  processFactory: processFactory,
  sesoriMcp: sesoriMcp,
  clock: clock,
  launchDirectory: launchDirectory,
  startupExitTimeout: startupExitTimeout,
  historyRpcTimeout: historyRpcTimeout,
  catalogTimeout: catalogTimeout,
  resolveIdleTimeout: resolveIdleTimeout,
  idleTimeoutChanges: idleTimeoutChanges,
  editorTimeout: editorTimeout,
  pathAccess: pathAccess,
);

/// Descriptor and lifecycle composition root for the local Pi CLI plugin.
final class const PiPluginDescriptor({
  required final PiPluginFactory _buildPlugin,
  required final Duration _versionProbeTimeout,
  required final Duration _statusDebounce,
}) extends BridgePluginDescriptor {
  factory production() => const PiPluginDescriptor(
    buildPlugin: _buildPiPlugin,
    versionProbeTimeout: Duration(seconds: 20),
    statusDebounce: Duration(seconds: 5),
  );

  static const String binOption = "bin";
  static const List<PluginOption> cliOptions = [
    PluginValueOption(
      name: binOption,
      help: "Path to the Pi CLI binary",
      defaultsTo: null,
      allowedValues: null,
      valueHelp: "path",
      validate: null,
    ),
  ];

  @override
  String get id => PiPluginIdentity.id;

  @override
  String get displayName => PiPluginIdentity.displayName;

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.bridgeDerived;

  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.project;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.steer;

  /// Pi compacts through its RPC `compact`.
  @override
  bool get supportsCompactionOnRequest => true;

  @override
  bool get supportsPromptAttachments => true;

  /// The startup extension forwards Sesori's tools to each session process.
  @override
  bool get injectsSesoriTools => true;

  @override
  bool get connectsSesoriToolsAtStart => true;

  /// Pi's echo of a sent command, expanded template or skill included, carries
  /// the command's prompt id (`PiEventDispatcher` gives it the oldest pending
  /// command), and its message ids are stable across reloads.
  @override
  bool get namesCommandInvocations => true;

  @override
  PluginQuotaReportingSupport get quotaReportingSupport => PluginQuotaReportingSupport.conditional;

  /// Pi owns idle reclamation per session: each RPC child is reaped on the
  /// user-configured timeout and resumed transparently on the next turn.
  /// Whole-plugin suspension would duplicate that timer and can race the
  /// per-session teardown, so the adapter remains resident like Claude Code.
  @override
  PluginResidencyPolicy residencyPolicy({required PluginConfig config}) => PluginResidencyPolicy.resident;

  @override
  List<PluginOption> get options => cliOptions;

  String? _explicitBin(PluginConfig config) {
    final value = config.value(binOption)?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  @override
  Set<PluginControlCapability> managementCapabilities({required PluginConfig config}) => {
    ...super.managementCapabilities(config: config),
    if (_supportsManagedInstall(config: config)) PluginControlCapability.install,
  };

  bool _supportsManagedInstall({required PluginConfig config}) {
    if (_explicitBin(config) != null) return false;
    try {
      return const PiRuntimeManifest().supportsManagedInstallOn(target: PlatformTarget.current());
    } on Object catch (error, stackTrace) {
      Log.w("[pi] platform detection failed; managed install unavailable", error, stackTrace);
      return false;
    }
  }

  @override
  Future<bool> needsManagedRuntimeUpgrade({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async {
    if (!managementCapabilities(config: config).contains(PluginControlCapability.install)) return false;
    const manifest = PiRuntimeManifest();
    return await const ManagedRuntimeComposition()
        .createUpgradeService(
          manifest: manifest,
          versionValidator: _versionValidator(processes: processes),
        )
        .shouldUpgrade(environment: environment, stateDirectory: stateDirectory);
  }

  @override
  Stream<RuntimeProvisionProgress> ensureRuntime({required PluginHost host}) async* {
    if (_explicitBin(host.config) != null) return;
    const manifest = PiRuntimeManifest();
    yield* const ManagedRuntimeComposition()
        .createProvisioner(
          manifest: manifest,
          versionValidator: _versionValidator(processes: host.processes),
          fallbackExecutableCandidates: const [],
        )
        .provision(host: host, explicitExecutablePath: null);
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
    const manifest = PiRuntimeManifest();
    final commandExecutor = _commandExecutor(processes: processes);
    final versionValidator = _versionValidator(processes: processes);
    final httpClient = http.Client();
    try {
      final service = const ManagedRuntimeComposition().createInstaller(
        manifest: manifest,
        commandExecutor: commandExecutor,
        downloadClient: BinaryDownloadClient(httpClient: httpClient),
        candidateValidator: versionValidator,
        pathAuthority: RuntimeVersionManagedRuntimePathAuthority(
          manifest: manifest,
          versionValidator: versionValidator,
        ),
        assetResolver: ({required target}) async => manifest.assetFor(target: target),
      );
      yield* service.install(
        environment: environment,
        stateDirectory: stateDirectory,
        startAborted: startAborted,
        runtimeInUse: runtimeInUse,
      );
    } finally {
      httpClient.close();
    }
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
    const manifest = PiRuntimeManifest();
    final explicitBin = _explicitBin(config);
    final selection =
        await ManagedRuntimeSelectionService(
          manifest: manifest,
          versionValidator: _versionValidator(processes: processes),
          inventory: const ManagedRuntimeInventory(manifest: manifest),
        ).select(
          explicitExecutablePath: explicitBin,
          fallbackExecutableCandidates: const [],
          environment: environment,
          stateDirectory: stateDirectory,
          abortSignal: StartAbortSignal.never,
        );
    return switch (selection) {
      ManagedRuntimeSelected(:final binaryPath, :final version) => await _inspectAuthentication(
        binaryPath: binaryPath,
        processes: processes,
        environment: environment,
        runtimeVersion: version.raw,
        newerRuntimeVersion: selection.newerVersion(manifest: manifest),
      ),
      ManagedRuntimeNotSelected() => const ManagedRuntimeSetupStatusMapper().map(
        manifest: manifest,
        notSelected: selection,
        supportsManagedInstall: _supportsManagedInstall(config: config),
      ),
    };
  }

  /// Asks Pi which models it can actually use.
  ///
  /// Pi accepts credentials from its auth file, from inline provider entries in
  /// its models file, and from the environment, so only Pi itself can answer
  /// whether any provider is usable. Listing models neither starts a backend
  /// nor initiates authentication, and an empty listing carries the same
  /// diagnostic the session path already recognizes.
  Future<PluginSetupStatus> _inspectAuthentication({
    required String binaryPath,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String runtimeVersion,
    required String? newerRuntimeVersion,
  }) async {
    PluginSetupStatus undetermined() => PluginSetupUnknown.versioned(
      actionHint: "Pi could not list its available models. Verify the local CLI and retry.",
      runtimeVersion: runtimeVersion,
    );

    final commandExecutor = _commandExecutor(processes: processes);
    final CommandResult result;
    try {
      result = await commandExecutor.run(
        executable: binaryPath,
        arguments: const ["--list-models"],
        workingDirectory: null,
        environment: environment,
        timeout: _versionProbeTimeout,
      );
    } on Object catch (error, stackTrace) {
      Log.w("[${PiPluginIdentity.id}] model listing probe failed for '$binaryPath --list-models'", error, stackTrace);
      return undetermined();
    }
    // The diagnostic stays authoritative ahead of the exit code, so a release
    // that reports having no models through a failing exit is still read as
    // logged out rather than as a broken probe.
    final listedNoModels =
        result.stdout.contains(PiRpcClient.noModelsDiagnosticPrefix) ||
        result.stderr.contains(PiRpcClient.noModelsDiagnosticPrefix);
    if (listedNoModels) {
      return PluginSetupAuthenticationRequired.versioned(
        actionHint: PiLoginGuidance.actionHint,
        runtimeVersion: runtimeVersion,
        newerRuntimeVersion: newerRuntimeVersion,
      );
    }
    if (result.exitCode != 0) {
      Log.d("[${PiPluginIdentity.id}] model listing probe '$binaryPath --list-models' exited ${result.exitCode}");
      return undetermined();
    }
    return PluginSetupReady.versioned(runtimeVersion: runtimeVersion, newerRuntimeVersion: newerRuntimeVersion);
  }

  /// A stat of the session's file, the same modification time the catalog
  /// scan reports, so neither the plugin nor a Pi process has to start.
  @override
  Future<PluginSessionActivityResult> readSessionActivity({
    required PluginConfig config,
    required Map<String, String> environment,
    required String sessionId,
    required String directory,
  }) async {
    // Read from the session's file with no scan, so a dormant plugin can answer.
    final modified = PiSessionStorageApi(
      environment: environment,
    ).readSessionModified(sessionId: sessionId, directory: directory);
    return modified == null
        ? const PluginSessionActivityUnavailable()
        : PluginSessionActivityAvailable(updatedAt: modified.millisecondsSinceEpoch);
  }

  @override
  Future<PluginSessionHistoryStore?> sessionHistoryStore({
    required PluginConfig config,
    required Map<String, String> environment,
  }) async {
    final root = PiSessionStorageApi(environment: environment).sessionsRoot;
    if (root == null || !io.Directory(root.path).existsSync()) return null;
    return PluginSessionHistoryStore(
      path: root.path,
      layout: _historyLayout(root: root),
    );
  }

  /// Guidance derived from the root's shape and from Pi's precedence: a
  /// project's own `sessionDir` counts only when nothing above it decides.
  static String _historyLayout({required PiSessionsRoot root}) {
    const tree = "one JSONL file per session, in a folder per project named after its path";
    const flat =
        "one JSONL file per session, directly in this folder for every project; "
        'the first line of each file is a header whose "cwd" names its project';
    const projectOverride =
        'A project can keep its sessions elsewhere through "sessionDir" in its own .pi/settings.json, relative to '
        "the project folder, with the files directly in that folder: check that file in each project you find";
    final (String shape, PiSessionDirectorySource? source) = switch (root) {
      PiDefaultSessionsRoot() => (tree, null),
      PiFlatSessionsRoot(:final source) => (flat, source),
      PiProjectRelativeSessionsRoot(:final relativeDirectory, :final source) => (
        '$tree, from before ${_sourceName(source: source)} sent new sessions to "$relativeDirectory" inside '
            "each project, with the files directly in that folder: check it in each project you find",
        source,
      ),
    };
    final overridable = source?.projectSettingsOverride ?? true;
    return overridable ? "$shape. $projectOverride" : shape;
  }

  static String _sourceName({required PiSessionDirectorySource source}) => switch (source) {
    PiSessionDirectorySource.environment => "PI_CODING_AGENT_SESSION_DIR",
    PiSessionDirectorySource.globalSettings => "Pi's global settings",
  };

  HostProcessCommandExecutor _commandExecutor({required HostProcessService processes}) => HostProcessCommandExecutor(
    includeParentEnvironment: true,
    processes: processes,
    runInShell: io.Platform.isWindows,
    maxCapturedOutputCharactersPerStream: 64 * 1024,
  );

  RuntimeVersionValidator _versionValidator({required HostProcessService processes}) => RuntimeVersionValidator(
    commandExecutor: _commandExecutor(processes: processes),
    manifest: const PiRuntimeManifest(),
    probeTimeout: _versionProbeTimeout,
    executableLocator: const IoHostExecutableLocator(platformIsWindows: null),
  );

  @override
  Future<BridgePlugin> start(PluginHost host) async {
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();
    const manifest = PiRuntimeManifest();
    final binaryPath = _explicitBin(host.config) ?? host.provisionedRuntimePath ?? manifest.pathExecutableName;
    final processFactory = HostPiProcessFactory(processes: host.processes);
    final PiPlugin plugin;
    try {
      plugin = _buildPlugin(
        binaryPath: binaryPath,
        storageEnvironment: host.environment,
        processEnvironment: const {},
        processFactory: processFactory.spawn,
        sesoriMcp: host.sesoriMcp,
        clock: host.clock,
        launchDirectory: io.Directory.current.path,
        startupExitTimeout: const Duration(seconds: 5),
        historyRpcTimeout: const Duration(minutes: 2),
        catalogTimeout: const Duration(seconds: 30),
        resolveIdleTimeout: () => host.pluginIdleTimeout,
        idleTimeoutChanges: host.pluginIdleTimeoutChanges,
        editorTimeout: const Duration(minutes: 30),
        pathAccess: host.pathAccess,
      );
    } on Object {
      await processFactory.dispose();
      rethrow;
    }
    final bridgePlugin = PiBridgePlugin(
      plugin: plugin,
      processFactory: processFactory,
      clock: host.clock,
      statusDebounce: _statusDebounce,
    );
    if (!host.startAborted.isAborted) return bridgePlugin;
    try {
      await bridgePlugin.shutdown(budget: null);
    } on Object catch (error, stackTrace) {
      Log.e("[pi] rollback after aborted start failed", error, stackTrace);
    }
    throw const PluginStartAbortedException();
  }
}
