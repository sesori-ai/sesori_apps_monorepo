import "dart:async";
import "dart:convert";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/relay/bridge_key_lookup.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_client.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_device_signer.dart";
import "package:sesori_dart_core/src/capabilities/relay/room_key_record_storage.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/connection_service.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/platform/lifecycle_source.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockCrypto() extends Mock implements RelayCryptoService;

class _MockAuthTokenProvider() extends Mock implements AuthTokenProvider;

class _MockLifecycleSource() extends Mock implements LifecycleSource;

class _MockRelayClient() extends Mock implements RelayClient;

/// The service waits for its subscriptions to end. Without an `onCancel` that
/// wait ends outside the fake clock, which never gets there.
StreamController<T> _controller<T>() => StreamController(onCancel: () async {});

/// What the relay does with one connection of the app.
enum _Answer() {
  bridgeOffline,
  connected,
  fails,
}

class _Relay() extends RelayClientFactory {
  /// How the next connections end.
  _Answer answer = _Answer.bridgeOffline;
  int connections = 0;

  /// The bridge notices of the newest connection.
  StreamController<BridgeStatus> notices = _controller();

  @override
  RelayClient call({
    required String relayUrl,
    required RelayCryptoService cryptoService,
    required RoomKeyRecordStorage roomKeyStorage,
    required RelayDeviceSigner deviceSigner,
    required BridgeKeyLookup bridgeKeyLookup,
    required String? authToken,
    required String? bridgeId,
  }) {
    connections++;
    final answer = this.answer;
    final client = _MockRelayClient();
    final connectionNotices = notices = _controller<BridgeStatus>();
    when(client.connect).thenAnswer((_) async {
      if (answer == _Answer.fails) throw StateError("no route to the relay");
    });
    when(client.disconnect).thenAnswer((_) async {});
    when(() => client.isConnected).thenReturn(answer == _Answer.connected);
    when(() => client.connectionState).thenReturn(RelayClientConnectionState.connected);
    when(() => client.didResume).thenReturn(false);
    when(() => client.bridgeStatus).thenAnswer((_) => connectionNotices.stream);
    when(() => client.bridgePresence).thenAnswer((_) => _controller<BridgePresenceMessage>().stream);
    when(() => client.onSocketClosed).thenAnswer((_) => _controller<void>().stream);
    when(() => client.subscribeSse(any())).thenAnswer((_) => _controller<RelaySseEvent>().stream);
    when(
      () => client.sendRequest(
        request: any(named: "request"),
        timeout: any(named: "timeout"),
      ),
    ).thenAnswer(
      (_) async => RelayResponse(
        id: "health",
        status: 200,
        headers: const {},
        body: jsonEncode(
          const HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false).toJson(),
        ),
      ),
    );
    return client;
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(Duration.zero);
    registerFallbackValue(const RelayRequest(id: "", method: "GET", path: "", headers: {}, body: null));
  });

  /// Runs [body] on a fake clock with a service connected through [_Relay],
  /// which starts by saying that the bridge is offline. [statuses] are those
  /// after that.
  void run({
    required String? target,
    required void Function(
      FakeAsync async,
      ConnectionService service,
      _Relay relay,
      BehaviorSubject<LifecycleState> lifecycle,
      List<ConnectionStatus> statuses,
    )
    body,
  }) => fakeAsync((async) {
    final lifecycle = BehaviorSubject<LifecycleState>.seeded(LifecycleState.resumed);
    final lifecycleSource = _MockLifecycleSource();
    when(() => lifecycleSource.lifecycleStateStream).thenAnswer((_) => lifecycle.stream);
    final authSession = MockAuthSession();
    when(() => authSession.authStateStream).thenAnswer((_) => BehaviorSubject.seeded(const AuthState.initial()));
    when(() => authSession.currentState).thenReturn(const AuthState.initial());
    final tokens = _MockAuthTokenProvider();
    when(() => tokens.getFreshAccessToken(minTtl: any(named: "minTtl"))).thenAnswer((_) async => "token");
    final storage = FakeTargetBridgeStorage();
    if (target != null) unawaited(storage.write(bridgeId: target));
    final relay = _Relay();
    final start = DateTime.utc(2026, 12, 31);
    final service = ConnectionService(
      _MockCrypto(),
      MockRoomKeyRecordStorage(),
      MockRelayDeviceSigner(),
      MockBridgeKeyLookup(),
      storage,
      tokens,
      authSession,
      lifecycleSource,
      MockFailureReporter(),
      relayClientFactory: relay,
      clock: _Clock(() => start.add(async.elapsed)),
    );
    unawaited(service.connectWithFreshAuthToken());
    async.flushMicrotasks();
    expect(service.currentStatus, isA<ConnectionBridgeOffline>());
    expect(relay.connections, 1);
    final statuses = <ConnectionStatus>[];
    service.status.skip(1).listen(statuses.add);

    body(async, service, relay, lifecycle, statuses);

    service.dispose();
    async.flushMicrotasks();
  });

  group("while the bridge shows as offline", () {
    test("the app connects anew about once a minute, without a status change, until it is connected", () {
      run(
        target: "br_1",
        body: (async, service, relay, _, statuses) {
          async.elapse(const Duration(seconds: 59));
          expect(relay.connections, 1);
          async.elapse(const Duration(minutes: 3));
          expect(relay.connections, 4);
          expect(statuses, isEmpty, reason: "nothing flickers and nothing loads again");

          // The bridge is back, but its notice never came.
          relay.answer = _Answer.connected;
          async.elapse(const Duration(minutes: 1));
          expect(relay.connections, 5);
          expect(statuses.single, isA<ConnectionConnected>());

          async.elapse(const Duration(minutes: 10));
          expect(relay.connections, 5, reason: "a connected app has nothing to retry");
        },
      );
    });

    test("a bridge that goes offline on a live connection is retried too", () {
      run(
        target: "br_1",
        body: (async, service, relay, _, statuses) {
          relay.answer = _Answer.connected;
          async.elapse(const Duration(minutes: 1));
          relay.notices.add(BridgeStatus.offline);
          async.flushMicrotasks();
          expect(service.currentStatus, isA<ConnectionBridgeOffline>());
          async.elapse(const Duration(minutes: 1));
          expect(relay.connections, 3);
          expect(service.currentStatus, isA<ConnectionConnected>());
        },
      );
    });

    test("an attempt that fails goes on with the usual delays and never shows another status", () {
      run(
        target: "br_1",
        body: (async, service, relay, _, statuses) {
          relay.answer = _Answer.fails;
          async.elapse(const Duration(seconds: 90));
          expect(relay.connections, inInclusiveRange(4, 7));
          expect(statuses, isEmpty);
          relay.answer = _Answer.connected;
          async.elapse(const Duration(seconds: 40));
          expect(statuses.single, isA<ConnectionConnected>());
        },
      );
    });

    test("nothing is tried in the background, and a short trip there doesn't end the retries", () {
      run(
        target: "br_1",
        body: (async, service, relay, lifecycle, _) {
          lifecycle.add(LifecycleState.paused);
          async.elapse(const Duration(minutes: 10));
          expect(relay.connections, 1);
          lifecycle.add(LifecycleState.resumed);
          async.flushMicrotasks();
          expect(relay.connections, 2, reason: "coming back connects anew, as before");

          lifecycle.add(LifecycleState.paused);
          async.elapse(const Duration(seconds: 5));
          lifecycle.add(LifecycleState.resumed);
          async.elapse(const Duration(seconds: 59));
          expect(relay.connections, 2);
          async.elapse(const Duration(seconds: 1));
          expect(relay.connections, 3);
        },
      );
    });

    test("nothing is tried when the bridge goes offline while the app is in the background", () {
      run(
        target: "br_1",
        body: (async, service, relay, lifecycle, _) {
          relay.answer = _Answer.connected;
          async.elapse(const Duration(minutes: 1));
          lifecycle.add(LifecycleState.paused);
          relay.notices.add(BridgeStatus.offline);
          async.elapse(const Duration(minutes: 10));
          expect(service.currentStatus, isA<ConnectionBridgeOffline>());
          expect(relay.connections, 2);
        },
      );
    });

    test("an account that never had a computer is not retried", () {
      run(
        target: null,
        body: (async, service, relay, _, _) {
          async.elapse(const Duration(minutes: 10));
          expect(relay.connections, 1);
        },
      );
    });

    test("signing out ends the retries", () {
      run(
        target: "br_1",
        body: (async, service, relay, _, _) {
          service.disconnect();
          async.elapse(const Duration(minutes: 10));
          expect(relay.connections, 1);
        },
      );
    });
  });

  group("a bridge that comes online", () {
    for (final answer in [_Answer.bridgeOffline, _Answer.connected]) {
      test("reconnects only a handful of times in 10 seconds of offline, online: ${answer.name}", () {
        run(
          target: "br_1",
          body: (async, service, relay, _, _) {
            relay.answer = answer;
            // Every connection hears offline, online right away.
            for (var step = 0; step < 100; step++) {
              relay.notices
                ..add(BridgeStatus.offline)
                ..add(BridgeStatus.online);
              async.elapse(const Duration(milliseconds: 100));
            }
            expect(relay.connections, inInclusiveRange(4, 6));

            // Once it settles, the app is connected within the longest delay.
            relay.answer = _Answer.connected;
            async.elapse(const Duration(seconds: 40));
            expect(service.currentStatus, isA<ConnectionConnected>());
          },
        );
      });
    }

    test("reconnects at once again when the last time was a while ago", () {
      run(
        target: "br_1",
        body: (async, service, relay, _, _) {
          for (var round = 1; round <= 3; round++) {
            final before = relay.connections;
            relay.notices.add(BridgeStatus.online);
            async.flushMicrotasks();
            expect(relay.connections, before + 1, reason: "round $round");
            async.elapse(const Duration(seconds: 61));
          }
        },
      );
    });
  });
}

class _Clock(final DateTime Function() _now) extends ClockProvider {
  @override
  DateTime call() => _now();
}
