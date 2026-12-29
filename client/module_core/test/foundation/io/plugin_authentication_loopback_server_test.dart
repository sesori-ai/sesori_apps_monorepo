import "dart:async";
import "dart:io";

import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/src/foundation/io/plugin_authentication_loopback_server.dart";
import "package:sesori_dart_core/src/logging/logging.dart";
import "package:test/test.dart";

Future<int> _unusedLoopbackPort() async {
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = server.port;
  await server.close();
  return port;
}

Future<HttpClientResponse> _get({required Uri uri}) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(uri)
      ..followRedirects = false;
    return await request.close();
  } finally {
    client.close();
  }
}

/// A real listener on which a test can report a system error.
class _FailingServerSocket({required final ServerSocket socket, required Stream<Socket> failures})
    extends StreamView<Socket>
    implements ServerSocket {
  this : super(Rx.merge([socket, failures]));

  @override
  InternetAddress get address => socket.address;

  @override
  int get port => socket.port;

  @override
  Future<ServerSocket> close() => socket.close();
}

class _RecordingLogSink() implements LogSink {
  final List<LogRecord> records = [];

  @override
  void write({required LogRecord record}) => records.add(record);

  @override
  Future<void> flush() async {}
}

void main() {
  test("captures only exact GET path and returns nonce-only bounce", () async {
    final port = await _unusedLoopbackPort();
    final expected = Uri.parse("http://127.0.0.1:$port/callback");
    final bounce = Uri.parse("com.sesori.auth://complete/nonce-only");
    final session = await PluginAuthenticationLoopbackServer().bind(
      expectedCallbackUri: expected,
      expectedState: null,
      bounceUri: bounce,
    );
    addTearDown(session.close);

    expect((await _get(uri: expected.replace(path: "/wrong"))).statusCode, HttpStatus.notFound);
    final response = await _get(uri: expected.replace(queryParameters: const {"state": "state", "code": "code"}));

    expect(response.statusCode, HttpStatus.found);
    expect(response.headers.value(HttpHeaders.locationHeader), bounce.toString());
    expect(await session.callback, expected.replace(queryParameters: const {"state": "state", "code": "code"}));
    expect(bounce.query, isEmpty);
  });

  test("close settles a pending callback without an unobserved error", () async {
    final port = await _unusedLoopbackPort();
    final session = await PluginAuthenticationLoopbackServer().bind(
      expectedCallbackUri: Uri.parse("http://127.0.0.1:$port/callback"),
      expectedState: null,
      bounceUri: null,
    );
    final callback = session.callback;

    await session.close();

    expect(await callback, isNull);
    final rebound = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
    await rebound.close();
  });

  group("localhost", () {
    const addresses = ["127.0.0.1", "[::1]"];

    test("answers on both loopback addresses, and only once", () async {
      for (final (index, address) in addresses.indexed) {
        final port = await _unusedLoopbackPort();
        final session = await PluginAuthenticationLoopbackServer().bind(
          expectedCallbackUri: Uri.parse("http://localhost:$port/callback"),
          expectedState: null,
          bounceUri: null,
        );
        addTearDown(session.close);
        Uri at(String host) => Uri.parse("http://$host:$port/callback?code=code");

        expect((await _get(uri: at(address).replace(path: "/wrong"))).statusCode, HttpStatus.notFound);
        expect((await _get(uri: at(address))).statusCode, HttpStatus.ok);
        expect((await _get(uri: at(addresses[1 - index]))).statusCode, HttpStatus.notFound);
        expect(await session.callback, Uri.parse("http://localhost:$port/callback?code=code"));
      }
    });

    for (final taken in [InternetAddress.loopbackIPv4, InternetAddress.loopbackIPv6]) {
      test("a port in use on ${taken.address} ends the start and frees the other address", () async {
        final port = await _unusedLoopbackPort();
        final other = await ServerSocket.bind(taken, port);
        addTearDown(other.close);

        await expectLater(
          PluginAuthenticationLoopbackServer().bind(
            expectedCallbackUri: Uri.parse("http://localhost:$port/callback"),
            expectedState: null,
            bounceUri: null,
          ),
          throwsA(isA<SocketException>()),
        );

        final free = taken == InternetAddress.loopbackIPv4
            ? InternetAddress.loopbackIPv6
            : InternetAddress.loopbackIPv4;
        await (await ServerSocket.bind(free, port)).close();
      });
    }
  });

  test("listens again on the same address and still captures the return", () async {
    final port = await _unusedLoopbackPort();
    final expected = Uri.parse("http://127.0.0.1:$port/callback");
    final session = await PluginAuthenticationLoopbackServer().bind(
      expectedCallbackUri: expected,
      expectedState: null,
      bounceUri: null,
    );
    addTearDown(session.close);

    await Future.wait([session.listenAgain(), session.listenAgain()]);

    final returned = expected.replace(queryParameters: const {"code": "code"});
    expect((await _get(uri: returned)).statusCode, HttpStatus.ok);
    expect(await session.callback, returned);
  });

  test("a listener error is logged before the listener starts again", () async {
    final sink = _RecordingLogSink();
    setLogSink(sink: sink);
    addTearDown(() => setLogSink(sink: const StdoutLogSink()));
    final failures = StreamController<Socket>.broadcast();
    addTearDown(failures.close);
    final port = await _unusedLoopbackPort();
    final expected = Uri.parse("http://127.0.0.1:$port/callback");
    final session = await IOOverrides.runZoned(
      () => PluginAuthenticationLoopbackServer().bind(
        expectedCallbackUri: expected,
        expectedState: null,
        bounceUri: null,
      ),
      serverSocketBind: (address, port, {backlog = 0, v6Only = false, shared = false}) async => _FailingServerSocket(
        socket: await Zone.root.run(() => ServerSocket.bind(address, port, v6Only: v6Only, shared: shared)),
        failures: failures.stream,
      ),
    );
    addTearDown(session.close);

    final stackTrace = StackTrace.current;
    failures.addError(const SocketException("listener failed"), stackTrace);
    await pumpEventQueue();
    await session.listenAgain();

    final record = sink.records.single;
    expect(record.level, LogLevel.warning);
    expect(record.diagnosticError, contains("listener failed"));
    expect(record.stackTrace, stackTrace);

    final returned = expected.replace(queryParameters: const {"code": "code", "state": "state"});
    expect((await _get(uri: returned)).statusCode, HttpStatus.ok);
    expect(await session.callback, returned);
    expect(sink.records, hasLength(1));
  });

  group("with the sign-in's state", () {
    late Uri expected;
    late PluginAuthenticationLoopbackSession session;
    final bounce = Uri.parse("com.sesori.auth://complete/nonce");

    setUp(() async {
      expected = Uri.parse("http://127.0.0.1:${await _unusedLoopbackPort()}/callback");
      session = await PluginAuthenticationLoopbackServer().bind(
        expectedCallbackUri: expected,
        expectedState: "this-state",
        bounceUri: bounce,
      );
      addTearDown(session.close);
    });

    Future<void> refusesOthers() async {
      for (final query in ["code=old&state=old-state", "code=old", "code=old&state=%FF"]) {
        final response = await _get(uri: expected.replace(query: query));
        expect(response.statusCode, HttpStatus.notFound);
        expect(response.headers.value(HttpHeaders.locationHeader), isNull);
      }
    }

    test("another sign-in's return gets no answer and doesn't use this one up", () async {
      await refusesOthers();
      final returned = expected.replace(query: "code=new&state=this-state");
      expect((await _get(uri: returned)).statusCode, HttpStatus.found);
      expect(await session.callback, returned);
    });

    test("a discarded return leads back to the app once and leaves no trace of its address", () async {
      final sink = _RecordingLogSink();
      setLogSink(sink: sink);
      addTearDown(() => setLogSink(sink: const StdoutLogSink()));
      session.discardReturn();
      await refusesOthers();
      final returned = expected.replace(query: "code=late&state=this-state");
      final response = await _get(uri: returned);
      expect(response.statusCode, HttpStatus.found);
      expect(response.headers.value(HttpHeaders.locationHeader), bounce.toString());
      expect(await session.callback, isNull);
      expect((await _get(uri: returned)).statusCode, HttpStatus.notFound);
      expect(sink.records, isEmpty);
    });
  });
}
