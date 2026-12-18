import "dart:async";
import "dart:io" as io;
import "dart:math";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../api/claude_account_token_storage.dart";
import "../api/claude_auth_status_api.dart";
import "../api/claude_command_files_api.dart";
import "../api/claude_global_config_api.dart";
import "../api/claude_process_factory.dart";
import "../api/claude_project_settings_api.dart";
import "../api/claude_sesori_mcp_config_api.dart";
import "../api/claude_settings_api.dart";
import "../api/claude_transcript_api.dart";
import "../api/models/claude_auth_status_dto.dart";
import "../claude_approval_registry.dart";
import "../claude_event_dispatcher.dart";
import "../claude_history_mapper.dart";
import "../claude_plugin_impl.dart";
import "../foundation/claude_login_environment.dart";
import "../models/claude_login_command.dart";
import "../repositories/claude_account_token_repository.dart";
import "../repositories/claude_authentication_repository.dart";
import "../repositories/claude_backend_catalog_repository.dart";
import "../repositories/claude_base_url_repository.dart";
import "../repositories/claude_global_config_repository.dart";
import "../repositories/claude_mcp_authentication_repository.dart";
import "../repositories/claude_mcp_login_repository.dart";
import "../repositories/claude_session_process_repository.dart";
import "../repositories/claude_transcript_catalog_repository.dart";
import "../repositories/claude_transcript_summary_repository.dart";
import "../repositories/mappers/claude_content_mapper.dart";
import "../repositories/mappers/claude_quota_interruption_mapper.dart";
import "../repositories/trackers/claude_tool_tracker.dart";
import "../services/claude_authentication_service.dart";
import "../services/claude_catalog_service.dart";
import "../services/claude_mcp_authentication_service.dart";
import "../services/claude_session_service.dart";
import "../services/claude_weekly_allowance_service.dart";
import "claude_bridge_plugin.dart";

const int _setupProbeOutputLimit = 64 * 1024;

typedef ClaudeBridgePluginFactory = ClaudeBridgePlugin Function({
  required ClaudePlugin plugin,
  required ClaudeSessionService sessions,
  required HostClaudeProcessFactory processFactory,
  required ServerClock clock,
  required Duration statusDebounce,
});

ClaudeBridgePlugin _defaultBuildBridgePlugin({
  required ClaudePlugin plugin,
  required ClaudeSessionService sessions,
  required HostClaudeProcessFactory processFactory,
  required ServerClock clock,
  required Duration statusDebounce,
}) => ClaudeBridgePlugin(
  plugin: plugin,
  sessions: sessions,
  processFactory: processFactory,
  clock: clock,
  statusDebounce: statusDebounce,
);

/// Descriptor and composition root for the local Claude Code CLI plugin.
final class const ClaudePluginDescriptor({
  final Duration _probeTimeout = const Duration(seconds: 10),
  final Duration _statusDebounce = const Duration(seconds: 5),
  final ClaudeBridgePluginFactory? _buildBridgePlugin,
}) extends BridgePluginDescriptor
    implements InteractivePluginAuthenticationDescriptor, PluginAccountsDescriptor, PluginSignInAgainDescriptor {
  static const String binOption = "bin";
  static const String defaultBinary = "claude";

  /// Oldest Claude Code release with the CLI behavior this plugin requires.
  static const String minVersion = "2.1.221";

  /// Latest stable Claude Code release targeted by this plugin.
  static const String targetVersion = "2.1.351";

  static const IoHostExecutableLocator _executableLocator = IoHostExecutableLocator(platformIsWindows: null);
  static final Random _secureRandom = Random.secure();

  static const List<PluginOption> cliOptions = [
    PluginValueOption(
      name: binOption,
      help: "Path to the Claude Code CLI binary",
      defaultsTo: defaultBinary,
      allowedValues: null,
      valueHelp: "path",
      validate: null,
    ),
  ];

  @override
  String get id => ClaudePlugin.pluginId;

  @override
  String get displayName => "Claude Code";

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.bridgeDerived;

  @override
  // Each project lists its own `.claude` commands and skills.
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.project;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.steer;

  /// Claude runs `/compact` on request.
  @override
  bool get supportsCompactionOnRequest => true;

  @override
  bool get supportsPromptAttachments => true;

  @override
  bool get namesCommandInvocations => true;

  @override
  bool get supportsSideQuestions => true;

  @override
  bool get supportsTranscriptSummaries => true;

  @override
  bool get reportsWeeklyAllowance => true;

  @override
  Set<PluginSessionBranching> get sessionBranching => const {
    PluginSessionBranching.rewind,
    PluginSessionBranching.fork,
  };

  @override
  Set<PluginMcpCapability> get mcpCapabilities => const {
    PluginMcpCapability.management,
    PluginMcpCapability.authentication,
  };

  /// Every session process gets Sesori's server through `--mcp-config`
  /// (see `ClaudeLaunchSpec`).
  @override
  bool get injectsSesoriTools => true;

  /// MCP is read from a live resident session; harness-wide and project
  /// inventory answer unsupported scope.
  @override
  Set<PluginMcpScopeKind> get mcpScopes => const {PluginMcpScopeKind.session};

  @override
  PluginQuotaReportingSupport get quotaReportingSupport => PluginQuotaReportingSupport.conditional;

  /// Claude owns idle reclamation per session: the service reaps individual
  /// CLI child processes on the user-configured idle timeout
  /// ([PluginHost.pluginIdleTimeout]) and resumes them transparently with
  /// `--resume`. Whole-plugin suspension would add nothing (an all-reaped
  /// plugin holds no processes, timers, or ports) and would silently kill any
  /// pending in-process `ScheduleWakeup` timer, so the bridge-level idle
  /// suspension must never arm.
  @override
  PluginResidencyPolicy residencyPolicy({required PluginConfig config}) => PluginResidencyPolicy.resident;

  @override
  List<PluginOption> get options => cliOptions;

  @override
  Set<PluginControlCapability> managementCapabilities({required PluginConfig config}) => {
    ...super.managementCapabilities(config: config),
    // Login is a CLI action, so an explicit binary supports it too.
    PluginControlCapability.authentication,
    PluginControlCapability.signInAgain,
    // `claude setup-token` needs a terminal, which the host opens only here.
    if (io.Platform.isMacOS || io.Platform.isLinux) PluginControlCapability.accounts,
  };

  /// Each session's CLI process reads the computer's login when it is spawned.
  @override
  bool get restartsAfterSignInAgain => false;

  // `claude setup-token` reports no email to name the account by.
  @override
  PluginAccountDefaultName get accountDefaultName => PluginAccountDefaultName.numbered;

  @override
  Future<void> forgetAccount({
    required String accountId,
    required HostJsonStore store,
    required String stateDirectory,
  }) => ClaudeAccountTokenStorage(store: store).delete(accountId: accountId);

  /// Only the computer's claude.ai login keeps an email: an added account's
  /// `claude setup-token` token reports none.
  @override
  Future<String?> accountEmail({
    required String? accountId,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async => switch (accountId) {
    null => await const ClaudeGlobalConfigRepository(
      api: ClaudeGlobalConfigApi(),
    ).computerLoginEmail(environment: environment),
    _ => null,
  };

  /// Read from the session's transcript by the catalog's own activity rule, so
  /// neither the plugin nor a CLI process has to start.
  @override
  Future<PluginSessionActivityResult> readSessionActivity({
    required PluginConfig config,
    required Map<String, String> environment,
    required String sessionId,
    required String directory,
  }) => ClaudeTranscriptCatalogRepository(
    transcriptApi: ClaudeTranscriptApi(environment: environment),
  ).readRootSessionActivity(sessionId: sessionId);

  @override
  Future<PluginSessionHistoryStore?> sessionHistoryStore({
    required PluginConfig config,
    required Map<String, String> environment,
  }) async {
    final projects = ClaudeTranscriptApi(environment: environment).projectsDirectory;
    if (projects == null || !io.Directory(projects).existsSync()) return null;
    return PluginSessionHistoryStore(
      path: projects,
      layout: "one JSONL transcript per session, in a folder per project named after its path",
    );
  }

  @override
  Future<PluginSetupStatus> inspectSetup({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async {
    final executable = _binary(config);
    final executor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: io.Platform.isWindows,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
    );
    final CommandResult versionResult;
    try {
      versionResult = await executor.run(
        executable: executable,
        arguments: const ["--version"],
        workingDirectory: null,
        environment: environment,
        timeout: _probeTimeout,
      );
    } on io.ProcessException catch (error, stackTrace) {
      if (_executableLocator.isProcessMissingError(error: error) &&
          _executableLocator.isPathCommandAbsent(
            executable: executable,
            environment: environment,
            workingDirectory: null,
          )) {
        return const PluginSetupRuntimeMissing(
          actionHint: "Install Claude Code or fix the configured binary path, then retry setup detection.",
        );
      }
      Log.w("[claude] version probe could not launch '$executable --version'", error, stackTrace);
      return const PluginSetupUnknown(
        actionHint: "Claude Code could not be launched. Verify the local installation and retry.",
      );
    } on Object catch (error, stackTrace) {
      Log.w("[claude] version probe failed for '$executable --version'", error, stackTrace);
      return const PluginSetupUnknown(
        actionHint: "Claude Code did not answer its version check. Verify the local installation and retry.",
      );
    }
    if (versionResult.exitCode != 0) {
      if (_executableLocator.isPathCommandAbsent(
        executable: executable,
        environment: environment,
        workingDirectory: null,
      )) {
        return const PluginSetupRuntimeMissing(
          actionHint: "Install Claude Code or fix the configured binary path, then retry setup detection.",
        );
      }
      Log.w("[claude] version probe '$executable --version' exited ${versionResult.exitCode}");
      return const PluginSetupUnknown(
        actionHint: "Claude Code did not answer its version check. Verify the local installation and retry.",
      );
    }
    final version = _parseVersion(versionResult.stdout);
    if (version == null) {
      return const PluginSetupUnknown(
        actionHint: "Claude Code returned an unrecognized version. Update it and retry setup detection.",
      );
    }
    final minimum = SemanticVersion.parse(value: minVersion);
    if (version.compareTo(minimum) < 0) {
      if (executable == defaultBinary) {
        return PluginSetupRuntimeOutdated(
          actionHint: "Update the global Claude Code installation to $minVersion or newer.",
          runtimeVersion: version.toString(),
        );
      }
      return const PluginSetupUnavailable(
        actionHint: "Update the configured Claude Code binary, then restart the bridge.",
      );
    }
    final runtimeVersion = version.toString();

    final CommandResult authResult;
    try {
      authResult = await executor.run(
        executable: executable,
        arguments: const ["auth", "status"],
        workingDirectory: null,
        environment: environment,
        timeout: _probeTimeout,
      );
    } on Object {
      return PluginSetupUnknown.versioned(
        actionHint: "Claude Code authentication could not be determined. Run `claude auth status` locally and retry.",
        runtimeVersion: runtimeVersion,
      );
    }
    try {
      final status = ClaudeAuthStatusDto.fromJson(jsonDecodeMap(authResult.stdout));
      return switch (status.loggedIn) {
        true => PluginSetupReady.versioned(runtimeVersion: runtimeVersion),
        // Trusted even behind a custom base URL: without credentials the CLI
        // refuses to send any request, gateway or not. Gateway credentials
        // (`ANTHROPIC_AUTH_TOKEN`, `ANTHROPIC_API_KEY`, `apiKeyHelper`) already
        // report logged in.
        false => PluginSetupAuthenticationRequired.versioned(
          actionHint: "Log in from Sesori, or run `claude auth login` on this machine.",
          runtimeVersion: runtimeVersion,
        ),
        null => PluginSetupUnknown.versioned(
          actionHint: "Claude Code authentication could not be determined. Run `claude auth status` locally and retry.",
          runtimeVersion: runtimeVersion,
        ),
      };
    } on Object {
      return PluginSetupUnknown.versioned(
        actionHint: "Claude Code authentication could not be determined. Run `claude auth status` locally and retry.",
        runtimeVersion: runtimeVersion,
      );
    }
  }

  @override
  PluginAuthenticationOperation authenticate({
    required PluginAuthenticationTarget target,
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required HostJsonStore store,
    required StartAbortSignal aborted,
  }) {
    final binaryPath = _binary(config);
    final accountTokens = switch (target) {
      PluginAuthenticationComputerTarget() => null,
      PluginAuthenticationAccountTarget(:final accountId) => ClaudeAccountTokenRepository(
        accountId: accountId,
        statusApi: ClaudeAuthStatusApi(
          executor: HostProcessCommandExecutor(
            includeParentEnvironment: true,
            processes: processes,
            runInShell: false,
            maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
          ),
          binaryPath: binaryPath,
          environment: environment,
          timeout: _probeTimeout,
        ),
        storage: ClaudeAccountTokenStorage(store: store),
      ),
    };
    return ClaudeAuthenticationService(
      repository: ClaudeAuthenticationRepository(
        // The token is what an account saves, so the command follows from it.
        command: accountTokens == null ? ClaudeLoginCommand.authLogin : ClaudeLoginCommand.setupToken,
        // A dedicated factory keeps the login spawn out of the session health stream.
        processFactory: HostClaudeProcessFactory(processes: processes, environment: environment),
        binaryPath: binaryPath,
        workingDirectory: stateDirectory,
        environment: ClaudeLoginEnvironment.overrides,
      ),
      accountTokens: accountTokens,
      aborted: aborted,
    ).authenticate();
  }

  @override
  Future<ClaudeBridgePlugin> start(PluginHost host) async {
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();

    final binaryPath = _binary(host.config);
    final processFactory = HostClaudeProcessFactory(
      processes: host.processes,
      environment: host.environment,
    );
    final processes = ClaudeSessionProcessRepository(
      supportsMcpAuthentication: processFactory.supportsTerminal,
      processFactory: (spec) => processFactory.spawn(spec.processLaunch),
      binaryPath: binaryPath,
      transcriptsDirectory: sesoriTranscriptsDirectory(),
      uploadsDirectory: sesoriUploadsDirectory(),
      sesoriMcp: host.sesoriMcp,
      sesoriMcpConfig: ClaudeSesoriMcpConfigApi(directory: host.stateDirectory),
      accountTokens: ClaudeAccountTokenStorage(store: host.store),
      projectSettings: const ClaudeProjectSettingsApi(),
      // The host factory already inherits this environment. Launch specs carry
      // only explicit overrides so they never shadow HOME and break keychain auth.
      environment: const {},
    );
    final eventBuffer = BufferedUntilFirstListener<BridgeSseEvent>();
    final approvals = ClaudeApprovalRegistry(
      emit: eventBuffer.add,
      respond: processes.answerControlRequest,
    );
    final transcripts = ClaudeTranscriptCatalogRepository(
      transcriptApi: ClaudeTranscriptApi(environment: host.environment),
    );
    final sessions = ClaudeSessionService(
      processes: processes,
      transcripts: transcripts,
      approvals: approvals,
      quotaMapper: ClaudeQuotaInterruptionMapper(contentMapper: const ClaudeContentMapper()),
      clock: host.clock,
      resolveIdleTimeout: () => host.pluginIdleTimeout,
      idleTimeoutChanges: host.pluginIdleTimeoutChanges,
    );
    const content = ClaudeContentMapper();
    final catalogService = ClaudeCatalogService(
      catalog: ClaudeBackendCatalogRepository(commandFiles: ClaudeCommandFilesApi(environment: host.environment)),
      processes: processes,
      generateProbeSessionId: _generateUuidV4,
      discoveryDirectory: host.stateDirectory,
    );
    final plugin = ClaudePlugin(
      processes: processes,
      weeklyAllowance: ClaudeWeeklyAllowanceService(
        processes: processes,
        generateProbeSessionId: _generateUuidV4,
        probeDirectory: host.stateDirectory,
        clock: host.clock,
      ),
      mcpAuthentication: ClaudeMcpAuthenticationService(
        resolveContext: processes.resolveMcpAuthenticationContext,
        createLogin: ({required context}) {
          if (!processFactory.supportsTerminal) {
            throw const PluginMcpAuthenticationUnavailableException(
              reason: PluginMcpAuthenticationUnavailableReason.notImplemented,
            );
          }
          return ClaudeMcpLoginRepository(
            processFactory: processFactory,
            binaryPath: binaryPath,
            serverName: context.serverName,
            workingDirectory: context.workingDirectory,
            environment: const {},
            killGrace: const Duration(seconds: 5),
          );
        },
        urlBudget: const Duration(seconds: 90),
        overallBudget: const Duration(minutes: 10),
        repository: ClaudeMcpAuthenticationRepository(
          processFactory: processFactory,
          binaryPath: binaryPath,
          commandBudget: const Duration(seconds: 30),
        ),
      ),
      // Read at failure time, so a gateway configured after start still counts.
      usesCustomBaseUrl: ClaudeBaseUrlRepository(
        settings: ClaudeSettingsApi(environment: host.environment),
        environment: host.environment,
      ).usesCustomBaseUrl,
      transcripts: transcripts,
      sessions: sessions,
      catalogService: catalogService,
      approvals: approvals,
      eventDispatcher: ClaudeEventDispatcher(
        content: content,
        tools: ClaudeToolTracker(),
        catalogModelId: ({required apiModel}) => catalogService.latest?.catalogModelId(apiModel: apiModel),
      ),
      history: const ClaudeHistoryMapper(content: content),
      eventBuffer: eventBuffer,
      clock: host.clock,
      generateSessionId: _generateUuidV4,
      summaries: ClaudeTranscriptSummaryRepository(
        spawn: processFactory.spawnCommand,
        launchEnvironment: processes.launchEnvironment,
        binaryPath: binaryPath,
      ),
      launchDirectory: io.Directory.current.path,
    );
    final bridgePlugin = (_buildBridgePlugin ?? _defaultBuildBridgePlugin)(
      plugin: plugin,
      sessions: sessions,
      processFactory: processFactory,
      clock: host.clock,
      statusDebounce: _statusDebounce,
    );

    if (host.startAborted.isAborted) {
      try {
        await bridgePlugin.shutdown(budget: null);
      } on Object catch (error, stackTrace) {
        Log.e("[claude] rollback after aborted start failed", error, stackTrace);
      }
      throw const PluginStartAbortedException();
    }
    return bridgePlugin;
  }

  String _binary(PluginConfig config) {
    final configured = config.value(binOption)?.trim();
    return configured == null || configured.isEmpty ? defaultBinary : configured;
  }

  static SemanticVersion? _parseVersion(String output) {
    final match = RegExp(r"(?:^|\s)(\d+\.\d+\.\d+)(?:\s|$)").firstMatch(output);
    final value = match?.group(1);
    return value == null ? null : SemanticVersion.tryParse(value: value);
  }

  static String _generateUuidV4() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, "0")).join();
    return "${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-"
        "${hex.substring(16, 20)}-${hex.substring(20)}";
  }
}
