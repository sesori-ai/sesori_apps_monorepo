import "dart:async";
import "dart:ui" show PlatformDispatcher;

import "package:flutter/foundation.dart" show TargetPlatform, defaultTargetPlatform;
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "app.dart";
import "core/di/injection.dart";
import "core/di/register_module.dart";
import "core/platform/desktop_failure_reporter.dart";
import "core/platform/desktop_firebase_analytics.dart";
import "core/platform/desktop_launch_arguments.dart";
import "core/platform/io_installed_desktop_bundle_source.dart";
import "core/routing/desktop_router.dart";

Future<void> main(List<String> arguments) async {
  logi("Desktop startup: entered Dart main");
  // The update engine's app startup must run before DI and the first frame.
  runDesktopUpdateStartupHooks(bundleSource: IoInstalledDesktopBundleSource());
  final bool hiddenLaunch = isDesktopHiddenLaunch(arguments: arguments);
  WidgetsFlutterBinding.ensureInitialized();
  configureDesktopDependencies(
    router: desktopRouter,
    routerReady: desktopRouterReady,
  );
  final DesktopStartupOrchestrator startupOrchestrator = getIt();
  logi("Desktop startup: claiming primary process");
  if (!await startupOrchestrator.preparePrimaryLaunch(
    afterUpdate: isDesktopAfterUpdateLaunch(arguments: arguments),
  )) {
    return;
  }
  logi("Desktop startup: primary process claimed");
  setLogSink(sink: getIt<LogSink>());

  // Secondary launches must never initialize Firebase or count as app sessions.
  // SDK failures are best-effort and do not disable the server analytics path.
  logi("Desktop startup: initializing desktop Firebase analytics");
  await getIt<DesktopFirebaseAnalytics>().initialize(platform: defaultTargetPlatform);
  // Crashlytics ships in packaged macOS releases only; elsewhere failures stay
  // in the local log and the default error handlers are left alone.
  if (defaultTargetPlatform == TargetPlatform.macOS && isDesktopPackagedRelease) {
    logi("Desktop startup: initializing Crashlytics");
    final DesktopFailureReporter failureReporter = getIt();
    await failureReporter.startCrashlytics();
    _reportUncaughtErrors(reporter: failureReporter);
  }
  // Sends the crash record a crashed bridge left behind, now and after every
  // bridge exit.
  getIt<DesktopBridgeCrashReportOrchestrator>().start();

  // Only the primary process renders UI; premium remains disabled.
  await LiquidGlassWidgets.initialize(warmUpMode: GlassWarmUpMode.never);
  await PregoSystemDatePatterns.load();

  await getIt<SesoriSetupStore>().load();
  logi("Desktop startup: reading appearance and input preferences");
  final AppearanceMode initialAppearance = await getIt<AppearanceStore>().read();
  final ChatInputMode initialChatInputMode = await getIt<ChatInputModeStore>().read();
  final DesktopTextSize initialTextSize = await getIt<DesktopInstanceRepository>().readTextSize();

  logi("Desktop startup: initializing the native window");
  try {
    await startupOrchestrator.initializeWindow(hidden: hiddenLaunch);
  } on Object catch (error, stackTrace) {
    try {
      await getIt.reset();
    } on Object catch (cleanupError, cleanupStackTrace) {
      logw("Failed to release desktop resources after window initialization failed", cleanupError, cleanupStackTrace);
    }
    Error.throwWithStackTrace(error, stackTrace);
  }
  // The dispatcher must own the control event stream before any service can
  // spawn a helper, or its first bootstrap token request could go unread.
  logi("Desktop startup: starting the control dispatcher");
  await getIt<ControlMessageDispatcher>().start();
  // The dispatcher restored the supervised bridge id; pin this computer before
  // the relay can connect, unless a computer was already picked, and follow a
  // new id it registers with later.
  logi("Desktop startup: resolving the initial computer");
  await getIt<DesktopComputerTargetOrchestrator>().start();
  // Root the shared relay client before the UI builds. Its auth-state listener
  // connects automatically when AuthGate restores or completes a login, and
  // no second reconnect driver is introduced in the desktop shell.
  logi("Desktop startup: initializing the relay client");
  getIt<ConnectionService>();
  getIt<DesktopRefusedConnectionOrchestrator>().start();
  getIt<GoneComputerDispatcher>().start();
  getIt<SignedOutDispatcher>().start();
  await getIt<ComposerDraftRepository>().load();
  getIt<PageDraftRepository>().restore();
  // Clears its notes on a sign-out before the Inbox was ever shown too.
  getIt<TodoNoteDraftRepository>();
  unawaited(getIt<FilePreviewRepository>().deleteLeftovers());
  // Desktop attention derives from the authenticated relay stream and must be
  // listening before a restored session can receive its first user prompt.
  logi("Desktop startup: starting desktop attention");
  await getIt<DesktopAttentionService>().start();
  // The tray and Settings read the update state from the first frame.
  logi("Desktop startup: starting desktop updates");
  await getIt<DesktopUpdateService>().start();
  // Reports the ready update to every helper that connects, so a phone can
  // restart Desktop into it.
  getIt<DesktopUpdateAvailabilityNotifier>().start();
  // Product events can only be logged once the analytics service below has
  // started, so listening first leaves none waiting in the sink's buffer.
  logi("Desktop startup: starting analytics delivery");
  getIt<DesktopProductAnalyticsDeliveryService>().start();
  // Start local analytics state before building. Authenticated reconciliation
  // waits until after the first frame so a slow server cannot blank startup;
  // Account reflects the service's synchronization state until it settles.
  final ProductAnalyticsService productAnalyticsService = getIt();
  logi("Desktop startup: loading analytics preferences");
  await productAnalyticsService.start();
  getIt<SesoriFunnelAnalyticsService>().start();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_markProductAnalyticsReady(service: productAnalyticsService));
  });
  logi("Desktop startup: rendering the application");
  runApp(
    SesoriDesktopApp(
      hiddenLaunch: hiddenLaunch,
      initialAppearance: initialAppearance,
      initialChatInputMode: initialChatInputMode,
      initialTextSize: initialTextSize,
    ),
  );
  unawaited(startupOrchestrator.restoreBridgeDesiredState());
}

/// Like the mobile app, uncaught framework and asynchronous errors are fatal reports.
void _reportUncaughtErrors({required FailureReporter reporter}) {
  FlutterError.onError = (details) {
    unawaited(
      reporter.recordFailure(
        error: details.exception,
        stackTrace: details.stack ?? StackTrace.current,
        uniqueIdentifier: "flutter_error",
        fatal: true,
        reason: details.context?.toString(),
        information: details.informationCollector?.call() ?? const [],
      ),
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    unawaited(
      reporter.recordFailure(
        error: error,
        stackTrace: stackTrace,
        uniqueIdentifier: "platform_dispatcher_error",
        fatal: true,
        reason: null,
        information: const [],
      ),
    );
    return true;
  };
}

Future<void> _markProductAnalyticsReady({required ProductAnalyticsService service}) async {
  try {
    await service.markPostSplashReady();
  } on Object catch (error, stackTrace) {
    logw("Failed to reconcile product analytics after desktop startup", error, stackTrace);
  }
}
