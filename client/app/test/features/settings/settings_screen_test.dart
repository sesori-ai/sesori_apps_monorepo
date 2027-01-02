import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:get_it/get_it.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:package_info_plus/package_info_plus.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/core/platform/package_info_client.dart";
import "package:sesori_mobile/core/routing/app_router.dart";
import "package:sesori_mobile/features/settings/computers_screen.dart";
import "package:sesori_mobile/features/settings/profile_screen.dart";
import "package:sesori_mobile/features/settings/settings_screen.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/test_helpers.dart";

/// Reads no waiting counts, as if every other computer were unreachable.
class _NoCountsSesoriRepository() extends Fake implements SesoriRepository {
  @override
  Future<int?> waitingCountOn({required String bridgeId}) async => null;
}

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockSesoriAgentsService() extends Mock implements SesoriAgentsService;

/// An [AuthSession] with valid local tokens but no cached [AuthUser]: the
/// state splash leaves behind when `restoreLocalSession()` finds no stored
/// user, so `SettingsCubit.account` stays null.
class _StubAuthSession() extends Mock implements AuthSession {
  final BehaviorSubject<AuthState> _authState = BehaviorSubject.seeded(const AuthState.unauthenticated());

  @override
  ValueStream<AuthState> get authStateStream => _authState.stream;

  @override
  AuthState get currentState => _authState.value;
}

class _MockNotificationRegistrationService() extends Mock implements NotificationRegistrationService;

class _MockAccountDeletionService() extends Mock implements AccountDeletionService;

class _MockAppearanceStore() extends Mock implements AppearanceStore;

class _MockChatInputModeStore() extends Mock implements ChatInputModeStore;

class _MockUrlLauncher() extends Mock implements UrlLauncher;

class _MockLegalRepository() extends Mock implements LegalRepository;

class _MockBridgeSettingsService() extends Mock implements BridgeSettingsService;

class _MockAppReviewClient() extends Mock implements AppReviewClient;

class _MockFeedbackRepository() extends Mock implements FeedbackRepository;

class _MockComputerSwitchDispatcher() extends Mock implements ComputerSwitchDispatcher;

class _MockOmnioRepository() extends Mock implements OmnioRepository;

const _connectionConfig = ServerConnectionConfig(relayUrl: "relay.example.com", authToken: null, bridgeId: null);
const _health = HealthResponse(healthy: true, version: "test", filesystemAccessDegraded: false);
const _connected = ConnectionStatus.connected(config: _connectionConfig, health: _health);

Widget _app({
  required AppearanceCubit appearance,
  ChatInputModeCubit? chatInputMode,
  DesktopRestartOfferState desktopRestart = const DesktopRestartOfferState.hidden(),
  HostUpdateState hostUpdate = const HostUpdateState.hidden(),
  ConnectionOverlayState overlay = const ConnectionOverlayState.hidden(connected: true),
}) {
  final router = GoRouter(
    navigatorKey: appRootNavigatorKey,
    routes: [
      GoRoute(
        path: "/",
        builder: (context, state) => BlocProvider<ConnectionOverlayCubit>.value(
          value: StubConnectionOverlayCubit(initialState: overlay),
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: "/settings/profile",
        builder: (context, state) => BlocProvider<ConnectionOverlayCubit>.value(
          value: StubConnectionOverlayCubit(),
          child: const ProfileScreen(),
        ),
      ),
      GoRoute(
        path: "/settings/computers",
        builder: (context, state) => BlocProvider<ConnectionOverlayCubit>.value(
          value: StubConnectionOverlayCubit(),
          child: const ComputersScreen(),
        ),
      ),
      GoRoute(
        path: "/settings/notifications",
        builder: (context, state) => const Scaffold(body: Text("notifications-route")),
      ),
      GoRoute(
        path: "/settings/default-input",
        builder: (context, state) => const Scaffold(body: Text("default-input-route")),
      ),
      GoRoute(
        path: "/settings/harnesses",
        builder: (context, state) => const Scaffold(body: Text("harnesses-route")),
      ),
    ],
  );

  return MultiBlocProvider(
    providers: [
      BlocProvider<AppearanceCubit>.value(value: appearance),
      BlocProvider<DesktopRestartOfferCubit>(create: (_) => testDesktopRestartOfferCubit(state: desktopRestart)),
      BlocProvider<HostUpdateCubit>(create: (_) => testHostUpdateCubit(state: hostUpdate)),
      if (chatInputMode != null)
        BlocProvider<ChatInputModeCubit>.value(value: chatInputMode)
      else
        BlocProvider<ChatInputModeCubit>(create: (_) => StubChatInputModeCubit()),
      BlocProvider(create: (_) => testBridgeKindCubit(kind: null)),
      // The signed-in shell provides the computer switcher above Settings.
      BlocProvider(
        create: (_) => ComputerSwitcherCubit(
          registeredBridgesService: GetIt.instance<RegisteredBridgesService>(),
          connectionService: GetIt.instance<ConnectionService>(),
          selectedComputerService: GetIt.instance<SelectedComputerService>(),
          activeBridgeLocality: GetIt.instance<ActiveBridgeLocality>(),
          sesoriRepository: _NoCountsSesoriRepository(),
        ),
      ),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

/// Gives the screen room to lay out every section, so rows below the fold are
/// tappable without scrolling.
void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  late AppearanceCubit appearance;
  late _StubAuthSession authSession;
  late _MockNotificationRegistrationService notificationRegistrationService;
  late _MockUrlLauncher urlLauncher;
  late MockFounderCallService founderCallService;
  late _MockLegalRepository legalRepository;
  late _MockAccountDeletionService accountDeletionService;
  late MockProductAnalyticsService productAnalyticsService;
  late BehaviorSubject<ProductAnalyticsState> productAnalyticsStates;
  late _MockBridgeSettingsService bridgeSettingsService;
  late MockConnectionService connectionService;
  late BehaviorSubject<ConnectionStatus> connectionStatuses;
  late MockRegisteredBridgesService registeredBridges;
  late _MockComputerSwitchDispatcher computerSwitchDispatcher;
  late _MockOmnioRepository omnioRepository;

  setUpAll(() {
    registerFallbackValue(ComputerSwitchSource.settings);
    registerFallbackValue(Uri());
    registerFallbackValue(UrlLaunchMode.externalApp);
    registerFallbackValue(AppearanceMode.system);
    registerFallbackValue(ChatInputMode.voiceFirst);
    registerFallbackValue(LegalDocument.terms);
    registerFallbackValue(ProductAnalyticsPreference.disabled);
    registerFallbackValue(const ProductAnalyticsEvent.analyticsSchemaReady());
    registerFallbackValue(DateTime.utc(2026));
    registerFallbackValue(FounderCallSurface.settings);
  });

  setUp(() async {
    PackageInfo.setMockInitialValues(
      appName: "Sesori",
      packageName: "com.sesori.app",
      version: "1.0.0",
      buildNumber: "1",
      buildSignature: "",
    );

    await GetIt.instance.reset();
    // Reads the mock package info set above.
    GetIt.instance.registerSingleton<PackageInfoClient>(PackageInfoClient());
    connectionStatuses = BehaviorSubject.seeded(_connected);
    connectionService = MockConnectionService();
    when(() => connectionService.currentStatus).thenAnswer((_) => connectionStatuses.value);
    when(() => connectionService.status).thenAnswer((_) => connectionStatuses.stream);
    when(() => connectionService.events).thenAnswer((_) => const Stream<SseEvent>.empty());
    GetIt.instance.registerSingleton<ConnectionService>(connectionService);
    GetIt.instance.registerSingleton<CatalogRescanService>(FakeCatalogRescanService());

    authSession = _StubAuthSession();
    when(authSession.logoutCurrentDevice).thenAnswer((_) async {});
    GetIt.instance.registerSingleton<AuthSession>(authSession);

    notificationRegistrationService = _MockNotificationRegistrationService();
    when(notificationRegistrationService.unregisterCurrentDevice).thenAnswer((_) async {});
    when(notificationRegistrationService.resumeRegistrationAfterFailedLogout).thenAnswer((_) async {});
    GetIt.instance.registerSingleton<NotificationRegistrationService>(notificationRegistrationService);

    productAnalyticsStates = BehaviorSubject.seeded(
      const ProductAnalyticsState(
        preference: ProductAnalyticsPreferenceKnown(
          preference: ProductAnalyticsPreference.enabled,
        ),
        synchronization: ProductAnalyticsSynchronized(),
        availability: ProductAnalyticsActive(),
      ),
    );
    productAnalyticsService = MockProductAnalyticsService();
    stubProductAnalyticsService(service: productAnalyticsService);
    when(() => productAnalyticsService.state).thenAnswer((_) => productAnalyticsStates.value);
    when(() => productAnalyticsService.stateStream).thenAnswer((_) => productAnalyticsStates.stream);
    when(
      () => productAnalyticsService.setPreference(preference: any(named: "preference")),
    ).thenAnswer((_) async {});
    when(productAnalyticsService.refreshPreference).thenAnswer((_) async {});
    when(productAnalyticsService.prepareForLogout).thenAnswer((_) async {});
    when(productAnalyticsService.resumeAfterFailedLogout).thenAnswer((_) async {});
    GetIt.instance.registerSingleton<ProductAnalyticsService>(productAnalyticsService);
    accountDeletionService = _MockAccountDeletionService();
    when(accountDeletionService.isOffered).thenAnswer((_) async => false);
    GetIt.instance.registerSingleton<AccountDeletionService>(accountDeletionService);
    GetIt.instance.registerSingleton<FeedbackPromptService>(FakeFeedbackPromptService());
    final voiceTranscriptionService = MockVoiceTranscriptionService();
    stubVoiceTranscriptionService(service: voiceTranscriptionService);
    GetIt.instance.registerSingleton<VoiceTranscriptionService>(voiceTranscriptionService);
    GetIt.instance.registerFactory(() => VoiceDictation.create(service: voiceTranscriptionService));

    final store = _MockAppearanceStore();
    when(() => store.write(mode: any(named: "mode"))).thenAnswer((_) async {});
    appearance = AppearanceCubit(store: store, initialMode: AppearanceMode.system);

    urlLauncher = _MockUrlLauncher();
    when(() => urlLauncher.launch(any(), mode: any(named: "mode"))).thenAnswer((_) async => true);
    GetIt.instance.registerSingleton<UrlLauncher>(urlLauncher);

    legalRepository = _MockLegalRepository();
    GetIt.instance.registerSingleton<LegalRepository>(legalRepository);

    bridgeSettingsService = _MockBridgeSettingsService();
    when(bridgeSettingsService.load).thenAnswer(
      (_) async => const BridgeSettingsLoadSupported(
        response: BridgeSettingsResponse(
          checkIns: null,
          pullRequestRefresh: PullRequestRefreshSettingsResponse(intervalSeconds: 30),
          yolo: YoloSettingsResponse(enabled: false),
          warmUpPluginsOnSessionOpen: true,
          agentToolsEnabled: null,
          releaseTrack: null,
          preventSleep: null,
        ),
      ),
    );
    when(() => bridgeSettingsService.updateYolo(enabled: any(named: "enabled"))).thenAnswer((invocation) async {
      final enabled = invocation.namedArguments[#enabled] as bool;
      return YoloSettingsMutationCommitted(response: YoloSettingsResponse(enabled: enabled));
    });
    when(() => bridgeSettingsService.savedCheckIns).thenAnswer((_) => const Stream.empty());
    GetIt.instance.registerSingleton<BridgeSettingsService>(bridgeSettingsService);
    final sesoriProfiles = _MockSesoriProfileService();
    when(() => sesoriProfiles.computer).thenAnswer((_) => BehaviorSubject.seeded(const SesoriComputerState.pending()));
    GetIt.instance.registerSingleton<SesoriProfileService>(sesoriProfiles);
    GetIt.instance.registerSingleton<SesoriAgentsService>(_MockSesoriAgentsService());
    GetIt.instance.registerSingleton<SseEventTracker>(MockSseEventTracker());

    registeredBridges = MockRegisteredBridgesService();
    GetIt.instance.registerSingleton<RegisteredBridgesService>(registeredBridges);
    GetIt.instance.registerSingleton<SelectedComputerService>(FakeSelectedComputerService());
    GetIt.instance.registerSingleton<ActiveBridgeLocality>(const FakeActiveBridgeLocality());
    computerSwitchDispatcher = _MockComputerSwitchDispatcher();
    when(
      () => computerSwitchDispatcher.switchTo(
        bridgeId: any(named: "bridgeId"),
        source: any(named: "source"),
      ),
    ).thenAnswer((_) async {});
    GetIt.instance.registerSingleton<ComputerSwitchDispatcher>(computerSwitchDispatcher);

    founderCallService = MockFounderCallService();
    when(founderCallService.readAvailability).thenAnswer((_) async => const FounderCallHidden());
    GetIt.instance.registerSingleton<FounderCallService>(founderCallService);

    omnioRepository = _MockOmnioRepository();
    when(omnioRepository.isAllowed).thenAnswer((_) async => false);
    when(omnioRepository.watchEnabled).thenAnswer((_) => Stream.value(false));
    when(() => omnioRepository.setEnabled(enabled: any(named: "enabled"))).thenAnswer((_) async {});
    GetIt.instance.registerSingleton<OmnioRepository>(omnioRepository);
  });

  tearDown(() async {
    await GetIt.instance.reset();
    await connectionStatuses.close();
    await productAnalyticsStates.close();
  });

  testWidgets("the Omnio voice switch shows only for an allowed account", (tester) async {
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();
    expect(find.text("Developer"), findsNothing);
    expect(find.byKey(const Key("settings-voice-omnio")), findsNothing);
  });

  testWidgets("an allowed account can turn the Omnio voice test on", (tester) async {
    when(omnioRepository.isAllowed).thenAnswer((_) async => true);
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.text("Developer"), findsOneWidget);
    await tester.tap(find.byKey(const Key("settings-voice-omnio")));
    await tester.pumpAndSettle();

    verify(() => omnioRepository.setEnabled(enabled: true)).called(1);
  });

  testWidgets("account row stays reachable without a cached account", (tester) async {
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    // Logout lives on the profile screen, so the row navigating there must
    // not depend on cached account metadata.
    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();

    expect(find.text("Basic usage analytics"), findsOneWidget);
  });

  testWidgets("Harnesses leads the Bridge settings and navigates without changing other sections", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    final bridgeGroup = find.ancestor(of: find.text("YOLO mode"), matching: find.byType(PregoGroupedRows));
    expect(find.descendant(of: bridgeGroup, matching: find.text("Harnesses")), findsOneWidget);
    expect(
      tester.getTopLeft(find.text("Harnesses")).dy,
      lessThan(tester.getTopLeft(find.text("YOLO mode")).dy),
    );
    expect(find.text("Sessions"), findsNothing);
    // The section header and the account row, which falls back to the page's
    // name without a cached account.
    expect(find.text("Account"), findsNWidgets(2));
    expect(find.text("Appearance"), findsOneWidget);
    expect(find.text("Support"), findsOneWidget);
    expect(find.text("Legal"), findsOneWidget);
    expect(find.text("Sesori"), findsOneWidget);

    await tester.tap(find.text("Harnesses"));
    await tester.pumpAndSettle();

    expect(find.text("harnesses-route"), findsOneWidget);
  });

  testWidgets("the updates row leads the Bridge settings", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(
      _app(
        appearance: appearance,
        hostUpdate: const HostUpdateState.shown(
          status: HostUpdateStatus.upToDate(),
          requesting: false,
          notRestarted: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("host_update_setting")), findsOneWidget);
    expect(
      tester.getTopLeft(find.text("Updates")).dy,
      lessThan(tester.getTopLeft(find.text("Harnesses")).dy),
    );
  });

  testWidgets("Desktop's restart offer takes the updates row's slot", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(
      _app(
        appearance: appearance,
        hostUpdate: const HostUpdateState.shown(
          status: HostUpdateStatus.upToDate(),
          requesting: false,
          notRestarted: false,
        ),
        desktopRestart: const DesktopRestartOfferState.ready(
          update: DesktopUpdateVersion(version: "1.11.0", internalBuildNumber: null),
          runningSessionCount: 0,
          busy: false,
          notRestarted: false,
          lossAware: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("desktop_restart_setting")), findsOneWidget);
    expect(find.byKey(const Key("host_update_setting")), findsNothing);
  });

  testWidgets("Preferences groups Notifications and Default input between Bridge and Appearance", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.text("Preferences"), findsOneWidget);
    final group = find.ancestor(of: find.text("Notifications"), matching: find.byType(PregoGroupedRows));
    expect(find.descendant(of: group, matching: find.text("Default input")), findsOneWidget);
    expect(
      tester.getTopLeft(find.text("YOLO mode")).dy,
      lessThan(tester.getTopLeft(find.text("Preferences")).dy),
    );
    expect(
      tester.getTopLeft(find.text("Preferences")).dy,
      lessThan(tester.getTopLeft(find.text("Notifications")).dy),
    );
    expect(
      tester.getTopLeft(find.text("Default input")).dy,
      lessThan(tester.getTopLeft(find.text("Appearance")).dy),
    );

    await tester.tap(find.text("Notifications"));
    await tester.pumpAndSettle();

    expect(find.text("notifications-route"), findsOneWidget);
  });

  testWidgets("the Bridge section opens with the computer entry, which switches through Settings", (tester) async {
    _useTallSurface(tester);
    registeredBridges.emitBridges(
      bridges: [
        BridgeSummary(
          id: "a",
          name: "studio-mac",
          hostname: "studio-mac",
          platform: BridgePlatform.macos,
          status: BridgeRegistrationStatus.active,
          addedAt: DateTime.utc(2026),
          lastSeenAt: DateTime.utc(2026, 7),
          kind: null,
          identityKey: null,
        ),
        BridgeSummary(
          id: "b",
          name: "build-box",
          hostname: "build-box",
          platform: BridgePlatform.linux,
          status: BridgeRegistrationStatus.inactive,
          addedAt: DateTime.utc(2026),
          lastSeenAt: null,
          kind: null,
          identityKey: null,
        ),
      ],
    );
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    // A card of its own, lined up with the section header above it and
    // sitting above the settings for it, as on desktop.
    final entry = find.byKey(const Key("computer_settings_entry"));
    expect(find.descendant(of: entry, matching: find.text("studio-mac")), findsOneWidget);
    expect(find.descendant(of: entry, matching: find.text("Online")), findsOneWidget);
    expect(find.descendant(of: entry, matching: find.byIcon(TablerRegular.brand_apple)), findsOneWidget);
    expect(
      tester.getSize(find.descendant(of: entry, matching: find.byIcon(TablerRegular.selector))),
      const Size.square(PregoIconSize.sm),
    );
    final card = find.ancestor(of: entry, matching: find.byType(PregoGroupedRows));
    expect(card, findsOneWidget);
    expect(tester.getTopLeft(find.text("Bridge")).dx, tester.getTopLeft(card).dx);
    expect(tester.getTopLeft(find.text("Bridge")).dy, lessThan(tester.getTopLeft(entry).dy));
    expect(tester.getBottomLeft(entry).dy, lessThan(tester.getTopLeft(find.text("Harnesses")).dy));

    // The whole card opens the menu, its edges included; picking the current
    // computer only closes it.
    await tester.tapAt(tester.getRect(card).centerLeft + const Offset(4, 0));
    await tester.pumpAndSettle();
    expect(find.text("build-box"), findsOneWidget);
    await tester.tap(find.text("studio-mac").last);
    await tester.pumpAndSettle();
    expect(find.text("build-box"), findsNothing);

    // Picking another computer switches with the Settings source.
    await tester.tap(entry);
    await tester.pumpAndSettle();
    await tester.tap(find.text("build-box"));
    await tester.pumpAndSettle();
    verify(() => computerSwitchDispatcher.switchTo(bridgeId: "b", source: ComputerSwitchSource.settings)).called(1);
    verifyNever(
      () => computerSwitchDispatcher.switchTo(
        bridgeId: "a",
        source: any(named: "source"),
      ),
    );
  });

  testWidgets("Manage computers opens the Computers page, which switches from there", (tester) async {
    _useTallSurface(tester);
    registeredBridges.emitBridges(
      bridges: [
        BridgeSummary(
          id: "a",
          name: "Studio",
          hostname: "studio-mac.local",
          platform: BridgePlatform.macos,
          status: BridgeRegistrationStatus.active,
          addedAt: DateTime.utc(2026),
          lastSeenAt: DateTime.utc(2026, 7),
          kind: null,
          identityKey: null,
        ),
        BridgeSummary(
          id: "b",
          name: "build-box",
          hostname: "build-box",
          platform: BridgePlatform.linux,
          status: BridgeRegistrationStatus.inactive,
          addedAt: DateTime.utc(2026),
          lastSeenAt: null,
          kind: null,
          identityKey: null,
        ),
      ],
    );
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("computer_settings_entry")));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Manage computers…"));
    await tester.pumpAndSettle();

    expect(find.text("Computers"), findsOneWidget);
    expect(find.text("studio-mac.local"), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey("computers-actions-b")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("computers-switch-b")));
    await tester.pumpAndSettle();
    verify(
      () => computerSwitchDispatcher.switchTo(bridgeId: "b", source: ComputerSwitchSource.computersPage),
    ).called(1);
  });

  testWidgets("no computer entry until the list names the current computer", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("computer_settings_entry")), findsNothing);
    expect(find.text("Harnesses"), findsOneWidget);
  });

  testWidgets("shows YOLO warning and toggles from the authoritative value", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.text("YOLO mode"), findsOneWidget);
    expect(
      find.text(
        "Approves tool permissions in sessions started outside Sesori, unless a session is set to ask. Sesori and its agents automatically approve tool permissions regardless of this setting.",
      ),
      findsOneWidget,
    );
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("yolo_switch"))).value, isFalse);

    await tester.tap(find.byKey(const Key("yolo_switch")));
    await tester.pumpAndSettle();

    verify(() => bridgeSettingsService.updateYolo(enabled: true)).called(1);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("yolo_switch"))).value, isTrue);
  });

  testWidgets("Bridge settings have no harness warm-up switch, since warm-up always runs", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("yolo_switch")), findsOneWidget);
    expect(find.text("Warm harness on session open"), findsNothing);
  });

  testWidgets("a bridge that predates the setting has no Keep computer awake row", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("yolo_switch")), findsOneWidget);
    expect(find.byKey(const Key("prevent_sleep_setting")), findsNothing);
  });

  testWidgets("toggles Keep computer awake", (tester) async {
    _useTallSurface(tester);
    when(bridgeSettingsService.load).thenAnswer(
      (_) async => const BridgeSettingsLoadSupported(
        response: BridgeSettingsResponse(
          checkIns: null,
          pullRequestRefresh: null,
          yolo: YoloSettingsResponse(enabled: false),
          warmUpPluginsOnSessionOpen: true,
          agentToolsEnabled: null,
          releaseTrack: null,
          preventSleep: SleepPreventionStatus.awake,
        ),
      ),
    );
    when(() => bridgeSettingsService.updatePreventSleep(enabled: false)).thenAnswer(
      (_) async => const PreventSleepSettingsMutationCommitted(enabled: false),
    );
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.text("Keep computer awake"), findsOneWidget);
    expect(
      find.text(
        "Stops the computer from sleeping while the bridge runs. Some laptops still sleep when the lid closes.",
      ),
      findsOneWidget,
    );
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("prevent_sleep_switch"))).value, isTrue);

    await tester.tap(find.byKey(const Key("prevent_sleep_setting")));
    await tester.pumpAndSettle();

    verify(() => bridgeSettingsService.updatePreventSleep(enabled: false)).called(1);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("prevent_sleep_switch"))).value, isFalse);
  });

  testWidgets("says when the computer couldn't be kept awake", (tester) async {
    _useTallSurface(tester);
    when(bridgeSettingsService.load).thenAnswer(
      (_) async => const BridgeSettingsLoadSupported(
        response: BridgeSettingsResponse(
          checkIns: null,
          pullRequestRefresh: null,
          yolo: YoloSettingsResponse(enabled: false),
          warmUpPluginsOnSessionOpen: true,
          agentToolsEnabled: null,
          releaseTrack: null,
          preventSleep: SleepPreventionStatus.failed,
        ),
      ),
    );
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.text("The computer couldn't be kept awake, so it can still sleep."), findsOneWidget);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("prevent_sleep_switch"))).value, isTrue);
  });

  testWidgets("a bridge that does not update itself has no Internal builds row", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("yolo_switch")), findsOneWidget);
    expect(find.byKey(const Key("release_track_setting")), findsNothing);
  });

  testWidgets("toggles Internal builds for a bridge that updates itself", (tester) async {
    _useTallSurface(tester);
    when(bridgeSettingsService.load).thenAnswer(
      (_) async => const BridgeSettingsLoadSupported(
        response: BridgeSettingsResponse(
          checkIns: null,
          pullRequestRefresh: null,
          yolo: YoloSettingsResponse(enabled: false),
          warmUpPluginsOnSessionOpen: true,
          agentToolsEnabled: null,
          releaseTrack: BridgeReleaseTrack.stable,
          preventSleep: null,
        ),
      ),
    );
    when(() => bridgeSettingsService.updateReleaseTrack(internalBuilds: true)).thenAnswer(
      (_) async => const ReleaseTrackSettingsMutationCommitted(internalBuilds: true),
    );
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.text("Internal builds"), findsOneWidget);
    expect(
      find.text(
        "Updates the bridge to pre-release builds too, which may be unstable. Applies the next time the bridge starts.",
      ),
      findsOneWidget,
    );
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("release_track_switch"))).value, isFalse);

    await tester.tap(find.byKey(const Key("release_track_setting")));
    await tester.pumpAndSettle();

    verify(() => bridgeSettingsService.updateReleaseTrack(internalBuilds: true)).called(1);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("release_track_switch"))).value, isTrue);
  });

  testWidgets("an unreconciled Internal builds save keeps its row while the retry reloads", (tester) async {
    _useTallSurface(tester);
    var loads = 0;
    final retriedLoad = Completer<void>();
    when(bridgeSettingsService.load).thenAnswer((_) async {
      loads++;
      if (loads == 2) return BridgeSettingsLoadFailure(error: ApiError.generic());
      if (loads == 3) await retriedLoad.future;
      return BridgeSettingsLoadSupported(
        response: BridgeSettingsResponse(
          checkIns: null,
          pullRequestRefresh: null,
          yolo: const YoloSettingsResponse(enabled: false),
          warmUpPluginsOnSessionOpen: true,
          agentToolsEnabled: null,
          releaseTrack: loads > 1 ? BridgeReleaseTrack.internal : BridgeReleaseTrack.stable,
          preventSleep: null,
        ),
      );
    });
    when(() => bridgeSettingsService.updateReleaseTrack(internalBuilds: true)).thenAnswer(
      (_) async => const ReleaseTrackSettingsMutationUncertain(),
    );
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("release_track_switch")));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("release_track_switch")), findsNothing);
    await tester.tap(find.byKey(const Key("release_track_retry")));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("release_track_setting")), findsOneWidget);
    retriedLoad.complete();
    await tester.pumpAndSettle();

    expect(loads, 3);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("release_track_switch"))).value, isTrue);
  });

  testWidgets("a 1.16 bridge that reports its agent tools gets no switches for them", (tester) async {
    _useTallSurface(tester);
    when(bridgeSettingsService.load).thenAnswer(
      (_) async => const BridgeSettingsLoadSupported(
        response: BridgeSettingsResponse(
          checkIns: null,
          pullRequestRefresh: PullRequestRefreshSettingsResponse(intervalSeconds: 30),
          yolo: YoloSettingsResponse(enabled: false),
          warmUpPluginsOnSessionOpen: true,
          agentToolsEnabled: true,
          toolGroups: [
            BridgeToolGroupSetting(
              id: "pr_monitor",
              title: "PR monitor",
              summary: "Agents can watch pull requests.",
              enabled: true,
            ),
          ],
          releaseTrack: null,
          preventSleep: null,
        ),
      ),
    );
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.text("YOLO mode"), findsOneWidget);
    expect(find.text("Agent tools"), findsNothing);
    expect(find.text("PR monitor"), findsNothing);
  });

  testWidgets("YOLO disables interaction while an update is in progress", (tester) async {
    _useTallSurface(tester);
    final mutation = Completer<YoloSettingsMutationResult>();
    when(() => bridgeSettingsService.updateYolo(enabled: true)).thenAnswer((_) => mutation.future);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("yolo_switch")));
    await tester.pump();

    expect(find.byKey(const Key("yolo_switch")), findsNothing);
    expect(find.byType(PregoActivityIndicator), findsOneWidget);
    await tester.tap(find.text("YOLO mode"));
    verify(() => bridgeSettingsService.updateYolo(enabled: true)).called(1);

    mutation.complete(
      const YoloSettingsMutationCommitted(response: YoloSettingsResponse(enabled: true)),
    );
    await tester.pumpAndSettle();
  });

  testWidgets("uncertain YOLO mutation reloads and displays the authoritative value", (tester) async {
    _useTallSurface(tester);
    var loads = 0;
    when(bridgeSettingsService.load).thenAnswer((_) async {
      loads++;
      return BridgeSettingsLoadSupported(
        response: BridgeSettingsResponse(
          checkIns: null,
          pullRequestRefresh: const PullRequestRefreshSettingsResponse(intervalSeconds: 30),
          yolo: YoloSettingsResponse(enabled: loads > 1),
          warmUpPluginsOnSessionOpen: true,
          agentToolsEnabled: null,
          releaseTrack: null,
          preventSleep: null,
        ),
      );
    });
    when(() => bridgeSettingsService.updateYolo(enabled: true)).thenAnswer(
      (_) async => const YoloSettingsMutationUncertain(),
    );
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("yolo_switch")));
    await tester.pumpAndSettle();

    expect(loads, 2);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("yolo_switch"))).value, isTrue);
  });

  testWidgets("an unreconciled YOLO mutation offers a retry that reloads", (tester) async {
    _useTallSurface(tester);
    var loads = 0;
    when(bridgeSettingsService.load).thenAnswer((_) async {
      loads++;
      if (loads == 2) return BridgeSettingsLoadFailure(error: ApiError.generic());
      return BridgeSettingsLoadSupported(
        response: BridgeSettingsResponse(
          checkIns: null,
          pullRequestRefresh: const PullRequestRefreshSettingsResponse(intervalSeconds: 30),
          yolo: YoloSettingsResponse(enabled: loads > 1),
          warmUpPluginsOnSessionOpen: true,
          agentToolsEnabled: null,
          releaseTrack: null,
          preventSleep: null,
        ),
      );
    });
    when(() => bridgeSettingsService.updateYolo(enabled: true)).thenAnswer(
      (_) async => const YoloSettingsMutationUncertain(),
    );
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("yolo_switch")));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("yolo_switch")), findsNothing);
    await tester.tap(find.byKey(const Key("yolo_retry")));
    await tester.pumpAndSettle();

    expect(loads, 3);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("yolo_switch"))).value, isTrue);
  });

  testWidgets("a restart banner replaces the offline line above the dimmed rows", (tester) async {
    _useTallSurface(tester);
    connectionStatuses.add(const ConnectionStatus.disconnected());

    await tester.pumpWidget(
      _app(
        appearance: appearance,
        overlay: const ConnectionOverlayState.bridgeRestarting(
          computerName: "Studio Mac",
          app: RestartingApp.sesoriDesktop,
          step: BridgeRestartStep.restarting,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Connect to a bridge to change these settings."), findsNothing);
    expect(
      tester.widget<Opacity>(find.ancestor(of: find.text("YOLO mode"), matching: find.byType(Opacity)).first).opacity,
      lessThan(1),
    );
  });

  testWidgets("shows a stable offline setting before a bridge connects", (tester) async {
    _useTallSurface(tester);
    connectionStatuses.add(const ConnectionStatus.disconnected());

    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    // One line above the group says it once; the rows keep their own
    // descriptions and dim.
    expect(find.text("Connect to a bridge to change these settings."), findsOneWidget);
    expect(find.text("Offline"), findsNothing);
    expect(
      find.text(
        "Approves tool permissions in sessions started outside Sesori, unless a session is set to ask. Sesori and its agents automatically approve tool permissions regardless of this setting.",
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<Opacity>(find.ancestor(of: find.text("YOLO mode"), matching: find.byType(Opacity)).first).opacity,
      lessThan(1),
    );
    // Harnesses dims and stays inert with the rest.
    expect(
      tester.widget<Opacity>(find.ancestor(of: find.text("Harnesses"), matching: find.byType(Opacity)).first).opacity,
      lessThan(1),
    );
    await tester.tap(find.text("Harnesses"));
    await tester.pumpAndSettle();
    expect(find.text("harnesses-route"), findsNothing);
    verifyNever(bridgeSettingsService.load);
  });

  testWidgets("a bridge without /settings shows YOLO as unsupported", (tester) async {
    _useTallSurface(tester);
    when(bridgeSettingsService.load).thenAnswer((_) async => const BridgeSettingsLoadUnsupported());

    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.text("Update the connected bridge to configure this setting."), findsOneWidget);
    expect(find.text("How to update"), findsOneWidget);
    expect(find.byKey(const Key("yolo_switch")), findsNothing);

    await tester.tap(find.byKey(const Key("yolo_setting")));
    await tester.pumpAndSettle();
    expect(find.text("Update Sesori Bridge"), findsOneWidget);
  });

  testWidgets("a failed settings load offers retries that reload them", (tester) async {
    _useTallSurface(tester);
    var loadCalls = 0;
    when(bridgeSettingsService.load).thenAnswer((_) async {
      loadCalls++;
      return loadCalls == 1
          ? BridgeSettingsLoadFailure(error: ApiError.generic())
          : const BridgeSettingsLoadSupported(
              response: BridgeSettingsResponse(
                checkIns: null,
                pullRequestRefresh: PullRequestRefreshSettingsResponse(intervalSeconds: 30),
                yolo: YoloSettingsResponse(enabled: false),
                warmUpPluginsOnSessionOpen: true,
                agentToolsEnabled: null,
                releaseTrack: null,
                preventSleep: null,
              ),
            );
    });

    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(find.byKey(const Key("yolo_retry"))).tooltip, "Retry YOLO setting");

    await tester.tap(find.byKey(const Key("yolo_retry")));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("yolo_switch")), findsOneWidget);
    expect(loadCalls, 2);
  });

  testWidgets("tapping a theme tile switches the appearance", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Dark"));
    await tester.pumpAndSettle();

    expect(appearance.state, AppearanceMode.dark);
  });

  for (final initialMode in ChatInputMode.values) {
    testWidgets("Default input row reflects $initialMode and external changes, then navigates", (tester) async {
      _useTallSurface(tester);
      final store = _MockChatInputModeStore();
      when(() => store.write(mode: any(named: "mode"))).thenAnswer((_) async {});
      final chatInputMode = ChatInputModeCubit(store: store, initialMode: initialMode);
      addTearDown(chatInputMode.close);
      await tester.pumpWidget(_app(appearance: appearance, chatInputMode: chatInputMode));
      await tester.pumpAndSettle();

      final initialLabel = initialMode == ChatInputMode.voiceFirst ? "Voice" : "Text";
      expect(find.text(initialLabel), findsOneWidget);
      expect(find.byType(ChatInputModePicker), findsNothing);
      final group = find.ancestor(of: find.text("Default input"), matching: find.byType(PregoGroupedRows));
      expect(find.descendant(of: group, matching: find.text("Notifications")), findsOneWidget);
      expect(find.byIcon(TablerRegular.keyboard), findsOneWidget);

      final nextMode = initialMode == ChatInputMode.voiceFirst ? ChatInputMode.textFirst : ChatInputMode.voiceFirst;
      await tester.runAsync(() => chatInputMode.select(mode: nextMode));
      await tester.pumpAndSettle();
      expect(find.text(nextMode == ChatInputMode.voiceFirst ? "Voice" : "Text"), findsOneWidget);
      expect(find.text(initialLabel), findsNothing);
      await tester.tap(find.text("Default input"));
      await tester.pumpAndSettle();
      expect(find.text("default-input-route"), findsOneWidget);
    });
  }

  testWidgets("the theme tiles announce as one mutually exclusive choice", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    final handle = tester.ensureSemantics();

    // AppearanceMode.system is the seeded state, so System is the checked tile.
    expect(
      tester.getSemantics(find.text("System")),
      matchesSemantics(
        label: "System",
        isInMutuallyExclusiveGroup: true,
        hasCheckedState: true,
        isChecked: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text("Light")),
      matchesSemantics(
        label: "Light",
        isInMutuallyExclusiveGroup: true,
        hasCheckedState: true,
        hasTapAction: true,
      ),
    );

    handle.dispose();
  });

  testWidgets("legal rows open the document in a sheet, not a browser", (tester) async {
    _useTallSurface(tester);
    when(
      () => legalRepository.getMarkdown(document: any(named: "document")),
    ).thenAnswer((_) async => ApiResponse.success("# Privacy Policy\n\nHow we handle your data."));

    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Privacy policy"));
    await tester.pumpAndSettle();

    verify(() => legalRepository.getMarkdown(document: LegalDocument.privacy)).called(1);
    expect(find.text("How we handle your data."), findsOneWidget);
    verifyNever(() => urlLauncher.launch(any(), mode: any(named: "mode")));
  });

  testWidgets("a failed document load offers a retry that reloads it", (tester) async {
    _useTallSurface(tester);
    var attempt = 0;
    when(() => legalRepository.getMarkdown(document: any(named: "document"))).thenAnswer((_) async {
      attempt++;
      return attempt == 1
          ? ApiResponse.error(ApiError.dartHttpClient(Exception("offline")))
          : ApiResponse.success("# Terms of Service\n\nThe agreement text.");
    });

    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Terms of service"));
    await tester.pumpAndSettle();

    expect(find.text("Connection failed — check your network and try again."), findsOneWidget);

    await tester.tap(find.text("Retry"));
    await tester.pumpAndSettle();

    expect(find.text("The agreement text."), findsOneWidget);
  });

  testWidgets("support rows hand off to the channel's own app", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Discord"));
    await tester.pumpAndSettle();

    verify(
      () => urlLauncher.launch(
        Uri.parse(SupportLinks.discord),
        mode: UrlLaunchMode.externalApp,
      ),
    ).called(1);
  });

  testWidgets("a support channel or booking page that doesn't open says so", (tester) async {
    when(() => urlLauncher.launch(any(), mode: any(named: "mode"))).thenAnswer((_) async => false);
    when(founderCallService.readAvailability).thenAnswer(
      (_) async => FounderCallAvailable(
        bookingUrl: Uri.parse("https://cal.com/example"),
        copy: const FounderCallCopy(title: null, message: null, buttonLabel: null),
      ),
    );
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    for (final row in [find.text("Discord"), find.byKey(const Key("settings_support_book_call"))]) {
      await tester.tap(row);
      await tester.pump();
      await tester.pump();
      expect(find.text("Could not open the link"), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 4));
      expect(find.text("Could not open the link"), findsNothing);
    }
    verifyNever(() => founderCallService.recordLinkOpened(surface: any(named: "surface")));
  });

  testWidgets("Book a call opens the booking page in the app and records it from Settings", (tester) async {
    final bookingUrl = Uri.parse("https://cal.com/example");
    when(founderCallService.readAvailability).thenAnswer(
      (_) async => FounderCallAvailable(
        bookingUrl: bookingUrl,
        copy: const FounderCallCopy(title: null, message: null, buttonLabel: null),
      ),
    );
    when(() => founderCallService.recordLinkOpened(surface: any(named: "surface"))).thenAnswer((_) async {});
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("settings_support_book_call")));
    await tester.pumpAndSettle();

    verify(() => urlLauncher.launch(bookingUrl, mode: UrlLaunchMode.inAppBrowser)).called(1);
    verify(() => founderCallService.recordLinkOpened(surface: FounderCallSurface.settings)).called(1);
  });

  testWidgets("Rate Sesori is the Account section's second row", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    final rateTop = tester.getTopLeft(find.text("Rate Sesori")).dy;
    expect(tester.getTopLeft(find.text("Account").last).dy, lessThan(rateTop));
    expect(rateTop, lessThan(tester.getTopLeft(find.text("Bridge")).dy));
  });

  testWidgets("Rate Sesori opens the store only after the confirmed sheet has closed", (tester) async {
    final appReviewClient = _MockAppReviewClient();
    final sheetsAtStoreOpen = <bool>[];
    when(appReviewClient.openStoreReviewPage).thenAnswer((_) async {
      sheetsAtStoreOpen.add(find.byType(BottomSheet, skipOffstage: false).evaluate().isNotEmpty);
      return false;
    });
    GetIt.instance.registerSingleton<AppReviewClient>(appReviewClient);
    GetIt.instance.registerSingleton<FeedbackRepository>(_MockFeedbackRepository());
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Rate Sesori"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Yes, love it!"));
    await tester.pumpAndSettle();
    verifyNever(appReviewClient.openStoreReviewPage);

    await tester.tap(find.text("Leave a review"));
    await tester.pumpAndSettle();

    verify(appReviewClient.openStoreReviewPage).called(1);
    expect(sheetsAtStoreOpen, [false]);
    expect(find.text("Could not open the link"), findsOneWidget, reason: "the store page did not open");
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets("Rate Sesori sends private feedback from Settings", (tester) async {
    registerFallbackValue(<FeedbackIssue>{});
    registerFallbackValue(FeedbackSource.automatic);
    final feedbackRepository = _MockFeedbackRepository();
    when(
      () => feedbackRepository.submit(
        issues: any(named: "issues"),
        message: any(named: "message"),
        source: any(named: "source"),
      ),
    ).thenAnswer((_) async {});
    GetIt.instance.registerSingleton<AppReviewClient>(_MockAppReviewClient());
    GetIt.instance.registerSingleton<FeedbackRepository>(feedbackRepository);
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Rate Sesori"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Could be better"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("App feels slow"));
    await tester.enterText(find.byKey(const ValueKey("feedback-text")), "Fixture feedback");
    await tester.tap(find.bySemanticsLabel("Send feedback"));
    await tester.pumpAndSettle();

    verify(
      () => feedbackRepository.submit(
        issues: {FeedbackIssue.appSlow},
        message: "Fixture feedback",
        source: FeedbackSource.settings,
      ),
    ).called(1);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text("Feedback sent. Thank you!"), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets("basic usage analytics lives on Account with concise copy", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.text("Basic usage analytics"), findsNothing);

    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();

    expect(find.text("Basic usage analytics"), findsOneWidget);
    expect(
      find.text("Share basic feature usage and token counts, never your code or messages."),
      findsOneWidget,
    );
    expect(find.textContaining("automatic installation events"), findsNothing);
    expect(find.textContaining("retention"), findsNothing);

    await tester.tap(find.text("Basic usage analytics"));
    await tester.pump();

    verify(
      () => productAnalyticsService.setPreference(preference: ProductAnalyticsPreference.disabled),
    ).called(1);
  });

  testWidgets("a failed analytics preference shows one inline retry action", (tester) async {
    _useTallSurface(tester);
    productAnalyticsStates.add(
      const ProductAnalyticsState(
        preference: ProductAnalyticsPreferenceUnknown(),
        synchronization: ProductAnalyticsSynchronizationFailed(),
        availability: ProductAnalyticsInactive(
          reason: ProductAnalyticsInactiveReason.storageFailure,
        ),
      ),
    );
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();

    expect(find.text("Analytics preference failed to load."), findsOneWidget);
    expect(find.byKey(const Key("analytics_preference_retry")), findsOneWidget);
    expect(find.bySemanticsLabel("Retry preference sync"), findsOneWidget);
    expect(find.text("Refresh analytics preference"), findsNothing);

    await tester.tap(find.text("Basic usage analytics"));
    await tester.pump();
    expect(find.text("This setting didn't load. Tap Retry."), findsOneWidget);

    await tester.tap(find.byKey(const Key("analytics_preference_retry")));
    await tester.pump();

    verify(productAnalyticsService.refreshPreference).called(1);
  });

  for (final (synchronization, notice) in [
    (const ProductAnalyticsSynchronizationInProgress(), "Still loading this setting."),
    (const ProductAnalyticsEnableRequestInProgress(), "Saving your choice…"),
  ]) {
    testWidgets("a disabled analytics switch says why on tap: $notice", (tester) async {
      _useTallSurface(tester);
      productAnalyticsStates.add(
        ProductAnalyticsState(
          preference: const ProductAnalyticsPreferenceKnown(preference: ProductAnalyticsPreference.enabled),
          synchronization: synchronization,
          availability: const ProductAnalyticsInactive(reason: ProductAnalyticsInactiveReason.synchronizationPending),
        ),
      );
      await tester.pumpWidget(_app(appearance: appearance));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Account").last);
      await tester.pumpAndSettle();

      expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).onChanged, isNull);
      await tester.tap(find.byType(PregoSwitch));
      await tester.pump();

      expect(find.text(notice), findsOneWidget);
      verifyNever(() => productAnalyticsService.setPreference(preference: any(named: "preference")));
      await tester.pumpAndSettle();
    });
  }

  testWidgets("the analytics caption glides the Log out card instead of jumping it", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text("Log out")).dy;

    productAnalyticsStates.add(
      const ProductAnalyticsState(
        preference: ProductAnalyticsPreferenceKnown(preference: ProductAnalyticsPreference.enabled),
        synchronization: ProductAnalyticsEnableRequestInProgress(),
        availability: ProductAnalyticsInactive(reason: ProductAnalyticsInactiveReason.synchronizationPending),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final midway = tester.getTopLeft(find.text("Log out")).dy;
    await tester.pumpAndSettle();
    final after = tester.getTopLeft(find.text("Log out")).dy;

    expect(after, greaterThan(before));
    expect(midway, greaterThan(before));
    expect(midway, lessThan(after));
  });

  testWidgets("a known preference remains editable when synchronization fails", (tester) async {
    _useTallSurface(tester);
    productAnalyticsStates.add(
      const ProductAnalyticsState(
        preference: ProductAnalyticsPreferenceKnown(
          preference: ProductAnalyticsPreference.enabled,
        ),
        synchronization: ProductAnalyticsSynchronizationFailed(),
        availability: ProductAnalyticsInactive(
          reason: ProductAnalyticsInactiveReason.requestFailure,
        ),
      ),
    );
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();

    expect(find.text("Couldn't sync preference."), findsOneWidget);
    expect(find.byType(PregoSwitch), findsOneWidget);
    expect(find.byKey(const Key("analytics_preference_retry")), findsOneWidget);

    await tester.tap(find.byType(PregoSwitch));
    await tester.pump();

    verify(
      () => productAnalyticsService.setPreference(preference: ProductAnalyticsPreference.disabled),
    ).called(1);

    await tester.tap(find.byKey(const Key("analytics_preference_retry")));
    await tester.pump();

    verify(productAnalyticsService.refreshPreference).called(1);
  });

  testWidgets("analytics actions are blocked while logout is in progress", (tester) async {
    _useTallSurface(tester);
    final logoutPreparation = Completer<void>();
    when(productAnalyticsService.prepareForLogout).thenAnswer((_) => logoutPreparation.future);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();
    await tester.tap(find.text("Log out"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("logout_confirm_action")));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PregoSwitch));
    await tester.pump();
    expect(find.text("Can't change this while signing out."), findsOneWidget);
    await tester.tap(find.text("Basic usage analytics"));
    await tester.pump();
    verifyNever(
      () => productAnalyticsService.setPreference(preference: any(named: "preference")),
    );

    await tester.tap(find.text("Log out"));
    await tester.pump();
    expect(find.text("Already signing out…"), findsOneWidget);
    verify(productAnalyticsService.prepareForLogout).called(1);

    logoutPreparation.complete();
    await tester.pumpAndSettle();
  });

  testWidgets("Account keeps its content while logout clears the session", (tester) async {
    _useTallSurface(tester);
    final logoutFinished = Completer<void>();
    when(authSession.logoutCurrentDevice).thenAnswer((_) async {
      // Clearing the session resets the account and analytics state while
      // Account is still on screen.
      authSession._authState.add(const AuthState.unauthenticated());
      productAnalyticsStates.add(ProductAnalyticsState.initial);
      await logoutFinished.future;
    });
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();
    authSession._authState.add(
      const AuthState.authenticated(
        user: AuthUser(
          id: "u1",
          provider: AuthProvider.github,
          providerUserId: "gh1",
          providerUsername: "octocat",
          email: null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("octocat"), findsOneWidget);

    await tester.tap(find.text("Log out"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("logout_confirm_action")));
    await tester.pumpAndSettle();

    expect(find.text("octocat"), findsOneWidget);
    expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).value, isTrue);
    // The switch keeps its enabled look, and a tap says why nothing changes.
    expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).onChanged, isNotNull);
    expect(find.text("Loading preference…"), findsNothing);
    await tester.tap(find.byType(PregoSwitch));
    await tester.pump();
    expect(find.text("Can't change this while signing out."), findsOneWidget);
    expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).value, isTrue);
    verifyNever(() => productAnalyticsService.setPreference(preference: any(named: "preference")));

    // Logout succeeding leaves the screen without changing it first.
    logoutFinished.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text("octocat"), findsOneWidget);
    expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).value, isTrue);
    expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).onChanged, isNotNull);
    expect(find.byType(PregoActivityIndicator), findsOneWidget);

    await tester.pumpAndSettle();
  });

  testWidgets("a failed logout shows the analytics state that finished meanwhile", (tester) async {
    _useTallSurface(tester);
    productAnalyticsStates.add(
      const ProductAnalyticsState(
        preference: ProductAnalyticsPreferenceKnown(preference: ProductAnalyticsPreference.enabled),
        synchronization: ProductAnalyticsEnableRequestInProgress(),
        availability: ProductAnalyticsInactive(reason: ProductAnalyticsInactiveReason.synchronizationPending),
      ),
    );
    final logoutFailure = Completer<void>();
    when(authSession.logoutCurrentDevice).thenAnswer((_) => logoutFailure.future);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();

    await tester.tap(find.text("Log out"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("logout_confirm_action")));
    await tester.pumpAndSettle();
    // The save finishes while logout is still running.
    productAnalyticsStates.add(
      const ProductAnalyticsState(
        preference: ProductAnalyticsPreferenceKnown(preference: ProductAnalyticsPreference.enabled),
        synchronization: ProductAnalyticsSynchronized(),
        availability: ProductAnalyticsActive(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Saving preference…"), findsOneWidget);

    logoutFailure.completeError(StateError("logout failed"));
    await tester.pumpAndSettle();

    expect(find.text("Saving preference…"), findsNothing);
    await tester.tap(find.byType(PregoSwitch));
    await tester.pump();
    verify(
      () => productAnalyticsService.setPreference(preference: ProductAnalyticsPreference.disabled),
    ).called(1);
    await tester.pumpAndSettle();
  });

  testWidgets("Delete account waits until the server says it can do it", (tester) async {
    final offered = Completer<bool>();
    when(accountDeletionService.isOffered).thenAnswer((_) => offered.future);
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();
    authSession._authState.add(AuthState.authenticated(user: testAuthUser()));
    await tester.pumpAndSettle();
    expect(find.text("testuser"), findsOneWidget);
    expect(find.text("Delete account"), findsNothing);

    offered.complete(true);
    await tester.pumpAndSettle();
    expect(find.text("Delete account"), findsOneWidget);
  });

  testWidgets("leaving while a deletion runs that then fails keeps the user signed in, with Delete account", (
    tester,
  ) async {
    when(accountDeletionService.isOffered).thenAnswer((_) async => true);
    when(() => accountDeletionService.mayBeDeleted).thenReturn(false);
    when(
      () => accountDeletionService.proveInBrowser(isCancelled: any(named: "isCancelled")),
    ).thenAnswer((_) async => const AccountProofPassed(deletionPass: "pass-1"));
    final deletion = Completer<AccountDeletionOutcome>();
    when(() => accountDeletionService.deleteAccount(deletionPass: "pass-1")).thenAnswer((_) => deletion.future);
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();
    authSession._authState.add(AuthState.authenticated(user: testAuthUser()));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Delete account"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("delete_account_continue")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("delete_account_sign_in")));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("Deleting account"), findsOneWidget);

    // Beside the sheet, then off the Account page.
    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(seconds: 1));
    tester.element(find.byType(ProfileScreen)).pop();
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsNothing);
    deletion.complete(const AccountDeletionFailed());
    await tester.pumpAndSettle();

    expect(authSession.currentState, isA<AuthAuthenticated>());
    verifyNever(authSession.logoutCurrentDevice);
    await tester.tap(find.text("testuser"));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text("Delete account"), findsOneWidget);
  });

  testWidgets("Log out asks first, and Cancel keeps the account signed in", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();
    // The back button is the page's one way out.
    expect(find.bySemanticsLabel("Close settings"), findsNothing);

    await tester.tap(find.text("Log out"));
    await tester.pumpAndSettle();

    expect(find.text("Log out?"), findsOneWidget);
    verifyNever(authSession.logoutCurrentDevice);

    await tester.tap(find.byKey(const Key("logout_confirm_cancel")));
    await tester.pumpAndSettle();

    expect(find.text("Log out?"), findsNothing);
    verifyNever(authSession.logoutCurrentDevice);
    verifyNever(productAnalyticsService.prepareForLogout);
  });

  testWidgets("runtime unavailability does not add alarming session copy", (tester) async {
    _useTallSurface(tester);
    productAnalyticsStates.add(
      const ProductAnalyticsState(
        preference: ProductAnalyticsPreferenceKnown(
          preference: ProductAnalyticsPreference.enabled,
        ),
        synchronization: ProductAnalyticsSynchronized(),
        availability: ProductAnalyticsInactive(
          reason: ProductAnalyticsInactiveReason.runtimeUnavailable,
        ),
      ),
    );

    await tester.pumpWidget(_app(appearance: appearance));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Account").last);
    await tester.pumpAndSettle();

    expect(find.text("Basic usage analytics"), findsOneWidget);
    expect(find.textContaining("unavailable for this app run"), findsNothing);
  });
}
