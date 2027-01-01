import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:http/http.dart" as http;
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";

import "../api/antigravity_acp_api.dart";
import "../builders/antigravity_environment_builder.dart";
import "../builders/antigravity_launch_spec_builder.dart";
import "../foundation/antigravity_authentication_budget.dart";
import "../foundation/antigravity_identity.dart";
import "../foundation/antigravity_release.dart";
import "../models/antigravity_profile.dart";
import "../models/antigravity_runtime_resolution.dart";
import "../repositories/antigravity_profile_inspection_repository.dart";
import "../repositories/antigravity_profile_repository.dart";
import "../repositories/antigravity_runtime_repository.dart";
import "../repositories/antigravity_runtime_version_repository.dart";
import "../repositories/mappers/antigravity_stderr_mapper.dart";
import "../services/antigravity_managed_runtime_path_authority.dart";
import "../services/antigravity_profile_inspection_service.dart";
import "../services/antigravity_profile_service.dart";
import "../services/antigravity_runtime_service.dart";
import "../services/antigravity_setup_service.dart";
import "../storage/antigravity_profile_inspection_storage.dart";
import "../storage/antigravity_profile_storage.dart";
import "../storage/antigravity_runtime_storage.dart";
import "antigravity_authentication_composer.dart";
import "antigravity_plugin_composer.dart";
import "antigravity_runtime_manifest.dart";
import "antigravity_runtime_version_validator.dart";

/// Composition root for Google's official local or Sesori-managed Antigravity CLI.
class const AntigravityPluginDescriptor({
  final PlatformTarget? target,
  final String? launchDirectory,
  required final http.Client Function() runtimeDownloadHttpClientFactory,
  final Duration operationTimeout = const Duration(minutes: 2),
  required final Duration versionProbeTimeout,
  final Duration connectBudget = const Duration(seconds: 15),
}) extends BridgePluginDescriptor implements InteractivePluginAuthenticationDescriptor {
  factory production() => AntigravityPluginDescriptor(
    runtimeDownloadHttpClientFactory: http.Client.new,
    // Windows cold starts were slow (~17 s on 1.5.2); keep that headroom for `--version` there.
    versionProbeTimeout: Duration(seconds: Platform.isWindows ? 60 : 10),
  );
  static const binOption = "bin";
  static const cliOptions = [
    PluginValueOption(
      name: binOption,
      help: "Path to Google's official Antigravity CLI (version ${AntigravityRelease.agentVersion})",
      defaultsTo: null,
      allowedValues: null,
      valueHelp: "path",
      validate: null,
    ),
  ];

  @override
  String get id => AntigravityIdentity.pluginId;
  @override
  String get displayName => AntigravityIdentity.displayName;
  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.bridgeDerived;
  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.plugin;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.stopTurn;

  /// Antigravity's `session/load` replays the running turn under replay ids,
  /// not the prompt-id rows the live stream stores.
  @override
  bool get replaysHistoryDuringTurn => false;

  @override
  bool get supportsPromptAttachments => true;

  @override
  bool get namesCommandInvocations => true;

  /// Every runtime the bridge accepts is the exact pinned release, which takes
  /// Sesori's server as a streamable HTTP `mcpServers` entry, so no version gate.
  @override
  bool get injectsSesoriTools => true;

  @override
  bool get connectsSesoriToolsAtStart => true;
  @override
  List<PluginOption> get options => cliOptions;

  @override
  Set<PluginControlCapability> managementCapabilities({required PluginConfig config}) => {
    ...super.managementCapabilities(config: config),
    PluginControlCapability.authentication,
    if (_supportsManagedInstall(config: config)) PluginControlCapability.install,
  };

  bool _supportsManagedInstall({required PluginConfig config}) {
    if (_explicitBinaryPath(config: config) != null) return false;
    return const AntigravityRuntimeManifest().supportsManagedInstallOn(target: _target());
  }

  @override
  Future<bool> needsManagedRuntimeUpgrade({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async {
    if (!_supportsManagedInstall(config: config)) return false;
    return await ManagedRuntimeUpgradeService(
      pathAuthority: const AntigravityManagedRuntimePathAuthority(),
      inventory: const ManagedRuntimeInventory(manifest: AntigravityRuntimeManifest()),
    ).shouldUpgrade(environment: environment, stateDirectory: stateDirectory);
  }

  String? _explicitBinaryPath({required PluginConfig config}) {
    final value = config.value(binOption)?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  PlatformTarget _target() => target ?? PlatformTarget.current();
  String _geminiHome({required String stateDirectory}) => p.join(stateDirectory, "profile");
  String _managedBinaryPath({required String stateDirectory, required PlatformTarget target}) {
    return const AntigravityRuntimeManifest().managedBinaryPathFor(stateDirectory: stateDirectory, target: target);
  }

  AntigravityAcpApi _api({
    required HostProcessService processes,
    required Map<String, String> environment,
  }) {
    const stderrMapper = AntigravityStderrMapper();
    return AntigravityAcpApi(
      processFactory: hostProcessAcpFactory(
        processes: processes,
        environment: environment,
        sharedHelperArguments: const <String>{},
      ),
      stderrInterceptor: AcpOutputInterceptor(maxLineBytes: 65536, consumeLine: stderrMapper.consumeLine),
      commands: HostProcessCommandExecutor(
        processes: processes,
        runInShell: false,
        includeParentEnvironment: false,
        maxCapturedOutputCharactersPerStream: 4096,
      ),
      processes: processes,
    );
  }

  AntigravityRuntimeRepository _runtimeRepository({
    required HostProcessService processes,
    required Map<String, String> environment,
  }) => AntigravityRuntimeRepository(
    runtimeStorage: const AntigravityRuntimeStorage(),
    acpApi: _api(processes: processes, environment: environment),
    launchSpecBuilder: const AntigravityLaunchSpecBuilder(),
  );

  AntigravityRuntimeService _runtime({
    required HostProcessService processes,
    required Map<String, String> environment,
  }) => AntigravityRuntimeService(
    runtimeRepository: _runtimeRepository(processes: processes, environment: environment),
  );

  AntigravityProfileService _profile({
    required HostProcessService processes,
    required String stateDirectory,
    required PlatformTarget target,
  }) {
    return AntigravityProfileService(
      repository: AntigravityProfileRepository(
        storage: AntigravityProfileStorage(
          geminiHome: _geminiHome(stateDirectory: stateDirectory),
          commands: HostProcessCommandExecutor(
            processes: processes,
            runInShell: false,
            includeParentEnvironment: false,
            maxCapturedOutputCharactersPerStream: 4096,
          ),
          target: target,
        ),
      ),
    );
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
    if (!_supportsManagedInstall(config: config)) {
      yield const ProvisionFailed(
        message: "Antigravity managed installation is unavailable with this configuration or platform.",
      );
      return;
    }

    const manifest = AntigravityRuntimeManifest();
    final commandExecutor = HostProcessCommandExecutor(
      processes: processes,
      runInShell: Platform.isWindows,
      includeParentEnvironment: true,
      maxCapturedOutputCharactersPerStream: null,
    );
    if (startAborted.isAborted) throw const PluginStartAbortedException();
    final httpClient = runtimeDownloadHttpClientFactory();
    try {
      final runtimeService = _runtime(processes: processes, environment: environment);
      final installer = const ManagedRuntimeComposition().createInstaller(
        manifest: manifest,
        commandExecutor: commandExecutor,
        downloadClient: BinaryDownloadClient(httpClient: httpClient),
        candidateValidator: AntigravityRuntimeVersionValidator(runtimeService: runtimeService),
        pathAuthority: const AntigravityManagedRuntimePathAuthority(),
        assetResolver: ({required target}) async => manifest.assetFor(target: target),
      );
      yield* installer.install(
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
    final selectedTarget = _target();
    final geminiHome = _geminiHome(stateDirectory: stateDirectory);
    return await AntigravitySetupService(
      runtime: _runtime(processes: processes, environment: environment),
      runtimeVersions: AntigravityRuntimeVersionRepository(
        api: _api(processes: processes, environment: environment),
      ),
      profile: AntigravityProfileInspectionService(
        repository: AntigravityProfileInspectionRepository(
          storage: const AntigravityProfileInspectionStorage(),
        ),
      ),
    ).inspect(
      explicitBinaryPath: _explicitBinaryPath(config: config),
      managedBinaryPath: _managedBinaryPath(stateDirectory: stateDirectory, target: selectedTarget),
      probeEnvironment: const AntigravityEnvironmentBuilder().build(hostEnvironment: environment, additions: const {}),
      target: selectedTarget,
      geminiHome: geminiHome,
      managedInstallAvailable: _supportsManagedInstall(config: config),
      timeout: versionProbeTimeout,
    );
  }

  Future<({AntigravityPreparedProfile profile, AntigravityRuntimeSelected runtime})> _prepareAndResolve({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required StartAbortSignal aborted,
    required String? selectedBinaryPath,
  }) async {
    final selectedTarget = _target();
    final budget = AntigravityAuthenticationBudget(timeout: operationTimeout, abortSignal: aborted);
    final profile = await _profile(
      processes: processes,
      stateDirectory: stateDirectory,
      target: selectedTarget,
    ).prepare(hostEnvironment: environment, budget: budget);
    final resolution = await _runtime(processes: processes, environment: profile.environment).resolve(
      explicitBinaryPath: selectedBinaryPath ?? _explicitBinaryPath(config: config),
      managedBinaryPath: _managedBinaryPath(stateDirectory: stateDirectory, target: selectedTarget),
      geminiHome: profile.geminiHome,
      probeEnvironment: profile.environment,
      target: selectedTarget,
      timeout: budget.remaining,
      abortSignal: aborted,
    );
    if (resolution case final AntigravityRuntimeSelected selected) return (profile: profile, runtime: selected);
    _throwRuntimeFailure(resolution: resolution);
  }

  Never _throwRuntimeFailure({required AntigravityRuntimeResolution resolution}) {
    final error = PluginStartException.userFacing(switch (resolution) {
      AntigravityRuntimeMissing() =>
        "Sesori could not find the Antigravity runtime. Install the official runtime, then restart the harness.",
      AntigravityRuntimeBinaryRejected() =>
        "The Antigravity runtime is not a file. Install the official runtime again, then restart the harness.",
      AntigravityRuntimeContractRejected() =>
        "This Antigravity runtime version is not supported. Install the version Sesori supports, then restart "
            "the harness.",
      AntigravityRuntimeStorageFailed() =>
        "Sesori could not read the Antigravity runtime files. Check the bridge console, then restart the harness.",
      AntigravityRuntimeProbeFailed() || AntigravityRuntimeSelected() =>
        "The Antigravity runtime did not pass its startup check. Check the bridge console, then restart the "
            "harness.",
    }, cause: resolution);
    switch (resolution) {
      case AntigravityRuntimeStorageFailed(:final stackTrace):
        Error.throwWithStackTrace(error, stackTrace);
      case AntigravityRuntimeProbeFailed(:final stackTrace):
        Error.throwWithStackTrace(error, stackTrace);
      case AntigravityRuntimeSelected() ||
          AntigravityRuntimeMissing() ||
          AntigravityRuntimeBinaryRejected() ||
          AntigravityRuntimeContractRejected():
        throw error;
    }
  }

  @override
  Stream<RuntimeProvisionProgress> ensureRuntime({required PluginHost host}) async* {
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();
    try {
      final prepared = await _prepareAndResolve(
        config: host.config,
        processes: host.processes,
        environment: host.environment,
        stateDirectory: host.stateDirectory,
        aborted: host.startAborted,
        selectedBinaryPath: null,
      );
      yield ProvisionReady(binaryPath: prepared.runtime.binary.path);
    } on PluginStartAbortedException {
      rethrow;
    } on Object catch (error, stackTrace) {
      _logPreparationFailure(error: error, stackTrace: stackTrace);
      yield const ProvisionFailed(
        message: "Antigravity runtime validation failed. Check the official runtime and retry.",
      );
    }
  }

  void _logPreparationFailure({required Object error, required StackTrace stackTrace}) {
    switch (error) {
      case PluginStartException(cause: AntigravityRuntimeStorageFailed(:final cause, :final stackTrace)):
        Log.w("[antigravity] runtime inspection failed", cause, stackTrace);
      case PluginStartException(cause: AntigravityRuntimeProbeFailed(:final cause, :final stackTrace)):
        Log.w("[antigravity] runtime validation failed", cause, stackTrace);
      case AntigravityProfileException(:final cause?):
        Log.w("[antigravity] isolated profile preparation failed", cause, stackTrace);
      default:
        Log.w("[antigravity] runtime preparation failed", error, stackTrace);
    }
  }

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
  }) {
    final selectedTarget = _target();
    return const AntigravityAuthenticationComposer().compose(
      processes: processes,
      stateDirectory: stateDirectory,
      environment: environment,
      target: selectedTarget,
      explicitBinaryPath: _explicitBinaryPath(config: config),
      managedBinaryPath: _managedBinaryPath(stateDirectory: stateDirectory, target: selectedTarget),
      aborted: aborted,
      timeout: operationTimeout,
    );
  }

  @override
  Future<BridgePlugin> start(PluginHost host) async {
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();
    final prepared = await _prepareAndResolve(
      config: host.config,
      processes: host.processes,
      environment: host.environment,
      stateDirectory: host.stateDirectory,
      aborted: host.startAborted,
      selectedBinaryPath: host.provisionedRuntimePath,
    );
    final plugin = const AntigravityPluginComposer().compose(
      binary: prepared.runtime.binary,
      profile: prepared.profile,
      launchDirectory: launchDirectory ?? Directory.current.path,
      processFactory: hostProcessAcpFactory(
        processes: host.processes,
        environment: prepared.profile.environment,
        sharedHelperArguments: const <String>{},
      ),
      sesoriMcp: injectsSesoriTools ? host.sesoriMcp : null,
    );
    return await AcpBridgePlugin.start(plugin: plugin, host: host, connectBudget: connectBudget);
  }
}
