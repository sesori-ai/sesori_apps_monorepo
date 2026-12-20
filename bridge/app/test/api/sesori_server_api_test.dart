import "dart:async";
import "dart:convert";

import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:sesori_bridge/src/api/models/record_first_session_request.dart";
import "package:sesori_bridge/src/api/sesori_server_api.dart";
import "package:sesori_bridge/src/auth/token_refresher.dart";
import "package:sesori_bridge/src/foundation/abortable_request.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  group("SesoriServerApi app-client status", () {
    test("sends immediate request to exact endpoint with bearer token", () async {
      late http.Request request;
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test/",
        client: MockClient((incoming) async {
          request = incoming;
          return http.Response('{"registered":true}', 200);
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "unused"),
      );

      final response = await api.getAppClientStatus(accessToken: "secret-token");

      expect(response.registered, isTrue);
      expect(request.method, equals("GET"));
      expect(request.url, equals(Uri.parse("https://auth.example.test/auth/app-clients/status")));
      expect(request.headers["Authorization"], equals("Bearer secret-token"));
    });

    test("rejects non-200 status and malformed response models", () async {
      final statusApi = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((_) async => http.Response("missing", 503)),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "unused"),
      );
      final malformedApi = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((_) async => http.Response('{"registered":"yes"}', 200)),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "unused"),
      );

      await expectLater(
        statusApi.getAppClientStatus(accessToken: "token"),
        throwsA(
          isA<SesoriServerApiException>()
              .having((error) => error.method, "method", "GET")
              .having((error) => error.statusCode, "statusCode", 503),
        ),
      );
      await expectLater(malformedApi.getAppClientStatus(accessToken: "token"), throwsA(isA<TypeError>()));
    });

    test("actively aborts request when deadline expires", () async {
      final client = _AbortAwareClient();
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: client,
        requestDeadline: Duration.zero,
        tokenRefresher: FakeTokenRefresher(token: "unused"),
      );

      await expectLater(api.getAppClientStatus(accessToken: "token"), throwsA(isA<http.RequestAbortedException>()));
      expect(client.abortObserved, isTrue);
    });

    test("cancels deadline after completed response", () async {
      final client = _ImmediateClient(responseBody: '{"registered":true}');
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: client,
        requestDeadline: const Duration(milliseconds: 5),
        tokenRefresher: FakeTokenRefresher(token: "unused"),
      );

      await api.getAppClientStatus(accessToken: "token");
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(client.abortObserved, isFalse);
    });
  });

  group("SesoriServerApi project glossary", () {
    final projectKey = ProjectGlossaryKey.parse(
      value: "prj_v1_AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    );

    test("gets project words with an opaque key and bearer token", () async {
      late http.Request request;
      final tokenRefresher = FakeTokenRefresher(token: "secret-token");
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test/",
        client: MockClient((incoming) async {
          request = incoming;
          return http.Response('{"words":["Sesori","XChaCha20"]}', 200);
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: tokenRefresher,
      );

      final response = await api.getProjectGlossary(
        projectKey: projectKey,
        abortSignal: AbortSignal(),
      );

      expect(response.words, ["Sesori", "XChaCha20"]);
      expect(request.method, "GET");
      expect(
        request.url,
        Uri.parse("https://auth.example.test/voice/glossary?projectKey=${projectKey.value}"),
      );
      expect(request.headers["Authorization"], "Bearer secret-token");
      expect(tokenRefresher.forceRefreshValues, [false]);
    });

    test("posts an exact repository scope and returns inserted words", () async {
      late http.Request request;
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((incoming) async {
          request = incoming;
          return http.Response('{"added":["Sesori"]}', 200);
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "secret-token"),
      );

      final response = await api.addProjectGlossaryWords(
        request: ProjectGlossaryWordsRequest(
          scope: ProjectGlossaryScope.repository(projectKey: projectKey),
          words: const ["Sesori", "XChaCha20"],
        ),
        abortSignal: AbortSignal(),
      );

      expect(response.added, ["Sesori"]);
      expect(request.method, "POST");
      expect(request.url, Uri.parse("https://auth.example.test/voice/glossary"));
      expect(request.headers["Authorization"], "Bearer secret-token");
      expect(request.headers["Content-Type"], startsWith("application/json"));
      expect(jsonDecode(request.body), {
        "scope": {"type": "repository", "projectKey": projectKey.value},
        "words": ["Sesori", "XChaCha20"],
      });
    });

    test("deletes an exact bridge-local scope and returns the removal count", () async {
      late http.Request request;
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((incoming) async {
          request = incoming;
          return http.Response('{"removed":2}', 200);
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "secret-token"),
      );

      final response = await api.removeProjectGlossaryWords(
        request: ProjectGlossaryWordsRequest(
          scope: ProjectGlossaryScope.bridgeLocal(projectKey: projectKey, bridgeId: "bridge-1"),
          words: const ["Sesori", "XChaCha20"],
        ),
        abortSignal: AbortSignal(),
      );

      expect(response.removed, 2);
      expect(request.method, "DELETE");
      expect(request.url, Uri.parse("https://auth.example.test/voice/glossary"));
      expect(request.headers["Authorization"], "Bearer secret-token");
      expect(request.headers["Content-Type"], startsWith("application/json"));
      expect(jsonDecode(request.body), {
        "scope": {
          "type": "bridge_local",
          "projectKey": projectKey.value,
          "bridgeId": "bridge-1",
        },
        "words": ["Sesori", "XChaCha20"],
      });
    });

    test("force-refreshes once after a glossary 401", () async {
      final requests = <http.Request>[];
      final tokenRefresher = FakeTokenRefresher(token: "stale", refreshedToken: "fresh");
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((request) async {
          requests.add(request);
          return request.headers["Authorization"] == "Bearer stale"
              ? http.Response("unauthorized", 401)
              : http.Response('{"words":[]}', 200);
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: tokenRefresher,
      );

      await api.getProjectGlossary(projectKey: projectKey, abortSignal: AbortSignal());

      expect(requests, hasLength(2));
      expect(requests.last.headers["Authorization"], "Bearer fresh");
      expect(tokenRefresher.forceRefreshValues, [false, true]);
    });

    test("rejects non-success statuses and preserves malformed response causes", () async {
      final statusApi = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((_) async => http.Response("failure", 503)),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "token"),
      );
      final malformedApi = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((_) async => http.Response('{"words":"invalid"}', 200)),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "token"),
      );

      await expectLater(
        statusApi.getProjectGlossary(projectKey: projectKey, abortSignal: AbortSignal()),
        throwsA(
          isA<SesoriServerApiException>()
              .having((error) => error.method, "method", "GET")
              .having((error) => error.statusCode, "statusCode", 503),
        ),
      );
      await expectLater(
        malformedApi.getProjectGlossary(projectKey: projectKey, abortSignal: AbortSignal()),
        throwsA(
          isA<SesoriServerApiResponseException>()
              .having((error) => error.innerError, "innerError", isA<TypeError>())
              .having((error) => error.innerStackTrace, "innerStackTrace", isNot(StackTrace.empty)),
        ),
      );
    });

    test("aborts an in-flight glossary request during shutdown", () async {
      final client = _AbortAwareClient();
      final abortSignal = AbortSignal();
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: client,
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "token"),
      );

      final response = api.getProjectGlossary(
        projectKey: projectKey,
        abortSignal: abortSignal,
      );
      await client.sendStarted.future;
      abortSignal.abort();

      await expectLater(response, throwsA(isA<http.RequestAbortedException>()));
      expect(client.abortObserved, isTrue);
    });
  });

  group("SesoriServerApi voice summary", () {
    test("posts the transcript with a bearer token and decodes the summary", () async {
      late http.Request request;
      final tokenRefresher = FakeTokenRefresher(token: "secret-token");
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test/",
        client: MockClient((incoming) async {
          request = incoming;
          return http.Response('{"summary":"A chat.","generationMs":850}', 200);
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: tokenRefresher,
      );

      final response = await api.generateVoiceSummary(
        request: const GenerateVoiceSummaryRequest(transcript: "# Chat"),
        abortSignal: AbortSignal(),
      );

      expect(response, const GenerateVoiceSummaryResponse(summary: "A chat.", generationMs: 850));
      expect(request.method, "POST");
      expect(request.url, Uri.parse("https://auth.example.test/sessions/voice-summary"));
      expect(request.headers["Authorization"], "Bearer secret-token");
      expect(jsonDecode(request.body), {"transcript": "# Chat"});
      expect(tokenRefresher.forceRefreshValues, [false]);
    });

    test("force-refreshes once after a 401", () async {
      final requests = <http.Request>[];
      final tokenRefresher = FakeTokenRefresher(token: "stale", refreshedToken: "fresh");
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((request) async {
          requests.add(request);
          return request.headers["Authorization"] == "Bearer stale"
              ? http.Response("unauthorized", 401)
              : http.Response('{"summary":"A chat.","generationMs":850}', 200);
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: tokenRefresher,
      );

      await api.generateVoiceSummary(
        request: const GenerateVoiceSummaryRequest(transcript: "# Chat"),
        abortSignal: AbortSignal(),
      );

      expect(requests, hasLength(2));
      expect(tokenRefresher.forceRefreshValues, [false, true]);
    });

    test("rejects a denied request", () async {
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((_) async => http.Response("forbidden", 403)),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "token"),
      );

      await expectLater(
        api.generateVoiceSummary(
          request: const GenerateVoiceSummaryRequest(transcript: "# Chat"),
          abortSignal: AbortSignal(),
        ),
        throwsA(isA<SesoriServerApiException>().having((error) => error.statusCode, "statusCode", 403)),
      );
    });
  });

  group("SesoriServerApi first session", () {
    test("posts with the given token, omitting a missing bridge id", () async {
      late http.Request request;
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((incoming) async {
          request = incoming;
          return http.Response("", 204);
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "token"),
      );

      await api.recordFirstSession(
        request: const RecordFirstSessionRequest(bridgeId: null),
        accessToken: "token",
        abortSignal: AbortSignal(),
      );

      expect(request.method, "POST");
      expect(request.url, Uri.parse("https://auth.example.test/sessions/first-session"));
      expect(request.headers["Authorization"], "Bearer token");
      expect(jsonDecode(request.body), <String, dynamic>{});
    });

    test("rejects a non-success status", () async {
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((_) async => http.Response("failure", 500)),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "token"),
      );

      await expectLater(
        api.recordFirstSession(
          request: const RecordFirstSessionRequest(bridgeId: null),
          accessToken: "token",
          abortSignal: AbortSignal(),
        ),
        throwsA(
          isA<SesoriServerApiException>()
              .having((error) => error.method, "method", "POST")
              .having((error) => error.statusCode, "statusCode", 500),
        ),
      );
    });
  });

  group("SesoriServerApi session metadata", () {
    test("acquires token and posts typed request while decoding the title and ignoring other keys", () async {
      late http.Request request;
      final tokenRefresher = FakeTokenRefresher(token: "secret-token");
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test/",
        client: MockClient((incoming) async {
          request = incoming;
          return http.Response(
            '{"title":"Generated title","branchName":"generated-branch","worktreeName":"ignored"}',
            200,
          );
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: tokenRefresher,
      );

      final response = await api.generateSessionMetadata(
        request: const GenerateSessionMetadataRequest(firstMessage: "Create login flow", bridgeId: null),
        abortSignal: AbortSignal(),
      );

      expect(response.title, equals("Generated title"));
      expect(tokenRefresher.forceRefreshValues, equals([false]));
      expect(request.method, equals("POST"));
      expect(request.url, equals(Uri.parse("https://auth.example.test/sessions/generate-metadata")));
      expect(request.headers["Authorization"], equals("Bearer secret-token"));
      expect(request.headers["Content-Type"], startsWith("application/json"));
      expect(jsonDecode(request.body), equals({"firstMessage": "Create login flow"}));
    });

    test("force-refreshes once after 401 and retries with refreshed token", () async {
      final requests = <http.Request>[];
      final tokenRefresher = FakeTokenRefresher(token: "stale", refreshedToken: "fresh");
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((request) async {
          requests.add(request);
          return request.headers["Authorization"] == "Bearer stale"
              ? http.Response("unauthorized", 401)
              : http.Response('{"title":"Retried","branchName":"retried-branch"}', 200);
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: tokenRefresher,
      );

      final response = await api.generateSessionMetadata(
        request: const GenerateSessionMetadataRequest(firstMessage: "message", bridgeId: null),
        abortSignal: AbortSignal(),
      );

      expect(response.title, equals("Retried"));
      expect(tokenRefresher.forceRefreshValues, equals([false, true]));
      expect(requests, hasLength(2));
      expect(requests.last.headers["Authorization"], equals("Bearer fresh"));
    });

    test("does not retry non-401 or second 401", () async {
      for (final statusCode in [500, 401]) {
        var requestCount = 0;
        final tokenRefresher = FakeTokenRefresher(token: "stale", refreshedToken: "fresh");
        final api = SesoriServerApi(
          authBackendUrl: "https://auth.example.test",
          client: MockClient((_) async {
            requestCount++;
            return http.Response("failure", statusCode);
          }),
          requestDeadline: const Duration(seconds: 1),
          tokenRefresher: tokenRefresher,
        );

        await expectLater(
          api.generateSessionMetadata(
            request: const GenerateSessionMetadataRequest(firstMessage: "message", bridgeId: null),
            abortSignal: AbortSignal(),
          ),
          throwsA(
            isA<SesoriServerApiException>()
                .having((error) => error.method, "method", "POST")
                .having((error) => error.statusCode, "statusCode", statusCode),
          ),
        );
        expect(requestCount, statusCode == 401 ? 2 : 1);
        expect(tokenRefresher.forceRefreshValues, statusCode == 401 ? [false, true] : [false]);
      }
    });

    test("preserves malformed response cause", () async {
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((_) async => http.Response('{"title":1}', 200)),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "token"),
      );

      await expectLater(
        api.generateSessionMetadata(
          request: const GenerateSessionMetadataRequest(firstMessage: "message", bridgeId: null),
          abortSignal: AbortSignal(),
        ),
        throwsA(
          isA<SesoriServerApiResponseException>()
              .having((error) => error.method, "method", "POST")
              .having((error) => error.innerError, "innerError", isA<TypeError>())
              .having((error) => error.innerStackTrace, "innerStackTrace", isNot(StackTrace.empty)),
        ),
      );
    });

    test("actively aborts metadata request at deadline", () async {
      final client = _AbortAwareClient();
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: client,
        requestDeadline: Duration.zero,
        tokenRefresher: FakeTokenRefresher(token: "token"),
      );

      await expectLater(
        api.generateSessionMetadata(
          request: const GenerateSessionMetadataRequest(firstMessage: "message", bridgeId: null),
          abortSignal: AbortSignal(),
        ),
        throwsA(isA<http.RequestAbortedException>()),
      );
      expect(client.abortObserved, isTrue);
    });

    test("actively aborts metadata request on shutdown", () async {
      final client = _AbortAwareClient();
      final abortSignal = AbortSignal();
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: client,
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "token"),
      );

      final response = api.generateSessionMetadata(
        request: const GenerateSessionMetadataRequest(firstMessage: "message", bridgeId: null),
        abortSignal: abortSignal,
      );
      await client.sendStarted.future;
      abortSignal.abort();

      await expectLater(response, throwsA(isA<http.RequestAbortedException>()));
      expect(client.abortObserved, isTrue);
    });

    test("aborts while acquiring the initial metadata token", () async {
      final tokenRefresher = _PendingTokenRefresher();
      final abortSignal = AbortSignal();
      var requestCount = 0;
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((_) async {
          requestCount++;
          return http.Response('{"title":"Unexpected"}', 200);
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: tokenRefresher,
      );

      final response = api.generateSessionMetadata(
        request: const GenerateSessionMetadataRequest(firstMessage: "message", bridgeId: null),
        abortSignal: abortSignal,
      );
      await tokenRefresher.started.future;
      abortSignal.abort();

      await expectLater(
        response.timeout(const Duration(seconds: 1)),
        throwsA(isA<http.RequestAbortedException>()),
      );
      expect(tokenRefresher.forceRefreshValues, equals([false]));
      expect(requestCount, 0);
    });

    test("aborts while force-refreshing the metadata token after 401", () async {
      final tokenRefresher = _PendingForcedRefreshTokenRefresher();
      final abortSignal = AbortSignal();
      var requestCount = 0;
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient((_) async {
          requestCount++;
          return http.Response("unauthorized", 401);
        }),
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: tokenRefresher,
      );

      final response = api.generateSessionMetadata(
        request: const GenerateSessionMetadataRequest(firstMessage: "message", bridgeId: null),
        abortSignal: abortSignal,
      );
      await tokenRefresher.forceRefreshStarted.future;
      abortSignal.abort();

      await expectLater(
        response.timeout(const Duration(seconds: 1)),
        throwsA(isA<http.RequestAbortedException>()),
      );
      expect(tokenRefresher.forceRefreshValues, equals([false, true]));
      expect(requestCount, 1);
    });

    test("releases shutdown listener after completed response", () async {
      final client = _ImmediateClient(
        responseBody: '{"title":"Generated title","branchName":"generated-branch"}',
      );
      final abortSignal = AbortSignal();
      final api = SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: client,
        requestDeadline: const Duration(seconds: 1),
        tokenRefresher: FakeTokenRefresher(token: "token"),
      );

      await api.generateSessionMetadata(
        request: const GenerateSessionMetadataRequest(firstMessage: "message", bridgeId: null),
        abortSignal: abortSignal,
      );
      abortSignal.abort();
      await Future<void>.delayed(Duration.zero);

      expect(client.abortObserved, isFalse);
    });
  });
}

class _PendingTokenRefresher() implements TokenRefresher {
  final Completer<void> started = Completer<void>();
  final Completer<String> _token = Completer<String>();
  final List<bool> forceRefreshValues = [];

  @override
  Future<String> getAccessToken({bool forceRefresh = false}) {
    forceRefreshValues.add(forceRefresh);
    started.complete();
    return _token.future;
  }
}

class _PendingForcedRefreshTokenRefresher() implements TokenRefresher {
  final Completer<void> forceRefreshStarted = Completer<void>();
  final Completer<String> _refreshedToken = Completer<String>();
  final List<bool> forceRefreshValues = [];

  @override
  Future<String> getAccessToken({bool forceRefresh = false}) {
    forceRefreshValues.add(forceRefresh);
    if (!forceRefresh) return Future.value("stale");
    forceRefreshStarted.complete();
    return _refreshedToken.future;
  }
}

class _AbortAwareClient() extends http.BaseClient {
  bool abortObserved = false;
  final Completer<void> sendStarted = Completer<void>();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final abortable = request as http.Abortable;
    sendStarted.complete();
    await (abortable.abortTrigger ?? fail("request has no abort trigger"));
    abortObserved = true;
    throw http.RequestAbortedException(request.url);
  }
}

class _ImmediateClient({required final String responseBody}) extends http.BaseClient {
  final String _responseBody = responseBody;
  bool abortObserved = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final abortable = request as http.Abortable;
    unawaited(abortable.abortTrigger?.then((_) => abortObserved = true));
    return http.StreamedResponse(Stream.value(utf8.encode(_responseBody)), 200, request: request);
  }
}
