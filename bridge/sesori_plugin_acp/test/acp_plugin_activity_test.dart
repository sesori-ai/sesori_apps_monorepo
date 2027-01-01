import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show Session;
import "package:test/test.dart";

/// Exercises [AcpPlugin.getActiveSessionsSummary] — the activity feed the
/// mobile app renders as the per-project "running"/"needs you" badge. The
/// stub used to return `const []`, so Cursor sessions never appeared.
void main() {
  group("AcpPlugin.getActiveSessionsSummary", () {
    late FakeAcpProcess fake;
    late AcpPlugin plugin;
    late List<BridgeSseEvent> emitted;
    const cwd = "/repo";

    setUp(() {
      fake = FakeAcpProcess();
      emitted = [];
      plugin = composeTestAcpPlugin(sesoriMcp: null, processFactory: (_) async => fake, launchDirectory: cwd);
      plugin.events.listen(emitted.add);
    });

    tearDown(() async {
      await plugin.dispose();
      await fake.close();
    });

    Future<void> pump() => Future<void>.delayed(Duration.zero);

    // Polls written frames until one with [method] appears (the handshake is
    // several awaits deep, so a single pump can race the first frame).
    Future<Map<String, dynamic>> waitForFrame(String method) async {
      for (var i = 0; i < 50; i++) {
        final matches = fake.written.where((f) => f["method"] == method);
        if (matches.isNotEmpty) return matches.last;
        await pump();
      }
      throw StateError("agent never wrote a '$method' frame");
    }

    Future<void> respond(String method, Map<String, dynamic> result) async {
      final frame = await waitForFrame(method);
      fake.emit({"jsonrpc": "2.0", "id": frame["id"], "result": result});
      await pump();
    }

    Future<String> connectAndCreateSession() async {
      final connecting = plugin.ensureConnected();
      await respond("initialize", {
        "protocolVersion": 1,
        "agentCapabilities": <String, dynamic>{},
        "authMethods": <Object?>[],
      });
      expect(await connecting, isTrue);

      final creating = plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: cwd,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      await respond("session/new", {"sessionId": "s1"});
      final session = await creating;
      return session.id;
    }

    test("idle session is not surfaced; a running turn is, then clears", () async {
      final sessionId = await connectAndCreateSession();
      expect(sessionId, "s1");

      // Created but idle -> no activity row.
      expect(plugin.getActiveSessionsSummary(), isEmpty);

      // Dispatch a prompt and withhold the session/prompt response so the turn
      // stays in flight (ACP has no turn-complete event: busy == future pending).
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: sessionId,
        parts: const [PluginPromptPart.text(text: "hi")],
        variant: null,
        agent: null,
        model: null,
      );
      await waitForFrame("session/prompt");

      final recencyUpdate = emitted.whereType<BridgeSseSessionUpdated>().single;
      final updatedSession = Session.fromJson(recencyUpdate.info);
      expect(recencyUpdate.titleChanged, isFalse);
      final updatedTime = updatedSession.time ?? fail("the recency update carries no session time");
      expect(updatedTime.updated, greaterThan(updatedTime.created));

      final running = plugin.getActiveSessionsSummary();
      expect(running, hasLength(1));
      expect(running.single.id, cwd, reason: "the single synthesized project");
      final active = running.single.activeSessions.single;
      expect(active.id, sessionId);
      expect(active.mainAgentRunning, isTrue);
      expect(active.awaitingInput, isFalse);
      expect(active.isRetrying, isFalse);
      expect(active.childSessionIds, isEmpty, reason: "ACP sessions are flat");
      expect(emitted.whereType<BridgeSseProjectUpdated>(), hasLength(1));

      // Resolve the turn -> session goes idle -> summary clears.
      await respond("session/prompt", {"stopReason": "end_turn"});
      expect(plugin.getActiveSessionsSummary(), isEmpty);
      expect(emitted.whereType<BridgeSseProjectUpdated>(), hasLength(2));
    });

    test("an answer to a prompt Sesori did not send marks the history incomplete", () async {
      final sessionId = await connectAndCreateSession();
      Future<void> answer(String text) async {
        fake.emit({
          "jsonrpc": "2.0",
          "method": "session/update",
          "params": {
            "sessionId": sessionId,
            "update": {
              "sessionUpdate": "agent_message_chunk",
              "content": {"type": "text", "text": text},
            },
          },
        });
        await pump();
      }

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: sessionId,
        parts: const [PluginPromptPart.text(text: "hi")],
        variant: null,
        agent: null,
        model: null,
      );
      await waitForFrame("session/prompt");
      await answer("own");
      await respond("session/prompt", {"stopReason": "end_turn"});
      expect(emitted.whereType<BridgeSseMessagePartDelta>(), hasLength(1));
      expect(emitted.whereType<BridgeSseSessionHistoryIncomplete>(), isEmpty);

      // Every piece marks it: the chat may be read again while the turn runs.
      await answer("other ");
      await answer("client");
      expect(
        emitted.whereType<BridgeSseSessionHistoryIncomplete>().map((event) => event.sessionID),
        [sessionId, sessionId],
      );
    });

    test("a session awaiting a permission is surfaced with awaitingInput", () async {
      final sessionId = await connectAndCreateSession();
      expect(plugin.getActiveSessionsSummary(), isEmpty);

      // A permission ask arrives for the session (the agent is blocked on the
      // user). The base registry tracks it as pending input.
      fake.emit({
        "jsonrpc": "2.0",
        "id": 99,
        "method": "session/request_permission",
        "params": {
          "sessionId": sessionId,
          "toolCall": {"toolCallId": "tc-1", "title": "Run", "kind": "execute"},
          "options": [
            {"optionId": "opt-allow-once", "name": "Allow", "kind": "allow_once"},
          ],
        },
      });
      await pump();

      final summary = plugin.getActiveSessionsSummary();
      expect(summary, hasLength(1));
      final active = summary.single.activeSessions.single;
      expect(active.id, sessionId);
      expect(active.awaitingInput, isTrue);
      expect(active.mainAgentRunning, isFalse, reason: "no prompt turn in flight");
      expect(plugin.currentWorkState, PluginWorkState.busy);
      expect(emitted.whereType<BridgeSseProjectUpdated>(), hasLength(1));

      final requestId = emitted.whereType<BridgeSsePermissionAsked>().single.requestID;
      await plugin.replyToPermission(
        requestId: requestId,
        sessionId: sessionId,
        reply: PluginPermissionReply.once,
      );
      await pump();
      expect(plugin.getActiveSessionsSummary(), isEmpty);
      expect(plugin.currentWorkState, PluginWorkState.idle);
      expect(emitted.whereType<BridgeSseProjectUpdated>(), hasLength(2));
    });

    test("deleting a session clears its pending approval work state", () async {
      final sessionId = await connectAndCreateSession();
      fake.emit({
        "jsonrpc": "2.0",
        "id": 100,
        "method": "session/request_permission",
        "params": {
          "sessionId": sessionId,
          "toolCall": {"toolCallId": "tc-delete", "title": "Run", "kind": "execute"},
          "options": [
            {"optionId": "opt-allow-once", "name": "Allow", "kind": "allow_once"},
          ],
        },
      });
      await pump();
      expect(plugin.currentWorkState, PluginWorkState.busy);

      await plugin.deleteSession(sessionId);
      await pump();

      expect(plugin.currentWorkState, PluginWorkState.idle);
      expect(await plugin.getPendingPermissions(sessionId: sessionId), isEmpty);
    });

    test("archiving a session cancels its pending approval and invalidates the summary", () async {
      final sessionId = await connectAndCreateSession();
      fake.emit({
        "jsonrpc": "2.0",
        "id": 101,
        "method": "session/request_permission",
        "params": {
          "sessionId": sessionId,
          "toolCall": {"toolCallId": "tc-archive", "title": "Run", "kind": "execute"},
          "options": [
            {"optionId": "opt-allow-once", "name": "Allow", "kind": "allow_once"},
          ],
        },
      });
      await pump();
      expect(plugin.getActiveSessionsSummary().single.activeSessions.single.awaitingInput, isTrue);

      await plugin.archiveSession(sessionId: sessionId);
      await pump();

      expect(plugin.getActiveSessionsSummary(), isEmpty);
      expect(plugin.currentWorkState, PluginWorkState.idle);
      expect(emitted.whereType<BridgeSseProjectUpdated>(), hasLength(2));
      final reply = fake.written.singleWhere((frame) => frame["id"] == 101 && frame.containsKey("result"));
      expect(reply["result"], {
        "outcome": {"outcome": "cancelled"},
      });
    });
  });
}
