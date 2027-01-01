import "dart:async";
import "dart:io" as io;
import "dart:math";

import "package:clock/clock.dart";
import "package:http/http.dart" as http;
import "package:meta/meta.dart";
import "package:path/path.dart" as path;
import "package:rxdart/rxdart.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show
        DownloadProgress,
        HostIdentityProvider,
        PlatformOs,
        PlatformTarget,
        SemanticVersion,
        bridgeVersion,
        resolveUserHomeDirectory,
        sesoriAttachmentsDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show
        BridgePluginDescriptor,
        Console,
        HostJsonStore,
        Log,
        PluginAccountsDescriptor,
        PluginConfig,
        PluginSetupNotInspected,
        PluginStartAbortedException,
        ProcessIdentity,
        ProcessUser,
        ServerClock,
        StartAbortController;
import "package:sesori_shared/sesori_shared.dart"
    show
        AuthClientType,
        AuthDeviceInfoBuilder,
        BridgeKind,
        BridgeSupervisedExitCode,
        DeviceInfo,
        FullDiskAccessSteps,
        RelayCryptoService,
        bridgeDataFromNewerVersionMessage;
import "package:timezone/data/latest_all.dart" as tz_data;
import "package:win32/win32.dart" show SetThreadExecutionState;

import "../api/app_onboarding_state_storage.dart";
import "../api/archived_session_storage.dart";
import "../api/attachment_spill_storage.dart";
import "../api/bridge_settings_api.dart";
import "../api/control_secret_api.dart";
import "../api/database/daos/sesori_agent_dao.dart";
import "../api/database/daos/sesori_profile_dao.dart";
import "../api/database/database.dart";
import "../api/database/history/chat_history_database.dart";
import "../api/database/newer_version_data.dart";
import "../api/filesystem_api.dart";
import "../api/macos_system_power_observer_api.dart";
import "../api/sesori_server_api.dart";
import "../api/sesori_skill_bundle_storage.dart";
import "../api/wake_lock_client.dart";
import "../auth/access_token_provider.dart";
import "../auth/auth_api.dart";
import "../auth/auth_repository.dart";
import "../auth/bridge_id_storage.dart";
import "../auth/bridge_identity_key_storage.dart";
import "../auth/bridge_registration_repository.dart";
import "../auth/bridge_registration_service.dart";
import "../auth/device_key_directory_repository.dart";
import "../auth/login_email_api.dart";
import "../auth/login_email_repository.dart";
import "../auth/login_oauth_service.dart";
import "../auth/machine_id_api.dart";
import "../auth/token.dart";
import "../auth/token_refresh_exception.dart";
import "../auth/token_refresher.dart";
import "../auth/token_service.dart";
import "../control/bridge_control_message_dispatcher.dart";
import "../control/control_channel_loss_listener.dart";
import "../control/control_status_notifier.dart";
import "../foundation/abortable_request.dart";
import "../foundation/app_connection_wait_indicator.dart";
import "../foundation/app_onboarding_formatter.dart";
import "../foundation/control_channel_client.dart";
import "../foundation/data_directory_hardening.dart";
import "../foundation/device_type_detector.dart";
import "../foundation/gated_folders.dart";
import "../foundation/log_failure_reporter.dart";
import "../foundation/process_runner.dart";
import "../foundation/process_runner_command_executor.dart";
import "../foundation/relay_client.dart";
import "../foundation/sesori_mcp_server.dart";
import "../listeners/catalog_import_console_listener.dart";
import "../listeners/offline_terminal_listener.dart";
import "../models/bridge_config.dart";
import "../orchestrator.dart";
import "../persistence/bridge_diagnostics.dart";
import "../repositories/app_client_status_repository.dart";
import "../repositories/app_onboarding_state_repository.dart";
import "../repositories/bridge_settings.dart";
import "../repositories/bridge_settings_repository.dart";
import "../repositories/home_folder_access_repository.dart";
import "../repositories/plugin_lifecycle_repository.dart";
import "../repositories/restricted_value_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_mcp_grant_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "../repositories/sesori_skill_bundle_repository.dart";
import "../repositories/system_power_event_repository.dart";
import "../repositories/wake_lock_repository.dart";
import "../server/api/process_id_lookup_api.dart";
import "../server/api/runtime_file_api.dart";
import "../server/api/system_process_api.dart";
import "../server/api/system_settings_api.dart";
import "../server/api/terminal_prompt_api.dart";
import "../server/api/windows_job_object_api.dart";
import "../server/foundation/bridge_replace_prompt.dart";
import "../server/host/bridge_host_json_store.dart";
import "../server/host/bridge_host_process_service.dart";
import "../server/host/plugin_state_directory.dart";
import "../server/repositories/bridge_instance_repository.dart";
import "../server/repositories/harness_process_repository.dart";
import "../server/repositories/process_repository.dart";
import "../server/repositories/startup_mutex_repository.dart";
import "../server/repositories/system_settings_repository.dart";
import "../server/repositories/terminal_prompt_repository.dart";
import "../server/services/bridge_instance_service.dart";
import "../server/services/full_disk_access_prompt_service.dart";
import "../server/services/left_behind_process_service.dart";
import "../services/app_client_onboarding_service.dart";
import "../services/bridge_startup_retry_service.dart";
import "../services/cli_host_update_check_adapter.dart";
import "../services/connection_notification_policy_service.dart";
import "../services/control_channel_token_service.dart";
import "../services/control_prompt_service.dart";
import "../services/control_unregister_service.dart";
import "../services/desktop_host_update_check_service.dart";
import "../services/desktop_update_restart_service.dart";
import "../services/host_update_service.dart";
import "../services/permission_approval_retry_service.dart";
import "../services/plugin_lifecycle_service.dart";
import "../services/sleep_prevention_service.dart";
import "../sse/sse_manager.dart";
import "../updater/api/systemd_unit_api.dart";
import "../updater/formatters/update_message_formatter.dart";
import "../updater/formatters/update_output_formatter.dart";
import "../updater/foundation/release_track.dart";
import "../updater/foundation/update_policy.dart";
import "../updater/models/managed_runtime_paths.dart";
import "../updater/repositories/systemd_restart_repository.dart";
import "../updater/services/managed_runtime_path_service.dart";
import "../updater/services/update_lifecycle_service.dart";
import "../updater/services/update_reconciliation_service.dart";
import "../updater/services/update_service.dart";
import "../updater/updater_composition.dart";
import "bridge_cli_options.dart";
import "bridge_runtime.dart";
import "bridge_runtime_auth.dart";
import "bridge_runtime_server_exception.dart";
import "bridge_shutdown_coordinator.dart";
import "plugin_generation_factory.dart";
import "plugin_registry.dart";
import "plugin_runtime.dart";
import "runtime_provision_formatter.dart";
import "terminal_failure_reporter.dart";

enum _PhoneConnectionWaitOutcome() {
  connected,
  sessionStopped,
}

class const BridgeRuntimeRunner._() {
  /// Soft deadline granted to the plugin's ordered `shutdown()` step. The
  /// shutdown coordinator's backstop is sized from it (budget + slack).
  static const Duration _pluginShutdownBudget = Duration(seconds: 10);

  /// How long a start waits for the harnesses' setup checks. A slower one goes
  /// on while the bridge is online. A check usually takes under 3 seconds.
  static const Duration _setupChecksBeforeOnline = Duration(seconds: 5);

  static Future<int> run({
    required BridgeCliOptions options,
    required Map<BridgePluginDescriptor, PluginConfig> pluginConfigs,

    /// Ends a quiet terminal's bridge; null when logs go to stderr.
    required TerminalFailureReporter? terminalFailureReporter,
  }) async {
    // Scheduled-task times are wall-clock times in the zone a device reported,
    // which can be a legacy link name such as `Asia/Calcutta` or `UTC`, so load
    // every zone once before anything schedules.
    tz_data.initializeTimeZones();
    final startAbortController = StartAbortController();
    PluginRuntime? pluginRuntime;
    PluginLifecycleService? pluginLifecycleService;
    BridgeRuntime? runtime;
    // Loaded once the database opens. No session launches before that; a
    // launch that did would fail loudly rather than mint without Sesori.
    late final SesoriProfileRepository sesoriProfiles;
    CatalogImportConsoleListener? catalogImportConsoleListener;
    Future<void>? sessionRun;
    // The single typed slot for a deliberate supervised exit (auth-required /
    // contention / clean stop / control-channel loss). Set at the
    // moment an outcome is decided — BEFORE any shutdown runs — so both the
    // explicit return and the coordinator backstop report the same code even
    // when the stop hangs or throws (the backstop's timing varies with how
    // many ordered steps are registered, so racing it is not reliable).
    //
    // Write discipline preserves the old sentinel priority: the deliberate
    // outcomes assign unconditionally (they are phase-disjoint, and an
    // intentional exit outranks a pending control-channel loss), while the
    // loss listener assigns with `??=` so a loss never overwrites an already
    // decided intentional exit.
    BridgeSupervisedExitCode? requestedSupervisedExit;
    // Shared by the ordered pluginDispose phase and the backstop's emergency
    // disposal so the two cannot drift.
    Future<void> shutdownStartedPlugins() => pluginRuntime?.shutdownStartedPlugins() ?? Future<void>.value();
    final shutdownCoordinator = BridgeShutdownCoordinator(
      startAbortSignal: startAbortController.signal,
      backstopExitCode: () => resolveBackstopExitCode(requestedExit: requestedSupervisedExit),
      // Last resort before a forced exit: stop plugin backends so their agent
      // processes are not orphaned when the teardown (or a phase) hangs.
      emergencyDisposal: shutdownStartedPlugins,
      exitProcess: io.exit,
    );
    shutdownCoordinator
      ..addPhase(
        phase: BridgeShutdownPhase.record,
        // Before plugin calls are fenced and work is interrupted: afterwards no
        // harness can list the commands this stop ends.
        action: () => runtime?.restartNoticeService.recordStoppedCommands() ?? Future<void>.value(),
        budget: const Duration(seconds: 2),
      )
      ..addPhase(
        phase: BridgeShutdownPhase.signal,
        action: startAbortController.abort,
      )
      ..addPhase(
        phase: BridgeShutdownPhase.signal,
        action: () => pluginRuntime?.beginShutdown(),
      )
      ..addPhase(
        phase: BridgeShutdownPhase.signal,
        // Before the interrupts below, so the idles they cause keep the
        // running rows: a stop by signal records its cut-off turns as
        // interrupted, like a killed process.
        action: () => runtime?.runningTurnListener.beginShutdown(),
      )
      ..addPhase(
        phase: BridgeShutdownPhase.signal,
        // Before the interrupts below too, to keep the prompts they drop.
        action: () => runtime?.waitingPromptService.beginShutdown(),
      )
      ..addPhase(
        phase: BridgeShutdownPhase.signal,
        // Cancel in-flight agent work (budgeted, best-effort) so the drain
        // phase is not held open by agent-coupled requests — an in-flight
        // turn, a resume-load, a lazy agent respawn — while the agent process
        // is still alive and can answer a cancellation. Signal actions fire in
        // registration order, so `beginShutdown` above has already fenced new
        // lease acquisitions, and the phase is awaited before drain begins.
        action: () => pluginRuntime?.interruptActiveWorkForShutdown() ?? Future<void>.value(),
        budget: _pluginShutdownBudget,
      )
      ..addPhase(
        phase: BridgeShutdownPhase.signal,
        action: () => runtime?.catalogImportService.beginShutdown(),
      )
      ..addPhase(
        phase: BridgeShutdownPhase.signal,
        action: () => runtime?.session.beginShutdown(),
      )
      ..addPhase(
        phase: BridgeShutdownPhase.signal,
        action: () => catalogImportConsoleListener?.dispose(),
      )
      ..addPhase(
        phase: BridgeShutdownPhase.drain,
        action: () => sessionRun ?? Future<void>.value(),
      )
      ..addPhase(
        phase: BridgeShutdownPhase.pluginDispose,
        action: shutdownStartedPlugins,
        budget: _pluginShutdownBudget,
      )
      ..addPhase(
        phase: BridgeShutdownPhase.pluginDispose,
        // Imports were fenced and asked to cancel in the signal phase, but a
        // backend call already in flight may only settle when its plugin
        // transport closes. Start the drain beside plugin shutdown rather than
        // waiting on it first; the coordinator starts every action in a phase
        // before awaiting any of them.
        action: () => runtime?.catalogImportService.drain() ?? Future<void>.value(),
      )
      ..addPhase(
        phase: BridgeShutdownPhase.pluginDispose,
        // A background re-read started by a read is outside the request drain;
        // like an import, it settles once its plugin transport closes.
        action: () => runtime?.chatHistoryService.drain() ?? Future<void>.value(),
      )
      ..addPhase(
        phase: BridgeShutdownPhase.lifecycle,
        action: () => pluginLifecycleService?.dispose() ?? Future<void>.value(),
        budget: _pluginShutdownBudget,
      )
      ..addPhase(
        // Lifecycle disposal waits for accepted runtime provisions to finish
        // using PluginRuntime. Dispose that lower owner only afterward.
        phase: BridgeShutdownPhase.runtimeDispose,
        action: () => pluginRuntime?.dispose() ?? Future<void>.value(),
        budget: _pluginShutdownBudget,
      )
      ..addPhase(
        phase: BridgeShutdownPhase.shared,
        action: () => runtime?.close(),
      );
    final startupRetryService = BridgeStartupRetryService();
    shutdownCoordinator.addPhase(phase: BridgeShutdownPhase.signal, action: startupRetryService.cancel);
    shutdownCoordinator.add(disposable: startupRetryService.dispose);
    final subscriptions = CompositeSubscription();
    registerSignalHandlers(
      requestShutdown: () async {
        startAbortController.abort();
        startupRetryService.cancel();
        await runtime?.session.cancel();
      },
      subscriptions: subscriptions,
    );
    shutdownCoordinator.add(disposable: subscriptions.cancel);
    final httpClient = http.Client();
    final processRunner = ProcessRunner();
    const serverClock = ServerClock();
    final environment = io.Platform.environment;
    final currentUser = _resolveCurrentUser(environment: environment);
    if (currentUser == null) {
      Log.w("Failed to determine current user from environment");
    }

    final managedRuntimePaths = const ManagedRuntimePathService().currentPaths(
      environment: environment,
    );
    // Also the legacy shared plugin state directory. Shipped ownership files
    // live here under a frozen cross-version contract (see pluginStateDirectoryPath).
    final runtimeDirectory = path.join(managedRuntimePaths.installRoot, "runtime");
    final runtimeFileApi = RuntimeFileApi(runtimeDirectory: runtimeDirectory);
    final platform = PlatformOs.fromOperatingSystem(operatingSystem: io.Platform.operatingSystem);
    final restrictedValues = switch (platform) {
      PlatformOs.macos => RestrictedValueRepository(
        openStorage: () => Orchestrator.accountTokenStorage(platform: platform, dataDirectory: options.dataDirectory),
      ),
      PlatformOs.windows || PlatformOs.linux => null,
    };
    final pluginStoresByStateDirectory = <String, HostJsonStore>{
      runtimeDirectory: BridgeHostJsonStore(fileApi: runtimeFileApi, restrictedValues: restrictedValues),
    };
    final systemProcessApi = SystemProcessApi(
      processRunner: processRunner,
      clock: serverClock,
      isWindows: io.Platform.isWindows,
    );
    final processIdLookupApi = ProcessIdLookupApi.forPlatform(
      isWindows: io.Platform.isWindows,
      processRunner: processRunner,
    );
    final processRepository = ProcessRepository(
      api: systemProcessApi,
      windowsJobObjectApi: WindowsJobObjectApi(),
      currentUser: currentUser,
    );
    final startupMutexRepository = StartupMutexRepository(
      runtimeFileApi: runtimeFileApi,
      processRepository: processRepository,
    );
    final terminalPromptApi = TerminalPromptApi(
      stdin: io.stdin,
      stdout: io.stdout,
    );
    final terminalPromptRepository = TerminalPromptRepository(
      api: terminalPromptApi,
    );
    shutdownCoordinator.add(disposable: httpClient.close);

    final machineName = await resolveLocalMachineName(
      isMacOS: io.Platform.isMacOS,
      processRunner: processRunner,
      localHostname: _localHostname(),
    );
    final bridgeClientType = _bridgeClientType();
    final authApi = AuthApi(
      authBackendUrl: options.authBackendUrl,
      client: httpClient,
      requestDeadline: AuthApi.defaultRequestDeadline,
      sendRequest: sendRequestWithDeadline,
    );
    final authRepository = AuthRepository(api: authApi);
    final runtimeAuthService = BridgeRuntimeAuthService(
      terminalPromptRepository: terminalPromptRepository,
      startupRetryService: startupRetryService,
      authRepository: authRepository,
      loginEmailRepository: LoginEmailRepository(
        emailAuthApi: LoginEmailApi(authBackendUrl: options.authBackendUrl),
        promptForCredentials: terminalPromptRepository.promptForEmailCredentials,
      ),
      loginOAuthService: LoginOAuthService(
        api: authApi,
        clientType: bridgeClientType,
        device: _bridgeDeviceInfo(
          clientType: bridgeClientType,
          machineName: machineName,
        ),
        browserLauncher: openOAuthBrowser,
        browserOpenability: detectBrowserOpenability,
        startAborted: startAbortController.signal,
      ),
      loadTokens: () => loadTokens(dataDirectory: options.dataDirectory),
      saveTokens: (data) => saveTokens(
        data: data,
        dataDirectory: options.dataDirectory,
        writeRestrictedFile: writeRestrictedFile,
      ),
      clearTokens: () => clearTokens(dataDirectory: options.dataDirectory),
    );

    // Persisted bridge-id storage shared by registration and supervised control.
    final bridgeIdStorage = BridgeIdStorage(
      filePath: bridgeIdPath(dataDirectory: options.dataDirectory),
      writeRestrictedFile: writeRestrictedFile,
    );

    try {
      // First of all: a step below could replace a setting or key this older
      // version can't read, or end the newer bridge that is still running.
      if (isDataFromNewerVersion(dataDirectory: options.dataDirectory)) {
        Log.e("The databases in ${options.dataDirectory} are from a newer version of Sesori");
        Console.error(bridgeDataFromNewerVersionMessage);
        if (!options.isSupervised) return 1;
        requestedSupervisedExit = BridgeSupervisedExitCode.dataFromNewerVersion;
        return BridgeSupervisedExitCode.dataFromNewerVersion.code;
      }

      // The bridge identity key (I_b), stored next to the token and bridge id.
      // Loaded before registration so the key reaches the directory before the
      // relay connects.
      final identityKey = await BridgeIdentityKeyStorage(
        filePath: identityKeyPath(dataDirectory: options.dataDirectory),
        writeRestrictedFile: writeRestrictedFile,
        cryptoService: RelayCryptoService(),
      ).loadOrCreate();

      // Supervised mode (desktop GUI): bring up the loopback control channel
      // before anything else so the GUI sees the helper connect promptly. Every
      // step here is gated by `--control-url`; standalone startup is unchanged.
      ControlChannelTokenService? controlChannelTokenService;
      ControlPromptService? controlPromptService;
      // Kept in scope past this block: the ControlStatusNotifier (built later,
      // once the plugin exists) shares this client.
      ControlChannelClient? controlChannelClient;
      ControlStatusNotifier? controlStatusNotifier;
      // Supervised only: Desktop's ready update and a client's pending restart.
      DesktopUpdateRestartService? desktopUpdateRestartService;
      // Supervised only: a client's update check, answered by Desktop.
      DesktopHostUpdateCheckService? desktopHostUpdateCheckService;
      // Built early in supervised mode so the dispatcher can route the logout
      // `unregister_and_exit` command; reused as THE registration service later.
      // Standalone builds it after the interactive auth flow yields its token
      // refresher.
      BridgeRegistrationService? supervisedRegistrationService;
      if (options.controlUrl case final controlUrl?) {
        controlChannelClient = await _connectSupervisedControlChannel(
          controlUrl: controlUrl,
          shutdownCoordinator: shutdownCoordinator,
          // `??=`: a loss must never demote an already decided intentional
          // exit (auth/logout/contention) to the abnormal code.
          requestAbnormalExit: () => requestedSupervisedExit ??= BridgeSupervisedExitCode.controlChannelLost,
        );
        controlStatusNotifier = ControlStatusNotifier(
          client: controlChannelClient,
          startupState: startupRetryService.states,
          identityKey: identityKey.publicKey,
        )..start();
        shutdownCoordinator.add(disposable: controlStatusNotifier.dispose);
        desktopUpdateRestartService = DesktopUpdateRestartService(client: controlChannelClient);
        shutdownCoordinator.add(disposable: desktopUpdateRestartService.dispose);
        desktopHostUpdateCheckService = DesktopHostUpdateCheckService(client: controlChannelClient);
        // The GUI is the token authority in supervised mode: the bridge pulls
        // its access token from the control channel instead of the interactive
        // terminal login. Shares the same client the loss listener observes.
        controlChannelTokenService = ControlChannelTokenService(client: controlChannelClient);
        shutdownCoordinator.add(disposable: controlChannelTokenService.dispose);
        // Replace-bridge prompts go to the GUI instead of a terminal the
        // helper doesn't have.
        controlPromptService = ControlPromptService(client: controlChannelClient);
        shutdownCoordinator.add(disposable: controlPromptService.dispose);
        // The GUI's supplied token is this bridge's authority, so the control
        // token service is the refresher. Reads the persisted id only at
        // runtime (unregister/register), after the migration below, so building
        // it before that migration is safe.
        supervisedRegistrationService = _buildRegistrationService(
          authApi: authApi,
          tokenRefresher: controlChannelTokenService,
          bridgeIdStorage: bridgeIdStorage,
          machineName: machineName,
          processRunner: processRunner,
          kind: options.bridgeKind,
          hostKeyOverride: options.hostKeyOverride,
          // The GUI holds the refresh token; the status notifier hands it the key.
          identityKeyDelivery: const ControlChannelIdentityKeyDelivery(),
        );
        shutdownCoordinator.add(disposable: supervisedRegistrationService.dispose);
        // Both GUI clean-stop commands share the same graceful teardown path;
        // unregister_and_exit performs its DELETE first. Record the clean-stop
        // sentinel before teardown so a hung shutdown's backstop still reports
        // 0 rather than a latched-failure 1.
        Future<void> terminateSupervisedCleanly() {
          requestedSupervisedExit = BridgeSupervisedExitCode.cleanStop;
          return _shutdownThenExit(
            shutdownCoordinator: shutdownCoordinator,
            code: BridgeSupervisedExitCode.cleanStop.code,
          );
        }

        final controlUnregisterService = ControlUnregisterService(
          registrationService: supervisedRegistrationService,
          terminate: terminateSupervisedCleanly,
        );
        // The single inbound subscriber: decodes GUI→helper frames once and
        // routes them to the owning service. Started before the bootstrap token
        // pull below so its response is never missed.
        final controlMessageDispatcher = BridgeControlMessageDispatcher(
          client: controlChannelClient,
          tokenService: controlChannelTokenService,
          promptService: controlPromptService,
          unregisterService: controlUnregisterService,
          desktopUpdateRestartService: desktopUpdateRestartService,
          desktopHostUpdateCheckService: desktopHostUpdateCheckService,
          shutdown: terminateSupervisedCleanly,
        );
        controlMessageDispatcher.start();
        shutdownCoordinator.add(disposable: controlMessageDispatcher.dispose);
      }

      final BridgeReplacePrompt replacePrompt = controlPromptService ?? terminalPromptRepository;
      final bridgeInstanceService = BridgeInstanceService(
        bridgeInstanceRepository: BridgeInstanceRepository(
          processIdLookupApi: processIdLookupApi,
          processApi: systemProcessApi,
          currentUser: currentUser,
        ),
        replacePrompt: replacePrompt,
        processRepository: processRepository,
        clock: serverClock,
      );

      final runtimeOwnershipError = unsupportedPackageRuntimeMessage(
        executablePath: io.Platform.resolvedExecutable,
        managedExecutablePath: managedRuntimePaths.binaryPath,
      );
      if (runtimeOwnershipError != null) {
        terminalFailureReporter == null ? Log.e(runtimeOwnershipError) : Console.error(runtimeOwnershipError);
        return 1;
      }

      // Plugin denylist failure cannot safely degrade to an empty denylist: that
      // could start a backend the user explicitly disabled.
      final BridgeSettingsRepository bridgeSettingsRepository;
      final BridgeSettings bridgeSettings;
      try {
        bridgeSettingsRepository = BridgeSettingsRepository(defaultEditorApi: null, api: BridgeSettingsApi());
        shutdownCoordinator.add(disposable: bridgeSettingsRepository.dispose);
        bridgeSettings = await bridgeSettingsRepository.loadSettings();
      } on Object catch (error, stackTrace) {
        Log.e("Failed to resolve bridge settings", error, stackTrace);
        Console.error("Bridge configuration is invalid or unreadable. Repair it with `sesori-bridge config edit`.");
        return 1;
      }
      final sleepPreventionService = SleepPreventionService(
        bridgeSettingsRepository: bridgeSettingsRepository,
        wakeLockRepository: WakeLockRepository(
          client: WakeLockClient.forPlatform(
            platform: PlatformTarget.current().os,
            processStarter: io.Process.start,
            executionStateSetter: SetThreadExecutionState,
            warningLogger: Log.w,
          ),
        ),
        deviceTypeDetector: DeviceTypeDetector(processRunner: processRunner, platform: PlatformTarget.current().os),
        warningLogger: Log.w,
      );
      shutdownCoordinator.add(disposable: sleepPreventionService.dispose);
      final sleepPreventionMode = await sleepPreventionService.applyConfiguredMode();
      Log.i("Sleep prevention mode: ${sleepPreventionMode.name}");
      final releaseTrack = bridgeSettings.releaseTrack;
      if (bridgeSettings.yolo) {
        Console.warning(
          "YOLO mode enabled: permission requests will be auto-approved without being sent to clients.",
        );
      }
      // Resolve the shared policy once so startup diagnostics and update
      // lifecycle gating cannot disagree about whether this run may update.
      final bool updatesEnabledForThisInstall = !shouldSkipUpdates(
        environment: environment,
        executablePath: io.Platform.resolvedExecutable,
        managedExecutablePath: managedRuntimePaths.binaryPath,
        isSupervised: options.isSupervised,
      );
      if (releaseTrack == ReleaseTrack.internal) {
        final updateStatus = updatesEnabledForThisInstall
            ? "pre-release auto-updates enabled"
            : "auto-updates disabled for this run";
        Log.w("Release track: internal ($updateStatus)");
      } else {
        Log.d("Release track: ${releaseTrack.wireValue}");
      }

      final updateLifecycle = _buildUpdateLifecycleService(
        httpClient: httpClient,
        processRunner: processRunner,
        managedRuntimePaths: managedRuntimePaths,
        releaseTrack: releaseTrack,
        isSupervised: options.isSupervised,
      );
      // Why this binary can't update itself whatever the environment says, or
      // null for the managed install. A client's update check shares this gate
      // with `sesori-bridge update`.
      final ManagedInstallBlocker? managedBlocker = managedInstallBlocker(
        executablePath: io.Platform.resolvedExecutable,
        managedExecutablePath: managedRuntimePaths.binaryPath,
      );
      // Reconcile a prior in-place update first (fast, local): confirm a
      // pending activation, surface a prior failure, sweep residue. Best-effort:
      // reconciliation is maintenance and must never block startup.
      //
      // Gate it on the manual-update gate, not the background one: a client's
      // check installs even under SESORI_NO_UPDATE or CI, so those installs
      // must be reconciled too. A non-managed binary (npm payload, dev build)
      // must still not touch the managed install's attempt/residue state, and a
      // supervised (GUI-bundled) bridge must never rewrite itself.
      if (!options.isSupervised && managedBlocker == null) {
        try {
          await updateLifecycle.reconcile();
        } on Object catch (error, stackTrace) {
          Log.w("Update reconciliation failed (non-fatal)", error, stackTrace);
        }
      }
      final bool restartsOnCleanExit =
          !options.isSupervised &&
          managedBlocker == null &&
          await SystemdRestartRepository(
            api: SystemdUnitApi(
              processRunner: processRunner,
              environment: environment,
              isLinux: io.Platform.isLinux,
              ownPid: io.pid,
            ),
          ).restartsOnCleanExit();
      final hostUpdateService = HostUpdateService(
        checkService: switch (desktopHostUpdateCheckService) {
          final DesktopHostUpdateCheckService desktop => desktop,
          null => CliHostUpdateCheckAdapter(
            lifecycle: updateLifecycle,
            blocker: managedBlocker,
            restartsOnCleanExit: restartsOnCleanExit,
            // Cancelling the session ends the run with exit code 0.
            requestCleanExit: () async => await runtime?.session.cancel(),
          ),
        },
      );
      shutdownCoordinator.add(disposable: hostUpdateService.dispose);

      // Supervised mode short-circuits the interactive auth bootstrap: no
      // provider menu, no email/password prompt — the access token comes from
      // the GUI over the control channel. Standalone runs the unchanged
      // interactive flow. logAuthenticatedUser is identical on both paths.
      // In supervised mode the GUI is the token authority: the control-channel
      // token service is the access-token provider + refresher, pulling tokens
      // from the GUI over the loopback channel. Standalone keeps the
      // TokenService, which refreshes against the auth server with the locally
      // stored refresh token (no GUI exists to ask).
      final String authAccessToken;
      var interactiveLogin = false;
      final AccessTokenProvider accessTokenProvider;
      final TokenRefresher tokenRefresher;
      final supervisedTokenService = controlChannelTokenService;
      if (supervisedTokenService != null) {
        try {
          authAccessToken = await startupRetryService.run(operation: supervisedTokenService.getAccessToken);
        } on ControlTokenUnavailableException catch (error, stackTrace) {
          final bool exitAlreadyRequested = requestedSupervisedExit != null;
          final BridgeSupervisedExitCode tokenUnavailableExit = resolveSupervisedTokenUnavailableExit(
            requestedExit: requestedSupervisedExit,
          );
          if (exitAlreadyRequested) {
            // A concurrent GUI shutdown disposes the token request. Preserve
            // the outcome selected before teardown instead of replacing clean
            // stop 0 with auth-required.
            Log.d("Supervised token request ended during ${tokenUnavailableExit.name} shutdown");
            return tokenUnavailableExit.code;
          }

          // The GUI cannot supply a token (signed out / mid-login / down). Exit
          // with the auth-required sentinel so the GUI prompts for login instead
          // of backoff-respawning a helper that can never start.
          Log.e("Cannot start supervised — no access token from the desktop app", error, stackTrace);
          requestedSupervisedExit = tokenUnavailableExit;
          return tokenUnavailableExit.code;
        }
        accessTokenProvider = supervisedTokenService;
        tokenRefresher = supervisedTokenService;
      } else {
        final auth = await runtimeAuthService.ensureAuthenticated(options: options);
        interactiveLogin = auth.interactiveLogin;
        authAccessToken = auth.tokens.accessToken;
        final tokenService = TokenService(
          initialToken: authAccessToken,
          loadTokens: () => loadTokens(dataDirectory: options.dataDirectory),
          saveTokens: (data) => saveTokens(
            data: data,
            dataDirectory: options.dataDirectory,
            writeRestrictedFile: writeRestrictedFile,
          ),
          authRepository: authRepository,
        );
        shutdownCoordinator.add(disposable: tokenService.dispose);
        accessTokenProvider = tokenService;
        tokenRefresher = tokenService;
      }
      if (startAbortController.isAborted) throw const PluginStartAbortedException();
      await runtimeAuthService.logAuthenticatedUser(
        accessToken: authAccessToken,
      );

      // Supervised mode built this early so the control dispatcher could route
      // logout. Standalone can build it now that interactive authentication has
      // produced its token refresher. Construct it before the lifecycle service
      // so every management snapshot receives its authoritative bridge identity
      // at the owning service boundary rather than at individual handlers.
      final BridgeRegistrationService bridgeRegistrationService;
      if (supervisedRegistrationService != null) {
        bridgeRegistrationService = supervisedRegistrationService;
      } else {
        bridgeRegistrationService = _buildRegistrationService(
          authApi: authApi,
          tokenRefresher: tokenRefresher,
          bridgeIdStorage: bridgeIdStorage,
          machineName: machineName,
          processRunner: processRunner,
          kind: options.bridgeKind,
          hostKeyOverride: options.hostKeyOverride,
          identityKeyDelivery: RefreshTokenIdentityKeyDelivery(
            identityKey: identityKey.publicKey,
            readRefreshToken: () async => (await loadTokens(dataDirectory: options.dataDirectory)).refreshToken,
          ),
        );
        shutdownCoordinator.add(disposable: bridgeRegistrationService.dispose);
      }

      final currentBridgeIdentity = await _resolveCurrentBridgeIdentity(
        processRepository: processRepository,
        currentUser: currentUser,
        serverClock: serverClock,
        cliArgs: options.cliArgs,
        isWindows: io.Platform.isWindows,
      );
      final ownerSessionId = _buildOwnerSessionId(currentBridgeIdentity: currentBridgeIdentity);

      // Next to the sessions the harness processes work on, so a bridge with
      // another data folder never sees them.
      final harnessProcessRepository = HarnessProcessRepository(
        fileApi: RuntimeFileApi(runtimeDirectory: options.dataDirectory),
      );
      BridgeHostProcessService hostProcessServiceOf({required String? pluginId}) => BridgeHostProcessService(
        pluginId: pluginId,
        processStarter: io.Process.start,
        processRepository: processRepository,
        harnessProcessRepository: harnessProcessRepository,
        currentBridge: currentBridgeIdentity,
        clock: serverClock,
        currentUser: currentUser,
        isWindows: io.Platform.isWindows,
        bridgeEnvironment: environment,
      );
      final pluginRuntimeRegistrations = <PluginRuntimeRegistration>[];
      for (final MapEntry(key: descriptor, value: config) in pluginConfigs.entries) {
        final stateDirectory = pluginStateDirectoryPath(
          paths: managedRuntimePaths,
          pluginId: descriptor.id,
          stateStorage: descriptor.stateStorage,
        );
        final store = pluginStoresByStateDirectory.putIfAbsent(
          stateDirectory,
          () => BridgeHostJsonStore(
            fileApi: RuntimeFileApi(runtimeDirectory: stateDirectory),
            restrictedValues: restrictedValues,
          ),
        );
        pluginRuntimeRegistrations.add(
          PluginRuntimeRegistration(
            descriptor: descriptor,
            config: config,
            stateDirectory: stateDirectory,
            store: store,
          ),
        );
      }
      // Bound before any plugin starts, so every launch can name its URL.
      final sesoriMcpServer = await SesoriMcpServer.bindLoopback();
      shutdownCoordinator.addPhase(phase: BridgeShutdownPhase.pluginDispose, action: sesoriMcpServer.close);
      // Tokens live in memory only, so a restarted bridge refuses old ones.
      final sesoriMcpGrants = SesoriMcpGrantRepository(random: Random.secure());
      final skillBundles = SesoriSkillBundleRepository(
        storage: SesoriSkillBundleStorage(
          directoryPath: sesoriSkillBundleDirectoryPath(dataDirectory: options.dataDirectory),
        ),
      );
      final homeAccess = HomeFolderAccessRepository(
        platform: PlatformOs.fromOperatingSystem(operatingSystem: io.Platform.operatingSystem),
        filesystem: const FilesystemApi(),
        gated: GatedFolders(
          homePath: resolveUserHomeDirectory(environment: io.Platform.environment) ?? io.Directory.current.path,
        ),
      );
      final generationFactory = PluginGenerationFactory(
        managedRuntimePaths: managedRuntimePaths,
        currentBridgeIdentity: currentBridgeIdentity,
        ownerSessionId: ownerSessionId,
        startupMutexRepository: startupMutexRepository,
        bridgeInstanceService: bridgeInstanceService,
        processRepository: processRepository,
        clock: serverClock,
        environment: environment,
        processesOf: hostProcessServiceOf,
        resolveIdleTimeoutMins: ({required pluginId}) =>
            bridgeSettingsRepository.currentSettings.plugins.idleTimeoutMinsFor(pluginId: pluginId),
        settingsChanges: bridgeSettingsRepository.settingsChanges,
        sesoriMcpUrl: sesoriMcpServer.url,
        sesoriMcpGrants: sesoriMcpGrants,
        enabledToolGroups: () => bridgeSettingsRepository.currentSettings.enabledToolGroups,
        hasSesoriProfiles: () => sesoriProfiles.hasProfiles,
        skillBundles: skillBundles,
        pathAccess: homeAccess,
      );
      final activePluginRuntime = PluginRuntime(
        registrations: pluginRuntimeRegistrations,
        generationFactory: generationFactory,
        setupProcesses: hostProcessServiceOf(pluginId: null),
        environment: environment,
        clock: serverClock,
        shutdownBudget: _pluginShutdownBudget,
      );
      pluginRuntime = activePluginRuntime;
      final lifecycleRepository = PluginLifecycleRepository(runtime: activePluginRuntime);
      final registeredPlugins = <RegisteredPluginMetadata>[
        for (final MapEntry(key: descriptor, value: config) in pluginConfigs.entries)
          (
            id: descriptor.id,
            displayName: descriptor.displayName,
            activationPolicy: descriptor.activationPolicy(config: config),
            residencyPolicy: descriptor.residencyPolicy(config: config),
            sessionOptionsScope: descriptor.sessionOptionsScope,
            managementCapabilities: descriptor.managementCapabilities(config: config),
            supportsPromptAttachments: descriptor.supportsPromptAttachments,
            namesCommandInvocations: descriptor.namesCommandInvocations,
            supportsSideQuestions: descriptor.supportsSideQuestions,
            reportsWeeklyAllowance: descriptor.reportsWeeklyAllowance,
            supportsCompactionOnRequest: descriptor.supportsCompactionOnRequest,
            busyPromptHandling: descriptor.busyPromptHandling,
            mcpScopes: descriptor.mcpScopes,
            sessionBranching: descriptor.sessionBranching,
            accountDefaultName: switch (descriptor) {
              PluginAccountsDescriptor(:final accountDefaultName) => accountDefaultName,
              _ => null,
            },
            accountRemovalNotice: switch (descriptor) {
              PluginAccountsDescriptor(:final accountRemovalNotice) => accountRemovalNotice,
              _ => null,
            },
          ),
      ];
      final uncontrollableDisabledPluginIds = PluginLifecycleService.uncontrollableDisabledPluginIds(
        plugins: registeredPlugins,
        disabledPluginIds: bridgeSettings.plugins.disabledPluginIds,
      );
      if (uncontrollableDisabledPluginIds.isNotEmpty) {
        final pluginIds = uncontrollableDisabledPluginIds.toList()..sort();
        Console.error(
          "Cannot start because plugins without lifecycle control are disabled: ${pluginIds.join(', ')}. "
          "Enable each plugin with `sesori-bridge config plugins enable <plugin-id>`.",
        );
        return 1;
      }
      final eligiblePluginIds = {
        for (final descriptor in knownPlugins)
          if (!bridgeSettings.plugins.isDisabled(pluginId: descriptor.id)) descriptor.id,
      };
      final setupById = await lifecycleRepository.inspectAtStart(
        pluginIds: eligiblePluginIds,
        onlineAfter: _setupChecksBeforeOnline,
        aborted: startAbortController.signal.whenAborted,
      );
      final uncheckedPluginIds = eligiblePluginIds.where((id) => setupById[id] is PluginSetupNotInspected);
      if (uncheckedPluginIds.isNotEmpty) {
        Log.i("Starting while these harnesses are still being checked: ${uncheckedPluginIds.join(", ")}");
      }
      final activePluginLifecycleService = PluginLifecycleService(
        lifecycleRepository: lifecycleRepository,
        preferredDefaultPluginId: preferredDefaultPluginId,
        bridgeSettingsRepository: bridgeSettingsRepository,
        idleTimerScheduler: const PluginIdleTimerScheduler(),
        bridgeIdProvider: bridgeRegistrationService,
        plugins: registeredPlugins,
        disabledPluginIds: bridgeSettings.plugins.disabledPluginIds,
        setupById: setupById,
      );
      pluginLifecycleService = activePluginLifecycleService;
      final startupPolicy = activePluginLifecycleService.startupPolicy;

      final provisionFormatters = <String, RuntimeProvisionFormatter>{};
      activePluginRuntime.provisionProgress
          .listen((progress) {
            final descriptor = knownPlugins.firstWhere((candidate) => candidate.id == progress.pluginId);
            final formatter = provisionFormatters.putIfAbsent(
              progress.pluginId,
              () => RuntimeProvisionFormatter(
                interactive: io.stderr.hasTerminal,
                runtimeName: descriptor.displayName,
              ),
            );
            final rendered = formatter.format(event: progress.event);
            if (rendered != null) io.stderr.write(rendered);
          })
          .addTo(subscriptions);
      await generationFactory.enforceBridgeOwnership();
      // After a replaced bridge is gone and before any plugin starts, so no
      // session is resumed next to the process that still works on it.
      final leftBehindProcesses = LeftBehindProcessService(
        harnessProcessRepository: harnessProcessRepository,
        processRepository: processRepository,
        clock: serverClock,
        harnessNames: {for (final plugin in registeredPlugins) plugin.id: plugin.displayName},
      );
      await leftBehindProcesses.endLeftBehindProcesses();
      if (startAbortController.isAborted) {
        Log.i("Bridge startup aborted as requested.");
        return 0;
      }
      // After ownership is settled, so no other live bridge is using this
      // machine's managed runtime directories when the obsolete sweep runs.
      // Not awaited: it waits for each harness's check, and one can be slow.
      unawaited(activePluginLifecycleService.upgradeManagedRuntimes());
      for (final pluginId in startupPolicy.eligiblePluginIds) {
        final diagnostics = activePluginRuntime.describe(pluginId: pluginId);
        if (diagnostics != null) Console.message("Target [$pluginId]: ${diagnostics.endpoint ?? pluginId}");
      }

      // Power classification is advisory notification metadata only. Starting
      // it is synchronous side work and is never awaited by relay startup.
      final connectionNotificationPolicyService = ConnectionNotificationPolicyService(
        powerEventRepository: SystemPowerEventRepository.forPlatform(
          operatingSystem: io.Platform.operatingSystem,
          macosApi: MacosSystemPowerObserverApi(),
        ),
      );
      shutdownCoordinator.add(disposable: connectionNotificationPolicyService.dispose);

      // Constructed here (not inside BridgeRuntime.create) so supervised mode
      // can observe its connectionState stream below.
      final relayClient = RelayClient(
        relayURL: options.relayUrl,
        accessTokenProvider: accessTokenProvider,
        bridgeIdProvider: bridgeRegistrationService,
      );
      connectionNotificationPolicyService.start();

      // Supervised status pushes: the notifier owns every outbound
      // status-class send (status + registered) over the control channel,
      // observing the plugin's lifecycle stream, the relay's connection-state
      // stream, and registration successes. Started before the session runs so
      // the initial registration and relay connect are never missed.
      controlStatusNotifier?.observeRuntime(
        pluginMetadata: activePluginLifecycleService.metadataSnapshots,
        relayConnectionState: relayClient.connectionState,
        registrations: bridgeRegistrationService.registrations,
        desktopUpdateOffers: desktopUpdateRestartService?.offerBroadcasts,
      );

      // Run startup diagnostics before composing the runtime so the
      // filesystem-access result can be carried into the health snapshot the
      // phone reads (to proactively warn about missing macOS Full Disk Access).
      // Diagnostics are advisory: an unexpected failure must never abort
      // startup, so default to "ok" (no degraded warning) on error.
      var filesystemAccessOk = true;
      try {
        final diagnostics = BridgeDiagnostics(
          isSupervised: options.isSupervised,
          homeAccess: homeAccess,
        );
        filesystemAccessOk = await diagnostics.checkFilesystemAccess();
      } on Object catch (error, stackTrace) {
        Log.w("Startup diagnostics failed; continuing without a degraded-access warning", error, stackTrace);
      }
      if (!options.isSupervised) {
        // The desktop app asks for its own bridge; a command-line bridge asks here.
        await FullDiskAccessPromptService(
          platform: PlatformOs.fromOperatingSystem(operatingSystem: io.Platform.operatingSystem),
          steps: FullDiskAccessSteps.forMacOSVersion(operatingSystemVersion: io.Platform.operatingSystemVersion),
          environment: io.Platform.environment,
          prompt: terminalPromptRepository,
          systemSettings: SystemSettingsRepository(api: SystemSettingsApi(processRunner: processRunner)),
          abortSignal: startAbortController.signal,
        ).remind(accessOpen: filesystemAccessOk, interactiveLogin: interactiveLogin);
      }

      // A signal received during diagnostics had no session to cancel yet.
      // Honor the latched request before constructing the runtime.
      if (startAbortController.isAborted) throw const PluginStartAbortedException();

      final database = AppDatabase.create(
        dataDirectory: options.dataDirectory,
      );
      sesoriProfiles = await SesoriProfileRepository.load(
        dao: SesoriProfileDao(database: database),
        clock: clock,
      );
      final sesoriAgents = await SesoriAgentRepository.load(
        dao: SesoriAgentDao(database: database),
        clock: clock,
      );
      final persistentSecrets = await Orchestrator.loadPersistentSecrets(
        database: database,
        platform: PlatformOs.fromOperatingSystem(operatingSystem: io.Platform.operatingSystem),
        dataDirectory: options.dataDirectory,
      );
      final addedMcpServers = await Orchestrator.loadAddedMcpServers(
        database: database,
        platform: PlatformOs.fromOperatingSystem(operatingSystem: io.Platform.operatingSystem),
        dataDirectory: options.dataDirectory,
        clock: clock,
      );
      final chatHistoryDatabase = ChatHistoryDatabase.create(
        dataDirectory: options.dataDirectory,
      );
      final attachmentSpillStorage = AttachmentSpillStorage(
        directoryPath: sesoriAttachmentsDirectory(),
      )..ensureDirectory();
      final archivedSessionStorage = ArchivedSessionStorage(
        directoryPath: archiveDirectoryPath(dataDirectory: options.dataDirectory),
      )..ensureDirectory();
      final failureReporter = LogFailureReporter();
      final composition = Orchestrator(
        connectionNotificationPolicies: connectionNotificationPolicyService.policies,
        config: BridgeConfig(
          relayURL: options.relayUrl,
          authBackendURL: options.authBackendUrl,
          sseReplayWindow: SSEManager.defaultReplayWindow,
          yolo: bridgeSettings.yolo,
          updatesItself: updatesEnabledForThisInstall,
          isOfficialInstall: options.isSupervised || managedBlocker == null,
        ),
        client: relayClient,
        pluginLifecycleRepository: lifecycleRepository,
        pluginLifecycleService: activePluginLifecycleService,
        pluginRuntime: activePluginRuntime,
        bridgeSettingsRepository: bridgeSettingsRepository,
        sleepPreventionService: sleepPreventionService,
        leftBehindProcesses: leftBehindProcesses,
        clock: serverClock,
        database: database,
        chatHistoryDatabase: chatHistoryDatabase,
        attachmentSpillStorage: attachmentSpillStorage,
        archivedSessionStorage: archivedSessionStorage,
        httpClient: httpClient,
        processRunner: processRunner,
        // Its own, because the session's teardown kills what still runs on it.
        prMonitorProcessRunner: ProcessRunner(),
        accessTokenProvider: accessTokenProvider,
        tokenRefresher: tokenRefresher,
        bridgeRegistrationService: bridgeRegistrationService,
        identityKeyPair: identityKey.keyPair,
        deviceKeyDirectory: DeviceKeyDirectoryRepository(api: authApi, tokenRefresher: tokenRefresher, clock: clock),
        failureReporter: failureReporter,
        filesystemAccessOk: filesystemAccessOk,
        bridgeKind: options.bridgeKind,
        statusNotifier: controlStatusNotifier,
        desktopUpdateRestartService: desktopUpdateRestartService,
        hostUpdateService: hostUpdateService,
        reconnectBackoff: ReconnectBackoffPolicy.standard,
        permissionRetryDelays: PermissionApprovalRetryService.defaultRetryDelays,
        startupRetryService: startupRetryService,
        sesoriMcpRequests: sesoriMcpServer.requests,
        sesoriMcpGrants: sesoriMcpGrants,
        skillBundles: skillBundles,
        sesoriProfiles: sesoriProfiles,
        sesoriAgents: sesoriAgents,
        persistentSecrets: persistentSecrets,
        addedMcpServers: addedMcpServers,
      ).create();
      runtime = BridgeRuntime(
        database: database,
        chatHistoryDatabase: chatHistoryDatabase,
        failureReporter: failureReporter,
        composition: composition,
      );
      final activeRuntime = runtime;

      // Run before any import, so the first catalog hydration already binds
      // scratch sessions to "No project" instead of seeing scratch folders.
      await activeRuntime.ensureScratchProject();
      // Run before imports, debug routes, or relay traffic can load a session
      // into a backend process and retain handles to its persisted storage.
      await activeRuntime.reconcileDeletedSessionStorage();
      // Drops history whose session disappeared from the catalog while the
      // bridge was down, before any route can read or extend it.
      await activeRuntime.reconcileChatHistory();
      activeRuntime.prepareChatSearch();
      // Best-effort and not awaited: without it, a computer that stops
      // receiving files would keep its last uploads until the next save.
      activeRuntime.sweepExpiredUploads();

      if (!options.isSupervised) {
        catalogImportConsoleListener = CatalogImportConsoleListener(
          progress: activeRuntime.catalogImportService.progress,
        );
        catalogImportConsoleListener.start();
      }
      activeRuntime.catalogHydrationListener.start();

      // start() synchronously subscribes local route-trigger listeners before
      // the debug server can expose mutation routes.
      if (terminalFailureReporter != null) {
        final offlineListener = OfflineTerminalListener(
          connectionState: relayClient.connectionState,
          reporter: terminalFailureReporter,
          clock: clock,
        );
        shutdownCoordinator.add(disposable: offlineListener.dispose);
        offlineListener.start();
      }
      final sessionStart = activeRuntime.session.start();
      sessionStart.ignore();
      sessionRun = activeRuntime.session.waitUntilStopped();
      // Abort eager startup promptly, but defer the full coordinator until all
      // startup resources have registered their teardown actions below.
      // Fencing plugins (beginShutdown) is left to the coordinator's signal
      // phase, which runs after the record phase: fencing here would reject the
      // record phase's harness reads with "bridge is shutting down", so the
      // notice would name no stopped commands on the normal shutdown path.
      activeRuntime.session.shutdownRequested.then((_) {
        startAbortController.abort();
      }).ignore();
      await activePluginRuntime.startEager(pluginIds: startupPolicy.eagerPluginIds);
      await startDebugServerIfRequested(
        debugPort: options.debugPort,
        runtime: activeRuntime,
        shutdownCoordinator: shutdownCoordinator,
      );
      // Background: check + download + stage + apply-in-place on a 4h cadence.
      // The swap takes effect on the next launch.
      registerUpdaterShutdown(coordinator: shutdownCoordinator, dispose: updateLifecycle.dispose);
      updateLifecycle.start();

      final Future<AppClientOnboardingDecision>? onboardingPreparation;
      if (shouldRunAppOnboarding(
        isSupervised: options.isSupervised,
        isInteractive: terminalPromptApi.isInteractive,
      )) {
        onboardingPreparation = AppClientOnboardingService(
          statusRepository: AppClientStatusRepository(
            api: SesoriServerApi(
              authBackendUrl: options.authBackendUrl,
              client: httpClient,
              requestDeadline: SesoriServerApi.defaultRequestDeadline,
              tokenRefresher: tokenRefresher,
            ),
          ),
          stateRepository: AppOnboardingStateRepository(
            storage: AppOnboardingStateStorage(
              directoryPath: appOnboardingStateDirectoryPath(
                dataDirectory: options.dataDirectory,
              ),
            ),
          ),
        ).prepare(accessToken: authAccessToken, authBackendUrl: options.authBackendUrl);
      } else {
        onboardingPreparation = null;
      }

      // Start the ordered shutdown once every startup resource has registered
      // its teardown. If shutdown was already requested, Future.then schedules
      // this immediately and joins the same memoized shutdown used in finally.
      activeRuntime.session.shutdownRequested.then((_) => shutdownCoordinator.shutdown()).ignore();

      final startResult = await sessionStart;
      if (startResult == OrchestratorSessionStartResult.ready) {
        if (onboardingPreparation case final preparation?) {
          // Null once the session ended first.
          final decision = await Future.any<AppClientOnboardingDecision?>([
            sessionRun.then((_) => null),
            preparation,
          ]);
          final firstPhoneConnected = activeRuntime.session.firstPhoneConnected;
          switch (decision) {
            case AppClientOnboardingDecision.prompt:
              _presentAppOnboardingPrompt(environment: environment);
              await _waitForFirstPhoneConnection(
                firstPhoneConnected: firstPhoneConnected,
                sessionRun: sessionRun,
                environment: environment,
              );
            case AppClientOnboardingDecision.skip:
              // No spinner: this wait can last for hours, with log lines in between.
              Console.message("\nOpen Sesori on your phone to continue.\n");
              firstPhoneConnected
                  .then((_) => Console.message("\n${AppConnectionWaitIndicator.connectedMessage}\n"))
                  .ignore();
            case null:
              break;
          }
        }
        await sessionRun;
      }
      return requestedSupervisedExit?.code ?? 0;
    } on PluginStartAbortedException {
      if (startAbortController.isAborted) {
        Log.i("Bridge startup aborted as requested.");
        return 0;
      }
      rethrow;
    } on BridgeRuntimeServerException catch (error, stackTrace) {
      // Same-machine single-live contention: another bridge is running (or
      // holds the startup mutex) and this bridge did not replace it. Standalone
      // keeps today's loud abort (exit 1). Supervised exits with the dedicated
      // contention sentinel so the GUI shows "another bridge is running — take
      // over?" and checks again later, instead of misreading the abort as a
      // crash and giving up after its crash budget.
      if (terminalFailureReporter != null) {
        terminalFailureReporter.reportFailure(error: error, stackTrace: stackTrace);
        return 1;
      }
      Log.e("$error");
      if (options.isSupervised) {
        requestedSupervisedExit = BridgeSupervisedExitCode.bridgeContention;
        return BridgeSupervisedExitCode.bridgeContention.code;
      }
      return 1;
    } catch (error, stackTrace) {
      if (terminalFailureReporter != null) {
        terminalFailureReporter.reportFailure(error: error, stackTrace: stackTrace);
        return 1;
      }
      if (error is TokenRefreshException && error.statusCode == 401) {
        // The saved sign-in expired or was revoked while running. Stop instead
        // of retrying a refresh that can never succeed; the next start signs in.
        Log.w("Saved sign-in rejected", error, stackTrace);
        Console.error("You're signed out of Sesori. Run `sesori-bridge` again to sign in.");
        return 1;
      }
      if (error is EmailLoginException) {
        Console.error("\nSign-in failed. ${error.message}");
        return 1;
      }
      Log.e("Bridge startup or session failed", error, stackTrace);
      return 1;
    } finally {
      try {
        await shutdownCoordinator.shutdown();
      } catch (error, stackTrace) {
        // `shutdownCoordinator.shutdown()` rethrows a failed ordered/parallel
        // step (by design — a failed plugin stop must surface as a non-zero
        // exit). Thrown from this `finally`, that would override the return
        // value. For a supervised auth-required or contention exit that must
        // NOT happen: the exit must stay the sentinel so the GUI prompts for
        // login (87) or offers a take-over (88) rather than treating it as a
        // crash. For every other exit — including clean stop and
        // control-channel loss, whose graceful path exits the process itself —
        // preserve the loud-failure behaviour by rethrowing.
        switch (requestedSupervisedExit) {
          case BridgeSupervisedExitCode.authRequired:
          case BridgeSupervisedExitCode.bridgeContention:
          case BridgeSupervisedExitCode.dataFromNewerVersion:
            Log.w(
              "Shutdown error during a supervised sentinel exit; preserving the sentinel exit code",
              error,
              stackTrace,
            );
          case BridgeSupervisedExitCode.cleanStop:
          case BridgeSupervisedExitCode.controlChannelLost:
          case null:
            rethrow;
        }
      }
    }
  }

  /// Exit code when the shutdown backstop forces the exit. A teardown that had
  /// to be forced did not finish, so without a decided supervised outcome it
  /// reports the runner's generic failure (1), never success.
  @visibleForTesting
  static int resolveBackstopExitCode({required BridgeSupervisedExitCode? requestedExit}) => requestedExit?.code ?? 1;

  @visibleForTesting
  static BridgeSupervisedExitCode resolveSupervisedTokenUnavailableExit({
    required BridgeSupervisedExitCode? requestedExit,
  }) => requestedExit ?? BridgeSupervisedExitCode.authRequired;

  @visibleForTesting
  static bool shouldRunAppOnboarding({
    required bool isSupervised,
    required bool isInteractive,
  }) => !isSupervised && isInteractive;

  static void _presentAppOnboardingPrompt({required Map<String, String> environment}) {
    Console.message("");
    Console.message("Your Sesori bridge is running");
    Console.message("");
    Console.message(
      "Install or open Sesori using the QR code or link below, then sign in with this same account.",
    );
    Console.message("");
    Console.message(AppOnboardingFormatter(out: io.stdout, environment: environment).formatDestination());
    Console.message("");
  }

  static Future<void> _waitForFirstPhoneConnection({
    required Future<void> firstPhoneConnected,
    required Future<void> sessionRun,
    required Map<String, String> environment,
  }) async {
    final indicator = AppConnectionWaitIndicator(
      out: io.stdout,
      environment: environment,
      frameInterval: const Duration(milliseconds: 80),
    );
    var connected = false;
    indicator.start();
    try {
      final outcome = await Future.any<_PhoneConnectionWaitOutcome>([
        sessionRun.then((_) => _PhoneConnectionWaitOutcome.sessionStopped),
        firstPhoneConnected.then((_) => _PhoneConnectionWaitOutcome.connected),
      ]);
      connected = outcome == _PhoneConnectionWaitOutcome.connected;
    } finally {
      indicator.stop(connected: connected);
    }
  }

  /// Whether [url] is an acceptable supervised control-channel endpoint: a
  /// loopback host over ws/wss. The GUI hosts the control channel on loopback,
  /// so anything else is rejected — the bridge fails closed rather than sending
  /// the per-spawn bearer secret to a non-loopback endpoint (defense in depth,
  /// since `--control-url` is GUI-supplied and could be misconfigured/tampered).
  @visibleForTesting
  static bool isLoopbackControlUrl({required Uri url}) {
    if (url.scheme != "ws" && url.scheme != "wss") return false;
    final host = url.host.toLowerCase();
    return host == "127.0.0.1" || host == "localhost" || host == "::1";
  }

  /// Supervised-mode bootstrap: validate the loopback control URL, read the
  /// per-spawn secret off-argv (stdin), arm the parent-loss exit policy (ADR
  /// A9), then connect the GUI's loopback control channel and return the
  /// connected client so the caller can pull the initial access token over it.
  /// Both the client and the loss listener are torn down via the shutdown
  /// coordinator. Only ever called when `--control-url` is set.
  static Future<ControlChannelClient> _connectSupervisedControlChannel({
    required String controlUrl,
    required BridgeShutdownCoordinator shutdownCoordinator,
    required void Function() requestAbnormalExit,
  }) async {
    final url = Uri.parse(controlUrl);
    if (!isLoopbackControlUrl(url: url)) {
      throw StateError(
        "Refusing supervised control URL '$controlUrl': must be a loopback ws/wss endpoint",
      );
    }

    final secret = await ControlSecretApi(input: io.stdin).readSecret();
    final controlChannelClient = ControlChannelClient(url: url, secret: secret);
    shutdownCoordinator.add(disposable: controlChannelClient.dispose);

    // Subscribe the parent-loss policy BEFORE connecting: the first
    // `disconnected` transition must never be missed (reconnect failures don't
    // re-emit it), otherwise a GUI crash during this startup window would leave
    // the ADR A9 grace timer un-armed and the helper running with no parent.
    final lossListener = ControlChannelLossListener(
      connectionState: controlChannelClient.connectionState,
      gracePeriod: const Duration(seconds: 5),
      exitCode: BridgeSupervisedExitCode.controlChannelLost.code,
      // Don't hard-exit straight from the loss timer: that bypasses the ordered
      // plugin stop in the shutdown coordinator and could orphan an owned
      // backend runtime (e.g. OpenCode). Record the abnormal outcome (so the
      // coordinator backstop reports it too if the stop hangs), then shut down
      // gracefully before exiting.
      exitProcess: (code) {
        requestAbnormalExit();
        unawaited(_shutdownThenExit(shutdownCoordinator: shutdownCoordinator, code: code));
      },
    );
    lossListener.start();
    shutdownCoordinator.add(disposable: lossListener.dispose);

    await controlChannelClient.connect();
    return controlChannelClient;
  }

  /// Builds the bridge registration service. Extracted so supervised mode can
  /// construct it early (sharing the control token service as its refresher) to
  /// route the logout command, while standalone builds it after interactive auth
  /// yields its refresher — both from one definition.
  static BridgeRegistrationService _buildRegistrationService({
    required AuthApi authApi,
    required TokenRefresher tokenRefresher,
    required BridgeIdStorage bridgeIdStorage,
    required String machineName,
    required ProcessRunner processRunner,
    required BridgeKind kind,
    required String? hostKeyOverride,
    required BridgeIdentityKeyDelivery identityKeyDelivery,
  }) {
    return BridgeRegistrationService(
      repository: BridgeRegistrationRepository(
        api: authApi,
        machineIdApi: MachineIdApi.forPlatform(
          platform: PlatformOs.fromOperatingSystem(operatingSystem: io.Platform.operatingSystem),
          commandExecutor: ProcessRunnerCommandExecutor(processRunner: processRunner),
        ),
        machineIdOverride: hostKeyOverride,
      ),
      tokenRefresher: tokenRefresher,
      bridgeIdStorage: bridgeIdStorage,
      hostName: machineName,
      platform: BridgeRegistrationService.currentPlatformName(),
      kind: kind,
      identityKeyDelivery: identityKeyDelivery,
    );
  }

  /// Runs the ordered shutdown (stopping the plugin and any owned runtime),
  /// then exits with [code]. Supervised parent-loss, normal GUI `shutdown`, and
  /// GUI logout `unregister_and_exit` all use it. Running the ordered shutdown
  /// first means a hard exit can never orphan the backend process. If the stop
  /// hangs, the coordinator backstop
  /// fires; for the loss path the abnormal code recorded via
  /// `requestAbnormalExit` is reported so a loss is never seen as a clean exit.
  /// The precise exit code the GUI observes is finalized in Phase 2 (PR 2.7).
  static Future<void> _shutdownThenExit({
    required BridgeShutdownCoordinator shutdownCoordinator,
    required int code,
  }) async {
    try {
      await shutdownCoordinator.shutdown();
    } catch (error, stackTrace) {
      Log.w("[control] graceful supervised shutdown failed", error, stackTrace);
    }
    io.exit(code);
  }

  static UpdateLifecycleService _buildUpdateLifecycleService({
    required http.Client httpClient,
    required ProcessRunner processRunner,
    required ManagedRuntimePaths managedRuntimePaths,
    required ReleaseTrack releaseTrack,
    required bool isSupervised,
  }) {
    final messageFormatter = UpdateMessageFormatter(
      outFormatter: UpdateOutputFormatter.forStream(out: io.stdout, environment: io.Platform.environment),
      errFormatter: UpdateOutputFormatter.forStream(out: io.stderr, environment: io.Platform.environment),
    );
    final installRoot = managedRuntimePaths.installRoot;

    // The unattended auto-updater must not hijack the terminal with a
    // spontaneous progress bar, so its download progress is forwarded to a
    // broadcast sink with no listener: events are dropped and nothing is
    // buffered. It lives for the process lifetime (an explicit close is
    // unnecessary for a broadcast controller that retains nothing).
    final progressController = StreamController<DownloadProgress>.broadcast();

    final updater = composeUpdater(
      httpClient: httpClient,
      processRunner: processRunner,
      managedRuntimePaths: managedRuntimePaths,
      releaseTrack: releaseTrack,
      environment: io.Platform.environment,
      progressSink: progressController.sink,
      // The background updater uses the shared, fixed staging paths.
      workspaceLabel: null,
    );

    final updateService = UpdateService(
      releaseRepository: updater.releaseRepository,
      updateInstallService: updater.installService,
      updateApplyService: updater.applyService,
      logRepository: updater.logRepository,
      messageFormatter: messageFormatter,
      installRoot: installRoot,
      executablePath: io.Platform.resolvedExecutable,
      managedExecutablePath: managedRuntimePaths.binaryPath,
      environment: io.Platform.environment,
      isSupervised: isSupervised,
    );

    final reconciliationService = UpdateReconciliationService(
      attemptRepository: updater.attemptRepository,
      logRepository: updater.logRepository,
      installationRepository: updater.installationRepository,
      messageFormatter: messageFormatter,
      updateLock: updater.updateLock,
      currentVersion: bridgeVersion,
      installRoot: installRoot,
    );

    return UpdateLifecycleService(
      updateService: updateService,
      reconciliationService: reconciliationService,
      attemptRepository: updater.attemptRepository,
      currentVersion: SemanticVersion.tryParse(value: bridgeVersion),
    );
  }

  static ProcessUser? _resolveCurrentUser({required Map<String, String> environment}) => ProcessUser.fromRawUser(
    environment["USER"] ?? environment["USERNAME"],
  );

  /// Resolves this bridge's own [ProcessIdentity], degrading to a locally
  /// constructed fallback when the process-table inspection cannot identify it.
  ///
  /// Capturing the live identity is best-effort: it only enriches the owner
  /// session id with the OS-reported start marker.
  ///
  /// Failure handling is platform-specific on purpose:
  ///
  /// - On Windows the inspection shells out to `tasklist`, which can time out
  ///   right after login. Windows identities never carry a start marker, so a
  ///   null-marker fallback is indistinguishable from a real Windows identity
  ///   and is safe for the startup lock. We therefore tolerate inspection
  ///   failures and degrade rather than abort startup.
  /// - On POSIX, `ps` is fast and identities DO carry a start marker. A
  ///   null-marker fallback would poison the startup lock: a later bridge
  ///   inspecting the holder reads the real (non-null) marker, sees the
  ///   mismatch as stale, steals the lock, and starts concurrently. So a POSIX
  ///   inspection error must stay fatal — we never substitute a marker-less
  ///   fallback for a process the OS can actually describe.
  static Future<ProcessIdentity> _resolveCurrentBridgeIdentity({
    required ProcessRepository processRepository,
    required ProcessUser? currentUser,
    required ServerClock serverClock,
    required List<String> cliArgs,
    required bool isWindows,
  }) async {
    try {
      final inspected = await processRepository.inspectProcess(pid: io.pid);
      if (inspected != null) {
        return inspected;
      }
      Log.w("Could not find own process (pid ${io.pid}) in the process table; using fallback identity");
    } on Object catch (error, stackTrace) {
      if (!isWindows) {
        // A marker-less fallback would corrupt the startup lock on POSIX (see
        // method doc), so surface the failure instead of degrading.
        rethrow;
      }
      Log.w("Failed to inspect own process (pid ${io.pid}); using fallback identity", error, stackTrace);
    }
    return _fallbackCurrentBridgeIdentity(
      currentUser: currentUser,
      serverClock: serverClock,
      cliArgs: cliArgs,
    );
  }

  static ProcessIdentity _fallbackCurrentBridgeIdentity({
    required ProcessUser? currentUser,
    required ServerClock serverClock,
    required List<String> cliArgs,
  }) {
    return ProcessIdentity(
      pid: io.pid,
      startMarker: null,
      executablePath: io.Platform.resolvedExecutable,
      commandLine: cliArgs.join(" "),
      ownerUser: currentUser,
      capturedAt: serverClock.now(),
    );
  }

  static String _buildOwnerSessionId({required ProcessIdentity currentBridgeIdentity}) {
    return '${currentBridgeIdentity.pid}:${currentBridgeIdentity.startMarker ?? currentBridgeIdentity.capturedAt.toIso8601String()}';
  }

  /// Describes this bridge machine for the auth-server confirmation page.
  ///
  /// Best-effort: [io.Platform.localHostname] is virtually always present, but
  /// we fall back to a constant so the server's required, non-empty `name` is
  /// always satisfied, and clamp to the 120-char server limit. The cosmetic OS
  /// version is omitted when it can't be derived.
  static AuthClientType _bridgeClientType() =>
      switch (PlatformOs.fromOperatingSystem(operatingSystem: io.Platform.operatingSystem)) {
        PlatformOs.macos => AuthClientType.bridgeMacos,
        PlatformOs.windows => AuthClientType.bridgeWindows,
        PlatformOs.linux => AuthClientType.bridgeLinux,
      };

  static DeviceInfo _bridgeDeviceInfo({
    required AuthClientType clientType,
    required String machineName,
  }) {
    return const AuthDeviceInfoBuilder().build(
      clientType: clientType,
      detectedName: machineName,
      osVersion: HostIdentityProvider(machineName: machineName).osVersion(),
      appVersion: bridgeVersion,
    );
  }

  /// `Platform.localHostname` can throw (e.g. `SocketException` when hostname
  /// resolution fails in restricted/containerized environments). Machine
  /// identity is best-effort, so degrade to an empty name and let callers fall
  /// back.
  static String _localHostname() {
    try {
      return io.Platform.localHostname;
    } on Object catch (error) {
      Log.w("Failed to read localHostname for the device descriptor", error);
      return "";
    }
  }

  /// Resolves the stable machine name used for OAuth and bridge registration.
  ///
  /// macOS can temporarily make `gethostname()` equal a DHCP-assigned IP when
  /// its explicit `HostName` is unset. `LocalHostName` is the stable Bonjour
  /// machine identity and does not change with the active network. Other
  /// platforms retain Dart's `gethostname()` value.
  @visibleForTesting
  static Future<String> resolveLocalMachineName({
    required bool isMacOS,
    required ProcessRunner processRunner,
    required String localHostname,
  }) async {
    if (!isMacOS) return localHostname;

    try {
      final result = await processRunner.run(
        executable: "/usr/sbin/scutil",
        arguments: const ["--get", "LocalHostName"],
        timeout: const Duration(seconds: 2),
        workingDirectory: null,
        environment: null,
      );
      final stableName = result.stdout.toString().trim();
      if (result.exitCode == 0 && stableName.isNotEmpty) return stableName;
      final stderr = result.stderr.toString().trim();
      Log.w(
        "Failed to read macOS LocalHostName (exit code ${result.exitCode}); using fallback hostname",
        stderr.isEmpty ? null : stderr,
      );
    } on Object catch (error, stackTrace) {
      Log.w(
        "Failed to read macOS LocalHostName; using fallback hostname",
        error,
        stackTrace,
      );
    }

    final fallback = localHostname.trim();
    if (io.InternetAddress.tryParse(fallback) == null) return fallback;
    Log.w("Replacing numeric macOS fallback hostname with the generic bridge name");
    return BridgeRegistrationService.fallbackName;
  }
}

/// Disposes the updater in the signal phase, as shutdown begins: a cycle still
/// downloading then stops before it swaps, and a swap already running finishes
/// beside the other signal actions, inside the existing backstop.
@visibleForTesting
void registerUpdaterShutdown({
  required BridgeShutdownCoordinator coordinator,
  required Future<void> Function() dispose,
}) => coordinator.addPhase(phase: BridgeShutdownPhase.signal, action: dispose);
