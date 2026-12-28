import "dart:async";

import "package:flutter_test/flutter_test.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/core/di/analytics_runtime_bootstrap.dart";
import "package:sesori_mobile/features/splash/startup_failed_app.dart";
import "package:sesori_mobile/main.dart";

class MockLocalNotificationClient() extends Mock implements LocalNotificationClient;

class MockPushMessagingSource() extends Mock implements PushMessagingSource;

class MockNotificationRegistrationService() extends Mock implements NotificationRegistrationService;

class MockForegroundNotificationDispatcher() extends Mock implements ForegroundNotificationDispatcher;

class MockNotificationOpenDispatcher() extends Mock implements NotificationOpenDispatcher;

class MockConnectionNotificationObservationService() extends Mock implements ConnectionNotificationObservationService;

void main() {
  testWidgets("notification and UI startup do not await the analytics crawl gate", (tester) async {
    final events = <String>[];
    final crawlGate = Completer<AnalyticsStoreCrawlGate>();
    final singularGateApplied = Completer<void>();
    final startupStarted = Completer<void>();
    final allowStartupFinish = Completer<void>();

    Future<AnalyticsRuntimeBootstrap> configureDependencies() async {
      events.add("configureDependencies");
      return AnalyticsRuntimeBootstrap(
        capability: const AnalyticsRuntimeCapability.enabled(),
        crawlGate: crawlGate.future,
      );
    }

    void prepareSingularAttribution() => events.add("singularAttribution.prepare");

    void applySingularCrawlGate({required AnalyticsStoreCrawlGate crawlGate}) {
      events.add("singularAttribution.${crawlGate.name}");
      singularGateApplied.complete();
    }

    void startAttribution() => events.add("attribution");

    Future<void> startProductAnalytics() async => events.add("productAnalytics");

    Future<void> startAnalyticsRouteListener() async => events.add("analyticsRoutes");

    Future<void> startNotificationStartup() async {
      events.add("notificationStartup.start");
      startupStarted.complete();
      await allowStartupFinish.future;
      events.add("notificationStartup.done");
    }

    Future<AppearanceMode> readAppearance() async {
      events.add("readAppearance");
      return AppearanceMode.dark;
    }

    Future<ChatInputMode> readChatInputMode() async {
      events.add("readChatInputMode");
      return ChatInputMode.voiceFirst;
    }

    void runAppFn(Widget app) {
      events.add("runApp");
      final scope = app as GlassAdaptiveScope;
      expect(scope.minQuality, GlassQuality.minimal);
      expect(scope.initialQuality, GlassQuality.standard);
      expect(scope.maxQuality, GlassQuality.standard);
      expect(scope.allowStepUp, isTrue);
      expect(scope.targetFrameMs, 16);
      expect(scope.onQualityChanged, isNotNull);
    }

    await bootstrapSesoriApp(
      shouldInitializeFirebase: true,
      testMode: false,
      prepareDisplayFn: () async {},
      configureDependenciesFn: configureDependencies,
      prepareSingularAttributionFn: prepareSingularAttribution,
      applySingularCrawlGateFn: applySingularCrawlGate,
      startAttributionFn: startAttribution,
      startProductAnalyticsFn: startProductAnalytics,
      startFeedbackPromptFn: () {},
      startFounderCallFn: () {},
      startGoneComputerFn: () {},
      startAnalyticsRouteListenerFn: startAnalyticsRouteListener,
      startNotificationStartupFn: startNotificationStartup,
      readAppearanceFn: readAppearance,
      readChatInputModeFn: readChatInputMode,
      runAppFn: runAppFn,
      reportStartupFailureFn: ({required error, required stackTrace}) {},
      retryStartupFn: () async {},
    );

    // The shipped wrapper installs the Material resolver, not the OS fallback.
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(brightness),
          theme: ThemeData(brightness: brightness),
          home: MediaQuery(
            data: MediaQueryData(
              platformBrightness: brightness == Brightness.light ? Brightness.dark : Brightness.light,
              disableAnimations: true,
            ),
            child: Builder(
              builder: (context) {
                expect(GlassTheme.brightnessOf(context), brightness);
                expect(GlassAccessibilityData.of(context).reduceMotion, isTrue);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
    }

    await startupStarted.future.timeout(const Duration(seconds: 2));

    expect(events, [
      "configureDependencies",
      "singularAttribution.prepare",
      "productAnalytics",
      "analyticsRoutes",
      "notificationStartup.start",
      // The persisted preferences are restored before the first frame, so the
      // app never launches in the wrong appearance.
      "readAppearance",
      "readChatInputMode",
      "runApp",
    ]);

    crawlGate.complete(AnalyticsStoreCrawlGate.suspend);
    await singularGateApplied.future.timeout(const Duration(seconds: 2));
    allowStartupFinish.complete();
    await tester.pump();

    expect(
      events,
      [
        "configureDependencies",
        "singularAttribution.prepare",
        "productAnalytics",
        "analyticsRoutes",
        "notificationStartup.start",
        "readAppearance",
        "readChatInputMode",
        "runApp",
        "singularAttribution.suspend",
        "attribution",
        "notificationStartup.done",
      ],
    );
  });

  test("Singular gate application failure does not block app bootstrap", () async {
    final events = <String>[];
    final singularGateAttempted = Completer<void>();

    await bootstrapSesoriApp(
      shouldInitializeFirebase: false,
      testMode: false,
      prepareDisplayFn: () async {},
      configureDependenciesFn: () async {
        events.add("configureDependencies");
        return AnalyticsRuntimeBootstrap(
          capability: const AnalyticsRuntimeCapability.disabled(
            reason: AnalyticsRuntimeDisabledReason.analyticsSinkUnavailable,
          ),
          crawlGate: Future.value(AnalyticsStoreCrawlGate.allow),
        );
      },
      prepareSingularAttributionFn: () => events.add("singularAttribution.prepare"),
      applySingularCrawlGateFn: ({required crawlGate}) {
        events.add("singularAttribution.${crawlGate.name}");
        singularGateAttempted.complete();
        throw StateError("startup failed");
      },
      startAttributionFn: () => events.add("attribution"),
      startProductAnalyticsFn: () async => events.add("productAnalytics"),
      startFeedbackPromptFn: () {},
      startFounderCallFn: () {},
      startGoneComputerFn: () {},
      startAnalyticsRouteListenerFn: () async => events.add("analyticsRoutes"),
      startNotificationStartupFn: () async => events.add("notificationStartup"),
      readAppearanceFn: () async => AppearanceMode.system,
      readChatInputModeFn: () async => ChatInputMode.textFirst,
      runAppFn: (_) => events.add("runApp"),
      reportStartupFailureFn: ({required error, required stackTrace}) {},
      retryStartupFn: () async {},
    );
    await singularGateAttempted.future.timeout(const Duration(seconds: 2));

    expect(events, [
      "configureDependencies",
      "singularAttribution.prepare",
      "productAnalytics",
      "analyticsRoutes",
      "runApp",
      "singularAttribution.allow",
    ]);
  });

  for (final hangs in [true, false]) {
    testWidgets("startup that ${hangs ? "never finishes" : "throws"} before the first frame shows the retry screen", (
      tester,
    ) async {
      Widget? launchedApp;

      unawaited(
        bootstrapSesoriApp(
          shouldInitializeFirebase: false,
          testMode: false,
          prepareDisplayFn: () async {},
          configureDependenciesFn: () =>
              hangs ? Completer<AnalyticsRuntimeBootstrap>().future : Future.error(StateError("DI failed")),
          prepareSingularAttributionFn: () {},
          applySingularCrawlGateFn: ({required crawlGate}) {},
          startAttributionFn: () {},
          startProductAnalyticsFn: () async {},
          startFeedbackPromptFn: () {},
          startFounderCallFn: () {},
          startGoneComputerFn: () {},
          startAnalyticsRouteListenerFn: () async {},
          startNotificationStartupFn: () async {},
          readAppearanceFn: () async => AppearanceMode.system,
          readChatInputModeFn: () async => ChatInputMode.textFirst,
          runAppFn: (app) => launchedApp = app,
          reportStartupFailureFn: ({required error, required stackTrace}) {},
          retryStartupFn: () async {},
        ),
      );
      await tester.pump(preFirstFrameTimeout);

      expect(launchedApp, isA<StartupFailedApp>());
      await tester.pumpWidget(launchedApp ?? const SizedBox());
      expect(find.text("Sesori couldn't finish starting."), findsOneWidget);
      expect(find.text("Retry"), findsOneWidget);
    });
  }

  testWidgets("Retry after a slow startup waits on the same attempt instead of starting again", (tester) async {
    final dependencies = Completer<AnalyticsRuntimeBootstrap>();
    var configureCalls = 0;
    var resetCalls = 0;
    Widget? launchedApp;

    unawaited(
      bootstrapSesoriApp(
        shouldInitializeFirebase: false,
        testMode: false,
        prepareDisplayFn: () async {},
        configureDependenciesFn: () {
          configureCalls++;
          return dependencies.future;
        },
        prepareSingularAttributionFn: () {},
        applySingularCrawlGateFn: ({required crawlGate}) {},
        startAttributionFn: () {},
        startProductAnalyticsFn: () async {},
        startFeedbackPromptFn: () {},
        startFounderCallFn: () {},
        startGoneComputerFn: () {},
        startAnalyticsRouteListenerFn: () async {},
        startNotificationStartupFn: () async {},
        readAppearanceFn: () async => AppearanceMode.system,
        readChatInputModeFn: () async => ChatInputMode.textFirst,
        runAppFn: (app) => launchedApp = app,
        reportStartupFailureFn: ({required error, required stackTrace}) {},
        retryStartupFn: () async => resetCalls++,
      ),
    );
    await tester.pump(preFirstFrameTimeout);
    final failedApp = launchedApp;
    if (failedApp is! StartupFailedApp) fail("expected the retry screen, got $failedApp");

    final retry = failedApp.onRetry();
    dependencies.complete(
      AnalyticsRuntimeBootstrap(
        capability: const AnalyticsRuntimeCapability.disabled(
          reason: AnalyticsRuntimeDisabledReason.analyticsSinkUnavailable,
        ),
        crawlGate: Future.value(AnalyticsStoreCrawlGate.allow),
      ),
    );
    await retry;

    expect(launchedApp, isA<GlassAdaptiveScope>());
    expect(configureCalls, 1);
    expect(resetCalls, 0);
  });

  testWidgets("display setup and dependency setup share one first-frame deadline", (tester) async {
    Widget? launchedApp;

    unawaited(
      bootstrapSesoriApp(
        shouldInitializeFirebase: false,
        testMode: false,
        prepareDisplayFn: () => Completer<void>().future,
        configureDependenciesFn: () => Completer<AnalyticsRuntimeBootstrap>().future,
        prepareSingularAttributionFn: () {},
        applySingularCrawlGateFn: ({required crawlGate}) {},
        startAttributionFn: () {},
        startProductAnalyticsFn: () async {},
        startFeedbackPromptFn: () {},
        startFounderCallFn: () {},
        startGoneComputerFn: () {},
        startAnalyticsRouteListenerFn: () async {},
        startNotificationStartupFn: () async {},
        readAppearanceFn: () async => AppearanceMode.system,
        readChatInputModeFn: () async => ChatInputMode.textFirst,
        runAppFn: (app) => launchedApp = app,
        reportStartupFailureFn: ({required error, required stackTrace}) {},
        retryStartupFn: () async {},
      ),
    );
    await tester.pump(preFirstFrameTimeout);

    expect(launchedApp, isA<StartupFailedApp>());
  });

  testWidgets("a startup step's own TimeoutException is a failure, so Retry restarts setup", (tester) async {
    var resetCalls = 0;
    Widget? launchedApp;

    await bootstrapSesoriApp(
      shouldInitializeFirebase: false,
      testMode: false,
      prepareDisplayFn: () async {},
      configureDependenciesFn: () => Future.error(TimeoutException("step timed out")),
      prepareSingularAttributionFn: () {},
      applySingularCrawlGateFn: ({required crawlGate}) {},
      startAttributionFn: () {},
      startProductAnalyticsFn: () async {},
      startFeedbackPromptFn: () {},
      startFounderCallFn: () {},
      startGoneComputerFn: () {},
      startAnalyticsRouteListenerFn: () async {},
      startNotificationStartupFn: () async {},
      readAppearanceFn: () async => AppearanceMode.system,
      readChatInputModeFn: () async => ChatInputMode.textFirst,
      runAppFn: (app) => launchedApp = app,
      reportStartupFailureFn: ({required error, required stackTrace}) {},
      retryStartupFn: () async => resetCalls++,
    );
    final failedApp = launchedApp;
    if (failedApp is! StartupFailedApp) fail("expected the retry screen, got $failedApp");

    await failedApp.onRetry();

    expect(resetCalls, 1);
  });

  for (final testMode in [false, true]) {
    test("test mode $testMode ${testMode ? "skips" : "starts"} the automatic prompts and "
        "${testMode ? "leads with typing" : "keeps the stored input mode"}", () async {
      final events = <String>[];
      late Widget launchedApp;

      await bootstrapSesoriApp(
        shouldInitializeFirebase: false,
        testMode: testMode,
        prepareDisplayFn: () async {},
        configureDependenciesFn: () async => AnalyticsRuntimeBootstrap(
          capability: const AnalyticsRuntimeCapability.disabled(
            reason: AnalyticsRuntimeDisabledReason.analyticsSinkUnavailable,
          ),
          crawlGate: Future.value(AnalyticsStoreCrawlGate.allow),
        ),
        prepareSingularAttributionFn: () {},
        applySingularCrawlGateFn: ({required crawlGate}) {},
        startAttributionFn: () {},
        startProductAnalyticsFn: () async {},
        startFeedbackPromptFn: () => events.add("feedbackPrompt"),
        startFounderCallFn: () => events.add("founderCall"),
        startGoneComputerFn: () {},
        startAnalyticsRouteListenerFn: () async {},
        startNotificationStartupFn: () async {},
        readAppearanceFn: () async => AppearanceMode.system,
        readChatInputModeFn: () async => ChatInputMode.voiceFirst,
        runAppFn: (app) => launchedApp = app,
        reportStartupFailureFn: ({required error, required stackTrace}) {},
        retryStartupFn: () async {},
      );

      final app = (launchedApp as GlassAdaptiveScope).child as SesoriApp;
      if (testMode) {
        expect(events, isEmpty);
        expect(app.initialChatInputMode, ChatInputMode.textFirst);
      } else {
        expect(events, ["feedbackPrompt", "founderCall"]);
        expect(app.initialChatInputMode, ChatInputMode.voiceFirst);
      }
    });
  }

  test("notification startup initializes adapters before starting dispatchers", () async {
    final events = <String>[];
    final localNotificationClient = MockLocalNotificationClient();
    final pushMessagingSource = MockPushMessagingSource();
    final registrationService = MockNotificationRegistrationService();
    final foregroundDispatcher = MockForegroundNotificationDispatcher();
    final openDispatcher = MockNotificationOpenDispatcher();
    final observationService = MockConnectionNotificationObservationService();

    Future<void> recordLocalInitialize(_) async => events.add("local.initialize");

    Future<void> recordPushInitialize(_) async => events.add("push.initialize");

    Future<void> recordRegistrationStart(_) async => events.add("registration.start");

    Future<void> recordForegroundStart(_) async => events.add("foreground.start");

    Future<void> recordOpenStart(_) async => events.add("open.start");

    when(localNotificationClient.initialize).thenAnswer(recordLocalInitialize);
    when(pushMessagingSource.initialize).thenAnswer(recordPushInitialize);
    when(registrationService.start).thenAnswer(recordRegistrationStart);
    when(foregroundDispatcher.start).thenAnswer(recordForegroundStart);
    when(openDispatcher.start).thenAnswer(recordOpenStart);
    when(observationService.start).thenAnswer((_) async => events.add("observation.start"));

    await startNotificationStartup(
      localNotificationClient: localNotificationClient,
      pushMessagingSource: pushMessagingSource,
      notificationRegistrationService: registrationService,
      foregroundNotificationDispatcher: foregroundDispatcher,
      notificationOpenDispatcher: openDispatcher,
      connectionNotificationObservationService: observationService,
    );

    expect(events, [
      "local.initialize",
      "push.initialize",
      "registration.start",
      "foreground.start",
      "open.start",
      "observation.start",
    ]);
  });

  test("later notification startup steps still run if registration fails", () async {
    final events = <String>[];
    final localNotificationClient = MockLocalNotificationClient();
    final pushMessagingSource = MockPushMessagingSource();
    final registrationService = MockNotificationRegistrationService();
    final foregroundDispatcher = MockForegroundNotificationDispatcher();
    final openDispatcher = MockNotificationOpenDispatcher();
    final observationService = MockConnectionNotificationObservationService();

    when(localNotificationClient.initialize).thenAnswer((_) async => events.add("local.initialize"));
    when(pushMessagingSource.initialize).thenAnswer((_) async => events.add("push.initialize"));
    when(registrationService.start).thenAnswer((_) async {
      events.add("registration.start");
      throw Exception("boom");
    });
    when(foregroundDispatcher.start).thenAnswer((_) async => events.add("foreground.start"));
    when(openDispatcher.start).thenAnswer((_) async => events.add("open.start"));
    when(observationService.start).thenAnswer((_) async => events.add("observation.start"));

    await startNotificationStartup(
      localNotificationClient: localNotificationClient,
      pushMessagingSource: pushMessagingSource,
      notificationRegistrationService: registrationService,
      foregroundNotificationDispatcher: foregroundDispatcher,
      notificationOpenDispatcher: openDispatcher,
      connectionNotificationObservationService: observationService,
    );

    expect(events, [
      "local.initialize",
      "push.initialize",
      "registration.start",
      "foreground.start",
      "open.start",
      "observation.start",
    ]);
  });
}
