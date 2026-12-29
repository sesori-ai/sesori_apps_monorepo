import "package:sesori_bridge/src/routing/request_handler.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "routing_test_helpers.dart";

// Minimal concrete subclass used to exercise base-class behaviour.
class _StubHandler({required super.method, required super.path}) extends RequestHandlerBase {
  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async => RelayResponse(
    id: request.id,
    status: 200,
    headers: {},
    body: null,
  );
}

// Throws the configured error from handle() to exercise error mapping.
class _ThrowingGetHandler(final Object _error) extends GetRequestHandler<Object> {
  this : super(path: "/throw");

  @override
  Future<Object> handle({
    required RelayRequest request,
  }) async => throw _error;
}

class _UnreadableBodyHandler({required super.fromJson}) extends BodyRequestHandler<Object, SuccessEmptyResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/fixture",
      );

  @override
  Future<SuccessEmptyResponse> handle({required RelayRequest request, required Object body}) async =>
      const SuccessEmptyResponse();
}

void main() {
  group("HttpMethod", () {
    test("parses supported external methods case-insensitively", () {
      expect(HttpMethod.parseExternal(rawMethod: "GET"), HttpMethod.get);
      expect(HttpMethod.parseExternal(rawMethod: "Post"), HttpMethod.post);
      expect(HttpMethod.parseExternal(rawMethod: "put"), HttpMethod.put);
      expect(HttpMethod.parseExternal(rawMethod: "PATCH"), HttpMethod.patch);
      expect(HttpMethod.parseExternal(rawMethod: "DELETE"), HttpMethod.delete);
    });

    test("does not parse unsupported methods or the handler wildcard", () {
      expect(HttpMethod.parseExternal(rawMethod: "OPTIONS"), isNull);
      expect(HttpMethod.parseExternal(rawMethod: "ANY"), isNull);
    });

    test("matches typed methods", () {
      expect(HttpMethod.get.matches(requestMethod: HttpMethod.get), isTrue);
      expect(HttpMethod.get.matches(requestMethod: HttpMethod.post), isFalse);
    });

    test("any matches every parsed method", () {
      for (final method in HttpMethod.values.where((method) => method != HttpMethod.any)) {
        expect(HttpMethod.any.matches(requestMethod: method), isTrue, reason: method.name);
      }
    });
  });

  group("RequestHandler.canHandle", () {
    test("returns false on method mismatch", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/project");
      expect(h.canHandle(makeRequest("POST", "/project")), isFalse);
    });

    test("returns false on path mismatch (different segment)", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/project");
      expect(h.canHandle(makeRequest("GET", "/session")), isFalse);
    });

    test("returns false when segment count differs", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/session/:id/message");
      expect(h.canHandle(makeRequest("GET", "/session/abc")), isFalse);
      expect(h.canHandle(makeRequest("GET", "/session/abc/message/extra")), isFalse);
    });

    test("returns true on exact path match", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/project");
      expect(h.canHandle(makeRequest("GET", "/project")), isTrue);
    });

    test("returns true when path contains a :param placeholder", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/session/:id/message");
      expect(h.canHandle(makeRequest("GET", "/session/abc123/message")), isTrue);
    });

    test("ignores query string when matching path", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/session");
      expect(h.canHandle(makeRequest("GET", "/session?start=0&limit=10")), isTrue);
    });

    test("ignores fragment when matching path", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/project");
      expect(h.canHandle(makeRequest("GET", "/project#section")), isTrue);
    });

    test("HttpMethod.any + '*' path matches anything", () {
      final h = _StubHandler(method: HttpMethod.any, path: "*");
      expect(h.canHandle(makeRequest("GET", "/anything")), isTrue);
      expect(h.canHandle(makeRequest("POST", "/other/path")), isTrue);
      expect(h.canHandle(makeRequest("DELETE", "/")), isTrue);
    });
  });

  group("RequestHandler.extractParams", () {
    test("extracts a single path param", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/session/:id/message");
      final p = h.extractParams(makeRequest("GET", "/session/abc123/message"));
      expect(p.pathParams, equals({"id": "abc123"}));
    });

    test("decodes percent-encoded path params", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/plugin/:id/accounts/:accountId");
      final p = h.extractParams(makeRequest("GET", "/plugin/codex/accounts/${Uri.encodeComponent("a-b_c==")}"));
      expect(p.pathParams, equals({"id": "codex", "accountId": "a-b_c=="}));
    });

    test("extracts multiple path params", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/org/:orgId/repo/:repoId");
      final p = h.extractParams(makeRequest("GET", "/org/my-org/repo/my-repo"));
      expect(p.pathParams, equals({"orgId": "my-org", "repoId": "my-repo"}));
    });

    test("pathParams is empty when path has no placeholders", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/project");
      final p = h.extractParams(makeRequest("GET", "/project"));
      expect(p.pathParams, isEmpty);
    });

    test("extracts query params", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/session");
      final p = h.extractParams(makeRequest("GET", "/session?start=5&limit=20"));
      expect(p.queryParams, equals({"start": "5", "limit": "20"}));
    });

    test("queryParams is empty when no query string", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/project");
      final p = h.extractParams(makeRequest("GET", "/project"));
      expect(p.queryParams, isEmpty);
    });

    test("extracts path params alongside query params", () {
      final h = _StubHandler(method: HttpMethod.get, path: "/session/:id/message");
      final p = h.extractParams(
        makeRequest("GET", "/session/s42/message?limit=5#anchor"),
      );
      expect(p.pathParams, equals({"id": "s42"}));
      expect(p.queryParams, equals({"limit": "5"}));
    });

    test("catch-all (*) path yields empty pathParams", () {
      final h = _StubHandler(method: HttpMethod.any, path: "*");
      final p = h.extractParams(makeRequest("GET", "/anything/at/all?q=1"));
      expect(p.pathParams, isEmpty);
      expect(p.queryParams, equals({"q": "1"}));
    });
  });

  group("GetRequestHandler error mapping", () {
    Future<RelayResponse> respond(Object error) {
      final request = makeRequest("GET", "/throw");
      return _ThrowingGetHandler(error).routeForTest(request);
    }

    test("PluginApiException keeps its upstream status", () async {
      final response = await respond(PluginApiException(endpoint: "/session/abc", statusCode: 404));
      expect(response.status, 404);
    });

    test("PluginOperationException with a status forwards it", () async {
      final response = await respond(const PluginOperationException(operation: "op", statusCode: 409));
      expect(response.status, 409);
    });

    test("PluginOperationException without a status maps to 502, not 500", () async {
      final response = await respond(
        const PluginOperationException(operation: "createSession", message: "cli exited 1"),
      );
      expect(response.status, 502);
    });

    test("thrown success responses map to 500", () async {
      final response = await respond(
        const RelayResponse(id: "response-id", status: 200, headers: {}, body: null),
      );
      expect(response.status, 500);
    });

    test("thrown error responses return directly", () async {
      const thrown = RelayResponse(id: "response-id", status: 409, headers: {}, body: "conflict");
      expect(await respond(thrown), same(thrown));
    });

    test("unknown errors still map to 500", () async {
      final response = await respond(StateError("boom"));
      expect(response.status, 500);
    });
  });

  for (final (error, reads, logs) in <(String, Object Function(Map<String, dynamic> json), String)>[
    ("another error by its type", (json) => throw FormatException("unexpected $json"), "FormatException"),
    (
      "a type error with both types",
      (json) => List<int>.from([json["value"]]),
      "type 'String' is not a subtype of type 'int'",
    ),
  ]) {
    test("a body that can't be read is logged without what it holds, $error", () async {
      final logged = StringBuffer();
      Log.sink = logged.write;
      addTearDown(() => Log.sink = null);

      final response = await _UnreadableBodyHandler(fromJson: reads).routeForTest(
        makeRequest("POST", "/fixture", body: '{"value":"fixture-value"}'),
      );

      expect(response.status, 400);
      expect(logged.toString(), allOf(contains(logs), isNot(contains("fixture-value"))));
    });
  }
}
