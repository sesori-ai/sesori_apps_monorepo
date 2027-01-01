import "dart:io" as io;

import "package:acp_plugin/acp_plugin.dart";
import "package:http/http.dart" as http;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";

import "../muse_binary.dart";
import "../muse_identity.dart";
import "../muse_plugin_impl.dart";
import "muse_runtime_manifest.dart";

const int _setupProbeOutputLimit = 64 * 1024;

typedef MusePluginFactory = MusePlugin Function({
  required String binaryPath,
  required String launchDirectory,
  required Map<String, String> environment,
  required AcpProcessFactory processFactory,
  required SesoriMcpAccess? sesoriMcp,
});

MusePlugin _buildMusePlugin({
  required String binaryPath,
  required String launchDirectory,
  required Map<String, String> environment,
  required AcpProcessFactory processFactory,
  required SesoriMcpAccess? sesoriMcp,
}) => MusePlugin(
  binaryPath: binaryPath,
  launchDirectory: launchDirectory,
  environment: environment,
  processFactory: processFactory,
  sesoriMcp: sesoriMcp,
);

final class const MusePluginDescriptor({
  required final MusePluginFactory _buildPlugin,
  required final Duration _connectBudget,
  required final Duration _versionProbeTimeout,
}) extends BridgePluginDescriptor {
  factory production() => const MusePluginDescriptor(
    buildPlugin: _buildMusePlugin,
    connectBudget: Duration(seconds: 15),
    versionProbeTimeout: Duration(seconds: 20),
  );

  static const String binOption = "bin";

  static const List<PluginOption> cliOptions = [
    PluginValueOption(
      name: binOption,
      help: "Path to the Muse Code CLI binary (muse)",
      defaultsTo: MuseBinary.defaultBinary,
      allowedValues: null,
      valueHelp: "path",
      validate: null,
    ),
  ];

  @override
  String get id => MusePluginIdentity.id;

  @override
  String get displayName => MusePluginIdentity.displayName;

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.bridgeDerived;

  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.plugin;

  /// Muse advertises no steering over ACP, so a prompt sent mid-turn stops it.
  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.stopTurn;

  /// Whether Muse's `session/load` replays a running turn under the live
  /// stream's ids is unverified, so imports wait for the turn to end.
  @override
  bool get replaysHistoryDuringTurn => false;

  /// Muse's `initialize` advertises image prompts (1.4.28 and 1.5.1).
  @override
  bool get supportsPromptAttachments => true;

  /// `muse serve` admits Sesori's MCP server on each session through scoped
  /// session admission, without trusting the workspace, so a checkout's own
  /// hooks and `.mcp.json` servers stay off. Muse 1.5.1 relies on the model
  /// endpoint returning tool names already joined (`mcp__sesori_bridge__x`);
  /// turn this back to `false` to drop Sesori's tools from Muse sessions.
  @override
  bool get injectsSesoriTools => true;

  @override
  bool get connectsSesoriToolsAtStart => true;

  @override
  List<PluginOption> get options => cliOptions;

  String? _explicitBin({required PluginConfig config}) {
    final value = config.value(binOption)?.trim();
    if (value == null || value.isEmpty || value == MuseBinary.defaultBinary) return null;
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
      return const MuseRuntimeManifest().supportsManagedInstallOn(target: PlatformTarget.current());
    } on Object catch (error, stack) {
      Log.w("[${MusePluginIdentity.id}] platform detection failed; managed install unavailable", error, stack);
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
    return await const ManagedRuntimeComposition()
        .createUpgradeService(
          manifest: const MuseRuntimeManifest(),
          versionValidator: _versionValidator(processes: processes),
        )
        .shouldUpgrade(environment: environment, stateDirectory: stateDirectory);
  }

  @override
  Stream<RuntimeProvisionProgress> ensureRuntime({required PluginHost host}) async* {
    yield* const ManagedRuntimeComposition()
        .createProvisioner(
          manifest: const MuseRuntimeManifest(),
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
    const manifest = MuseRuntimeManifest();
    final versionValidator = _versionValidator(processes: processes);
    final httpClient = http.Client();
    try {
      final service = const ManagedRuntimeComposition().createInstaller(
        manifest: manifest,
        commandExecutor: _commandExecutor(processes: processes),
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
    const manifest = MuseRuntimeManifest();
    final selection =
        await ManagedRuntimeSelectionService(
          manifest: manifest,
          versionValidator: _versionValidator(processes: processes),
          inventory: const ManagedRuntimeInventory(manifest: manifest),
        ).select(
          explicitExecutablePath: _explicitBin(config: config),
          fallbackExecutableCandidates: const [],
          environment: environment,
          stateDirectory: stateDirectory,
          abortSignal: StartAbortSignal.never,
        );
    return switch (selection) {
      ManagedRuntimeSelected(:final binaryPath, :final version) => await _inspectLogin(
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

  /// Asks Muse whether it is logged in.
  ///
  /// `muse usage --json` neither starts a session nor needs workspace trust,
  /// and while logged out it fails at once with "not logged in: run `muse
  /// login` first" (verified 1.4.28 and 1.5.1). Only that wording downgrades setup;
  /// any other answer, such as a network error from a logged-in account,
  /// leaves a working install ready.
  Future<PluginSetupStatus> _inspectLogin({
    required String binaryPath,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String runtimeVersion,
    required String? newerRuntimeVersion,
  }) async {
    final CommandResult result;
    try {
      result = await _commandExecutor(processes: processes).run(
        executable: binaryPath,
        arguments: const ["usage", "--json"],
        workingDirectory: null,
        environment: environment,
        timeout: _versionProbeTimeout,
      );
    } on Object catch (error, stackTrace) {
      Log.w("[${MusePluginIdentity.id}] login probe failed for '$binaryPath usage --json'", error, stackTrace);
      return PluginSetupUnknown.versioned(
        actionHint: "Muse Code login could not be determined. Run `muse usage` locally, then retry.",
        runtimeVersion: runtimeVersion,
      );
    }
    final output = "${result.stdout}\n${result.stderr}".toLowerCase();
    if (!output.contains("not logged in")) {
      return PluginSetupReady.versioned(runtimeVersion: runtimeVersion, newerRuntimeVersion: newerRuntimeVersion);
    }
    return PluginSetupAuthenticationRequired.versioned(
      actionHint: "Run `muse login` on this machine, then retry setup detection.",
      runtimeVersion: runtimeVersion,
      newerRuntimeVersion: newerRuntimeVersion,
    );
  }

  HostProcessCommandExecutor _commandExecutor({required HostProcessService processes}) => HostProcessCommandExecutor(
    includeParentEnvironment: true,
    processes: processes,
    runInShell: io.Platform.isWindows,
    maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
  );

  RuntimeVersionValidator _versionValidator({required HostProcessService processes}) => RuntimeVersionValidator(
    commandExecutor: _commandExecutor(processes: processes),
    manifest: const MuseRuntimeManifest(),
    probeTimeout: _versionProbeTimeout,
    executableLocator: const IoHostExecutableLocator(platformIsWindows: null),
  );

  @override
  Future<BridgePlugin> start(PluginHost host) async {
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();
    final binaryPath = host.provisionedRuntimePath;
    if (binaryPath == null) {
      throw const PluginStartException.userFacing(
        "No supported Muse Code CLI is available. Install or update Muse Code, then restart the bridge.",
        cause: null,
      );
    }
    final muse = _buildPlugin(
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
    return await AcpBridgePlugin.start(plugin: muse, host: host, connectBudget: _connectBudget);
  }
}
