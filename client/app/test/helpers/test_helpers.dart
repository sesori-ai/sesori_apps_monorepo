import "package:bloc_test/bloc_test.dart";
import "package:firebase_analytics/firebase_analytics.dart";
import "package:firebase_crashlytics/firebase_crashlytics.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_svg/flutter_svg.dart";
import "package:flutter_test/flutter_test.dart";
import "package:http/http.dart" as http;
import "package:material_ui/material_ui.dart" show SizedBox, Widget;
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart" show SessionScope;
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/repositories/models/analytics_delivery_result.dart";
import "package:sesori_dart_core/src/services/session_action_service.dart";
import "package:sesori_dart_core/testing.dart";

import "package:sesori_mobile/core/di/injection.dart";
import "package:sesori_mobile/features/sesori/sesori_home_screen.dart";
import "package:sesori_shared/sesori_shared.dart" show FailureReporter, SessionPageRequest;
export "package:sesori_dart_core/testing.dart";

// ---------------------------------------------------------------------------
// Mock classes
// ---------------------------------------------------------------------------

/// A fixed-state [ConnectionOverlayCubit] stand-in for widget tests.
///
/// Screens read the cubit through `ConnectionBanner.maybeFor` to decide
/// whether the top-nav connection banner shows, so any harness that pumps a
/// screen must provide one. Defaults to a connected [ConnectionOverlayHidden]
/// (no banner, chain up); pass e.g. `ConnectionOverlayState.bridgeOffline()`
/// to exercise the banner.
class StubConnectionOverlayCubit({
  ConnectionOverlayState initialState = const ConnectionOverlayState.hidden(connected: true),
}) extends Cubit<ConnectionOverlayState> implements ConnectionOverlayCubit {
  this : super(initialState);

  @override
  void reconnect() {}
}

/// The composer resolves its resting layout (hold-to-talk vs tap-to-type)
/// from [ChatInputModeCubit], so any harness that pumps a composer-bearing
/// screen must provide one. Defaults to the app default, voice-first.
class StubChatInputModeCubit({ChatInputMode initialState = ChatInputMode.voiceFirst})
    extends Cubit<ChatInputMode>
    implements ChatInputModeCubit {
  this : super(initialState);

  @override
  Future<void> select({required ChatInputMode mode}) async => emit(mode);
}

void stubProductAnalyticsService({required MockProductAnalyticsService service}) {
  final states = BehaviorSubject<ProductAnalyticsState>.seeded(ProductAnalyticsState.initial);
  addTearDown(states.close);
  when(
    () => service.logEvent(
      event: any(named: "event"),
      occurredAtUtc: any(named: "occurredAtUtc"),
    ),
  ).thenAnswer((_) async => AnalyticsDeliveryResult.acceptedBySdk);
  when(() => service.state).thenAnswer((_) => states.value);
  when(() => service.stateStream).thenAnswer((_) => states.stream);
}

void registerListServices({
  required MockProjectRepository projectRepository,
}) {
  _registerListServices(projectRepository: projectRepository, productAnalyticsService: null);
}

void registerListServicesWithProductAnalytics({
  required MockProjectRepository projectRepository,
  required MockProductAnalyticsService productAnalyticsService,
}) {
  _registerListServices(
    projectRepository: projectRepository,
    productAnalyticsService: productAnalyticsService,
  );
}

void _registerListServices({
  required MockProjectRepository projectRepository,
  required MockProductAnalyticsService? productAnalyticsService,
}) {
  if (getIt.isRegistered<ProjectListService>()) {
    getIt.unregister<ProjectListService>();
  }
  if (getIt.isRegistered<ProductAnalyticsService>()) {
    getIt.unregister<ProductAnalyticsService>();
  }
  final analyticsService = productAnalyticsService ?? MockProductAnalyticsService();
  stubProductAnalyticsService(service: analyticsService);
  getIt.registerSingleton<ProjectListService>(
    ProjectListService(
      repository: projectRepository,
    ),
  );
  getIt.registerSingleton<ProductAnalyticsService>(analyticsService);
  if (getIt.isRegistered<SessionCleanupService>()) {
    getIt.unregister<SessionCleanupService>();
  }
  // Lazy: callers register their SessionRepository after the list services.
  getIt.registerFactory<SessionCleanupService>(() => SessionCleanupService(repository: getIt<SessionRepository>()));
  if (getIt.isRegistered<SessionActionService>()) {
    getIt.unregister<SessionActionService>();
  }
  getIt.registerFactory<SessionActionService>(
    () => SessionActionService(
      sendTracker: SessionSendTracker(),
      sessionRepository: getIt<SessionRepository>(),
      sessionCleanupService: getIt<SessionCleanupService>(),
      sessionUnseenTracker: getIt<SessionUnseenTracker>(),
      failureReporter: getIt<FailureReporter>(),
      selectedComputerService: FakeSelectedComputerService(),
      productAnalyticsService: getIt<ProductAnalyticsService>(),
      pluginRepository: MockPluginRepository(),
    ),
  );
  // The session cubits count good interactions toward the rating sheet.
  if (getIt.isRegistered<FeedbackPromptService>()) {
    getIt.unregister<FeedbackPromptService>();
  }
  getIt.registerSingleton<FeedbackPromptService>(FakeFeedbackPromptService());
  // The list cubits project the catalog scan onto their state, so every test
  // that renders a list needs one. Registered here rather than per test file
  // because it is a dependency of the lists themselves, not of any one screen.
  if (getIt.isRegistered<CatalogRescanService>()) {
    getIt.unregister<CatalogRescanService>();
  }
  getIt.registerSingleton<CatalogRescanService>(FakeCatalogRescanService());
  if (getIt.isRegistered<SelectedComputerService>()) {
    getIt.unregister<SelectedComputerService>();
  }
  getIt.registerSingleton<SelectedComputerService>(FakeSelectedComputerService());
  if (getIt.isRegistered<ActiveBridgeLocality>()) {
    getIt.unregister<ActiveBridgeLocality>();
  }
  getIt.registerSingleton<ActiveBridgeLocality>(const FakeActiveBridgeLocality());
  if (getIt.isRegistered<ProjectInventoryService>()) {
    getIt.unregister<ProjectInventoryService>();
  }
  getIt.registerFactory<ProjectInventoryService>(
    () => ProjectInventoryService(
      projectRepository: getIt<ProjectRepository>(),
      connectionService: getIt<ConnectionService>(),
      sseEventTracker: getIt<SseEventTracker>(),
      projectListService: getIt<ProjectListService>(),
      sessionUnseenTracker: getIt<SessionUnseenTracker>(),
      registeredBridgesService: getIt<RegisteredBridgesService>(),
      productAnalyticsService: getIt<ProductAnalyticsService>(),
      failureReporter: getIt<FailureReporter>(),
      catalogRescanService: getIt<CatalogRescanService>(),
    ),
  );
  if (getIt.isRegistered<SessionWindowService>()) {
    getIt.unregister<SessionWindowService>();
  }
  // The test bridges predate session pages: the window lists each project.s
  // sessions through [projectRepository], as the screens stub them.
  getIt.registerFactoryParam<SessionWindowService, AllSessionsMode, ProjectInventoryService>(
    (mode, projectInventory) => SessionWindowService(
      mode: mode,
      projectInventory: projectInventory,
      sessionRepository: _PagelessSessionRepository(),
      projectRepository: projectRepository,
      connectionService: getIt<ConnectionService>(),
      sseEventTracker: getIt<SseEventTracker>(),
      sessionUnseenTracker: getIt<SessionUnseenTracker>(),
      productAnalyticsService: getIt<ProductAnalyticsService>(),
      catalogRescanService: getIt<CatalogRescanService>(),
    ),
  );
}

class _PagelessSessionRepository() extends Mock implements SessionRepository {
  @override
  Future<SessionPageResult> getSessionPage({required SessionPageRequest request}) async =>
      const SessionPageUnsupported();
}

/// A computer with no watched pull requests, so the home's button stays hidden.
/// A list repository answering that nothing is watched.
PullRequestWatchRepository noPullRequestWatches() {
  final repository = MockPullRequestWatchRepository();
  when(repository.listWatches).thenAnswer((_) async => const PullRequestWatchListSuccess(watches: []));
  return repository;
}

class _MockSesoriHomeCubit() extends MockCubit<SesoriHomeState> implements SesoriHomeCubit;

/// Sesori's home before Sesori loads, as the router mounts it: in the
/// signed-in scope, under the computer cubits the signed-in shell provides,
/// built from the services [registerListServices] registers. Without a
/// computer it shows the onboarding.
Widget testHome() {
  final home = _MockSesoriHomeCubit();
  whenListen(home, const Stream<SesoriHomeState>.empty(), initialState: const SesoriHomeState.loading());
  return SessionScope(
    pullRequestWatchRepository: noPullRequestWatches(),
    sessionRepository: MockSessionRepository(),
    createProjectInventory: getIt.call<ProjectInventoryService>,
    createSessionWindow: ({required mode, required projectInventory}) =>
        getIt<SessionWindowService>(param1: mode, param2: projectInventory),
    sessionCleanupService: SessionCleanupService(repository: MockSessionRepository()),
    sessionLaunchService: idleSessionLaunchService(),
    connectionService: getIt<ConnectionService>(),
    alertNavigatorKey: null,
    child: MultiBlocProvider(
      providers: [
        BlocProvider<SesoriHomeCubit>.value(value: home),
        BlocProvider(
          create: (_) => BridgeIdentityCubit(
            registeredBridgesService: getIt<RegisteredBridgesService>(),
            connectionService: getIt<ConnectionService>(),
            selectedComputerService: getIt<SelectedComputerService>(),
          ),
        ),
        BlocProvider(
          create: (_) => ComputerSwitcherCubit(
            registeredBridgesService: getIt<RegisteredBridgesService>(),
            connectionService: getIt<ConnectionService>(),
            selectedComputerService: getIt<SelectedComputerService>(),
            activeBridgeLocality: getIt<ActiveBridgeLocality>(),
          ),
        ),
      ],
      child: SesoriHomeView(
        chatBuilder: ({required projectId, required sessionId}) => const SizedBox.shrink(),
        onSwitchComputer: ({required bridgeId, required source}) {},
        onManageComputers: ({required context}) {},
      ),
    ),
  );
}

class MockFirebaseCrashlytics() extends Mock implements FirebaseCrashlytics;

class MockFirebaseAnalytics() extends Mock implements FirebaseAnalytics;

// ---------------------------------------------------------------------------
// Fake classes — for registerFallbackValue
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// registerAllFallbackValues
// ---------------------------------------------------------------------------

/// Registers all fallback values required by mocktail argument matchers.
///
/// Call once in [setUpAll] before any test group that uses [any()] or
/// [captureAny()] for [ServerConnectionConfig] or [Uri] parameters.
void registerAllFallbackValues() {
  registerCoreFallbackValues();
  registerFallbackValue(http.MultipartFile.fromString("audio", ""));
  registerFallbackValue(AuthProvider.github);
}

/// Finds the brand artwork [PregoBrandLogo] draws for [pluginId].
///
/// Matched by asset rather than by rendered pixels: the artwork is what the
/// component promises for a harness it knows, and loading it would mean
/// decoding an SVG per assertion. Monochrome marks ship a `_light` and a
/// `_dark` export, so the basename is matched with that optional suffix.
Finder findBrandLogo(String pluginId) => find.byWidgetPredicate((widget) {
  if (widget is! SvgPicture) return false;
  final loader = widget.bytesLoader;
  return loader is SvgAssetLoader &&
      RegExp("/${RegExp.escape(pluginId)}(_light|_dark)?\\.svg\$").hasMatch(loader.assetName);
}, description: "brand artwork for $pluginId");
