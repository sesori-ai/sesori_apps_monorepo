import "dart:async";
import "dart:ui" as ui;

import "package:cupertino_ui/cupertino_ui.dart";
import "package:firebase_core/firebase_core.dart";
import "package:firebase_crashlytics/firebase_crashlytics.dart";
import "package:firebase_messaging/firebase_messaging.dart";
import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_local_notifications/flutter_local_notifications.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "core/di/analytics_runtime_bootstrap.dart";
import "core/di/injection.dart";
import "core/di/register_module.dart";
import "core/external_link.dart";
import "core/platform/android_notification_group_client.dart";
import "core/platform/firebase/firebase_messaging_static_adapter.dart";
import "core/platform/firebase_analytics_startup.dart";
import "core/platform/flutter_local_notification_client.dart";
import "core/platform/singular_attribution_startup.dart";
import "core/platform/startup_failure_reporter.dart";
import "core/routing/app_router.dart";
import "core/sesori_test_mode.dart";
import "core/widgets/feedback_voice_input_scope.dart";
import "features/splash/startup_failed_app.dart";
import "firebase_options.dart";

const _singularSdkKeyDefine = String.fromEnvironment("SESORI_SINGULAR_SDK_KEY");
const _singularSdkSecretDefine = String.fromEnvironment("SESORI_SINGULAR_SDK_SECRET");

@pragma("vm:entry-point")
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final push = PushNotificationMessage(
    data: message.data,
    title: null,
    body: null,
    collapseKey: message.collapseKey,
  );
  // On Android, GroupingMessagingService.kt has cleared it.
  if (defaultTargetPlatform == TargetPlatform.android) return;
  if (push.dismissedNotificationId case final notificationId?) {
    await FlutterLocalNotificationClient(
      plugin: FlutterLocalNotificationsPlugin(),
      androidGroup: const AndroidNotificationGroupClient(),
    ).cancelForInboxItem(notificationId: notificationId);
  }
}

void _configureFirebaseSdk({
  required bool supportsCrashlytics,
}) {
  getIt<FirebaseMessagingStaticAdapter>().registerBackgroundHandler(
    handler: _firebaseMessagingBackgroundHandler,
  );

  if (supportsCrashlytics) {
    final crashlytics = getIt<FirebaseCrashlytics>();
    if (kDebugMode && defaultTargetPlatform == TargetPlatform.android) {
      // The debug manifest flag only covers a fresh install: Android Crashlytics prefers the
      // collection value it stored earlier (FlutterFire wrote `true` on older debug builds), so
      // overwrite it here to keep Crashlytics and Firebase Sessions off for upgraded installs too.
      unawaited(
        crashlytics.setCrashlyticsCollectionEnabled(false).catchError((Object error, StackTrace stackTrace) {
          logw("Failed to turn off Crashlytics collection for a debug build", error, stackTrace);
        }),
      );
    }
    FlutterError.onError = (details) {
      unawaited(
        crashlytics.recordFlutterFatalError(
          details.copyWith(exception: describeErrorForCrashReport(error: details.exception)),
        ),
      );
    };
    // Pass uncaught asynchronous errors outside the Flutter framework to Crashlytics.
    PlatformDispatcher.instance.onError = (error, stack) {
      crashlytics.recordError(describeErrorForCrashReport(error: error), stack, fatal: true);
      return true;
    };
  }
}

/// Starts counting toward the automatic rating prompt, dropping every point
/// when the previous launch crashed.
void _startFeedbackPrompt({required bool supportsCrashlytics}) {
  final feedbackPromptService = getIt<FeedbackPromptService>()..start();
  if (!supportsCrashlytics) return;
  unawaited(
    () async {
      if (await getIt<FirebaseCrashlytics>().didCrashOnPreviousExecution()) {
        await feedbackPromptService.recordCrash();
      }
    }().catchError((Object error, StackTrace stackTrace) {
      logw("Failed to check the previous launch for a crash", error, stackTrace);
    }),
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _startSesoriApp();
}

Future<void> _prepareDisplay() async {
  // Initialize standard shaders, but do not preload the unused premium tier.
  await LiquidGlassWidgets.initialize(warmUpMode: GlassWarmUpMode.never);
  await PregoSystemDatePatterns.load();
  // The native splash runs in fullscreen, which leaves the status/nav bars
  // hidden on iOS until the engine is told otherwise. Restore them and let
  // content draw behind them so the background image still reaches the edges.
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
    overlays: SystemUiOverlay.values,
  );
}

Future<void> _startSesoriApp() {
  final firebaseEnabled = _supportsFirebase;
  return bootstrapSesoriApp(
    shouldInitializeFirebase: firebaseEnabled,
    testMode: sesoriTestMode,
    prepareDisplayFn: _prepareDisplay,
    configureDependenciesFn: () async {
      if (firebaseEnabled) {
        await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      }
      final analyticsBootstrap = await configureDependencies(
        scope: clientPersistenceScope,
        firebaseEnabled: firebaseEnabled,
        createAnalyticsRuntimeBootstrap: ({required crawlGateService}) => _createAnalyticsRuntimeBootstrap(
          firebaseEnabled: firebaseEnabled,
          crawlGateService: crawlGateService,
        ),
      );
      _configureFirebaseSdk(
        supportsCrashlytics: firebaseEnabled,
      );
      await getIt<SesoriSetupStore>().load();
      await getIt<ComposerDraftRepository>().load();
      getIt<PageDraftRepository>().restore();
      // Clears its notes on a sign-out before the Inbox was ever shown too.
      getIt<TodoNoteDraftRepository>();
      getIt<SignedOutDispatcher>().start();
      unawaited(getIt<FilePreviewRepository>().deleteLeftovers());
      return analyticsBootstrap;
    },
    prepareSingularAttributionFn: _prepareSingularAttribution,
    applySingularCrawlGateFn: _applySingularCrawlGate,
    startAttributionFn: () => getIt<AttributionService>().start(),
    startProductAnalyticsFn: () async {
      await getIt<ProductAnalyticsService>().start();
      getIt<SesoriFunnelAnalyticsService>().start();
    },
    startFeedbackPromptFn: () => _startFeedbackPrompt(supportsCrashlytics: firebaseEnabled),
    startFounderCallFn: () => getIt<FounderCallService>().start(),
    startGoneComputerFn: () => getIt<GoneComputerDispatcher>().start(),
    startAnalyticsRouteListenerFn: () => getIt<AnalyticsRouteListener>().start(),
    startNotificationStartupFn: () => startNotificationStartup(
      localNotificationClient: getIt<LocalNotificationClient>(),
      pushMessagingSource: getIt<PushMessagingSource>(),
      notificationRegistrationService: getIt<NotificationRegistrationService>(),
      foregroundNotificationDispatcher: getIt<ForegroundNotificationDispatcher>(),
      notificationOpenDispatcher: getIt<NotificationOpenDispatcher>(),
      connectionNotificationObservationService: getIt<ConnectionNotificationObservationService>(),
    ),
    readAppearanceFn: () => getIt<AppearanceStore>().read(),
    readChatInputModeFn: () => getIt<ChatInputModeStore>().read(),
    runAppFn: runApp,
    reportStartupFailureFn: StartupFailureReporter(
      isFirebaseReady: () => firebaseEnabled && Firebase.apps.isNotEmpty,
      crashlytics: () => FirebaseCrashlytics.instance,
    ).report,
    retryStartupFn: () async {
      // The failed attempt may have registered part of the graph.
      await getIt.reset(dispose: false);
      await _startSesoriApp();
    },
  );
}

/// The [preFirstFrameTimeout] deadline passed. Kept apart from a startup
/// step's own [TimeoutException], which is a failure and needs a restart.
class const _StartupDeadlinePassed() implements Exception {
  @override
  String toString() => "Startup did not reach the first frame within ${preFirstFrameTimeout.toString()}";
}

/// Longest wait for the work before the first frame. It normally takes well
/// under a second; past this, startup shows a retry screen.
@visibleForTesting
const preFirstFrameTimeout = Duration(seconds: 15);

/// With [testMode] (see [sesoriTestMode]) the automatic rating prompt and
/// founder call sheet never start, and the composer leads with typing
/// regardless of the stored choice, so an unattended driver is never blocked.
Future<void> bootstrapSesoriApp({
  required bool shouldInitializeFirebase,
  required bool testMode,
  required Future<void> Function() prepareDisplayFn,
  required Future<AnalyticsRuntimeBootstrap> Function() configureDependenciesFn,
  required void Function() prepareSingularAttributionFn,
  required void Function({required AnalyticsStoreCrawlGate crawlGate}) applySingularCrawlGateFn,
  required void Function() startAttributionFn,
  required Future<void> Function() startProductAnalyticsFn,
  required void Function() startFeedbackPromptFn,
  required void Function() startFounderCallFn,
  required void Function() startGoneComputerFn,
  required Future<void> Function() startAnalyticsRouteListenerFn,
  required Future<void> Function() startNotificationStartupFn,
  required Future<AppearanceMode> Function() readAppearanceFn,
  required Future<ChatInputMode> Function() readChatInputModeFn,
  required void Function(Widget app) runAppFn,
  required void Function({required Object error, required StackTrace stackTrace}) reportStartupFailureFn,
  required Future<void> Function() retryStartupFn,
}) async {
  Future<(AnalyticsRuntimeBootstrap, AppearanceMode, ChatInputMode)> prepareFirstFrame() async {
    // Display setup shares the first-frame deadline below. It is cosmetic, so a
    // failure or a platform call that never answers must not hold startup.
    try {
      await prepareDisplayFn().timeout(preFirstFrameTimeout);
    } on Object catch (error, stackTrace) {
      loge("Display setup before startup failed", error, stackTrace);
    }
    final analyticsBootstrap = await configureDependenciesFn();
    prepareSingularAttributionFn();
    await startProductAnalyticsFn();
    if (!testMode) {
      startFeedbackPromptFn();
      startFounderCallFn();
      startGoneComputerFn();
    }
    await startAnalyticsRouteListenerFn();
    if (shouldInitializeFirebase) {
      unawaited(
        startNotificationStartupFn().catchError((Object error, StackTrace stackTrace) {
          loge("Error bootstrapping notification startup", error, stackTrace);
        }),
      );
    }

    // Awaited: the persisted theme has to be in place before the first frame,
    // otherwise a pinned light/dark choice flashes the device theme on launch.
    // The chat input mode rides along concurrently — same store, and reading it
    // here keeps the composer preference synchronous for the rest of the app.
    // Both reads swallow their own failures, so the parallel wait cannot throw.
    final (appearance, chatInputMode) = await (readAppearanceFn(), readChatInputModeFn()).wait;
    return (analyticsBootstrap, appearance, chatInputMode);
  }

  // Android shows its native splash until Flutter draws the first frame, so a
  // startup step that throws or never returns would keep the logo up until the
  // app is killed. Bound the wait and draw a retry screen instead.
  final attempt = prepareFirstFrame();
  Future<void> launchWhenPrepared() async {
    final (AnalyticsRuntimeBootstrap, AppearanceMode, ChatInputMode) prepared;
    try {
      prepared = await attempt.timeout(preFirstFrameTimeout, onTimeout: () => throw const _StartupDeadlinePassed());
    } on _StartupDeadlinePassed catch (error, stackTrace) {
      loge("Startup is still not ready for the first frame", error, stackTrace);
      reportStartupFailureFn(error: error, stackTrace: stackTrace);
      // The attempt may only be slow: Retry waits on it again instead of
      // starting a second copy that would race its storage migration.
      runAppFn(StartupFailedApp(onRetry: launchWhenPrepared));
      return;
    } on Object catch (error, stackTrace) {
      loge("Startup failed before the first frame", error, stackTrace);
      reportStartupFailureFn(error: error, stackTrace: stackTrace);
      runAppFn(StartupFailedApp(onRetry: retryStartupFn));
      return;
    }
    final (analyticsBootstrap, appearance, storedChatInputMode) = prepared;
    final chatInputMode = testMode ? ChatInputMode.textFirst : storedChatInputMode;

    final isImpeller = ui.ImageFilter.isShaderFilterSupported;

    if (isImpeller) {
      logd("🚀 Running on Impeller Rendering Engine");
    } else {
      logd("🎨 Running on Skia Rendering Engine (or fallback)");
    }

    runAppFn(
      LiquidGlassWidgets.wrap(
        child: SesoriApp(initialAppearance: appearance, initialChatInputMode: chatInputMode),
        brightnessResolver: Theme.maybeBrightnessOf,
        adaptiveQuality: true,
        adaptiveConfig: GlassAdaptiveScopeConfig(
          // Degrades once P95 raster time exceeds 1.5x this target (24 ms). The
          // former 8 ms (120 Hz) target lowered glass quality at 12 ms, while
          // frames still met 60 fps.
          targetFrameMs: 16,
          minQuality: .minimal,
          initialQuality: .standard,
          maxQuality: .standard,
          allowStepUp: true,
          onQualityChanged: (oldQuality, newQuality) {
            logd("Quality changed for liquid glass: ${oldQuality.name} -> ${newQuality.name}");
          },
        ),
      ),
    );

    unawaited(
      _completeAnalyticsStartup(
        crawlGate: analyticsBootstrap.crawlGate,
        applySingularCrawlGateFn: applySingularCrawlGateFn,
        startAttributionFn: startAttributionFn,
      ),
    );
  }

  await launchWhenPrepared();
}

Future<void> _completeAnalyticsStartup({
  required Future<AnalyticsStoreCrawlGate> crawlGate,
  required void Function({required AnalyticsStoreCrawlGate crawlGate}) applySingularCrawlGateFn,
  required void Function() startAttributionFn,
}) async {
  try {
    applySingularCrawlGateFn(crawlGate: await crawlGate);
    startAttributionFn();
  } on Object catch (error, stackTrace) {
    logw("Error completing analytics startup", error, stackTrace);
  }
}

Future<AnalyticsRuntimeBootstrap> _createAnalyticsRuntimeBootstrap({
  required bool firebaseEnabled,
  required AnalyticsCrawlGateService crawlGateService,
}) async {
  if (!firebaseEnabled) {
    return AnalyticsRuntimeBootstrap(
      capability: const AnalyticsRuntimeCapability.disabled(
        reason: AnalyticsRuntimeDisabledReason.analyticsSinkUnavailable,
      ),
      crawlGate: Future.value(AnalyticsStoreCrawlGate.allow),
    );
  }

  final ineligibilityReason = _measurementIneligibilityReason();
  final analyticsStartup = getIt<FirebaseAnalyticsStartup>();
  final capability = await analyticsStartup.prepare(ineligibilityReason: ineligibilityReason);
  if (capability case AnalyticsRuntimeDisabled(:final reason)) {
    logi("Firebase analytics runtime disabled (${reason.name})");
    return AnalyticsRuntimeBootstrap(
      capability: capability,
      crawlGate: Future.value(AnalyticsStoreCrawlGate.allow),
    );
  }

  return AnalyticsRuntimeBootstrap(
    capability: capability,
    crawlGate: _resolveAndApplyAnalyticsCrawlGate(
      analyticsStartup: analyticsStartup,
      crawlGateService: crawlGateService,
      eligibility: defaultTargetPlatform == TargetPlatform.android
          ? AnalyticsCrawlGateEligibility.eligibleRelease
          : AnalyticsCrawlGateEligibility.ineligible,
    ),
  );
}

Future<AnalyticsStoreCrawlGate> _resolveAndApplyAnalyticsCrawlGate({
  required FirebaseAnalyticsStartup analyticsStartup,
  required AnalyticsCrawlGateService crawlGateService,
  required AnalyticsCrawlGateEligibility eligibility,
}) async {
  var crawlGate = AnalyticsStoreCrawlGate.allow;
  try {
    crawlGate = await crawlGateService.resolve(eligibility: eligibility);
  } on Object catch (error, stackTrace) {
    logw("Failed to resolve the analytics store-crawl gate; allowing analytics", error, stackTrace);
  }
  await analyticsStartup.applyCrawlGate(crawlGate: crawlGate);
  return crawlGate;
}

void _prepareSingularAttribution() {
  getIt<SingularAttributionStartup>().prepare(
    ineligibilityReason: _measurementIneligibilityReason(),
    sdkKey: _singularSdkKeyDefine,
    sdkSecret: _singularSdkSecretDefine,
  );
}

void _applySingularCrawlGate({required AnalyticsStoreCrawlGate crawlGate}) {
  getIt<SingularAttributionStartup>().applyCrawlGate(crawlGate: crawlGate);
}

/// Why this process must never report analytics, or null when it may.
AnalyticsRuntimeDisabledReason? _measurementIneligibilityReason() =>
    kReleaseMode ? null : AnalyticsRuntimeDisabledReason.debugOrProfile;

Future<void> startNotificationStartup({
  required LocalNotificationClient localNotificationClient,
  required PushMessagingSource pushMessagingSource,
  required NotificationRegistrationService notificationRegistrationService,
  required ForegroundNotificationDispatcher foregroundNotificationDispatcher,
  required NotificationOpenDispatcher notificationOpenDispatcher,
  required ConnectionNotificationObservationService connectionNotificationObservationService,
}) async {
  await _runNotificationStartupStep(() => localNotificationClient.initialize());
  await _runNotificationStartupStep(() => pushMessagingSource.initialize());
  await _runNotificationStartupStep(() => notificationRegistrationService.start());
  await _runNotificationStartupStep(() => foregroundNotificationDispatcher.start());
  await _runNotificationStartupStep(() => notificationOpenDispatcher.start());
  await _runNotificationStartupStep(() => connectionNotificationObservationService.start());
}

Future<void> _runNotificationStartupStep(Future<void> Function() step) async {
  try {
    await step();
  } catch (error, stackTrace) {
    loge("Error initializing notification startup", error, stackTrace);
  }
}

/// Android profile builds run without the Firebase SDK.
bool get _supportsFirebase => !(kProfileMode && defaultTargetPlatform == TargetPlatform.android);

class const SesoriApp({
  /// The persisted appearance, read before the first frame.
  required final AppearanceMode initialAppearance,

  /// The persisted chat input preference, read alongside the appearance.
  required final ChatInputMode initialChatInputMode,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Above the router so the whole app — including full-screen modal routes —
    // rebuilds when the appearance or chat input choice changes.
    return MultiBlocProvider(
      providers: [
        BlocProvider<AppearanceCubit>(
          create: (_) => AppearanceCubit(
            store: getIt<AppearanceStore>(),
            initialMode: initialAppearance,
          ),
        ),
        BlocProvider<ChatInputModeCubit>(
          create: (_) => ChatInputModeCubit(
            store: getIt<ChatInputModeStore>(),
            initialMode: initialChatInputMode,
          ),
        ),
      ],
      child: const _SesoriAppShell(),
    );
  }
}

class const _SesoriAppShell() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<AppearanceCubit>().state.themeMode;

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.loc.appTitle,
      themeMode: themeMode,
      theme: buildPregoThemeData(brightness: Brightness.light),
      darkTheme: buildPregoThemeData(brightness: Brightness.dark),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: appRouter,
      // Legacy UI dependencies still need the SDK theme/localization types.
      // ignore: deprecated_member_use
      builder: (context, child) => MaterialUiCompatibilityBridge(
        // ignore: deprecated_member_use
        child: CupertinoUiCompatibilityBridge(
          child: VoiceFieldsScope(
            createCubit: () => VoiceFieldsCubit(
              service: getIt<VoiceTranscriptionService>(),
              connectionService: getIt<ConnectionService>(),
              authSession: getIt<AuthSession>(),
            ),
            child: BlocProvider(
              // Provides the connection cubit app-wide (above the router) so every
              // screen's `ConnectionBanner.maybeFor` can watch it. There is no visual
              // overlay any more — the bridge-offline and connection-lost states
              // surface as an inline banner in each screen's top navigation.
              create: (_) => ConnectionOverlayCubit(
                getIt<ConnectionService>(),
                getIt<RegisteredBridgesService>(),
                bridgeRestartTracker: getIt<BridgeRestartTracker>(),
              ),
              child: BlocProvider(
                create: (_) => SseToastCubit(
                  connectionService: getIt<ConnectionService>(),
                  routeSource: getIt<RouteSource>(),
                  chatService: getIt<SesoriChatService>(),
                ),
                child: SseToastListener(
                  navigatorKey: appRootNavigatorKey,
                  child: MultiBlocProvider(
                    providers: [
                      // App-wide so every "how to update" action opens the steps
                      // for the kind of bridge that is connected.
                      BlocProvider(
                        create: (_) => BridgeKindCubit(connectionService: getIt<ConnectionService>()),
                      ),
                      // App-wide, so the Settings gear's dot and the Bridge
                      // settings row share one offer.
                      BlocProvider(
                        create: (_) => DesktopRestartOfferCubit(
                          connectionService: getIt<ConnectionService>(),
                          repository: getIt<DesktopUpdateOfferRepository>(),
                          restartImpactRepository: getIt<RestartImpactRepository>(),
                          sseEventTracker: getIt<SseEventTracker>(),
                          activeBridgeLocality: getIt<ActiveBridgeLocality>(),
                          productAnalyticsService: getIt<ProductAnalyticsService>(),
                          bridgeRestartTracker: getIt<BridgeRestartTracker>(),
                        ),
                      ),
                      BlocProvider(
                        create: (_) => HostUpdateCubit(
                          connectionService: getIt<ConnectionService>(),
                          repository: getIt<HostUpdateRepository>(),
                          restartImpactRepository: getIt<RestartImpactRepository>(),
                          activeBridgeLocality: getIt<ActiveBridgeLocality>(),
                          bridgeRestartTracker: getIt<BridgeRestartTracker>(),
                          hostRestartService: getIt<HostRestartService>(),
                        ),
                      ),
                      BlocProvider(
                        create: (_) => FeedbackPromptCubit(
                          routeSource: getIt<RouteSource>(),
                          feedbackPromptService: getIt<FeedbackPromptService>(),
                          appReviewClient: getIt<AppReviewClient>(),
                          productAnalyticsService: getIt<ProductAnalyticsService>(),
                        ),
                      ),
                      BlocProvider(
                        create: (_) => FounderCallPromptCubit(founderCallService: getIt<FounderCallService>()),
                      ),
                      BlocProvider(
                        create: (_) => FeedbackSheetCubit(
                          appReviewClient: getIt<AppReviewClient>(),
                          feedbackRepository: getIt<FeedbackRepository>(),
                          feedbackPromptService: getIt<FeedbackPromptService>(),
                          productAnalyticsService: getIt<ProductAnalyticsService>(),
                          source: FeedbackSource.automatic,
                        ),
                      ),
                    ],
                    child: FeedbackPromptListener(
                      navigatorKey: appRootNavigatorKey,
                      voiceInputScopeBuilder: ({required child}) => FeedbackVoiceInputScope(child: child),
                      child: FounderCallPromptListener(
                        navigatorKey: appRootNavigatorKey,
                        openExternalLink: openExternalLink,
                        // Archives, launches and their alerts live in the router's
                        // signed-in SessionScope.
                        child: BlocProvider(
                          create: (_) => ComputerAlertCubit(
                            registeredBridgesService: getIt<RegisteredBridgesService>(),
                            activeBridgeLocality: getIt<ActiveBridgeLocality>(),
                            selectedComputerService: getIt<SelectedComputerService>(),
                            bridgeSettingsService: getIt<BridgeSettingsService>(),
                          ),
                          child: ComputerAlerts(
                            navigatorKey: appRootNavigatorKey,
                            onSwitchComputer: ({required bridgeId, required source}) => unawaited(
                              getIt<ComputerSwitchDispatcher>().switchTo(bridgeId: bridgeId, source: source),
                            ),
                            child: ImageActionsScope(
                              imageSaver: getIt.get<ImageSaver>,
                              imageClipboard: getIt.get<ImageClipboard>,
                              imageSharer: getIt.get<ImageSharer>,
                              canShareImages: true,
                              child: child ?? const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
