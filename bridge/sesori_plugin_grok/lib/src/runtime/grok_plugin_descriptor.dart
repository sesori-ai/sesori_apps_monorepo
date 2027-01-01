import "dart:async";
import "dart:io" as io;

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show
        CommandResult,
        HostProcessCommandExecutor,
        IoHostExecutableLocator,
        SemanticVersion,
        folderHoldsFile,
        stripAnsi;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/grok_acp_api.dart";
import "../api/grok_session_store_api.dart";
import "../grok_binary.dart";
import "../grok_identity.dart";
import "../grok_plugin_impl.dart";
import "../repositories/grok_catalog_repository.dart";

const int _setupProbeOutputLimit = 64 * 1024;

/// Direct-CLI descriptor for the user-installed Grok Build runtime.
///
/// Sesori never installs Grok. Setup runs bounded `--version`, `grok models`
/// and ACP initialize probes, so a release that speaks another protocol than
/// this plugin never shows as ready.
class const GrokPluginDescriptor() extends BridgePluginDescriptor implements InteractivePluginAuthenticationDescriptor {
  static const Duration _connectBudget = Duration(seconds: 15);
  static const Duration _versionProbeTimeout = Duration(seconds: 20);
  static const IoHostExecutableLocator _executableLocator = IoHostExecutableLocator(platformIsWindows: null);

  /// Oldest Grok Build release supported by this plugin.
  static const String minVersion = "1.0.5";

  /// Latest stable Grok Build release targeted by this plugin.
  static const String targetVersion = "2.0.25";

  static final SemanticVersion _minimumVersion = SemanticVersion.parse(value: minVersion);
  static final SemanticVersion _targetVersion = SemanticVersion.parse(value: targetVersion);

  /// Namespaced by the bridge CLI mapper as `--grok-bin`.
  static const String binOption = "bin";

  static const List<PluginOption> cliOptions = [
    PluginValueOption(
      name: binOption,
      help: "Path to the Grok Build CLI binary (grok)",
      defaultsTo: GrokBinary.defaultBinary,
      allowedValues: null,
      valueHelp: "path",
      validate: null,
    ),
  ];

  @override
  String get id => GrokPluginIdentity.id;

  @override
  String get displayName => GrokPluginIdentity.displayName;

  @override
  Future<PluginSessionHistoryStore?> sessionHistoryStore({
    required PluginConfig config,
    required Map<String, String> environment,
  }) async {
    final sessions = GrokSessionStoreApi.forHome(environment: environment, pluginId: id).sessionsRoot;
    if (sessions == null || !await folderHoldsFile(path: sessions)) return null;
    return PluginSessionHistoryStore(
      path: sessions,
      layout:
          "a folder per session, in a folder per project named after its percent-encoded path; "
          "summary.json describes it and ${GrokSessionStoreApi.updatesFileName} holds the conversation as one "
          'JSON-RPC notification per line; "session/update" lines whose params.update.sessionUpdate is '
          '"user_message_chunk" carry the user\'s messages as text content',
    );
  }

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.bridgeDerived;

  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.plugin;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.stopTurn;

  /// Grok's `session/load` replays the running turn under replay ids, not
  /// the prompt-id rows the live stream stores.
  @override
  bool get replaysHistoryDuringTurn => false;

  /// Grok Build advertises a native `/compact` over ACP (verified 1.0.30).
  @override
  bool get supportsCompactionOnRequest => true;

  /// Grok forwards ACP inline image blocks to the model and replays them on
  /// `session/load` (verified 1.0.100, and 1.0.30 although it advertised no
  /// image capability), so phone attachments go inline like other ACP harnesses.
  @override
  bool get supportsPromptAttachments => true;

  @override
  bool get injectsSesoriTools => true;

  @override
  bool get namesCommandInvocations => true;

  @override
  List<PluginOption> get options => cliOptions;

  String? _explicitBin({required PluginConfig config}) {
    final value = config.value(binOption)?.trim();
    if (value == null || value.isEmpty || value == GrokBinary.defaultBinary) return null;
    return value;
  }

  @override
  Stream<RuntimeProvisionProgress> ensureRuntime({required PluginHost host}) async* {
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();

    final executablePath = _explicitBin(config: host.config) ?? GrokBinary.defaultBinary;
    final runtime = await _probeRuntime(
      executablePath: executablePath,
      processes: host.processes,
      environment: host.environment,
    );
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();

    switch (runtime) {
      case _GrokRuntimeReady():
        yield ProvisionReady(binaryPath: executablePath);
      case _GrokRuntimeMissing():
        yield const ProvisionFailed(
          message: "Grok Build is unavailable. Install it with xAI's official installer, then retry.",
        );
      case _GrokRuntimeOutdated():
        yield const ProvisionFailed(
          message: "The Grok Build version is too old. Update Grok, then retry.",
        );
      case _GrokRuntimeUnknown() || _GrokRuntimeUnrecognized():
        yield const ProvisionFailed(
          message: "The Grok Build runtime could not be verified. Check the local install, then retry.",
        );
    }
  }

  @override
  bool get setupChecksLogin => true;

  @override
  Set<PluginControlCapability> managementCapabilities({required PluginConfig config}) => {
    ...super.managementCapabilities(config: config),
    PluginControlCapability.linkAuthentication,
  };

  /// Runs `grok login --device-auth`. Grok Build 2 prints a page on cursor.com,
  /// 1.x one on accounts.x.ai with a code the page shows too.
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
    events: LinkAuthenticationService(
      processes: processes,
      logTag: id,
      executable: _explicitBin(config: config) ?? GrokBinary.defaultBinary,
      arguments: const ["login", "--device-auth"],
      environment: environment,
      runInShell: io.Platform.isWindows,
      hosts: const {"cursor.com", "accounts.x.ai"},
      // People would not expect Grok's page on cursor.com.
      showsHost: true,
      aborted: aborted,
    ).authenticate(),
  );

  @override
  Future<PluginSetupStatus> inspectSetup({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async {
    final explicitBin = _explicitBin(config: config);
    final runtime = await _probeRuntime(
      executablePath: explicitBin ?? GrokBinary.defaultBinary,
      processes: processes,
      environment: environment,
    );

    switch (runtime) {
      case _GrokRuntimeReady(:final version):
        // xAI still serves 1.x on a release channel of its own.
        final isBehind = version.major >= 2 && version.compareTo(_targetVersion) < 0;
        return await _inspectAuthentication(
          executablePath: explicitBin ?? GrokBinary.defaultBinary,
          processes: processes,
          environment: environment,
          runtimeVersion: version.toString(),
          newerRuntimeVersion: isBehind ? targetVersion : null,
        );
      case _GrokRuntimeMissing():
        return PluginSetupRuntimeMissing(
          actionHint: explicitBin == null
              ? "Install Grok Build with xAI's official installer, then restart the bridge."
              : "Fix the configured Grok Build binary path, then restart the bridge.",
        );
      case _GrokRuntimeOutdated(:final version):
        if (explicitBin == null) {
          return PluginSetupRuntimeOutdated(
            actionHint: "Update the global Grok Build installation to ${_minimumVersion.toString()} or newer.",
            runtimeVersion: version,
          );
        }
        return const PluginSetupUnavailable(
          actionHint: "Update the configured Grok Build binary or fix `--grok-bin`, then restart the bridge.",
        );
      case _GrokRuntimeUnknown() || _GrokRuntimeUnrecognized():
        return const PluginSetupUnknown(
          actionHint: "Grok Build setup could not be verified. Run `grok --version` locally, then retry.",
        );
    }
  }

  /// Asks Grok Build whether it is signed in.
  ///
  /// `grok models` reports the account state ahead of a model list that is
  /// identical whether or not credentials exist, so the authentication line is
  /// the signal. Only that line downgrades setup: listing neither creates a
  /// session, starts ACP, nor invokes login, and unrecognized wording leaves
  /// setup ready rather than blocking a working install.
  Future<PluginSetupStatus> _inspectAuthentication({
    required String executablePath,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String runtimeVersion,
    required String? newerRuntimeVersion,
  }) async {
    final executor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: io.Platform.isWindows,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
    );
    final CommandResult result;
    try {
      result = await executor.run(
        executable: executablePath,
        arguments: const ["models"],
        workingDirectory: null,
        environment: environment,
        timeout: _versionProbeTimeout,
      );
    } on Object catch (error, stackTrace) {
      Log.w("[grok] model listing probe failed for '$executablePath models'", error, stackTrace);
      return PluginSetupUnknown.versioned(
        actionHint: "Grok Build authentication could not be determined. Run `grok models` locally, then retry.",
        runtimeVersion: runtimeVersion,
      );
    }
    final listing = "${result.stdout}\n${result.stderr}".toLowerCase();
    if (listing.contains("not authenticated")) {
      return PluginSetupAuthenticationRequired.versioned(
        actionHint: "Run `grok login` on this machine, then retry setup detection.",
        runtimeVersion: runtimeVersion,
        newerRuntimeVersion: newerRuntimeVersion,
      );
    }
    return await _inspectProtocol(
      executablePath: executablePath,
      processes: processes,
      environment: environment,
      runtimeVersion: runtimeVersion,
      newerRuntimeVersion: newerRuntimeVersion,
    );
  }

  /// Checks that Grok answers ACP initialize the way this plugin reads it.
  Future<PluginSetupStatus> _inspectProtocol({
    required String executablePath,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String runtimeVersion,
    required String? newerRuntimeVersion,
  }) async {
    final repository = GrokCatalogRepository(
      api: GrokAcpApi(
        binaryPath: executablePath,
        processFactory: hostProcessAcpFactory(
          processes: processes,
          environment: environment,
          sharedHelperArguments: const <String>{},
        ),
        environment: environment,
      ),
    );
    try {
      await repository.discoverCatalog(cwd: io.Directory.current.path, timeout: _connectBudget);
    } on Object catch (error, stackTrace) {
      Log.w("[grok] setup could not talk to Grok Build $runtimeVersion", error, stackTrace);
      return PluginSetupUnknown.versioned(
        actionHint: "Sesori could not connect to this version of Grok Build. Update Sesori and Grok Build, then retry.",
        runtimeVersion: runtimeVersion,
      );
    }
    return PluginSetupReady.versioned(runtimeVersion: runtimeVersion, newerRuntimeVersion: newerRuntimeVersion);
  }

  Future<_GrokRuntimeProbe> _probeRuntime({
    required String executablePath,
    required HostProcessService processes,
    required Map<String, String> environment,
  }) async {
    final executor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: io.Platform.isWindows,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
    );
    final CommandResult result;
    try {
      result = await executor.run(
        executable: executablePath,
        arguments: const ["--version"],
        workingDirectory: null,
        environment: environment,
        timeout: _versionProbeTimeout,
      );
    } on TimeoutException catch (error, stackTrace) {
      Log.w(
        "[grok] version probe '$executablePath --version' did not exit within "
        "${_versionProbeTimeout.inSeconds}s",
        error,
        stackTrace,
      );
      return const _GrokRuntimeUnknown();
    } on io.ProcessException catch (error, stackTrace) {
      if (_executableLocator.isProcessMissingError(error: error) &&
          _executableLocator.isPathCommandAbsent(
            executable: executablePath,
            environment: environment,
            workingDirectory: null,
          )) {
        return const _GrokRuntimeMissing();
      }
      Log.w("[grok] version probe could not launch '$executablePath --version'", error, stackTrace);
      return const _GrokRuntimeUnknown();
    } on Object catch (error, stackTrace) {
      Log.w("[grok] version probe could not launch '$executablePath --version'", error, stackTrace);
      return const _GrokRuntimeUnknown();
    }

    if (result.exitCode != 0) {
      if (_executableLocator.isPathCommandAbsent(
        executable: executablePath,
        environment: environment,
        workingDirectory: null,
      )) {
        return const _GrokRuntimeMissing();
      }
      Log.w("[grok] version probe '$executablePath --version' exited with code ${result.exitCode}");
      return const _GrokRuntimeUnknown();
    }

    final parsed = _tryParseVersion(output: "${result.stdout}\n${result.stderr}");
    if (parsed == null) return const _GrokRuntimeUnrecognized();
    if (parsed.compareTo(_minimumVersion) < 0) {
      Log.w(
        "[grok] Grok Build ${parsed.toString()} is below the supported minimum ${_minimumVersion.toString()}",
      );
      return _GrokRuntimeOutdated(version: parsed.toString());
    }
    return _GrokRuntimeReady(version: parsed);
  }

  SemanticVersion? _tryParseVersion({required String output}) {
    final sanitized = stripAnsi(value: output);
    for (final rawLine in sanitized.split("\n")) {
      final tokens = rawLine.trim().split(RegExp(r"\s+"));
      if (tokens.isEmpty || tokens.first.toLowerCase() != GrokBinary.defaultBinary) continue;
      var versionIndex = 1;
      if (tokens.length > versionIndex && tokens[versionIndex].toLowerCase() == "version") versionIndex++;
      if (tokens.length <= versionIndex) continue;
      final token = tokens[versionIndex];
      final candidate = (token.startsWith("v") || token.startsWith("V")) ? token.substring(1) : token;
      final version = SemanticVersion.tryParse(value: candidate);
      if (version != null) return version;
    }
    return null;
  }

  @override
  Future<BridgePlugin> start(PluginHost host) async {
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();

    final binaryPath = _explicitBin(config: host.config) ?? host.provisionedRuntimePath ?? GrokBinary.defaultBinary;
    final cwd = io.Directory.current.path;
    final grok = GrokPlugin(
      binaryPath: binaryPath,
      launchDirectory: cwd,
      environment: host.environment,
      processFactory: hostProcessAcpFactory(
        processes: host.processes,
        environment: host.environment,
        sharedHelperArguments: const <String>{},
      ),
      clock: host.clock,
      sesoriMcp: injectsSesoriTools ? host.sesoriMcp : null,
    );
    return await AcpBridgePlugin.start(plugin: grok, host: host, connectBudget: _connectBudget);
  }
}

sealed class const _GrokRuntimeProbe();

final class const _GrokRuntimeReady({required final SemanticVersion version}) extends _GrokRuntimeProbe;

final class const _GrokRuntimeMissing() extends _GrokRuntimeProbe;

final class const _GrokRuntimeOutdated({required final String version}) extends _GrokRuntimeProbe;

final class const _GrokRuntimeUnknown() extends _GrokRuntimeProbe;

final class const _GrokRuntimeUnrecognized() extends _GrokRuntimeProbe;
