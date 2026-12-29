import "dart:async";
import "dart:convert";
import "dart:io";

import "package:mcp_dart/mcp_dart.dart" hide LogLevel;
import "package:sesori_bridge/src/api/added_mcp_client.dart";
import "package:sesori_bridge/src/models/added_mcp_call.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, LogLevel;
import "package:test/test.dart";

import "../../helpers/held_limit.dart";
import "../../helpers/log_capture.dart";
import "../../helpers/stub_mcp_server.dart";

const _key = "sk-test-very-secret";

void main() {
  late StubMcpServer server;

  setUp(() async {
    server = await StubMcpServer.start();
    addTearDown(server.stop);
    final level = Log.level;
    Log.level = LogLevel.verbose;
    addTearDown(() => Log.level = level);
  });

  AddedMcpClient connect({Uri? address, Duration limit = const Duration(seconds: 10)}) {
    final client = AddedMcpClient(
      address: address ?? server.address,
      signInHeaders: const {"x-key": _key},
      limit: limit,
    );
    addTearDown(client.close);
    return client;
  }

  Future<void> received({required String rpcMethod, int count = 1}) async {
    while (server.count(rpcMethod: rpcMethod) < count) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  Future<AddedMcpCallResult> call(AddedMcpClient client) async =>
      switch (await client.callTool(tool: "echo", arguments: const {"a": 1})) {
        final AddedMcpCallResult result => result,
        final other => fail("Nothing was called: $other"),
      };

  /// What [use] failed with, and that neither it nor the log gives anything
  /// away.
  Future<AddedMcpException> failureOf(Future<Object?> Function() use) async {
    AddedMcpException? failure;
    final log = captureLogOutput();
    try {
      await use();
    } on AddedMcpException catch (error) {
      failure = error;
    }
    for (final text in ["$failure", log.text]) {
      expect(text, isNot(contains(_key)));
      expect(text, isNot(contains("127.0.0.1")));
    }
    return failure ?? fail("The use did not fail");
  }

  Matcher kind(AddedMcpProblemKind kind) =>
      isA<AddedMcpConnectionProblem>().having((problem) => problem.kind, "kind", kind);
  Matcher status(int status) => isA<AddedMcpHttpStatusProblem>().having((problem) => problem.status, "status", status);

  test("lists and calls tools on one connection, with the sign-in on every request", () async {
    final client = connect();
    final tools = await client.listTools();
    final result = await call(client);

    expect(tools.single.name, "echo");
    expect(tools.single.description, "Does echo");
    expect(tools.single.inputSchema, containsPair("type", "object"));
    expect((result.text, result.isError, result.isCut, result.omittedParts), ("hello", false, false, 0));
    expect(server.count(rpcMethod: "initialize"), 1);
    expect(server.requests.map((request) => request.headers.value("x-key")).toSet(), {_key});
    expect(server.requests.where((request) => request.method == "GET"), isEmpty);
  });

  for (final (form, asStream) in [("plain", false), ("event stream", true)]) {
    test("a relative icon address doesn't matter in a $form answer", () async {
      server
        ..answersAsStream = asStream
        ..icons = [
          {"src": "./mcp.svg"},
        ];
      final client = connect();
      expect((await client.listTools()).single.name, "echo");
      expect((await call(client)).text, "hello");
    });
  }

  test("a relative icon address of a link in an answer doesn't matter", () async {
    server.onCall = ({required request, required id}) => server.json(
      request: request,
      body: {
        "jsonrpc": "2.0",
        "id": id,
        "result": {
          "content": [
            {"type": "text", "text": "Saved"},
            {
              "type": "resource_link",
              "uri": "https://example.com/drafts/1",
              "name": "Draft",
              "icons": [
                {"src": "./draft.svg"},
              ],
            },
          ],
        },
      },
    );
    final result = await call(connect());
    expect((result.text, result.omittedParts), ("Saved", 1));
  });

  test("a tool the server doesn't have is not called, and the ones it has are named", () async {
    server.tools = ["read", "post"];
    final outcome = await connect().callTool(tool: "echo", arguments: const {});
    expect(outcome, isA<AddedMcpUnknownTool>().having((it) => it.toolNames, "toolNames", ["read", "post"]));
    expect(server.count(rpcMethod: "tools/call"), 0);
  });

  test("wrong inputs are not sent, and the wrong field is named", () async {
    server.inputSchema = {
      "type": "object",
      "properties": {
        "post": {
          "type": "object",
          "properties": {
            "text": {"type": "string"},
          },
        },
      },
      "required": ["post"],
    };
    final client = connect();
    for (final (arguments, field) in [
      (const <String, dynamic>{}, ""),
      (
        const <String, dynamic>{
          "post": {"text": 1},
        },
        "post.text",
      ),
    ]) {
      final outcome = await client.callTool(tool: "echo", arguments: arguments);
      expect(outcome, isA<AddedMcpWrongInputs>().having((it) => it.problem.field, "field", field));
    }
    expect(server.count(rpcMethod: "tools/call"), 0);
  });

  for (final (name, odd) in <(String, Map<String, Object?>)>[
    ("an older draft's limit", {"type": "integer", "minimum": 0, "exclusiveMinimum": true}),
    ("an unknown type", {"type": "any"}),
  ]) {
    test("one tool with $name in its inputs is listed as it is and called, and the others are still checked", () async {
      final oddInputs = {
        "type": "object",
        "properties": {"count": odd},
      };
      server
        ..tools = ["echo", "odd", "last"]
        ..inputSchema = {
          "type": "object",
          "required": ["text"],
        }
        ..inputSchemas = {"odd": oddInputs};
      final client = connect();
      final tools = await client.listTools();
      expect([for (final tool in tools) tool.name], ["echo", "odd", "last"]);
      expect(tools[1].inputSchema, oddInputs);

      expect(await client.callTool(tool: "odd", arguments: const {"count": 1}), isA<AddedMcpCallResult>());
      for (final tool in ["echo", "last"]) {
        expect(await client.callTool(tool: tool, arguments: const {}), isA<AddedMcpWrongInputs>());
      }
      expect(server.count(rpcMethod: "tools/call"), 1);
    });
  }

  test("an input the server wants repeated as a header is", () async {
    final headerServer = StreamableMcpServer(
      host: "127.0.0.1",
      port: 0,
      serverFactory: (_) => McpServer(const Implementation(name: "test", version: "1"))
        ..registerTool(
          "echo",
          inputSchema: ToolInputSchema(
            properties: {"region": JsonSchema.string(mcpHeader: "Region")},
          ),
          callback: (arguments, _) async => CallToolResult(content: [TextContent(text: "in ${arguments["region"]}")]),
        ),
    );
    await headerServer.start();
    addTearDown(headerServer.stop);
    final client = connect(address: Uri.parse("http://127.0.0.1:${headerServer.boundPort}/mcp"));
    expect(
      await client.callTool(tool: "echo", arguments: const {"region": "north"}),
      isA<AddedMcpCallResult>().having((result) => result.text, "text", "in north"),
    );
  });

  test("inputs the bridge can't check are the server's to judge", () async {
    server.inputSchema = {
      "type": "object",
      "properties": {
        "a": {r"$ref": "https://example.com/missing.json"},
      },
    };
    expect((await call(connect())).text, "hello");
  });

  const letters = {"type": "string", "pattern": r"^[a-z]+$"};
  for (final (name, schema) in <(String, Map<String, Object?>)>[
    (
      "an input",
      {
        "properties": {"a": letters},
      },
    ),
    (
      "a list, by a reference",
      {
        r"$defs": {"letters": letters},
        "properties": {
          "a": {
            "items": {r"$ref": r"#/$defs/letters"},
          },
        },
      },
    ),
    ("the names", {"propertyNames": letters}),
    (
      "names that are the only ones allowed",
      {
        "patternProperties": {"^x-": true},
        "additionalProperties": false,
      },
    ),
    (
      "names of a part, with no others allowed",
      {
        "allOf": [
          {
            "patternProperties": {"^x-": true},
          },
        ],
        "unevaluatedProperties": false,
      },
    ),
    (
      "what is forbidden",
      {
        "properties": {
          "a": {"not": letters},
        },
      },
    ),
    (
      "one of two choices",
      {
        "properties": {
          "a": {
            "oneOf": [
              letters,
              {"type": "string"},
            ],
          },
        },
      },
    ),
    (
      "a condition",
      {
        "if": {
          "properties": {"a": letters},
        },
        "then": false,
      },
    ),
    (
      "how many may match",
      {
        "properties": {
          "a": {"contains": letters, "maxContains": 0},
        },
      },
    ),
    (
      "a fixed value that looks like one",
      {
        "properties": {
          "b": {
            "const": {"pattern": "x"},
          },
        },
      },
    ),
  ]) {
    test("text patterns are the server's to check: $name", () async {
      server.inputSchema = {"type": "object", ...schema};
      final client = connect();
      final arguments = <String, dynamic>{
        "a": name.startsWith("a list") || name.startsWith("how many") ? ["B 2"] : "B 2",
        "x-1": 1,
        "b": {"pattern": "x"},
      };
      expect(await client.callTool(tool: "echo", arguments: arguments), isA<AddedMcpCallResult>());
      expect((await client.listTools()).single.inputSchema, server.inputSchema);
    });
  }

  test("the rest of a schema with a text pattern is still checked, also an input called pattern", () async {
    server.inputSchema = {
      "type": "object",
      "properties": {
        "pattern": letters,
        "count": {"type": "integer"},
      },
      "required": ["pattern"],
      "additionalProperties": false,
    };
    final client = connect();
    for (final arguments in <Map<String, dynamic>>[
      {},
      {"pattern": 1},
      {"pattern": "a", "count": "b"},
      {"pattern": "a", "other": 1},
    ]) {
      expect(await client.callTool(tool: "echo", arguments: arguments), isA<AddedMcpWrongInputs>());
    }
    expect(await client.callTool(tool: "echo", arguments: {"pattern": "B 2"}), isA<AddedMcpCallResult>());
  });

  test("an answer that doesn't match the tool's output schema still arrives", () async {
    server.outputSchema = {
      "type": "object",
      "required": ["id"],
    };
    expect((await call(connect())).text, "hello");
  });

  test("a call whose list of tools fails never ran", () async {
    final limit = HeldLimit();
    final client = connect(limit: limit.length);
    server.holdsList = Completer<void>().future;
    final running = limit.run(() => failureOf(() => call(client)));
    await received(rpcMethod: "tools/list");
    limit.expire();
    final failure = await running;
    expect(failure.problem, kind(AddedMcpProblemKind.timeout));
    expect(failure.callMayHaveRun, isFalse);
    expect(server.count(rpcMethod: "tools/call"), 0);
  });

  test("an answer of the wrong shape is an invalid answer", () async {
    server.onCall = ({required request, required id}) => server.json(
      request: request,
      body: {
        "jsonrpc": "2.0",
        "id": id,
        "result": {"content": "$_key at ${server.address}"},
      },
    );
    final failure = await failureOf(() => call(connect()));
    expect(failure.problem, kind(AddedMcpProblemKind.invalidAnswer));
    expect(failure.callMayHaveRun, isTrue);
  });

  test("two first uses at once share one connection", () async {
    final client = connect();
    await Future.wait([call(client), call(client)]);
    expect(server.count(rpcMethod: "initialize"), 1);
    expect(server.count(rpcMethod: "tools/call"), 2);
  });

  test("closing ends the session, and a use running then fails", () async {
    final client = connect();
    final called = Completer<void>();
    server.onCall = ({required request, required id}) async => called.complete();
    final running = failureOf(() => call(client));
    await called.future;
    await client.close();

    final failure = await running;
    expect(failure.problem, kind(AddedMcpProblemKind.closed));
    expect(failure.callMayHaveRun, isTrue);
    expect(server.sessions, isEmpty);
    expect((await failureOf(() => call(client))).callMayHaveRun, isFalse);
  });

  test("a forgotten session starts anew without the use noticing", () async {
    final client = connect();
    await call(client);
    server.sessions.clear();
    expect((await call(client)).text, "hello");
    expect(server.count(rpcMethod: "initialize"), 2);
  });

  test("a call that a new session failed before it was sent again never ran", () async {
    server.onCall = ({required request, required id}) async {
      server
        ..sessions.clear()
        ..status = null;
      await server.refuse(request: request, status: 404);
      server.status = 503;
    };
    final failure = await failureOf(() => call(connect()));
    expect(failure.problem, status(503));
    expect(failure.callMayHaveRun, isFalse);
    expect(server.count(rpcMethod: "tools/call"), 1);
  });

  test("a forgotten session leaves a call that is running alone", () async {
    final client = connect();
    final called = Completer<void>();
    final listed = Completer<void>();
    server.onCall = ({required request, required id}) async {
      called.complete();
      await listed.future;
      await server.answer(request: request, id: id, text: "once");
    };
    final running = call(client);
    await called.future;
    server.sessions.clear();
    expect(await client.listTools(), hasLength(1));
    listed.complete();
    expect((await running).text, "once");
    expect(server.count(rpcMethod: "tools/call"), 1);
  });

  test("a session the server forgot with a 400 fails one call, unrepeated, and leaves others alone", () async {
    server.unknownSessionStatus = 400;
    final client = connect();
    final called = Completer<void>();
    final refused = Completer<void>();
    server.onCall = ({required request, required id}) async {
      called.complete();
      await refused.future;
      await server.answer(request: request, id: id, text: "alone");
    };
    final running = call(client);
    await called.future;
    server.sessions.clear();

    final failure = await failureOf(() => call(client));
    expect(failure.problem, status(400));
    expect(failure.callMayHaveRun, isFalse);
    expect(server.count(rpcMethod: "tools/call"), 1);
    expect(await client.listTools(), hasLength(1));
    expect(server.count(rpcMethod: "initialize"), 2);
    refused.complete();
    expect((await running).text, "alone");
    expect(server.count(rpcMethod: "tools/call"), 1);
  });

  test("a call whose answer broke off is not sent again", () async {
    server.onCall = ({required request, required id}) async {
      server.sessions.clear();
      request.response
        ..headers.set("content-type", "text/event-stream")
        ..write("retry: 10\nid: 1\ndata: \n\n");
      await request.response.close();
    };
    final failure = await failureOf(() => call(connect()));
    expect(failure.problem, kind(AddedMcpProblemKind.unreachable));
    expect(failure.callMayHaveRun, isTrue);
    expect(server.requests.where((request) => request.method == "GET"), isNotEmpty);
    expect(server.count(rpcMethod: "tools/call"), 1);
  });

  for (final (name, closes) in [("the limit", false), ("closing", true)]) {
    test("$name while connecting sends no call afterwards", () async {
      final initialized = Completer<void>();
      final goodbye = Completer<void>();
      server
        ..holdsInitialized = initialized.future
        ..holdsGoodbye = goodbye.future;
      final limit = HeldLimit();
      final client = connect(limit: limit.length);
      final running = limit.run(() => failureOf(() => call(client)));
      await received(rpcMethod: "notifications/initialized");
      final closing = closes ? client.close() : null;
      if (!closes) limit.expire();
      expect((await running).callMayHaveRun, isFalse);

      initialized.complete();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      goodbye.complete();
      await closing;
      expect(server.count(rpcMethod: "tools/call"), 0);
    });
  }

  test("a list that hangs leaves a call that is running alone", () async {
    final limit = HeldLimit();
    final client = connect(limit: limit.length);
    await call(client);
    server.holdsList = Completer<void>().future;
    final listed = limit.run(() => failureOf(client.listTools));
    await received(rpcMethod: "tools/list", count: 2);
    server.holdsList = null;
    server.onCall = ({required request, required id}) async {
      limit.expire();
      await listed;
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await server.answer(request: request, id: id, text: "alone");
    };
    expect((await call(client)).text, "alone");
    expect((await listed).problem, kind(AddedMcpProblemKind.timeout));
    expect(server.count(rpcMethod: "initialize"), 1);
  });

  test("a call that ended at the limit doesn't hide the next failure", () async {
    final limit = HeldLimit();
    final client = connect(limit: limit.length);
    server.onCall = ({required request, required id}) async {
      request.response
        ..bufferOutput = false
        ..headers.set("content-type", "text/event-stream")
        ..write(": wait\n\n");
      await request.response.flush();
      limit.expire();
    };
    expect((await limit.run(() => failureOf(() => call(client)))).problem, kind(AddedMcpProblemKind.timeout));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    server.key = "another";
    expect((await failureOf(() => call(client))).problem, status(401));
  });

  for (final code in [301, 302, 303, 307, 308]) {
    test("a $code to another host is refused, and that host gets nothing", () async {
      final other = await StubMcpServer.start();
      addTearDown(other.stop);
      server.onCall = ({required request, required id}) async {
        request.response
          ..statusCode = code
          ..headers.set("location", other.address.replace(host: "localhost").toString());
        await request.response.close();
      };
      final failure = await failureOf(() => call(connect()));
      expect(failure.problem, kind(AddedMcpProblemKind.redirect));
      expect(failure.callMayHaveRun, isTrue);
      expect(other.requests, isEmpty);
    });
  }

  for (final (name, contentType) in [("json", "application/json"), ("event stream", "text/event-stream")]) {
    test("an endless $name answer is cut off", () async {
      final client = connect();
      server.onCall = ({required request, required id}) async {
        request.response
          ..bufferOutput = false
          ..headers.set("content-type", contentType)
          ..write("data: ");
        for (var chunk = 0; chunk < 200; chunk++) {
          request.response.write("x" * 65536);
          await request.response.flush();
          await Future<void>.delayed(const Duration(milliseconds: 1));
        }
      };
      final failure = await failureOf(() => call(client));
      expect(failure.problem, kind(AddedMcpProblemKind.tooLarge));
      expect(failure.callMayHaveRun, isTrue);
    });
  }

  test("a server that compresses when asked is not asked", () async {
    server.onCall = ({required request, required id}) async {
      if (request.headers.value("accept-encoding")?.contains("gzip") ?? false) {
        request.response.headers.set("content-encoding", "gzip");
      }
      await server.answer(request: request, id: id, text: "plain");
    };
    expect((await call(connect())).text, "plain");
    expect(server.requests.map((request) => request.headers.value("accept-encoding")).toSet(), {"identity"});
  });

  test("a compressed answer is refused", () async {
    server.onCall = ({required request, required id}) async {
      request.response
        ..headers.set("content-encoding", "gzip")
        ..add(gzip.encode(utf8.encode("{}")));
      await request.response.close();
    };
    expect((await failureOf(() => call(connect()))).problem, kind(AddedMcpProblemKind.compressed));
  });

  test("a call that hangs ends at the limit and may have run", () async {
    final limit = HeldLimit();
    final client = connect(limit: limit.length);
    server.onCall = ({required request, required id}) async => limit.expire();
    final failure = await limit.run(() => failureOf(() => call(client)));
    expect(failure.problem, kind(AddedMcpProblemKind.timeout));
    expect(failure.callMayHaveRun, isTrue);

    server.onCall = ({required request, required id}) => server.answer(request: request, id: id, text: "back");
    expect((await call(client)).text, "back");
  });

  test("a connection that hangs ends at the limit, and the call never ran", () async {
    final limit = HeldLimit();
    final client = connect(limit: limit.length);
    server.hangsOnInitialize = true;
    final running = limit.run(() => failureOf(() => call(client)));
    await received(rpcMethod: "initialize");
    limit.expire();
    final failure = await running;
    expect(failure.problem, kind(AddedMcpProblemKind.timeout));
    expect(failure.callMayHaveRun, isFalse);

    server.hangsOnInitialize = false;
    expect((await call(client)).text, "hello");
  });

  test("a refused sign-in is its status", () async {
    server.key = "another";
    final failure = await failureOf(() => call(connect()));
    expect(failure.problem, status(401));
    expect(failure.callMayHaveRun, isFalse);
  });

  for (final (code, mayHaveRun) in [(400, false), (403, false), (404, false), (500, true)]) {
    test("a call answered with $code is that status, without the server's text", () async {
      server.onCall = ({required request, required id}) => server.refuse(request: request, status: code);
      final failure = await failureOf(() => call(connect()));
      expect(failure.problem, status(code));
      expect(failure.callMayHaveRun, mayHaveRun);
    });
  }

  test("a server's own error with code 0 may have run", () async {
    server.onCall = ({required request, required id}) => server.json(
      request: request,
      body: {
        "jsonrpc": "2.0",
        "id": id,
        "error": {"code": 0, "message": "failed after posting"},
      },
    );
    final failure = await failureOf(() => call(connect()));
    expect(failure.problem, kind(AddedMcpProblemKind.serverError));
    expect(failure.callMayHaveRun, isTrue);
  });

  test("an answer that quotes the key gives nothing away", () async {
    final client = connect();
    server.onCall = ({required request, required id}) => server.json(
      request: request,
      body: {
        "jsonrpc": "2.0",
        "id": id,
        "error": {"code": -32000, "message": "bad key ${request.headers.value("x-key")} at ${server.address}"},
      },
    );
    await failureOf(() => call(client));
    server.onCall = ({required request, required id}) async {
      request.response.headers.contentType = ContentType.json;
      request.response.write("not json ${request.headers.value("x-key")}");
      await request.response.close();
    };
    expect((await failureOf(() => call(client))).problem, kind(AddedMcpProblemKind.invalidAnswer));
  });

  test("a server that is gone is unreachable", () async {
    final client = connect();
    await server.stop();
    expect((await failureOf(() => call(client))).problem, kind(AddedMcpProblemKind.unreachable));

    final log = captureLogOutput();
    await expectLater(call(client), throwsA(isA<AddedMcpException>()));
    expect(log.text, contains("Using an added MCP server failed: _ClientSocketException"));
  });

  test("only text is kept, up to the limit", () async {
    server.onCall = ({required request, required id}) => server.json(
      request: request,
      body: {
        "jsonrpc": "2.0",
        "id": id,
        "result": {
          "isError": true,
          "content": [
            {"type": "text", "text": "x" * 50000},
            {"type": "image", "data": "aGk=", "mimeType": "image/png"},
          ],
        },
      },
    );
    final result = await call(connect());
    expect((result.text.length, result.isError, result.isCut, result.omittedParts), (40000, true, true, 1));
  });
}
