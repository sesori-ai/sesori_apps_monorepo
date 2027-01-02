import "dart:async";
import "dart:io" as io;

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show CommandResult, HostProcessCommandExecutor, IoHostExecutableLocator, SemanticVersion, stripAnsi;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/hermes_acp_api.dart";
import "../api/hermes_gateway_api.dart";
import "../api/hermes_profile_api.dart";
import "../hermes_binary.dart";
import "../hermes_event_mapper.dart";
import "../hermes_identity.dart";
import "../hermes_plugin_impl.dart";
import "../repositories/hermes_catalog_repository.dart";
import "../repositories/hermes_gateway_repository.dart";
import "../repositories/hermes_started_session_repository.dart";
import "../services/hermes_gateway_turn_service.dart";
import "../services/hermes_sesori_tools_gate.dart";
import "../services/hermes_session_options_service.dart";

const int _setupProbeOutputLimit = 64 * 1024;

/// The bridge process's environment, which `hermes acp` inherits: the
/// profile [HermesPluginDescriptor] reads before Hermes runs.
Map<String, String> hermesProcessEnvironment() => io.Platform.environment;

/// The Hermes Agent plugin descriptor.
///
/// Hermes drives a `hermes acp` stdio subprocess over the generic ACP
/// machinery, so it needs no managed-runtime supervisor and no managed
/// install (Hermes installs itself; the bridge resolves it on PATH). It
/// declares its CLI surface, probes the `hermes` CLI for availability and a
/// configured model/provider, and on [start] spawns the agent through the
/// [PluginHost] process seam and returns an [AcpBridgePlugin].
///
class const HermesPluginDescriptor({
  /// The environment `hermes acp` starts with, read while Hermes is not
  /// running to find its active profile.
  required final Map<String, String> Function() _profileEnvironment,

  /// The Hermes version the last `acp --version` probe found. The bridge
  /// probes every enabled plugin at startup, and again at each setup check
  /// and start.
  required final HermesProbedVersion _probed,
}) extends BridgePluginDescriptor {
  static const Duration _connectBudget = Duration(seconds: 15);
  static const Duration _versionProbeTimeout = Duration(seconds: 20);

  /// A busy gateway answers pings late: up to 9.1 s, measured on Hermes 1.0.8
  /// with 11 busy sessions on a loaded computer.
  static const Duration _gatewayPingInterval = Duration(seconds: 60);
  static const IoHostExecutableLocator _executableLocator = IoHostExecutableLocator(platformIsWindows: null);

  /// First Hermes Agent release that ends every tool call over ACP. Before it,
  /// finished tools could show as failed (NousResearch/hermes-agent#50723).
  static const String minVersion = "0.21.4";

  /// Latest stable Hermes Agent release targeted by this plugin.
  static const String targetVersion = "1.1.2";

  /// Oldest Hermes Agent release that scopes each ACP session's MCP servers
  /// to that session (0.22.1) and rebinds them when a load sends a changed
  /// entry (0.22.3), so every session reaches Sesori with its own token.
  static const String sesoriToolsMinVersion = "0.22.3";

  /// First Hermes Agent release containing NousResearch/hermes-agent#172734,
  /// the fix for #143502: before it, an ACP session that gets any MCP server
  /// loses the profile's own MCP servers ("not connected"), so Sesori's server
  /// goes only to a profile without servers of its own. The check goes once
  /// [minVersion] reaches this release.
  static const String sessionMcpKeepsProfileServersVersion = "1.0.8";

  /// Oldest Hermes Agent release with `hermes gateway attach`, which reaches one
  /// session's turn on the shared gateway. 0.22.1 and 0.22.3 to 0.23.0 run turns
  /// there without it; older ones run them in `hermes acp` itself.
  static const String gatewayAttachMinVersion = "0.23.1";

  static final SemanticVersion _gatewayAttachMinHermesVersion = SemanticVersion.parse(value: gatewayAttachMinVersion);
  static final SemanticVersion _minHermesVersion = SemanticVersion.parse(value: minVersion);
  static final SemanticVersion _targetHermesVersion = SemanticVersion.parse(value: targetVersion);
  static final SemanticVersion _sesoriToolsMinHermesVersion = SemanticVersion.parse(value: sesoriToolsMinVersion);
  static final SemanticVersion _sessionMcpKeepsProfileServersHermesVersion = SemanticVersion.parse(
    value: sessionMcpKeepsProfileServersVersion,
  );

  /// CLI option naming the Hermes CLI binary (path or PATH name). Declared
  /// as the bare local name; the bridge's [PluginCliOptionsMapper] namespaces
  /// it to the public `--hermes-bin` flag.
  static const String binOption = "bin";

  static const List<PluginOption> cliOptions = [
    PluginValueOption(
      name: binOption,
      help: "Path to the Hermes CLI binary (hermes)",
      defaultsTo: HermesBinary.defaultBinary,
      allowedValues: null,
      valueHelp: "path",
      validate: null,
    ),
  ];

  @override
  String get id => HermesPluginIdentity.id;

  @override
  String get displayName => HermesPluginIdentity.displayName;

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.bridgeDerived;

  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.plugin;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.stopTurn;

  /// Hermes's `session/load` replays the running turn under replay ids, not
  /// the prompt-id rows the live stream stores: it stamps message ids on live
  /// replies only.
  @override
  bool get replaysHistoryDuringTurn => false;

  /// Hermes advertises a native `/compress` over ACP (verified v0.21.5).
  @override
  bool get supportsCompactionOnRequest => true;

  /// Hermes advertises `prompt_capabilities.image` at initialize, so the
  /// phone attachment flow works against this backend as-is.
  @override
  bool get supportsPromptAttachments => true;

  @override
  bool get namesCommandInvocations => true;

  /// While Hermes is not running, the last probed version and the active
  /// profile decide, as [HermesSesoriToolsGate] does once it runs: an
  /// unprobed install or one older than [sesoriToolsMinVersion] stays off
  /// Sesori's harness list, as does a profile with MCP servers of its own
  /// until a release with the upstream fix is known. Once Hermes runs,
  /// [HermesPlugin.carriesSesoriTools] decides.
  @override
  bool get injectsSesoriTools => switch (HermesSesoriToolsSupport.forVersion(
    version: _probed.version,
    minVersion: _sesoriToolsMinHermesVersion,
    fixedVersion: _sessionMcpKeepsProfileServersHermesVersion,
  )) {
    HermesSesoriToolsSupport.none => false,
    HermesSesoriToolsSupport.full => true,
    HermesSesoriToolsSupport.withoutOwnMcpServers =>
      HermesSesoriToolsGate.ownMcpServerCount(profile: HermesProfileApi(environment: _profileEnvironment())) == 0,
  };

  @override
  List<PluginOption> get options => cliOptions;

  /// The explicit `--hermes-bin` override, or null when unset, empty, or left
  /// at the bare default (which means "resolve on PATH").
  String? _explicitBin({required PluginConfig config}) {
    final value = config.value(binOption)?.trim();
    if (value == null || value.isEmpty || value == HermesBinary.defaultBinary) return null;
    return value;
  }

  @override
  Stream<RuntimeProvisionProgress> ensureRuntime({required PluginHost host}) async* {
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();

    final executablePath = _explicitBin(config: host.config) ?? HermesBinary.defaultBinary;
    final runtime = await _probeHermesRuntime(
      executablePath: executablePath,
      processes: host.processes,
      environment: host.environment,
    );
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();

    switch (runtime) {
      case _HermesRuntimeReady():
        yield ProvisionReady(binaryPath: executablePath);
      case _HermesRuntimeMissing() || _HermesRuntimePreAcpInstall():
        yield const ProvisionFailed(
          message: "Hermes ACP is unavailable. Install or update Hermes, then retry.",
        );
      case _HermesRuntimeOutdated():
        yield const ProvisionFailed(
          message: "The Hermes Agent version is too old. Update Hermes, then retry.",
        );
      case _HermesRuntimeUnknown() || _HermesRuntimeUnrecognized():
        yield const ProvisionFailed(
          message: "The Hermes ACP runtime could not be verified. Check the local install, then retry.",
        );
    }
  }

  @override
  Future<PluginSetupStatus> inspectSetup({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async {
    final explicitBin = _explicitBin(config: config);
    final executablePath = explicitBin ?? HermesBinary.defaultBinary;
    final runtime = await _probeHermesRuntime(
      executablePath: executablePath,
      processes: processes,
      environment: environment,
    );

    final String runtimeVersion;
    final String? newerRuntimeVersion;
    switch (runtime) {
      case _HermesRuntimeMissing():
        return PluginSetupRuntimeMissing(
          actionHint: explicitBin != null
              ? "Fix the configured Hermes CLI path, then restart the bridge."
              : "Install Hermes Agent locally, then retry setup detection.",
        );
      case _HermesRuntimePreAcpInstall():
        if (explicitBin == null) {
          return const PluginSetupRuntimeOutdated(
            actionHint: "Update the global Hermes Agent installation to a release with ACP support.",
            runtimeVersion: null,
          );
        }
        return const PluginSetupUnavailable(
          actionHint: "Update the configured Hermes CLI to a release with ACP support, then restart the bridge.",
        );
      case _HermesRuntimeOutdated(:final version):
        if (explicitBin == null) {
          return PluginSetupRuntimeOutdated(
            actionHint: "Update the global Hermes Agent installation to ${_minHermesVersion.toString()} or newer.",
            runtimeVersion: version,
          );
        }
        return const PluginSetupUnavailable(
          actionHint:
              "The configured Hermes CLI path points to an unsupported version. "
              "Update that install or fix `--hermes-bin`.",
        );
      case _HermesRuntimeUnrecognized() || _HermesRuntimeUnknown():
        return const PluginSetupUnknown(
          actionHint: "Hermes setup could not be determined. Verify the local install and retry.",
        );
      case _HermesRuntimeReady(:final version):
        runtimeVersion = version.toString();
        newerRuntimeVersion = version.compareTo(_targetHermesVersion) < 0 ? targetVersion : null;
    }

    final statusResult = await _probeHermesStatus(
      executablePath: executablePath,
      processes: processes,
      environment: environment,
    );
    if (statusResult == null) {
      return PluginSetupUnknown.versioned(
        actionHint: "Hermes authentication could not be determined. Run `hermes status` locally and retry.",
        runtimeVersion: runtimeVersion,
      );
    }
    final (:model, :provider) = _statusValues(result: statusResult);
    if (_isConfiguredStatusValue(value: model) && _isConfiguredStatusValue(value: provider)) {
      return PluginSetupReady.versioned(runtimeVersion: runtimeVersion, newerRuntimeVersion: newerRuntimeVersion);
    }
    if (model != null || provider != null) {
      return PluginSetupAuthenticationRequired.versioned(
        actionHint: "Configure a model and provider with `hermes setup` or `hermes model` on this machine, then retry setup detection.",
        runtimeVersion: runtimeVersion,
        newerRuntimeVersion: newerRuntimeVersion,
      );
    }
    return PluginSetupUnknown.versioned(
      actionHint: "Hermes setup could not be determined. Run `hermes status` locally and retry.",
      runtimeVersion: runtimeVersion,
    );
  }

  /// Best-effort configuration probe. The ACP handshake remains the runtime
  /// authentication gate, while this command supplies the model picker label.
  ///
  /// A self-updating Hermes install finishes an interrupted source update
  /// (dependency sync plus TUI, web and desktop builds, 50 s or more)
  /// in front of any command except `--version`/`--help`. Killing that at the
  /// probe timeout restarts it on every probe, so the status probe sets
  /// Hermes' documented install-probe policy `HERMES_DISABLE_LAZY_INSTALLS`,
  /// which skips that launch-time completion. `hermes acp` itself does not
  /// set it, so the agent launch still finishes the update.
  Future<CommandResult?> _probeHermesStatus({
    required String executablePath,
    required HostProcessService processes,
    required Map<String, String> environment,
  }) async {
    final executor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: io.Platform.isWindows,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
      lifetime: const ProcessLifetime.endsWithBridge(sharedHelperArguments: HermesBinary.sharedHelperArguments),
    );
    try {
      final result = await executor.run(
        executable: executablePath,
        arguments: const ["status"],
        workingDirectory: null,
        environment: {...environment, "HERMES_DISABLE_LAZY_INSTALLS": "1"},
        timeout: _versionProbeTimeout,
      );
      if (result.exitCode != 0) {
        Log.w("[hermes] status probe '$executablePath status' exited with code ${result.exitCode}");
        return null;
      }
      return result;
    } on TimeoutException catch (error, stackTrace) {
      Log.w(
        "[hermes] status probe '$executablePath status' did not exit within ${_versionProbeTimeout.inSeconds}s",
        error,
        stackTrace,
      );
    } on Object catch (error, stackTrace) {
      Log.w("[hermes] status probe could not launch '$executablePath status'", error, stackTrace);
    }
    return null;
  }

  Future<_HermesRuntimeProbe> _probeHermesRuntime({
    required String executablePath,
    required HostProcessService processes,
    required Map<String, String> environment,
  }) async {
    final runtime = await _runVersionProbe(
      executablePath: executablePath,
      processes: processes,
      environment: environment,
    );
    _probed.record(
      version: switch (runtime) {
        _HermesRuntimeReady(:final version) => version,
        _HermesRuntimeMissing() ||
        _HermesRuntimePreAcpInstall() ||
        _HermesRuntimeOutdated() ||
        _HermesRuntimeUnknown() ||
        _HermesRuntimeUnrecognized() => null,
      },
    );
    return runtime;
  }

  Future<_HermesRuntimeProbe> _runVersionProbe({
    required String executablePath,
    required HostProcessService processes,
    required Map<String, String> environment,
  }) async {
    final executor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: io.Platform.isWindows,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
      lifetime: const ProcessLifetime.endsWithBridge(sharedHelperArguments: HermesBinary.sharedHelperArguments),
    );
    final CommandResult result;
    try {
      result = await executor.run(
        executable: executablePath,
        arguments: const ["acp", "--version"],
        workingDirectory: null,
        environment: environment,
        timeout: _versionProbeTimeout,
      );
    } on TimeoutException {
      // The probe launched but never exited (executor force-killed it):
      // installed but not answering.
      Log.d(
        "[hermes] availability probe '$executablePath acp --version' did not exit within "
        "${_versionProbeTimeout.inSeconds}s",
      );
      return const _HermesRuntimeUnknown();
    } on io.ProcessException catch (error, stackTrace) {
      if (_executableLocator.isProcessMissingError(error: error) &&
          _executableLocator.isPathCommandAbsent(
            executable: executablePath,
            environment: environment,
            workingDirectory: null,
          )) {
        return const _HermesRuntimeMissing();
      }
      Log.w("[hermes] availability probe could not launch '$executablePath acp --version'", error, stackTrace);
      return const _HermesRuntimeUnknown();
    } on Object catch (error, stackTrace) {
      // Any other spawn failure (host seam error, permission) is not proof of
      // a missing runtime; report unknown rather than a misleading hint.
      Log.w("[hermes] availability probe could not launch '$executablePath acp --version'", error, stackTrace);
      return const _HermesRuntimeUnknown();
    }

    if (result.exitCode != 0) {
      Log.d(
        "[hermes] availability probe '$executablePath acp --version' exited with code ${result.exitCode}: "
        "${result.stderr.trim()}",
      );
      // A pre-ACP install rejects the `acp` subcommand with a recognizable
      // parser error. That positively identifies an outdated installation;
      // unrelated nonzero failures remain unknown.
      final stderr = result.stderr.toLowerCase();
      if (_executableLocator.isPathCommandAbsent(
        executable: executablePath,
        environment: environment,
        workingDirectory: null,
      )) {
        return const _HermesRuntimeMissing();
      }
      if (stderr.contains("acp") && stderr.contains("invalid choice")) {
        return const _HermesRuntimePreAcpInstall();
      }
      return const _HermesRuntimeUnknown();
    }

    final parsed = _tryParseVersion(value: result.stdout.trim());
    if (parsed == null) {
      return const _HermesRuntimeUnrecognized();
    }
    if (parsed.compareTo(_minHermesVersion) < 0) {
      Log.w(
        "[hermes] Hermes Agent ${parsed.toString()} is below the supported minimum ${_minHermesVersion.toString()}",
      );
      return _HermesRuntimeOutdated(version: parsed.toString());
    }
    Log.d("[hermes] available: '$executablePath acp --version' -> ${parsed.toString()}");
    return _HermesRuntimeReady(version: parsed);
  }

  SemanticVersion? _tryParseVersion({required String value}) {
    for (final rawToken in value.split(RegExp(r"\s+"))) {
      final token = rawToken.trim();
      final candidate = (token.startsWith("v") || token.startsWith("V")) ? token.substring(1) : token;
      final version = SemanticVersion.tryParse(value: candidate);
      if (version != null) return version;
    }
    return null;
  }

  ({String? model, String? provider}) _statusValues({required CommandResult result}) {
    final combined = "${result.stdout}\n${result.stderr}";
    final output = stripAnsi(value: combined).trim();
    return (
      model: _statusValue(output: output, field: "model"),
      provider: _statusValue(output: output, field: "provider"),
    );
  }

  String? _statusValue({required String output, required String field}) {
    for (final rawLine in output.split("\n")) {
      final line = rawLine.trim();
      final prefix = "$field:";
      if (line.toLowerCase().startsWith(prefix)) return line.substring(prefix.length).trim();
    }
    return null;
  }

  bool _isConfiguredStatusValue({required String? value}) =>
      value != null &&
      value.isNotEmpty &&
      !RegExp(
        r"^(none|not set|unset|\(none\)|\(not set\)|✗|—|-)$",
        caseSensitive: false,
      ).hasMatch(value);

  @override
  Future<BridgePlugin> start(PluginHost host) async {
    if (host.startAborted.isAborted) {
      throw const PluginStartAbortedException();
    }

    final binaryPath = _explicitBin(config: host.config) ?? host.provisionedRuntimePath ?? HermesBinary.defaultBinary;
    final runtime = await _probeHermesRuntime(
      executablePath: binaryPath,
      processes: host.processes,
      environment: host.environment,
    );
    if (host.startAborted.isAborted) {
      throw const PluginStartAbortedException();
    }
    final hermesVersion = switch (runtime) {
      _HermesRuntimeReady(:final version) => version,
      _HermesRuntimeMissing() ||
      _HermesRuntimePreAcpInstall() ||
      _HermesRuntimeOutdated() ||
      _HermesRuntimeUnknown() ||
      _HermesRuntimeUnrecognized() => null,
    };
    final canAttach = hermesVersion != null && hermesVersion.compareTo(_gatewayAttachMinHermesVersion) >= 0;
    if (!canAttach) {
      Log.i(
        "[hermes] Hermes Agent is older than $gatewayAttachMinVersion or unverified, so a deleted session's turn "
        "can't be stopped on its shared gateway",
      );
    }
    final sesoriToolsSupport = HermesSesoriToolsSupport.forVersion(
      version: hermesVersion,
      minVersion: _sesoriToolsMinHermesVersion,
      fixedVersion: _sessionMcpKeepsProfileServersHermesVersion,
    );
    if (sesoriToolsSupport == HermesSesoriToolsSupport.none) {
      Log.i(
        "[hermes] Hermes Agent is older than $sesoriToolsMinVersion or unverified, so its sessions get no Sesori tools",
      );
    }
    final sesoriToolsGate = HermesSesoriToolsGate(
      support: sesoriToolsSupport,
      profile: HermesProfileApi(environment: host.environment),
    );

    final statusResult = await _probeHermesStatus(
      executablePath: binaryPath,
      processes: host.processes,
      environment: host.environment,
    );
    if (host.startAborted.isAborted) {
      throw const PluginStartAbortedException();
    }
    final status = statusResult == null ? null : _statusValues(result: statusResult);
    final hasConfiguredModel =
        status != null &&
        _isConfiguredStatusValue(value: status.model) &&
        _isConfiguredStatusValue(value: status.provider);

    // Route the agent subprocess through the host process seam rather than
    // io.Process.start, so the bridge owns identity capture and signalling.
    final cwd = io.Directory.current.path;
    final processFactory = hostProcessAcpFactory(
      processes: host.processes,
      environment: host.environment,
      sharedHelperArguments: HermesBinary.sharedHelperArguments,
    );
    final commandExecutor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: host.processes,
      runInShell: io.Platform.isWindows,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
      lifetime: const ProcessLifetime.endsWithBridge(sharedHelperArguments: HermesBinary.sharedHelperArguments),
    );
    final configurationTracker = AcpSessionConfigurationTracker()
      ..setProcessDefaults(
        modelId: hasConfiguredModel ? status.model : null,
        providerId: hasConfiguredModel ? status.provider : null,
      );
    // Hermes's native `/model` changes the model the session selection owns.
    final commandTracker = AcpCommandTracker(selectionCommands: const {"model"});
    final childSessionTracker = AcpChildSessionTracker();
    final eventMapper = HermesEventMapper(
      launchDirectory: cwd,
      pluginId: HermesPluginIdentity.id,
      configurationTracker: configurationTracker,
      childSessions: childSessionTracker,
      clock: host.clock,
    );
    final acpApi = HermesAcpApi(
      binaryPath: binaryPath,
      processFactory: processFactory,
      commandExecutor: commandExecutor,
      environment: host.environment,
    );
    final catalogRepository = HermesCatalogRepository(
      api: acpApi,
    );
    final sessionOptionsService = HermesSessionOptionsService(
      repository: catalogRepository,
      configurationTracker: configurationTracker,
      commandTracker: commandTracker,
      launchDirectory: cwd,
      pluginId: HermesPluginIdentity.id,
      agentDisplayName: HermesPluginIdentity.displayName,
      discoveryTimeout: const Duration(seconds: 20),
    );

    final hermes = HermesPlugin(
      launchSpec: HermesBinary.launchSpec(
        binary: binaryPath,
        cwd: cwd,
        environment: const {},
      ),
      // The bridge seeds the launch directory as an always-present project;
      // the bridge itself owns all project/session persistence for this
      // derive-style plugin, so the plugin needs no store of its own.
      launchDirectory: cwd,
      childSessionTracker: childSessionTracker,
      hermesEventMapper: eventMapper,
      commandTracker: commandTracker,
      processFactory: processFactory,
      hermesSessionOptionsService: sessionOptionsService,
      sesoriMcp: sesoriToolsSupport == HermesSesoriToolsSupport.none
          ? null
          : HermesSesoriMcpAccess(access: host.sesoriMcp, gate: sesoriToolsGate),
      sesoriToolsGate: sesoriToolsGate,
      gatewayTurnService: HermesGatewayTurnService(
        gateway: HermesGatewayRepository(
          acpApi: acpApi,
          gatewayApi: HermesGatewayApi(pingInterval: _gatewayPingInterval),
          pluginId: HermesPluginIdentity.id,
        ),
        startedSessions: HermesStartedSessionRepository(
          store: host.store.scope(directoryName: HermesStartedSessionRepository.directoryName),
        ),
        pluginId: HermesPluginIdentity.id,
        canAttach: canAttach,
      ),
    );
    // Eagerly spawns the agent and runs the ACP handshake (bounded), so the
    // first mobile request is fast and the status reflects reality; a
    // timeout/failure leaves the plugin degraded rather than failing the bridge,
    // and an abort that lands while connecting is rolled back.
    return await AcpBridgePlugin.start(plugin: hermes, host: host, connectBudget: _connectBudget);
  }
}

/// Holds [HermesPluginDescriptor]'s last probed version, or null when no
/// probe has found a usable one: descriptors are immutable declarations, so
/// the one thing it learns lives here. Give each descriptor its own.
final class HermesProbedVersion() {
  SemanticVersion? get version => _version;
  SemanticVersion? _version;

  void record({required SemanticVersion? version}) => _version = version;
}

/// Outcome of the Hermes availability probe. Only [_HermesRuntimeReady]
/// carries the selected runtime version, so a version can never accompany a
/// rejected or unresolved runtime.
sealed class const _HermesRuntimeProbe();

final class const _HermesRuntimeReady({required final SemanticVersion version}) extends _HermesRuntimeProbe;

final class const _HermesRuntimeMissing() extends _HermesRuntimeProbe;

final class const _HermesRuntimePreAcpInstall() extends _HermesRuntimeProbe;

final class const _HermesRuntimeOutdated({required final String version}) extends _HermesRuntimeProbe;

final class const _HermesRuntimeUnknown() extends _HermesRuntimeProbe;

final class const _HermesRuntimeUnrecognized() extends _HermesRuntimeProbe;
