import "dart:async";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

/// A process that is still ending until [endNow].
class _SlowExitProcess() extends FakeAcpProcess {
  final Completer<void> killed = Completer<void>();

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    if (!killed.isCompleted) killed.complete();
    return true;
  }

  void endNow() => this.exit(-15);
}

class _PolicyPlugin({
  required final bool forms,
  required final Duration closeTimeout,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required super.processFactory,
  required super.sesoriMcp,
}) extends TestAcpPlugin {
  this
    : super(
        id: "acp",
        agentDisplayName: "ACP",
        launchSpec: const AcpLaunchSpec(includeParentEnvironment: true, command: "agent", args: ["acp"]),
        launchDirectory: "/repo",
      );

  int selectionFailures = 0;

  /// While set, each selection waits for it before failing or applying.
  Completer<void>? selectionHold;
  void Function()? onPromptWriting;

  /// While set, a prompt waits for it between its acceptance check and its
  /// place in the turn queue.
  Completer<void>? validationHold;

  @override
  Future<void> validateTurnSelection({
    required String operation,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async => await validationHold?.future;

  /// Answers the stop of a turn outside the process, null when there is none.
  Future<bool> Function()? outsideStop;
  final List<String> outsideStops = [];

  @override
  Future<bool> stopDeletedSessionOutsideProcess({required String sessionId}) async {
    outsideStops.add(sessionId);
    return await outsideStop?.call() ?? false;
  }

  @override
  bool get supportsFormElicitation => forms;

  @override
  Duration get sessionCloseSettlementTimeout => closeTimeout;

  @override
  Duration get sessionCloseTimeout => closeTimeout;

  @override
  AcpScopedStopCapability get scopedStopCapability => AcpScopedStopCapability.rootSessionCancel;

  @override
  Duration get rootSessionCancelSettlementTimeout => closeTimeout;

  @override
  Map<String, dynamic>? outboundPromptMeta({required String sessionId, required String messageId}) {
    onPromptWriting?.call();
    return null;
  }

  @override
  Future<void> applyTurnSelection({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async {
    if (selectionHold case final hold?) await hold.future;
    if (selectionFailures > 0) {
      selectionFailures--;
      throw StateError("selection rejected");
    }
  }
}

void main() {
  group("ACP Step 5 turn policies", () {
    late FakeAcpProcess fake;
    late _PolicyPlugin plugin;
    late List<BridgeSseEvent> events;

    _PolicyPlugin buildPlugin({
      bool forms = false,
      Duration closeTimeout = const Duration(seconds: 1),
    }) {
      final configurationTracker = AcpSessionConfigurationTracker();
      final commandTracker = AcpCommandTracker(selectionCommands: const {});
      final childSessionTracker = AcpChildSessionTracker();
      return _PolicyPlugin(
        sesoriMcp: null,
        forms: forms,
        closeTimeout: closeTimeout,
        childSessionTracker: childSessionTracker,
        eventMapper: AcpEventMapper(
          launchDirectory: "/repo",
          pluginId: "acp",
          configurationTracker: configurationTracker,
          childSessions: childSessionTracker,
        ),
        commandTracker: commandTracker,
        processFactory: (_) async => fake,
      );
    }

    setUp(() {
      fake = FakeAcpProcess();
      events = [];
      plugin = buildPlugin();
      plugin.events.listen(events.add);
    });

    tearDown(() async {
      await plugin.dispose();
      await fake.close();
    });

    Future<void> pump() => Future<void>.delayed(Duration.zero);

    List<Map<String, dynamic>> frames(String method) =>
        fake.written.where((frame) => frame["method"] == method).toList(growable: false);

    Future<Map<String, dynamic>> waitForFrameCount(String method, int count) async {
      for (var i = 0; i < 200; i++) {
        final matches = frames(method);
        if (matches.length >= count) return matches[count - 1];
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      throw StateError("agent never wrote $count '$method' frame(s)");
    }

    void respond(Map<String, dynamic> frame, Map<String, dynamic> result) {
      fake.emit({"jsonrpc": "2.0", "id": frame["id"], "result": result});
    }

    Future<void> connect({bool close = false, bool load = false}) async {
      final connecting = plugin.ensureConnected();
      final initialize = await waitForFrameCount(AcpMethods.initialize, 1);
      respond(initialize, {
        "protocolVersion": 1,
        "agentCapabilities": {
          "loadSession": load,
          "sessionCapabilities": {
            if (close) "close": <String, dynamic>{},
          },
        },
        "authMethods": <Object?>[],
      });
      expect(await connecting, isTrue);
    }

    Future<PluginSession> create(String id) async {
      final expectedFrame = frames(AcpMethods.sessionNew).length + 1;
      final creating = plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/repo",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      final frame = await waitForFrameCount(AcpMethods.sessionNew, expectedFrame);
      respond(frame, {"sessionId": id});
      return await creating;
    }

    Future<void> send(String sessionId, String text) => plugin.sendPrompt(
      accountId: null,
      origin: PluginPromptOrigin.user,
      fastMode: false,
      promptId: "prompt-1",
      sessionId: sessionId,
      parts: [PluginPromptPart.text(text: text)],
      variant: null,
      agent: null,
      model: null,
    );

    Future<PluginAbortResult> stop({required PluginSession session}) => plugin.abortSession(
      sessionId: session.id,
      subAgents: PluginAbortSubAgentPolicy.stop,
      useAtomicStop: true,
      knownSubAgentSessionIds: const {},
    );

    Iterable<PluginMessageError> stoppedRows() => events
        .whereType<BridgeSseMessageUpdated>()
        .map((event) => event.info)
        .whereType<PluginMessageError>()
        .where((row) => row.kind == PluginErrorKind.stopped);

    Matcher accepted({required bool subAgentsHandled}) => isA<PluginAbortAccepted>()
        .having((result) => result.workKept, "workKept", isFalse)
        .having((result) => result.subAgentsHandled, "subAgentsHandled", subAgentsHandled);

    Matcher operationFailure({required Matcher cause}) => isA<PluginOperationException>()
        .having((error) => error.statusCode, "status", 502)
        .having((error) => error.cause, "cause", cause);

    void spawnChild({required String parentSessionId, required String childSessionId}) {
      plugin.eventMapper.mapChildSpawned(
        sessionId: parentSessionId,
        spawn: AcpChildSpawn(
          childSessionId: childSessionId,
          description: "Inspect",
          agent: "explore",
          prompt: "Inspect the code",
          isBackground: false,
        ),
      );
    }

    void finishChild({required String childSessionId}) {
      plugin.eventMapper.mapChildFinished(
        childSessionId: childSessionId,
        status: PluginToolStatus.cancelled,
        output: null,
        error: null,
      );
    }

    Future<PluginSession> setUpRootCancel({required Duration timeout}) async {
      await plugin.dispose();
      plugin = buildPlugin(closeTimeout: timeout);
      plugin.events.listen(events.add);
      await connect();
      return await create("session-1");
    }

    test("form capability is advertised only by an opted-in plugin", () async {
      await plugin.dispose();
      plugin = buildPlugin(forms: true);
      plugin.events.listen(events.add);

      final connecting = plugin.ensureConnected();
      final initialize = await waitForFrameCount(AcpMethods.initialize, 1);
      final params = (initialize["params"] as Map).cast<String, dynamic>();
      final capabilities = (params["clientCapabilities"] as Map).cast<String, dynamic>();
      expect(capabilities["elicitation"], {
        "form": <String, dynamic>{},
      });
      respond(initialize, {
        "protocolVersion": 1,
        "agentCapabilities": <String, dynamic>{},
        "authMethods": <Object?>[],
      });
      expect(await connecting, isTrue);
    });

    test("a selection failure stops the turn before prompt dispatch", () async {
      await connect();
      final session = await create("session-1");
      plugin.selectionFailures = 1;

      await send(session.id, "do not dispatch");
      for (var i = 0; i < 20 && events.whereType<BridgeSseSessionError>().isEmpty; i++) {
        await pump();
      }

      expect(frames(AcpMethods.sessionPrompt), isEmpty);
      expect(events.whereType<BridgeSseSessionError>(), hasLength(1));
    });

    test("a selection failure ends the turn in one failed row under the sent prompt", () async {
      await connect();
      final session = await create("session-1");
      plugin.selectionFailures = 1;

      await send(session.id, "do not dispatch");
      for (var i = 0; i < 20 && events.whereType<BridgeSseSessionError>().isEmpty; i++) {
        await pump();
      }

      final infos = events.whereType<BridgeSseMessageUpdated>().map((event) => event.info).toList();
      final failed = infos.whereType<PluginMessageError>().single;
      expect(failed.sessionID, session.id);
      expect(failed.kind, PluginErrorKind.failure);
      expect(failed.errorMessage, "ACP stopped before finishing. Try again.");
      expect(infos.whereType<PluginMessageUser>(), hasLength(1));
    });

    test("a refused prompt ends the turn in one row naming the agent that declined", () async {
      await connect();
      final session = await create("session-1");

      await send(session.id, "please refuse");
      final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
      respond(prompt, {"stopReason": "refusal"});
      for (var i = 0; i < 20 && events.whereType<BridgeSseSessionError>().isEmpty; i++) {
        await pump();
      }

      final failed = events
          .whereType<BridgeSseMessageUpdated>()
          .map((event) => event.info)
          .whereType<PluginMessageError>()
          .single;
      expect(failed.sessionID, session.id);
      expect(failed.kind, PluginErrorKind.failure);
      expect(failed.errorMessage, "ACP declined this request.");
      expect(events.whereType<BridgeSseSessionError>(), hasLength(1));
    });

    final endings = <String, void Function(Map<String, dynamic> prompt)>{
      "an unknown stop reason": (prompt) => respond(prompt, {"stopReason": "future_reason"}),
      "an error without a message": (prompt) => fake.emit({
        "jsonrpc": "2.0",
        "id": prompt["id"],
        "error": {"code": -32603},
      }),
      "a process exit": (_) => fake.exit(23),
    };
    for (final MapEntry(key: ending, value: end) in endings.entries) {
      test("$ending ends the turn in one row with the plain fallback line", () async {
        await connect();
        final session = await create("session-1");

        await send(session.id, "do the work");
        final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
        end(prompt);
        for (var i = 0; i < 20 && events.whereType<BridgeSseSessionError>().isEmpty; i++) {
          await pump();
        }

        final failed = events
            .whereType<BridgeSseMessageUpdated>()
            .map((event) => event.info)
            .whereType<PluginMessageError>()
            .single;
        expect(failed.sessionID, session.id);
        expect(failed.kind, PluginErrorKind.failure);
        expect(failed.errorMessage, "ACP stopped before finishing. Try again.");
        expect(events.whereType<BridgeSseSessionError>(), hasLength(1));
      });
    }

    test("an agent error message still shows in the failed row", () async {
      await connect();
      final session = await create("session-1");

      await send(session.id, "do the work");
      final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
      fake.emit({
        "jsonrpc": "2.0",
        "id": prompt["id"],
        "error": {"code": -32603, "message": "Model quota exhausted"},
      });
      for (var i = 0; i < 20 && events.whereType<BridgeSseSessionError>().isEmpty; i++) {
        await pump();
      }

      final failed = events
          .whereType<BridgeSseMessageUpdated>()
          .map((event) => event.info)
          .whereType<PluginMessageError>()
          .single;
      expect(failed.errorMessage, "Model quota exhausted");
    });

    for (final cancel in const ["a user Stop", "a queue cancel"]) {
      test("a selection rejected after $cancel shows nothing and sends nothing", () async {
        await connect();
        final session = await create("session-1");
        final hold = Completer<void>();
        plugin
          ..selectionFailures = 1
          ..selectionHold = hold;

        await send(session.id, "cancelled before dispatch");
        await pump();
        // A Stop waits for the turn to settle, so the selection answers meanwhile.
        final Future<PluginAbortResult>? stopping;
        if (cancel == "a user Stop") {
          stopping = stop(session: session);
          await pump();
        } else {
          stopping = null;
          expect(await plugin.cancelQueuedPrompt(sessionId: session.id, promptId: "prompt-1"), isTrue);
        }
        hold.complete();
        await stopping;
        for (var i = 0; i < 20 && plugin.currentWorkState != PluginWorkState.idle; i++) {
          await pump();
        }

        final infos = events.whereType<BridgeSseMessageUpdated>().map((event) => event.info);
        expect(frames(AcpMethods.sessionPrompt), isEmpty);
        expect(infos.whereType<PluginMessageUser>(), isEmpty);
        expect(infos.whereType<PluginMessageError>().where((row) => row.kind == PluginErrorKind.failure), isEmpty);
        expect(events.whereType<BridgeSseSessionError>(), isEmpty);
      });
    }

    test("empty-session selection failure stays bound and retries on first prompt", () async {
      await connect();
      plugin.selectionFailures = 1;

      final session = await create("session-1");
      await pump();
      expect(session.id, "session-1");
      expect(events.whereType<BridgeSseTuiToastShow>(), hasLength(1));

      await send(session.id, "retry");
      final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
      respond(prompt, {"stopReason": "end_turn"});
    });

    test("close waits for cancelled prompt settlement before dropping state", () async {
      await connect(close: true);
      final session = await create("session-1");
      await send(session.id, "long turn");
      final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);

      final deleting = plugin.deleteSession(session.id);
      await waitForFrameCount(AcpMethods.sessionCancel, 1);
      expect(frames(AcpMethods.sessionClose), isEmpty);

      respond(prompt, {"stopReason": "cancelled"});
      final close = await waitForFrameCount(AcpMethods.sessionClose, 1);
      respond(close, const {});
      await deleting;
      expect(await plugin.getSessionStatuses(), isNot(contains(session.id)));
    });

    test("deleting an idle session does not wait behind another session's turn", () async {
      await connect(close: true);
      final running = await create("running");
      final idle = await create("idle");
      await send(running.id, "long turn");
      final runningPrompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);

      final deleting = plugin.deleteSession(idle.id);
      final close = await waitForFrameCount(AcpMethods.sessionClose, 1);
      expect((close["params"] as Map)["sessionId"], idle.id);
      respond(close, const {});
      await deleting;

      respond(runningPrompt, {"stopReason": "end_turn"});
      await pump();
      expect(frames(AcpMethods.sessionPrompt), hasLength(1));
    });

    test("root cancel timeout returns cause-preserving 502 after native cancellation", () async {
      final session = await setUpRootCancel(timeout: const Duration(milliseconds: 20));
      await send(session.id, "active turn");
      await waitForFrameCount(AcpMethods.sessionPrompt, 1);
      await expectLater(
        stop(session: session),
        throwsA(operationFailure(cause: isA<TimeoutException>())),
      );
      expect(frames(AcpMethods.sessionCancel), hasLength(1));
    });

    test("root cancel orders native cancellation before prompt-write input resolution", () async {
      final session = await setUpRootCancel(timeout: const Duration(seconds: 1));
      late Future<PluginAbortResult> stopping;
      plugin.onPromptWriting = () {
        plugin.handleAgentServerRequest(
          request: AcpServerRequest(
            id: 91,
            method: AcpMethods.sessionRequestPermission,
            params: {
              "sessionId": session.id,
              "toolCall": {"toolCallId": "tool-1", "title": "Run", "kind": "execute"},
              "options": [
                {"optionId": "reject", "name": "Reject", "kind": "reject_once"},
              ],
            },
          ),
        );
        spawnChild(parentSessionId: session.id, childSessionId: "child-1");
        stopping = stop(session: session);
      };
      await send(session.id, "active turn");
      final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
      await waitForFrameCount(AcpMethods.sessionCancel, 1);
      final cancelIndex = fake.written.indexWhere((frame) => frame["method"] == AcpMethods.sessionCancel);
      final permissionIndex = fake.written.indexWhere((frame) => frame["id"] == 91);
      expect(cancelIndex, lessThan(permissionIndex));
      respond(prompt, {"stopReason": "cancelled"});
      await expectLater(stopping, throwsA(operationFailure(cause: isA<StateError>())));
    });

    test("archiving during a prompt write cancels the input buffered for that write", () async {
      await connect();
      final session = await create("session-1");
      plugin.onPromptWriting = () {
        plugin.handleAgentServerRequest(
          request: AcpServerRequest(
            id: 92,
            method: AcpMethods.sessionRequestPermission,
            params: {
              "sessionId": session.id,
              "toolCall": {"toolCallId": "tool-1", "title": "Run", "kind": "execute"},
              "options": [
                {"optionId": "allow", "name": "Allow", "kind": "allow_once"},
              ],
            },
          ),
        );
        unawaited(plugin.archiveSession(sessionId: session.id));
      };
      await send(session.id, "active turn");
      final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
      await pump();

      expect(await plugin.getPendingPermissions(sessionId: session.id), isEmpty);
      final reply = fake.written.singleWhere((frame) => frame["id"] == 92 && frame.containsKey("result"));
      expect(reply["result"], {
        "outcome": {"outcome": "cancelled"},
      });
      respond(prompt, {"stopReason": "end_turn"});
    });

    test("a stop addressed to a sub-agent is refused before any cancellation", () async {
      final session = await setUpRootCancel(timeout: const Duration(seconds: 1));
      await send(session.id, "delegate");
      final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
      spawnChild(parentSessionId: session.id, childSessionId: "child-1");
      final writesBeforeStop = fake.written.length;

      for (final policy in PluginAbortSubAgentPolicy.values) {
        expect(
          await plugin.abortSession(
            sessionId: "child-1",
            subAgents: policy,
            useAtomicStop: true,
            knownSubAgentSessionIds: const {},
          ),
          const PluginAbortNotPerformed(reason: PluginAbortRefusalReason.subAgentStopUnsupported),
        );
      }
      expect(fake.written, hasLength(writesBeforeStop));

      finishChild(childSessionId: "child-1");
      respond(prompt, {"stopReason": "end_turn"});
    });

    test("root stop confirms running children, then reports the cascade handled them", () async {
      final session = await setUpRootCancel(timeout: const Duration(seconds: 1));
      await send(session.id, "delegate");
      final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
      spawnChild(parentSessionId: session.id, childSessionId: "child-1");
      spawnChild(parentSessionId: "child-1", childSessionId: "grandchild-1");

      for (final policy in [PluginAbortSubAgentPolicy.confirm, PluginAbortSubAgentPolicy.keep]) {
        expect(
          await plugin.abortSession(
            sessionId: session.id,
            subAgents: policy,
            useAtomicStop: true,
            knownSubAgentSessionIds: const {},
          ),
          isA<PluginAbortRejectedSubAgentsRunning>()
              .having((result) => result.runningSubAgentCount, "count", 2)
              .having((result) => result.mainAgentOnlySupported, "main only", isFalse),
        );
      }
      expect(frames(AcpMethods.sessionCancel), isEmpty);

      // A child blocked on a permission must be released by the root stop.
      plugin.handleAgentServerRequest(
        request: const AcpServerRequest(
          id: 92,
          method: AcpMethods.sessionRequestPermission,
          params: {
            "sessionId": "grandchild-1",
            "toolCall": {"toolCallId": "tool-1", "title": "Run", "kind": "execute"},
            "options": [
              {"optionId": "reject", "name": "Reject", "kind": "reject_once"},
            ],
          },
        ),
      );
      await pump();
      expect(fake.written.where((frame) => frame["id"] == 92), isEmpty);

      final stopping = stop(session: session);
      await waitForFrameCount(AcpMethods.sessionCancel, 1);
      expect(frames(AcpMethods.sessionCancel).single["params"], {"sessionId": session.id});
      expect(fake.written.where((frame) => frame["id"] == 92), hasLength(1));

      finishChild(childSessionId: "grandchild-1");
      finishChild(childSessionId: "child-1");
      respond(prompt, {"stopReason": "cancelled"});
      expect(await stopping, accepted(subAgentsHandled: true));
    });

    test("root stop without running children leaves sub-agent handling unclaimed", () async {
      final session = await setUpRootCancel(timeout: const Duration(seconds: 1));
      await send(session.id, "active turn");
      final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
      final stopping = stop(session: session);
      await waitForFrameCount(AcpMethods.sessionCancel, 1);
      respond(prompt, {"stopReason": "cancelled"});
      expect(await stopping, accepted(subAgentsHandled: false));
      await pump();
      expect(stoppedRows(), hasLength(1));
    });

    test("a shutdown interrupt of a root turn ends it with no stopped row", () async {
      final session = await setUpRootCancel(timeout: const Duration(seconds: 1));
      await send(session.id, "active turn");
      final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
      final interrupting = plugin.interruptActiveWork(budget: const Duration(seconds: 1));
      await waitForFrameCount(AcpMethods.sessionCancel, 1);
      respond(prompt, {"stopReason": "cancelled"});
      expect(await interrupting, {session.id});
      await pump();
      expect(stoppedRows(), isEmpty);
    });

    group("deleting a session", () {
      /// A plugin that gives a stalled turn or an unanswered close 20 ms.
      Future<PluginSession> setUpDelete({required bool close}) async {
        await plugin.dispose();
        plugin = buildPlugin(closeTimeout: const Duration(milliseconds: 20));
        plugin.events.listen(events.add);
        await connect(close: close);
        return await create("session-1");
      }

      void refuse(Map<String, dynamic> frame, {required int code}) {
        fake.emit({
          "jsonrpc": "2.0",
          "id": frame["id"],
          "error": {
            "code": code,
            "message": "Internal error",
            "data": {
              "details": "database is locked",
              "update": {"content": "SECRET"},
            },
          },
        });
      }

      void requestPermission({required int id, required String? sessionId}) {
        fake.emit({
          "jsonrpc": "2.0",
          "id": id,
          "method": AcpMethods.sessionRequestPermission,
          "params": {
            "sessionId": ?sessionId,
            "toolCall": {"toolCallId": "late-tool", "title": "Run", "kind": "execute"},
            "options": [
              {"optionId": "allow", "name": "Allow", "kind": "allow_once"},
            ],
          },
        });
      }

      Object? answerTo({required int id}) => fake.written.where((frame) => frame["id"] == id).singleOrNull?["result"];

      const cancelled = {
        "outcome": {"outcome": "cancelled"},
      };

      test("a turn that ignores the cancel is closed, then its process ends", () async {
        final session = await setUpDelete(close: true);
        await send(session.id, "stuck turn");
        await waitForFrameCount(AcpMethods.sessionPrompt, 1);

        final deleting = plugin.deleteSession(session.id);
        final close = await waitForFrameCount(AcpMethods.sessionClose, 1);
        expect(frames(AcpMethods.sessionCancel), hasLength(1));
        expect(close["params"], {"sessionId": session.id});
        respond(close, const {});
        await deleting;

        expect(await plugin.getSessionStatuses(), isNot(contains(session.id)));
        await fake.exitCode.timeout(const Duration(seconds: 1));
        expect(plugin.currentWorkState, PluginWorkState.idle);
      });

      test("an unanswered close still deletes the session and ends the process", () async {
        final session = await setUpDelete(close: true);
        await send(session.id, "stuck turn");
        await waitForFrameCount(AcpMethods.sessionPrompt, 1);

        await plugin.deleteSession(session.id);

        expect(await plugin.getSessionStatuses(), isNot(contains(session.id)));
        await fake.exitCode.timeout(const Duration(seconds: 1));
        expect(frames(AcpMethods.sessionClose), hasLength(1));
      });

      test("a stalled turn ends its process when the agent has no session close", () async {
        final session = await setUpDelete(close: false);
        await send(session.id, "stuck turn");
        await waitForFrameCount(AcpMethods.sessionPrompt, 1);

        await plugin.deleteSession(session.id);

        expect(frames(AcpMethods.sessionClose), isEmpty);
        await fake.exitCode.timeout(const Duration(seconds: 1));
      });

      test("a turn that ends on the cancel keeps the process", () async {
        final session = await setUpDelete(close: true);
        await send(session.id, "active turn");
        final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);

        final deleting = plugin.deleteSession(session.id);
        await waitForFrameCount(AcpMethods.sessionCancel, 1);
        respond(prompt, {"stopReason": "cancelled"});
        final close = await waitForFrameCount(AcpMethods.sessionClose, 1);
        await deleting;
        final workEnded = plugin.deletedSessionWorkEnded(sessionId: session.id);
        respond(close, const {});
        await workEnded.timeout(const Duration(seconds: 1));

        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(plugin.client, isNotNull);
      });

      test("the delete returns before the agent stopped anything, and a second one does nothing", () async {
        final session = await setUpDelete(close: true);
        await send(session.id, "stuck turn");
        await waitForFrameCount(AcpMethods.sessionPrompt, 1);

        await Future.wait([plugin.deleteSession(session.id), plugin.deleteSession(session.id)]);
        expect(frames(AcpMethods.sessionClose), isEmpty);
        expect(await plugin.getSessionStatuses(), isEmpty);
        await plugin.deleteSession(session.id);

        await fake.exitCode.timeout(const Duration(seconds: 1));
        expect(frames(AcpMethods.sessionCancel), hasLength(1));
        expect(frames(AcpMethods.sessionClose), hasLength(1));
      });

      group("for a harness whose turns outlive its process", () {
        test("a close that ended the turn asks for no stop outside the process", () async {
          final session = await setUpDelete(close: true);
          await plugin.deleteSession(session.id);
          final workEnded = plugin.deletedSessionWorkEnded(sessionId: session.id);
          respond(await waitForFrameCount(AcpMethods.sessionClose, 1), const {});
          await workEnded;
          expect(plugin.outsideStops, isEmpty);
        });

        for (final stopped in [true, false]) {
          test("a refused close asks for it, and the process ends unless it worked: $stopped", () async {
            final session = await setUpDelete(close: true);
            plugin.outsideStop = () async => stopped;
            await send(session.id, "stuck turn");
            await waitForFrameCount(AcpMethods.sessionPrompt, 1);

            await plugin.deleteSession(session.id);
            final workEnded = plugin.deletedSessionWorkEnded(sessionId: session.id);
            refuse(await waitForFrameCount(AcpMethods.sessionClose, 1), code: -32603);
            await workEnded.timeout(const Duration(seconds: 1));

            expect(plugin.outsideStops, [session.id]);
            expect(plugin.client, stopped ? isNotNull : isNull);
          });
        }

        test("a second delete neither repeats the stop nor ends the wait for it", () async {
          await setUpDelete(close: true);
          final hold = Completer<bool>();
          plugin.outsideStop = () => hold.future;

          await plugin.deleteSession("from an earlier run");
          await plugin.deleteSession("from an earlier run");
          var ended = false;
          final workEnded = plugin.deletedSessionWorkEnded(sessionId: "from an earlier run").then((_) => ended = true);
          await pump();
          expect(ended, isFalse);
          hold.complete(true);
          await workEnded;
          expect(plugin.outsideStops, ["from an earlier run"]);
        });
      });

      for (final close in [true, false]) {
        test("another loaded session keeps its background command and the process, close offered: $close", () async {
          final stuck = await setUpDelete(close: close);
          final other = await create("session-2");
          // Starts a server in the background and ends its turn: ACP reports no
          // running work, so the session only reads as idle.
          await send(other.id, "start the dev server");
          respond(await waitForFrameCount(AcpMethods.sessionPrompt, 1), {"stopReason": "end_turn"});
          await send(stuck.id, "stuck turn");
          await waitForFrameCount(AcpMethods.sessionPrompt, 2);
          final process = fake;
          final client = plugin.client;
          final logs = BufferingStdout();
          final previousLevel = Log.level;
          Log.level = LogLevel.info;
          addTearDown(() => Log.level = previousLevel);

          await IOOverrides.runZoned(() => plugin.deleteSession(stuck.id), stderr: () => logs);
          var workEnded = false;
          unawaited(plugin.deletedSessionWorkEnded(sessionId: stuck.id).then((_) => workEnded = true));
          await Future<void>.delayed(const Duration(milliseconds: 100));
          expect(plugin.currentWorkState, PluginWorkState.idle);
          expect(plugin.client, same(client));
          expect(logs.text, contains("ends once the 1 other sessions loaded in it are gone"));

          // The leftover turn gets nothing approved and shows nothing.
          events.clear();
          requestPermission(id: 91, sessionId: stuck.id);
          requestPermission(id: 92, sessionId: null);
          fake.emit({
            "jsonrpc": "2.0",
            "method": AcpMethods.sessionUpdate,
            "params": {
              "sessionId": stuck.id,
              "update": {
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": "late"},
              },
            },
          });
          await pump();
          await pump();
          expect(answerTo(id: 91), cancelled);
          expect(answerTo(id: 92), cancelled);
          expect(events, isEmpty);

          // The leftover turn may still write files until its process ends.
          expect(workEnded, isFalse);

          // The other session goes on in the same process.
          await send(other.id, "is it up?");
          respond(await waitForFrameCount(AcpMethods.sessionPrompt, 3), {"stopReason": "end_turn"});
          await pump();
          expect(plugin.client, same(client));

          await IOOverrides.runZoned(() => plugin.deleteSession(other.id), stderr: () => logs);
          await process.exitCode.timeout(const Duration(seconds: 1));
          await pump();
          expect(logs.text, contains("agent process ended after the deletion"));
          expect(workEnded, isTrue);
        });
      }

      test("a prompt sent while the process ends waits and runs on the new one", () async {
        final slow = _SlowExitProcess();
        fake = slow;
        final stuck = await setUpDelete(close: true);
        await send(stuck.id, "stuck turn");
        await waitForFrameCount(AcpMethods.sessionPrompt, 1);
        await plugin.deleteSession(stuck.id);
        await slow.killed.future.timeout(const Duration(seconds: 1));

        final next = fake = FakeAcpProcess();
        final sending = send("session-old", "do not lose me");
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(next.written, isEmpty, reason: "two processes must not hold the same sessions");
        slow.endNow();
        await connect(close: true, load: true);
        await sending;
        final load = await waitForFrameCount(AcpMethods.sessionLoad, 1);
        expect((load["params"] as Map)["sessionId"], "session-old");
        respond(load, const {});
        final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
        expect((prompt["params"] as Map)["sessionId"], "session-old");
        respond(prompt, {"stopReason": "end_turn"});
        await slow.close();
      });

      test("a prompt accepted just before the process ends runs on the new one", () async {
        final stuck = await setUpDelete(close: true);
        await send(stuck.id, "stuck turn");
        await waitForFrameCount(AcpMethods.sessionPrompt, 1);
        plugin.validationHold = Completer<void>();
        final sending = send("session-old", "do not lose me");
        await pump();
        final old = fake;
        await plugin.deleteSession(stuck.id);
        await old.exitCode.timeout(const Duration(seconds: 1));

        fake = FakeAcpProcess();
        plugin.validationHold?.complete();
        await sending;
        await connect(close: true, load: true);
        respond(await waitForFrameCount(AcpMethods.sessionLoad, 1), const {});
        final prompt = await waitForFrameCount(AcpMethods.sessionPrompt, 1);
        expect((prompt["params"] as Map)["sessionId"], "session-old");
        respond(prompt, {"stopReason": "end_turn"});
        await old.close();
      });

      test("a user stop before the delete shows no stopped row once the process ends", () async {
        final session = await setUpDelete(close: true);
        await send(session.id, "stuck turn");
        await waitForFrameCount(AcpMethods.sessionPrompt, 1);
        try {
          await stop(session: session);
        } on Object catch (_) {
          // The stalled turn also outlasts the stop.
        }

        await plugin.deleteSession(session.id);
        await fake.exitCode.timeout(const Duration(seconds: 1));
        await pump();
        expect(stoppedRows(), isEmpty);
      });

      test("a session creation in flight keeps the process until it is done", () async {
        final stuck = await setUpDelete(close: true);
        await send(stuck.id, "stuck turn");
        await waitForFrameCount(AcpMethods.sessionPrompt, 1);
        final creating = plugin.createSession(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          directory: "/repo",
          parentSessionId: null,
          parts: const [],
          userVisibleText: null,
          variant: null,
          agent: null,
          model: null,
        );
        final newSession = await waitForFrameCount(AcpMethods.sessionNew, 2);

        await plugin.deleteSession(stuck.id);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(plugin.client, isNotNull);

        respond(newSession, {"sessionId": "session-2"});
        expect((await creating).id, "session-2");
        await plugin.deleteSession("session-2");
        await fake.exitCode.timeout(const Duration(seconds: 1));
      });

      test("an unanswered close of an idle session ends the process", () async {
        final session = await setUpDelete(close: true);
        await plugin.deleteSession(session.id);
        await fake.exitCode.timeout(const Duration(seconds: 1));
      });

      test("a background sub-agent of a session that can't be closed ends with the process", () async {
        final session = await setUpDelete(close: false);
        spawnChild(parentSessionId: session.id, childSessionId: "child-1");
        await plugin.deleteSession(session.id);
        await fake.exitCode.timeout(const Duration(seconds: 1));
      });

      test("a session the agent does not know is deleted", () async {
        final session = await setUpDelete(close: true);
        final deleting = plugin.deleteSession(session.id);
        refuse(await waitForFrameCount(AcpMethods.sessionClose, 1), code: -32002);
        await deleting;
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(await plugin.getSessionStatuses(), isNot(contains(session.id)));
        expect(plugin.client, isNotNull);
      });

      test("an unrecognised refusal is logged with its details and deletes an idle session", () async {
        final session = await setUpDelete(close: true);
        final logs = BufferingStdout();
        final deleting = IOOverrides.runZoned(() => plugin.deleteSession(session.id), stderr: () => logs);
        refuse(await waitForFrameCount(AcpMethods.sessionClose, 1), code: -32603);
        await deleting;
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(await plugin.getSessionStatuses(), isNot(contains(session.id)));
        expect(plugin.client, isNotNull);
        expect(
          logs.text,
          allOf(
            contains("-32603"),
            contains("Internal error"),
            contains("database is locked"),
            isNot(contains("SECRET")),
          ),
        );
      });
    });
  });
}
