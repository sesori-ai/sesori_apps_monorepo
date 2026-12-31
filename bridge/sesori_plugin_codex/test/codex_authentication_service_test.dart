import "dart:async";

import "package:codex_plugin/src/codex_app_server_client.dart";
import "package:codex_plugin/src/codex_stdio_app_server_client.dart";
import "package:codex_plugin/src/repositories/codex_authentication_repository.dart";
import "package:codex_plugin/src/repositories/models/codex_oauth_challenge.dart";
import "package:codex_plugin/src/services/codex_authentication_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  group("CodexAuthenticationService", () {
    test("emits a challenge then completion and cleans up", () async {
      final client = _FakeStdioClient();
      final repository = _FakeAuthenticationRepository();
      final service = CodexAuthenticationService(
        client: client,
        repository: repository,
        aborted: StartAbortSignal.never,
        requestTimeout: const Duration(seconds: 2),
        inBrowser: false,
        suggestLabel: false,
      );

      final events = service.authenticate().toList();
      await repository.started;
      repository.complete();

      expect(
        await events,
        [
          isA<PluginAuthenticationDeviceCodeChallenge>()
              .having(
                (event) => event.verificationUri,
                "verificationUri",
                Uri.https("auth.example", "/device"),
              )
              .having((event) => event.userCode, "userCode", "PRIVATE-CODE"),
          isA<PluginAuthenticationCompleted>(),
        ],
      );
      expect(repository.disposed, isTrue);
      expect(client.disposed, isTrue);
    });

    test("aborts, cancels upstream, and cleans up", () async {
      final client = _FakeStdioClient();
      final repository = _FakeAuthenticationRepository();
      final abort = StartAbortController();
      final service = CodexAuthenticationService(
        client: client,
        repository: repository,
        aborted: abort.signal,
        requestTimeout: const Duration(seconds: 2),
        inBrowser: false,
        suggestLabel: false,
      );
      final events = service.authenticate().toList();
      await repository.started;

      abort.abort();

      await expectLater(
        events,
        throwsA(isA<PluginStartAbortedException>()),
      );
      expect(repository.cancelled, isTrue);
      expect(repository.disposed, isTrue);
      expect(client.disposed, isTrue);
    });

    test("preserves abort while child exits during cancellation", () async {
      final client = _FakeStdioClient();
      final cancelGate = Completer<void>();
      final repository = _FakeAuthenticationRepository(
        cancelGate: cancelGate.future,
      );
      final abort = StartAbortController();
      final service = CodexAuthenticationService(
        client: client,
        repository: repository,
        aborted: abort.signal,
        requestTimeout: const Duration(seconds: 2),
        inBrowser: false,
        suggestLabel: false,
      );
      final events = service.authenticate().toList();
      await repository.started;
      await Future<void>.delayed(Duration.zero);

      abort.abort();
      await Future<void>.delayed(Duration.zero);
      client.exit(7);

      await expectLater(
        events,
        throwsA(isA<PluginStartAbortedException>()),
      );
      cancelGate.complete();
      expect(repository.cancelled, isTrue);
      expect(repository.disposed, isTrue);
      expect(client.disposed, isTrue);
    });

    test("sanitizes repository failures and cleans up", () async {
      final client = _FakeStdioClient();
      final repository = _FakeAuthenticationRepository();
      final service = CodexAuthenticationService(
        client: client,
        repository: repository,
        aborted: StartAbortSignal.never,
        requestTimeout: const Duration(seconds: 2),
        inBrowser: false,
        suggestLabel: false,
      );
      final events = service.authenticate().toList();
      await repository.started;
      await Future<void>.delayed(Duration.zero);
      repository.fail("private workspace policy detail");

      final result = await events;
      expect(
        result.last,
        isA<PluginAuthenticationFailed>().having(
          (event) => event.message,
          "message",
          isNot(contains("private workspace policy detail")),
        ),
      );
      expect(repository.disposed, isTrue);
      expect(client.disposed, isTrue);
    });

    test("sanitizes child connection failures and cleans up", () async {
      final client = _FakeStdioClient(
        connectError: StateError("private child process detail"),
      );
      final repository = _FakeAuthenticationRepository();
      final service = CodexAuthenticationService(
        client: client,
        repository: repository,
        aborted: StartAbortSignal.never,
        requestTimeout: const Duration(seconds: 2),
        inBrowser: false,
        suggestLabel: false,
      );

      final events = await service.authenticate().toList();

      expect(events, hasLength(1));
      expect(
        events.single,
        isA<PluginAuthenticationFailed>().having(
          (event) => event.message,
          "message",
          isNot(contains("private child process detail")),
        ),
      );
      expect(repository.disposed, isTrue);
      expect(client.disposed, isTrue);
    });

    test("settles with failure when the child exits after challenge", () async {
      final client = _FakeStdioClient();
      final repository = _FakeAuthenticationRepository();
      final service = CodexAuthenticationService(
        client: client,
        repository: repository,
        aborted: StartAbortSignal.never,
        requestTimeout: const Duration(seconds: 2),
        inBrowser: false,
        suggestLabel: false,
      );
      final events = service.authenticate().toList();
      await repository.started;
      await Future<void>.delayed(Duration.zero);

      client.exit(7);

      final result = await events.timeout(const Duration(milliseconds: 100));
      expect(result.first, isA<PluginAuthenticationDeviceCodeChallenge>());
      expect(result.last, isA<PluginAuthenticationFailed>());
      expect(repository.disposed, isTrue);
      expect(client.disposed, isTrue);
    });

    test("offers the browser first when the app passes the return on", () async {
      final repository = _FakeAuthenticationRepository(
        browser: () async => CodexOAuthChallenge.parse(value: _authorizationUrl),
      );
      final events = _service(repository: repository, suggestLabel: false, inBrowser: true).authenticate().toList();
      await repository.browserStarted;
      repository.complete();

      expect(await events, [
        isA<PluginAuthenticationBrowserChallenge>()
            .having((event) => event.authorizationUri, "authorizationUri", Uri.parse(_authorizationUrl))
            .having(
              (event) => event.expectedCallbackUri,
              "expectedCallbackUri",
              Uri.parse("http://127.0.0.1:1455/auth/callback"),
            ),
        isA<PluginAuthenticationCompleted>(),
      ]);
    });

    test("uses a code in the same attempt when the browser sign-in can't start", () async {
      final repository = _FakeAuthenticationRepository(browser: () async => throw StateError("port in use"));
      final events = _service(repository: repository, suggestLabel: false, inBrowser: true).authenticate().toList();
      await repository.started;
      repository.complete();

      expect(await events, [isA<PluginAuthenticationDeviceCodeChallenge>(), isA<PluginAuthenticationCompleted>()]);
    });

    test("suggests the signed-in email as an account's name", () async {
      final repository = _FakeAuthenticationRepository(email: () async => "dev@example.com");
      final events = _service(repository: repository, suggestLabel: true).authenticate().toList();
      await repository.started;
      repository.complete();

      expect(
        (await events).last,
        isA<PluginAuthenticationCompleted>().having(
          (event) => event.suggestedLabel,
          "suggestedLabel",
          "dev@example.com",
        ),
      );
    });

    test("still completes the sign-in when the account cannot be read", () async {
      final repository = _FakeAuthenticationRepository(email: () async => throw StateError("account/read failed"));
      final events = _service(repository: repository, suggestLabel: true).authenticate().toList();
      await repository.started;
      repository.complete();

      expect(
        (await events).last,
        isA<PluginAuthenticationCompleted>().having((event) => event.suggestedLabel, "suggestedLabel", isNull),
      );
    });

    test("a cancel while the account is read still completes the sign-in", () async {
      final reading = Completer<void>();
      final repository = _FakeAuthenticationRepository(
        email: () {
          reading.complete();
          return Completer<String?>().future;
        },
      );
      final abort = StartAbortController();
      final events = CodexAuthenticationService(
        client: _FakeStdioClient(),
        repository: repository,
        aborted: abort.signal,
        requestTimeout: const Duration(seconds: 2),
        inBrowser: false,
        suggestLabel: true,
      ).authenticate().toList();
      await repository.started;
      repository.complete();
      await reading.future;

      abort.abort();

      expect(
        (await events).last,
        isA<PluginAuthenticationCompleted>().having((event) => event.suggestedLabel, "suggestedLabel", isNull),
      );
    });
  });
}

CodexAuthenticationService _service({
  required _FakeAuthenticationRepository repository,
  required bool suggestLabel,
  bool inBrowser = false,
}) => CodexAuthenticationService(
  client: _FakeStdioClient(),
  repository: repository,
  aborted: StartAbortSignal.never,
  requestTimeout: const Duration(seconds: 2),
  inBrowser: inBrowser,
  suggestLabel: suggestLabel,
);

const _authorizationUrl =
    "https://auth.example/authorize?state=made-up-state&redirect_uri=http%3A%2F%2F127.0.0.1%3A1455%2Fauth%2Fcallback";

class _FakeAuthenticationRepository({
  final Future<void>? cancelGate,
  final Future<String?> Function()? email,
  final Future<CodexOAuthChallenge> Function()? browser,
}) implements CodexAuthenticationRepository {
  final Completer<void> _browserStarted = Completer<void>();
  final Completer<void> _started = Completer<void>();
  final Completer<void> _completion = Completer<void>();
  bool cancelled = false;
  bool disposed = false;

  Future<void> get started => _started.future;

  Future<void> get browserStarted => _browserStarted.future;

  @override
  Future<CodexOAuthChallenge> startBrowser() {
    _browserStarted.complete();
    return (browser ?? (throw StateError("the browser sign-in must not start")))();
  }

  @override
  Future<void> submitRedirect({required Uri redirectUri}) => throw UnimplementedError();

  @override
  Future<CodexAuthenticationChallenge> start() async {
    _started.complete();
    return CodexAuthenticationChallenge(
      verificationUri: Uri.https("auth.example", "/device"),
      userCode: "PRIVATE-CODE",
    );
  }

  @override
  Future<void> waitForCompletion() => _completion.future;

  void complete() => _completion.complete();

  @override
  Future<String?> readEmail() => (email ?? (throw StateError("account/read must not be sent")))();

  void fail(String detail) => _completion.completeError(
    CodexAuthenticationException(
      message: "Codex device login did not complete",
      cause: detail,
    ),
  );

  @override
  Future<void> cancel() async {
    cancelled = true;
    await cancelGate;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

class _FakeStdioClient({final Object? connectError}) implements CodexStdioAppServerClient {
  final Completer<int> _exit = Completer<int>();
  bool disposed = false;

  @override
  Future<CodexInitializeResult> connect({required Duration timeout}) async {
    final error = connectError;
    if (error != null) throw error;
    return const CodexInitializeResult(userAgent: "codex_cli_rs/0.146.0");
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }

  void exit(int code) => _exit.complete(code);

  @override
  Stream<CodexServerNotification> get notifications => const Stream.empty();

  @override
  Future<int> get processExit => _exit.future;

  @override
  Future<dynamic> request({
    required String method,
    required Object? params,
    required Duration timeout,
  }) => throw UnimplementedError();

  @override
  Stream<CodexServerRequest> get serverRequests => const Stream.empty();

  @override
  void respondToServerRequest({required Object id, required Object? result}) => throw UnimplementedError();

  @override
  void respondToServerRequestWithError({required Object id, required int code, required String message}) =>
      throw UnimplementedError();
}
