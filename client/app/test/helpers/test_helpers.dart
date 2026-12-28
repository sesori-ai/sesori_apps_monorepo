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
import "package:sesori_dart_core/testing.dart";

import "package:sesori_mobile/core/di/injection.dart";
import "package:sesori_mobile/features/sesori/sesori_home_screen.dart";
import "package:sesori_shared/sesori_shared.dart" show AuthUser;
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
  // The session cubits count good interactions toward the rating sheet.
  if (getIt.isRegistered<FeedbackPromptService>()) {
    getIt.unregister<FeedbackPromptService>();
  }
  getIt.registerSingleton<FeedbackPromptService>(FakeFeedbackPromptService());
  if (getIt.isRegistered<SesoriFunnelAnalyticsService>()) {
    getIt.unregister<SesoriFunnelAnalyticsService>();
  }
  getIt.registerSingleton<SesoriFunnelAnalyticsService>(FakeSesoriFunnelAnalyticsService());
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
  // The computer menu reads other computers' waiting counts when it opens.
  if (getIt.isRegistered<SesoriRepository>()) {
    getIt.unregister<SesoriRepository>();
  }
  final sesoriRepository = _MockSesoriRepository();
  when(() => sesoriRepository.waitingCountOn(bridgeId: any(named: "bridgeId"))).thenAnswer((_) async => null);
  getIt.registerSingleton<SesoriRepository>(sesoriRepository);
  if (getIt.isRegistered<ProjectInventoryService>()) {
    getIt.unregister<ProjectInventoryService>();
  }
  getIt.registerFactory<ProjectInventoryService>(
    () => ProjectInventoryService(
      connectionService: getIt<ConnectionService>(),
      sseEventTracker: getIt<SseEventTracker>(),
      projectListService: getIt<ProjectListService>(),
      registeredBridgesService: getIt<RegisteredBridgesService>(),
      productAnalyticsService: getIt<ProductAnalyticsService>(),
      catalogRescanService: getIt<CatalogRescanService>(),
    ),
  );
}

class _MockSesoriRepository() extends Mock implements SesoriRepository;

class _MockSesoriHomeCubit() extends MockCubit<SesoriHomeState> implements SesoriHomeCubit;

/// Sesori's home before Sesori loads, as the router mounts it: in the
/// signed-in scope, under the computer cubits the signed-in shell provides,
/// built from the services [registerListServices] registers. Without a
/// computer it shows the onboarding.
Widget testHome() {
  final home = _MockSesoriHomeCubit();
  when(() => home.chatRequests).thenAnswer((_) => const Stream<void>.empty());
  whenListen(
    home,
    const Stream<SesoriHomeState>.empty(),
    initialState: const SesoriHomeState.loading(setupUnconfirmed: false),
  );
  final switcher = _MockProfileSwitcherCubit();
  whenListen(
    switcher,
    const Stream<ProfileSwitcherState>.empty(),
    initialState: const ProfileSwitcherState.unavailable(),
  );
  return SessionScope(
    createProjectInventory: getIt.call<ProjectInventoryService>,
    sessionLaunchService: idleSessionLaunchService(),
    alertNavigatorKey: null,
    child: MultiBlocProvider(
      providers: [
        BlocProvider<SesoriHomeCubit>.value(value: home),
        BlocProvider<ProfileSwitcherCubit>.value(value: switcher),
        BlocProvider<WeeklyAllowanceCubit>.value(value: _noWeeklyAllowance()),
        BlocProvider<SettingsCubit>.value(value: testSettingsCubit(account: testAuthUser())),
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
            sesoriRepository: getIt<SesoriRepository>(),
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

class _MockProfileSwitcherCubit() extends MockCubit<ProfileSwitcherState> implements ProfileSwitcherCubit;

class _MockSettingsCubit() extends MockCubit<SettingsState> implements SettingsCubit;

/// The settings cubit as the connect screen reads it: signed in as [account].
SettingsCubit testSettingsCubit({required AuthUser? account}) {
  final cubit = _MockSettingsCubit();
  whenListen(cubit, const Stream<SettingsState>.empty(), initialState: SettingsState(account: account));
  return cubit;
}

class MockDesktopLinkEmailService() extends Mock implements DesktopLinkEmailService;

/// Registers the service behind the connect screen's "Email me the link", so
/// any harness that shows the connect screen can build it. Unregistered by
/// `getIt.reset()` or at the end of the test.
MockDesktopLinkEmailService registerDesktopLinkEmailService() {
  final service = MockDesktopLinkEmailService();
  getIt.registerSingleton<DesktopLinkEmailService>(service);
  addTearDown(() {
    if (getIt.isRegistered<DesktopLinkEmailService>()) getIt.unregister<DesktopLinkEmailService>();
  });
  return service;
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

class _MockWeeklyAllowanceCubit() extends MockCubit<List<HarnessWeeklyAllowance>> implements WeeklyAllowanceCubit;

WeeklyAllowanceCubit _noWeeklyAllowance() {
  final cubit = _MockWeeklyAllowanceCubit();
  whenListen(cubit, const Stream<List<HarnessWeeklyAllowance>>.empty(), initialState: const <HarnessWeeklyAllowance>[]);
  return cubit;
}
