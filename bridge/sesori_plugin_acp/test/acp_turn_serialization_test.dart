import "dart:async";
import "dart:convert";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

/// An [AcpPlugin] whose [applyTurnSelection] blocks on a test-controlled gate,
/// so a test can land an abort while a turn is mid-selection.
class _PromptHookPlugin({
  required super.id,
  required super.agentDisplayName,
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required super.processFactory,
  required super.sesoriMcp,
}) extends TestAcpPlugin {
  @override
  Map<String, dynamic> outboundPromptMeta({
    required String sessionId,
    required String messageId,
  }) => {
    "identity": {"sessionId": sessionId, "messageId": messageId},
  };

  Future<AcpStdioClient> borrowConnectedClient() => requireConnectedClient();
}

class _GatedSelectionPlugin({
  required super.id,
  required super.agentDisplayName,
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required super.processFactory,
  required super.sesoriMcp,
}) extends TestAcpPlugin {
  Completer<void>? selectionGate;

  /// Thrown once the gate opens, failing the turn before its dispatch.
  Object? selectionFailure;

  @override
  Future<void> applyTurnSelection({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async {
    final gate = selectionGate;
    if (gate != null) await gate.future;
    if (selectionFailure case final failure?) throw failure;
  }
}

/// Breaks when it is given a prompt, after the frame may have gone out.
class _BrokenPipeProcess() extends FakeAcpProcess {
  final _BrokenPipeSink _sink = _BrokenPipeSink();

  @override
  IOSink get stdin => _sink;

  @override
  List<Map<String, dynamic>> get written => _sink.frames;
}

class _BrokenPipeSink() extends CapturingIOSink {
  @override
  void add(List<int> data) {
    super.add(data);
    if (frames.last["method"] == "session/prompt") throw const SocketException("Broken pipe");
  }
}

class _PromptOrderedChildMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
}) extends AcpEventMapper {
  static const childMethod = "test/subagent";

  @override
  bool shouldBufferDuringPromptWrite({required AcpNotification notification}) =>
      notification.method == childMethod || super.shouldBufferDuringPromptWrite(notification: notification);

  @override
  List<BridgeSseEvent> mapExtension(AcpNotification notification) {
    if (notification.method != childMethod) return super.mapExtension(notification);
    final sessionId = notification.params["sessionId"];
    final childSessionId = notification.params["childSessionId"];
    if (sessionId is! String || childSessionId is! String) return const [];
    return mapChildSpawned(
      sessionId: sessionId,
      spawn: AcpChildSpawn(
        childSessionId: childSessionId,
        description: "Child",
        agent: pluginId,
        prompt: "Inspect",
        isBackground: true,
      ),
    );
  }
}

/// Turn-lifecycle robustness:
///
///  - prompts on one session are serialized (agents reject or drop overlapping
///    `session/prompt` requests), and the session stays busy until its LAST
///    queued turn settles;
///  - an abort drops queued-but-undispatched turns;
///  - a transiently failed resume `session/load` is retried on the next turn,
///    while a permanently unsupported one is memoized (no load loop);
///  - concurrent prompts coalesce onto a single resume-load whose replay
///    suppression covers the whole load;
///  - sessionId-less server requests attribute precisely when exactly one
///    turn is in flight.
void main() {
  group("AcpPlugin turn serialization", () {
    late FakeAcpProcess fake;
    late AcpPlugin plugin;
    final emitted = <BridgeSseEvent>[];
    final streamErrors = <Object>[];
    const cwd = "/repo";
    var promptSequence = 0;

    setUp(() {
      fake = FakeAcpProcess();
      plugin = composeTestAcpPlugin(sesoriMcp: null, processFactory: (_) async => fake, launchDirectory: cwd);
      emitted.clear();
      streamErrors.clear();
      promptSequence = 0;
      plugin.events.listen(emitted.add, onError: streamErrors.add);
    });

    tearDown(() async {
      await plugin.dispose();
      await fake.close();
    });

    Future<void> pump() => Future<void>.delayed(Duration.zero);

    List<Map<String, dynamic>> frames(String method) =>
        fake.written.where((f) => f["method"] == method).toList(growable: false);

    // Polls with a small real delay: a serialized turn's dispatch can sit
    // behind the resume-load replay drain (~250ms of wall-clock quiet time),
    // which zero-duration pumps never outlast.
    Future<Map<String, dynamic>> waitForFrameCount(String method, int count) async {
      for (var i = 0; i < 400; i++) {
        final matches = frames(method);
        if (matches.length >= count) return matches[count - 1];
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      throw StateError("agent never wrote $count '$method' frame(s)");
    }

    Future<Map<String, dynamic>> waitForFrame(String method) => waitForFrameCount(method, 1);

    void respondTo(Map<String, dynamic> frame, Map<String, dynamic> result) {
      fake.emit({"jsonrpc": "2.0", "id": frame["id"], "result": result});
    }

    Future<void> connect({bool loadSession = false}) async {
      final connecting = plugin.ensureConnected();
      final frame = await waitForFrame("initialize");
      respondTo(frame, {
        "protocolVersion": 1,
        "agentCapabilities": {"loadSession": loadSession},
        "authMethods": <Object?>[],
      });
      expect(await connecting, isTrue);
    }

    Future<String> createSession(String directory, String sessionId) async {
      final creating = plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: directory,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      final newFrames = frames("session/new").length;
      final frame = await waitForFrameCount("session/new", newFrames + 1);
      respondTo(frame, {"sessionId": sessionId});
      final session = await creating;
      return session.id;
    }

    Future<String> sendPrompt(String sessionId, String text) async {
      final promptId = "prompt-${++promptSequence}";
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: promptId,
        sessionId: sessionId,
        parts: [PluginPromptPart.text(text: text)],
        variant: null,
        agent: null,
        model: null,
      );
      return promptId;
    }

    int busyCount() => emitted.whereType<BridgeSseSessionStatus>().length;
    int idleCount() => emitted.whereType<BridgeSseSessionIdle>().length;
    Iterable<PluginMessageError> errorRows(List<BridgeSseEvent> events) =>
        events.whereType<BridgeSseMessageUpdated>().map((event) => event.info).whereType<PluginMessageError>();

    test("prompt hooks expose live client and preserve prompt identity", () async {
      final configurationTracker = AcpSessionConfigurationTracker();
      final commandTracker = AcpCommandTracker(selectionCommands: const {});
      final childSessionTracker = AcpChildSessionTracker();
      final hookPlugin = _PromptHookPlugin(
        sesoriMcp: null,
        id: "acp",
        agentDisplayName: "ACP",
        launchSpec: const AcpLaunchSpec(includeParentEnvironment: true, command: "agent", args: ["acp"]),
        launchDirectory: cwd,
        childSessionTracker: childSessionTracker,
        eventMapper: AcpEventMapper(
          launchDirectory: cwd,
          pluginId: "acp",
          configurationTracker: configurationTracker,
          childSessions: childSessionTracker,
        ),
        commandTracker: commandTracker,
        processFactory: (_) async => fake,
      );
      await plugin.dispose();
      plugin = hookPlugin;
      plugin.events.listen(emitted.add, onError: streamErrors.add);

      final borrowing = hookPlugin.borrowConnectedClient();
      respondTo(await waitForFrame("initialize"), {
        "protocolVersion": 1,
        "agentCapabilities": {"loadSession": false},
        "authMethods": <Object?>[],
      });
      expect(await borrowing, same(hookPlugin.client));
      final sessionId = await createSession(cwd, "s1");
      final firstId = await sendPrompt(sessionId, "first");
      final first = await waitForFrameCount("session/prompt", 1);

      expect((first["params"] as Map)["_meta"], {
        "identity": {"sessionId": sessionId, "messageId": "$firstId-user"},
      });
      expect(
        emitted
            .whereType<BridgeSseMessageUpdated>()
            .where(
              (event) => switch (event.info) {
                PluginMessageUser(promptId: final id) => id == firstId,
                _ => false,
              },
            )
            .single
            .info
            .id,
        "$firstId-user",
      );
      respondTo(first, {"stopReason": "end_turn"});
    });

    test("a prompt becomes a user message only when its ACP frame is dispatched", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");
      emitted.clear();

      final promptId = await sendPrompt(sessionId, "visible on dispatch");
      final prompt = await waitForFrame("session/prompt");

      final message = emitted.whereType<BridgeSseMessageUpdated>().single;
      expect(message.info, isA<PluginMessageUser>());
      expect((message.info as PluginMessageUser).promptId, promptId);
      expect(
        emitted.whereType<BridgeSseMessagePartUpdated>().single.part.text,
        "visible on dispatch",
      );
      final queueUpdates = emitted.whereType<BridgeSseQueuedPromptsUpdated>().toList();
      expect(queueUpdates.first.prompts.single.id, promptId);
      expect(queueUpdates.last.prompts, isEmpty);
      expect(emitted.indexOf(message), lessThan(emitted.indexOf(queueUpdates.last)));

      respondTo(prompt, {"stopReason": "end_turn"});
    });

    test("a prompt's adjacent text parts reach the agent and its message a blank line apart", () async {
      const note = 'Attached file "a.txt": `/u/a.txt`';
      const joined = "Read this exactly.\n\n$note";
      await connect();
      final sessionId = await createSession(cwd, "s1");
      emitted.clear();

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-joined",
        sessionId: sessionId,
        parts: const [
          PluginPromptPart.text(text: "Read this exactly."),
          PluginPromptPart.text(text: " "),
          PluginPromptPart.text(text: note),
          PluginPromptPart.fileData(mime: "image/png", base64: "AA==", filename: "shot.png"),
          PluginPromptPart.text(text: 'Attached file "b.txt": `/u/b.txt`'),
        ],
        variant: null,
        agent: null,
        model: null,
      );
      final prompt = await waitForFrame("session/prompt");

      final content = (prompt["params"] as Map)["prompt"] as List;
      expect(content.map((block) => (block as Map)["type"]), ["text", "image", "text"]);
      expect((content.first as Map)["text"], joined);
      expect((content.last as Map)["text"], 'Attached file "b.txt": `/u/b.txt`');
      final parts = emitted.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part).toList();
      expect(parts.map((part) => part.type), [
        PluginMessagePartType.text,
        PluginMessagePartType.file,
        PluginMessagePartType.text,
      ]);
      expect(parts.first.text, joined);
      expect(parts.last.text, 'Attached file "b.txt": `/u/b.txt`');

      respondTo(prompt, {"stopReason": "end_turn"});
    });

    test("agent output after prompt admission follows the accepted user message", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");
      emitted.clear();

      final promptId = await sendPrompt(sessionId, "ordered prompt");
      final prompt = await waitForFrame("session/prompt");
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": sessionId,
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "fast reply"},
          },
        },
      });
      for (var i = 0; i < 20 && emitted.whereType<BridgeSseMessageUpdated>().length < 2; i++) {
        await pump();
      }

      final messages = emitted.whereType<BridgeSseMessageUpdated>().toList();
      expect(messages.map((event) => event.info.runtimeType), [PluginMessageUser, PluginMessageAssistant]);
      expect((messages.first.info as PluginMessageUser).promptId, promptId);
      expect(messages.last.info.id, "$promptId-user-assistant-a0");

      respondTo(prompt, {"stopReason": "end_turn"});
    });

    test("a permission after prompt admission follows its accepted user and tool", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");
      emitted.clear();

      await sendPrompt(sessionId, "permission ordering");
      final prompt = await waitForFrame("session/prompt");
      fake.emit({
        "jsonrpc": "2.0",
        "method": AcpMethods.sessionUpdate,
        "params": {
          "sessionId": sessionId,
          "update": {
            "sessionUpdate": "tool_call",
            "toolCallId": "tool-1",
            "kind": "execute",
            "title": "Run command",
            "status": "pending",
          },
        },
      });
      fake.emit({
        "jsonrpc": "2.0",
        "id": 90,
        "method": AcpMethods.sessionRequestPermission,
        "params": {
          "sessionId": sessionId,
          "toolCall": {"toolCallId": "tool-1", "title": "Run command", "kind": "execute"},
          "options": [
            {"optionId": "reject", "name": "Reject", "kind": "reject_once"},
          ],
        },
      });
      for (var i = 0; i < 20 && emitted.whereType<BridgeSsePermissionAsked>().isEmpty; i++) {
        await pump();
      }

      final user = emitted.whereType<BridgeSseMessageUpdated>().singleWhere((event) => event.info is PluginMessageUser);
      final tool = emitted.whereType<BridgeSseMessagePartUpdated>().singleWhere(
        (event) => event.part.type == PluginMessagePartType.tool,
      );
      final permission = emitted.whereType<BridgeSsePermissionAsked>().single;
      expect(emitted.indexOf(user), lessThan(emitted.indexOf(tool)));
      expect(emitted.indexOf(tool), lessThan(emitted.indexOf(permission)));

      await plugin.replyToPermission(
        requestId: permission.requestID,
        sessionId: sessionId,
        reply: PluginPermissionReply.reject,
      );
      respondTo(prompt, {"stopReason": "end_turn"});
    });

    test("aborting an accepted turn settles its pending permission", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");
      emitted.clear();

      await sendPrompt(sessionId, "cancel permission");
      final prompt = await waitForFrame("session/prompt");
      fake.emit({
        "jsonrpc": "2.0",
        "id": 92,
        "method": AcpMethods.sessionRequestPermission,
        "params": {
          "sessionId": sessionId,
          "toolCall": {"toolCallId": "tool-1", "title": "Run command", "kind": "execute"},
          "options": [
            {"optionId": "reject", "name": "Reject", "kind": "reject_once"},
          ],
        },
      });
      for (var i = 0; i < 20 && emitted.whereType<BridgeSsePermissionAsked>().isEmpty; i++) {
        await pump();
      }

      await plugin.abortSession(
        sessionId: sessionId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      for (var i = 0; i < 20 && !fake.written.any((frame) => frame["id"] == 92); i++) {
        await pump();
      }

      final permission = emitted.whereType<BridgeSsePermissionAsked>().single;
      final cancellation = emitted.whereType<BridgeSsePermissionReplied>().single;
      expect(emitted.indexOf(permission), lessThan(emitted.indexOf(cancellation)));
      expect(await plugin.getPendingPermissions(sessionId: sessionId), isEmpty);
      final response = fake.written.singleWhere((frame) => frame["id"] == 92);
      expect((response["result"] as Map)["outcome"], {"outcome": "cancelled"});

      respondTo(prompt, {"stopReason": "end_turn"});
    });

    test("an ended turn retires its session's abandoned permission and sends no answer", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");
      final otherSessionId = await createSession(cwd, "s2");
      emitted.clear();

      await sendPrompt(sessionId, "abandoned permission");
      final prompt = await waitForFrame("session/prompt");
      for (final (id, owner) in [(93, sessionId), (94, otherSessionId)]) {
        fake.emit({
          "jsonrpc": "2.0",
          "id": id,
          "method": AcpMethods.sessionRequestPermission,
          "params": {
            "sessionId": owner,
            "toolCall": {"toolCallId": "tool-$id", "title": "Run command", "kind": "execute"},
            "options": [
              {"optionId": "allow", "name": "Allow", "kind": "allow_once"},
            ],
          },
        });
      }
      for (var i = 0; i < 20 && emitted.whereType<BridgeSsePermissionAsked>().length < 2; i++) {
        await pump();
      }
      final abandoned = (await plugin.getPendingPermissions(sessionId: sessionId)).single;

      respondTo(prompt, {"stopReason": "end_turn"});
      for (var i = 0; i < 20 && idleCount() == 0; i++) {
        await pump();
      }

      expect(await plugin.getPendingPermissions(sessionId: sessionId), isEmpty);
      expect(await plugin.getPendingPermissions(sessionId: otherSessionId), hasLength(1));
      final clearing = emitted.whereType<BridgeSsePermissionReplied>().single;
      expect(clearing.requestID, abandoned.id);
      expect(emitted.indexOf(clearing), lessThan(emitted.indexOf(emitted.whereType<BridgeSseSessionIdle>().first)));
      await plugin.replyToPermission(
        requestId: abandoned.id,
        sessionId: sessionId,
        reply: PluginPermissionReply.once,
      );
      await pump();
      expect(fake.written.where((frame) => frame["id"] == 93), isEmpty);
      expect(emitted.whereType<BridgeSsePermissionReplied>(), hasLength(1));
    });

    test("a prompt-ordered lifecycle extension stays behind its accepted user message", () async {
      final configurationTracker = AcpSessionConfigurationTracker();
      final commandTracker = AcpCommandTracker(selectionCommands: const {});
      final childSessionTracker = AcpChildSessionTracker();
      final mapper = _PromptOrderedChildMapper(
        launchDirectory: cwd,
        pluginId: "acp",
        configurationTracker: configurationTracker,
        childSessions: childSessionTracker,
      );
      final orderedPlugin = TestAcpPlugin(
        sesoriMcp: null,
        id: "acp",
        agentDisplayName: "ACP",
        launchSpec: const AcpLaunchSpec(command: "agent", args: ["acp"], includeParentEnvironment: true),
        launchDirectory: cwd,
        childSessionTracker: childSessionTracker,
        eventMapper: mapper,
        commandTracker: commandTracker,
        processFactory: (_) async => fake,
      );
      await plugin.dispose();
      plugin = orderedPlugin;
      plugin.events.listen(emitted.add, onError: streamErrors.add);

      await connect();
      final sessionId = await createSession(cwd, "s1");
      emitted.clear();
      await sendPrompt(sessionId, "start a child");
      final prompt = await waitForFrame("session/prompt");
      fake.emit({
        "jsonrpc": "2.0",
        "method": _PromptOrderedChildMapper.childMethod,
        "params": {"sessionId": sessionId, "childSessionId": "child"},
      });
      for (var index = 0; index < 20 && emitted.whereType<BridgeSseSessionCreated>().isEmpty; index++) {
        await pump();
      }

      final userIndex = emitted.indexWhere(
        (event) => event is BridgeSseMessageUpdated && event.info is PluginMessageUser,
      );
      final childIndex = emitted.indexWhere(
        (event) => event is BridgeSseSessionCreated && event.info["id"] == "child",
      );
      expect(userIndex, greaterThanOrEqualTo(0));
      expect(childIndex, greaterThan(userIndex));
      respondTo(prompt, {"stopReason": "end_turn"});
    });

    test("a sessionless permission keeps its active-turn attribution", () async {
      await connect();
      final firstSessionId = await createSession(cwd, "s1");
      final secondSessionId = await createSession(cwd, "s2");
      emitted.clear();

      await sendPrompt(firstSessionId, "first session");
      final firstPrompt = await waitForFrameCount("session/prompt", 1);
      fake.emit({
        "jsonrpc": "2.0",
        "id": 91,
        "method": AcpMethods.sessionRequestPermission,
        "params": {
          "toolCall": {"toolCallId": "tool-1", "title": "Run command", "kind": "execute"},
          "options": [
            {"optionId": "reject", "name": "Reject", "kind": "reject_once"},
          ],
        },
      });
      for (var i = 0; i < 20 && emitted.whereType<BridgeSsePermissionAsked>().isEmpty; i++) {
        await pump();
      }
      final permission = emitted.whereType<BridgeSsePermissionAsked>().single;

      await sendPrompt(secondSessionId, "second session");
      final secondPrompt = await waitForFrameCount("session/prompt", 2);
      await pump();
      expect(permission.sessionID, firstSessionId);
      await plugin.replyToPermission(
        requestId: permission.requestID,
        sessionId: firstSessionId,
        reply: PluginPermissionReply.reject,
      );
      respondTo(firstPrompt, {"stopReason": "end_turn"});
      respondTo(secondPrompt, {"stopReason": "end_turn"});
    });

    test("a nested permission uses its exact tool-call session instead of the active turn", () async {
      await connect();
      final firstSessionId = await createSession(cwd, "s1");
      final secondSessionId = await createSession(cwd, "s2");
      await sendPrompt(secondSessionId, "keep active");
      final activePrompt = await waitForFrame("session/prompt");
      plugin.handleAgentNotification(
        AcpNotification(
          method: AcpMethods.sessionUpdate,
          params: {
            "sessionId": firstSessionId,
            "update": {
              "sessionUpdate": "tool_call",
              "toolCallId": "shared-shape",
              "title": "Run command",
              "kind": "execute",
            },
          },
        ),
      );
      emitted.clear();

      fake.emit({
        "jsonrpc": "2.0",
        "id": 9001,
        "method": AcpMethods.sessionRequestPermission,
        "params": {
          "toolCall": {"toolCallId": "shared-shape", "title": "Run command", "kind": "execute"},
          "options": [
            {"optionId": "reject", "name": "Reject", "kind": "reject_once"},
          ],
        },
      });
      for (var index = 0; index < 20 && emitted.whereType<BridgeSsePermissionAsked>().isEmpty; index++) {
        await pump();
      }

      final permission = emitted.whereType<BridgeSsePermissionAsked>().single;
      expect(permission.sessionID, firstSessionId);
      await plugin.replyToPermission(
        requestId: permission.requestID,
        sessionId: firstSessionId,
        reply: PluginPermissionReply.reject,
      );
      respondTo(activePrompt, {"stopReason": "end_turn"});
    });

    test("an ambiguous nested permission cannot fall back to the active turn", () async {
      await connect();
      final firstSessionId = await createSession(cwd, "s1");
      final secondSessionId = await createSession(cwd, "s2");
      await sendPrompt(secondSessionId, "keep active");
      final activePrompt = await waitForFrame("session/prompt");
      for (final sessionId in [firstSessionId, secondSessionId]) {
        plugin.handleAgentNotification(
          AcpNotification(
            method: AcpMethods.sessionUpdate,
            params: {
              "sessionId": sessionId,
              "update": {
                "sessionUpdate": "tool_call",
                "toolCallId": "ambiguous",
                "title": "Run command",
                "kind": "execute",
              },
            },
          ),
        );
      }
      emitted.clear();

      fake.emit({
        "jsonrpc": "2.0",
        "id": 9002,
        "method": AcpMethods.sessionRequestPermission,
        "params": {
          "toolCall": {"toolCallId": "ambiguous", "title": "Run command", "kind": "execute"},
          "options": [
            {"optionId": "reject", "name": "Reject", "kind": "reject_once"},
          ],
        },
      });
      for (var index = 0; index < 20 && !fake.written.any((frame) => frame["id"] == 9002); index++) {
        await pump();
      }

      expect(emitted.whereType<BridgeSsePermissionAsked>(), isEmpty);
      final response = fake.written.singleWhere((frame) => frame["id"] == 9002);
      expect((response["result"] as Map)["outcome"], {"outcome": "cancelled"});
      respondTo(activePrompt, {"stopReason": "end_turn"});
    });

    test("a queued prompt message uses its dispatch time", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");
      final firstPromptId = await sendPrompt(sessionId, "first");
      final first = await waitForFrame("session/prompt");
      final secondPromptId = await sendPrompt(sessionId, "second");
      final queuedAt = (await plugin.getQueuedPrompts(sessionId: sessionId))
          .singleWhere((prompt) => prompt.id == secondPromptId)
          .createdAt;

      await Future<void>.delayed(const Duration(milliseconds: 2));
      respondTo(first, {"stopReason": "end_turn"});
      final second = await waitForFrameCount("session/prompt", 2);
      await pump();

      final secondMessage = emitted.whereType<BridgeSseMessageUpdated>().singleWhere(
        (event) => switch (event.info) {
          PluginMessageUser(promptId: final id) => id == secondPromptId,
          _ => false,
        },
      );
      expect(secondMessage.info.time?.created, greaterThan(queuedAt));

      expect(firstPromptId, isNot(secondPromptId));
      respondTo(second, {"stopReason": "end_turn"});
    });

    test("an initial create prompt emits its user-visible text only once", () async {
      await connect();
      emitted.clear();

      final creating = plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: cwd,
        parentSessionId: null,
        parts: [
          const PluginPromptPart.text(text: "[SYSTEM CONTEXT — IMPORTANT] internal"),
          const PluginPromptPart.text(text: "visible prompt"),
        ],
        userVisibleText: "visible prompt",
        variant: null,
        agent: null,
        model: null,
      );
      final frame = await waitForFrame("session/new");
      respondTo(frame, {"sessionId": "s1"});
      await creating;
      await pump();

      final created = emitted.whereType<BridgeSseSessionCreated>().single;
      expect(created.info["id"], "s1");
      final message = emitted.whereType<BridgeSseMessageUpdated>().single;
      expect(message.info, isA<PluginMessageUser>());
      final part = emitted.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.text, "visible prompt");
      expect(part.text, isNot(contains("SYSTEM CONTEXT")));

      final prompt = await waitForFrame("session/prompt");
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": "s1",
          "update": {
            "sessionUpdate": "user_message_chunk",
            "content": {"type": "text", "text": "visible prompt"},
          },
        },
      });
      await pump();

      expect(emitted.whereType<BridgeSseMessageUpdated>(), hasLength(1));
      expect(emitted.whereType<BridgeSseMessagePartUpdated>(), hasLength(1));
      respondTo(prompt, {"stopReason": "end_turn"});
    });

    test("an initial create prompt sends its adjacent text parts as one block, a blank line apart", () async {
      const note = 'Attached file "a.txt": `/u/a.txt`';
      await connect();

      final creating = plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: cwd,
        parentSessionId: null,
        parts: const [
          PluginPromptPart.text(text: "[SYSTEM CONTEXT — IMPORTANT] internal\n---\n"),
          PluginPromptPart.text(text: "visible prompt"),
          PluginPromptPart.text(text: note),
        ],
        userVisibleText: "visible prompt\n\n$note",
        variant: null,
        agent: null,
        model: null,
      );
      respondTo(await waitForFrame("session/new"), {"sessionId": "s1"});
      await creating;

      final prompt = await waitForFrame("session/prompt");
      final content = (prompt["params"] as Map)["prompt"] as List;
      expect(content, [
        {"type": "text", "text": "[SYSTEM CONTEXT — IMPORTANT] internal\n---\n\n\nvisible prompt\n\n$note"},
      ]);
      respondTo(prompt, {"stopReason": "end_turn"});
    });

    for (final attachmentOnly in [false, true]) {
      test(
        "an initial ${attachmentOnly ? "attachment-only" : "mixed"} prompt dispatches and projects images",
        () async {
          await connect();
          emitted.clear();

          final creating = plugin.createSession(
            accountId: null,
            origin: PluginPromptOrigin.user,
            fastMode: false,
            directory: cwd,
            parentSessionId: null,
            parts: [
              const PluginPromptPart.text(text: "[SYSTEM CONTEXT — IMPORTANT] internal"),
              if (!attachmentOnly) const PluginPromptPart.text(text: "visible prompt"),
              const PluginPromptPart.fileData(
                mime: "image/png",
                base64: "AA==",
                filename: "/private/image.png",
              ),
            ],
            userVisibleText: attachmentOnly ? null : "visible prompt",
            variant: null,
            agent: null,
            model: null,
          );
          respondTo(await waitForFrame("session/new"), {"sessionId": "s1"});
          await creating;

          final prompt = await waitForFrame("session/prompt");
          final content = (prompt["params"] as Map)["prompt"] as List;
          expect(content.where((block) => (block as Map)["type"] == "image"), hasLength(1));
          final projected = emitted.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part).toList();
          expect(projected.map((part) => part.type), [
            if (!attachmentOnly) PluginMessagePartType.text,
            PluginMessagePartType.file,
          ]);
          expect(
            projected.where((part) => part.type == PluginMessagePartType.file).single.attachment,
            isA<PluginMessageAttachmentInlineImage>(),
          );
          expect(emitted.toString(), isNot(contains("SYSTEM CONTEXT")));
          expect(emitted.toString(), isNot(contains("/private/image.png")));
          respondTo(prompt, {"stopReason": "end_turn"});
        },
      );
    }

    test("a command emits only its user-visible arguments", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");
      emitted.clear();

      await plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: sessionId,
        command: "review",
        arguments: "[SYSTEM CONTEXT — IMPORTANT] internal\n\nuser arguments",
        userVisibleArguments: "user arguments",
        variant: null,
        agent: null,
        model: null,
      );
      await pump();

      final message = emitted.whereType<BridgeSseMessageUpdated>().single;
      expect(message.info, isA<PluginMessageUser>());
      final part = emitted.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.text, "/review user arguments");
      expect(part.text, isNot(contains("SYSTEM CONTEXT")));

      final prompt = await waitForFrame("session/prompt");
      expect(prompt.toString(), contains("SYSTEM CONTEXT"));
      respondTo(prompt, {"stopReason": "end_turn"});
    });

    test("a completed prompt emits a final text snapshot before idle", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");
      emitted.clear();

      await sendPrompt(sessionId, "describe it");
      final prompt = await waitForFrame("session/prompt");
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": sessionId,
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "The image shows "},
          },
        },
      });
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": sessionId,
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "a garden."},
          },
        },
      });
      respondTo(prompt, {"stopReason": "end_turn"});
      for (var i = 0; i < 20 && idleCount() == 0; i++) {
        await pump();
      }

      final assistantParts = emitted
          .whereType<BridgeSseMessagePartUpdated>()
          .map((event) => event.part)
          .where((part) => part.messageID.contains("-assistant"))
          .toList();
      expect(assistantParts.map((part) => part.text), ["", "The image shows a garden."]);
      final snapshotIndex = emitted.indexWhere(
        (event) => event is BridgeSseMessagePartUpdated && event.part.text == "The image shows a garden.",
      );
      final idleIndex = emitted.indexWhere((event) => event is BridgeSseSessionIdle);
      expect(snapshotIndex, greaterThanOrEqualTo(0));
      expect(idleIndex, greaterThan(snapshotIndex));
    });

    test("a failed prompt still emits a final partial text snapshot", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");
      emitted.clear();

      await sendPrompt(sessionId, "describe it");
      final prompt = await waitForFrame("session/prompt");
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": sessionId,
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "Partial answer"},
          },
        },
      });
      fake.emit({
        "jsonrpc": "2.0",
        "id": prompt["id"],
        "error": {"code": -32000, "message": "agent failed"},
      });
      for (var i = 0; i < 20 && idleCount() == 0; i++) {
        await pump();
      }

      expect(
        emitted.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.text),
        contains("Partial answer"),
      );
      expect(emitted.whereType<BridgeSseSessionError>(), hasLength(1));
    });

    test("active-turn follow-ups cancel before replacement dispatch", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");

      await sendPrompt(sessionId, "first");
      final firstPrompt = await waitForFrame("session/prompt");
      expect(busyCount(), 1);

      final secondPromptId = await sendPrompt(sessionId, "second");
      final cancel = await waitForFrame("session/cancel");
      expect(cancel["params"], {"sessionId": sessionId});
      for (var i = 0; i < 10; i++) {
        await pump();
      }
      expect(
        frames("session/prompt"),
        hasLength(1),
        reason: "the second prompt must wait for cancellation to settle",
      );
      expect((await plugin.getQueuedPrompts(sessionId: sessionId)).single.id, secondPromptId);
      expect(
        emitted.whereType<BridgeSseMessageUpdated>().where(
          (event) => switch (event.info) {
            PluginMessageUser(promptId: final id) => id == secondPromptId,
            _ => false,
          },
        ),
        isEmpty,
        reason: "an adapter-owned prompt must remain queued, not sent",
      );
      expect(busyCount(), 1, reason: "queued turn keeps the one busy signal");
      expect(idleCount(), 0);

      respondTo(firstPrompt, {"stopReason": "cancelled"});
      final secondPrompt = await waitForFrameCount("session/prompt", 2);
      expect((secondPrompt["params"] as Map)["sessionId"], sessionId);
      await pump();
      expect(await plugin.getQueuedPrompts(sessionId: sessionId), isEmpty);
      expect(
        emitted
            .whereType<BridgeSseQueuedPromptsUpdated>()
            .expand((event) => event.prompts)
            .where((prompt) => prompt.id == secondPromptId)
            .map((prompt) => prompt.dispatchState),
        [PluginQueuedPromptDispatchState.queued, PluginQueuedPromptDispatchState.dispatched],
      );
      expect(await plugin.cancelQueuedPrompt(sessionId: sessionId, promptId: secondPromptId), isFalse);
      expect(
        emitted
            .whereType<BridgeSseMessageUpdated>()
            .singleWhere(
              (event) => switch (event.info) {
                PluginMessageUser(promptId: final id) => id == secondPromptId,
                _ => false,
              },
            )
            .info,
        isA<PluginMessageUser>().having((info) => info.promptId, "promptId", secondPromptId),
      );
      expect(
        idleCount(),
        0,
        reason: "the session is still busy while the queued turn runs",
      );
      expect(
        plugin.getActiveSessionsSummary().single.activeSessions.single.mainAgentRunning,
        isTrue,
      );

      respondTo(secondPrompt, {"stopReason": "end_turn"});
      await pump();
      await pump();
      expect(idleCount(), 1, reason: "idle only after the last queued turn settles");
      expect(errorRows(emitted), isEmpty, reason: "a follow-up's cancel is not the user's stop");
      expect(plugin.getActiveSessionsSummary(), isEmpty);
      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("a Sesori notice during a running tool is deferred: never queued, never cancelling the turn", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");

      await sendPrompt(sessionId, "run the long build");
      final firstPrompt = await waitForFrame("session/prompt");
      fake.emit({
        "jsonrpc": "2.0",
        "method": AcpMethods.sessionUpdate,
        "params": {
          "sessionId": sessionId,
          "update": {
            "sessionUpdate": "tool_call",
            "toolCallId": "tool-1",
            "kind": "execute",
            "title": "Run build",
            "status": "in_progress",
          },
        },
      });
      await pump();

      await expectLater(
        plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.sesori,
          fastMode: false,
          promptId: "notice-1",
          sessionId: sessionId,
          parts: [const PluginPromptPart.text(text: "[SESORI NOTICE] a PR got a comment")],
          variant: null,
          agent: null,
          model: null,
        ),
        throwsA(isA<PluginPromptDeferredException>()),
      );
      for (var i = 0; i < 10; i++) {
        await pump();
      }
      expect(frames("session/cancel"), isEmpty, reason: "a notice never cancels the agent's running work");
      expect(await plugin.getQueuedPrompts(sessionId: sessionId), isEmpty, reason: "nothing waits in the harness");

      respondTo(firstPrompt, {"stopReason": "end_turn"});
      await pump();
      await pump();
      expect(frames("session/prompt"), hasLength(1), reason: "the caller sends it again at the idle");
      expect(frames("session/cancel"), isEmpty);
      expect(errorRows(emitted), isEmpty);
    });

    test("a Sesori notice to an idle session goes out at once", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.sesori,
        fastMode: false,
        promptId: "notice-1",
        sessionId: sessionId,
        parts: [const PluginPromptPart.text(text: "[SESORI NOTICE] a PR got a comment")],
        variant: null,
        agent: null,
        model: null,
      );

      final noticePrompt = await waitForFrame("session/prompt");
      expect(jsonEncode(noticePrompt["params"]), contains("[SESORI NOTICE] a PR got a comment"));
    });

    test("a queued prompt's preview keeps its text parts a blank line apart, in order", () async {
      const note = 'Attached file "a.txt": `/u/a.txt`';
      await connect();
      final sessionId = await createSession(cwd, "s1");

      await sendPrompt(sessionId, "first");
      await waitForFrame("session/prompt");
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-queued-note",
        sessionId: sessionId,
        parts: const [
          PluginPromptPart.text(text: "Read this exactly."),
          PluginPromptPart.fileData(mime: "image/png", base64: "AA==", filename: "shot.png"),
          PluginPromptPart.text(text: note),
        ],
        variant: null,
        agent: null,
        model: null,
      );

      final queued = (await plugin.getQueuedPrompts(sessionId: sessionId)).single;
      expect(queued.text, "Read this exactly.\n\n$note");
    });

    test("a queued prompt can be cancelled before ACP dispatch", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");

      await sendPrompt(sessionId, "first");
      final firstPrompt = await waitForFrame("session/prompt");
      final queuedPromptId = await sendPrompt(sessionId, "cancel me");
      expect((await plugin.getQueuedPrompts(sessionId: sessionId)).single.id, queuedPromptId);
      expect(
        (await plugin.getQueuedPrompts(sessionId: sessionId)).single.dispatchState,
        PluginQueuedPromptDispatchState.queued,
      );

      expect(
        await plugin.cancelQueuedPrompt(sessionId: sessionId, promptId: queuedPromptId),
        isTrue,
      );
      expect(await plugin.getQueuedPrompts(sessionId: sessionId), isEmpty);

      respondTo(firstPrompt, {"stopReason": "end_turn"});
      for (var i = 0; i < 10; i++) {
        await pump();
      }
      expect(frames("session/prompt"), hasLength(1));
      expect(
        emitted.whereType<BridgeSseMessageUpdated>().where(
          (event) => switch (event.info) {
            PluginMessageUser(promptId: final id) => id == queuedPromptId,
            _ => false,
          },
        ),
        isEmpty,
      );
    });

    test("queued reconnect authentication failure surfaces on the event stream", () async {
      var processStarts = 0;
      await plugin.dispose();
      plugin = composeTestAcpPlugin(
        sesoriMcp: null,
        launchDirectory: cwd,
        processFactory: (_) async {
          processStarts++;
          if (processStarts == 1) return fake;
          throw const PluginAuthenticationRequiredException(
            operation: "authenticate",
            actionHint: "Authenticate locally.",
            recovery: PluginAuthenticationRecovery.login,
          );
        },
      );
      plugin.events.listen(emitted.add, onError: streamErrors.add);
      await connect();
      final sessionId = await createSession(cwd, "s1");

      await sendPrompt(sessionId, "first");
      await waitForFrame("session/prompt");
      expect(plugin.currentWorkState, PluginWorkState.busy);
      await sendPrompt(sessionId, "queued");
      await plugin.resetConnectionAfterExit();
      for (var i = 0; i < 20 && streamErrors.isEmpty; i++) {
        await pump();
      }

      expect(streamErrors, contains(isA<PluginAuthenticationRequiredException>()));
      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("a queued turn that cannot reach the agent ends in one failed row with the sign-in hint", () async {
      var processStarts = 0;
      await plugin.dispose();
      plugin = composeTestAcpPlugin(
        sesoriMcp: null,
        launchDirectory: cwd,
        processFactory: (_) async {
          processStarts++;
          if (processStarts == 1) return fake;
          throw const PluginAuthenticationRequiredException(
            operation: "authenticate",
            actionHint: "Authenticate locally.",
            recovery: PluginAuthenticationRecovery.login,
          );
        },
      );
      plugin.events.listen(emitted.add, onError: streamErrors.add);
      await connect();
      final sessionId = await createSession(cwd, "s1");

      await sendPrompt(sessionId, "first");
      await waitForFrame("session/prompt");
      await sendPrompt(sessionId, "queued");
      await plugin.resetConnectionAfterExit();
      for (var i = 0; i < 20 && emitted.whereType<BridgeSseSessionError>().length < 2; i++) {
        await pump();
      }

      // The in-flight first prompt fails with the dead client; the queued one
      // gets its own row rather than overwriting the first one's.
      final rows = errorRows(emitted).toList();
      expect(rows.map((row) => row.id).toSet(), hasLength(2));
      final failed = rows.singleWhere((row) => row.errorMessage == "Authenticate locally.");
      expect(failed.sessionID, sessionId);
      expect(failed.kind, PluginErrorKind.failure);
      expect(
        emitted
            .whereType<BridgeSseMessageUpdated>()
            .map((event) => event.info)
            .whereType<PluginMessageUser>()
            .where((user) => user.promptId != null),
        hasLength(2),
      );
    });

    test("abort drops queued-but-undispatched turns", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");

      await sendPrompt(sessionId, "first");
      final firstPrompt = await waitForFrame("session/prompt");
      await sendPrompt(sessionId, "queued");

      await plugin.abortSession(
        sessionId: sessionId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      expect(
        frames("session/cancel"),
        hasLength(2),
        reason: "the queued follow-up and explicit abort each cancel the active turn",
      );

      // The agent honours the cancel by ending the in-flight turn.
      respondTo(firstPrompt, {"stopReason": "cancelled"});
      for (var i = 0; i < 10; i++) {
        await pump();
      }

      expect(
        frames("session/prompt"),
        hasLength(1),
        reason: "the queued turn must not dispatch after an abort",
      );
      expect(idleCount(), 1, reason: "queue accounting settles to idle");
      expect(emitted.whereType<BridgeSseSessionError>(), isEmpty);
      expect(plugin.getActiveSessionsSummary(), isEmpty);
      expect(
        errorRows(emitted).map((row) => row.kind),
        [PluginErrorKind.stopped],
        reason: "only the stopped turn that ran ends with a row; the dropped one never started",
      );
    });

    for (final ending in const ["a rejected prompt", "a transport exit"]) {
      test("a user stop whose prompt then ends in $ending shows the stopped row, no failure", () async {
        await connect();
        final sessionId = await createSession(cwd, "s1");
        await sendPrompt(sessionId, "long task");
        final prompt = await waitForFrame("session/prompt");
        await pump();

        await plugin.abortSession(
          sessionId: sessionId,
          subAgents: PluginAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          knownSubAgentSessionIds: const {},
        );
        if (ending == "a rejected prompt") {
          fake.emit({
            "jsonrpc": "2.0",
            "id": prompt["id"],
            "error": {"code": -32603, "message": "Internal error"},
          });
        } else {
          await plugin.resetConnectionAfterExit();
        }
        for (var i = 0; i < 20 && idleCount() == 0; i++) {
          await pump();
        }

        expect(errorRows(emitted).map((row) => row.kind), [PluginErrorKind.stopped]);
        expect(emitted.whereType<BridgeSseSessionError>(), isEmpty);
      });
    }

    test("a user stop ends the cancelled turn with one stopped row under what it streamed", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");
      await sendPrompt(sessionId, "long task");
      final prompt = await waitForFrame("session/prompt");
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": sessionId,
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "Partial answer"},
          },
        },
      });
      await pump();

      await plugin.abortSession(
        sessionId: sessionId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      respondTo(prompt, {"stopReason": "cancelled"});
      for (var i = 0; i < 20 && idleCount() == 0; i++) {
        await pump();
      }

      expect(
        errorRows(emitted).single,
        isA<PluginMessageError>()
            .having((row) => row.kind, "kind", PluginErrorKind.stopped)
            .having((row) => row.errorName, "errorName", AcpEventMapper.stoppedErrorName)
            .having((row) => row.errorMessage, "errorMessage", "Stopped"),
      );
      expect(
        emitted.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.text),
        contains("Partial answer"),
      );
      final stoppedIndex = emitted.indexWhere(
        (event) => event is BridgeSseMessageUpdated && event.info is PluginMessageError,
      );
      expect(emitted.indexWhere((event) => event is BridgeSseSessionIdle), greaterThan(stoppedIndex));
      expect(emitted.whereType<BridgeSseSessionError>(), isEmpty);
    });

    group("a refused permission", () {
      const answer = {
        "sessionUpdate": "agent_message_chunk",
        "content": {"type": "text", "text": "Then I go another way"},
      };
      const thought = {
        "sessionUpdate": "agent_thought_chunk",
        "content": {"type": "text", "text": "Another way"},
      };
      const nextStep = {"sessionUpdate": "tool_call", "toolCallId": "next", "title": "Read", "kind": "read"};
      const nextStepDone = {"sessionUpdate": "tool_call_update", "toolCallId": "next", "status": "completed"};
      const refusedStepFailed = {"sessionUpdate": "tool_call_update", "toolCallId": "tc-1", "status": "failed"};

      const refusedStep = {"sessionUpdate": "tool_call", "toolCallId": "tc-1", "title": "Run", "kind": "execute"};
      const otherStep = {"sessionUpdate": "tool_call", "toolCallId": "tc-2", "title": "Run", "kind": "execute"};

      void emitUpdates({required String sessionId, required List<Map<String, Object>> updates}) {
        for (final update in updates) {
          fake.emit({
            "jsonrpc": "2.0",
            "method": "session/update",
            "params": {"sessionId": sessionId, "update": update},
          });
        }
      }

      Future<Map<String, dynamic>> startTurn({
        required String sessionId,
        required List<Map<String, Object>> announced,
      }) async {
        await sendPrompt(sessionId, "clean up");
        final prompt = await waitForFrame("session/prompt");
        emitUpdates(sessionId: sessionId, updates: announced);
        await pump();
        return prompt;
      }

      Future<void> answerPermission({
        required String sessionId,
        required String toolCallId,
        required PluginPermissionReply reply,
      }) async {
        fake.emit({
          "jsonrpc": "2.0",
          "id": "ask-$toolCallId",
          "method": "session/request_permission",
          "params": {
            "sessionId": sessionId,
            "toolCall": {"toolCallId": toolCallId, "title": "Run", "kind": "execute"},
            "options": [
              {"optionId": "yes", "name": "Allow", "kind": "allow_once"},
              {"optionId": "no", "name": "Reject", "kind": "reject_once"},
            ],
          },
        });
        await pump();
        await plugin.replyToPermission(
          requestId: emitted.whereType<BridgeSsePermissionAsked>().last.requestID,
          sessionId: sessionId,
          reply: reply,
        );
      }

      Future<List<PluginErrorKind>> endTurn({required void Function() end}) async {
        end();
        for (var i = 0; i < 20 && idleCount() == 0; i++) {
          await pump();
        }
        expect(idleCount(), 1);
        return [for (final row in errorRows(emitted)) row.kind];
      }

      for (final (name, stopReason, updates, expected) in const [
        ("ends a cancelled turn", "cancelled", <Map<String, Object>>[], [PluginErrorKind.permissionRefused]),
        ("ends an ordinary turn", "end_turn", <Map<String, Object>>[], [PluginErrorKind.permissionRefused]),
        ("ends it past the step's own update", "cancelled", [refusedStepFailed], [PluginErrorKind.permissionRefused]),
        ("adds nothing once text follows", "end_turn", [refusedStepFailed, answer], <PluginErrorKind>[]),
        ("adds nothing once thinking follows", "end_turn", [thought], <PluginErrorKind>[]),
        ("adds nothing once a new step follows", "end_turn", [nextStep], <PluginErrorKind>[]),
        (
          "adds nothing once a new step's update comes before its call",
          "end_turn",
          [nextStepDone, nextStep],
          <PluginErrorKind>[],
        ),
        (
          "adds nothing once a new step's update comes after its call",
          "end_turn",
          [nextStep, nextStepDone],
          <PluginErrorKind>[],
        ),
        (
          "leaves a turn the agent declined to its error",
          "refusal",
          <Map<String, Object>>[],
          [PluginErrorKind.failure],
        ),
      ]) {
        test(name, () async {
          await connect();
          final sessionId = await createSession(cwd, "s1");
          final prompt = await startTurn(sessionId: sessionId, announced: const [refusedStep, otherStep]);
          await answerPermission(sessionId: sessionId, toolCallId: "tc-1", reply: PluginPermissionReply.reject);
          emitUpdates(sessionId: sessionId, updates: updates);

          expect(await endTurn(end: () => respondTo(prompt, {"stopReason": stopReason})), expected);
        });
      }

      test("ends a turn whose refused step first shows with its closing update", () async {
        await connect();
        final sessionId = await createSession(cwd, "s1");
        final prompt = await startTurn(sessionId: sessionId, announced: const []);
        await answerPermission(sessionId: sessionId, toolCallId: "tc-1", reply: PluginPermissionReply.reject);
        emitUpdates(sessionId: sessionId, updates: const [refusedStepFailed, refusedStep]);

        expect(
          await endTurn(end: () => respondTo(prompt, {"stopReason": "cancelled"})),
          [PluginErrorKind.permissionRefused],
        );
      });

      for (final (first, second, expected) in const [
        (PluginPermissionReply.once, PluginPermissionReply.reject, [PluginErrorKind.permissionRefused]),
        (PluginPermissionReply.reject, PluginPermissionReply.once, <PluginErrorKind>[]),
      ]) {
        test("counts only as the last of two answers: ${first.name}, then ${second.name}", () async {
          await connect();
          final sessionId = await createSession(cwd, "s1");
          final prompt = await startTurn(sessionId: sessionId, announced: const [refusedStep, otherStep]);
          await answerPermission(sessionId: sessionId, toolCallId: "tc-1", reply: first);
          await answerPermission(sessionId: sessionId, toolCallId: "tc-2", reply: second);

          expect(await endTurn(end: () => respondTo(prompt, {"stopReason": "end_turn"})), expected);
        });
      }

      for (final stopReason in const ["cancelled", "end_turn"]) {
        test("gives way to a user Stop the agent answers with $stopReason", () async {
          await connect();
          final sessionId = await createSession(cwd, "s1");
          final prompt = await startTurn(sessionId: sessionId, announced: const [refusedStep, otherStep]);
          await answerPermission(sessionId: sessionId, toolCallId: "tc-1", reply: PluginPermissionReply.reject);
          await plugin.abortSession(
            sessionId: sessionId,
            subAgents: PluginAbortSubAgentPolicy.stop,
            useAtomicStop: false,
            knownSubAgentSessionIds: const {},
          );

          expect(
            await endTurn(end: () => respondTo(prompt, {"stopReason": stopReason})),
            isNot(contains(PluginErrorKind.permissionRefused)),
          );
        });
      }

      test("gives way to the error of a turn that failed", () async {
        await connect();
        final sessionId = await createSession(cwd, "s1");
        final prompt = await startTurn(sessionId: sessionId, announced: const [refusedStep, otherStep]);
        await answerPermission(sessionId: sessionId, toolCallId: "tc-1", reply: PluginPermissionReply.reject);

        final kinds = await endTurn(
          end: () => fake.emit({
            "jsonrpc": "2.0",
            "id": prompt["id"],
            "error": {"code": -32603, "message": "Internal error"},
          }),
        );
        expect(kinds, [PluginErrorKind.failure]);
      });
    });

    test("forced interruption waits for ACP history to quiesce", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");
      await sendPrompt(sessionId, "long task");
      final prompt = await waitForFrame("session/prompt");
      var interruptionCompleted = false;

      final interruption = plugin
          .interruptActiveWork(budget: const Duration(seconds: 1))
          .whenComplete(() => interruptionCompleted = true);
      await waitForFrame("session/cancel");
      await pump();
      expect(interruptionCompleted, isFalse);

      respondTo(prompt, {"stopReason": "cancelled"});

      expect(await interruption, {sessionId});
      expect(plugin.currentWorkState, PluginWorkState.idle);
      expect(emitted.whereType<BridgeSseSessionIdle>(), hasLength(1));
      expect(errorRows(emitted), isEmpty, reason: "a shutdown interrupt is not the user's stop");
    });

    test("forced interruption cancels pending input for an untracked session", () async {
      await connect();
      const sessionId = "untracked-session";
      fake.emit({
        "jsonrpc": "2.0",
        "id": 501,
        "method": "session/request_permission",
        "params": {
          "sessionId": sessionId,
          "toolCall": {"toolCallId": "tc-501", "title": "Run", "kind": "execute"},
          "options": [
            {"optionId": "allow", "name": "Allow", "kind": "allow_once"},
          ],
        },
      });
      await pump();
      expect(plugin.currentWorkState, PluginWorkState.busy);
      expect(await plugin.getPendingPermissions(sessionId: sessionId), hasLength(1));
      emitted.clear();

      final interrupted = await plugin.interruptActiveWork(
        budget: const Duration(seconds: 1),
      );

      final cancel = frames("session/cancel").single;
      expect((cancel["params"] as Map)["sessionId"], sessionId);
      expect(await plugin.getPendingPermissions(sessionId: sessionId), isEmpty);
      final clearingEvent = emitted.whereType<BridgeSsePermissionReplied>().single;
      expect(clearingEvent.sessionID, sessionId);
      expect(clearingEvent.reply, PluginPermissionReply.reject.name);
      expect(interrupted, {sessionId});
      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test(r"an agent $/cancel_request retires only that permission and sends no answer", () async {
      await connect();
      const sessionId = "steered-session";
      for (final id in [601, 602]) {
        fake.emit({
          "jsonrpc": "2.0",
          "id": id,
          "method": "session/request_permission",
          "params": {
            "sessionId": sessionId,
            "toolCall": {"toolCallId": "tc-$id", "title": "Run", "kind": "execute"},
            "options": [
              {"optionId": "allow", "name": "Allow", "kind": "allow_once"},
            ],
          },
        });
      }
      await pump();
      final pending = await plugin.getPendingPermissions(sessionId: sessionId);
      expect(pending, hasLength(2));
      emitted.clear();

      fake.emit({
        "jsonrpc": "2.0",
        "method": r"$/cancel_request",
        "params": {"requestId": 601},
      });
      await pump();

      final remaining = await plugin.getPendingPermissions(sessionId: sessionId);
      expect(remaining.map((permission) => permission.id), [pending.last.id]);
      final clearingEvent = emitted.whereType<BridgeSsePermissionReplied>().single;
      expect(clearingEvent.requestID, pending.first.id);
      expect(clearingEvent.sessionID, sessionId);
      expect(fake.written.where((frame) => frame["id"] == 601), isEmpty);
    });

    test("an abort landing during turn selection still drops the turn", () async {
      final configurationTracker = AcpSessionConfigurationTracker();
      final commandTracker = AcpCommandTracker(selectionCommands: const {});
      final childSessionTracker = AcpChildSessionTracker();
      final gated = _GatedSelectionPlugin(
        sesoriMcp: null,
        id: "acp",
        agentDisplayName: "ACP",
        launchSpec: const AcpLaunchSpec(includeParentEnvironment: true, command: "agent", args: ["acp"]),
        launchDirectory: cwd,
        childSessionTracker: childSessionTracker,
        eventMapper: AcpEventMapper(
          launchDirectory: cwd,
          pluginId: "acp",
          configurationTracker: configurationTracker,
          childSessions: childSessionTracker,
        ),
        commandTracker: commandTracker,
        processFactory: (_) async => fake,
      );
      addTearDown(gated.dispose);
      final gatedEvents = <BridgeSseEvent>[];
      gated.events.listen(gatedEvents.add);

      final connecting = gated.ensureConnected();
      final init = await waitForFrame("initialize");
      respondTo(init, {
        "protocolVersion": 1,
        "agentCapabilities": <String, dynamic>{},
        "authMethods": <Object?>[],
      });
      expect(await connecting, isTrue);

      final creating = gated.createSession(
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
      respondTo(await waitForFrame("session/new"), {"sessionId": "s1"});
      await creating;

      // Hold the turn in selection, abort, then release the gate: the prompt
      // must never dispatch (an abort right before dispatch must not start a
      // fresh agent run).
      final gate = Completer<void>();
      gated.selectionGate = gate;
      await gated.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s1",
        parts: const [PluginPromptPart.text(text: "hi")],
        variant: null,
        agent: null,
        model: null,
      );
      for (var i = 0; i < 5; i++) {
        await pump();
      }
      await gated.abortSession(
        sessionId: "s1",
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      gate.complete();
      for (var i = 0; i < 10; i++) {
        await pump();
      }

      expect(frames("session/prompt"), isEmpty);
      expect(gatedEvents.whereType<BridgeSseSessionIdle>(), hasLength(1));
      expect(gated.getActiveSessionsSummary(), isEmpty);
      expect(errorRows(gatedEvents), isEmpty, reason: "a turn stopped before it started shows no row");
    });

    /// A plugin with session "s1", and its events.
    Future<(_GatedSelectionPlugin, List<BridgeSseEvent>)> startGated() async {
      final childSessionTracker = AcpChildSessionTracker();
      final gated = _GatedSelectionPlugin(
        sesoriMcp: null,
        id: "acp",
        agentDisplayName: "ACP",
        launchSpec: const AcpLaunchSpec(includeParentEnvironment: true, command: "agent", args: ["acp"]),
        launchDirectory: cwd,
        childSessionTracker: childSessionTracker,
        eventMapper: AcpEventMapper(
          launchDirectory: cwd,
          pluginId: "acp",
          configurationTracker: AcpSessionConfigurationTracker(),
          childSessions: childSessionTracker,
        ),
        commandTracker: AcpCommandTracker(selectionCommands: const {}),
        processFactory: (_) async => fake,
      );
      addTearDown(gated.dispose);
      final gatedEvents = <BridgeSseEvent>[];
      gated.events.listen(gatedEvents.add);
      final connecting = gated.ensureConnected();
      respondTo(await waitForFrame("initialize"), {
        "protocolVersion": 1,
        "agentCapabilities": <String, dynamic>{},
        "authMethods": <Object?>[],
      });
      expect(await connecting, isTrue);
      final creating = gated.createSession(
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
      respondTo(await waitForFrame("session/new"), {"sessionId": "s1"});
      await creating;
      return (gated, gatedEvents);
    }

    group("a Sesori notice to an idle session reports whether it reached the agent", () {
      late _GatedSelectionPlugin gated;
      late List<BridgeSseEvent> gatedEvents;

      setUp(() async => (gated, gatedEvents) = await startGated());

      /// Sends the notice while selection is held.
      Future<void> sendHeldNotice({required Completer<void> gate}) async {
        gated.selectionGate = gate;
        await gated.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.sesori,
          fastMode: false,
          promptId: "notice-1",
          sessionId: "s1",
          parts: const [PluginPromptPart.text(text: "[SESORI NOTICE] Sesori restarted")],
          variant: null,
          agent: null,
          model: null,
        );
      }

      Future<PluginSesoriPromptReach>? noticeReach() =>
          gated.sesoriPromptReachesAgent(sessionId: "s1", promptId: "notice-1");

      test("failed when the turn fails before its session/prompt", () async {
        final gate = Completer<void>();
        await sendHeldNotice(gate: gate);
        final reach = noticeReach();
        expect(reach, isNotNull);
        gated.selectionFailure = StateError("selection failed");
        gate.complete();

        expect(await reach, PluginSesoriPromptReach.failed);
        await pump();
        expect(frames("session/prompt"), isEmpty);
        expect(gatedEvents.whereType<BridgeSseSessionError>(), hasLength(1));
      });

      test("dropped when a stop cancels it before its session/prompt", () async {
        final gate = Completer<void>();
        await sendHeldNotice(gate: gate);
        final reach = noticeReach();
        expect(reach, isNotNull);
        for (var i = 0; i < 5; i++) {
          await pump();
        }
        await gated.abortSession(
          sessionId: "s1",
          subAgents: PluginAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          knownSubAgentSessionIds: const {},
        );
        gate.complete();

        expect(await reach, PluginSesoriPromptReach.dropped);
        expect(frames("session/prompt"), isEmpty);
      });

      test("read once its session/prompt went out", () async {
        final gate = Completer<void>();
        await sendHeldNotice(gate: gate);
        final reach = noticeReach();
        expect(reach, isNotNull);
        var settled = false;
        unawaited(reach?.then((_) => settled = true));
        for (var i = 0; i < 5; i++) {
          await pump();
        }
        expect(settled, isFalse, reason: "nothing reached the agent while selection is held");
        gate.complete();

        expect(await reach, PluginSesoriPromptReach.read);
        expect(frames("session/prompt"), hasLength(1));
      });
    });

    group("a prompt the bridge keeps until the agent has it", () {
      late _GatedSelectionPlugin gated;
      late List<BridgeSseEvent> gatedEvents;
      late RecordingPromptHold hold;

      setUp(() async {
        (gated, gatedEvents) = await startGated();
        hold = RecordingPromptHold();
      });

      Future<void> send({
        required String id,
        required PluginPromptHold promptHold,
        bool isCommand = false,
      }) async {
        gated.takePromptHold(promptId: id, hold: promptHold);
        if (isCommand) {
          await gated.sendCommand(
            accountId: null,
            origin: PluginPromptOrigin.user,
            fastMode: false,
            promptId: id,
            sessionId: "s1",
            command: "review",
            arguments: "all",
            userVisibleArguments: "all",
            variant: null,
            agent: null,
            model: null,
          );
        } else {
          await gated.sendPrompt(
            accountId: null,
            origin: PluginPromptOrigin.user,
            fastMode: false,
            promptId: id,
            sessionId: "s1",
            parts: const [PluginPromptPart.text(text: "hello")],
            variant: null,
            agent: null,
            model: null,
          );
        }
      }

      Future<PluginSesoriPromptReach>? reachOf({required String id}) =>
          gated.sesoriPromptReachesAgent(sessionId: "s1", promptId: id);

      Iterable<PluginMessageUser> userMessages() =>
          gatedEvents.whereType<BridgeSseMessageUpdated>().map((event) => event.info).whereType<PluginMessageUser>();

      test("goes out only once the bridge allows it", () async {
        final gate = hold.gateHandOvers();
        await send(id: "p1", promptHold: hold);
        final reach = reachOf(id: "p1");
        for (var i = 0; i < 5; i++) {
          await pump();
        }
        expect(hold.handOvers, 1);
        expect(frames("session/prompt"), isEmpty);
        expect(await gated.getQueuedPrompts(sessionId: "s1"), hasLength(1));

        gate.complete();
        expect(await reach, PluginSesoriPromptReach.read);
        expect(frames("session/prompt"), hasLength(1));
        await pump();
        expect(userMessages().map((message) => message.promptId), ["p1"]);
      });

      test("is dropped, not sent, when the bridge can't record its hand-over", () async {
        hold = RecordingPromptHold(allows: false);
        await send(id: "p1", promptHold: hold);
        expect(await reachOf(id: "p1"), PluginSesoriPromptReach.dropped);
        final next = RecordingPromptHold();
        await send(id: "p2", promptHold: next);
        expect(await reachOf(id: "p2"), PluginSesoriPromptReach.read);
        expect(frames("session/prompt"), hasLength(1));
        await pump();
        expect(userMessages().map((message) => message.promptId), ["p2"]);
      });

      test("is not sent when a stop lands while its hand-over is recorded", () async {
        final gate = hold.gateHandOvers();
        await send(id: "p1", promptHold: hold);
        final reach = reachOf(id: "p1");
        await pump();
        await gated.abortSession(
          sessionId: "s1",
          subAgents: PluginAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          knownSubAgentSessionIds: const {},
        );
        gate.complete();
        expect(await reach, PluginSesoriPromptReach.dropped);
        expect(frames("session/prompt"), isEmpty);
      });

      test("is uncertain when the agent breaks while it is written", () async {
        fake = _BrokenPipeProcess();
        (gated, gatedEvents) = await startGated();
        await send(id: "p1", promptHold: hold);
        expect(await reachOf(id: "p1"), PluginSesoriPromptReach.uncertain);
        expect(frames("session/prompt"), hasLength(1));
      });

      for (final isCommand in [false, true]) {
        test("shows only why when the agent can't take ${isCommand ? "a command" : "it"}", () async {
          gated.selectionFailure = StateError("selection failed");
          await send(id: "p1", promptHold: hold, isCommand: isCommand);
          final reach = reachOf(id: "p1");

          expect(await reach, PluginSesoriPromptReach.failed);
          await pump();
          // The bridge lists it as not sent; a user message would say the agent has it.
          expect(userMessages(), isEmpty);
          expect(errorRows(gatedEvents), hasLength(1));
          expect(await gated.getQueuedPrompts(sessionId: "s1"), isEmpty);
          expect(hold.handOvers, 0);
        });
      }

      test("that waits when the plugin closes is reported as never sent, and never goes out", () async {
        await send(id: "p1", promptHold: hold);
        final running = await waitForFrame("session/prompt");
        final waiting = RecordingPromptHold();
        await send(id: "p2", promptHold: waiting);
        final reach = reachOf(id: "p2");
        await gated.dispose();

        expect(await reach, PluginSesoriPromptReach.failed);
        respondTo(running, {"stopReason": "cancelled"});
        for (var i = 0; i < 5; i++) {
          await pump();
        }
        expect(waiting.handOvers, 0);
        expect(frames("session/prompt"), hasLength(1));
      });
    });

    test("deleted turns publish no stale prompt lifecycle events", () async {
      await connect();
      final sessionId = await createSession(cwd, "s1");

      final promptId = await sendPrompt(sessionId, "hi");
      final promptFrame = await waitForFrame("session/prompt");
      final acceptedMessageCount = emitted
          .whereType<BridgeSseMessageUpdated>()
          .where(
            (event) => switch (event.info) {
              PluginMessageUser(promptId: final id) => id == promptId,
              _ => false,
            },
          )
          .length;

      final log = BufferingStdout();
      IOOverrides.global = _StderrOverrides(output: log);
      addTearDown(() => IOOverrides.global = null);
      final deleting = plugin.deleteSession(sessionId);
      await waitForFrame("session/cancel");
      expect(frames("session/cancel"), hasLength(1));
      expect(log.text, contains("Stopping session $sessionId (source: sessionDeleted)"));
      final queueUpdateCount = emitted.whereType<BridgeSseQueuedPromptsUpdated>().length;

      // The accepted prompt settles after the session is forgotten; accounting
      // must not publish lifecycle events for the detached session.
      await pump();
      respondTo(promptFrame, {"stopReason": "cancelled"});
      await deleting;
      for (var i = 0; i < 10; i++) {
        await pump();
      }
      expect(await plugin.getSessionStatuses(), isEmpty);
      expect(emitted.whereType<BridgeSseSessionIdle>(), isEmpty);
      expect(
        emitted
            .whereType<BridgeSseMessageUpdated>()
            .where(
              (event) => switch (event.info) {
                PluginMessageUser(promptId: final id) => id == promptId,
                _ => false,
              },
            )
            .length,
        acceptedMessageCount,
      );
      expect(emitted.whereType<BridgeSseQueuedPromptsUpdated>(), hasLength(queueUpdateCount));

      final failingSessionId = await createSession(cwd, "s-failure");
      await sendPrompt(failingSessionId, "fail");
      final failingPrompt = await waitForFrameCount("session/prompt", 2);
      final deletingFailing = plugin.deleteSession(failingSessionId);
      await waitForFrameCount("session/cancel", 2);
      fake.emit({
        "jsonrpc": "2.0",
        "id": failingPrompt["id"],
        "error": {"code": -32000, "message": "late failure"},
      });
      await deletingFailing;
      for (var i = 0; i < 10; i++) {
        await pump();
      }
      expect(emitted.whereType<BridgeSseSessionIdle>(), isEmpty);
      expect(emitted.whereType<BridgeSseSessionError>(), isEmpty);
    });

    test("a queued turn retries a transiently failed resume-load at dispatch", () async {
      await connect(loadSession: true);

      // Two prompts queued up front. The first turn's load fails transiently
      // and its prompt errors; the SECOND queued turn must retry the load at
      // its own dispatch — not inherit the failure.
      final sendingA = sendPrompt("old-1", "a");
      final sendingB = sendPrompt("old-1", "b");
      await Future.wait([sendingA, sendingB]);

      final firstLoad = await waitForFrame("session/load");
      fake.emit({
        "jsonrpc": "2.0",
        "id": firstLoad["id"],
        "error": {"code": -32000, "message": "transient"},
      });
      final firstPrompt = await waitForFrame("session/prompt");
      fake.emit({
        "jsonrpc": "2.0",
        "id": firstPrompt["id"],
        "error": {"code": -32000, "message": "session not found"},
      });

      final secondLoad = await waitForFrameCount("session/load", 2);
      respondTo(secondLoad, const {});
      final secondPrompt = await waitForFrameCount("session/prompt", 2);
      respondTo(secondPrompt, {"stopReason": "end_turn"});
      await pump();
      expect(frames("session/load"), hasLength(2));
    });

    test("a transiently failed resume-load is retried on the next turn", () async {
      await connect(loadSession: true);

      final sendingFirst = sendPrompt("old-1", "hi");
      final firstLoad = await waitForFrame("session/load");
      fake.emit({
        "jsonrpc": "2.0",
        "id": firstLoad["id"],
        "error": {"code": -32000, "message": "transient agent hiccup"},
      });
      await sendingFirst;
      // The turn still proceeds and surfaces its own outcome.
      final firstPrompt = await waitForFrame("session/prompt");
      respondTo(firstPrompt, {"stopReason": "end_turn"});
      await pump();

      final sendingSecond = sendPrompt("old-1", "again");
      final secondLoad = await waitForFrameCount("session/load", 2);
      respondTo(secondLoad, const {});
      await sendingSecond;
      final secondPrompt = await waitForFrameCount("session/prompt", 2);
      respondTo(secondPrompt, {"stopReason": "end_turn"});

      expect(
        frames("session/load"),
        hasLength(2),
        reason: "a transient load failure must not cache the session as resident",
      );
    });

    test("an unsupported resume-load is memoized and not re-attempted", () async {
      await connect(loadSession: true);

      final sendingFirst = sendPrompt("old-1", "hi");
      final firstLoad = await waitForFrame("session/load");
      fake.emit({
        "jsonrpc": "2.0",
        "id": firstLoad["id"],
        "error": {"code": -32601, "message": "method not found"},
      });
      await sendingFirst;
      final firstPrompt = await waitForFrame("session/prompt");
      respondTo(firstPrompt, {"stopReason": "end_turn"});
      await pump();

      final sendingSecond = sendPrompt("old-1", "again");
      final secondPrompt = await waitForFrameCount("session/prompt", 2);
      respondTo(secondPrompt, {"stopReason": "end_turn"});
      await sendingSecond;

      expect(
        frames("session/load"),
        hasLength(1),
        reason: "an unsupported load is memoized so turns don't loop on it",
      );
    });

    test("concurrent prompts coalesce onto one resume-load with one suppression window", () async {
      await connect(loadSession: true);

      final sendingA = sendPrompt("old-1", "a");
      final sendingB = sendPrompt("old-1", "b");

      final loadFrame = await waitForFrame("session/load");
      // Replay streamed by the in-flight load must never reach the live stream,
      // even while a second caller shares the load.
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": "old-1",
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "OLD HISTORY"},
          },
        },
      });
      await pump();
      respondTo(loadFrame, const {});
      await Future.wait([sendingA, sendingB]);

      expect(
        frames("session/load"),
        hasLength(1),
        reason: "concurrent callers must share a single resume-load",
      );
      expect(emitted.whereType<BridgeSseMessagePartDelta>(), isEmpty);

      // Both prompts dispatch, serialized.
      final firstPrompt = await waitForFrame("session/prompt");
      expect(frames("session/prompt"), hasLength(1));
      respondTo(firstPrompt, {"stopReason": "end_turn"});
      final secondPrompt = await waitForFrameCount("session/prompt", 2);
      respondTo(secondPrompt, {"stopReason": "end_turn"});
    });

    test("a queued turn survives an agent respawn by resolving the live client", () async {
      // Two processes: the first dies mid-turn, the queued turn must dispatch
      // on the respawned replacement instead of failing against the captured
      // dead client.
      final fakes = [FakeAcpProcess(), FakeAcpProcess()];
      final spawned = <FakeAcpProcess>[];
      final respawning = composeTestAcpPlugin(
        sesoriMcp: null,
        launchDirectory: cwd,
        processFactory: (_) async {
          final next = fakes.removeAt(0);
          spawned.add(next);
          return next;
        },
      );
      addTearDown(() async {
        await respawning.dispose();
        for (final f in spawned) {
          await f.close();
        }
        for (final f in fakes) {
          await f.close();
        }
      });
      final events = <BridgeSseEvent>[];
      respawning.events.listen(events.add);

      List<Map<String, dynamic>> framesOn(FakeAcpProcess fake, String method) =>
          fake.written.where((f) => f["method"] == method).toList(growable: false);
      Future<Map<String, dynamic>> waitOn(FakeAcpProcess fake, String method, int count) async {
        for (var i = 0; i < 400; i++) {
          final matches = framesOn(fake, method);
          if (matches.length >= count) return matches[count - 1];
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        throw StateError("expected $count '$method' frame(s)");
      }

      final connecting = respawning.ensureConnected();
      final first = spawned.isEmpty ? fakes.first : spawned.first;
      final init1 = await waitOn(first, "initialize", 1);
      first.emit({
        "jsonrpc": "2.0",
        "id": init1["id"],
        "result": {
          "protocolVersion": 1,
          "agentCapabilities": <String, dynamic>{},
          "authMethods": <Object?>[],
        },
      });
      expect(await connecting, isTrue);

      final creating = respawning.createSession(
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
      final newFrame = await waitOn(first, "session/new", 1);
      first.emit({
        "jsonrpc": "2.0",
        "id": newFrame["id"],
        "result": {"sessionId": "s1"},
      });
      await creating;

      var respawnPromptSequence = 0;
      Future<void> send(String text) => respawning.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "respawn-prompt-${++respawnPromptSequence}",
        sessionId: "s1",
        parts: [PluginPromptPart.text(text: text)],
        variant: null,
        agent: null,
        model: null,
      );

      await send("first");
      await waitOn(first, "session/prompt", 1);
      await send("queued");

      // The agent dies mid-turn; the lifecycle wrapper resets the connection.
      first.exit(1);
      await respawning.resetConnectionAfterExit();

      // The queued turn re-resolves the client, spawning the replacement and
      // completing its handshake before dispatching.
      final second = await () async {
        for (var i = 0; i < 400; i++) {
          if (spawned.length > 1) return spawned[1];
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        throw StateError("the queued turn never respawned the agent");
      }();
      final init2 = await waitOn(second, "initialize", 1);
      second.emit({
        "jsonrpc": "2.0",
        "id": init2["id"],
        "result": {
          "protocolVersion": 1,
          "agentCapabilities": <String, dynamic>{},
          "authMethods": <Object?>[],
        },
      });

      final queuedPrompt = await waitOn(second, "session/prompt", 1);
      expect((queuedPrompt["params"] as Map)["sessionId"], "s1");
      second.emit({
        "jsonrpc": "2.0",
        "id": queuedPrompt["id"],
        "result": {"stopReason": "end_turn"},
      });
      for (var i = 0; i < 10; i++) {
        await pump();
      }

      // The interrupted first turn surfaced as an error; the queued turn
      // completed and the session settled idle.
      expect(events.whereType<BridgeSseSessionError>(), hasLength(1));
      expect(events.whereType<BridgeSseSessionIdle>(), hasLength(1));
      expect(respawning.getActiveSessionsSummary(), isEmpty);
    });

    test("sessionId-less server requests attribute to the unambiguous in-flight turn", () async {
      await connect();
      final s1 = await createSession(cwd, "s1");
      final s2 = await createSession("/other", "s2");

      Future<Map<String, dynamic>> promptFrameFor(String sessionId) async {
        for (var i = 0; i < 80; i++) {
          final match = frames("session/prompt").where((f) => (f["params"] as Map)["sessionId"] == sessionId);
          if (match.isNotEmpty) return match.last;
          await pump();
        }
        throw StateError("no session/prompt frame for $sessionId");
      }

      void emitBarePermission(int id) {
        fake.emit({
          "jsonrpc": "2.0",
          "id": id,
          "method": "session/request_permission",
          "params": {
            "toolCall": {"toolCallId": "tc-$id", "title": "Run", "kind": "execute"},
            "options": [
              {"optionId": "allow", "name": "Allow", "kind": "allow_once"},
            ],
          },
        });
      }

      // Turns in flight on two sessions: attribution falls back to the most
      // recent dispatch (ACP carries no request→turn correlation).
      await sendPrompt(s1, "one");
      final s1Prompt = await promptFrameFor(s1);
      await sendPrompt(s2, "two");
      final s2Prompt = await promptFrameFor(s2);

      emitBarePermission(501);
      await pump();
      expect(await plugin.getPendingPermissions(sessionId: s2), hasLength(1));
      expect(await plugin.getPendingPermissions(sessionId: s1), isEmpty);

      // With only one turn left in flight, attribution is precise — even
      // though the other session dispatched more recently.
      respondTo(s2Prompt, {"stopReason": "end_turn"});
      await pump();
      await pump();
      // Ending s2's turn also retired the request it left pending.
      expect(await plugin.getPendingPermissions(sessionId: s2), isEmpty);
      emitBarePermission(502);
      await pump();
      expect(await plugin.getPendingPermissions(sessionId: s1), hasLength(1));

      // With no turn in flight, the last dispatched turn's session absorbs a
      // boundary request (the pre-existing behaviour).
      respondTo(s1Prompt, {"stopReason": "end_turn"});
      await pump();
      await pump();
      emitBarePermission(503);
      await pump();
      expect(await plugin.getPendingPermissions(sessionId: s2), hasLength(1));
    });
  });
}

final class _StderrOverrides({required final BufferingStdout _output}) extends IOOverrides {
  @override
  Stdout get stderr => _output;
}
