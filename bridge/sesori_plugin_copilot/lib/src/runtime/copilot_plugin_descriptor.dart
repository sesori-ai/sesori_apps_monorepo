import "dart:io" as io;

import "package:acp_plugin/acp_plugin.dart";
import "package:http/http.dart" as http;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";

import "../copilot_binary.dart";
import "../copilot_identity.dart";
import "../copilot_plugin_impl.dart";
import "copilot_runtime_manifest.dart";
import "copilot_runtime_version_validator.dart";

const int _setupProbeOutputLimit = 64 * 1024;

typedef CopilotPluginFactory = CopilotPlugin Function({
  required String binaryPath,
  required String launchDirectory,
  required Map<String, String> environment,
  required AcpProcessFactory processFactory,
  required SesoriMcpAccess? sesoriMcp,
});

CopilotPlugin _buildCopilotPlugin({
  required String binaryPath,
  required String launchDirectory,
  required Map<String, String> environment,
  required AcpProcessFactory processFactory,
  required SesoriMcpAccess? sesoriMcp,
}) => CopilotPlugin(
  binaryPath: binaryPath,
  launchDirectory: launchDirectory,
  environment: environment,
  processFactory: processFactory,
  sesoriMcp: sesoriMcp,
);

final class const CopilotPluginDescriptor({
  required final CopilotPluginFactory _buildPlugin,
  required final Duration _connectBudget,
  required final Duration _versionProbeTimeout,
}) extends BridgePluginDescriptor {
  factory production() => const CopilotPluginDescriptor(
    buildPlugin: _buildCopilotPlugin,
    connectBudget: Duration(seconds: 15),
    versionProbeTimeout: Duration(seconds: 20),
  );

  static const String binOption = "bin";

  static const List<PluginOption> cliOptions = [
    PluginValueOption(
      name: binOption,
      help: "Path to the GitHub Copilot CLI binary (copilot)",
      defaultsTo: CopilotBinary.defaultBinary,
      allowedValues: null,
      valueHelp: "path",
      validate: null,
    ),
  ];

  @override
  String get id => CopilotPluginIdentity.id;

  @override
  String get displayName => CopilotPluginIdentity.displayName;

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.bridgeDerived;

  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.plugin;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.stopTurn;

  /// Copilot's `session/load` replays the running turn under replay ids, not
  /// the prompt-id rows the live stream stores.
  @override
  bool get replaysHistoryDuringTurn => false;

  /// Copilot advertises a native `/compact` over ACP (verified 1.0.109).
  @override
  bool get supportsCompactionOnRequest => true;

  @override
  bool get supportsPromptAttachments => true;

  @override
  bool get injectsSesoriTools => true;

  @override
  bool get connectsSesoriToolsAtStart => true;

  @override
  bool get namesCommandInvocations => true;

  @override
  List<PluginOption> get options => cliOptions;

  String? _explicitBin({required PluginConfig config}) {
    final value = config.value(binOption)?.trim();
    if (value == null || value.isEmpty || value == CopilotBinary.defaultBinary) return null;
    return value;
  }

  @override
  Set<PluginControlCapability> managementCapabilities({required PluginConfig config}) {
    return {
      ...super.managementCapabilities(config: config),
      if (_supportsManagedInstall(config: config)) PluginControlCapability.install,
    };
  }

  bool _supportsManagedInstall({required PluginConfig config}) {
    if (_explicitBin(config: config) != null) return false;
    try {
      return const CopilotRuntimeManifest().supportsManagedInstallOn(target: PlatformTarget.current());
    } on Object catch (error, stack) {
      Log.w("[${CopilotPluginIdentity.id}] platform detection failed; managed install unavailable", error, stack);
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
    const manifest = CopilotRuntimeManifest();
    return await const ManagedRuntimeComposition()
        .createUpgradeService(
          manifest: manifest,
          versionValidator: _versionValidator(processes: processes),
        )
        .shouldUpgrade(environment: environment, stateDirectory: stateDirectory);
  }

  @override
  Stream<RuntimeProvisionProgress> ensureRuntime({required PluginHost host}) async* {
    const manifest = CopilotRuntimeManifest();
    yield* const ManagedRuntimeComposition()
        .createProvisioner(
          manifest: manifest,
          versionValidator: _versionValidator(processes: host.processes),
          fallbackExecutableCandidates: const [],
        )
        .provision(
          host: host,
          explicitExecutablePath: _explicitBin(config: host.config),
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
    const manifest = CopilotRuntimeManifest();
    final commandExecutor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: io.Platform.isWindows,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
    );
    final versionValidator = RuntimeVersionValidator(
      commandExecutor: commandExecutor,
      manifest: manifest,
      probeTimeout: _versionProbeTimeout,
      executableLocator: const IoHostExecutableLocator(platformIsWindows: null),
    );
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
  Future<PluginSetupStatus> inspectSetup({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async {
    const manifest = CopilotRuntimeManifest();
    final explicitBin = _explicitBin(config: config);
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
      ManagedRuntimeSelected(:final version) => PluginSetupReady.versioned(
        runtimeVersion: version.raw,
        newerRuntimeVersion: selection.newerVersion(manifest: manifest),
      ),
      ManagedRuntimeExplicitNotSelected(:final primaryRejection) => _explicitSetupStatus(
        rejection: primaryRejection,
      ),
      ManagedRuntimePathNotSelected(:final primaryRejection) => _pathSetupStatus(
        rejection: primaryRejection,
        minimumVersion: manifest.minPathVersion.raw,
      ),
      ManagedRuntimeAutomaticNotSelected(:final primaryRejection, :final managedRejection) => _automaticSetupStatus(
        primaryRejection: primaryRejection,
        managedRejection: managedRejection,
        supportsManagedInstall: _supportsManagedInstall(config: config),
      ),
    };
  }

  PluginSetupStatus _explicitSetupStatus({required ManagedRuntimeRejection rejection}) {
    return switch (rejection) {
      ManagedRuntimeProbeRejected(outcome: RuntimeProbeMissing()) => const PluginSetupRuntimeMissing(
        actionHint: "Fix the configured GitHub Copilot CLI path, then restart the bridge.",
      ),
      ManagedRuntimeVersionRejected() => const PluginSetupUnavailable(
        actionHint: "Update the configured GitHub Copilot CLI, then restart the bridge.",
      ),
      ManagedRuntimeProbeRejected() => const PluginSetupUnknown(
        actionHint: "GitHub Copilot setup could not be determined. Verify the configured CLI and retry.",
      ),
    };
  }

  PluginSetupStatus _pathSetupStatus({
    required ManagedRuntimeRejection rejection,
    required String minimumVersion,
  }) {
    return switch (rejection) {
      ManagedRuntimeVersionRejected(:final version) => PluginSetupRuntimeOutdated(
        actionHint: "Update the global GitHub Copilot CLI to $minimumVersion or newer using its installation method.",
        runtimeVersion: version.raw,
      ),
      ManagedRuntimeProbeRejected() => const PluginSetupUnknown(
        actionHint: "The global GitHub Copilot CLI could not be verified. Check it locally and retry setup detection.",
      ),
    };
  }

  PluginSetupStatus _automaticSetupStatus({
    required ManagedRuntimeRejection primaryRejection,
    required ManagedRuntimeRejection managedRejection,
    required bool supportsManagedInstall,
  }) {
    if (_isUnknownRejection(primaryRejection) || _isUnknownRejection(managedRejection)) {
      return const PluginSetupUnknown(
        actionHint: "GitHub Copilot setup could not be determined. Verify the local CLI and retry.",
      );
    }
    return PluginSetupRuntimeMissing(
      actionHint: supportsManagedInstall
          ? null
          : "Install GitHub Copilot CLI locally, authenticate with `copilot login`, then retry setup detection.",
    );
  }

  bool _isUnknownRejection(ManagedRuntimeRejection rejection) {
    return switch (rejection) {
      ManagedRuntimeProbeRejected(outcome: RuntimeProbeMissing()) || ManagedRuntimeVersionRejected() => false,
      ManagedRuntimeProbeRejected() => true,
    };
  }

  RuntimeVersionValidator _versionValidator({required HostProcessService processes}) => CopilotRuntimeVersionValidator(
    commandExecutor: HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: io.Platform.isWindows,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
    ),
    probeTimeout: _versionProbeTimeout,
    executableLocator: const IoHostExecutableLocator(platformIsWindows: null),
  );

  @override
  Future<BridgePlugin> start(PluginHost host) async {
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();
    final binaryPath = host.provisionedRuntimePath;
    if (binaryPath == null) {
      throw const PluginStartException.userFacing(
        "No supported GitHub Copilot CLI is available. Install or update Copilot CLI, then restart the bridge.",
        cause: null,
      );
    }
    final copilot = _buildPlugin(
      binaryPath: binaryPath,
      launchDirectory: io.Directory.current.path,
      environment: const {},
      processFactory: hostProcessAcpFactory(
        processes: host.processes,
        environment: host.environment,
        sharedHelperArguments: const <String>{},
      ),
      sesoriMcp: injectsSesoriTools ? host.sesoriMcp : null,
    );
    return await AcpBridgePlugin.start(plugin: copilot, host: host, connectBudget: _connectBudget);
  }
}
