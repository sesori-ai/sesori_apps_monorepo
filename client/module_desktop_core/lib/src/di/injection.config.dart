// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:http/http.dart' as _i519;
import 'package:injectable/injectable.dart' as _i526;
import 'package:sesori_dart_core/logging.dart' as _i798;
import 'package:sesori_dart_core/sesori_dart_core.dart' as _i948;
import 'package:sesori_desktop_core/src/api/app_log_storage.dart' as _i1024;
import 'package:sesori_desktop_core/src/api/bridge_crash_record_api.dart'
    as _i468;
import 'package:sesori_desktop_core/src/api/bridge_id_storage.dart' as _i73;
import 'package:sesori_desktop_core/src/api/bridge_process_api.dart' as _i874;
import 'package:sesori_desktop_core/src/api/bridge_process_log_storage.dart'
    as _i570;
import 'package:sesori_desktop_core/src/api/control_channel_api.dart' as _i639;
import 'package:sesori_desktop_core/src/api/desktop_instance_api.dart' as _i828;
import 'package:sesori_desktop_core/src/api/desktop_instance_storage.dart'
    as _i155;
import 'package:sesori_desktop_core/src/api/desktop_relaunch_api.dart' as _i67;
import 'package:sesori_desktop_core/src/api/desktop_update_feed_api.dart'
    as _i414;
import 'package:sesori_desktop_core/src/api/velopack_update_api.dart' as _i862;
import 'package:sesori_desktop_core/src/control/control_message_dispatcher.dart'
    as _i21;
import 'package:sesori_desktop_core/src/control/desktop_update_availability_notifier.dart'
    as _i653;
import 'package:sesori_desktop_core/src/foundation/control_channel_server.dart'
    as _i464;
import 'package:sesori_desktop_core/src/foundation/platform/bridge_executable_path_resolver.dart'
    as _i962;
import 'package:sesori_desktop_core/src/foundation/platform/bridge_process_environment.dart'
    as _i961;
import 'package:sesori_desktop_core/src/foundation/platform/desktop_application_support_directory.dart'
    as _i695;
import 'package:sesori_desktop_core/src/foundation/platform/desktop_application_terminator.dart'
    as _i746;
import 'package:sesori_desktop_core/src/foundation/platform/desktop_product_event_source.dart'
    as _i781;
import 'package:sesori_desktop_core/src/foundation/platform/installed_desktop_bundle_source.dart'
    as _i234;
import 'package:sesori_desktop_core/src/foundation/platform/launch_at_login.dart'
    as _i589;
import 'package:sesori_desktop_core/src/foundation/platform/sparkle_update_engine.dart'
    as _i1069;
import 'package:sesori_desktop_core/src/foundation/platform/window_host.dart'
    as _i732;
import 'package:sesori_desktop_core/src/orchestration/desktop_bridge_crash_report_orchestrator.dart'
    as _i932;
import 'package:sesori_desktop_core/src/orchestration/desktop_bridge_takeover_orchestrator.dart'
    as _i850;
import 'package:sesori_desktop_core/src/orchestration/desktop_computer_target_orchestrator.dart'
    as _i945;
import 'package:sesori_desktop_core/src/orchestration/desktop_exit_orchestrator.dart'
    as _i240;
import 'package:sesori_desktop_core/src/orchestration/desktop_logout_orchestrator.dart'
    as _i165;
import 'package:sesori_desktop_core/src/orchestration/desktop_refused_connection_orchestrator.dart'
    as _i758;
import 'package:sesori_desktop_core/src/orchestration/desktop_startup_orchestrator.dart'
    as _i455;
import 'package:sesori_desktop_core/src/repositories/bridge_crash_record_repository.dart'
    as _i510;
import 'package:sesori_desktop_core/src/repositories/bridge_process_log_repository.dart'
    as _i1072;
import 'package:sesori_desktop_core/src/repositories/bridge_process_repository.dart'
    as _i209;
import 'package:sesori_desktop_core/src/repositories/control_command_repository.dart'
    as _i171;
import 'package:sesori_desktop_core/src/repositories/desktop_instance_repository.dart'
    as _i210;
import 'package:sesori_desktop_core/src/repositories/desktop_update_feed_validator.dart'
    as _i265;
import 'package:sesori_desktop_core/src/repositories/desktop_update_repository.dart'
    as _i737;
import 'package:sesori_desktop_core/src/services/bridge_crash_report_service.dart'
    as _i499;
import 'package:sesori_desktop_core/src/services/bridge_process_service.dart'
    as _i765;
import 'package:sesori_desktop_core/src/services/control_command_service.dart'
    as _i175;
import 'package:sesori_desktop_core/src/services/desktop_attention_service.dart'
    as _i404;
import 'package:sesori_desktop_core/src/services/desktop_instance_service.dart'
    as _i494;
import 'package:sesori_desktop_core/src/services/desktop_product_analytics_delivery_service.dart'
    as _i1045;
import 'package:sesori_desktop_core/src/services/desktop_relay_connection_service.dart'
    as _i314;
import 'package:sesori_desktop_core/src/services/desktop_restart_impact_service.dart'
    as _i19;
import 'package:sesori_desktop_core/src/services/desktop_update_service.dart'
    as _i407;
import 'package:sesori_desktop_core/src/services/hosted_bridge_identity_key_service.dart'
    as _i969;
import 'package:sesori_desktop_core/src/services/window_bounds_service.dart'
    as _i68;
import 'package:sesori_desktop_core/src/trackers/bridge_process_log_tracker.dart'
    as _i866;
import 'package:sesori_desktop_core/src/trackers/bridge_prompt_tracker.dart'
    as _i686;
import 'package:sesori_desktop_core/src/trackers/bridge_status_tracker.dart'
    as _i227;
import 'package:sesori_desktop_core/src/trackers/desktop_logout_tracker.dart'
    as _i786;
import 'package:sesori_shared/sesori_shared.dart' as _i553;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.lazySingleton<_i468.BridgeCrashRecordApi>(
      () => _i468.BridgeCrashRecordApi(),
    );
    gh.lazySingleton<_i67.DesktopRelaunchApi>(() => _i67.DesktopRelaunchApi());
    gh.lazySingleton<_i464.ControlChannelServer>(
      () => _i464.ControlChannelServer(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i265.DesktopUpdateFeedValidator>(
      () => _i265.DesktopUpdateFeedValidator(),
    );
    gh.lazySingleton<_i686.BridgePromptTracker>(
      () => _i686.BridgePromptTracker(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i786.DesktopLogoutTracker>(
      () => _i786.DesktopLogoutTracker(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i798.LogSink>(
      () => _i1024.AppLogStorage(
        applicationSupportDirectory:
            gh<_i695.DesktopApplicationSupportDirectory>(),
      ),
    );
    gh.lazySingleton<_i874.BridgeProcessApi>(
      () => _i874.BridgeProcessApi(
        processEnvironment: gh<_i961.BridgeProcessEnvironment>(),
      ),
    );
    gh.lazySingleton<_i414.DesktopUpdateFeedApi>(
      () => _i414.DesktopUpdateFeedApi(
        client: gh<_i519.Client>(),
        bundleSource: gh<_i234.InstalledDesktopBundleSource>(),
      ),
    );
    gh.lazySingleton<_i73.BridgeIdStorage>(
      () => _i73.BridgeIdStorage(
        applicationSupportDirectory:
            gh<_i695.DesktopApplicationSupportDirectory>(),
      ),
    );
    gh.lazySingleton<_i570.BridgeProcessLogStorage>(
      () => _i570.BridgeProcessLogStorage(
        applicationSupportDirectory:
            gh<_i695.DesktopApplicationSupportDirectory>(),
      ),
    );
    gh.lazySingleton<_i828.DesktopInstanceApi>(
      () => _i828.DesktopInstanceApi(
        applicationSupportDirectory:
            gh<_i695.DesktopApplicationSupportDirectory>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i155.DesktopInstanceStorage>(
      () => _i155.DesktopInstanceStorage(
        applicationSupportDirectory:
            gh<_i695.DesktopApplicationSupportDirectory>(),
      ),
    );
    gh.lazySingleton<_i969.HostedBridgeIdentityKeyService>(
      () => _i969.HostedBridgeIdentityKeyService(
        bridgeRepository: gh<_i948.BridgeRepository>(),
        registrar: gh<_i948.BridgeIdentityKeyRegistrar>(),
      ),
    );
    gh.lazySingleton<_i227.BridgeStatusTracker>(
      () => _i227.BridgeStatusTracker(
        bridgeIdStorage: gh<_i73.BridgeIdStorage>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i314.DesktopRelayConnectionService>(
      () => _i314.DesktopRelayConnectionService(
        authSession: gh<_i948.AuthSession>(),
        connectionService: gh<_i948.ConnectionService>(),
        statusTracker: gh<_i227.BridgeStatusTracker>(),
      ),
    );
    gh.lazySingleton<_i510.BridgeCrashRecordRepository>(
      () => _i510.BridgeCrashRecordRepository(
        api: gh<_i468.BridgeCrashRecordApi>(),
      ),
    );
    gh.lazySingleton<_i639.ControlChannelApi>(
      () => _i639.ControlChannelApi(server: gh<_i464.ControlChannelServer>()),
    );
    gh.lazySingleton<_i945.DesktopComputerTargetOrchestrator>(
      () => _i945.DesktopComputerTargetOrchestrator(
        statusTracker: gh<_i227.BridgeStatusTracker>(),
        selectedComputerService: gh<_i948.SelectedComputerService>(),
        computerSwitchDispatcher: gh<_i948.ComputerSwitchDispatcher>(),
        authSession: gh<_i948.AuthSession>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i209.BridgeProcessRepository>(
      () => _i209.BridgeProcessRepository(
        processApi: gh<_i874.BridgeProcessApi>(),
        controlChannelServer: gh<_i464.ControlChannelServer>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i862.VelopackUpdateApi>(
      () => _i862.VelopackUpdateApi(
        bundleSource: gh<_i234.InstalledDesktopBundleSource>(),
        applicationSupportDirectory:
            gh<_i695.DesktopApplicationSupportDirectory>(),
      ),
    );
    gh.lazySingleton<_i1045.DesktopProductAnalyticsDeliveryService>(
      () => _i1045.DesktopProductAnalyticsDeliveryService(
        eventSource: gh<_i781.DesktopProductEventSource>(),
        repository: gh<_i948.ProductAnalyticsEventRepository>(),
        authSession: gh<_i948.AuthSession>(),
        bundleSource: gh<_i234.InstalledDesktopBundleSource>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i210.DesktopInstanceRepository>(
      () => _i210.DesktopInstanceRepository(
        api: gh<_i828.DesktopInstanceApi>(),
        storage: gh<_i155.DesktopInstanceStorage>(),
      ),
    );
    gh.lazySingleton<_i404.DesktopAttentionService>(
      () => _i404.DesktopAttentionService(
        connectionService: gh<_i948.ConnectionService>(),
        sessionRepository: gh<_i948.SessionRepository>(),
        localNotificationClient: gh<_i948.LocalNotificationClient>(),
        windowHost: gh<_i732.WindowHost>(),
        desktopInstanceRepository: gh<_i210.DesktopInstanceRepository>(),
        authSession: gh<_i948.AuthSession>(),
        routeDispatcher: gh<_i948.RouteDispatcher>(),
        routeSource: gh<_i948.RouteSource>(),
        chatService: gh<_i948.SesoriChatService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i171.ControlCommandRepository>(
      () => _i171.ControlCommandRepository(api: gh<_i639.ControlChannelApi>()),
    );
    gh.lazySingleton<_i1072.BridgeProcessLogRepository>(
      () => _i1072.BridgeProcessLogRepository(
        storage: gh<_i570.BridgeProcessLogStorage>(),
      ),
    );
    gh.lazySingleton<_i866.BridgeProcessLogTracker>(
      () => _i866.BridgeProcessLogTracker(
        storage: gh<_i570.BridgeProcessLogStorage>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i494.DesktopInstanceService>(
      () => _i494.DesktopInstanceService(
        repository: gh<_i210.DesktopInstanceRepository>(),
      ),
    );
    gh.lazySingleton<_i737.DesktopUpdateRepository>(
      () => _i737.DesktopUpdateRepository(
        bundleSource: gh<_i234.InstalledDesktopBundleSource>(),
        relaunchApi: gh<_i67.DesktopRelaunchApi>(),
        feedApi: gh<_i414.DesktopUpdateFeedApi>(),
        feedValidator: gh<_i265.DesktopUpdateFeedValidator>(),
        velopackApi: gh<_i862.VelopackUpdateApi>(),
        sparkleEngine: gh<_i1069.SparkleUpdateEngine>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i68.WindowBoundsService>(
      () => _i68.WindowBoundsService(
        windowHost: gh<_i732.WindowHost>(),
        repository: gh<_i210.DesktopInstanceRepository>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i407.DesktopUpdateService>(
      () => _i407.DesktopUpdateService(
        updateRepository: gh<_i737.DesktopUpdateRepository>(),
        instanceRepository: gh<_i210.DesktopInstanceRepository>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i499.BridgeCrashReportService>(
      () => _i499.BridgeCrashReportService(
        repository: gh<_i510.BridgeCrashRecordRepository>(),
        failureReporter: gh<_i553.FailureReporter>(),
      ),
    );
    gh.lazySingleton<_i175.ControlCommandService>(
      () => _i175.ControlCommandService(
        repository: gh<_i171.ControlCommandRepository>(),
        promptTracker: gh<_i686.BridgePromptTracker>(),
      ),
    );
    gh.lazySingleton<_i765.BridgeProcessService>(
      () => _i765.BridgeProcessService(
        repository: gh<_i209.BridgeProcessRepository>(),
        logTracker: gh<_i866.BridgeProcessLogTracker>(),
        statusTracker: gh<_i227.BridgeStatusTracker>(),
        controlChannelServer: gh<_i464.ControlChannelServer>(),
        authSession: gh<_i948.AuthSession>(),
        executablePathResolver: gh<_i962.BridgeExecutablePathResolver>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i19.DesktopRestartImpactService>(
      () => _i19.DesktopRestartImpactService(
        controlCommands: gh<_i171.ControlCommandRepository>(),
        drafts: gh<_i948.ComposerDraftRepository>(),
      ),
    );
    gh.lazySingleton<_i165.DesktopLogoutOrchestrator>(
      () => _i165.DesktopLogoutOrchestrator(
        processService: gh<_i765.BridgeProcessService>(),
        controlCommandService: gh<_i175.ControlCommandService>(),
        instanceService: gh<_i494.DesktopInstanceService>(),
        bridgeRepository: gh<_i948.BridgeRepository>(),
        statusTracker: gh<_i227.BridgeStatusTracker>(),
        logoutTracker: gh<_i786.DesktopLogoutTracker>(),
        productAnalyticsService: gh<_i948.ProductAnalyticsService>(),
        attentionService: gh<_i404.DesktopAttentionService>(),
        authSession: gh<_i948.AuthSession>(),
      ),
    );
    gh.lazySingleton<_i240.DesktopExitOrchestrator>(
      () => _i240.DesktopExitOrchestrator(
        processService: gh<_i765.BridgeProcessService>(),
        updateService: gh<_i407.DesktopUpdateService>(),
      ),
    );
    gh.lazySingleton<_i653.DesktopUpdateAvailabilityNotifier>(
      () => _i653.DesktopUpdateAvailabilityNotifier(
        server: gh<_i464.ControlChannelServer>(),
        updateService: gh<_i407.DesktopUpdateService>(),
        repository: gh<_i171.ControlCommandRepository>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i21.ControlMessageDispatcher>(
      () => _i21.ControlMessageDispatcher(
        server: gh<_i464.ControlChannelServer>(),
        tokenProvider: gh<_i948.AuthTokenProvider>(),
        authSession: gh<_i948.AuthSession>(),
        statusTracker: gh<_i227.BridgeStatusTracker>(),
        promptTracker: gh<_i686.BridgePromptTracker>(),
        updateService: gh<_i407.DesktopUpdateService>(),
        controlCommands: gh<_i171.ControlCommandRepository>(),
        identityKeyService: gh<_i969.HostedBridgeIdentityKeyService>(),
        restartImpactService: gh<_i19.DesktopRestartImpactService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i758.DesktopRefusedConnectionOrchestrator>(
      () => _i758.DesktopRefusedConnectionOrchestrator(
        processService: gh<_i765.BridgeProcessService>(),
        relayConnectionService: gh<_i314.DesktopRelayConnectionService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i455.DesktopStartupOrchestrator>(
      () => _i455.DesktopStartupOrchestrator(
        instanceService: gh<_i494.DesktopInstanceService>(),
        processService: gh<_i765.BridgeProcessService>(),
        applicationTerminator: gh<_i746.DesktopApplicationTerminator>(),
        windowBoundsService: gh<_i68.WindowBoundsService>(),
        authSession: gh<_i948.AuthSession>(),
        launchAtLogin: gh<_i589.LaunchAtLogin>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i932.DesktopBridgeCrashReportOrchestrator>(
      () => _i932.DesktopBridgeCrashReportOrchestrator(
        processService: gh<_i765.BridgeProcessService>(),
        crashReportService: gh<_i499.BridgeCrashReportService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i850.DesktopBridgeTakeoverOrchestrator>(
      () => _i850.DesktopBridgeTakeoverOrchestrator(
        processService: gh<_i765.BridgeProcessService>(),
        controlCommandService: gh<_i175.ControlCommandService>(),
        instanceService: gh<_i494.DesktopInstanceService>(),
        promptTracker: gh<_i686.BridgePromptTracker>(),
        statusTracker: gh<_i227.BridgeStatusTracker>(),
        logoutTracker: gh<_i786.DesktopLogoutTracker>(),
      ),
      dispose: (i) => i.dispose(),
    );
    return this;
  }
}
