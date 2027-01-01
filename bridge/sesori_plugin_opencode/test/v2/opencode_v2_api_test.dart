import "dart:convert";

import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:opencode_plugin/src/open_code_raw_http_client.dart";
import "package:opencode_plugin/src/v2/api/opencode_v2_api.dart";
import "package:opencode_plugin/src/v2/models/openapi/form_answer.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/form_reply.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/location_public_ref.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/model_ref.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/permission_reply.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_message_assistant.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_message_compaction_running.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_message_user.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/worktree_remove_input.g.dart";
import "package:opencode_plugin/src/v2/models/v2_decode_exception.dart";
import "package:opencode_plugin/src/v2/models/v2_message_filter.dart";
import "package:opencode_plugin/src/v2/models/v2_request_bodies.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/v2_fixtures.dart";

OpenCodeV2Api makeApi({required Future<http.Response> Function(http.Request) handler}) {
  final client = MockClient(handler);
  addTearDown(client.close);
  return OpenCodeV2Api(
    client: OpenCodeRawHttpClient(serverURL: "http://localhost:4096", password: "fixture", client: client),
    defaultDirectory: "/scratch",
  );
}

void main() {
  test("reads direct location responses with shared authentication", () async {
    final api = makeApi(
      handler: (request) async {
        expect(request.headers["Authorization"], "Basic ${base64.encode(utf8.encode("opencode:fixture"))}");
        final body = switch (request.url.path) {
          "/api/location" => v2LocationFixture,
          "/api/debug/location" => [
            <String, String>{"directory": "/fixture/project"},
          ],
          _ => throw StateError("Unexpected test route"),
        };
        expect(
          request.url.queryParameters,
          request.url.path == "/api/location" ? {"location[directory]": "/fixture/project"} : isEmpty,
        );
        return http.Response(jsonEncode(body), 200);
      },
    );
    expect((await api.getLocation(directory: "/fixture/project")).project.id, "project-fixture");
    expect((await api.listLoadedLocations()).single.directory, "/fixture/project");
  });

  test("sends no location on folder-less requests to an attached server", () async {
    final client = MockClient((request) async {
      expect(request.url.path, "/api/project");
      expect(request.url.queryParameters, isEmpty);
      return http.Response("[]", 200);
    });
    addTearDown(client.close);
    final api = OpenCodeV2Api(
      client: OpenCodeRawHttpClient(serverURL: "http://localhost:4096", password: "fixture", client: client),
      defaultDirectory: null,
    );

    expect(await api.listProjects(), isEmpty);
  });

  test("follows session cursors while retaining filters and ordering", () async {
    var calls = 0;
    final api = makeApi(
      handler: (request) async {
        calls++;
        expect(request.url.path, "/api/session");
        expect(request.url.queryParameters["directory"], "/fixture/project");
        expect(request.url.queryParameters["parentID"], "parent-fixture");
        expect(request.url.queryParameters["location[directory]"], "/scratch");
        expect(request.url.queryParameters["order"], calls == 1 ? "asc" : null);
        expect(request.url.queryParameters["cursor"], calls == 1 ? null : "cursor-2");
        return http.Response(
          jsonEncode(<String, dynamic>{
            "data": <Object>[
              <String, dynamic>{...v2SessionFixture, "id": "session-$calls"},
            ],
            "cursor": <String, dynamic>{"next": calls == 1 ? "cursor-2" : null},
          }),
          200,
        );
      },
    );
    final sessions = await api.listSessions(directory: "/fixture/project", parentId: "parent-fixture");
    expect(sessions.map((session) => session.id), <String>["session-1", "session-2"]);
    expect(calls, 2);
  });

  test("stops paging every session once the import is cancelled", () async {
    final cancellation = _Cancellation();
    var calls = 0;
    final api = makeApi(
      handler: (request) async {
        calls++;
        expect(request.url.queryParameters.containsKey("parentID"), isFalse);
        expect(request.url.queryParameters["location[directory]"], "/scratch");
        cancellation.isCancelled = true;
        return http.Response(
          jsonEncode(<String, dynamic>{
            "data": <Object>[
              <String, dynamic>{...v2SessionFixture, "id": "session-$calls"},
            ],
            "cursor": <String, dynamic>{"next": "cursor-${calls + 1}"},
          }),
          200,
        );
      },
    );

    await expectLater(
      api.listAllSessions(cancellation: cancellation),
      throwsA(isA<PluginStartAbortedException>()),
    );
    expect(calls, 1);
  });

  for (final projectId in const <String?>["project-fixture", null]) {
    test("pages roots for ${projectId ?? "all projects"} without a directory filter", () async {
      var calls = 0;
      final api = makeApi(
        handler: (request) async {
          calls++;
          expect(request.url.queryParameters["project"], projectId);
          expect(request.url.queryParameters.containsKey("directory"), isFalse);
          expect(request.url.queryParameters["parentID"], "null");
          expect(request.url.queryParameters["location[directory]"], "/scratch");
          expect(request.url.queryParameters["order"], calls == 1 ? "asc" : null);
          expect(request.url.queryParameters["cursor"], calls == 1 ? null : "next");
          return http.Response(
            jsonEncode(<String, dynamic>{
              "data": <Object>[v2SessionFixture],
              "cursor": <String, dynamic>{"next": calls == 1 ? "next" : null},
            }),
            200,
          );
        },
      );
      expect(await api.listRootSessions(projectId: projectId), hasLength(2));
    });
  }

  test("follows message cursors and decodes message variants", () async {
    var calls = 0;
    final api = makeApi(
      handler: (request) async {
        calls++;
        expect(request.url.path, "/api/session/session-fixture/message");
        expect(request.url.queryParameters["cursor"], calls == 1 ? null : "next");
        expect(request.url.queryParameters["order"], calls == 1 ? "asc" : null);
        return http.Response(
          jsonEncode(<String, dynamic>{
            "data": <Object>[
              <String, dynamic>{
                "id": "message-$calls",
                "type": "user",
                "text": "fixture",
                "time": <String, int>{"created": calls},
              },
            ],
            "cursor": <String, dynamic>{"next": calls == 1 ? "next" : null},
          }),
          200,
        );
      },
    );
    final messages = await api.listMessages(sessionId: "session-fixture");
    expect(messages.cast<SessionMessageUser>().map((message) => message.id), <String>["message-1", "message-2"]);
    expect(calls, 2);
  });

  test("reads a single projected message by its encoded identity", () async {
    final api = makeApi(
      handler: (request) async {
        expect(request.url.pathSegments, ["api", "session", "s", "message", "msg/fixture"]);
        return http.Response(
          jsonEncode(const <String, dynamic>{
            "data": <String, dynamic>{
              "id": "msg/fixture",
              "type": "user",
              "text": "Fixture",
              "time": <String, int>{"created": 1},
            },
          }),
          200,
        );
      },
    );
    expect(
      await api.getMessage(sessionId: "s", messageId: "msg/fixture"),
      isA<SessionMessageUser>().having((message) => message.id, "id", "msg/fixture"),
    );
  });

  test("a missing projected message is absent at the API boundary", () async {
    final api = makeApi(handler: (_) async => http.Response("Fixture not found", 404));
    expect(await api.getMessage(sessionId: "s", messageId: "m"), isNull);
  });

  test("single-message lookup propagates other HTTP failures", () async {
    final api = makeApi(handler: (_) async => http.Response("Fixture failure", 500));
    await expectLater(
      api.getMessage(sessionId: "s", messageId: "m"),
      throwsA(
        isA<PluginOperationException>()
            .having((error) => error.statusCode, "statusCode", 500)
            .having((error) => error.cause, "cause", isA<OpenCodeApiException>())
            .having((error) => error.toString(), "presentation", isNot(contains("Fixture failure"))),
      ),
    );
  });

  test("connection failures retain their cause without reflecting transport details", () async {
    final cause = http.ClientException(
      "socket fixture diagnostics",
      Uri.parse("http://localhost/api/location?scope=fixture"),
    );
    final api = makeApi(handler: (_) async => throw cause);
    await expectLater(
      api.getLocation(directory: "/fixture/project"),
      throwsA(
        isA<PluginOperationException>()
            .having((error) => error.operation, "operation", "/api/location")
            .having((error) => error.statusCode, "status defaults to upstream 502", isNull)
            .having((error) => error.cause, "cause", same(cause))
            .having((error) => error.toString(), "presentation", "OpenCode v2 request failed: /api/location"),
      ),
    );
  });

  for (final filter in V2MessageFilter.values) {
    test("reads the latest ${filter.name} without loading unrelated history", () async {
      final api = makeApi(
        handler: (request) async {
          expect(request.url.queryParameters, {"type": filter.name, "order": "desc", "limit": "1"});
          return http.Response(
            jsonEncode(<String, dynamic>{
              "data": <Object>[
                <String, dynamic>{
                  "id": "msg-fixture",
                  "type": filter.name,
                  "time": <String, int>{"created": 1},
                  if (filter == V2MessageFilter.assistant) ...<String, dynamic>{
                    "agent": "build",
                    "model": <String, dynamic>{"id": "m", "providerID": "p"},
                    "content": <Object>[],
                  } else ...<String, dynamic>{"status": "running", "reason": "manual", "summary": "", "recent": ""},
                },
              ],
              "cursor": <String, dynamic>{},
            }),
            200,
          );
        },
      );
      expect(await api.getLatestMessage(sessionId: "s", filter: filter), switch (filter) {
        V2MessageFilter.assistant => isA<SessionMessageAssistant>(),
        V2MessageFilter.compaction => isA<SessionMessageCompactionRunning>(),
      });
    });
  }

  test("an empty filtered page is genuinely absent", () async {
    final api = makeApi(handler: (_) async => http.Response('{"data":[],"cursor":{}}', 200));
    expect(await api.getLatestMessage(sessionId: "s", filter: V2MessageFilter.compaction), isNull);
  });

  test("decodes data envelopes, active maps and nullable defaults", () async {
    final api = makeApi(
      handler: (request) async {
        final Object? data = switch (request.url.path) {
          "/api/session/active" => <String, dynamic>{
            "session-fixture": <String, dynamic>{"type": "running"},
          },
          "/api/session/session-fixture" => v2SessionFixture,
          "/api/model/default" => null,
          _ => throw StateError("Unexpected test route"),
        };
        return http.Response(jsonEncode(<String, dynamic>{"location": v2LocationFixture, "data": data}), 200);
      },
    );
    expect((await api.getActiveSessions()).keys, <String>["session-fixture"]);
    expect((await api.getSession(sessionId: "session-fixture")).id, "session-fixture");
    expect(await api.getDefaultModel(directory: "/fixture/project"), isNull);
  });

  test("a folder counts as loaded once it lists a plugin, even one that failed without an id", () async {
    for (final (plugins, listed) in [
      (<Object>[], false),
      (
        <Object>[
          {
            "source": {"type": "local"},
            "state": {"status": "failed", "error": "Fixture"},
          },
        ],
        true,
      ),
    ]) {
      final api = makeApi(
        handler: (request) async {
          expect(request.url.path, "/api/plugin");
          expect(request.url.queryParameters, <String, String>{"location[directory]": "/fixture/project"});
          return http.Response(jsonEncode(<String, dynamic>{"location": v2LocationFixture, "data": plugins}), 200);
        },
      );
      expect(await api.listsPlugins(directory: "/fixture/project"), listed);
    }
  });

  for (final entry in <({String path, Future<Object> Function(OpenCodeV2Api) invoke})>[
    (path: "/api/agent", invoke: (api) => api.listAgents(directory: "/fixture/project")),
    (path: "/api/model", invoke: (api) => api.listModels(directory: "/fixture/project")),
    (path: "/api/provider", invoke: (api) => api.listProviders(directory: "/fixture/project")),
    (path: "/api/command", invoke: (api) => api.listCommands(directory: "/fixture/project")),
    (path: "/api/skill", invoke: (api) => api.listSkills(directory: "/fixture/project")),
    (path: "/api/permission/request", invoke: (api) => api.listPermissions(directory: "/fixture/project")),
    (path: "/api/form", invoke: (api) => api.listForms(directory: "/fixture/project")),
  ]) {
    test("reads location-scoped ${entry.path}", () async {
      final api = makeApi(
        handler: (request) async {
          expect(request.url.path, entry.path);
          expect(request.url.queryParameters, <String, String>{"location[directory]": "/fixture/project"});
          return http.Response(jsonEncode(<String, dynamic>{"location": v2LocationFixture, "data": <Object>[]}), 200);
        },
      );
      expect(await entry.invoke(api), isEmpty);
    });
  }

  test("global command warmup names the default folder, never the server's own", () async {
    final api = makeApi(
      handler: (request) async {
        expect(request.url.path, "/api/command");
        expect(request.url.queryParameters, <String, String>{"location[directory]": "/scratch"});
        return http.Response('{"data":[]}', 200);
      },
    );
    expect(await api.listCommands(directory: null), isEmpty);
  });

  test("writes typed creation bodies and unwraps the result", () async {
    final api = makeApi(
      handler: (request) async {
        expect(request.method, "POST");
        expect(request.url.path, "/api/session");
        expect(jsonDecode(request.body), <String, dynamic>{
          "location": <String, dynamic>{"directory": "/fixture/project"},
        });
        return http.Response(
          jsonEncode(<String, dynamic>{"location": v2LocationFixture, "data": v2SessionFixture}),
          200,
        );
      },
    );
    expect(
      (await api.createSession(
        body: const V2CreateSessionBody(
          location: LocationPublicRef(directory: "/fixture/project"),
          title: null,
          agent: null,
          model: null,
        ),
      )).id,
      "session-fixture",
    );
  });

  test("mutation routes serialize typed bodies and preserve status errors", () async {
    final requests = <http.Request>[];
    final api = makeApi(
      handler: (request) async {
        requests.add(request);
        return request.url.path.endsWith("/interrupt")
            ? http.Response('{"interrupted":true}', 200)
            : http.Response("", 204);
      },
    );
    await api.renameSession(
      sessionId: "s",
      body: const V2RenameSessionBody(title: "Fixture"),
    );
    await api.switchAgent(
      sessionId: "s",
      body: const V2SwitchAgentBody(agent: "build"),
    );
    await api.switchModel(
      sessionId: "s",
      body: const V2SwitchModelBody(
        model: ModelRef(providerID: "fixture", id: "model", variant: null),
      ),
    );
    await api.command(
      sessionId: "s",
      body: const V2CommandBody(name: "fixture", text: "args", files: null, agents: null, skills: null, delivery: null),
    );
    await api.replyPermission(
      sessionId: "s",
      requestId: "p",
      body: const V2PermissionReplyBody(decision: PermissionReply.once, message: null),
    );
    await api.replyForm(
      sessionId: "s",
      formId: "f",
      directory: null,
      body: FormReply(answer: FormAnswer.fromJson(const <String, dynamic>{"choice": "yes"})),
    );
    await api.cancelForm(sessionId: "s", formId: "f", directory: null);
    await api.removeWorktree(
      body: const WorktreeRemoveInput(projectID: "p", directory: "/fixture/tree", force: false),
    );
    expect((await api.interrupt(sessionId: "s", resume: false)).interrupted, isTrue);
    await api.deleteSession(sessionId: "s");
    expect(requests.map((request) => "${request.method} ${request.url.path}"), <String>[
      "PATCH /api/session/s",
      "POST /api/session/s/agent",
      "POST /api/session/s/model",
      "POST /api/session/s/command",
      "POST /api/session/s/permission/p/reply",
      "POST /api/session/s/form/f/reply",
      "DELETE /api/session/s/form/f",
      "DELETE /api/worktree",
      "POST /api/session/s/interrupt",
      "DELETE /api/session/s",
    ]);
    expect(jsonDecode(requests[4].body), <String, dynamic>{"decision": "once"});
    expect(jsonDecode(requests[5].body), <String, dynamic>{
      "answer": <String, dynamic>{"choice": "yes"},
    });
    expect(requests[8].url.queryParameters, <String, String>{"resume": "false"});
  });

  test("reads direct project responses", () async {
    const project = <String, dynamic>{
      "id": "project-fixture",
      "canonical": "/fixture/project",
      "time": <String, int>{"created": 1, "updated": 1, "active": 1},
      "sandboxes": <Object>[],
    };
    final api = makeApi(
      handler: (request) async {
        expect(request.url.path, "/api/project");
        expect(request.url.queryParameters, <String, String>{"location[directory]": "/scratch"});
        return http.Response(jsonEncode(<Object>[project]), 200);
      },
    );
    expect((await api.listProjects()).single.id, "project-fixture");
  });

  test("decodes prompt, synthetic and compaction inbox acknowledgements", () async {
    final api = makeApi(
      handler: (request) async {
        final operation = request.url.path.split("/").last;
        expect(request.method, "POST");
        expect(request.url.path, "/api/session/s/$operation");
        expect(
          jsonDecode(request.body),
          operation == "compact" ? <String, dynamic>{} : <String, dynamic>{"text": "fixture"},
        );
        return http.Response(
          jsonEncode(<String, dynamic>{
            "data": <String, dynamic>{
              "id": "inbox-$operation",
              "sessionID": "s",
              "time": <String, int>{"created": 1},
              "type": operation == "prompt"
                  ? "user"
                  : operation == "compact"
                  ? "compaction"
                  : "synthetic",
              "delivery": "queue",
              "payload": operation == "compact" ? <Object?>[null] : <String, dynamic>{"text": "fixture"},
            },
          }),
          200,
        );
      },
    );
    expect(
      (await api.prompt(
        sessionId: "s",
        body: const V2PromptBody(
          id: null,
          text: "fixture",
          files: null,
          agents: null,
          skills: null,
          delivery: null,
          resume: null,
        ),
      )).payload.text,
      "fixture",
    );
    expect(
      (await api.synthetic(
        sessionId: "s",
        body: const V2SyntheticBody(
          id: null,
          text: "fixture",
          description: null,
          delivery: null,
          resume: null,
        ),
      )).payload.text,
      "fixture",
    );
    expect(
      (await api.compact(sessionId: "s", body: const V2CompactBody(id: null, delivery: null))).payload,
      <Object?>[null],
    );
  });

  test("retains decode causes without presenting response payloads", () async {
    final api = makeApi(handler: (_) async => http.Response("private prompt fixture", 200));
    await expectLater(
      api.getLocation(directory: "/fixture/project"),
      throwsA(
        isA<V2DecodeException>()
            .having((error) => error.innerError, "cause", isA<FormatException>())
            .having((error) => error.toString(), "presentation", isNot(contains("private prompt fixture"))),
      ),
    );
    final failed = makeApi(handler: (_) async => http.Response("backend unavailable", 503));
    await expectLater(
      failed.getLocation(directory: "/fixture/project"),
      throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "status", 503)),
    );
  });

  test("a refused form answer is logged by its route and status", () async {
    final log = StringBuffer();
    Log.sink = log.writeln;
    addTearDown(() => Log.sink = null);
    final api = makeApi(handler: (request) async => http.Response("refused: ${request.body}", 400));
    await expectLater(
      api.replyForm(
        sessionId: "s",
        formId: "f",
        directory: null,
        body: FormReply(answer: FormAnswer.fromJson(const <String, dynamic>{"name": "made-up value"})),
      ),
      throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "status", 400)),
    );
    expect(
      "$log",
      allOf(contains("/api/session/s/form/f/reply"), contains("400"), isNot(contains("made-up value"))),
    );
  });
}

class _Cancellation() implements PluginCatalogCancellationSignal {
  @override
  bool isCancelled = false;
}
