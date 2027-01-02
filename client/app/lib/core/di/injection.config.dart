// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:device_info_plus/device_info_plus.dart' as _i833;
import 'package:firebase_analytics/firebase_analytics.dart' as _i398;
import 'package:firebase_app_installations/firebase_app_installations.dart'
    as _i22;
import 'package:firebase_core/firebase_core.dart' as _i982;
import 'package:firebase_crashlytics/firebase_crashlytics.dart' as _i141;
import 'package:firebase_messaging/firebase_messaging.dart' as _i892;
import 'package:firebase_remote_config/firebase_remote_config.dart' as _i627;
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    as _i163;
import 'package:get_it/get_it.dart' as _i174;
import 'package:http/http.dart' as _i519;
import 'package:image_picker/image_picker.dart' as _i183;
import 'package:injectable/injectable.dart' as _i526;
import 'package:sesori_dart_core/sesori_dart_core.dart' as _i948;
import 'package:sesori_mobile/capabilities/voice/recorder_prewarm_client.dart'
    as _i361;
import 'package:sesori_mobile/core/di/firebase_register_module.dart' as _i677;
import 'package:sesori_mobile/core/di/register_module.dart' as _i124;
import 'package:sesori_mobile/core/platform/android_notification_group_client.dart'
    as _i722;
import 'package:sesori_mobile/core/platform/app_lifecycle_observer.dart'
    as _i875;
import 'package:sesori_mobile/core/platform/app_settings_client.dart' as _i273;
import 'package:sesori_mobile/core/platform/application_support_directory_client.dart'
    as _i441;
import 'package:sesori_mobile/core/platform/channel_free_disk_space.dart'
    as _i299;
import 'package:sesori_mobile/core/platform/channel_on_device_speech_source.dart'
    as _i140;
import 'package:sesori_mobile/core/platform/crashlytics_failure_reporter.dart'
    as _i534;
import 'package:sesori_mobile/core/platform/document_picker_client.dart'
    as _i383;
import 'package:sesori_mobile/core/platform/file_attribution_claim_storage.dart'
    as _i968;
import 'package:sesori_mobile/core/platform/firebase/firebase_messaging_static_adapter.dart'
    as _i178;
import 'package:sesori_mobile/core/platform/firebase/no_op_analytics_client.dart'
    as _i901;
import 'package:sesori_mobile/core/platform/firebase/no_op_analytics_release_cutoff_source.dart'
    as _i1005;
import 'package:sesori_mobile/core/platform/firebase/no_op_failure_reporter.dart'
    as _i52;
import 'package:sesori_mobile/core/platform/firebase/no_op_founder_call_config_source.dart'
    as _i367;
import 'package:sesori_mobile/core/platform/firebase/no_op_push_messaging_source.dart'
    as _i483;
import 'package:sesori_mobile/core/platform/firebase/no_op_voice_mode_config_source.dart'
    as _i245;
import 'package:sesori_mobile/core/platform/firebase_analytics_client.dart'
    as _i326;
import 'package:sesori_mobile/core/platform/firebase_analytics_release_cutoff_source.dart'
    as _i425;
import 'package:sesori_mobile/core/platform/firebase_analytics_startup.dart'
    as _i950;
import 'package:sesori_mobile/core/platform/firebase_feedback_prompt_config_source.dart'
    as _i260;
import 'package:sesori_mobile/core/platform/firebase_founder_call_config_source.dart'
    as _i680;
import 'package:sesori_mobile/core/platform/firebase_push_messaging_source.dart'
    as _i1043;
import 'package:sesori_mobile/core/platform/firebase_remote_config_client.dart'
    as _i617;
import 'package:sesori_mobile/core/platform/firebase_voice_mode_config_source.dart'
    as _i880;
import 'package:sesori_mobile/core/platform/flutter_app_review_client.dart'
    as _i291;
import 'package:sesori_mobile/core/platform/flutter_composer_file_picker.dart'
    as _i216;
import 'package:sesori_mobile/core/platform/flutter_local_notification_client.dart'
    as _i636;
import 'package:sesori_mobile/core/platform/flutter_oauth_device_descriptor_provider.dart'
    as _i363;
import 'package:sesori_mobile/core/platform/flutter_persistence_directory.dart'
    as _i512;
import 'package:sesori_mobile/core/platform/flutter_plugin_authentication_browser.dart'
    as _i987;
import 'package:sesori_mobile/core/platform/flutter_system_settings_opener.dart'
    as _i1042;
import 'package:sesori_mobile/core/platform/flutter_url_launcher.dart' as _i10;
import 'package:sesori_mobile/core/platform/flutter_web_auth_client.dart'
    as _i489;
import 'package:sesori_mobile/core/platform/flutter_webrtc_omnio_transport.dart'
    as _i225;
import 'package:sesori_mobile/core/platform/gal_client.dart' as _i227;
import 'package:sesori_mobile/core/platform/io_app_log_sink.dart' as _i130;
import 'package:sesori_mobile/core/platform/mobile_active_bridge_locality.dart'
    as _i877;
import 'package:sesori_mobile/core/platform/mobile_go_router_route_source.dart'
    as _i177;
import 'package:sesori_mobile/core/platform/mobile_photo_image_saver.dart'
    as _i481;
import 'package:sesori_mobile/core/platform/mobile_video_playback.dart'
    as _i996;
import 'package:sesori_mobile/core/platform/package_info_client.dart' as _i1024;
import 'package:sesori_mobile/core/platform/package_info_installed_app_build_source.dart'
    as _i186;
import 'package:sesori_mobile/core/platform/platform_image_downscale_builder.dart'
    as _i854;
import 'package:sesori_mobile/core/platform/singular/singular_attribution_client.dart'
    as _i681;
import 'package:sesori_mobile/core/platform/singular/singular_static_adapter.dart'
    as _i776;
import 'package:sesori_mobile/core/platform/singular_attribution_startup.dart'
    as _i853;
import 'package:sesori_mobile/core/platform/web_rtc_client.dart' as _i109;
import 'package:sesori_persistence/sesori_persistence.dart' as _i903;
import 'package:sesori_shared/sesori_shared.dart' as _i553;

const String _firebaseEnabled = 'firebaseEnabled';
const String _firebaseDisabled = 'firebaseDisabled';

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    final firebaseRegisterModule = _$FirebaseRegisterModule();
    gh.lazySingleton<_i361.RecorderPrewarmClient>(
      () => _i361.RecorderPrewarmClient(),
    );
    gh.lazySingleton<_i519.Client>(() => registerModule.httpClient);
    gh.lazySingleton<_i553.RelayCryptoService>(
      () => registerModule.relayCryptoService,
    );
    gh.lazySingleton<_i183.ImagePicker>(() => registerModule.imagePicker);
    gh.lazySingleton<_i163.FlutterLocalNotificationsPlugin>(
      () => registerModule.flutterLocalNotificationsPlugin,
    );
    gh.lazySingleton<_i833.DeviceInfoPlugin>(
      () => registerModule.deviceInfoPlugin,
    );
    gh.lazySingleton<_i948.RouteDispatcher>(
      () => registerModule.routeDispatcher,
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
    gh.lazySingleton<_i948.LegacyNativeStorage>(
      () => registerModule.legacyNativeStorage(),
    );
    gh.lazySingleton<_i722.AndroidNotificationGroupClient>(
      () => const _i722.AndroidNotificationGroupClient(),
    );
    gh.lazySingleton<_i273.AppSettingsClient>(() => _i273.AppSettingsClient());
    gh.lazySingleton<_i441.ApplicationSupportDirectoryClient>(
      () => _i441.ApplicationSupportDirectoryClient(),
    );
    gh.lazySingleton<_i383.DocumentPickerClient>(
      () => _i383.DocumentPickerClient(),
    );
    gh.lazySingleton<_i489.FlutterWebAuthClient>(
      () => _i489.FlutterWebAuthClient(),
    );
    gh.lazySingleton<_i227.GalClient>(() => _i227.GalClient());
    gh.lazySingleton<_i1024.PackageInfoClient>(
      () => _i1024.PackageInfoClient(),
    );
    gh.lazySingleton<_i776.SingularStaticAdapter>(
      () => _i776.SingularStaticAdapter(),
    );
    gh.lazySingleton<_i109.WebRtcClient>(() => _i109.WebRtcClient());
    gh.lazySingleton<_i948.OmnioTransport>(
      () => _i225.FlutterWebRtcOmnioTransport(
        webRtc: gh<_i109.WebRtcClient>(),
        audioSession: gh<_i361.RecorderPrewarmClient>(),
        httpClient: gh<_i519.Client>(),
      ),
    );
    gh.lazySingleton<_i948.LogSink>(
      () => _i130.IoAppLogSink(
        directoryClient: gh<_i948.TemporaryDirectoryClient>(),
      ),
    );
    gh.lazySingleton<_i948.OAuthDeviceDescriptorProvider>(
      () => _i363.FlutterOAuthDeviceDescriptorProvider(
        gh<_i833.DeviceInfoPlugin>(),
      ),
    );
    gh.singleton<_i948.LifecycleSource>(() => _i875.AppLifecycleObserver());
    gh.lazySingleton<_i948.VideoPlayback>(
      () => const _i996.MobileVideoPlayback(),
    );
    gh.singleton<_i948.RouteSource>(() => _i177.MobileGoRouterRouteSource());
    gh.lazySingleton<_i948.ImageSaver>(
      () => _i481.MobilePhotoImageSaver(galClient: gh<_i227.GalClient>()),
    );
    gh.lazySingleton<_i948.SystemSettingsOpener>(
      () => _i1042.FlutterSystemSettingsOpener(
        client: gh<_i273.AppSettingsClient>(),
      ),
    );
    gh.lazySingleton<_i948.ActiveBridgeLocality>(
      () => _i877.MobileActiveBridgeLocality(),
    );
    gh.lazySingleton<_i948.LocalNotificationClient>(
      () => _i636.FlutterLocalNotificationClient(
        plugin: gh<_i163.FlutterLocalNotificationsPlugin>(),
        androidGroup: gh<_i722.AndroidNotificationGroupClient>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i948.FreeDiskSpace>(
      () => const _i299.ChannelFreeDiskSpace(),
    );
    gh.lazySingleton<_i903.PersistenceDirectory>(
      () => _i512.FlutterPersistenceDirectory(
        directories: gh<_i441.ApplicationSupportDirectoryClient>(),
      ),
    );
    gh.lazySingleton<_i854.PlatformImageDownscaleBuilder>(
      () => _i854.PlatformImageDownscaleBuilder(
        jpegBuilder: gh<_i948.ComposerJpegBuilder>(),
      ),
    );
    gh.lazySingleton<_i948.NotificationCanceller>(
      () => registerModule.notificationCanceller(
        gh<_i948.LocalNotificationClient>(),
      ),
    );
    gh.lazySingleton<_i903.MasterKeyStore>(
      () => registerModule.masterKeyStore(scope: gh<_i903.PersistenceScope>()),
    );
    gh.lazySingleton<_i948.InstalledAppBuildSource>(
      () => _i186.PackageInfoInstalledAppBuildSource(
        packageInfoClient: gh<_i1024.PackageInfoClient>(),
      ),
    );
    gh.lazySingleton<_i948.AttributionClaimStorage>(
      () => _i968.FileAttributionClaimStorage(
        directoryClient: gh<_i441.ApplicationSupportDirectoryClient>(),
      ),
    );
    gh.lazySingleton<_i948.UrlLauncher>(() => _i10.FlutterUrlLauncher());
    gh.lazySingleton<_i948.OnDeviceSpeechSource>(
      () => _i140.ChannelOnDeviceSpeechSource(),
    );
    gh.lazySingleton<_i982.FirebaseApp>(
      () => firebaseRegisterModule.enabledFirebaseApp,
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i892.FirebaseMessaging>(
      () => firebaseRegisterModule.enabledFirebaseMessaging,
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i22.FirebaseInstallations>(
      () => firebaseRegisterModule.enabledFirebaseInstallations,
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i398.FirebaseAnalytics>(
      () => firebaseRegisterModule.enabledFirebaseAnalytics,
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i141.FirebaseCrashlytics>(
      () => firebaseRegisterModule.enabledFirebaseCrashlytics,
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i627.FirebaseRemoteConfig>(
      () => firebaseRegisterModule.enabledFirebaseRemoteConfig,
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i178.FirebaseMessagingStaticAdapter>(
      () => firebaseRegisterModule.enabledFirebaseMessagingStaticAdapter,
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i948.VoiceCapture>(
      () => registerModule.voiceCapture(
        temporaryDirectoryClient: gh<_i948.TemporaryDirectoryClient>(),
        recorderPrewarmClient: gh<_i361.RecorderPrewarmClient>(),
      ),
    );
    gh.lazySingleton<_i948.AnalyticsReleaseCutoffSource>(
      () => _i1005.NoOpAnalyticsReleaseCutoffSource(),
      registerFor: {_firebaseDisabled},
    );
    gh.lazySingleton<_i948.PushMessagingSource>(
      () => _i1043.FirebasePushMessagingSource(
        messaging: gh<_i892.FirebaseMessaging>(),
        installations: gh<_i22.FirebaseInstallations>(),
        staticAdapter: gh<_i178.FirebaseMessagingStaticAdapter>(),
      ),
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i178.FirebaseMessagingStaticAdapter>(
      () => firebaseRegisterModule.disabledFirebaseMessagingStaticAdapter,
      registerFor: {_firebaseDisabled},
    );
    gh.lazySingleton<_i948.FeedbackPromptConfigSource>(
      () => registerModule.disabledFeedbackPromptConfigSource,
      registerFor: {_firebaseDisabled},
    );
    gh.lazySingleton<_i853.SingularAttributionStartup>(
      () => _i853.SingularAttributionStartup(
        singular: gh<_i776.SingularStaticAdapter>(),
      ),
    );
    gh.lazySingleton<_i948.AnalyticsClient>(
      () => _i901.NoOpAnalyticsClient(),
      registerFor: {_firebaseDisabled},
    );
    gh.lazySingleton<_i950.FirebaseAnalyticsStartup>(
      () => _i950.FirebaseAnalyticsStartup(
        analytics: gh<_i398.FirebaseAnalytics>(),
      ),
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i948.VoiceModeConfigSource>(
      () => _i245.NoOpVoiceModeConfigSource(),
      registerFor: {_firebaseDisabled},
    );
    gh.lazySingleton<_i948.ComposerFilePicker>(
      () => _i216.FlutterComposerFilePicker(
        picker: gh<_i183.ImagePicker>(),
        downscaleBuilder: gh<_i854.PlatformImageDownscaleBuilder>(),
        documentPicker: gh<_i383.DocumentPickerClient>(),
      ),
    );
    gh.lazySingleton<_i553.FailureReporter>(
      () => _i534.CrashlyticsFailureReporter(gh<_i141.FirebaseCrashlytics>()),
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i948.AnalyticsClient>(
      () => _i326.FirebaseAnalyticsClient(
        analytics: gh<_i398.FirebaseAnalytics>(),
        capability: gh<_i948.AnalyticsRuntimeCapability>(),
        startup: gh<_i950.FirebaseAnalyticsStartup>(),
      ),
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i948.PushMessagingSource>(
      () => _i483.NoOpPushMessagingSource(),
      registerFor: {_firebaseDisabled},
    );
    gh.lazySingleton<_i948.FounderCallConfigSource>(
      () => _i367.NoOpFounderCallConfigSource(),
      registerFor: {_firebaseDisabled},
    );
    gh.lazySingleton<_i948.PluginAuthenticationBrowser>(
      () => _i987.FlutterPluginAuthenticationBrowser(
        client: gh<_i489.FlutterWebAuthClient>(),
      ),
    );
    gh.lazySingleton<_i553.FailureReporter>(
      () => _i52.NoOpFailureReporter(),
      registerFor: {_firebaseDisabled},
    );
    gh.lazySingleton<_i948.AppReviewClient>(
      () => _i291.FlutterAppReviewClient(urlLauncher: gh<_i948.UrlLauncher>()),
    );
    gh.lazySingleton<_i948.AnalyticsReleaseCutoffSource>(
      () => _i425.FirebaseAnalyticsReleaseCutoffSource(
        remoteConfig: gh<_i627.FirebaseRemoteConfig>(),
      ),
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i617.FirebaseRemoteConfigClient>(
      () => _i617.FirebaseRemoteConfigClient(
        remoteConfig: gh<_i627.FirebaseRemoteConfig>(),
      ),
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i948.FounderCallConfigSource>(
      () => _i680.FirebaseFounderCallConfigSource(
        remoteConfigClient: gh<_i617.FirebaseRemoteConfigClient>(),
      ),
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i948.AttributionClient>(
      () => _i681.SingularAttributionClient(
        startup: gh<_i853.SingularAttributionStartup>(),
        singular: gh<_i776.SingularStaticAdapter>(),
      ),
    );
    gh.lazySingleton<_i948.VoiceModeConfigSource>(
      () => _i880.FirebaseVoiceModeConfigSource(
        remoteConfigClient: gh<_i617.FirebaseRemoteConfigClient>(),
      ),
      registerFor: {_firebaseEnabled},
    );
    gh.lazySingleton<_i948.FeedbackPromptConfigSource>(
      () => _i260.FirebaseFeedbackPromptConfigSource(
        remoteConfigClient: gh<_i617.FirebaseRemoteConfigClient>(),
      ),
      registerFor: {_firebaseEnabled},
    );
    return this;
  }
}

class _$RegisterModule extends _i124.RegisterModule {}

class _$FirebaseRegisterModule extends _i677.FirebaseRegisterModule {}
