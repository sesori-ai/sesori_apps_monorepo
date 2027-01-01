// ignore_for_file: cast_nullable_to_non_nullable

import "dart:async";

import "package:codex_plugin/codex_plugin.dart";
import "package:codex_plugin/src/api/models/codex_pending_input.dart";
import "package:codex_plugin/src/api/parsers/codex_file_change_parser.dart";
import "package:codex_plugin/src/api/parsers/codex_question_parser.dart";
import "package:codex_plugin/src/repositories/mappers/codex_question_mapper.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  group("ApprovalRegistry", () {
    late StreamController<CodexServerRequest> requests;
    late List<BridgeSseEvent> emitted;
    late List<_RespondCall> respondCalls;
    late List<_RespondError> errorCalls;
    late List<({String sessionId, String text})> asyncAnswers;
    late ApprovalRegistry registry;

    setUp(() {
      requests = StreamController<CodexServerRequest>.broadcast();
      emitted = [];
      respondCalls = [];
      errorCalls = [];
      asyncAnswers = [];
      registry = ApprovalRegistry(
        emit: emitted.add,
        questionParser: const CodexQuestionParser(),
        questionMapper: const CodexQuestionMapper(),
        respond: (id, result) => respondCalls.add(_RespondCall(id, result)),
        respondError: (id, code, message) => errorCalls.add(_RespondError(id, code, message)),
        sendAsyncAnswer: ({required sessionId, required text}) async =>
            asyncAnswers.add((sessionId: sessionId, text: text)),
        resolvePendingInputScope: ({required sessionId}) => (
          displaySessionId: sessionId,
          sourceSessionIds: [sessionId],
        ),
        idGenerator: null,
      );
      registry.attach(stream: requests.stream.map((request) => CodexPendingRequest(request: request)));
    });

    tearDown(() async {
      await registry.dispose();
      await requests.close();
    });

    Future<void> pump() => Future<void>.delayed(Duration.zero);

    // --- v2 command-execution approval (the live turn/start path) ---

    test(
      "item/commandExecution/requestApproval surfaces as PermissionAsked(tool=exec)",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 42,
            method: "item/commandExecution/requestApproval",
            params: {
              "threadId": "t-1",
              "turnId": "turn-1",
              "itemId": "i-1",
              "startedAtMs": 0,
              "command": "rm -rf /tmp/scratch",
              "cwd": "/work/my_repo",
              "reason": "delete scratch dir",
            },
          ),
        );
        await pump();

        expect(emitted, hasLength(1));
        final event = emitted.single as BridgeSsePermissionAsked;
        expect(event.tool, equals("exec"));
        expect(event.sessionID, equals("t-1"));
        expect(
          event.description,
          equals("    rm -rf /tmp/scratch\n\nWorking directory: `/work/my_repo`\n\nCodex's reason: delete scratch dir"),
        );
        expect(event.requestID, isNotEmpty);
      },
    );

    test(
      "command approval shows the command alone when reason and cwd are absent",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 43,
            method: "item/commandExecution/requestApproval",
            params: {
              "threadId": "t-1",
              "turnId": "turn-1",
              "itemId": "i-1",
              "startedAtMs": 0,
              "command": "ls -la",
            },
          ),
        );
        await pump();
        expect(
          (emitted.single as BridgeSsePermissionAsked).description,
          equals("    ls -la"),
        );
      },
    );

    test("command approval writes hidden characters out in every part", () async {
      requests.add(
        const CodexServerRequest(
          id: 46,
          method: "item/commandExecution/requestApproval",
          params: {
            "threadId": "t-1",
            "turnId": "turn-1",
            "itemId": "i-1",
            "startedAtMs": 0,
            "command": "ls\u00a0-a",
            "cwd": "/work\u200b\n\n    rm x",
            "reason": "    look\u202e *around*",
          },
        ),
      );
      await pump();
      expect(
        (emitted.single as BridgeSsePermissionAsked).description,
        "    ls⟨U+00A0⟩-a\n\nWorking directory: `/work⟨U+200B⟩⟨U+000A⟩⟨U+000A⟩    rm x`\n\n"
        r"Codex's reason: look⟨U\+202E⟩ \*around\*",
      );
    });

    test(
      "command approval keeps every line of a multi-line command verbatim",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 45,
            method: "item/commandExecution/requestApproval",
            params: {
              "threadId": "t-1",
              "turnId": "turn-1",
              "itemId": "i-1",
              "startedAtMs": 0,
              "command": "cat <<'EOF' > *notes*.md\n# heading `x`\nEOF",
              "cwd": "/work/a`b",
            },
          ),
        );
        await pump();
        expect(
          (emitted.single as BridgeSsePermissionAsked).description,
          equals("    cat <<'EOF' > *notes*.md\n    # heading `x`\n    EOF\n\nWorking directory: `` /work/a`b ``"),
        );
      },
    );

    group("a file change", () {
      void follow({required String method, required List<Map<String, Object?>> changes}) {
        final change = const CodexFileChangeParser().parse(
          notification: CodexServerNotification(
            method: method,
            params: {
              "threadId": "t-2",
              "turnId": "turn-1",
              "item": {"id": "i-2", "type": "fileChange", "status": "inProgress", "changes": changes},
            },
          ),
        );
        if (change == null) fail("the change did not parse");
        registry.followFileChange(change: change);
      }

      Future<String> ask({required String? reason}) async {
        requests.add(
          CodexServerRequest(
            id: 44,
            method: "item/fileChange/requestApproval",
            params: {"threadId": "t-2", "turnId": "turn-1", "itemId": "i-2", "startedAtMs": 0, "reason": reason},
          ),
        );
        await pump();
        return (emitted.last as BridgeSsePermissionAsked).description;
      }

      const changes = [
        {
          "path": "/work/a_b_.md",
          "kind": {"type": "add"},
          "diff": "a",
        },
        {
          "path": "/work/old.md",
          "kind": {"type": "update", "move_path": "/work/new.md"},
          "diff": "",
        },
        {
          "path": "/work/c.md",
          "kind": {"type": "update", "move_path": null},
          "diff": "c",
        },
        {
          "path": "/work/d\n.md",
          "kind": {"type": "delete"},
          "diff": "",
        },
      ];

      const files =
          "    Create: /work/a_b_.md\n    Move: /work/old.md → /work/new.md\n    Edit: /work/c.md\n"
          "    Delete: /work/d⟨U+000A⟩.md";

      test("names every file, then the reason", () async {
        follow(method: "item/started", changes: changes);
        expect(await ask(reason: null), files);
        expect(await ask(reason: "write docs"), "$files\n\nCodex's reason: write docs");
      });

      // Both diffs are as Codex 0.180.0 sent them: it adds the target to each.
      test("tells a move that changes the file from one that doesn't", () async {
        follow(
          method: "item/started",
          changes: const [
            {
              "path": "/work/old_a_.md",
              "kind": {"type": "update", "move_path": "/work/moved.md"},
              "diff": "@@ -1 +1 @@\n-one\n+two\n\n\nMoved to: /work/moved.md",
            },
            {
              "path": "/work/pure.md",
              "kind": {"type": "update", "move_path": "/work/pure_moved.md"},
              "diff": "\n\nMoved to: /work/pure_moved.md",
            },
          ],
        );
        expect(
          await ask(reason: null),
          "    Move and edit: /work/old_a_.md → /work/moved.md\n    Move: /work/pure.md → /work/pure_moved.md",
        );
      });

      test("shows only the path of a change whose kind is unknown", () async {
        follow(
          method: "item/started",
          changes: const [
            {
              "path": "/work/a.md",
              "kind": {"type": "chmod"},
              "diff": "",
            },
            {"path": "/work/b.md", "diff": ""},
          ],
        );
        expect(await ask(reason: null), "    /work/a.md\n    /work/b.md");
      });

      test("says so when Codex named no file, or only some, or the change ended", () async {
        const unknown = "Codex didn't say which files it wants to change";
        expect(await ask(reason: null), unknown);
        follow(
          method: "item/started",
          changes: [
            ...changes,
            {"diff": "x"},
          ],
        );
        expect(
          await ask(reason: "write docs"),
          "$unknown\n\nFiles it named:\n\n$files\n\nCodex's reason: write docs",
        );
        follow(method: "item/started", changes: changes);
        follow(method: "item/completed", changes: changes);
        expect(await ask(reason: null), unknown);
      });
    });

    test(
      "item/fileChange/requestApproval surfaces as PermissionAsked(tool=patch)",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 44,
            method: "item/fileChange/requestApproval",
            params: {
              "threadId": "t-2",
              "turnId": "turn-1",
              "itemId": "i-2",
              "startedAtMs": 0,
              "reason": "write foo.dart",
            },
          ),
        );
        await pump();
        final event = emitted.single as BridgeSsePermissionAsked;
        expect(event.tool, equals("patch"));
        expect(event.sessionID, equals("t-2"));
        expect(
          event.description,
          equals("Codex didn't say which files it wants to change\n\nCodex's reason: write foo\\.dart"),
        );
      },
    );

    test(
      "a pending permission is queryable via pendingPermissionsForSession",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 130,
            method: "item/commandExecution/requestApproval",
            params: {
              "threadId": "t-7",
              "turnId": "turn-1",
              "itemId": "i-1",
              "startedAtMs": 0,
              "command": "rm -rf build",
              "reason": "clean build dir",
            },
          ),
        );
        await pump();
        final asked = emitted.single as BridgeSsePermissionAsked;

        final pending = registry.pendingPermissionsForSession(sessionId: "t-7");
        expect(pending, hasLength(1));
        expect(pending.single.id, equals(asked.requestID));
        expect(pending.single.sessionID, equals("t-7"));
        expect(pending.single.displaySessionId, equals("t-7"));
        expect(pending.single.tool, equals("exec"));
        expect(pending.single.description, equals("    rm -rf build\n\nCodex's reason: clean build dir"));
        expect(registry.hasPendingInput(sessionId: "t-7"), isTrue);
        // Questions and permissions are disjoint: a permission is never a
        // pending question.
        expect(registry.pendingForSession(sessionId: "t-7"), isEmpty);
      },
    );

    test("pending native turn identity requires exact current request metadata", () async {
      requests.add(
        const CodexServerRequest(
          id: 131,
          method: "item/commandExecution/requestApproval",
          params: {
            "threadId": "t-native",
            "turnId": "turn-native",
            "itemId": "i-native",
            "command": "ls",
          },
        ),
      );
      await pump();

      expect(registry.pendingNativeTurnIdForSession(sessionId: "t-native"), "turn-native");
      registry.cancelForSession(sessionId: "t-native");
      expect(registry.pendingNativeTurnIdForSession(sessionId: "t-native"), isNull);

      requests.add(
        const CodexServerRequest(
          id: 132,
          method: "item/tool/requestUserInput",
          params: {
            "threadId": "t-native",
            "questions": [
              {"id": "scope", "header": "Scope", "question": "Which scope?"},
            ],
          },
        ),
      );
      await pump();

      expect(
        registry.pendingNativeTurnIdForSession(sessionId: "t-native"),
        isNull,
        reason: "missing request turn metadata must not become a synthetic future-turn marker",
      );
    });

    test("serverRequest/resolved retires only the exact withdrawn request without answering it", () async {
      void resolved(Object requestId) => registry.handleRequest(
        CodexPendingNotification(
          notification: CodexServerNotification(
            method: "serverRequest/resolved",
            params: {"threadId": "t-1", "requestId": requestId},
          ),
        ),
      );
      requests
        ..add(
          const CodexServerRequest(
            id: 7,
            method: "item/commandExecution/requestApproval",
            params: {"threadId": "t-1", "turnId": "turn-1", "itemId": "i-1", "command": "ls"},
          ),
        )
        ..add(
          const CodexServerRequest(
            id: "req-8",
            method: "item/tool/requestUserInput",
            params: {
              "threadId": "t-1",
              "turnId": "turn-1",
              "questions": [
                {"id": "scope", "header": "Scope", "question": "Which scope?"},
              ],
            },
          ),
        );
      await pump();
      final permissionId = (emitted[0] as BridgeSsePermissionAsked).requestID;
      final questionId = (emitted[1] as BridgeSseQuestionAsked).id;
      emitted.clear();

      // A notice without a request id fails to decode and retires nothing.
      registry.handleRequest(
        const CodexPendingNotification(
          notification: CodexServerNotification(method: "serverRequest/resolved", params: {"threadId": "t-1"}),
        ),
      );
      // Ids compare exactly: neither a string "7" nor an int lookalike matches.
      resolved("7");
      resolved(8);
      expect(emitted, isEmpty);
      expect(registry.hasPendingInput(sessionId: "t-1"), isTrue);

      resolved(7);
      expect(emitted.single, isA<BridgeSsePermissionReplied>().having((e) => e.requestID, "requestID", permissionId));
      expect(registry.pendingNativeTurnIdForSession(sessionId: "t-1"), "turn-1");

      resolved("req-8");
      expect(emitted.last, isA<BridgeSseQuestionRejected>().having((e) => e.requestID, "requestID", questionId));
      expect(registry.hasPendingInput(sessionId: "t-1"), isFalse);
      expect(registry.pendingNativeTurnIdForSession(sessionId: "t-1"), isNull);
      expect(respondCalls, isEmpty);
      expect(errorCalls, isEmpty);
      expect(registry.replyPermission(requestId: permissionId, reply: PluginPermissionReply.once), isFalse);
      expect(respondCalls, isEmpty);
    });

    test("an approval request without a threadId is refused instead of surfaced", () async {
      requests.add(
        const CodexServerRequest(
          id: 99,
          method: "item/commandExecution/requestApproval",
          params: {"turnId": "turn-1", "itemId": "i-1", "command": "ls"},
        ),
      );
      await pump();

      expect(emitted, isEmpty);
      expect(errorCalls.single.id, equals(99));
      expect(errorCalls.single.code, equals(-32602));
    });

    test("replyPermission(once) sends the v2 'accept' decision", () async {
      requests.add(
        const CodexServerRequest(
          id: 100,
          method: "item/commandExecution/requestApproval",
          params: {
            "threadId": "t-1",
            "turnId": "turn-1",
            "itemId": "i-1",
            "startedAtMs": 0,
            "command": "ls",
          },
        ),
      );
      await pump();
      final askedId = (emitted.single as BridgeSsePermissionAsked).requestID;
      emitted.clear();

      final ok = registry.replyPermission(requestId: askedId, reply: PluginPermissionReply.once);
      expect(ok, isTrue);
      expect(respondCalls.single.id, equals(100));
      expect((respondCalls.single.result as Map)["decision"], equals("accept"));
      expect(emitted.single, isA<BridgeSsePermissionReplied>());
      expect(registry.hasPendingInput(sessionId: "t-1"), isFalse);
    });

    test("replyPermission(always) sends 'acceptForSession'", () async {
      requests.add(
        const CodexServerRequest(
          id: 101,
          method: "item/fileChange/requestApproval",
          params: {
            "threadId": "t-1",
            "turnId": "turn-1",
            "itemId": "i-1",
            "startedAtMs": 0,
          },
        ),
      );
      await pump();
      final askedId = (emitted.single as BridgeSsePermissionAsked).requestID;

      registry.replyPermission(requestId: askedId, reply: PluginPermissionReply.always);
      expect(
        (respondCalls.single.result as Map)["decision"],
        equals("acceptForSession"),
      );
    });

    test("replyPermission(reject) sends 'decline'", () async {
      requests.add(
        const CodexServerRequest(
          id: 102,
          method: "item/commandExecution/requestApproval",
          params: {
            "threadId": "t-1",
            "turnId": "turn-1",
            "itemId": "i-1",
            "startedAtMs": 0,
            "command": "whoami",
          },
        ),
      );
      await pump();
      final askedId = (emitted.single as BridgeSsePermissionAsked).requestID;

      registry.replyPermission(requestId: askedId, reply: PluginPermissionReply.reject);
      expect(
        (respondCalls.single.result as Map)["decision"],
        equals("decline"),
      );
    });

    test("refusedCommandItem names the item on a command reject and nothing else", () async {
      requests.add(
        const CodexServerRequest(
          id: 120,
          method: "item/commandExecution/requestApproval",
          params: {"threadId": "t-1", "turnId": "turn-1", "itemId": "i-7", "startedAtMs": 0, "command": "rm -rf build"},
        ),
      );
      await pump();
      final askedId = (emitted.single as BridgeSsePermissionAsked).requestID;

      // An accept (or any non-reject) names nothing.
      expect(registry.refusedCommandItem(requestId: askedId, reply: PluginPermissionReply.once), isNull);
      // A reject of a command names the item, read before the reply settles.
      expect(
        registry.refusedCommandItem(requestId: askedId, reply: PluginPermissionReply.reject),
        (threadId: "t-1", itemId: "i-7"),
      );
      // Once the reply forgets the entry there is nothing left to name.
      registry.replyPermission(requestId: askedId, reply: PluginPermissionReply.reject);
      expect(registry.refusedCommandItem(requestId: askedId, reply: PluginPermissionReply.reject), isNull);
    });

    test("refusedCommandItem ignores a permissions-escalation reject", () async {
      requests.add(
        const CodexServerRequest(
          id: 121,
          method: "item/permissions/requestApproval",
          params: {
            "threadId": "t-1",
            "turnId": "turn-1",
            "itemId": "i-8",
            "startedAtMs": 0,
            "cwd": "/repo",
            "permissions": {
              "fileSystem": {
                "writableRoots": <String>["/repo"],
              },
            },
            "reason": "needs write access",
          },
        ),
      );
      await pump();
      final askedId = (emitted.single as BridgeSsePermissionAsked).requestID;
      expect(registry.refusedCommandItem(requestId: askedId, reply: PluginPermissionReply.reject), isNull);
    });

    // --- v2 permissions escalation (decision-less; grants a profile) ---

    test("a command shows the extra access it asks for", () async {
      requests.add(
        const CodexServerRequest(
          id: 108,
          method: "item/commandExecution/requestApproval",
          params: {
            "threadId": "t-1",
            "turnId": "turn-1",
            "itemId": "i-1",
            "startedAtMs": 0,
            "command": "make install",
            "cwd": "/repo",
            "reason": "install it",
            "additionalPermissions": {
              "network": {"enabled": true},
              "fileSystem": {
                "entries": [
                  {
                    "path": {"type": "path", "path": "/opt/tool"},
                    "access": "write",
                  },
                ],
              },
            },
          },
        ),
      );
      await pump();
      expect(
        (emitted.single as BridgeSsePermissionAsked).description,
        "    make install\n\nWorking directory: `/repo`\n\n"
        "Codex wants access to the internet and to write in `/opt/tool`\n\n"
        "    Internet\n    Read and write: /opt/tool\n\nCodex's reason: install it",
      );
    });

    test("a request for more access names all of it", () async {
      const lasts =
          "This lasts until Codex finishes its answer. "
          "Always approve keeps it until this chat has been idle for a while or Codex restarts.";
      Future<String> ask({required Map<String, Object?> permissions, required String? reason}) async {
        requests.add(
          CodexServerRequest(
            id: 109,
            method: "item/permissions/requestApproval",
            params: {
              "threadId": "t-1",
              "turnId": "turn-1",
              "itemId": "i-1",
              "startedAtMs": 0,
              "cwd": "/repo",
              "permissions": permissions,
              "reason": reason,
            },
          ),
        );
        await pump();
        return (emitted.last as BridgeSsePermissionAsked).description;
      }

      Map<String, Object?> entry({required String access, required String path}) => {
        "path": {"type": "path", "path": path},
        "access": access,
      };

      const internet = {"enabled": true};
      expect(
        await ask(permissions: const {"network": internet, "fileSystem": null}, reason: "fetch *it*"),
        "Codex wants access to the internet\n\nCodex's reason: fetch \\*it\\*\n\n$lasts",
      );
      expect(
        await ask(
          permissions: {
            "fileSystem": {
              "write": ["/other_a_"],
              "entries": [entry(access: "write", path: "/other_a_")],
            },
          },
          reason: null,
        ),
        "Codex wants to write in `/other_a_`\n\n    Read and write: /other_a_\n\n$lasts",
      );
      // Without entries, the older fields count.
      expect(
        await ask(
          permissions: const {
            "network": internet,
            "fileSystem": {
              "read": ["/a", "/b\u202e"],
              "write": ["/c"],
            },
          },
          reason: null,
        ),
        "Codex wants access to the internet, to read 2 places and to write in `/c`\n\n"
        "    Internet\n    Read: /a\n    Read: /b⟨U+202E⟩\n    Read and write: /c\n\n$lasts",
      );
      expect(
        await ask(
          permissions: const {
            "fileSystem": {
              "entries": [
                {
                  "path": {
                    "type": "special",
                    "value": {"kind": "root"},
                  },
                  "access": "write",
                },
              ],
            },
          },
          reason: null,
        ),
        'Codex wants more access\n\n    {"path":{"type":"special","value":{"kind":"root"}},"access":"write"}\n\n$lasts',
      );
      expect(
        await ask(permissions: const {"network": null, "fileSystem": null}, reason: null),
        "Codex didn't say which access it wants",
      );
    });

    test(
      "item/permissions/requestApproval grants the requested profile on approve",
      () async {
        const requested = {
          "fileSystem": {
            "writableRoots": <String>["/repo"],
          },
        };
        requests.add(
          const CodexServerRequest(
            id: 110,
            method: "item/permissions/requestApproval",
            params: {
              "threadId": "t-1",
              "turnId": "turn-1",
              "itemId": "i-1",
              "startedAtMs": 0,
              "cwd": "/repo",
              "permissions": requested,
              "reason": "needs write access",
            },
          ),
        );
        await pump();
        final event = emitted.single as BridgeSsePermissionAsked;
        expect(event.tool, equals("permissions"));

        registry.replyPermission(requestId: event.requestID, reply: PluginPermissionReply.always);
        final result = respondCalls.single.result as Map;
        expect(result["permissions"], equals(requested));
        expect(result["scope"], equals("session"));
        expect(result.containsKey("decision"), isFalse);
      },
    );

    test(
      "item/permissions/requestApproval grants nothing on reject",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 111,
            method: "item/permissions/requestApproval",
            params: {
              "threadId": "t-1",
              "turnId": "turn-1",
              "itemId": "i-1",
              "startedAtMs": 0,
              "cwd": "/repo",
              "permissions": {"network": true},
            },
          ),
        );
        await pump();
        final askedId = (emitted.single as BridgeSsePermissionAsked).requestID;

        registry.replyPermission(requestId: askedId, reply: PluginPermissionReply.reject);
        final result = respondCalls.single.result as Map;
        expect(result["permissions"], isEmpty);
        expect(result["scope"], equals("turn"));
      },
    );

    // --- legacy (sendUserTurn) approvals are no longer supported ---
    //
    // The bridge drives turns exclusively via the v2 turn/start API, so codex
    // 0.142.0 only ever emits the `item/.../requestApproval` names. The dropped
    // legacy `execCommandApproval`/`applyPatchApproval` requests are not routed:
    // they fall through to a soft -32601 and never surface a permission card.

    test(
      "legacy execCommandApproval is not handled (soft -32601, no card)",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 120,
            method: "execCommandApproval",
            params: {
              "conversationId": "t-9",
              "callId": "c-1",
              "command": ["ls"],
              "cwd": "/repo",
              "reason": "list",
            },
          ),
        );
        await pump();
        expect(emitted, isEmpty, reason: "no permission card for a legacy method");
        expect(respondCalls, isEmpty);
        expect(errorCalls.single.id, equals(120));
        expect(errorCalls.single.code, equals(-32601));
      },
    );

    test(
      "replyPermission for an unknown id returns false and emits nothing",
      () {
        final ok = registry.replyPermission(
          requestId: "br-bogus",
          reply: PluginPermissionReply.once,
        );
        expect(ok, isFalse);
        expect(respondCalls, isEmpty);
      },
    );

    // --- v2 elicitation + user input questions ---

    test("structured input preserves every question, option and question-id reply", () async {
      requests.add(
        const CodexServerRequest(
          id: 190,
          method: "item/tool/requestUserInput",
          params: {
            "threadId": "t-3",
            "questions": [
              {
                "id": "interface",
                "header": "Interface",
                "question": "Which Hermes interface?",
                "isOther": true,
                "options": [
                  {"label": "Sesori", "description": "Use the ACP adapter"},
                  {"label": "CLI", "description": "Use the terminal"},
                ],
              },
              {"id": "details", "header": "Details", "question": "Any constraints?"},
              {
                "id": "scope",
                "header": "Scope",
                "question": "Choose a scope",
                "options": [
                  {"label": "Local", "description": "On this machine"},
                ],
              },
            ],
          },
        ),
      );
      await pump();
      final asked = emitted.single as BridgeSseQuestionAsked;
      expect(asked.questions.map((q) => q.question), ["Which Hermes interface?", "Any constraints?", "Choose a scope"]);
      expect(asked.questions.map((q) => q.header), ["Interface", "Details", "Scope"]);
      expect(asked.questions.first.options.map((o) => o.label), ["Sesori", "CLI"]);
      expect(asked.questions.first.options.first.description, "Use the ACP adapter");
      expect(asked.questions.map((q) => q.custom), [true, true, false]);
      expect(asked.questions.every((q) => !q.multiple), isTrue);
      expect(registry.pendingForSession(sessionId: "t-3").single.questions, asked.questions);
      expect(registry.pendingPermissionsForSession(sessionId: "t-3"), isEmpty);
      expect(respondCalls, isEmpty);

      await registry.replyQuestion(
        requestId: asked.id,
        answers: const [
          ["CLI"],
          ["Keep it local"],
          [],
        ],
      );
      expect(respondCalls.single.result, {
        "answers": {
          "interface": {
            "answers": ["CLI"],
          },
          "details": {
            "answers": ["Keep it local"],
          },
          "scope": {"answers": <String>[]},
        },
      });
    });

    test("secret input fails explicitly without presenting a plain-text question", () async {
      requests.add(
        const CodexServerRequest(
          id: 191,
          method: "item/tool/requestUserInput",
          params: {
            "threadId": "t-3",
            "questions": [
              {"id": "details", "header": "Details", "question": "Any constraints?"},
              {"id": "token", "header": "Token", "question": "Enter token", "isSecret": true},
            ],
          },
        ),
      );
      await pump();
      final declined = emitted.single as BridgeSseFormDeclined;
      expect(
        (declined.sessionID, declined.serverName, declined.reason),
        (
          "t-3",
          null,
          PluginFormDeclineReason.secret,
        ),
      );
      expect(registry.pendingForSession(sessionId: "t-3"), isEmpty);
      expect(respondCalls, isEmpty);
      expect(errorCalls.single.id, 191);
      expect(errorCalls.single.code, -32602);
      expect(errorCalls.single.message, "Secret question input is not supported by Sesori.");
    });

    test("async assistant questions use the same pending surface and submit contextual answers", () async {
      registry.handleRequest(
        const CodexPendingNotification(
          notification: CodexServerNotification(
            method: "item/completed",
            params: {
              "threadId": "t-3",
              "item": {
                "type": "agentMessage",
                "id": "call-question",
                "delivery": "async",
                "text": "Which Hermes interface?",
                "questions": [
                  {
                    "title": "Which Hermes interface?",
                    "options": ["Sesori", "CLI", "Desktop"],
                  },
                  {"title": "Any constraints?"},
                ],
              },
            },
          ),
        ),
      );
      final asked = emitted.single as BridgeSseQuestionAsked;
      expect(asked.questions.map((q) => q.question), ["Which Hermes interface?", "Any constraints?"]);
      expect(asked.questions.first.options.map((o) => o.label), ["Sesori", "CLI", "Desktop"]);
      expect(asked.questions.every((q) => q.custom && !q.multiple), isTrue);
      expect(registry.pendingForSession(sessionId: "t-3").single.questions, asked.questions);
      expect(registry.pendingPermissionsForSession(sessionId: "t-3"), isEmpty);
      expect(asyncAnswers, isEmpty);
      expect(respondCalls, isEmpty);

      await registry.replyQuestion(
        requestId: asked.id,
        answers: const [
          ["CLI"],
          ["Custom answer"],
        ],
      );
      expect(asyncAnswers.single, (
        sessionId: "t-3",
        text: "User answers to your questions:\n\nQuestion: Which Hermes interface?\nAnswer: CLI\n\nQuestion: Any constraints?\nAnswer: Custom answer",
      ));
      expect(registry.pendingForSession(sessionId: "t-3"), isEmpty);
      expect(emitted.last, isA<BridgeSseQuestionReplied>());
      expect(respondCalls, isEmpty);
      expect(errorCalls, isEmpty);
    });

    test("ordinary assistant text and unfinished async items do not create questions", () {
      for (final method in ["item/started", "item/completed"]) {
        registry.handleRequest(
          CodexPendingNotification(
            notification: CodexServerNotification(
              method: method,
              params: {
                "threadId": "t-3",
                "item": {"type": "agentMessage", "id": "ordinary", "text": "Hello"},
              },
            ),
          ),
        );
      }
      registry.handleRequest(
        const CodexPendingNotification(
          notification: CodexServerNotification(
            method: "item/started",
            params: {
              "threadId": "t-3",
              "item": {
                "type": "agentMessage",
                "id": "question",
                "delivery": "async",
                "questions": [
                  {"title": "Which interface?"},
                ],
              },
            },
          ),
        ),
      );
      expect(emitted, isEmpty);
    });

    test("async rejection informs the agent but session cleanup does not start work", () async {
      void ask() => registry.handleRequest(
        const CodexPendingNotification(
          notification: CodexServerNotification(
            method: "item/completed",
            params: {
              "threadId": "t-3",
              "item": {
                "type": "agentMessage",
                "id": "question",
                "delivery": "async",
                "questions": [
                  {"title": "Which interface?"},
                ],
              },
            },
          ),
        ),
      );
      ask();
      final id = registry.pendingForSession(sessionId: "t-3").single.id;
      await registry.rejectQuestion(requestId: id);
      expect(asyncAnswers.single.text, contains("Answer: Declined to answer."));
      expect(emitted.last, isA<BridgeSseQuestionRejected>());
      ask();
      registry.cancelForSession(sessionId: "t-3");
      expect(asyncAnswers, hasLength(1));
      expect(registry.hasAnyPendingInput, isFalse);
      expect(errorCalls, isEmpty);
    });

    test(
      "empty MCP tool-call elicitation surfaces as an approvable permission",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 199,
            method: "mcpServer/elicitation/request",
            params: {
              "threadId": "t-3",
              "turnId": "turn-1",
              "serverName": "codex_apps",
              "mode": "form",
              "message": "Allow Calendar to create an event?",
              "_meta": {
                "codex_approval_kind": "mcp_tool_call",
                "persist": ["session", "always"],
                "tool_name": "calendar_create_event",
              },
              "requestedSchema": {
                "type": "object",
                "properties": <String, Object?>{},
              },
            },
          ),
        );
        await pump();

        final asked = emitted.single as BridgeSsePermissionAsked;
        expect(asked.sessionID, equals("t-3"));
        expect(
          asked.description,
          equals("Allow Calendar to create an event\\?\n\n    codex_apps: calendar_create_event"),
        );
        expect(asked.allowAlways, isTrue);
        expect(registry.pendingPermissionsForSession(sessionId: "t-3"), hasLength(1));
        expect(registry.pendingPermissionsForSession(sessionId: "t-3").single.allowAlways, isTrue);
        expect(registry.pendingForSession(sessionId: "t-3"), isEmpty);

        final replied = registry.replyPermission(
          requestId: asked.requestID,
          reply: PluginPermissionReply.once,
        );
        expect(replied, isTrue);
        expect(respondCalls.single.id, equals(199));
        expect(
          respondCalls.single.result,
          equals({
            "action": "accept",
            "content": null,
            "_meta": null,
          }),
        );
      },
    );

    // The request as Codex 0.180.0 sent it.
    test("an added server's tool shows its name and every argument", () async {
      requests.add(
        const CodexServerRequest(
          id: 0,
          method: "mcpServer/elicitation/request",
          params: {
            "threadId": "t-3",
            "turnId": "turn-1",
            "serverName": "notes",
            "environmentId": null,
            "mode": "form",
            "_meta": {
              "codex_approval_kind": "mcp_tool_call",
              "persist": ["session", "always"],
              "tool_name": "delete_note",
              "tool_description": "Deletes a note",
              "tool_params": {"id": "n_1_", "note": "Keep *this*\nsecond line", "api_token": "made-up-value"},
              "tool_params_display": [
                {"name": "api_token", "value": "made-up-value", "display_name": "api_token"},
                {"name": "id", "value": "n_1_", "display_name": "id"},
                {"name": "note", "value": "Keep *this*\nsecond line", "display_name": "note"},
              ],
            },
            "message": 'Allow the notes MCP server to run tool "delete_note"?',
            "requestedSchema": {"type": "object", "properties": <String, Object?>{}},
          },
        ),
      );
      await pump();
      final asked = emitted.single as BridgeSsePermissionAsked;
      expect(asked.tool, "notes: delete_note");
      expect(registry.pendingPermissionsForSession(sessionId: "t-3").single.tool, "notes: delete_note");
      expect(
        asked.description,
        'Allow the notes MCP server to run tool \\"delete\\_note\\"\\?\n\n'
        "Always approve lets Codex use this tool in every chat without asking, "
        "until you remove it in Codex's settings (config.toml).\n\n"
        "    notes: delete_note\n    id: n_1_\n    note: Keep *this*\n      second line\n    api_token: [REDACTED]",
      );
    });

    test("only an added server's tool that Codex can always allow says how long that lasts", () async {
      CodexServerRequest toolCall({required int id, required String server, required List<String> persist}) =>
          CodexServerRequest(
            id: id,
            method: "mcpServer/elicitation/request",
            params: {
              "threadId": "t-3",
              "serverName": server,
              "mode": "form",
              "message": "Allow it?",
              "_meta": {"codex_approval_kind": "mcp_tool_call", "persist": persist, "tool_name": "read"},
              "requestedSchema": {"type": "object", "properties": <String, Object?>{}},
            },
          );
      requests
        ..add(toolCall(id: 1, server: "notes", persist: ["session", "always"]))
        ..add(toolCall(id: 2, server: "notes", persist: ["session"]))
        ..add(toolCall(id: 3, server: "codex_apps", persist: ["session", "always"]))
        ..add(
          const CodexServerRequest(
            id: 4,
            method: "item/commandExecution/requestApproval",
            params: {"threadId": "t-3", "turnId": "turn-1", "command": "ls"},
          ),
        );
      await pump();

      final asked = emitted.cast<BridgeSsePermissionAsked>();
      expect(
        [for (final card in asked) card.description.contains("Always approve")],
        [true, false, false, false],
      );
    });

    test(
      "MCP tool approval without always persistence hides Always live and pending",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 197,
            method: "mcpServer/elicitation/request",
            params: {
              "threadId": "t-3",
              "serverName": "codex_apps",
              "mode": "form",
              "message": "Allow Calendar to read events?",
              "_meta": {
                "codex_approval_kind": "mcp_tool_call",
                "persist": ["session"],
                "tool_name": "calendar_read_events",
              },
              "requestedSchema": {
                "type": "object",
                "properties": <String, Object?>{},
              },
            },
          ),
        );
        await pump();

        expect((emitted.single as BridgeSsePermissionAsked).allowAlways, isFalse);
        expect(registry.pendingPermissionsForSession(sessionId: "t-3").single.allowAlways, isFalse);
      },
    );

    test(
      "MCP tool-call metadata cannot turn a non-empty form into a permission",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 198,
            method: "mcpServer/elicitation/request",
            params: {
              "threadId": "t-3",
              "serverName": "custom-mcp",
              "mode": "form",
              "message": "Which environment should I use?",
              "_meta": {"codex_approval_kind": "mcp_tool_call"},
              "requestedSchema": {
                "type": "object",
                "properties": {
                  "environment": {"type": "string"},
                },
              },
            },
          ),
        );
        await pump();

        expect(emitted.single, isA<BridgeSseQuestionAsked>());
        expect(registry.pendingPermissionsForSession(sessionId: "t-3"), isEmpty);
        expect(registry.pendingForSession(sessionId: "t-3"), hasLength(1));
      },
    );

    test("tool suggestions remain questions", () async {
      requests.add(
        const CodexServerRequest(
          id: 197,
          method: "mcpServer/elicitation/request",
          params: {
            "threadId": "t-3",
            "serverName": "codex_apps",
            "mode": "form",
            "message": "Install Google Calendar?",
            "_meta": {
              "codex_approval_kind": "tool_suggestion",
              "tool_type": "connector",
              "suggest_type": "install",
            },
            "requestedSchema": {
              "type": "object",
              "properties": <String, Object?>{},
            },
          },
        ),
      );
      await pump();

      expect(emitted.single, isA<BridgeSseQuestionAsked>());
      expect(registry.pendingPermissionsForSession(sessionId: "t-3"), isEmpty);
    });

    test(
      "mcpServer/elicitation/request surfaces as a typed notice and is pending",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 200,
            method: "mcpServer/elicitation/request",
            params: {
              "threadId": "t-3",
              "serverName": "filesystem-mcp",
              "mode": "form",
              "message": "Where should I write the result?",
              "requestedSchema": {
                "type": "object",
                "properties": {
                  "path": {"type": "string"},
                },
              },
            },
          ),
        );
        await pump();

        final asked = emitted.single as BridgeSseQuestionAsked;
        expect(asked.sessionID, equals("t-3"));

        final pending = registry.pendingForSession(sessionId: "t-3");
        expect(pending, hasLength(1));
        expect(pending.single.id, equals(asked.id));
        expect(registry.hasPendingInput(sessionId: "t-3"), isTrue);
      },
    );

    test(
      "replyQuestion(item/tool/requestUserInput) keys answers by question id",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 201,
            method: "item/tool/requestUserInput",
            params: {
              "threadId": "t-3",
              "turnId": "turn-1",
              "itemId": "i-1",
              "questions": [
                {"id": "name", "header": "Name", "question": "Your name?"},
              ],
            },
          ),
        );
        await pump();
        final askedId = (emitted.single as BridgeSseQuestionAsked).id;

        final ok = await registry.replyQuestion(
          requestId: askedId,
          answers: const [
            ["Daniil"],
          ],
        );
        expect(ok, isTrue);
        expect(respondCalls.single.id, equals(201));
        final answers = (respondCalls.single.result as Map)["answers"] as Map;
        expect(
          answers["name"],
          equals({
            "answers": ["Daniil"],
          }),
        );
      },
    );

    test(
      "legacy replyQuestion cancels a typed MCP form without coercing answers",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 202,
            method: "mcpServer/elicitation/request",
            params: {
              "threadId": "t-3",
              "serverName": "fs",
              "mode": "form",
              "message": "Path?",
              "requestedSchema": {
                "type": "object",
                "properties": {
                  "path": {"type": "string"},
                },
              },
            },
          ),
        );
        await pump();
        final askedId = (emitted.single as BridgeSseQuestionAsked).id;

        await registry.replyQuestion(
          requestId: askedId,
          answers: const [
            ["/tmp/out"],
          ],
        );
        final result = respondCalls.single.result as Map;
        expect(result, {"action": "cancel"});
      },
    );

    test(
      "legacy rejectQuestion cancels a typed MCP form",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 203,
            method: "mcpServer/elicitation/request",
            params: {
              "threadId": "t-3",
              "serverName": "fs",
              "mode": "form",
              "message": "Path?",
              "requestedSchema": {
                "type": "object",
                "properties": {
                  "path": {"type": "string"},
                },
              },
            },
          ),
        );
        await pump();
        final askedId = (emitted.single as BridgeSseQuestionAsked).id;

        final ok = await registry.rejectQuestion(requestId: askedId);
        expect(ok, isTrue);
        expect((respondCalls.single.result as Map)["action"], equals("cancel"));
        expect(errorCalls, isEmpty);
      },
    );

    test(
      "rejectQuestion errors a user-input request (no decline variant)",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 204,
            method: "item/tool/requestUserInput",
            params: {
              "threadId": "t-3",
              "turnId": "turn-1",
              "itemId": "i-1",
              "questions": <Object?>[],
            },
          ),
        );
        await pump();
        final askedId = (emitted.single as BridgeSseQuestionAsked).id;

        final ok = await registry.rejectQuestion(requestId: askedId);
        expect(ok, isTrue);
        expect(respondCalls, isEmpty);
        expect(errorCalls.single.id, equals(204));
      },
    );

    test(
      "unhandled method gets a -32601 error so codex doesn't hang",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 999,
            method: "bridge/somethingNew",
            params: <String, Object?>{},
          ),
        );
        await pump();
        expect(emitted, isEmpty);
        expect(errorCalls.single.code, equals(-32601));
      },
    );

    test(
      "dispose declines every pending v2 approval so codex isn't left waiting",
      () async {
        requests.add(
          const CodexServerRequest(
            id: 300,
            method: "item/commandExecution/requestApproval",
            params: {
              "threadId": "t-1",
              "turnId": "turn-1",
              "itemId": "i-1",
              "startedAtMs": 0,
              "command": "ls",
            },
          ),
        );
        await pump();
        respondCalls.clear();

        await registry.dispose();
        expect(respondCalls, hasLength(1));
        expect(
          (respondCalls.single.result as Map)["decision"],
          equals("decline"),
        );
      },
    );
  });
}

class _RespondCall(final Object id, final Object? result);

class _RespondError(final Object id, final int code, final String message);
