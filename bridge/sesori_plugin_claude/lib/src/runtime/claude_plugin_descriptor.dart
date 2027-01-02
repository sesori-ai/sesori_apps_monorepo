import "dart:async";
import "dart:io" as io;
import "dart:math";

import "package:path/path.dart" as p;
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
import "../api/claude_sign_in_browser_api.dart";
import "../api/claude_sign_in_return_api.dart";
import "../api/claude_transcript_api.dart";
import "../api/claude_windows_policy_api.dart";
import "../api/models/claude_auth_status_dto.dart";
import "../claude_approval_registry.dart";
import "../claude_event_dispatcher.dart";
import "../claude_history_mapper.dart";
import "../claude_plugin_impl.dart";
import "../foundation/claude_login_environment.dart";
import "../foundation/claude_native_launcher.dart";
import "../foundation/claude_prompt_message_id.dart";
import "../models/claude_login_command.dart";
import "../repositories/claude_account_token_repository.dart";
import "../repositories/claude_authentication_repository.dart";
import "../repositories/claude_auto_update_repository.dart";
import "../repositories/claude_backend_catalog_repository.dart";
import "../repositories/claude_base_url_repository.dart";
import "../repositories/claude_global_config_repository.dart";
import "../repositories/claude_mcp_authentication_repository.dart";
import "../repositories/claude_mcp_login_repository.dart";
import "../repositories/claude_session_process_repository.dart";
import "../repositories/claude_transcript_catalog_repository.dart";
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

/// The installer downloads about 200 MB.
const Duration _installTimeout = Duration(minutes: 20);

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
  final Duration _probeTimeout = const Duration(seconds: 20),
  final Duration _updateTimeout = _installTimeout,
  final Duration _statusDebounce = const Duration(seconds: 5),
  final ClaudeBridgePluginFactory? _buildBridgePlugin,
}) extends BridgePluginDescriptor
    implements InteractivePluginAuthenticationDescriptor, PluginAccountsDescriptor, PluginSignInAgainDescriptor {
  static const String binOption = "bin";
  static const String defaultBinary = "claude";

  /// Oldest Claude Code release with the CLI behavior this plugin requires.
  static const String minVersion = "2.1.221";

  /// Latest stable Claude Code release targeted by this plugin.
  static const String targetVersion = "2.1.358";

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
  String? historyMessageId({required String promptId}) => claudePromptMessageId(promptId: promptId);

  static final Set<String> _loggedModelIds = {};

  /// Claude Code names a model's limit after its family, such as "Opus". A model
  /// of no known family counts too, so that a stopped agent is never kept quiet.
  @override
  bool modelLimitCovers({required String limitedModel, required String modelId}) {
    final family = ClaudeBackendCatalogRepository.familyOf(modelId: modelId);
    if (family != null) return family == limitedModel.toLowerCase();
    if (_loggedModelIds.add(modelId)) {
      Log.w("[claude] model $modelId is of no known family and counts as covered by the $limitedModel limit");
    }
    return true;
  }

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

  @override
  bool get connectsSesoriToolsAtStart => true;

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
    // An explicit binary is the user's own choice, so nothing replaces it.
    if (_binaryOverride(config) == null) PluginControlCapability.install,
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

  /// An account is added only with a `claude setup-token` sign-in, which
  /// outlives its removal.
  @override
  PluginAccountRemovalNotice get accountRemovalNotice => PluginAccountRemovalNotice.claudeAiSignInStaysActive;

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
    if (projects == null || !await folderHoldsFile(path: projects)) return null;
    return PluginSessionHistoryStore(
      path: projects,
      layout: "one JSONL transcript per session, in a folder per project named after its path",
    );
  }

  /// Runs Anthropic's official installer, unmodified, as its docs say to.
  @override
  Stream<RuntimeProvisionProgress> installRuntime({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required StartAbortSignal startAborted,
    required RuntimeInUseSignal runtimeInUse,
  }) async* {
    const failed = ProvisionFailed(message: "Anthropic's installer did not finish.");
    yield const ProvisionDownloading(receivedBytes: 0, totalBytes: null);
    final executor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: false,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
      // The shell runs curl and the installer as children; a stop must end
      // them too, or a second install would write the same download.
      lifetime: const ProcessLifetime.endsWithBridge(sharedHelperArguments: {}),
    );
    final CommandResult result;
    try {
      result = await executor.runAbortable(
        executable: io.Platform.isWindows ? "powershell" : "bash",
        arguments: io.Platform.isWindows
            // A bridge started from PowerShell 7 hands down that version's
            // module path, which hides Windows PowerShell's own commands from
            // the installer.
            ? const [
                "-NoProfile",
                "-ExecutionPolicy",
                "Bypass",
                "-Command",
                r"$env:PSModulePath = $PSHOME + '\Modules'; irm https://claude.ai/install.ps1 | iex",
              ]
            // Without pipefail, a failed download counts as success.
            : const ["-c", "set -o pipefail; curl -fsSL https://claude.ai/install.sh | bash"],
        workingDirectory: null,
        environment: environment,
        timeout: _installTimeout,
        abortSignal: startAborted,
      );
    } on PluginStartAbortedException {
      rethrow;
    } on Object catch (error, stackTrace) {
      Log.w("[claude] Anthropic's installer could not run", error, stackTrace);
      yield failed;
      return;
    }
    if (result.exitCode != 0) {
      Log.w("[claude] Anthropic's installer exited ${result.exitCode}: ${result.stderr.trim()}");
      yield failed;
      return;
    }
    yield ProvisionReady(
      binaryPath: _binary(config: config, environment: environment),
    );
  }

  /// Whether Anthropic's updater should run: only for the copy its installer
  /// manages, older than [targetVersion], with automatic updates on.
  @override
  Future<bool> needsManagedRuntimeUpgrade({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async {
    final launcher = _nativeLauncher(config: config, environment: environment);
    if (launcher == null) return false;
    final executor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: false,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
    );
    final result = await executor.run(
      executable: launcher,
      arguments: const ["--version"],
      workingDirectory: null,
      environment: environment,
      timeout: _probeTimeout,
    );
    if (result.exitCode != 0) {
      Log.w("[claude] not updated: `claude --version` exited ${result.exitCode}: ${result.stderr.trim()}");
      return false;
    }
    final version = _parseVersion(result.stdout);
    if (version == null || version.compareTo(SemanticVersion.parse(value: targetVersion)) >= 0) return false;
    // There, a failed update before 2.1.217 could leave no claude.exe behind.
    if (io.Platform.isWindows && version.compareTo(SemanticVersion.parse(value: minVersion)) < 0) return false;
    final isOn = await ClaudeAutoUpdateRepository(
      settings: ClaudeSettingsApi(environment: environment),
      environment: environment,
      windowsPolicy: io.Platform.isWindows ? ClaudeWindowsPolicyApi(commandExecutor: executor) : null,
    ).isOn();
    if (!isOn) Log.i("[claude] $version stays: automatic updates are off in Claude Code");
    return isOn;
  }

  /// Runs `claude update`, unmodified. It installs next to the version in use
  /// and then switches the launcher, so running processes keep theirs.
  @override
  Stream<RuntimeProvisionProgress> upgradeRuntime({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required StartAbortSignal startAborted,
    required RuntimeInUseSignal runtimeInUse,
  }) async* {
    const retry = "It tries again the next time Sesori starts.";
    const failed = ProvisionVendorUpdateFailed(
      message: "Sesori couldn't update Claude Code: Anthropic's updater reported an error. $retry",
    );
    yield const ProvisionDownloading(receivedBytes: 0, totalBytes: null);
    if (startAborted.isAborted) throw const PluginStartAbortedException();
    final launcher = _nativeLauncher(config: config, environment: environment);
    if (launcher == null) {
      Log.w("[claude] the launcher of Anthropic's installer is gone; not updating");
      yield failed;
      return;
    }
    await io.Directory(stateDirectory).create(recursive: true);
    // The updater outlives a bridge stop, so none starts after one.
    if (startAborted.isAborted) throw const PluginStartAbortedException();
    final log = io.File(p.join(stateDirectory, "claude-update.log"));
    final executor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: false,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
      // Stopping the updater as it finishes could remove the `claude` command,
      // so neither a bridge stop nor the timeout ends it. The next start may
      // find it running: a second updater then ends without doing anything.
      lifetime: const ProcessLifetime.mayOutliveBridge(),
    );
    try {
      final result = await Future.any([
        executor.run(
          executable: io.Platform.isWindows ? launcher : "bash",
          arguments: io.Platform.isWindows
              ? const ["update"]
              // Its own process group and a log file instead of a pipe, so it
              // also finishes after Ctrl+C in the bridge's terminal.
              : ["-c", r'set -m; "$0" update >"$1" 2>&1 </dev/null & wait $!', launcher, log.path],
          workingDirectory: stateDirectory,
          environment: environment,
          timeout: _updateTimeout,
        ),
        startAborted.whenAborted.then<CommandResult>((_) => throw const PluginStartAbortedException()),
      ]);
      if (result.exitCode == 0) {
        yield ProvisionReady(binaryPath: launcher);
        return;
      }
      final output = io.Platform.isWindows ? "${result.stdout}${result.stderr}" : await log.readAsString();
      Log.w("[claude] `claude update` exited ${result.exitCode}: ${output.trim()}");
      yield failed;
    } on PluginStartAbortedException {
      rethrow;
    } on TimeoutException catch (error, stackTrace) {
      Log.w("[claude] `claude update` did not finish in time", error, stackTrace);
      yield const ProvisionVendorUpdateFailed(
        message: "Sesori couldn't update Claude Code: Anthropic's updater took too long. $retry",
      );
    } on Object catch (error, stackTrace) {
      Log.w("[claude] `claude update` could not run", error, stackTrace);
      yield failed;
    }
  }

  String? _nativeLauncher({required PluginConfig config, required Map<String, String> environment}) =>
      _binaryOverride(config) != null
      ? null
      : claudeNativeLauncher(
          executable: _executableLocator.resolve(
            executable: _binary(config: config, environment: environment),
            environment: environment,
            workingDirectory: null,
          ),
          environment: environment,
        );

  @override
  bool get setupChecksLogin => true;

  @override
  Future<PluginSetupStatus> inspectSetup({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async {
    final executable = _binary(config: config, environment: environment);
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
        return _runtimeMissing(config);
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
        return _runtimeMissing(config);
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
      if (_binaryOverride(config) == null) {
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
    final newerRuntimeVersion = version.compareTo(SemanticVersion.parse(value: targetVersion)) < 0
        ? targetVersion
        : null;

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
        true => PluginSetupReady.versioned(runtimeVersion: runtimeVersion, newerRuntimeVersion: newerRuntimeVersion),
        // Trusted even behind a custom base URL: without credentials the CLI
        // refuses to send any request, gateway or not. Gateway credentials
        // (`ANTHROPIC_AUTH_TOKEN`, `ANTHROPIC_API_KEY`, `apiKeyHelper`) already
        // report logged in.
        false => PluginSetupAuthenticationRequired.versioned(
          actionHint: "Log in from Sesori, or run `claude auth login` on this machine.",
          runtimeVersion: runtimeVersion,
          newerRuntimeVersion: newerRuntimeVersion,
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
    required bool acceptsBrowserReturn,
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required HostJsonStore store,
    required StartAbortSignal aborted,
  }) {
    final binaryPath = _binary(config: config, environment: environment);
    final executor = HostProcessCommandExecutor(
      includeParentEnvironment: true,
      processes: processes,
      runInShell: false,
      maxCapturedOutputCharactersPerStream: _setupProbeOutputLimit,
    );
    final accountTokens = switch (target) {
      PluginAuthenticationComputerTarget() => null,
      PluginAuthenticationAccountTarget(:final accountId) => ClaudeAccountTokenRepository(
        accountId: accountId,
        statusApi: ClaudeAuthStatusApi(
          executor: executor,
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
        browserApi: acceptsBrowserReturn && (io.Platform.isMacOS || io.Platform.isLinux)
            ? ClaudeSignInBrowserApi(executor: executor, directory: stateDirectory)
            : null,
        returnApi: ClaudeSignInReturnApi(),
      ),
      accountTokens: accountTokens,
      aborted: aborted,
    ).authenticate();
  }

  @override
  Future<ClaudeBridgePlugin> start(PluginHost host) async {
    if (host.startAborted.isAborted) throw const PluginStartAbortedException();

    final binaryPath = _binary(config: host.config, environment: host.environment);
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

  PluginSetupRuntimeMissing _runtimeMissing(PluginConfig config) => PluginSetupRuntimeMissing(
    actionHint: _binaryOverride(config) == null
        ? null
        : "Claude Code isn't at its configured path. Fix the path, then restart the bridge.",
  );

  String? _binaryOverride(PluginConfig config) {
    final configured = config.value(binOption)?.trim();
    return configured == null || configured.isEmpty || configured == defaultBinary ? null : configured;
  }

  /// The configured binary, else `claude` from PATH, else the copy where
  /// Anthropic's installer puts it, because it leaves PATH to the user.
  String _binary({required PluginConfig config, required Map<String, String> environment}) {
    final override = _binaryOverride(config);
    if (override != null) return override;
    final home = resolveUserHomeDirectory(environment: environment);
    if (home == null ||
        !_executableLocator.isPathCommandAbsent(
          executable: defaultBinary,
          environment: environment,
          workingDirectory: null,
        )) {
      return defaultBinary;
    }
    final installed = p.join(home, ".local", "bin", io.Platform.isWindows ? "claude.exe" : defaultBinary);
    return io.File(installed).existsSync() ? installed : defaultBinary;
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
