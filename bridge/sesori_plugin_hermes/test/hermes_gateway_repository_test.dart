import "dart:io";

import "package:hermes_plugin/src/api/hermes_acp_api.dart";
import "package:hermes_plugin/src/api/hermes_gateway_api.dart";
import "package:hermes_plugin/src/repositories/hermes_gateway_repository.dart";
import "package:test/test.dart";

import "support/fake_hermes_gateway.dart";

void main() {
  const pingInterval = Duration(milliseconds: 200);
  late FakeHermesGateway gateway;
  late HermesGatewayRepository repository;

  setUp(() async {
    gateway = await FakeHermesGateway.start();
    gateway.sessions["user"] = FakeGatewaySession(generation: 3, state: "running");
    repository = HermesGatewayRepository(
      acpApi: HermesAcpApi(
        binaryPath: "/fixture/hermes",
        processFactory: (_) async => throw StateError("no agent process expected"),
        commandExecutor: gateway,
        environment: const {},
      ),
      gatewayApi: HermesGatewayApi(pingInterval: pingInterval),
      pluginId: "hermes",
    );
  });

  tearDown(() => gateway.close());

  FakeGatewaySession addMine({String state = "running"}) =>
      gateway.sessions["mine"] = FakeGatewaySession(generation: 7, state: state);

  Future<HermesTurnStop> stop() => repository.stopTurn(sessionId: "mine");

  /// The error of a failed stop, checked to carry no address, ticket or reply.
  Future<String> failure() async {
    try {
      await stop();
    } on HermesGatewayException catch (error, stackTrace) {
      for (final secret in gateway.secrets) {
        expect("$error\n$stackTrace", isNot(contains(secret)));
      }
      return error.message;
    }
    fail("the stop succeeded");
  }

  Future<void> resumed(int times) async {
    for (var i = 0; i < 1000 && gateway.sent("session.resume").length < times; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(gateway.sent("session.resume"), hasLength(times));
  }

  test("a turn is followed on after its open connection goes silent or gets no more events", () async {
    addMine();
    gateway.silentResumes = 1;
    var ended = false;
    final following = repository.turnEnded(sessionId: "mine").whenComplete(() => ended = true);
    await resumed(2);
    gateway.endEvents();
    await resumed(3);
    expect(ended, isFalse);

    gateway.endTurn("mine");
    await following.timeout(const Duration(seconds: 5));
  });

  test("a long turn on a gateway that answers pings stays on one connection", () async {
    addMine();
    var ended = false;
    final following = repository.turnEnded(sessionId: "mine").whenComplete(() => ended = true);
    await Future<void>.delayed(pingInterval * 8);
    expect(ended, isFalse);
    expect(gateway.sent("session.resume"), hasLength(1));

    gateway.endTurn("mine");
    await following.timeout(const Duration(seconds: 5));
    expect(gateway.attaches, 1);
  });

  test("stops the named turn, waits until it ended and touches no other session", () async {
    addMine().stopsUntilIdle = 2;

    expect(await stop(), HermesTurnStop.notRunning);

    expect(gateway.sessions["mine"]?.state, "idle");
    expect(gateway.sessions["user"]?.state, "running");
    expect({for (final request in gateway.requests) (request["params"] as Map)["session_id"]}, {"mine"});
    expect(
      gateway.sent("session.interrupt").first["params"],
      {"session_id": "mine", "execution_generation": 7, "hold_queue": true},
    );
    expect(gateway.sent("session.detach").single["params"], {"session_id": "mine", "subscription_id": "sub-1"});
    await gateway.closedConnections.single;
  });

  test("a gateway without hold_queue is not sent it", () async {
    addMine();
    gateway.queueHeld = null;

    expect(await stop(), HermesTurnStop.notRunning);
    expect(gateway.sent("session.interrupt").first["params"], {"session_id": "mine", "execution_generation": 7});
  });

  test("a turn that took the place of the one it saw is stopped as well", () async {
    final mine = addMine()..nextTurnStarts = true;

    expect(await stop(), HermesTurnStop.notRunning);
    expect(mine.state, "idle");
    expect(
      [for (final request in gateway.sent("session.interrupt")) (request["params"] as Map)["execution_generation"]],
      [7, 8, 8],
    );
  });

  test("an idle session is harmless", () async {
    addMine(state: "idle");
    expect(await stop(), HermesTurnStop.notRunning);
  });

  test("a session the gateway answers not_found for runs nothing", () async {
    expect(await stop(), HermesTurnStop.unknownSession);
    expect(gateway.sent("session.interrupt"), isEmpty);
  });

  test("without a gateway nothing runs and nothing is dialled", () async {
    gateway.state = "absent";
    expect(await stop(), HermesTurnStop.noGateway);
    expect(gateway.requests, isEmpty);
  });

  test("an answer for another session id sends no stop", () async {
    addMine();
    gateway.resumedSessionId = "someone-else";
    expect(await failure(), contains("another session"));
    expect(gateway.sent("session.interrupt"), isEmpty);
  });

  group("fails without exposing the gateway on", () {
    for (final state in ["incompatible", "draining", "inaccessible", "conflict", "starting"]) {
      test("the gateway state $state", () async {
        gateway.state = state;
        expect(await failure(), contains(state));
      });
    }

    test("an unknown gateway state", () async {
      gateway.state = "brand-new";
      expect(await failure(), contains("unrecognized"));
    });

    for (final (state, reported) in [
      ("waiting", "waiting"),
      ("unknown", "unknown"),
      ("brand-new", "unrecognized"),
    ]) {
      test("the execution state $state", () async {
        addMine(state: state);
        expect(await failure(), contains(reported));
      });
    }

    test("an unknown refusal", () async {
      gateway.refusal = "brand_new_reason";
      expect(await failure(), "session.resume refused: brand_new_reason");
    });

    test("an unreadable attach reply", () async {
      gateway.attachOutput = '{"state":"ready","url":"ws://127.0.0.1:1/api/ws","ticket":"${FakeHermesGateway.ticket}"';
      expect(await failure(), contains("unreadable attach reply"));
    });

    test("an unreadable frame", () async {
      gateway.resumeFrame = '{"id":"sesori-1","result":{"text":"PRIVATE"';
      expect(await failure(), contains("unreadable answer"));
    });

    test("another protocol", () async {
      gateway.protocol = "hermes-gateway-ticket.${FakeHermesGateway.ticket}";
      expect(await failure(), contains("did not select protocol"));
    });

    test("a gateway that takes the connection but never answers", () async {
      final frozen = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(frozen.close);
      gateway.attachOutput =
          '{"state":"ready","url":"ws://127.0.0.1:${frozen.port}/api/ws","protocols":["hermes-gateway-v1","${FakeHermesGateway.ticket}"]}';
      expect(await failure(), contains("could not connect (TimeoutException)"));
    });

    test("a gateway that is gone when it is dialled", () async {
      final free = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = free.port;
      await free.close();
      gateway.attachOutput =
          '{"state":"ready","url":"ws://127.0.0.1:$port/api/ws","protocols":["hermes-gateway-v1","${FakeHermesGateway.ticket}"]}';
      final message = await failure();
      expect(message, contains("could not connect"));
      expect(message, isNot(contains("$port")));
    });
  });
}
