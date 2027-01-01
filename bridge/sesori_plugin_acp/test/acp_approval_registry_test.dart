import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  group("AcpApprovalRegistry", () {
    late StreamController<AcpServerRequest> requests;
    late List<BridgeSseEvent> emitted;
    late List<(Object, Object?)> responds;
    late List<(Object, int, String)> errors;
    late AcpApprovalRegistry registry;

    setUp(() {
      requests = StreamController<AcpServerRequest>.broadcast();
      emitted = [];
      responds = [];
      errors = [];
      registry = AcpApprovalRegistry(
        emit: emitted.add,
        respond: (id, result) => responds.add((id, result)),
        respondError: (id, code, message) => errors.add((id, code, message)),
        idGenerator: null,
        activeSessionResolver: null,
      );
      registry.attach(stream: requests.stream);
    });

    tearDown(() async {
      await registry.dispose();
      await requests.close();
    });

    Future<void> pump() => Future<void>.delayed(Duration.zero);

    AcpServerRequest permission() => const AcpServerRequest(
      id: 7,
      method: "session/request_permission",
      params: {
        "sessionId": "s1",
        "toolCall": {"toolCallId": "tc-1", "title": "Run rm", "kind": "execute"},
        "options": [
          {"optionId": "opt-allow-once", "name": "Allow", "kind": "allow_once"},
          {"optionId": "opt-allow-always", "name": "Always", "kind": "allow_always"},
          {"optionId": "opt-reject", "name": "Reject", "kind": "reject_once"},
        ],
      },
    );

    test("permission request surfaces as BridgeSsePermissionAsked", () async {
      requests.add(permission());
      await pump();
      final asked = emitted.single as BridgeSsePermissionAsked;
      expect(asked.sessionID, "s1");
      expect(asked.tool, "execute");
      expect(asked.description, "    Run rm");
      expect(asked.requestID, isNotEmpty);
      expect(asked.allowAlways, isTrue);
    });

    test("an approval says in full what it is for", () async {
      List<Map<String, String>> at(List<String> paths) => [
        for (final path in paths) {"path": path},
      ];
      for (final (toolCall, lines) in [
        (
          {
            "title": "Edit file",
            "kind": "edit",
            "locations": at(["/w/a.txt", "/w/a.txt", "/w/b\nc"]),
          },
          [
            "Edit file",
            "/w/a.txt",
            "/w/b",
            "  c",
          ],
        ),
        (
          {
            "title": "Edit `/w/a.txt`",
            "kind": "edit",
            "locations": at(["/w/a.txt"]),
          },
          ["Edit `/w/a.txt`"],
        ),
        (
          {
            "title": "Edit /w/a.txt.bak",
            "kind": "edit",
            "locations": at(["/w/a.txt"]),
          },
          [
            "Edit /w/a.txt.bak",
            "/w/a.txt",
          ],
        ),
        (
          {
            "title": "Edit a.txt",
            "locations": at([]),
            "content": [
              {"type": "diff", "path": "/w/a.txt"},
            ],
          },
          [
            "Edit a.txt",
            "/w/a.txt",
          ],
        ),
        (
          {
            "title": "Edit",
            "locations": at(["/w/a"]),
            "content": [
              {"type": "diff", "path": "/w/b"},
            ],
          },
          ["Edit", "/w/a", "/w/b"],
        ),
        // As Hermes 1.1.2 sends an edit: the whole file, before and after.
        (
          {
            "title": "Approve edit: /w/a.txt",
            "kind": "edit",
            "content": [
              {"type": "diff", "path": "/w/a.txt", "oldText": "a\n*b*\nc\n", "newText": "a\n+B\nc\n"},
            ],
          },
          ["Approve edit: /w/a.txt", "  a", "- *b*", "+ +B", "  c"],
        ),
        (
          {
            "title": "Edit",
            "kind": "edit",
            "content": [
              {"type": "diff", "path": "/w/a", "oldText": "a", "newText": "b"},
              {"type": "diff", "path": "/w/b", "oldText": "c", "newText": "d"},
              {"type": "diff", "path": "/w/new", "oldText": null, "newText": "e"},
            ],
          },
          ["Edit", "/w/a", "/w/b", "/w/new", "/w/a", "- a", "+ b", "/w/b", "- c", "+ d"],
        ),
        (
          {
            "title": "Edit",
            "kind": "edit",
            "content": [
              {"type": "diff", "path": "/w/a", "oldText": "a", "newText": "b"},
              {"type": "diff", "path": "/w/new", "oldText": null, "newText": "e"},
            ],
          },
          ["Edit", "/w/a", "/w/new", "/w/a", "- a", "+ b"],
        ),
        (
          {
            "title": "npm test",
            "kind": "execute",
            "locations": at(["/w"]),
          },
          ["npm test"],
        ),
        (
          {
            "title": "Edit /w/a\n/w/b",
            "kind": "edit",
            "locations": at(["/w/a\n/w/b"]),
          },
          ["Edit /w/a", "  /w/b"],
        ),
        ({"title": "cd /w\nls", "kind": "execute"}, ["cd /w", "ls"]),
        (
          {
            "title": "cd /w && ec",
            "kind": "execute",
            "rawInput": {"command": "cd /w && echo *a*\nrm b"},
          },
          ["cd /w && echo *a*", "rm b"],
        ),
        (
          {
            "title": "Execute `npm test`",
            "kind": "execute",
            "rawInput": {"command": "npm test"},
          },
          ["Execute `npm test`"],
        ),
        (
          {
            "toolCallId": "call_1",
            "locations": at(["/w/a"]),
          },
          ["/w/a"],
        ),
        (
          {
            "title": "delete_note",
            "kind": "other",
            "rawInput": {"note": "a\nid: b", "count": 2, "api_token": "made-up"},
          },
          ["delete_note", "note: a", "  id: b", "count: 2", "api_token: [REDACTED]"],
        ),
        (
          {
            "title": "Edit",
            "kind": "edit",
            "rawInput": {"mode": "x"},
          },
          ["Edit"],
        ),
        (
          {
            "title": "Think",
            "locations": "none",
            "content": [
              1,
              {"type": "content"},
            ],
          },
          ["Think"],
        ),
      ]) {
        emitted.clear();
        requests.add(
          AcpServerRequest(
            id: 7,
            method: "session/request_permission",
            params: {"sessionId": "s1", "toolCall": toolCall, "options": const <Object>[]},
          ),
        );
        await pump();
        expect(
          emitted.whereType<BridgeSsePermissionAsked>().single.description,
          [
            for (final line in lines) "    $line",
          ].join("\n"),
        );
      }
    });

    test("the approval of a huge edit stays small and says what it leaves out", () async {
      String longLines(String start, {required int count}) =>
          [for (var i = 0; i < count; i++) "$start $i ".padRight(1000, "x")].join("\n");
      for (final (paths, linesPerFile, allPathsFit) in [
        ([for (var i = 0; i < 30; i++) "/w/file_$i.dart"], 300, true),
        // So many files need only a few lines each, or the test itself gets slow.
        ([for (var i = 0; i < 3000; i++) "/w/file_$i.dart"], 3, false),
        ([for (var i = 0; i < 30; i++) "/w/$i/${"d" * 5000}"], 300, false),
      ]) {
        emitted.clear();
        requests.add(
          AcpServerRequest(
            id: 7,
            method: "session/request_permission",
            params: {
              "sessionId": "s1",
              "toolCall": {
                "title": "Edit",
                "kind": "edit",
                "content": [
                  for (final (index, path) in paths.indexed)
                    {
                      "type": "diff",
                      "path": path,
                      "oldText": index == 1 ? "old" * 1000000 : longLines("old", count: linesPerFile),
                      "newText": index == 1 ? "new" * 1000000 : longLines("new", count: linesPerFile),
                    },
                ],
              },
              "options": const <Object>[],
            },
          ),
        );
        await pump();

        final card = emitted.whereType<BridgeSsePermissionAsked>().single.description;
        final lines = card.split("\n");
        expect(card.length, inInclusiveRange(10000, 20000));
        expect(lines, contains(startsWith("    - old")));
        expect(lines, contains(startsWith("    + new")));
        expect(lines, contains(matches(r"^    … [\d,]+ more changed lines not shown$")));
        expect(lines.last, startsWith("    In all: "));
        if (allPathsFit) {
          // Once in the list of files, once above its change.
          for (final path in paths) {
            expect(lines.where((line) => line == "    $path"), hasLength(2));
          }
        } else {
          expect(lines, contains(matches(r"^    … [\d,]+ more paths not shown$")));
          expect(lines, contains(matches(r"^    … [\d,]+ more changed files not shown$")));
        }
      }
    });

    test("permission without allow_always hides Always live and pending", () async {
      requests.add(
        const AcpServerRequest(
          id: 8,
          method: "session/request_permission",
          params: {
            "sessionId": "s1",
            "toolCall": {"toolCallId": "tc-2", "title": "Run ls", "kind": "execute"},
            "options": [
              {"optionId": "opt-allow-once", "name": "Allow", "kind": "allow_once"},
              {"optionId": "opt-reject", "name": "Reject", "kind": "reject_once"},
            ],
          },
        ),
      );
      await pump();

      expect((emitted.single as BridgeSsePermissionAsked).allowAlways, isFalse);
      expect(registry.pendingPermissionsForSession(sessionId: "s1").single.allowAlways, isFalse);
    });

    test("permission with no resolvable session is auto-cancelled, not enqueued", () async {
      // No sessionId in params and no activeSessionResolver → resolves to "". A
      // request stamped with "" is dropped by the mobile client, so it must be
      // auto-cancelled here instead of enqueued (which would deadlock the turn
      // on a reply that can never arrive).
      requests.add(
        const AcpServerRequest(
          id: 9,
          method: "session/request_permission",
          params: {
            "toolCall": {"toolCallId": "tc-9", "title": "Run rm", "kind": "execute"},
            "options": [
              {"optionId": "opt-allow-once", "name": "Allow", "kind": "allow_once"},
            ],
          },
        ),
      );
      await pump();
      // Responded immediately with a cancelled outcome…
      final (id, result) = responds.single;
      expect(id, 9);
      expect(result, const {
        "outcome": {"outcome": "cancelled"},
      });
      // …and nothing was surfaced to the user or left pending.
      expect(emitted, isEmpty);
      expect(registry.pendingPermissionsForSession(sessionId: ""), isEmpty);
    });

    test("reply 'once' echoes the allow_once optionId", () async {
      requests.add(permission());
      await pump();
      final id = (emitted.single as BridgeSsePermissionAsked).requestID;

      expect(registry.replyPermission(requestId: id, reply: PluginPermissionReply.once), isTrue);
      final (_, result) = responds.single;
      expect(_asMap(result)["outcome"], {"outcome": "selected", "optionId": "opt-allow-once"});
      expect(emitted.whereType<BridgeSsePermissionReplied>(), hasLength(1));
    });

    test("reply 'always' echoes the allow_always optionId", () async {
      requests.add(permission());
      await pump();
      final id = (emitted.single as BridgeSsePermissionAsked).requestID;
      registry.replyPermission(requestId: id, reply: PluginPermissionReply.always);
      final (_, result) = responds.single;
      expect(_asMap(_asMap(result)["outcome"])["optionId"], "opt-allow-always");
    });

    test("reply 'reject' echoes the reject optionId", () async {
      requests.add(permission());
      await pump();
      final id = (emitted.single as BridgeSsePermissionAsked).requestID;
      registry.replyPermission(requestId: id, reply: PluginPermissionReply.reject);
      final (_, result) = responds.single;
      expect(_asMap(_asMap(result)["outcome"])["optionId"], "opt-reject");
    });

    test("missing matching option falls back to cancelled", () async {
      requests.add(
        const AcpServerRequest(
          id: 9,
          method: "session/request_permission",
          params: {
            "sessionId": "s1",
            "toolCall": {"kind": "execute"},
            "options": [
              {"optionId": "opt-allow-once", "kind": "allow_once"},
            ],
          },
        ),
      );
      await pump();
      final id = (emitted.single as BridgeSsePermissionAsked).requestID;
      registry.replyPermission(requestId: id, reply: PluginPermissionReply.reject);
      final (_, result) = responds.single;
      expect(_asMap(result)["outcome"], {"outcome": "cancelled"});
    });

    test("reply 'once' does NOT escalate to allow_always when allow_once is absent", () async {
      // The agent only offers a session-persistent option. A user who chose a
      // one-time approval must not be silently upgraded to it — cancel instead.
      requests.add(
        const AcpServerRequest(
          id: 21,
          method: "session/request_permission",
          params: {
            "sessionId": "s1",
            "toolCall": {"kind": "execute"},
            "options": [
              {"optionId": "opt-allow-always", "kind": "allow_always"},
              {"optionId": "opt-reject", "kind": "reject_once"},
            ],
          },
        ),
      );
      await pump();
      final id = (emitted.single as BridgeSsePermissionAsked).requestID;
      registry.replyPermission(requestId: id, reply: PluginPermissionReply.once);
      final (_, result) = responds.single;
      expect(_asMap(result)["outcome"], {"outcome": "cancelled"});
    });

    test("cancelForSession resolves pending permission + question and emits clearing events", () async {
      requests.add(permission());
      await pump();
      registry.addPendingQuestion(
        acpId: 5,
        sessionId: "s1",
        questions: const [
          PluginQuestionInfo(question: "Pick", header: "H", options: [], multiple: false, custom: false),
        ],
        replyBuilder: (answers) => null,
        resolutionBuilder: null,
      );
      responds.clear();
      errors.clear();
      emitted.clear();

      registry.cancelForSession(sessionId: "s1");

      // Permission answered with a cancelled outcome; question answered with an error.
      expect(responds.single.$2, const {
        "outcome": {"outcome": "cancelled"},
      });
      expect(errors.single.$2, -32603);
      // Both pending entries cleared, and the phone gets clearing events.
      expect(registry.hasPendingInput(sessionId: "s1"), isFalse);
      expect(emitted.whereType<BridgeSsePermissionReplied>(), hasLength(1));
      expect(emitted.whereType<BridgeSseQuestionRejected>(), hasLength(1));
    });

    test("dispose emits resolution SSEs so the phone clears pending prompts", () async {
      requests.add(permission());
      await pump();
      registry.addPendingQuestion(
        acpId: 5,
        sessionId: "s1",
        questions: const [
          PluginQuestionInfo(question: "q", header: "h", options: [], multiple: false, custom: false),
        ],
        replyBuilder: (answers) => null,
        resolutionBuilder: null,
      );
      responds.clear();
      errors.clear();
      emitted.clear();

      await registry.dispose();

      // The agent is answered AND the phone gets clearing events (not just the
      // JSON-RPC response) so a mid-approval crash/reset doesn't leave a stale
      // prompt on screen.
      expect(responds.single.$2, const {
        "outcome": {"outcome": "cancelled"},
      });
      expect(errors.single.$2, -32603);
      expect(emitted.whereType<BridgeSsePermissionReplied>(), hasLength(1));
      expect(emitted.whereType<BridgeSseQuestionRejected>(), hasLength(1));
    });

    test("a permission with non-string tool metadata still surfaces (no throw)", () async {
      requests.add(
        const AcpServerRequest(
          id: 31,
          method: "session/request_permission",
          params: {
            "sessionId": "s1",
            "toolCall": {
              "kind": 123,
              "title": {"x": 1},
              "toolCallId": 7,
            },
            "options": [
              {"optionId": "opt", "kind": "allow_once"},
            ],
          },
        ),
      );
      await pump();
      final asked = emitted.single as BridgeSsePermissionAsked;
      expect(asked.tool, "tool");
      expect(asked.description, "The agent didn't say what it wants to do.");
    });

    test("unknown server methods get a soft -32601 error", () async {
      requests.add(const AcpServerRequest(id: 11, method: "cursor/mystery", params: {}));
      await pump();
      expect(errors.single.$2, -32601);
    });

    test("registered questions reply via the builder and surface as pending", () async {
      final requestId = registry.addPendingQuestion(
        acpId: 5,
        sessionId: "s1",
        questions: [
          const PluginQuestionInfo(
            question: "Pick one",
            header: "Choice",
            options: [],
            multiple: false,
            custom: false,
          ),
        ],
        replyBuilder: (answers) => {"selected": answers.first.first},
        resolutionBuilder: null,
      );

      expect(registry.pendingForSession(sessionId: "s1"), hasLength(1));
      expect(
        await registry.replyQuestion(
          requestId: requestId,
          answers: [
            ["yes"],
          ],
        ),
        isTrue,
      );
      final (_, result) = responds.single;
      expect(_asMap(result)["selected"], "yes");
      expect(emitted.whereType<BridgeSseQuestionReplied>(), hasLength(1));
    });
  });
}

Map<dynamic, dynamic> _asMap(Object? value) => value is Map ? value : fail("expected a JSON object, got $value");
