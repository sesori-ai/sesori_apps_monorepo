import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/core/di/injection.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/test_helpers.dart";

class _MockComputerSwitchDispatcher() extends Mock implements ComputerSwitchDispatcher;

/// The home's title, which is the same large title on every state, alone under
/// the bar: the computer this account is paired with is a button in the bar,
/// before Settings. The bodies join the scaffold's page scroll rather than
/// nesting one of their own.
///
/// The button holds its place in every state. Until the computer is named it
/// takes no taps; once named, its label names the computer and its state, and
/// it opens the computer menu.
void main() {
  const config = ServerConnectionConfig(relayHost: "relay.example.com", authToken: "test-token", bridgeId: null);
  const health = HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false);
  const bridgeOffline = ConnectionStatus.bridgeOffline(config: config);
  const connected = ConnectionStatus.connected(config: config, health: health);

  late BehaviorSubject<ConnectionStatus> statusController;
  late MockConnectionService mockConnectionService;
  late MockProjectRepository mockProjectRepository;
  late MockRegisteredBridgesService mockRegisteredBridgesService;
  late StubConnectionOverlayCubit overlayCubit;

  setUpAll(registerAllFallbackValues);

  setUp(() {
    statusController = BehaviorSubject<ConnectionStatus>.seeded(bridgeOffline);
    mockConnectionService = MockConnectionService();
    mockProjectRepository = MockProjectRepository();
    mockRegisteredBridgesService = MockRegisteredBridgesService();
    overlayCubit = StubConnectionOverlayCubit();

    when(() => mockConnectionService.status).thenAnswer((_) => statusController.stream);
    when(() => mockConnectionService.currentStatus).thenAnswer((_) => statusController.value);
    when(() => mockConnectionService.events).thenAnswer((_) => const Stream.empty());
    when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => true);
    when(() => mockProjectRepository.listProjects()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    when(
      () => mockProjectRepository.listSessions(projectId: any(named: "projectId")),
    ).thenAnswer((_) async => ApiResponse.success(const SessionListResponse(items: [])));

    getIt.registerLazySingleton<ProjectRepository>(() => mockProjectRepository);
    registerListServices(
      projectRepository: mockProjectRepository,
    );
    getIt.registerLazySingleton<ConnectionService>(() => mockConnectionService);
    getIt.registerLazySingleton<SseEventTracker>(MockSseEventTracker.new);
    getIt.registerLazySingleton<RouteSource>(MockRouteSource.new);
    getIt.registerLazySingleton<SessionUnseenTracker>(FakeSessionUnseenTracker.new);
    getIt.registerLazySingleton<SessionSendTracker>(SessionSendTracker.new);
    getIt.registerLazySingleton<RegisteredBridgesService>(() => mockRegisteredBridgesService);
    getIt.registerLazySingleton<FailureReporter>(MockFailureReporter.new);
  });

  tearDown(() async {
    await overlayCubit.close();
    await statusController.close();
    await getIt.reset();
  });

  Widget buildApp() => MultiBlocProvider(
    providers: [
      BlocProvider<ConnectionOverlayCubit>.value(value: overlayCubit),
      BlocProvider<DesktopRestartOfferCubit>(
        create: (_) => testDesktopRestartOfferCubit(state: const DesktopRestartOfferState.hidden()),
      ),
    ],
    child: MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: testHome(),
    ),
  );

  Future<void> pumpScreen(
    WidgetTester tester, {
    required bool hasRegisteredBridges,
    List<BridgeSummary> bridges = const [],
  }) async {
    when(() => mockRegisteredBridgesService.hasRegisteredBridges()).thenAnswer((_) async => hasRegisteredBridges);
    when(() => mockRegisteredBridgesService.getRegisteredBridges()).thenAnswer((_) async => bridges);
    // A phone-width viewport, deliberately short so the body overflows it.
    // Overflow is the precondition for the behaviour under test: a body that
    // fits leaves the page with no scroll extent, and a bar with nothing to
    // scroll against correctly stays put.
    tester.view.physicalSize = const Size(393, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
  }

  /// The large title rendered in the page's scroll view, as opposed to the
  /// same-text title that lives in the top navigation bar. `skipOffstage: false`
  /// keeps it findable once it has scrolled up out of the viewport — which is
  /// precisely the state these tests assert.
  Finder largeTitle(String title) => find.descendant(
    of: find.byType(CustomScrollView),
    matching: find.text(title, skipOffstage: false),
    skipOffstage: false,
  );

  /// Drags the page up past [PregoTopNavigation.collapseDistance].
  Future<void> scrollPageUp(WidgetTester tester) async {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -180), warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  final computerButton = find.byKey(const Key("home-computer"));

  /// The bar's computer button, whose callback is null while it takes no taps.
  PregoButtonsIconGlass computerButtonOf(WidgetTester tester) => tester.widget<PregoButtonsIconGlass>(computerButton);

  /// Nothing sits under the title: no computer line and no skeleton for one.
  void expectNoComputerLine() {
    expect(find.byType(PregoNavSubtitle), findsNothing);
    expect(find.byType(PregoNavSubtitleSkeleton), findsNothing);
  }

  testWidgets("the bridge-offline page keeps the large title alone, the computer in the bar", (tester) async {
    await pumpScreen(
      tester,
      hasRegisteredBridges: true,
      bridges: [
        BridgeSummary(
          id: "a",
          name: "Macbook-Pro.local",
          hostname: "Macbook-Pro.local",
          platform: BridgePlatform.macos,
          status: BridgeRegistrationStatus.active,
          addedAt: DateTime.utc(2026),
          lastSeenAt: DateTime.utc(2026, 7),
          kind: BridgeKind.cli,
        ),
      ],
    );
    // A single scroll view for the whole page — the body no longer nests one.
    expect(find.byType(CustomScrollView), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsNothing);

    // A top-level page: the large title is the only control under the bar.
    expect(largeTitle("All projects"), findsOneWidget);
    expect(find.byType(PregoNavLeadingTitle), findsNothing);
    expectNoComputerLine();
    // The bar's button names the machine the body is trying to reach, with the
    // disconnected pages' state.
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel("Computer: Macbook-Pro.local, offline"), findsOneWidget);
    semantics.dispose();
    expect(computerButtonOf(tester).onPressed, isNotNull);

    // The body scrolls up with the title.
    final bodyBefore = tester.getTopLeft(find.text("Make sure the Bridge is running")).dy;
    await scrollPageUp(tester);
    expect(tester.getTopLeft(find.text("Make sure the Bridge is running")).dy, lessThan(bodyBefore));
  });

  testWidgets("the bar holds the computer button and Settings, and the menu switches computers", (
    tester,
  ) async {
    final dispatcher = _MockComputerSwitchDispatcher();
    when(
      () => dispatcher.switchTo(
        bridgeId: any(named: "bridgeId"),
        source: ComputerSwitchSource.menu,
      ),
    ).thenAnswer((_) async {});
    getIt.registerLazySingleton<ComputerSwitchDispatcher>(() => dispatcher);
    final bridges = [
      BridgeSummary(
        id: "a",
        name: "Macbook-Pro.local",
        hostname: "Macbook-Pro.local",
        platform: BridgePlatform.macos,
        status: BridgeRegistrationStatus.active,
        addedAt: DateTime.utc(2026),
        lastSeenAt: DateTime.utc(2026, 7),
        kind: null,
      ),
      BridgeSummary(
        id: "b",
        name: "work-desktop",
        hostname: "work-desktop",
        platform: BridgePlatform.linux,
        status: BridgeRegistrationStatus.inactive,
        addedAt: DateTime.utc(2026),
        lastSeenAt: null,
        kind: null,
      ),
    ];
    mockRegisteredBridgesService.emitBridges(bridges: bridges);
    await pumpScreen(tester, hasRegisteredBridges: true, bridges: bridges);
    expectNoComputerLine();
    // Exactly two bar buttons, in the wide sidebar footer's order: computer,
    // Settings. New session floats over the list instead.
    final barButtons = find.descendant(
      of: find.byType(PregoTopNavigation),
      matching: find.byType(PregoButtonsIconGlass),
    );
    expect(barButtons, findsNWidgets(2));
    expect(tester.widget(barButtons.first).key, const Key("home-computer"));
    expect(tester.widget<PregoButtonsIconGlass>(barButtons.last).semanticLabel, "Settings");
    expect(
      find.descendant(of: find.byType(PregoTopNavigation), matching: find.byKey(const Key("home-new-session"))),
      findsNothing,
    );

    // The menu leads with the current computer, which the button does not name.
    await tester.tap(computerButton);
    await tester.pumpAndSettle();
    expect(find.text("Online"), findsOneWidget);
    expect(
      tester.getTopLeft(find.text("Macbook-Pro.local")).dy,
      lessThan(tester.getTopLeft(find.text("work-desktop")).dy),
    );
    expect(find.text("Manage computers…"), findsOneWidget);

    // Picking the current computer only closes the menu.
    await tester.tap(find.text("Online"));
    await tester.pumpAndSettle();
    expect(find.text("Online"), findsNothing);

    // Picking another computer switches to it.
    await tester.tap(computerButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text("work-desktop"));
    await tester.pumpAndSettle();
    verify(() => dispatcher.switchTo(bridgeId: "b", source: ComputerSwitchSource.menu)).called(1);
    verifyNever(() => dispatcher.switchTo(bridgeId: "a", source: ComputerSwitchSource.menu));
  });

  testWidgets("the connect onboarding keeps the large title alone, with a computer button that waits", (
    tester,
  ) async {
    await pumpScreen(tester, hasRegisteredBridges: false);
    // Still one page scroll owned by the scaffold, as on the offline body.
    expect(find.byType(CustomScrollView), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsNothing);

    // The body's own caption is the one place that says what setup waits for.
    expect(largeTitle("All projects"), findsOneWidget);
    expect(find.byType(PregoNavLeadingTitle), findsNothing);
    expectNoComputerLine();
    expect(find.text("Waiting for your computer..."), findsOneWidget);
    // No computer to name yet, so the button holds its place without taps.
    expect(computerButtonOf(tester).onPressed, isNull);
    expect(computerButtonOf(tester).semanticLabel, "Computer");
  });

  testWidgets("pulling the disconnected page down re-attempts the bridge connection", (tester) async {
    when(
      () => mockConnectionService.reconnectAndAwaitOutcome(timeout: any(named: "timeout")),
    ).thenAnswer((_) async {});
    await pumpScreen(tester, hasRegisteredBridges: false);
    verifyNever(() => mockConnectionService.reconnectAndAwaitOutcome(timeout: any(named: "timeout")));

    // The scaffold's sliver refresh control drives the reconnect that the
    // body's own pull-to-refresh used to.
    await tester.fling(find.byType(CustomScrollView), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    verify(() => mockConnectionService.reconnectAndAwaitOutcome(timeout: const Duration(seconds: 15))).called(1);
  });

  // -------------------------------------------------------------------------
  // The connected surfaces: the loading page and the loaded list wear the same
  // title as the disconnected ones, with the machine name as its second line.
  //
  // The list fetch and the machine lookup are handed in as futures so a test can
  // hold either open and observe the state it asserts — a list still loading, a
  // machine not yet named — instead of racing through it. They are created
  // inside the test body on purpose: a Completer made in `setUp` belongs to the
  // enclosing zone, and completing it would never resume the awaits running in
  // the test's own fake-async zone.
  // -------------------------------------------------------------------------

  group("connected to a bridge", () {
    final macbook = BridgeSummary(
      id: "a",
      name: "Macbook-Pro.local",
      hostname: "Macbook-Pro.local",
      platform: BridgePlatform.macos,
      status: BridgeRegistrationStatus.active,
      addedAt: DateTime.utc(2026),
      lastSeenAt: DateTime.utc(2026, 7),
      kind: null,
    );

    /// A one-project list, the payload the loaded-bar tests use.
    ApiResponse<Projects> oneProject() {
      final projects = Projects(
        data: [testProjectSummary(id: "p1", name: "app")],
      );
      return ApiResponse.success(projects);
    }

    setUp(() {
      statusController.add(connected);
      when(() => mockRegisteredBridgesService.hasRegisteredBridges()).thenAnswer((_) async => true);
    });

    /// Frames enough to carry both cubits' await chains — the connection check,
    /// the list fetch, the registered-bridge latch and the bridge lookup —
    /// through to a rebuilt bar. Deliberately not [WidgetTester.pumpAndSettle]:
    /// the loading list's skeleton sheen sweeps forever, so a settle would never
    /// return while the page is still waiting.
    Future<void> drainFrames(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    /// Pumps the screen on a phone viewport, answering the list fetch with
    /// [list] and the machine lookup with [lookup], then drains the initial
    /// async work.
    Future<void> pumpConnected(
      WidgetTester tester, {
      required Future<ApiResponse<Projects>> list,
      required Future<List<BridgeSummary>> lookup,
    }) async {
      when(() => mockProjectRepository.listProjects()).thenAnswer((_) => list);
      when(() => mockRegisteredBridgesService.getRegisteredBridges()).thenAnswer((_) => lookup);
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp());
      await drainFrames(tester);
      // Unmount before the test ends so the shimmer's ticker and appear timer —
      // and the screen's own minute ticker — are disposed rather than left
      // pending.
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
    }

    testWidgets("the loaded list carries the large title alone, the computer online in the bar", (tester) async {
      await pumpConnected(tester, list: Future.value(oneProject()), lookup: Future.value([macbook]));

      expect(largeTitle("All projects"), findsOneWidget);
      expect(find.byType(PregoNavLeadingTitle), findsNothing);
      expectNoComputerLine();
      expect(find.text("Macbook-Pro.local"), findsNothing);
      // Reachable, so the button reads as online rather than carrying the
      // disconnected surfaces' offline state.
      expect(computerButtonOf(tester).semanticLabel, "Computer: Macbook-Pro.local, online");
      expect(computerButtonOf(tester).onPressed, isNotNull);
    });

    testWidgets("while loading, the computer button holds its place without taps", (tester) async {
      // Neither answer arrives: the page stays on its first load with nothing to
      // name yet.
      await pumpConnected(
        tester,
        list: Completer<ApiResponse<Projects>>().future,
        lookup: Completer<List<BridgeSummary>>().future,
      );

      expect(largeTitle("All projects"), findsOneWidget);
      expectNoComputerLine();
      expect(computerButtonOf(tester).onPressed, isNull);
      expect(computerButtonOf(tester).semanticLabel, "Computer");
    });

    testWidgets("the computer's name lands without moving the title or the bar", (tester) async {
      final lookupGate = Completer<List<BridgeSummary>>();

      await pumpConnected(tester, list: Future.value(oneProject()), lookup: lookupGate.future);
      expect(computerButtonOf(tester).onPressed, isNull);
      final titleWhileWaiting = tester.getTopLeft(find.text("All projects"));
      final buttonWhileWaiting = tester.getTopLeft(computerButton);

      lookupGate.complete([macbook]);
      await drainFrames(tester);

      expect(computerButtonOf(tester).onPressed, isNotNull);
      expect(computerButtonOf(tester).semanticLabel, "Computer: Macbook-Pro.local, online");
      expect(tester.getTopLeft(find.text("All projects")), titleWhileWaiting);
      expect(tester.getTopLeft(computerButton), buttonWhileWaiting);
    });

    testWidgets("a lookup with no machine to name leaves the button without taps", (tester) async {
      // An empty answer is the service's fail-soft shape, not an error.
      await pumpConnected(tester, list: Future.value(oneProject()), lookup: Future.value(const []));

      expectNoComputerLine();
      expect(computerButtonOf(tester).onPressed, isNull);
      expect(find.text("All projects"), findsOneWidget);
    });
  });
}
