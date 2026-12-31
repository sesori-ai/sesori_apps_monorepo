// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:device_info_plus/device_info_plus.dart' as _i833;
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    as _i163;
import 'package:get_it/get_it.dart' as _i174;
import 'package:http/http.dart' as _i519;
import 'package:injectable/injectable.dart' as _i526;
import 'package:sesori_dart_core/sesori_dart_core.dart' as _i948;
import 'package:sesori_desktop/core/di/register_module.dart' as _i893;
import 'package:sesori_desktop/core/platform/channel_voice_mode_config_source.dart'
    as _i456;
import 'package:sesori_desktop/core/platform/desktop_active_bridge_locality.dart'
    as _i202;
import 'package:sesori_desktop/core/platform/desktop_analytics_client.dart'
    as _i221;
import 'package:sesori_desktop/core/platform/desktop_bridge_executable_path_resolver.dart'
    as _i964;
import 'package:sesori_desktop/core/platform/desktop_composer_file_picker.dart'
    as _i262;
import 'package:sesori_desktop/core/platform/desktop_crashlytics_sdk.dart'
    as _i533;
import 'package:sesori_desktop/core/platform/desktop_failure_reporter.dart'
    as _i227;
import 'package:sesori_desktop/core/platform/desktop_file_clipboard.dart'
    as _i683;
import 'package:sesori_desktop/core/platform/desktop_file_image_saver.dart'
    as _i524;
import 'package:sesori_desktop/core/platform/desktop_file_revealer.dart'
    as _i479;
import 'package:sesori_desktop/core/platform/desktop_file_save_client.dart'
    as _i880;
import 'package:sesori_desktop/core/platform/desktop_firebase_analytics.dart'
    as _i286;
import 'package:sesori_desktop/core/platform/desktop_firebase_sdk.dart'
    as _i644;
import 'package:sesori_desktop/core/platform/desktop_free_disk_space.dart'
    as _i1065;
import 'package:sesori_desktop/core/platform/desktop_installed_app_build_source.dart'
    as _i1050;
import 'package:sesori_desktop/core/platform/desktop_lifecycle_observer.dart'
    as _i670;
import 'package:sesori_desktop/core/platform/desktop_local_notification_client.dart'
    as _i500;
import 'package:sesori_desktop/core/platform/desktop_oauth_device_descriptor_provider.dart'
    as _i20;
import 'package:sesori_desktop/core/platform/desktop_persistence_directory.dart'
    as _i824;
import 'package:sesori_desktop/core/platform/desktop_plugin_authentication_browser.dart'
    as _i916;
import 'package:sesori_desktop/core/platform/desktop_route_source.dart'
    as _i911;
import 'package:sesori_desktop/core/platform/desktop_url_launcher.dart'
    as _i137;
import 'package:sesori_desktop/core/platform/desktop_video_playback.dart'
    as _i378;
import 'package:sesori_desktop/core/platform/flutter_desktop_application_support_directory.dart'
    as _i11;
import 'package:sesori_desktop/core/platform/flutter_system_tray.dart' as _i81;
import 'package:sesori_desktop/core/platform/flutter_window_host.dart' as _i789;
import 'package:sesori_desktop/core/platform/io_bridge_process_environment.dart'
    as _i906;
import 'package:sesori_desktop/core/platform/io_desktop_application_terminator.dart'
    as _i665;
import 'package:sesori_desktop/core/platform/io_file_access_permission.dart'
    as _i300;
import 'package:sesori_desktop/core/platform/io_installed_desktop_bundle_source.dart'
    as _i696;
import 'package:sesori_desktop/core/platform/io_launch_at_login.dart' as _i122;
import 'package:sesori_desktop/core/platform/method_channel_desktop_app_menu.dart'
    as _i671;
import 'package:sesori_desktop/core/platform/method_channel_sparkle_update_engine.dart'
    as _i760;
import 'package:sesori_desktop/core/platform/no_op_attribution_claim_storage.dart'
    as _i804;
import 'package:sesori_desktop/core/platform/no_op_attribution_client.dart'
    as _i91;
import 'package:sesori_desktop/core/platform/no_op_founder_call_config_source.dart'
    as _i1005;
import 'package:sesori_desktop/core/platform/unsupported_on_device_speech_source.dart'
    as _i567;
import 'package:sesori_desktop_core/sesori_desktop_core.dart' as _i316;
import 'package:sesori_persistence/sesori_persistence.dart' as _i903;
import 'package:sesori_shared/sesori_shared.dart' as _i553;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    gh.lazySingleton<_i519.Client>(() => registerModule.httpClient);
    gh.lazySingleton<_i833.DeviceInfoPlugin>(
      () => registerModule.deviceInfoPlugin,
    );
    gh.lazySingleton<_i163.FlutterLocalNotificationsPlugin>(
      () => registerModule.flutterLocalNotificationsPlugin,
    );
    gh.lazySingleton<_i644.DesktopFirebaseSdk>(
      () => registerModule.desktopFirebaseSdk,
    );
    gh.lazySingleton<_i533.DesktopCrashlyticsSdk>(
      () => registerModule.desktopCrashlyticsSdk,
    );
    gh.lazySingleton<_i553.RelayCryptoService>(
      () => registerModule.relayCryptoService,
    );
    gh.lazySingleton<_i948.ApplicationCacheDirectoryProvider>(
      () => registerModule.applicationCacheDirectoryProvider,
    );
    gh.lazySingleton<_i948.DeviceLanguages>(
      () => registerModule.deviceLanguages,
    );
    gh.lazySingleton<_i948.TemporaryDirectoryProvider>(
      () => registerModule.temporaryDirectoryProvider,
    );
    gh.lazySingleton<_i948.ImageClipboard>(() => registerModule.imageClipboard);
    gh.lazySingleton<_i948.ImageSharer>(() => registerModule.imageSharer);
    gh.lazySingleton<_i948.FeedbackPromptConfigSource>(
      () => registerModule.feedbackPromptConfigSource,
    );
    gh.lazySingleton<_i880.DesktopFileSaveClient>(
      () => _i880.DesktopFileSaveClient(),
    );
    gh.lazySingleton<_i948.FileRevealer>(() => _i479.DesktopFileRevealer());
    gh.lazySingleton<_i948.OnDeviceSpeechSource>(
      () => _i567.UnsupportedOnDeviceSpeechSource(),
    );
    gh.lazySingleton<_i316.DesktopAppMenu>(
      () => _i671.MethodChannelDesktopAppMenu(),
    );
    gh.lazySingleton<_i316.DesktopApplicationSupportDirectory>(
      () => _i11.FlutterDesktopApplicationSupportDirectory(),
    );
    gh.lazySingleton<_i948.OAuthDeviceDescriptorProvider>(
      () => _i20.DesktopOAuthDeviceDescriptorProvider(
        gh<_i833.DeviceInfoPlugin>(),
      ),
    );
    gh.singleton<_i948.LifecycleSource>(() => _i670.DesktopLifecycleObserver());
    gh.lazySingleton<_i948.VideoPlayback>(
      () => const _i378.DesktopVideoPlayback(),
    );
    gh.lazySingleton<_i948.FreeDiskSpace>(
      () => const _i1065.DesktopFreeDiskSpace(),
    );
    gh.lazySingleton<_i316.LaunchAtLogin>(() => _i122.IoLaunchAtLogin());
    gh.lazySingleton<_i316.SystemTray>(
      () => _i81.FlutterSystemTray(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i286.DesktopFirebaseAnalytics>(
      () => _i286.DesktopFirebaseAnalytics(
        sdk: gh<_i644.DesktopFirebaseSdk>(),
        capability: gh<_i948.AnalyticsRuntimeCapability>(),
      ),
    );
    gh.lazySingleton<_i948.FounderCallConfigSource>(
      () => _i1005.NoOpFounderCallConfigSource(),
    );
    gh.lazySingleton<_i316.DesktopApplicationTerminator>(
      () => _i665.IoDesktopApplicationTerminator(),
    );
    gh.lazySingleton<_i948.AttributionClient>(
      () => _i91.NoOpAttributionClient(),
    );
    gh.lazySingleton<_i903.MasterKeyStore>(
      () => registerModule.masterKeyStore(scope: gh<_i903.PersistenceScope>()),
    );
    gh.lazySingleton<_i948.FileClipboard>(() => _i683.DesktopFileClipboard());
    gh.lazySingleton<_i948.InstalledAppBuildSource>(
      () => _i1050.DesktopInstalledAppBuildSource(),
    );
    gh.lazySingleton<_i948.ActiveBridgeLocality>(
      () => _i202.DesktopActiveBridgeLocality(
        statusTracker: gh<_i316.BridgeStatusTracker>(),
      ),
    );
    gh.lazySingleton<_i227.DesktopFailureReporter>(
      () => _i227.DesktopFailureReporter(
        crashlytics: gh<_i533.DesktopCrashlyticsSdk>(),
      ),
    );
    gh.lazySingleton<_i948.UrlLauncher>(() => _i137.DesktopUrlLauncher());
    gh.lazySingleton<_i316.SparkleUpdateEngine>(
      () => _i760.MethodChannelSparkleUpdateEngine(),
    );
    gh.lazySingleton<_i948.ComposerFilePicker>(
      () => _i262.DesktopComposerFilePicker(),
    );
    gh.lazySingleton<_i948.LocalNotificationClient>(
      () => _i500.DesktopLocalNotificationClient(
        plugin: gh<_i163.FlutterLocalNotificationsPlugin>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i316.BridgeProcessEnvironment>(
      () => _i906.IoBridgeProcessEnvironment(),
    );
    gh.lazySingleton<_i316.FileAccessPermission>(
      () => _i300.IoFileAccessPermission(urlLauncher: gh<_i948.UrlLauncher>()),
    );
    gh.lazySingleton<_i316.WindowHost>(
      () => _i789.FlutterWindowHost(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i316.InstalledDesktopBundleSource>(
      () => _i696.IoInstalledDesktopBundleSource(),
    );
    gh.singleton<_i948.RouteSource>(() => _i911.DesktopRouteSource());
    gh.lazySingleton<_i948.AttributionClaimStorage>(
      () => _i804.NoOpAttributionClaimStorage(),
    );
    gh.lazySingleton<_i948.ImageSaver>(
      () => _i524.DesktopFileImageSaver(
        fileSaveClient: gh<_i880.DesktopFileSaveClient>(),
      ),
    );
    gh.lazySingleton<_i903.PersistenceDirectory>(
      () => _i824.DesktopPersistenceDirectory(
        directories: gh<_i316.DesktopApplicationSupportDirectory>(),
      ),
    );
    gh.lazySingleton<_i948.VoiceCapture>(
      () => registerModule.voiceCapture(
        temporaryDirectoryClient: gh<_i948.TemporaryDirectoryClient>(),
      ),
    );
    gh.lazySingleton<_i221.DesktopAnalyticsClient>(
      () => _i221.DesktopAnalyticsClient(
        firebaseAnalytics: gh<_i286.DesktopFirebaseAnalytics>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i948.VoiceModeConfigSource>(
      () => _i456.ChannelVoiceModeConfigSource(
        bundleSource: gh<_i316.InstalledDesktopBundleSource>(),
      ),
    );
    gh.lazySingleton<_i316.BridgeExecutablePathResolver>(
      () => _i964.DesktopBridgeExecutablePathResolver(
        bundleSource: gh<_i316.InstalledDesktopBundleSource>(),
      ),
    );
    gh.lazySingleton<_i948.AnalyticsClient>(
      () => registerModule.analyticsClient(
        client: gh<_i221.DesktopAnalyticsClient>(),
      ),
    );
    gh.lazySingleton<_i316.DesktopProductEventSource>(
      () => registerModule.desktopProductEventSource(
        client: gh<_i221.DesktopAnalyticsClient>(),
      ),
    );
    gh.lazySingleton<_i948.NotificationCanceller>(
      () => registerModule.notificationCanceller(
        client: gh<_i948.LocalNotificationClient>(),
      ),
    );
    gh.lazySingleton<_i553.FailureReporter>(
      () => registerModule.failureReporter(
        reporter: gh<_i227.DesktopFailureReporter>(),
      ),
    );
    gh.lazySingleton<_i948.PluginAuthenticationBrowser>(
      () => _i916.DesktopPluginAuthenticationBrowser(
        urlLauncher: gh<_i948.UrlLauncher>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i893.RegisterModule {}
