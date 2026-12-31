import "dart:convert";

import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:opencode_plugin/opencode_plugin.dart";
import "package:opencode_plugin/src/models/openapi/compaction_part.g.dart";
import "package:opencode_plugin/src/models/openapi/user_message.g.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("OpenCodeApi.listProviders", () {
    test("uses the provider-list response shape for GET /provider", () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            "all": [
              {
                "id": "openai",
                "name": "OpenAI",
                "source": "config",
                "env": <String>[],
                "options": <String, dynamic>{},
                "models": <String, dynamic>{},
              },
            ],
            "default": {"openai": "gpt-4.1"},
            "connected": ["openai"],
          }),
          200,
        );
      });

      final api = OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: "test-pass",
          client: mockClient,
        ),
      );

      final response = await api.listProviders();

      expect(response.all.single.id, equals("openai"));
      expect(response.connected, equals(["openai"]));
    });
  });

  group("OpenCodeApi.listConfigProviders", () {
    test("uses GET /config/providers and forwards the directory header", () async {
      late http.BaseRequest capturedRequest;

      final mockClient = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            "providers": [
              {
                "id": "openai",
                "name": "OpenAI",
                "source": "config",
                "env": <String>[],
                "options": <String, dynamic>{},
                "models": {
                  "gpt-4.1": {
                    "id": "openai/gpt-4.1",
                    "providerID": "openai",
                    "name": "GPT-4.1",
                    "api": {
                      "id": "openai/gpt-4.1",
                      "url": "https://api.openai.com/v1",
                      "npm": "@ai-sdk/openai",
                    },
                    "capabilities": {
                      "temperature": true,
                      "reasoning": false,
                      "attachment": false,
                      "toolcall": true,
                      "input": {
                        "text": true,
                        "audio": false,
                        "image": false,
                        "video": false,
                        "pdf": false,
                      },
                      "output": {
                        "text": true,
                        "audio": false,
                        "image": false,
                        "video": false,
                        "pdf": false,
                      },
                      "interleaved": false,
                    },
                    "cost": {
                      "input": 0,
                      "output": 0,
                      "cache": {"read": 0, "write": 0},
                    },
                    "limit": {"context": 0, "output": 0},
                    "status": "active",
                    "options": <String, dynamic>{},
                    "headers": <String, dynamic>{},
                    "release_date": "2025-01-01",
                    "variants": {
                      "low": {"disabled": false},
                      "high": {"disabled": false},
                    },
                  },
                },
              },
            ],
            "default": {"openai": "openai/gpt-4.1"},
          }),
          200,
        );
      });

      final api = OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: "test-pass",
          client: mockClient,
        ),
      );

      final response = await api.listConfigProviders(directory: "/repo");

      expect(capturedRequest.method, equals("GET"));
      expect(capturedRequest.url.toString(), equals("http://localhost:1234/config/providers"));
      expect(capturedRequest.headers["x-opencode-directory"], equals("/repo"));
      expect(response.providers.single.models.values.single.variants?.keys, equals(["low", "high"]));
    });
  });

  group("OpenCodeApi.listCatalogSessions", () {
    OpenCodeApi apiReturning({required http.Response response, required void Function(http.BaseRequest) onRequest}) {
      return OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: "test-pass",
          client: MockClient((request) async {
            onRequest(request);
            return response;
          }),
        ),
      );
    }

    test("asks for archived sessions in one page and returns them", () async {
      late http.BaseRequest capturedRequest;
      final api = apiReturning(
        response: http.Response("[]", 200),
        onRequest: (request) => capturedRequest = request,
      );

      final sessions = await api.listCatalogSessions();

      expect(capturedRequest.method, equals("GET"));
      expect(capturedRequest.url.path, equals("/experimental/session"));
      expect(capturedRequest.url.queryParameters, equals({"archived": "true", "limit": "1000000"}));
      expect(sessions, isEmpty);
    });

    test("returns null when the server reports another page", () async {
      final api = apiReturning(
        response: http.Response("[]", 200, headers: {"x-next-cursor": "1700000000000"}),
        onRequest: (_) {},
      );

      expect(await api.listCatalogSessions(), isNull);
    });
  });

  group("OpenCodeApi.listAgents", () {
    test("uses GET /agent and forwards the directory header", () async {
      late http.BaseRequest capturedRequest;

      final mockClient = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode([
            {
              "name": "build",
              "description": "The default agent.",
              "mode": "primary",
              "permission": <dynamic>[],
              "options": <String, dynamic>{},
              "model": {"modelID": "gpt-4.1", "providerID": "openai"},
            },
          ]),
          200,
        );
      });

      final api = OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: "test-pass",
          client: mockClient,
        ),
      );

      final agents = await api.listAgents(directory: "/repo");

      expect(capturedRequest.method, equals("GET"));
      expect(capturedRequest.url.toString(), equals("http://localhost:1234/agent"));
      expect(capturedRequest.headers["x-opencode-directory"], equals("/repo"));
      expect(agents.single.name, equals("build"));
    });

    test("percent-encodes a non-ASCII directory header", () async {
      late http.BaseRequest capturedRequest;
      final api = OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: "test-pass",
          client: MockClient((request) async {
            capturedRequest = request;
            return http.Response("[]", 200);
          }),
        ),
      );

      await api.listAgents(directory: "/home/u/Projects/Diseño");

      expect(capturedRequest.headers["x-opencode-directory"], equals("/home/u/Projects/Dise%C3%B1o"));
    });

    test("includes the upstream response body in the thrown exception", () async {
      final mockClient = MockClient((request) async {
        return http.Response('{"name":"UnknownError","data":{"message":"boom"}}', 500);
      });

      final api = OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: "test-pass",
          client: mockClient,
        ),
      );

      await expectLater(
        api.listAgents(directory: "/repo"),
        throwsA(
          isA<OpenCodeApiException>()
              .having((e) => e.statusCode, "statusCode", 500)
              .having((e) => e.responseBody, "responseBody", contains("UnknownError")),
        ),
      );
    });
  });

  group("OpenCodeApi.sendCommand", () {
    test("uses the injected client for POST /session/{id}/command", () async {
      var calls = 0;
      late http.BaseRequest capturedRequest;
      late String capturedBody;

      final mockClient = MockClient((request) async {
        calls += 1;
        capturedRequest = request;
        capturedBody = request.body;
        return http.Response("true", 200);
      });

      final api = OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: "test-pass",
          client: mockClient,
        ),
      );

      await api.sendCommand(
        sessionId: "ses-123",
        body: const SendCommandBody(
          messageID: null,
          command: "/review-work",
          arguments: "recent changes",
          agent: "reviewer",
          variant: "xhigh",
          model: (providerID: "openai", modelID: "gpt-4.1"),
        ),
        directory: "/repo",
      );

      expect(calls, equals(1));
      expect(capturedRequest.method, equals("POST"));
      expect(
        capturedRequest.url.toString(),
        equals("http://localhost:1234/session/ses-123/command"),
      );
      expect(capturedRequest.headers["x-opencode-directory"], equals("/repo"));
      expect(
        jsonDecode(capturedBody),
        equals({
          "command": "/review-work",
          "arguments": "recent changes",
          "agent": "reviewer",
          "variant": "xhigh",
          "model": "openai/gpt-4.1",
        }),
      );
    });
  });

  group("OpenCodeApi.sendPrompt", () {
    test("uses the synchronous endpoint for no-reply prompts", () async {
      late http.BaseRequest capturedRequest;
      late String capturedBody;
      final mockClient = MockClient((request) async {
        capturedRequest = request;
        capturedBody = request.body;
        return http.Response(
          jsonEncode({
            "info": {
              "id": "msg-server-reserved",
              "sessionID": "ses-123",
              "role": "user",
              "time": {"created": 1},
              "agent": "build",
              "model": {"providerID": "openai", "modelID": "gpt-4.1"},
            },
            "parts": <dynamic>[],
          }),
          200,
        );
      });
      final api = OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: "test-pass",
          client: mockClient,
        ),
      );

      final reserved = await api.sendPrompt(
        sessionId: "ses-123",
        body: const SendPromptBody(
          messageID: null,
          parts: [PluginPromptPart.text(text: "Keep auth decisions")],
          agent: "build",
          variant: null,
          model: (providerID: "openai", modelID: "gpt-4.1"),
          noReply: true,
          syntheticText: false,
        ),
        directory: "/repo",
      );

      expect(capturedRequest.method, equals("POST"));
      expect(
        capturedRequest.url.toString(),
        equals("http://localhost:1234/session/ses-123/message"),
      );
      expect(capturedRequest.headers["x-opencode-directory"], equals("/repo"));
      expect(jsonDecodeMap(capturedBody)["noReply"], isTrue);
      expect(((reserved ?? fail("expected a reserved message")).info as UserMessage).id, equals("msg-server-reserved"));
    });
  });

  group("OpenCodeApi reserved messages", () {
    test("updates a reserved part through its exact message and part path", () async {
      late http.BaseRequest capturedRequest;
      late String capturedBody;
      final mockClient = MockClient((request) async {
        capturedRequest = request;
        capturedBody = request.body;
        return http.Response("{}", 200);
      });
      final api = OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: null,
          client: mockClient,
        ),
      );
      const part = CompactionPart(
        id: "prt-reserved",
        sessionID: "ses-123",
        messageID: "msg-reserved",
        auto: false,
        overflow: null,
        tailStartId: null,
      );

      await api.updateMessagePart(
        sessionId: "ses-123",
        messageId: "msg-reserved",
        partId: "prt-reserved",
        part: part,
        directory: "/repo",
      );

      expect(capturedRequest.method, equals("PATCH"));
      expect(
        capturedRequest.url.toString(),
        equals("http://localhost:1234/session/ses-123/message/msg-reserved/part/prt-reserved"),
      );
      expect(capturedRequest.headers["x-opencode-directory"], equals("/repo"));
      expect(jsonDecodeMap(capturedBody), equals(part.toJson()));
    });

    test("deletes a definitively rejected reserved message", () async {
      late http.BaseRequest capturedRequest;
      final mockClient = MockClient((request) async {
        capturedRequest = request;
        return http.Response("true", 200);
      });
      final api = OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: null,
          client: mockClient,
        ),
      );

      await api.deleteMessage(
        sessionId: "ses-123",
        messageId: "msg-reserved",
        directory: "/repo",
      );

      expect(capturedRequest.method, equals("DELETE"));
      expect(
        capturedRequest.url.toString(),
        equals("http://localhost:1234/session/ses-123/message/msg-reserved"),
      );
      expect(capturedRequest.headers["x-opencode-directory"], equals("/repo"));
    });
  });

  group("Send body serialization", () {
    test("SendPromptBody omits variant when null", () {
      const body = SendPromptBody(
        messageID: null,
        parts: [PluginPromptPart.text(text: "Hello")],
        agent: null,
        variant: null,
        model: null,
        noReply: false,
        syntheticText: false,
      );

      expect(body.toJson().containsKey("variant"), isFalse);
      expect(body.toJson().containsKey("noReply"), isFalse);
    });

    test("SendPromptBody includes noReply when enabled", () {
      const body = SendPromptBody(
        messageID: null,
        parts: [PluginPromptPart.text(text: "Keep auth decisions")],
        agent: "build",
        variant: null,
        model: (providerID: "openai", modelID: "gpt-4.1"),
        noReply: true,
        syntheticText: false,
      );

      expect(body.toJson()["noReply"], isTrue);
    });

    test("SendCommandBody includes variant when provided", () {
      const body = SendCommandBody(
        messageID: null,
        command: "/review-work",
        arguments: "recent changes",
        agent: null,
        variant: "low",
        model: null,
      );

      expect(body.toJson()["variant"], equals("low"));
    });
  });

  group("OpenCodeApi.replyToPermission", () {
    test("sends POST to /permission/{requestId}/reply with reply body", () async {
      late http.BaseRequest capturedRequest;
      late String capturedBody;

      final mockClient = MockClient((request) async {
        capturedRequest = request;
        capturedBody = request.body;
        return http.Response("true", 200);
      });

      final api = OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: "test-pass",
          client: mockClient,
        ),
      );

      await api.replyToPermission(
        requestId: "perm-123",
        directory: "/repo",
        reply: .once,
      );

      expect(capturedRequest.method, equals("POST"));
      expect(
        capturedRequest.url.toString(),
        equals("http://localhost:1234/permission/perm-123/reply"),
      );
      expect(jsonDecode(capturedBody), equals({"reply": "once"}));
      expect(capturedRequest.headers["authorization"], isNotNull);
      expect(capturedRequest.headers["content-type"], equals("application/json"));
      expect(capturedRequest.headers["x-opencode-directory"], equals("/repo"));
    });

    test("throws OpenCodeApiException on server error", () async {
      final mockClient = MockClient((request) async {
        return http.Response("Internal Server Error", 500);
      });

      final api = OpenCodeApi(
        client: OpenCodeRawHttpClient(
          serverURL: "http://localhost:1234",
          password: "test-pass",
          client: mockClient,
        ),
      );

      expect(
        () => api.replyToPermission(
          requestId: "perm-123",
          directory: "/repo",
          reply: .once,
        ),
        throwsA(isA<OpenCodeApiException>()),
      );
    });
  });

  test("a refused question answer is reported by its route and status", () async {
    final log = StringBuffer();
    final level = Log.level;
    Log.level = LogLevel.debug;
    Log.sink = log.writeln;
    addTearDown(() {
      Log.level = level;
      Log.sink = null;
    });
    final api = OpenCodeApi(
      client: OpenCodeRawHttpClient(
        serverURL: "http://localhost:1234",
        password: "test-pass",
        client: MockClient((request) async => http.Response("refused: ${request.body}", 400)),
      ),
    );

    await expectLater(
      api.replyToQuestion(
        questionId: "question-1",
        directory: "/repo",
        body: const QuestionReplyBody(
          answers: [
            ["made-up value"],
          ],
        ),
      ),
      throwsA(
        isA<OpenCodeApiException>()
            .having((error) => error.statusCode, "status", 400)
            .having((error) => "$error", "text", contains("/question/question-1/reply"))
            .having((error) => "$error", "text", isNot(contains("made-up value"))),
      ),
    );
    expect("$log", allOf(contains("/question/question-1/reply"), isNot(contains("made-up value"))));
  });
}
