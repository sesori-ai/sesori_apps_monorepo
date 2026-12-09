import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/cubits/project_inventory/project_list_cubit.dart";
import "package:sesori_dart_core/src/foundation/models/product_analytics/product_analytics_event.dart";
import "package:sesori_dart_core/src/foundation/models/product_analytics/product_analytics_preference.dart";
import "package:sesori_dart_core/src/repositories/models/analytics_delivery_result.dart";
import "package:sesori_dart_core/src/services/models/product_analytics_state.dart";
import "package:sesori_dart_core/src/services/models/project_list_state.dart";
import "package:sesori_dart_core/src/services/models/session_activity_info.dart";
import "package:sesori_dart_core/src/services/product_analytics_service.dart";
import "package:sesori_dart_core/src/services/project_inventory_service.dart";
import "package:sesori_dart_core/src/services/project_list_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

// ---------------------------------------------------------------------------
// Helper
// ---------------------------------------------------------------------------

final projectA = testProjectSummary(id: "A", path: "/home/user/A");
final projectB = testProjectSummary(id: "B", path: "/home/user/B");
final projectC = testProjectSummary(id: "C", path: "/home/user/C");

const _connectionConfig = ServerConnectionConfig(
  relayHost: "relay.example.com",
  authToken: "test-token",
  bridgeId: null,
);
const _connectionHealth = HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false);
const _connectedStatus = ConnectionStatus.connected(
  config: _connectionConfig,
  health: _connectionHealth,
);
const _bridgeOfflineStatus = ConnectionStatus.bridgeOffline(config: _connectionConfig);

class _MockProductAnalyticsService() extends Mock implements ProductAnalyticsService;

void main() {
  setUpAll(() {
    registerAllFallbackValues();
    registerFallbackValue(const ProductAnalyticsEvent.analyticsSchemaReady());
    registerFallbackValue(DateTime.utc(2026));
  });

  group("ProjectListCubit", () {
    late MockProjectRepository mockProjectRepository;
    late FakeCatalogRescanService fakeCatalogRescanService;
    late ProjectListService projectListService;
    late MockConnectionService mockConnectionService;
    late MockSseEventTracker mockSseEventTracker;
    late MockRegisteredBridgesService mockRegisteredBridgesService;
    late FakeSessionUnseenTracker fakeSessionUnseenTracker;
    late MockFailureReporter mockFailureReporter;
    late _MockProductAnalyticsService mockProductAnalyticsService;
    late BehaviorSubject<ConnectionStatus> statusController;
    late BehaviorSubject<ProductAnalyticsState> analyticsStateController;
    late Completer<ApiResponse<Projects>> projectFetchCompleter;

    setUp(() {
      fakeCatalogRescanService = FakeCatalogRescanService();
      mockProjectRepository = MockProjectRepository();
      projectListService = ProjectListService(
        repository: mockProjectRepository,
      );
      mockConnectionService = MockConnectionService();
      mockSseEventTracker = MockSseEventTracker();
      mockRegisteredBridgesService = MockRegisteredBridgesService();
      fakeSessionUnseenTracker = FakeSessionUnseenTracker();
      mockFailureReporter = MockFailureReporter();
      mockProductAnalyticsService = _MockProductAnalyticsService();
      statusController = BehaviorSubject<ConnectionStatus>.seeded(
        _connectedStatus,
      );
      analyticsStateController = BehaviorSubject<ProductAnalyticsState>.seeded(ProductAnalyticsState.initial);
      // Must be stubbed before any cubit is built — constructor subscribes immediately.
      when(() => mockConnectionService.status).thenAnswer((_) => statusController.stream);
      when(() => mockConnectionService.currentStatus).thenAnswer((_) => statusController.value);
      when(
        () => mockConnectionService.reconnectAndAwaitOutcome(timeout: any(named: "timeout")),
      ).thenAnswer((_) async {});
      when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => true);
      // Default: a fresh account with no registered bridge (setup onboarding).
      when(() => mockRegisteredBridgesService.hasRegisteredBridges()).thenAnswer((_) async => false);
      when(() => mockRegisteredBridgesService.getRegisteredBridges()).thenAnswer((_) async => const []);
      when(
        () => mockFailureReporter.recordFailure(
          error: any(named: "error"),
          stackTrace: any(named: "stackTrace"),
          uniqueIdentifier: any(named: "uniqueIdentifier"),
          fatal: any(named: "fatal"),
          reason: any(named: "reason"),
          information: any(named: "information"),
        ),
      ).thenAnswer((_) async {});
      when(
        () => mockProductAnalyticsService.logEvent(
          event: any(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).thenAnswer((_) async => AnalyticsDeliveryResult.acceptedBySdk);
      when(() => mockProductAnalyticsService.state).thenAnswer((_) => analyticsStateController.value);
      when(() => mockProductAnalyticsService.stateStream).thenAnswer((_) => analyticsStateController.stream);
    });

    tearDown(() async {
      await statusController.close();
      await analyticsStateController.close();
    });

    // All stubs must be configured before the independently owned service starts.
    ProjectInventoryService buildInventory() {
      final inventory = ProjectInventoryService(
        connectionService: mockConnectionService,
        sseEventTracker: mockSseEventTracker,
        projectListService: projectListService,
        sessionUnseenTracker: fakeSessionUnseenTracker,
        registeredBridgesService: mockRegisteredBridgesService,
        productAnalyticsService: mockProductAnalyticsService,
        failureReporter: mockFailureReporter,
        catalogRescanService: fakeCatalogRescanService,
      );
      addTearDown(inventory.dispose);
      return inventory;
    }

    // The inventory behind the latest cubit, for driving refreshes the cubit doesn't expose.
    late ProjectInventoryService cubitInventory;
    ProjectListCubit buildCubit() {
      cubitInventory = buildInventory();
      return ProjectListCubit(inventoryService: cubitInventory);
    }

    test("inventory loads headlessly and outlives replacement presentation consumers", () async {
      when(mockProjectRepository.listProjects).thenAnswer((_) async => ApiResponse.success(Projects(data: [projectA])));
      final inventory = buildInventory();
      await inventory.stateStream.firstWhere((state) => state is ProjectListLoaded);
      expect((inventory.state as ProjectListLoaded).projects, [projectA]);
      final first = ProjectListCubit(inventoryService: inventory);
      expect(first.state, same(inventory.state));
      await first.close();
      final second = ProjectListCubit(inventoryService: inventory);
      expect(second.state, same(inventory.state));
      await second.close();
      verify(mockProjectRepository.listProjects).called(1);
    });

    test("switching computers reloads the list and drops a late answer from the previous one", () async {
      ServerConnectionConfig config({required String bridgeId}) =>
          ServerConnectionConfig(relayHost: "relay", authToken: "t", bridgeId: bridgeId);
      statusController.add(
        ConnectionStatus.connected(
          config: config(bridgeId: "a"),
          health: _connectionHealth,
        ),
      );
      final lateAnswer = Completer<ApiResponse<Projects>>();
      final replies = [
        Future.value(ApiResponse.success(Projects(data: [projectA]))),
        lateAnswer.future,
        Future.value(ApiResponse.success(Projects(data: [projectB]))),
      ];
      var reads = 0;
      when(mockProjectRepository.listProjects).thenAnswer((_) => replies[reads++]);
      final inventory = buildInventory();
      await inventory.stateStream.firstWhere((state) => state is ProjectListLoaded);
      final refresh = inventory.refreshProjects();
      await Future<void>.delayed(Duration.zero);

      statusController.add(ConnectionStatus.reconnecting(config: config(bridgeId: "b")));
      await Future<void>.delayed(Duration.zero);
      expect(inventory.state, isA<ProjectListLoading>());

      statusController.add(
        ConnectionStatus.connected(
          config: config(bridgeId: "b"),
          health: _connectionHealth,
        ),
      );
      await inventory.stateStream.firstWhere((state) => state is ProjectListLoaded);
      lateAnswer.complete(ApiResponse.success(Projects(data: [projectA])));
      await refresh;
      await Future<void>.delayed(Duration.zero);

      expect((inventory.state as ProjectListLoaded).projects, [projectB]);
    });

    test("a refresh that races a computer switch keeps loading and loads once connected", () async {
      ServerConnectionConfig config({required String bridgeId}) =>
          ServerConnectionConfig(relayHost: "relay", authToken: "t", bridgeId: bridgeId);
      statusController.add(
        ConnectionStatus.connected(
          config: config(bridgeId: "a"),
          health: _connectionHealth,
        ),
      );
      var reads = 0;
      when(mockProjectRepository.listProjects).thenAnswer(
        (_) async => switch (reads++) {
          0 => ApiResponse.success(Projects(data: [projectA])),
          1 => ApiResponse<Projects>.error(ApiError.generic()),
          _ => ApiResponse.success(Projects(data: [projectB])),
        },
      );
      final inventory = buildInventory();
      await inventory.stateStream.firstWhere((state) => state is ProjectListLoaded);
      final states = <ProjectListState>[];
      final subscription = inventory.stateStream.listen(states.add);
      addTearDown(subscription.cancel);

      statusController.add(ConnectionStatus.reconnecting(config: config(bridgeId: "b")));
      await Future<void>.delayed(Duration.zero);
      final refresh = inventory.refreshProjects();
      await Future<void>.delayed(Duration.zero);
      expect(reads, 2);
      expect(inventory.state, isA<ProjectListLoading>());

      statusController.add(
        ConnectionStatus.connected(
          config: config(bridgeId: "b"),
          health: _connectionHealth,
        ),
      );
      await inventory.stateStream.firstWhere((state) => state is ProjectListLoaded);

      expect(await refresh, isTrue, reason: "the refresh follows the load that replaced it");
      expect(reads, 3, reason: "the switch's own load supersedes the retry without a second read");
      expect((inventory.state as ProjectListLoaded).projects, [projectB]);
      expect(states.whereType<ProjectListFailed>(), isEmpty);
    });

    for (final succeeds in [true, false]) {
      test("headless refresh follows the later owner after its successor applied: $succeeds", () async {
        final replies = List.generate(3, (_) => Completer<ApiResponse<Projects>>());
        var reads = 0;
        when(mockProjectRepository.listProjects).thenAnswer((_) {
          final index = reads++;
          return index == 0 ? Future.value(ApiResponse.success(Projects(data: [projectA]))) : replies[index - 1].future;
        });
        final inventory = buildInventory();
        await inventory.stateStream.firstWhere((state) => state is ProjectListLoaded);
        var settled = false;
        final refresh = inventory.refreshProjects().then((result) {
          settled = true;
          return result;
        });
        unawaited(inventory.loadProjects());
        replies[0].complete(ApiResponse.success(Projects(data: [projectA])));
        await Future<void>.delayed(Duration.zero);
        final subscription = inventory.stateStream
            .where(
              (state) => state is ProjectListLoaded && state.projects.single.id == projectB.id,
            )
            .take(1)
            .listen((_) => unawaited(inventory.refreshProjects()));
        addTearDown(subscription.cancel);
        // Attach the retained-stream observer before the successor publishes.
        await Future<void>.delayed(Duration.zero);
        replies[1].complete(ApiResponse.success(Projects(data: [projectB])));
        await Future<void>.delayed(Duration.zero);
        expect(reads, 4);
        expect(settled, isFalse);
        replies[2].complete(
          succeeds ? ApiResponse.success(Projects(data: [projectC])) : ApiResponse.error(ApiError.generic()),
        );
        expect(await refresh, succeeds);
        expect(reads, 4);
      });
    }

    test("disposing a headless inventory fences a pending result", () async {
      final response = Completer<ApiResponse<Projects>>();
      when(mockProjectRepository.listProjects).thenAnswer((_) => response.future);
      final inventory = buildInventory();
      await Future<void>.delayed(Duration.zero);
      verify(mockProjectRepository.listProjects).called(1);
      final previous = inventory.state;
      await inventory.dispose();
      response.complete(ApiResponse.success(Projects(data: [projectA])));
      await Future<void>.delayed(Duration.zero);
      expect(inventory.state, same(previous));
      verifyNever(
        () => mockProductAnalyticsService.logEvent(
          event: any(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      );
    });

    test("onboarding outcome intents report the nine bounded events", () async {
      when(
        () => mockProjectRepository.listProjects(),
      ).thenAnswer((_) async => ApiResponse.success(const Projects(data: <ProjectSummary>[])));
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);
      clearInteractions(mockProductAnalyticsService);

      cubit
        ..reportNeedHelpMenuOpened(surface: OnboardingSurface.connectSetup)
        ..reportSupportLinkOpened(
          channel: SupportChannel.email,
          surface: OnboardingSurface.connectSetup,
        )
        ..reportWhyBridgeOpened(surface: OnboardingSurface.connectSetup)
        ..reportInstallCommandCopied(
          method: BridgeInstallMethod.curl,
          os: BridgeInstallOs.unix,
          surface: OnboardingSurface.connectSetup,
        )
        ..reportInstallCommandShared(
          method: BridgeInstallMethod.powershell,
          os: BridgeInstallOs.windows,
          surface: OnboardingSurface.connectSetup,
        )
        ..reportRunCommandCopied(surface: OnboardingSurface.bridgeOffline)
        ..reportRunCommandShared(surface: OnboardingSurface.bridgeOffline)
        ..reportDesktopLinkCopied(surface: OnboardingSurface.connectSetup)
        ..reportDesktopLinkShared(surface: OnboardingSurface.connectSetup);

      final events = verify(
        () => mockProductAnalyticsService.logEvent(
          event: captureAny(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).captured.cast<ProductAnalyticsEvent>();
      expect(events, [
        const ProductAnalyticsEvent.needHelpMenuOpened(surface: OnboardingSurface.connectSetup),
        const ProductAnalyticsEvent.supportLinkOpened(
          channel: SupportChannel.email,
          surface: OnboardingSurface.connectSetup,
        ),
        const ProductAnalyticsEvent.whyBridgeOpened(surface: OnboardingSurface.connectSetup),
        const ProductAnalyticsEvent.installCommandCopied(
          method: BridgeInstallMethod.curl,
          os: BridgeInstallOs.unix,
          surface: OnboardingSurface.connectSetup,
        ),
        const ProductAnalyticsEvent.installCommandShared(
          method: BridgeInstallMethod.powershell,
          os: BridgeInstallOs.windows,
          surface: OnboardingSurface.connectSetup,
        ),
        const ProductAnalyticsEvent.runCommandCopied(surface: OnboardingSurface.bridgeOffline),
        const ProductAnalyticsEvent.runCommandShared(surface: OnboardingSurface.bridgeOffline),
        const ProductAnalyticsEvent.desktopLinkCopied(surface: OnboardingSurface.connectSetup),
        const ProductAnalyticsEvent.desktopLinkShared(surface: OnboardingSurface.connectSetup),
      ]);
    });

    test("reports each successful empty and non-empty inventory classification once", () async {
      var projects = const <ProjectSummary>[];
      when(
        () => mockProjectRepository.listProjects(),
      ).thenAnswer((_) async => ApiResponse.success(Projects(data: projects)));
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      projects = [projectA];
      await cubitInventory.refreshProjects();
      await cubitInventory.refreshProjects();
      await Future<void>.delayed(Duration.zero);

      final events = verify(
        () => mockProductAnalyticsService.logEvent(
          event: captureAny(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).captured.cast<ProductAnalyticsEvent>();
      expect(events, [
        const ProductAnalyticsEvent.projectInventoryLoaded(
          inventoryState: AnalyticsInventoryState.empty,
        ),
        const ProductAnalyticsEvent.projectInventoryLoaded(
          inventoryState: AnalyticsInventoryState.nonEmpty,
        ),
      ]);
    });

    test("a deferred non-empty inventory consumes the cubit lifetime guard", () async {
      when(
        () => mockProductAnalyticsService.logEvent(
          event: any(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).thenAnswer((_) async => AnalyticsDeliveryResult.deferredUntilPreference);
      when(
        () => mockProjectRepository.listProjects(),
      ).thenAnswer((_) async => ApiResponse.success(Projects(data: [projectA])));
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      await cubitInventory.refreshProjects();
      await Future<void>.delayed(Duration.zero);

      verify(
        () => mockProductAnalyticsService.logEvent(
          event: const ProductAnalyticsEvent.projectInventoryLoaded(
            inventoryState: AnalyticsInventoryState.nonEmpty,
          ),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).called(1);
    });

    test("an empty inventory retries on the later active preference edge", () async {
      var deliveryResult = AnalyticsDeliveryResult.failed;
      when(
        () => mockProductAnalyticsService.logEvent(
          event: any(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).thenAnswer((_) async => deliveryResult);
      when(
        () => mockProjectRepository.listProjects(),
      ).thenAnswer((_) async => ApiResponse.success(const Projects(data: <ProjectSummary>[])));
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      deliveryResult = AnalyticsDeliveryResult.acceptedBySdk;
      analyticsStateController.add(
        const ProductAnalyticsState(
          preference: ProductAnalyticsPreferenceKnown(
            preference: ProductAnalyticsPreference.enabled,
          ),
          synchronization: ProductAnalyticsSynchronized(),
          availability: ProductAnalyticsActive(),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      verify(
        () => mockProductAnalyticsService.logEvent(
          event: const ProductAnalyticsEvent.projectInventoryLoaded(
            inventoryState: AnalyticsInventoryState.empty,
          ),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).called(2);
      verify(() => mockProjectRepository.listProjects()).called(1);
    });

    test("an empty inventory retries when its pre-activation delivery settles after the active edge", () async {
      final firstDelivery = Completer<AnalyticsDeliveryResult>();
      var deliveryCount = 0;
      when(
        () => mockProductAnalyticsService.logEvent(
          event: any(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).thenAnswer((_) {
        deliveryCount++;
        return deliveryCount == 1 ? firstDelivery.future : Future.value(AnalyticsDeliveryResult.acceptedBySdk);
      });
      when(
        () => mockProjectRepository.listProjects(),
      ).thenAnswer((_) async => ApiResponse.success(const Projects(data: <ProjectSummary>[])));
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await untilCalled(
        () => mockProductAnalyticsService.logEvent(
          event: any(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      );

      analyticsStateController.add(
        const ProductAnalyticsState(
          preference: ProductAnalyticsPreferenceKnown(
            preference: ProductAnalyticsPreference.enabled,
          ),
          synchronization: ProductAnalyticsSynchronized(),
          availability: ProductAnalyticsActive(),
        ),
      );
      firstDelivery.complete(AnalyticsDeliveryResult.failed);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => mockProductAnalyticsService.logEvent(
          event: const ProductAnalyticsEvent.projectInventoryLoaded(
            inventoryState: AnalyticsInventoryState.empty,
          ),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).called(2);
    });

    test("an empty inventory does not retry after the cubit leaves loaded state", () async {
      when(
        () => mockProductAnalyticsService.logEvent(
          event: any(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).thenAnswer((_) async => AnalyticsDeliveryResult.failed);
      var requestCount = 0;
      when(() => mockProjectRepository.listProjects()).thenAnswer(
        (_) async => ++requestCount == 1
            ? ApiResponse.success(const Projects(data: <ProjectSummary>[]))
            : ApiResponse.error(ApiError.generic()),
      );
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      await cubitInventory.loadProjects();
      expect(cubit.state, isA<ProjectListFailed>());
      analyticsStateController.add(
        const ProductAnalyticsState(
          preference: ProductAnalyticsPreferenceKnown(
            preference: ProductAnalyticsPreference.enabled,
          ),
          synchronization: ProductAnalyticsSynchronized(),
          availability: ProductAnalyticsActive(),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      verify(
        () => mockProductAnalyticsService.logEvent(
          event: const ProductAnalyticsEvent.projectInventoryLoaded(
            inventoryState: AnalyticsInventoryState.empty,
          ),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).called(1);
    });

    // -------------------------------------------------------------------------
    // Test 1: constructor triggers load — success with projects
    // -------------------------------------------------------------------------

    blocTest<ProjectListCubit, ProjectListState>(
      "constructor triggers loadProjects: emits ProjectListLoaded with fetched projects",
      build: () {
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer((_) async => ApiResponse.success(Projects(data: [testProjectSummary()])));
        return buildCubit();
      },
      expect: () => [
        isA<ProjectListLoaded>().having(
          (s) => s.projects,
          "projects",
          [testProjectSummary()],
        ),
      ],
    );

    late Completer<bool> initialConnectCompleter;

    blocTest<ProjectListCubit, ProjectListState>(
      "constructor waits for relay connection attempt before initial project fetch",
      build: () {
        statusController.add(const ConnectionStatus.disconnected());
        initialConnectCompleter = Completer<bool>();
        when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) => initialConnectCompleter.future);
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer((_) async => ApiResponse.success(Projects(data: [testProjectSummary()])));
        addTearDown(() {
          if (!initialConnectCompleter.isCompleted) initialConnectCompleter.complete(false);
        });
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        verifyNever(() => mockProjectRepository.listProjects());

        final captured = verify(() => mockConnectionService.connectWithFreshAuthToken());
        captured.called(1);

        // A successful connect brings the bridge online, so the initial load
        // proceeds to fetch projects (rather than the onboarding state).
        statusController.add(_connectedStatus);
        initialConnectCompleter.complete(true);
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => [
        isA<ProjectListLoaded>().having(
          (s) => s.projects,
          "projects",
          [testProjectSummary()],
        ),
      ],
      verify: (_) {
        verify(() => mockProjectRepository.listProjects()).called(1);
      },
    );

    // -------------------------------------------------------------------------
    // Test 2: load success with empty list
    // -------------------------------------------------------------------------

    blocTest<ProjectListCubit, ProjectListState>(
      "load success with empty list: emits ProjectListLoaded with empty projects",
      build: () {
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer((_) async => ApiResponse.success(const Projects(data: <ProjectSummary>[])));
        return buildCubit();
      },
      expect: () => [
        isA<ProjectListLoaded>().having(
          (s) => s.projects,
          "projects",
          isEmpty,
        ),
      ],
    );

    // -------------------------------------------------------------------------
    // Test 3: load failure — listProjects returns an error
    // -------------------------------------------------------------------------

    blocTest<ProjectListCubit, ProjectListState>(
      "load failure: listProjects error emits ProjectListFailed",
      build: () {
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        return buildCubit();
      },
      expect: () => [
        isA<ProjectListFailed>(),
      ],
    );

    test("a failed load retries on its own with growing waits, then stops", () {
      fakeAsync((async) {
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        final inventory = buildInventory();
        async.flushMicrotasks();
        verify(() => mockProjectRepository.listProjects()).called(1);

        for (final delay in failedLoadRetryDelays) {
          async.elapse(delay - const Duration(milliseconds: 1));
          verifyNever(() => mockProjectRepository.listProjects());
          async.elapse(const Duration(milliseconds: 1));
          verify(() => mockProjectRepository.listProjects()).called(1);
          expect(inventory.state, isA<ProjectListFailed>());
        }

        async.elapse(const Duration(hours: 1));
        verifyNever(() => mockProjectRepository.listProjects());
      });
    });

    test("an automatic retry that succeeds loads the list", () {
      fakeAsync((async) {
        var calls = 0;
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async =>
              ++calls == 1 ? ApiResponse.error(ApiError.generic()) : ApiResponse.success(Projects(data: [projectA])),
        );
        final inventory = buildInventory();
        async.flushMicrotasks();
        expect(inventory.state, isA<ProjectListFailed>());

        async.elapse(failedLoadRetryDelays.first);
        expect(inventory.state, isA<ProjectListLoaded>());
        async.elapse(const Duration(hours: 1));
        expect(calls, 2);
      });
    });

    test("a connection change cancels the pending retry and reloads by itself", () {
      fakeAsync((async) {
        var calls = 0;
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async =>
              ++calls == 1 ? ApiResponse.error(ApiError.generic()) : ApiResponse.success(Projects(data: [projectA])),
        );
        final inventory = buildInventory();
        async.flushMicrotasks();
        expect(inventory.state, isA<ProjectListFailed>());

        statusController.add(const ConnectionStatus.reconnecting(config: _connectionConfig));
        async.elapse(const Duration(hours: 1));
        expect(calls, 1);

        statusController.add(_connectedStatus);
        async.flushMicrotasks();
        expect(calls, 2);
        expect(inventory.state, isA<ProjectListLoaded>());
      });
    });

    test("a manual retry held open replaces the pending automatic one, and its list lands", () {
      fakeAsync((async) {
        final held = Completer<ApiResponse<Projects>>();
        var calls = 0;
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) => ++calls == 1 ? Future.value(ApiResponse.error(ApiError.generic())) : held.future,
        );
        final inventory = buildInventory();
        async.flushMicrotasks();
        expect(inventory.state, isA<ProjectListFailed>());

        unawaited(inventory.refreshIfFailed());
        async.flushMicrotasks();
        async.elapse(const Duration(hours: 1));
        expect(calls, 2);

        held.complete(ApiResponse.success(Projects(data: [projectA])));
        async.flushMicrotasks();
        expect(inventory.state, isA<ProjectListLoaded>());
        expect(calls, 2);
      });
    });

    test("a manual retry joins an automatic one already in flight instead of superseding it", () {
      fakeAsync((async) {
        final held = Completer<ApiResponse<Projects>>();
        var calls = 0;
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) => ++calls == 1 ? Future.value(ApiResponse.error(ApiError.generic())) : held.future,
        );
        final inventory = buildInventory();
        async.flushMicrotasks();

        async.elapse(failedLoadRetryDelays.first);
        expect(calls, 2);
        var manualDone = false;
        unawaited(inventory.refreshIfFailed().then((_) => manualDone = true));
        async.flushMicrotasks();
        expect(calls, 2);

        held.complete(ApiResponse.success(Projects(data: [projectA])));
        async.flushMicrotasks();
        expect(manualDone, isTrue);
        expect(inventory.state, isA<ProjectListLoaded>());
        async.elapse(const Duration(hours: 1));
        expect(calls, 2);
      });
    });

    test("a catalog read that supersedes a retry and fails still leaves the next retry pending", () {
      fakeAsync((async) {
        final held = Completer<ApiResponse<Projects>>();
        var calls = 0;
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) => switch (++calls) {
            2 => held.future,
            4 => Future.value(ApiResponse.success(Projects(data: [projectA]))),
            _ => Future.value(ApiResponse.error(ApiError.generic())),
          },
        );
        final inventory = buildInventory();
        async.flushMicrotasks();

        // The first automatic retry is in flight when a catalog read replaces it.
        async.elapse(failedLoadRetryDelays.first);
        expect(calls, 2);
        fakeCatalogRescanService.emitCatalogChanged();
        async.flushMicrotasks();
        expect(calls, 3);
        held.complete(ApiResponse.success(Projects(data: [projectB])));
        async.flushMicrotasks();
        expect(inventory.state, isA<ProjectListFailed>());

        async.elapse(failedLoadRetryDelays[1]);
        expect(calls, 4);
        expect(inventory.state, isA<ProjectListLoaded>());
      });
    });

    test("the automatic retry waits for a connected bridge", () {
      fakeAsync((async) {
        statusController.add(const ConnectionStatus.connectionLost(config: _connectionConfig));
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        final inventory = buildInventory();
        async.flushMicrotasks();
        expect(inventory.state, isA<ProjectListFailed>());

        async.elapse(const Duration(hours: 1));
        verify(() => mockProjectRepository.listProjects()).called(1);
      });
    });

    test("refreshIfFailed reloads a failed list and leaves a loaded one alone", () async {
      var calls = 0;
      when(() => mockProjectRepository.listProjects()).thenAnswer(
        (_) async =>
            ++calls == 1 ? ApiResponse.error(ApiError.generic()) : ApiResponse.success(Projects(data: [projectA])),
      );
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await pumpEventQueue();
      expect(cubit.state, isA<ProjectListFailed>());

      await cubit.refreshIfFailed();
      expect(cubit.state, isA<ProjectListLoaded>());
      await cubit.refreshIfFailed();
      expect(calls, 2);
    });

    // -------------------------------------------------------------------------
    // Bridge-disconnected onboarding
    // -------------------------------------------------------------------------

    group("bridge disconnected onboarding", () {
      blocTest<ProjectListCubit, ProjectListState>(
        "initial load while disconnected emits bridgeDisconnected without fetching",
        build: () {
          statusController.add(const ConnectionStatus.disconnected());
          // Connect attempt resolves but the bridge stays unreachable.
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => false);
          return buildCubit();
        },
        expect: () => [isA<ProjectListBridgeDisconnected>()],
        verify: (_) {
          verifyNever(() => mockProjectRepository.listProjects());
        },
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "bridge going offline keeps a non-empty loaded list (top-nav banner owns the messaging)",
        build: () {
          when(() => mockProjectRepository.listProjects()).thenAnswer(
            (_) async => ApiResponse.success(Projects(data: [testProjectSummary()])),
          );
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero);
          statusController.add(_bridgeOfflineStatus);
          await Future<void>.delayed(Duration.zero);
        },
        skip: 1, // constructor's ProjectListLoaded
        expect: () => <ProjectListState>[],
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "bridge going offline with an empty loaded list surfaces the onboarding",
        build: () {
          when(() => mockProjectRepository.listProjects()).thenAnswer(
            (_) async => ApiResponse.success(const Projects(data: <ProjectSummary>[])),
          );
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero);
          statusController.add(_bridgeOfflineStatus);
          await Future<void>.delayed(Duration.zero);
        },
        skip: 1, // constructor's ProjectListLoaded
        expect: () => [isA<ProjectListBridgeDisconnected>()],
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "bridge coming back after a kept loaded list refreshes silently (no loading flash)",
        build: () {
          when(() => mockProjectRepository.listProjects()).thenAnswer(
            (_) async => ApiResponse.success(Projects(data: [projectA])),
          );
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero);
          statusController.add(_bridgeOfflineStatus);
          await Future<void>.delayed(Duration.zero);
          when(() => mockProjectRepository.listProjects()).thenAnswer(
            (_) async => ApiResponse.success(Projects(data: [projectA, projectB])),
          );
          statusController.add(_connectedStatus);
          await Future<void>.delayed(Duration.zero);
        },
        skip: 1, // constructor's ProjectListLoaded
        expect: () => [
          isA<ProjectListLoaded>().having((s) => s.projects.length, "projects count after reconnect", 2),
        ],
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "bridge coming online loads projects from the onboarding state",
        build: () {
          statusController.add(const ConnectionStatus.disconnected());
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => false);
          when(() => mockProjectRepository.listProjects()).thenAnswer(
            (_) async => ApiResponse.success(Projects(data: [testProjectSummary()])),
          );
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero);
          statusController.add(_connectedStatus);
          await Future<void>.delayed(Duration.zero);
        },
        skip: 1, // initial ProjectListBridgeDisconnected
        expect: () => [
          isA<ProjectListLoading>(),
          isA<ProjectListLoaded>().having((s) => s.projects.length, "projects count after connect", 1),
        ],
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "fetch error while the bridge is unavailable emits bridgeDisconnected, not failed",
        build: () {
          when(() => mockProjectRepository.listProjects()).thenAnswer(
            (_) async => ApiResponse.success(Projects(data: [testProjectSummary()])),
          );
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero);
          // Bridge becomes unavailable; drive loadProjects() directly (no status
          // event) so the fetch-error branch is exercised, not the listener.
          when(() => mockConnectionService.currentStatus).thenReturn(_bridgeOfflineStatus);
          when(() => mockProjectRepository.listProjects()).thenAnswer(
            (_) async => ApiResponse.error(ApiError.generic()),
          );
          await cubitInventory.loadProjects();
        },
        skip: 1, // constructor's ProjectListLoaded
        expect: () => [
          isA<ProjectListLoading>(),
          isA<ProjectListBridgeDisconnected>(),
        ],
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "live ConnectionDisconnected while loaded surfaces the onboarding",
        build: () {
          when(
            () => mockProjectRepository.listProjects(),
          ).thenAnswer((_) async => ApiResponse.success(Projects(data: [testProjectSummary()])));
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero);
          statusController.add(const ConnectionStatus.disconnected());
          await Future<void>.delayed(Duration.zero);
        },
        skip: 1, // constructor's ProjectListLoaded
        expect: () => [isA<ProjectListBridgeDisconnected>()],
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "transient connection states do not disturb the onboarding",
        build: () {
          statusController.add(const ConnectionStatus.disconnected());
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => false);
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero);
          // ConnectionReconnecting / ConnectionLost must NOT replace the
          // onboarding (the cubit's transient-state no-op) — keeps it stable.
          statusController.add(const ConnectionStatus.reconnecting(config: _connectionConfig));
          statusController.add(const ConnectionStatus.connectionLost(config: _connectionConfig));
          await Future<void>.delayed(Duration.zero);
        },
        skip: 1, // initial ProjectListBridgeDisconnected
        expect: () => <ProjectListState>[],
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "reconnectBridge: establishes a fresh connection and loads projects",
        build: () {
          statusController.add(const ConnectionStatus.disconnected());
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => false);
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero); // initial -> bridgeDisconnected
          when(
            () => mockProjectRepository.listProjects(),
          ).thenAnswer((_) async => ApiResponse.success(Projects(data: [testProjectSummary()])));
          // A subsequent connect attempt succeeds. Mutate currentStatus directly
          // (no stream event) so we isolate reconnectBridge's own fetch path.
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async {
            when(() => mockConnectionService.currentStatus).thenReturn(_connectedStatus);
            return true;
          });
          await cubit.reconnectBridge();
        },
        skip: 1, // initial ProjectListBridgeDisconnected
        expect: () => [
          isA<ProjectListLoaded>().having((s) => s.projects.length, "projects after reconnect", 1),
        ],
      );

      // Regression: a real ConnectionConnected stream event fires *during*
      // reconnectBridge's connect (the BehaviorSubject delivers it as the
      // production ConnectionService does). Before the _reconnectBridgeInFlight
      // guard this drove _onConnectionStatusChanged into its own loadProjects()
      // — a second, non-coalesced fetch plus a full-screen loading() flash over
      // the onboarding. The guard makes reconnectBridge the sole, silent fetch.
      blocTest<ProjectListCubit, ProjectListState>(
        "reconnectBridge: a ConnectionConnected event during connect neither double-fetches nor flashes loading",
        build: () {
          statusController.add(const ConnectionStatus.disconnected());
          // Initial connect fails -> bridgeDisconnected onboarding.
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => false);
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero); // initial -> bridgeDisconnected
          when(
            () => mockProjectRepository.listProjects(),
          ).thenAnswer((_) async => ApiResponse.success(Projects(data: [testProjectSummary()])));
          // The reconnect succeeds and, like the real service, publishes the
          // ConnectionConnected transition on the status stream — which the
          // cubit also listens to via _onConnectionStatusChanged.
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async {
            statusController.add(_connectedStatus);
            return true;
          });
          await cubit.reconnectBridge();
          await Future<void>.delayed(Duration.zero); // flush any deferred listener microtasks
        },
        skip: 1, // initial ProjectListBridgeDisconnected
        expect: () => [
          // A single terminal Loaded — no ProjectListLoading flash from a
          // duplicate loadProjects() driven by the status listener.
          isA<ProjectListLoaded>().having((s) => s.projects.length, "projects after reconnect", 1),
        ],
        verify: (_) {
          // Only reconnectBridge fetched; the listener's reload was suppressed.
          verify(() => mockProjectRepository.listProjects()).called(1);
        },
      );

      // Regression: the bridge-offline view's Reconnect button and the page's
      // pull-to-refresh both drive reconnectBridge, and neither blocks the
      // other. Overlapping triggers must share one attempt: a second pass would
      // fetch again behind the first and clear _reconnectBridgeInFlight while
      // the first is still connecting, re-opening the duplicate-reload window
      // that flag exists to close.
      blocTest<ProjectListCubit, ProjectListState>(
        "reconnectBridge: overlapping triggers coalesce into a single attempt",
        build: () {
          statusController.add(const ConnectionStatus.disconnected());
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => false);
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero); // initial -> bridgeDisconnected
          when(
            () => mockProjectRepository.listProjects(),
          ).thenAnswer((_) async => ApiResponse.success(Projects(data: [testProjectSummary()])));
          // Hold the connect open so the second trigger lands mid-attempt.
          final connect = Completer<bool>();
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) {
            when(() => mockConnectionService.currentStatus).thenReturn(_connectedStatus);
            return connect.future;
          });

          final fromButton = cubit.reconnectBridge();
          final fromPullToRefresh = cubit.reconnectBridge();
          connect.complete(true);
          await Future.wait([fromButton, fromPullToRefresh]);
        },
        skip: 1, // initial ProjectListBridgeDisconnected
        expect: () => [
          // One terminal Loaded: the second trigger awaited the first's future
          // rather than running a fetch of its own.
          isA<ProjectListLoaded>().having((s) => s.projects.length, "projects after reconnect", 1),
        ],
        verify: (_) {
          // The constructor's attempt plus one coalesced reconnect — not two.
          verify(() => mockConnectionService.connectWithFreshAuthToken()).called(2);
          verify(() => mockProjectRepository.listProjects()).called(1);
        },
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "reconnectBridge: stays on onboarding (no fetch) when the bridge is still unreachable",
        build: () {
          statusController.add(const ConnectionStatus.disconnected());
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => false);
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero);
          await cubit.reconnectBridge();
        },
        skip: 1, // initial ProjectListBridgeDisconnected
        expect: () => <ProjectListState>[],
        verify: (_) {
          // Constructor + reconnectBridge each attempt a fresh connection.
          verify(() => mockConnectionService.connectWithFreshAuthToken()).called(2);
          verifyNever(() => mockProjectRepository.listProjects());
        },
      );
    });

    // -------------------------------------------------------------------------
    // Registered-bridges decision: which bridge-disconnected flow to show.
    //
    // The cubit delegates the lookup to RegisteredBridgesService and only
    // reflects the answer; the resolution tiers, latching and reactive stream
    // are the service's own concern (see registered_bridges_service_test.dart).
    // -------------------------------------------------------------------------

    group("registered bridges decision", () {
      late Completer<bool> pendingLookupGate;

      blocTest<ProjectListCubit, ProjectListState>(
        "no registered bridge: bridgeDisconnected carries hasRegisteredBridges=false (setup onboarding)",
        build: () {
          statusController.add(const ConnectionStatus.disconnected());
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => false);
          when(() => mockRegisteredBridgesService.hasRegisteredBridges()).thenAnswer((_) async => false);
          return buildCubit();
        },
        expect: () => [
          isA<ProjectListBridgeDisconnected>().having(
            (s) => s.hasRegisteredBridges,
            "hasRegisteredBridges",
            isFalse,
          ),
        ],
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "registered bridge exists: bridgeDisconnected carries hasRegisteredBridges=true (turn-on view)",
        build: () {
          statusController.add(const ConnectionStatus.disconnected());
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => false);
          when(() => mockRegisteredBridgesService.hasRegisteredBridges()).thenAnswer((_) async => true);
          return buildCubit();
        },
        expect: () => [
          isA<ProjectListBridgeDisconnected>().having((s) => s.hasRegisteredBridges, "hasRegisteredBridges", isTrue),
        ],
        // Naming the machine that bridge is belongs to BridgeIdentityCubit, so
        // this cubit only ever asks for the boolean latch.
        verify: (_) => verifyNever(() => mockRegisteredBridgesService.getRegisteredBridges()),
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "connection recovery during the lookup suppresses the stale bridgeDisconnected emit",
        build: () {
          statusController.add(const ConnectionStatus.disconnected());
          when(() => mockConnectionService.connectWithFreshAuthToken()).thenAnswer((_) async => false);
          pendingLookupGate = Completer<bool>();
          when(() => mockRegisteredBridgesService.hasRegisteredBridges()).thenAnswer((_) => pendingLookupGate.future);
          addTearDown(() {
            if (!pendingLookupGate.isCompleted) pendingLookupGate.complete(false);
          });
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero); // lookup now in flight
          // The bridge connects while the lookup is pending. Mutate currentStatus
          // directly (no stream event) so only the post-lookup guard is exercised.
          when(() => mockConnectionService.currentStatus).thenReturn(_connectedStatus);
          pendingLookupGate.complete(true);
          await Future<void>.delayed(Duration.zero);
        },
        // No bridgeDisconnected over the recovered connection — the loading
        // state stays until the connected transition drives the next fetch.
        expect: () => <ProjectListState>[],
      );
    });

    // -------------------------------------------------------------------------
    // Test 5: explicit loadProjects call — re-fetches and re-emits
    // -------------------------------------------------------------------------

    blocTest<ProjectListCubit, ProjectListState>(
      "explicit loadProjects call: re-fetches and emits loading then loaded",
      build: () {
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer((_) async => ApiResponse.success(Projects(data: [testProjectSummary()])));
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        await cubitInventory.loadProjects();
      },
      expect: () => [
        isA<ProjectListLoaded>(), // constructor's async load
        isA<ProjectListLoading>(), // explicit loadProjects begins
        isA<ProjectListLoaded>(), // explicit loadProjects completes
      ],
    );

    // -------------------------------------------------------------------------
    // Test 7: projects are returned as-is, including virtual global entries
    // -------------------------------------------------------------------------

    blocTest<ProjectListCubit, ProjectListState>(
      "project with id 'global' is preserved in the loaded project list",
      build: () {
        const projectPathField =
            "work"
            "tree";
        final globalProject = ProjectSummary.fromJson({
          "id": "global",
          projectPathField: "/",
          "time": {
            "created": 1700000000000,
            "updated": 1700000000000,
          },
        });
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async => ApiResponse.success(Projects(data: [globalProject, testProjectSummary()])),
        );
        return buildCubit();
      },
      expect: () => [
        isA<ProjectListLoaded>()
            .having(
              (s) => s.projects.any((p) => p.id == "global"),
              "contains global project",
              isTrue,
            )
            .having(
              (s) => s.projects.length,
              "projects length",
              2,
            ),
      ],
    );

    // -------------------------------------------------------------------------
    // Test 8: refreshProjects success — no loading state, emits loaded, returns true
    // -------------------------------------------------------------------------

    blocTest<ProjectListCubit, ProjectListState>(
      "refreshProjects: emits loaded without loading state and returns true",
      build: () {
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer((_) async => ApiResponse.success(Projects(data: [testProjectSummary()])));
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async => ApiResponse.success(Projects(data: [testProjectSummary(name: "Refreshed")])),
        );
        final result = await cubitInventory.refreshProjects();
        expect(result, isTrue);
      },
      skip: 1,
      expect: () => [
        isA<ProjectListLoaded>().having(
          (s) => s.projects.first.name,
          "refreshed project name",
          "Refreshed",
        ),
      ],
    );

    // -------------------------------------------------------------------------
    // Test 9: refreshProjects failure — keeps current state, returns false
    // -------------------------------------------------------------------------

    blocTest<ProjectListCubit, ProjectListState>(
      "refreshProjects: keeps current state and returns false on API failure",
      build: () {
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer((_) async => ApiResponse.success(Projects(data: [testProjectSummary()])));
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        final result = await cubitInventory.refreshProjects();
        expect(result, isFalse);
      },
      skip: 1,
      expect: () => <ProjectListState>[],
    );

    blocTest<ProjectListCubit, ProjectListState>(
      "running activity received after REST creates an activity-ordered prefix",
      build: () {
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async => ApiResponse.success(Projects(data: [projectA, projectB, projectC])),
        );
        return buildCubit();
      },
      act: (_) async {
        await Future<void>.delayed(Duration.zero);
        mockSseEventTracker.emitSessionActivity({
          "A": {
            "a": const SessionActivityInfo(
              sending: null,
              mainAgentRunning: true,
              isRunning: true,
              lastUserActivityAt: 20,
              updatedAt: null,
            ),
          },
          "C": {
            "c": const SessionActivityInfo(
              sending: null,
              backgroundTaskCount: 1,
              isRunning: true,
              lastUserActivityAt: 10,
              updatedAt: null,
            ),
          },
        });
        await Future<void>.delayed(Duration.zero);
      },
      skip: 1,
      expect: () => [
        isA<ProjectListLoaded>().having(
          (state) => state.projects.map((project) => project.id).toList(),
          "project order",
          ["A", "C", "B"],
        ),
      ],
    );

    blocTest<ProjectListCubit, ProjectListState>(
      "running activity received before REST is applied when projects arrive",
      build: () {
        mockSseEventTracker.emitSessionActivity({
          "A": {
            "a": const SessionActivityInfo(
              sending: null,
              mainAgentRunning: true,
              isRunning: true,
              lastUserActivityAt: 20,
              updatedAt: null,
            ),
          },
          "C": {
            "c": const SessionActivityInfo(
              sending: null,
              backgroundTaskCount: 1,
              isRunning: true,
              lastUserActivityAt: 10,
              updatedAt: null,
            ),
          },
        });
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async => ApiResponse.success(Projects(data: [projectA, projectB, projectC])),
        );
        return buildCubit();
      },
      expect: () => [
        isA<ProjectListLoaded>().having(
          (state) => state.projects.map((project) => project.id).toList(),
          "project order",
          ["A", "C", "B"],
        ),
      ],
    );

    test("live session marker reorders projects whose roots are already running", () async {
      when(() => mockProjectRepository.listProjects()).thenAnswer(
        (_) async => ApiResponse.success(Projects(data: [projectA, projectB])),
      );
      mockSseEventTracker.emitSessionActivity({
        "A": {
          "a": const SessionActivityInfo(
            sending: null,
            mainAgentRunning: true,
            isRunning: true,
            lastUserActivityAt: 20,
            updatedAt: null,
          ),
        },
        "B": {
          "b": const SessionActivityInfo(
            sending: null,
            mainAgentRunning: true,
            isRunning: true,
            lastUserActivityAt: 10,
            updatedAt: null,
          ),
        },
      });

      final cubit = buildCubit();
      addTearDown(cubit.close);
      await cubit.stream.firstWhere((state) => state is ProjectListLoaded);
      expect((cubit.state as ProjectListLoaded).projects.map((project) => project.id), ["A", "B"]);

      fakeSessionUnseenTracker.emitSessionUnseen({
        "A": {"a": (unseen: false, lastUserActivityAt: 20)},
        "B": {"b": (unseen: true, lastUserActivityAt: 30)},
      });
      await Future<void>.delayed(Duration.zero);

      expect((cubit.state as ProjectListLoaded).projects.map((project) => project.id), ["B", "A"]);
    });

    // =========================================================================
    // Project timestamp updates (no fetch)
    // =========================================================================

    blocTest<ProjectListCubit, ProjectListState>(
      "projectTimestampUpdates: updates matching project timestamp and re-sorts",
      build: () {
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            Projects(
              data: [
                testProjectSummary(id: "A", name: "Alpha"),
                testProjectSummary(id: "B", name: "Bravo"),
                testProjectSummary(id: "C", name: "Charlie"),
              ],
            ),
          ),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        mockSseEventTracker.emitProjectTimestampUpdate({"B": 9999999999999});
        await Future<void>.delayed(Duration.zero);
      },
      skip: 1,
      expect: () => [
        isA<ProjectListLoaded>().having(
          (s) => s.projects.map((p) => p.id).toList(),
          "projects order",
          ["B", "A", "C"],
        ),
      ],
      verify: (_) {
        verify(() => mockProjectRepository.listProjects()).called(1);
      },
    );

    blocTest<ProjectListCubit, ProjectListState>(
      "projectTimestampUpdates: stale update cannot regress or reorder projects",
      build: () {
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            const Projects(
              data: [
                ProjectSummary(
                  id: "A",
                  name: "Alpha",
                  path: "/A",
                  time: ProjectTime(created: 1000, updated: 3000),
                ),
                ProjectSummary(
                  id: "B",
                  name: "Bravo",
                  path: "/B",
                  time: ProjectTime(created: 1000, updated: 2000),
                ),
              ],
            ),
          ),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        mockSseEventTracker.emitProjectTimestampUpdate({"A": 1000});
        await Future<void>.delayed(Duration.zero);
      },
      skip: 1,
      expect: () => <ProjectListState>[],
      verify: (cubit) {
        final loaded = cubit.state as ProjectListLoaded;
        expect(loaded.projects.map((project) => project.id), ["A", "B"]);
        expect(loaded.projects.first.time?.updated, 3000);
        verify(() => mockProjectRepository.listProjects()).called(1);
      },
    );

    blocTest<ProjectListCubit, ProjectListState>(
      "projectTimestampUpdates: event during initial fetch is merged before first loaded emit",
      build: () {
        projectFetchCompleter = Completer<ApiResponse<Projects>>();
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) => projectFetchCompleter.future);
        addTearDown(() {
          if (!projectFetchCompleter.isCompleted) {
            projectFetchCompleter.complete(ApiResponse.success(const Projects(data: [])));
          }
        });
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        verify(() => mockProjectRepository.listProjects()).called(1);
        mockSseEventTracker.emitProjectTimestampUpdate({"B": 4000});
        projectFetchCompleter.complete(
          ApiResponse.success(
            const Projects(
              data: [
                ProjectSummary(
                  id: "A",
                  name: "Alpha",
                  path: "/A",
                  time: ProjectTime(created: 1000, updated: 3000),
                ),
                ProjectSummary(
                  id: "B",
                  name: "Bravo",
                  path: "/B",
                  time: ProjectTime(created: 1000, updated: 2000),
                ),
              ],
            ),
          ),
        );
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => [
        isA<ProjectListLoaded>()
            .having(
              (state) => state.projects.map((project) => project.id).toList(),
              "project order",
              ["B", "A"],
            )
            .having(
              (state) => state.projects.first.time?.updated,
              "live timestamp",
              4000,
            ),
      ],
      verify: (_) {
        verifyNoMoreInteractions(mockProjectRepository);
      },
    );

    test("projectTimestampUpdates: a project opened elsewhere is listed without a manual refresh", () async {
      final alpha = testProjectSummary(id: "A", name: "Alpha");
      final opened = testProjectSummary(id: "opened", name: "Opened");
      var bridgeProjects = [alpha];
      when(
        () => mockProjectRepository.listProjects(),
      ).thenAnswer((_) async => ApiResponse.success(Projects(data: bridgeProjects)));
      final listedProjects = <List<ProjectSummary>>[];
      final listedSubscription = projectListService.listedProjects.listen(listedProjects.add);
      addTearDown(listedSubscription.cancel);
      final inventory = buildInventory();
      await inventory.stateStream.firstWhere((state) => state is ProjectListLoaded);

      // Another surface opens the folder: the bridge commits it, then reports
      // its activity time.
      bridgeProjects = [alpha, opened];
      mockSseEventTracker.emitProjectTimestampUpdate({"opened": 1700000000001});
      await inventory.stateStream.firstWhere(
        (state) => state is ProjectListLoaded && state.projects.any((project) => project.id == "opened"),
      );

      verify(() => mockProjectRepository.listProjects()).called(2);
      // The listed projects include the project from this snapshot.
      expect(listedProjects.last.map((project) => project.id), containsAll(["A", "opened"]));
    });

    test("projectTimestampUpdates: an unlisted project re-reads the list only when it advances", () async {
      when(
        () => mockProjectRepository.listProjects(),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          Projects(
            data: [testProjectSummary(id: "A", name: "Alpha")],
          ),
        ),
      );
      final inventory = buildInventory();
      await inventory.stateStream.firstWhere((state) => state is ProjectListLoaded);
      clearInteractions(mockProjectRepository);

      // A hidden project's session reports activity: the read finds it still hidden.
      mockSseEventTracker.emitProjectTimestampUpdate({"hidden": 1});
      await Future<void>.delayed(Duration.zero);
      verify(() => mockProjectRepository.listProjects()).called(1);

      // The cumulative map keeps the hidden entry; a listed project's update
      // does not read again because of it.
      mockSseEventTracker.emitProjectTimestampUpdate({"hidden": 1, "A": 9999999999999});
      await Future<void>.delayed(Duration.zero);
      verifyNever(() => mockProjectRepository.listProjects());

      mockSseEventTracker.emitProjectTimestampUpdate({"hidden": 2, "A": 9999999999999});
      await Future<void>.delayed(Duration.zero);
      verify(() => mockProjectRepository.listProjects()).called(1);
    });

    blocTest<ProjectListCubit, ProjectListState>(
      "projectTimestampUpdates: ignores projects with null time",
      build: () {
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            const Projects(
              data: [
                ProjectSummary(id: "A", name: "Alpha", path: "/A", time: null),
              ],
            ),
          ),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        mockSseEventTracker.emitProjectTimestampUpdate({"A": 9999999999999});
        await Future<void>.delayed(Duration.zero);
      },
      skip: 1,
      expect: () => <ProjectListState>[],
      verify: (_) {
        verify(() => mockProjectRepository.listProjects()).called(1);
      },
    );

    blocTest<ProjectListCubit, ProjectListState>(
      "projectTimestampUpdates: ignored when state is not ProjectListLoaded",
      build: () {
        final completer = Completer<ApiResponse<Projects>>();
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) => completer.future);
        return buildCubit();
      },
      act: (cubit) async {
        mockSseEventTracker.emitProjectTimestampUpdate({"A": 9999999999999});
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => <ProjectListState>[],
    );

    blocTest<ProjectListCubit, ProjectListState>(
      "projectTimestampUpdates: sorts by updated desc then effective name then id",
      build: () {
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            const Projects(
              data: [
                ProjectSummary(
                  id: "B",
                  name: "Bravo",
                  time: ProjectTime(created: 1000, updated: 2000),
                  path: "/B",
                ),
                ProjectSummary(
                  id: "a",
                  name: "alpha",
                  time: ProjectTime(created: 1000, updated: 3000),
                  path: "/a",
                ),
                ProjectSummary(
                  id: "A",
                  name: "Alpha",
                  time: ProjectTime(created: 1000, updated: 3000),
                  path: "/A",
                ),
              ],
            ),
          ),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        mockSseEventTracker.emitProjectTimestampUpdate({"B": 3000});
        await Future<void>.delayed(Duration.zero);
      },
      skip: 1,
      expect: () => [
        isA<ProjectListLoaded>().having(
          (s) => s.projects.map((p) => p.id).toList(),
          "projects order",
          ["A", "a", "B"],
        ),
      ],
    );

    blocTest<ProjectListCubit, ProjectListState>(
      "REST project list is sorted by updated desc then effective name then id",
      build: () {
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            const Projects(
              data: [
                ProjectSummary(id: "null", name: "First", path: "/null", time: null),
                ProjectSummary(
                  id: "B",
                  name: "bravo",
                  path: "/B",
                  time: ProjectTime(created: 1000, updated: 2000),
                ),
                ProjectSummary(
                  id: "a",
                  name: "alpha",
                  path: "/a",
                  time: ProjectTime(created: 1000, updated: 3000),
                ),
                ProjectSummary(
                  id: "A",
                  name: "Alpha",
                  path: "/A",
                  time: ProjectTime(created: 1000, updated: 3000),
                ),
              ],
            ),
          ),
        );
        return buildCubit();
      },
      expect: () => [
        isA<ProjectListLoaded>().having(
          (s) => s.projects.map((p) => p.id).toList(),
          "projects order",
          ["A", "a", "B", "null"],
        ),
      ],
    );

    blocTest<ProjectListCubit, ProjectListState>(
      "connection reconnect triggers silent refresh",
      build: () {
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async => ApiResponse.success(Projects(data: [testProjectSummary()])),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        // Change mock to return updated data
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async => ApiResponse.success(
            Projects(
              data: [
                testProjectSummary(),
                testProjectSummary(path: "/home/user/another-project"),
              ],
            ),
          ),
        );
        // Emit connected status
        const config = ServerConnectionConfig(
          relayHost: "relay.example.com",
          authToken: "test-token",
          bridgeId: null,
        );
        const health = HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false);
        statusController.add(
          const ConnectionStatus.connected(config: config, health: health),
        );
        await Future<void>.delayed(Duration.zero);
      },
      skip: 1,
      expect: () => [
        isA<ProjectListLoaded>().having((s) => s.projects.length, "projects count after reconnect", 2),
      ],
    );

    blocTest<ProjectListCubit, ProjectListState>(
      "connection reconnect triggers loadProjects when state is ProjectListFailed",
      build: () {
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async => ApiResponse.error(ApiError.generic()),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        // Switch mock to succeed so the reconnect-triggered load works.
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async => ApiResponse.success(Projects(data: [testProjectSummary()])),
        );
        const config = ServerConnectionConfig(
          relayHost: "relay.example.com",
          authToken: "test-token",
          bridgeId: null,
        );
        const health = HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false);
        statusController.add(
          const ConnectionStatus.connected(config: config, health: health),
        );
        await Future<void>.delayed(Duration.zero);
      },
      skip: 1, // Skip the initial ProjectListFailed from constructor.
      expect: () => [
        isA<ProjectListLoading>(),
        isA<ProjectListLoaded>().having(
          (s) => s.projects.length,
          "projects count after reconnect retry",
          1,
        ),
      ],
    );

    blocTest<ProjectListCubit, ProjectListState>(
      "rapid ConnectionConnected events coalesce into single refresh",
      build: () {
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async => ApiResponse.success(Projects(data: [testProjectSummary()])),
        );
        return buildCubit();
      },
      act: (cubit) async {
        // Wait for initial load to complete.
        await Future<void>.delayed(Duration.zero);
        // Reset interaction count after initial load.
        reset(mockProjectRepository);

        // Use a Completer so the first refresh stays in-flight while the
        // second ConnectionConnected arrives — this is what exercises the guard.
        final completer = Completer<ApiResponse<Projects>>();
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) => completer.future);

        const config = ServerConnectionConfig(
          relayHost: "relay.example.com",
          authToken: "test-token",
          bridgeId: null,
        );
        const health = HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false);
        const connected = ConnectionStatus.connected(config: config, health: health);

        // Fire two rapid ConnectionConnected events.
        statusController.add(connected);
        statusController.add(connected);
        await Future<void>.delayed(Duration.zero);

        // Let the in-flight refresh complete.
        completer.complete(ApiResponse.success(Projects(data: [testProjectSummary()])));
        await Future<void>.delayed(Duration.zero);
      },
      skip: 1,
      // State is deduplicated (same data), so no new emissions — verify call count instead.
      expect: () => <ProjectListState>[],
      verify: (_) {
        // Should have been called only once despite two ConnectionConnected events.
        verify(() => mockProjectRepository.listProjects()).called(1);
      },
    );

    blocTest<ProjectListCubit, ProjectListState>(
      "ConnectionConnected while state is loading does not trigger refresh",
      build: () {
        when(() => mockProjectRepository.listProjects()).thenAnswer(
          (_) async => ApiResponse.success(Projects(data: [testProjectSummary()])),
        );

        // Seed the status controller as Connected BEFORE building the cubit,
        // so the cubit receives ConnectionConnected immediately on subscribe.
        const config = ServerConnectionConfig(
          relayHost: "relay.example.com",
          authToken: "test-token",
          bridgeId: null,
        );
        const health = HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false);
        statusController.add(
          const ConnectionStatus.connected(config: config, health: health),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
      },
      skip: 1,
      verify: (_) {
        // Only 1 call from the constructor's loadProjects().
        // The ConnectionConnected should NOT trigger a second fetch.
        verify(() => mockProjectRepository.listProjects()).called(1);
      },
    );

    // -------------------------------------------------------------------------
    // Stale reconnect
    // -------------------------------------------------------------------------

    group("stale reconnect", () {
      blocTest<ProjectListCubit, ProjectListState>(
        "stale signal triggers refresh with isRefreshing indicator",
        build: () {
          when(() => mockProjectRepository.listProjects()).thenAnswer(
            (_) async => ApiResponse.success(Projects(data: [testProjectSummary()])),
          );
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero);
          mockConnectionService.emitDataMayBeStale();
          await Future<void>.delayed(Duration.zero);
        },
        skip: 1,
        expect: () => [
          isA<ProjectListLoaded>()
              .having(
                (s) => s.isRefreshing,
                "isRefreshing when stale emitted",
                isTrue,
              )
              .having(
                (s) => s.projects,
                "projects preserved",
                [testProjectSummary()],
              ),
          isA<ProjectListLoaded>()
              .having(
                (s) => s.isRefreshing,
                "isRefreshing after refresh completes",
                isFalse,
              )
              .having(
                (s) => s.projects,
                "projects preserved",
                [testProjectSummary()],
              ),
        ],
        verify: (_) {
          // 1 call from constructor, 1 from stale reconnect
          verify(() => mockProjectRepository.listProjects()).called(2);
        },
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "stale signal is ignored when state is not ProjectListLoaded",
        build: () {
          when(() => mockProjectRepository.listProjects()).thenAnswer(
            (_) async => ApiResponse.error(ApiError.generic()),
          );
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero);
          mockConnectionService.emitDataMayBeStale();
          await Future<void>.delayed(Duration.zero);
        },
        skip: 1,
        expect: () => <ProjectListState>[],
        verify: (_) {
          // Only 1 call from constructor, stale should not trigger refresh
          verify(() => mockProjectRepository.listProjects()).called(1);
        },
      );

      blocTest<ProjectListCubit, ProjectListState>(
        "stale + ConnectionConnected refresh coalesced into single API call",
        build: () {
          when(() => mockProjectRepository.listProjects()).thenAnswer(
            (_) async => ApiResponse.success(Projects(data: [testProjectSummary()])),
          );
          return buildCubit();
        },
        act: (cubit) async {
          await Future<void>.delayed(Duration.zero);
          // Emit both stale and connection connected simultaneously
          mockConnectionService.emitDataMayBeStale();
          const config = ServerConnectionConfig(
            relayHost: "relay.example.com",
            authToken: "test-token",
            bridgeId: null,
          );
          const health = HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false);
          statusController.add(
            const ConnectionStatus.connected(config: config, health: health),
          );
          await Future<void>.delayed(Duration.zero);
        },
        skip: 1,
        expect: () => [
          isA<ProjectListLoaded>().having(
            (s) => s.isRefreshing,
            "isRefreshing when stale emitted",
            isTrue,
          ),
          isA<ProjectListLoaded>().having(
            (s) => s.isRefreshing,
            "isRefreshing after refresh completes",
            isFalse,
          ),
        ],
        verify: (_) {
          // 1 call from constructor, 1 from stale (coalesced with ConnectionConnected)
          verify(() => mockProjectRepository.listProjects()).called(2);
        },
      );
    });

    group("catalog changes", () {
      void stubProjects() {
        when(
          () => mockProjectRepository.listProjects(),
        ).thenAnswer((_) async => ApiResponse.success(const Projects(data: <ProjectSummary>[])));
      }

      Future<ApiResponse<Projects>> successfulResponse({required List<ProjectSummary> projects}) {
        return Future<ApiResponse<Projects>>.value(ApiResponse.success(Projects(data: projects)));
      }

      test("refreshes after a committed catalog change", () async {
        stubProjects();
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await Future<void>.delayed(Duration.zero);
        clearInteractions(mockProjectRepository);
        stubProjects();

        fakeCatalogRescanService.emitCatalogChanged();
        await Future<void>.delayed(Duration.zero);

        verify(() => mockProjectRepository.listProjects()).called(1);
      });

      test("post-commit data wins over overlapping earlier reads", () async {
        final olderRefresh = Completer<ApiResponse<Projects>>();
        final olderFullLoad = Completer<ApiResponse<Projects>>();
        final postCommit = Completer<ApiResponse<Projects>>();
        var requestCount = 0;
        Future<ApiResponse<Projects>> nextResponse() => switch (requestCount++) {
          0 => successfulResponse(projects: const []),
          1 => olderRefresh.future,
          2 => olderFullLoad.future,
          3 => postCommit.future,
          _ => throw StateError("unexpected project list request"),
        };
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) => nextResponse());

        final cubit = buildCubit();
        addTearDown(cubit.close);
        await Future<void>.delayed(Duration.zero);

        unawaited(cubitInventory.refreshProjects());
        await Future<void>.delayed(Duration.zero);
        unawaited(cubitInventory.loadProjects());
        await Future<void>.delayed(Duration.zero);
        fakeCatalogRescanService.emitCatalogChanged();
        await Future<void>.delayed(Duration.zero);
        expect(requestCount, 4, reason: "the catalog refresh must not coalesce onto the older refresh");

        postCommit.complete(ApiResponse.success(Projects(data: [projectC])));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect((cubit.state as ProjectListLoaded).projects, [projectC]);

        olderFullLoad.complete(ApiResponse.success(const Projects(data: <ProjectSummary>[])));
        olderRefresh.complete(ApiResponse.success(const Projects(data: <ProjectSummary>[])));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect((cubit.state as ProjectListLoaded).projects, [projectC]);
      });

      test("a catalog failure that supersedes a full load exits loading", () async {
        final fullLoad = Completer<ApiResponse<Projects>>();
        var requestCount = 0;
        Future<ApiResponse<Projects>> nextResponse() => switch (requestCount++) {
          0 => successfulResponse(projects: const []),
          1 => fullLoad.future,
          2 => Future<ApiResponse<Projects>>.value(ApiResponse.error(ApiError.generic())),
          _ => successfulResponse(projects: const []),
        };
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) => nextResponse());

        final cubit = buildCubit();
        addTearDown(cubit.close);
        await Future<void>.delayed(Duration.zero);

        final load = cubitInventory.loadProjects();
        await Future<void>.delayed(Duration.zero);
        final failure = cubit.stream.firstWhere((state) => state is ProjectListFailed);
        fakeCatalogRescanService.emitCatalogChanged();

        expect(await failure, isA<ProjectListFailed>());
        fullLoad.complete(ApiResponse.success(const Projects(data: <ProjectSummary>[])));
        await load;
      });

      test("a superseded explicit refresh reports the catalog refresh failure", () async {
        final explicitRefresh = Completer<ApiResponse<Projects>>();
        var requestCount = 0;
        Future<ApiResponse<Projects>> nextResponse() => switch (requestCount++) {
          0 => successfulResponse(projects: const []),
          1 => explicitRefresh.future,
          2 => Future<ApiResponse<Projects>>.value(ApiResponse.error(ApiError.generic())),
          _ => successfulResponse(projects: const []),
        };
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) => nextResponse());

        final cubit = buildCubit();
        addTearDown(cubit.close);
        await Future<void>.delayed(Duration.zero);

        final refresh = cubitInventory.refreshProjects();
        await Future<void>.delayed(Duration.zero);
        fakeCatalogRescanService.emitCatalogChanged();
        await Future<void>.delayed(Duration.zero);
        expect(requestCount, 3);

        explicitRefresh.complete(ApiResponse.success(const Projects(data: <ProjectSummary>[])));
        expect(await refresh, isFalse);
        expect(requestCount, 3, reason: "the stale explicit read must not rearm the failed catalog refresh");
      });

      test("runs a trailing catalog refresh after another commit arrives in flight", () async {
        final firstPostCommit = Completer<ApiResponse<Projects>>();
        final secondPostCommit = Completer<ApiResponse<Projects>>();
        var requestCount = 0;
        Future<ApiResponse<Projects>> nextResponse() => switch (requestCount++) {
          0 => successfulResponse(projects: const []),
          1 => firstPostCommit.future,
          2 => secondPostCommit.future,
          _ => throw StateError("unexpected project list request"),
        };
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) => nextResponse());

        final cubit = buildCubit();
        addTearDown(cubit.close);
        await Future<void>.delayed(Duration.zero);

        fakeCatalogRescanService
          ..emitCatalogChanged()
          ..emitCatalogChanged();
        await Future<void>.delayed(Duration.zero);
        expect(requestCount, 2);

        firstPostCommit.complete(ApiResponse.success(Projects(data: [projectA])));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(requestCount, 3, reason: "the second commit needs a later snapshot");

        secondPostCommit.complete(ApiResponse.success(Projects(data: [projectC])));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect((cubit.state as ProjectListLoaded).projects, [projectC]);
      });

      test("preserves a failed catalog refresh for the next ordinary refresh", () async {
        var requestCount = 0;
        Future<ApiResponse<Projects>> nextResponse() => switch (requestCount++) {
          0 => successfulResponse(projects: const []),
          1 => Future<ApiResponse<Projects>>.value(ApiResponse.error(ApiError.generic())),
          2 => successfulResponse(projects: [projectC]),
          _ => throw StateError("unexpected project list request"),
        };
        when(() => mockProjectRepository.listProjects()).thenAnswer((_) => nextResponse());

        final cubit = buildCubit();
        addTearDown(cubit.close);
        await Future<void>.delayed(Duration.zero);

        fakeCatalogRescanService.emitCatalogChanged();
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(requestCount, 2, reason: "a failed catalog refresh must not retry in a loop");

        expect(await cubitInventory.refreshProjects(), isTrue);
        expect(requestCount, 3);
        expect((cubit.state as ProjectListLoaded).projects, [projectC]);
      });
    });
  });
}
