import "dart:async";
import "dart:io";

import "package:codex_plugin/src/api/codex_app_server_api.dart";
import "package:codex_plugin/src/api/codex_callback_api.dart";
import "package:codex_plugin/src/codex_app_server_client.dart";
import "package:codex_plugin/src/repositories/codex_authentication_repository.dart";
import "package:test/test.dart";

void main() {
  group("CodexAuthenticationRepository", () {
    test("retains the login id and ignores unrelated completions", () async {
      final startResponse = Completer<void>();
      final transport = _AuthenticationTransport(
        startResponse: startResponse.future,
      );
      final repository = CodexAuthenticationRepository(
        appServerApi: CodexAppServerApi(client: transport),
        callbackApi: CodexCallbackApi.direct(budget: const Duration(seconds: 2)),
        requestTimeout: const Duration(seconds: 2),
      );

      final challengeFuture = repository.start();
      await _eventLoop();
      transport.complete(loginId: null, success: true);
      startResponse.complete();
      final challenge = await challengeFuture;
      expect(challenge.verificationUri, Uri.https("auth.example", "/device"));
      expect(challenge.userCode, "PRIVATE-CODE");

      var completed = false;
      unawaited(
        repository.waitForCompletion().then((_) {
          completed = true;
        }),
      );
      transport.complete(loginId: "stale-login", success: true);
      await _eventLoop();
      expect(completed, isFalse);

      transport.complete(loginId: "private-login", success: true);
      await repository.waitForCompletion();
      expect(completed, isTrue);
      await repository.dispose();
    });

    test("preserves an upstream completion failure as the cause", () async {
      final transport = _AuthenticationTransport();
      final repository = CodexAuthenticationRepository(
        appServerApi: CodexAppServerApi(client: transport),
        callbackApi: CodexCallbackApi.direct(budget: const Duration(seconds: 2)),
        requestTimeout: const Duration(seconds: 2),
      );
      await repository.start();

      transport.complete(
        loginId: "private-login",
        success: false,
        error: "private workspace policy detail",
      );

      await expectLater(
        repository.waitForCompletion(),
        throwsA(
          isA<CodexAuthenticationException>().having(
            (error) => error.cause,
            "cause",
            "private workspace policy detail",
          ),
        ),
      );
      await repository.dispose();
    });

    test("cancels only with the retained private login id", () async {
      final transport = _AuthenticationTransport();
      final repository = CodexAuthenticationRepository(
        appServerApi: CodexAppServerApi(client: transport),
        callbackApi: CodexCallbackApi.direct(budget: const Duration(seconds: 2)),
        requestTimeout: const Duration(seconds: 2),
      );

      await repository.cancel();
      await repository.start();
      await repository.cancel();

      expect(transport.cancelLoginIds, ["private-login"]);
      expect(transport.timeouts, everyElement(const Duration(seconds: 2)));
      await repository.dispose();
    });

    test("rejects a non-HTTPS verification URL", () async {
      final transport = _AuthenticationTransport(
        verificationUrl: "http://auth.example/device",
      );
      final repository = CodexAuthenticationRepository(
        appServerApi: CodexAppServerApi(client: transport),
        callbackApi: CodexCallbackApi.direct(budget: const Duration(seconds: 2)),
        requestTimeout: const Duration(seconds: 2),
      );

      await expectLater(
        repository.start(),
        throwsA(isA<CodexAuthenticationException>()),
      );
      await repository.dispose();
    });

    group("the browser sign-in's return", () {
      const code = "made-up-code";
      late HttpServer codex;
      late _AuthenticationTransport transport;
      late CodexAuthenticationRepository repository;
      late List<Uri> requests;

      /// Stands in for Codex's listener.
      late Future<void> Function(HttpRequest request) answer;

      Uri callback({required String query}) => Uri.parse("http://127.0.0.1:${codex.port}/auth/callback?$query");

      setUp(() async {
        codex = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        requests = [];
        codex.listen((request) async {
          requests.add(request.uri);
          await answer(request);
          await request.response.close();
        });
        transport = _AuthenticationTransport(
          authorizationUrl: Uri.https("auth.example", "/authorize", {
            "state": "made-up-state",
            "redirect_uri": "http://127.0.0.1:${codex.port}/auth/callback",
          }).toString(),
        );
        repository = CodexAuthenticationRepository(
          appServerApi: CodexAppServerApi(client: transport),
          callbackApi: CodexCallbackApi.direct(budget: const Duration(seconds: 2)),
          requestTimeout: const Duration(milliseconds: 200),
        );
        await repository.startBrowser();
      });
      tearDown(() async {
        await repository.dispose();
        await codex.close(force: true);
      });

      Future<void> redirect(HttpRequest request, {required String to}) async {
        request.response
          ..statusCode = 302
          ..headers.set("location", to);
      }

      test("asks Codex to end on its own local page", () {
        expect(transport.startParams.last, {"type": "chatgpt", "useHostedLoginSuccessPage": false});
      });

      test("goes to Codex once and never follows the hosted page", () async {
        answer = (request) => redirect(request, to: "https://auth.example/done");

        await repository.submitRedirect(redirectUri: callback(query: "code=$code&state=made-up-state"));

        expect(requests, [Uri.parse("/auth/callback?code=$code&state=made-up-state")]);
      });

      test("opens the plain local page when Codex redirects there", () async {
        answer = (request) async {
          if (request.uri.path != "/success") {
            return await redirect(
              request,
              to: "http://localhost:${codex.port}/success?from=codex",
            );
          }
          transport.complete(loginId: "private-login", success: true);
        };

        await repository.submitRedirect(redirectUri: callback(query: "code=made-up-code&state=made-up-state"));

        expect(requests, [Uri.parse("/auth/callback?code=made-up-code&state=made-up-state"), Uri.parse("/success")]);
      });

      test("an outcome that arrives before the plain page's answer settles the return", () async {
        answer = (request) async {
          if (request.uri.path != "/success") {
            return await redirect(request, to: "http://localhost:${codex.port}/success?from=codex");
          }
          transport.complete(loginId: "private-login", success: true);
          await repository.waitForCompletion();
          await repository.dispose();
        };

        await repository.submitRedirect(redirectUri: callback(query: "code=made-up-code&state=made-up-state"));

        await repository.waitForCompletion();
      });

      for (final (name, page) in [
        ("fails", (HttpRequest request) async => request.response.statusCode = 409),
        ("doesn't finish the sign-in", (HttpRequest request) async {}),
      ]) {
        test("reports it when the plain page $name", () async {
          answer = (request) => request.uri.path == "/success"
              ? page(request)
              : redirect(request, to: "http://localhost:${codex.port}/success?from=codex");

          await expectLater(
            repository.submitRedirect(redirectUri: callback(query: "code=$code&state=made-up-state")),
            throwsA(_withoutAddress(code: code)),
          );
        });
      }

      test("a listener that is gone is reported", () async {
        final redirectUri = callback(query: "code=$code&state=made-up-state");
        await codex.close(force: true);

        await expectLater(
          repository.submitRedirect(redirectUri: redirectUri),
          throwsA(_withoutAddress(code: code)),
        );
      });

      test("passes nothing on with another state, port or path", () async {
        answer = (_) async {};
        for (final redirectUri in [
          callback(query: "code=$code&state=other"),
          callback(query: "code=$code&state=made-up-state").replace(port: codex.port + 1),
          callback(query: "code=$code&state=made-up-state").replace(path: "/success"),
        ]) {
          await expectLater(
            repository.submitRedirect(redirectUri: redirectUri),
            throwsA(isA<FormatException>().having((error) => "$error", "text", isNot(contains(code)))),
          );
        }
        expect(requests, isEmpty);
      });
    });
  });
}

Matcher _withoutAddress({required String code}) => isA<CodexAuthenticationException>()
    .having(
      (error) => "$error",
      "text",
      isNot(anyOf(contains(code), contains("/auth/callback"), contains("/success"))),
    )
    .having((error) => error.cause, "cause", isNull);

Future<void> _eventLoop() => Future<void>.delayed(Duration.zero);

class _AuthenticationTransport({
  final String verificationUrl = "https://auth.example/device",
  final String authorizationUrl = "https://auth.example/authorize",
  final Future<void>? startResponse,
}) implements CodexAppServerTransport {
  final StreamController<CodexServerNotification> _notifications =
      StreamController<CodexServerNotification>.broadcast();
  final List<String> cancelLoginIds = <String>[];
  final List<Duration> timeouts = <Duration>[];
  final List<Object?> startParams = <Object?>[];

  @override
  Stream<CodexServerNotification> get notifications => _notifications.stream;

  @override
  Future<dynamic> request({
    required String method,
    required Object? params,
    required Duration timeout,
  }) async {
    timeouts.add(timeout);
    if (method == "account/login/start") {
      startParams.add(params);
      await startResponse;
      if (params case {"type": "chatgpt"}) {
        return {"type": "chatgpt", "loginId": "private-login", "authUrl": authorizationUrl};
      }
      return {
        "type": "chatgptDeviceCode",
        "loginId": "private-login",
        "verificationUrl": verificationUrl,
        "userCode": "PRIVATE-CODE",
      };
    }
    if (params is! Map<String, dynamic>) fail("login cancel params are not an object: $params");
    final loginId = params["loginId"];
    if (loginId is! String) fail("login cancel has no loginId: $params");
    cancelLoginIds.add(loginId);
    return {"status": "canceled"};
  }

  void complete({
    required String? loginId,
    required bool success,
    String? error,
  }) {
    _notifications.add(
      CodexServerNotification(
        method: "account/login/completed",
        params: {"loginId": loginId, "success": success, "error": error},
      ),
    );
  }
}
