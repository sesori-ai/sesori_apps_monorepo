import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/cubits/connection_overlay/connection_overlay_cubit.dart";
import "package:sesori_dart_core/src/cubits/connection_overlay/connection_overlay_state.dart";
import "package:sesori_dart_core/src/repositories/models/bridge_restart.dart";
import "package:sesori_dart_core/src/services/bridge_restart_tracker.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

void main() {
  group("ConnectionOverlayCubit", () {
    late MockConnectionService mockConnectionService;
    late MockRegisteredBridgesService mockRegisteredBridgesService;
    late BehaviorSubject<ConnectionStatus> statusStream;
    late BehaviorSubject<bool> registeredStream;
    late TestClock clock;
    late BridgeRestartTracker restartService;

    const config = ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "test-token", bridgeId: null);
    const health = HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false);
    const connected = ConnectionStatus.connected(config: config, health: health);
    const reconnecting = ConnectionStatus.reconnecting(config: config);
    const connectionLost = ConnectionStatus.connectionLost(config: config);
    const bridgeOffline = ConnectionStatus.bridgeOffline(config: config);

    setUp(() {
      mockConnectionService = MockConnectionService();
      mockRegisteredBridgesService = MockRegisteredBridgesService();
      statusStream = BehaviorSubject<ConnectionStatus>.seeded(const ConnectionStatus.disconnected());
      registeredStream = BehaviorSubject<bool>.seeded(false);

      when(() => mockConnectionService.status).thenAnswer((_) => statusStream.stream);
      when(() => mockConnectionService.currentStatus).thenReturn(const ConnectionStatus.disconnected());
      when(() => mockRegisteredBridgesService.isRegistered).thenAnswer((_) => registeredStream.stream);
      clock = TestClock();
      restartService = testBridgeRestartTracker(connection: mockConnectionService, clock: clock);
    });

    tearDown(() async {
      await statusStream.close();
      await registeredStream.close();
      await restartService.dispose();
    });

    ConnectionOverlayCubit buildCubit({
      Duration reconnectingGrace = ConnectionOverlayCubit.defaultReconnectingGrace,
    }) => ConnectionOverlayCubit(
      mockConnectionService,
      mockRegisteredBridgesService,
      bridgeRestartTracker: restartService,
      reconnectingGrace: reconnectingGrace,
    );

    blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
      "starts hidden and not connected when disconnected and not registered",
      build: buildCubit,
      verify: (cubit) {
        expect(cubit.state, const ConnectionOverlayState.hidden(connected: false));
      },
    );

    blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
      "carries the connection-lost reason through",
      build: buildCubit,
      act: (_) async {
        statusStream.add(
          const ConnectionStatus.connectionLost(config: config, reason: ConnectionLostReason.computerNeedsUpdate),
        );
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => const [ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.computerNeedsUpdate)],
    );

    blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
      "maps connection statuses to overlay states, surfacing reconnecting after the grace window",
      build: () => buildCubit(reconnectingGrace: const Duration(milliseconds: 100)),
      act: (_) async {
        statusStream.add(connectionLost);
        await Future<void>.delayed(Duration.zero);
        statusStream.add(reconnecting);
        await Future<void>.delayed(const Duration(milliseconds: 300));
        statusStream.add(connected);
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => const [
        ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped),
        // A running reconnect clears the stale connection-lost banner at once.
        ConnectionOverlayState.hidden(connected: false),
        ConnectionOverlayState.reconnecting(),
        ConnectionOverlayState.hidden(connected: true),
      ],
    );

    group("resume after a relay drop observed in the background", () {
      // While backgrounded, a relay drop parks the service in connection lost;
      // on resume the service starts a reconnect. These drive that sequence.
      List<ConnectionOverlayState> resume({required List<(Duration, ConnectionStatus)> afterResume}) {
        final emitted = <ConnectionOverlayState>[];
        fakeAsync((async) {
          final cubit = buildCubit();
          final subscription = cubit.stream.listen(emitted.add);
          statusStream.add(connected);
          async.flushMicrotasks();
          statusStream.add(connectionLost);
          async.elapse(const Duration(minutes: 5));
          emitted.clear();

          statusStream.add(reconnecting);
          async.flushMicrotasks();
          for (final (delay, status) in afterResume) {
            async.elapse(delay);
            statusStream.add(status);
            async.flushMicrotasks();
          }
          async.elapse(const Duration(minutes: 1));
          unawaited(subscription.cancel());
          unawaited(cubit.close());
          async.flushMicrotasks();
        });
        return emitted;
      }

      test("a quick reconnect never shows a banner", () {
        final emitted = resume(afterResume: [(const Duration(seconds: 2), connected)]);

        expect(emitted, const [
          ConnectionOverlayState.hidden(connected: false),
          ConnectionOverlayState.hidden(connected: true),
        ]);
      });

      test("a reconnect that persists shows the reconnecting banner only after the grace window", () {
        final emitted = <ConnectionOverlayState>[];
        fakeAsync((async) {
          final cubit = buildCubit();
          cubit.stream.listen(emitted.add);
          statusStream.add(connectionLost);
          async.flushMicrotasks();
          emitted.clear();

          statusStream.add(reconnecting);
          async.flushMicrotasks();
          expect(cubit.state, const ConnectionOverlayState.hidden(connected: false));

          async.elapse(ConnectionOverlayCubit.defaultReconnectingGrace - const Duration(milliseconds: 1));
          expect(cubit.state, const ConnectionOverlayState.hidden(connected: false));

          async.elapse(const Duration(milliseconds: 1));
          expect(cubit.state, const ConnectionOverlayState.reconnecting());

          // Recovery hides the banner immediately.
          statusStream.add(connected);
          async.flushMicrotasks();
          expect(cubit.state, const ConnectionOverlayState.hidden(connected: true));
          unawaited(cubit.close());
          async.flushMicrotasks();
        });
        expect(emitted, const [
          ConnectionOverlayState.hidden(connected: false),
          ConnectionOverlayState.reconnecting(),
          ConnectionOverlayState.hidden(connected: true),
        ]);
      });

      test("a reconnect that stops again shows connection lost immediately", () {
        final emitted = resume(afterResume: [(const Duration(seconds: 1), connectionLost)]);

        expect(emitted, const [
          ConnectionOverlayState.hidden(connected: false),
          ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped),
        ]);
      });

      test("a still-offline bridge keeps its banner through the resume reconnect", () {
        final emitted = <ConnectionOverlayState>[];
        fakeAsync((async) {
          registeredStream.add(true);
          final cubit = buildCubit();
          cubit.stream.listen(emitted.add);
          statusStream.add(bridgeOffline);
          async.flushMicrotasks();
          statusStream.add(reconnecting);
          async.elapse(const Duration(seconds: 1));
          statusStream.add(bridgeOffline);
          async.elapse(const Duration(minutes: 1));
          unawaited(cubit.close());
          async.flushMicrotasks();
        });
        expect(emitted, const [ConnectionOverlayState.bridgeOffline()]);
      });
    });

    blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
      "a reconnect that resolves within the grace window never surfaces the banner",
      build: () => buildCubit(reconnectingGrace: const Duration(milliseconds: 300)),
      act: (_) async {
        statusStream.add(connected);
        await Future<void>.delayed(Duration.zero);
        statusStream.add(reconnecting);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        statusStream.add(connected);
        // Waits past the grace deadline to prove the pending surface was
        // cancelled, not merely still counting down.
        await Future<void>.delayed(const Duration(milliseconds: 500));
      },
      expect: () => const [ConnectionOverlayState.hidden(connected: true)],
    );

    test("switching computers stops reading connected at once, and the banner still waits for the grace", () {
      const otherConfig = ServerConnectionConfig(
        relayUrl: "relay.example.com",
        authToken: "test-token",
        bridgeId: "br_other",
      );
      const pinnedConfig = ServerConnectionConfig(
        relayUrl: "relay.example.com",
        authToken: "test-token",
        bridgeId: "br_pinned",
      );
      fakeAsync((async) {
        final cubit = buildCubit();
        statusStream.add(const ConnectionStatus.connected(config: pinnedConfig, health: health));
        async.flushMicrotasks();
        expect(cubit.state, const ConnectionOverlayState.hidden(connected: true));

        statusStream.add(const ConnectionStatus.reconnecting(config: otherConfig));
        async.flushMicrotasks();
        expect(cubit.state, const ConnectionOverlayState.hidden(connected: false));

        async.elapse(ConnectionOverlayCubit.defaultReconnectingGrace);
        expect(cubit.state, const ConnectionOverlayState.reconnecting());
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test("switching computers mid-grace gives the new computer a full grace of its own", () {
      const otherConfig = ServerConnectionConfig(
        relayUrl: "relay.example.com",
        authToken: "test-token",
        bridgeId: "br_other",
      );
      const pinnedConfig = ServerConnectionConfig(
        relayUrl: "relay.example.com",
        authToken: "test-token",
        bridgeId: "br_pinned",
      );
      final halfGrace = ConnectionOverlayCubit.defaultReconnectingGrace ~/ 2;
      fakeAsync((async) {
        final cubit = buildCubit();
        statusStream.add(const ConnectionStatus.connected(config: pinnedConfig, health: health));
        statusStream.add(const ConnectionStatus.reconnecting(config: pinnedConfig));
        async.flushMicrotasks();
        async.elapse(halfGrace);

        statusStream.add(const ConnectionStatus.reconnecting(config: otherConfig));
        async.flushMicrotasks();
        // The first computer's grace would have run out here.
        async.elapse(halfGrace);
        expect(cubit.state, const ConnectionOverlayState.hidden(connected: false));

        async.elapse(halfGrace);
        expect(cubit.state, const ConnectionOverlayState.reconnecting());
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
      "a bannerless disconnect still flips hidden to not connected (drives availability dots)",
      build: buildCubit,
      act: (_) async {
        statusStream.add(connected);
        await Future<void>.delayed(Duration.zero);
        statusStream.add(const ConnectionStatus.disconnected());
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => const [
        ConnectionOverlayState.hidden(connected: true),
        ConnectionOverlayState.hidden(connected: false),
      ],
    );

    blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
      "bridge offline with NO registered bridge stays hidden (onboarding must not show the banner)",
      build: buildCubit,
      act: (_) async {
        statusStream.add(bridgeOffline);
        await Future<void>.delayed(Duration.zero);
      },
      // bridgeOffline + unregistered derives hidden(connected: false), which
      // equals the initial hidden state, so bloc dedupes it — the proof is the
      // unchanged state.
      expect: () => const <ConnectionOverlayState>[],
      verify: (cubit) {
        expect(cubit.state, const ConnectionOverlayState.hidden(connected: false));
      },
    );

    blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
      "bridge offline with a registered bridge shows the banner",
      build: () {
        registeredStream.add(true);
        return buildCubit();
      },
      act: (_) async {
        statusStream.add(bridgeOffline);
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => const [ConnectionOverlayState.bridgeOffline()],
    );

    blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
      "banner appears reactively when registration resolves true while parked offline",
      build: buildCubit,
      act: (_) async {
        // Parked offline before the latch is known → still hidden (no emission).
        statusStream.add(bridgeOffline);
        await Future<void>.delayed(Duration.zero);
        // The registered-bridges latch resolves true → the banner appears.
        registeredStream.add(true);
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => const [ConnectionOverlayState.bridgeOffline()],
    );

    blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
      "reconnect() delegates to connectionService.reconnect()",
      build: buildCubit,
      act: (cubit) => cubit.reconnect(),
      verify: (_) {
        verify(() => mockConnectionService.reconnect()).called(1);
      },
    );

    blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
      "closing the cubit cancels its stream subscriptions",
      build: buildCubit,
      act: (cubit) async {
        await cubit.close();
        // The restart tracker follows the status on its own.
        await restartService.dispose();
      },
      verify: (_) {
        expect(statusStream.hasListener, isFalse);
        expect(registeredStream.hasListener, isFalse);
      },
    );

    group("a restart this app asked for", () {
      const studioConfig = ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "t", bridgeId: "studio");
      const studioOffline = ConnectionStatus.bridgeOffline(config: studioConfig);
      const studioConnected = ConnectionStatus.connected(config: studioConfig, health: health);
      const studioReconnecting = ConnectionStatus.reconnecting(config: studioConfig);

      setUp(() {
        registeredStream.add(true);
        mockRegisteredBridgesService.emitBridges(
          bridges: [testBridgeSummary(id: "studio", name: "Studio Mac")],
        );
      });

      test("reads as the computer restarting, then as slow, then as not back, instead of a disconnect", () {
        fakeAsync((async) {
          // In the fake zone, so the clock moves its timers.
          restartService = testBridgeRestartTracker(connection: mockConnectionService, clock: clock);
          addTearDown(restartService.dispose);
          final cubit = buildCubit();
          statusStream.add(studioConnected);
          async.flushMicrotasks();
          restartService.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
          statusStream.add(studioOffline);
          async.flushMicrotasks();

          expect(
            cubit.state,
            const ConnectionOverlayState.bridgeRestarting(
              computerName: "Studio Mac",
              app: RestartingApp.sesoriDesktop,
              step: BridgeRestartStep.restarting,
            ),
          );

          clock.elapse(async: async, duration: BridgeRestartTracker.slowAfter);
          expect(
            cubit.state,
            const ConnectionOverlayState.bridgeRestarting(
              computerName: "Studio Mac",
              app: RestartingApp.sesoriDesktop,
              step: BridgeRestartStep.slow,
            ),
          );

          clock.elapse(async: async, duration: BridgeRestartTracker.notBackAfter - BridgeRestartTracker.slowAfter);
          expect(
            cubit.state,
            const ConnectionOverlayState.bridgeRestarting(
              computerName: "Studio Mac",
              app: RestartingApp.sesoriDesktop,
              step: BridgeRestartStep.notBack,
            ),
          );

          statusStream.add(studioConnected);
          async.flushMicrotasks();
          expect(restartService.restart.value, isNull);
          expect(cubit.state, const ConnectionOverlayState.hidden(connected: true));
          unawaited(cubit.close());
          async.flushMicrotasks();
        });
      });

      test("stays up through the reconnect until the computer is back", () {
        fakeAsync((async) {
          final cubit = buildCubit();
          statusStream.add(studioConnected);
          async.flushMicrotasks();
          restartService.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
          statusStream.add(studioOffline);
          async.flushMicrotasks();

          statusStream.add(studioReconnecting);
          async.elapse(ConnectionOverlayCubit.defaultReconnectingGrace * 2);
          expect(
            cubit.state,
            const ConnectionOverlayState.bridgeRestarting(
              computerName: "Studio Mac",
              app: RestartingApp.sesoriDesktop,
              step: BridgeRestartStep.restarting,
            ),
          );

          statusStream.add(studioConnected);
          async.flushMicrotasks();
          expect(cubit.state, const ConnectionOverlayState.hidden(connected: true));
          unawaited(cubit.close());
          async.flushMicrotasks();
        });
      });

      test("a computer that came back meanwhile and left again is just offline", () {
        fakeAsync((async) {
          final cubit = buildCubit();
          restartService.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
          statusStream.add(studioOffline);
          clock.elapse(async: async, duration: const Duration(minutes: 30));

          // Seen going down for the restart.
          mockRegisteredBridgesService.emitBridges(
            bridges: [
              testBridgeSummary(
                id: "studio",
                name: "Studio Mac",
                lastSeenAt: clock.now.subtract(const Duration(minutes: 29)),
              ),
            ],
          );
          async.flushMicrotasks();
          expect(cubit.state, isA<ConnectionOverlayBridgeRestarting>());

          mockRegisteredBridgesService.emitBridges(
            bridges: [
              testBridgeSummary(
                id: "studio",
                name: "Studio Mac",
                lastSeenAt: clock.now.subtract(const Duration(minutes: 10)),
              ),
            ],
          );
          async.flushMicrotasks();
          expect(cubit.state, const ConnectionOverlayState.bridgeOffline());
          unawaited(cubit.close());
          async.flushMicrotasks();
        });
      });

      blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
        "a restart of another computer leaves the disconnect as it is",
        build: buildCubit,
        act: (_) async {
          restartService.markStarted(bridgeId: "laptop", app: RestartingApp.sesoriDesktop);
          statusStream.add(studioOffline);
          await Future<void>.delayed(Duration.zero);
        },
        expect: () => const [ConnectionOverlayState.bridgeOffline()],
      );

      blocTest<ConnectionOverlayCubit, ConnectionOverlayState>(
        "a disconnect with no restart under way still says so",
        build: buildCubit,
        act: (_) async {
          statusStream.add(studioOffline);
          await Future<void>.delayed(Duration.zero);
        },
        expect: () => const [ConnectionOverlayState.bridgeOffline()],
      );
    });
  });
}
