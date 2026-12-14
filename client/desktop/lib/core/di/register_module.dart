import "package:device_info_plus/device_info_plus.dart";
import "package:flutter/foundation.dart" show TargetPlatform, defaultTargetPlatform, kReleaseMode;
import "package:flutter/services.dart";
import "package:flutter_local_notifications/flutter_local_notifications.dart";
import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:http/http.dart" as http;
import "package:injectable/injectable.dart";
import "package:sesori_app_ui/sesori_app_ui.dart"
    show
        NoOpFeedbackPromptConfigSource,
        PathProviderTemporaryDirectoryProvider,
        createFlutterImageClipboard,
        createFlutterImageSharer,
        createFlutterVoiceCapture;
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../platform/desktop_analytics_client.dart";
import "../platform/desktop_crashlytics_failure_reporter.dart";
import "../platform/desktop_crashlytics_sdk.dart";
import "../platform/desktop_failure_reporter.dart";
import "../platform/desktop_firebase_sdk.dart";
import "../platform/desktop_master_key_store.dart";

// Injectable module providers require a class; bootstrap registers this enum value explicitly.
const clientPersistenceScope = kReleaseMode ? PersistenceScope.production : PersistenceScope.development;

/// A release build with a compiled bundle identity: source builds have none.
const bool isDesktopPackagedRelease = kReleaseMode && bool.hasEnvironment(DesktopBundleIdentity.defineName);

/// Crashlytics ships on macOS packaged releases only, so debug and source
/// builds stay local. Windows and Linux keep the local log.
FailureReporter selectDesktopFailureReporter({
  required TargetPlatform platform,
  required bool packagedRelease,
  required DesktopFailureReporter localLog,
  required DesktopCrashlyticsFailureReporter crashlytics,
}) => platform == TargetPlatform.macOS && packagedRelease ? crashlytics : localLog;

@module
abstract class RegisterModule() {
  @lazySingleton
  http.Client get httpClient => http.Client();

  @lazySingleton
  DeviceInfoPlugin get deviceInfoPlugin => DeviceInfoPlugin();

  @lazySingleton
  FlutterLocalNotificationsPlugin get flutterLocalNotificationsPlugin => FlutterLocalNotificationsPlugin();

  @lazySingleton
  NotificationCanceller notificationCanceller({required LocalNotificationClient client}) => client;

  @lazySingleton
  AnalyticsClient analyticsClient({required DesktopAnalyticsClient client}) => client;

  @lazySingleton
  DesktopProductEventSource desktopProductEventSource({required DesktopAnalyticsClient client}) => client;

  @lazySingleton
  DesktopFirebaseSdk get desktopFirebaseSdk =>
      DesktopFirebaseSdk(channel: const MethodChannel("sesori/desktop_firebase_analytics"));

  @lazySingleton
  DesktopCrashlyticsSdk get desktopCrashlyticsSdk =>
      DesktopCrashlyticsSdk(channel: const MethodChannel("sesori/desktop_crashlytics"));

  @lazySingleton
  FailureReporter failureReporter({
    required DesktopFailureReporter localLog,
    required DesktopCrashlyticsFailureReporter crashlytics,
  }) => selectDesktopFailureReporter(
    platform: defaultTargetPlatform,
    packagedRelease: isDesktopPackagedRelease,
    localLog: localLog,
    crashlytics: crashlytics,
  );

  @lazySingleton
  RelayCryptoService get relayCryptoService => RelayCryptoService();

  @lazySingleton
  TemporaryDirectoryProvider get temporaryDirectoryProvider => PathProviderTemporaryDirectoryProvider();

  @lazySingleton
  ImageClipboard get imageClipboard => createFlutterImageClipboard();

  @lazySingleton
  ImageSharer get imageSharer => createFlutterImageSharer();

  // Desktop never shows the automatic rating sheet; the shared session cubits
  // only need the dependency to resolve.
  @lazySingleton
  FeedbackPromptConfigSource get feedbackPromptConfigSource => NoOpFeedbackPromptConfigSource();

  @lazySingleton
  MasterKeyStore masterKeyStore({required PersistenceScope scope}) => DesktopMasterKeyStore(
    scope: scope,
    storage: const FlutterSecureStorage(
      // Classic Keychain requires no new access-group entitlement or ACL change.
      mOptions: MacOsOptions(accountName: PersistenceScope.masterKeyNamespace, usesDataProtectionKeychain: false),
    ),
  );

  // Desktop has no native recorder-prewarm channel; that is a mobile startup optimization.
  @lazySingleton
  VoiceCapture voiceCapture({required TemporaryDirectoryClient temporaryDirectoryClient}) =>
      createFlutterVoiceCapture(temporaryDirectoryClient: temporaryDirectoryClient, recorderPrewarm: null);
}
