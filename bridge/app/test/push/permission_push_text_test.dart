import "dart:convert";

import "package:acp_plugin/acp_plugin.dart";
import "package:claude_plugin/claude_plugin.dart";
import "package:codex_plugin/codex_plugin.dart";
import "package:codex_plugin/src/api/models/codex_pending_input.dart";
import "package:codex_plugin/src/api/parsers/codex_question_parser.dart";
import "package:codex_plugin/src/repositories/mappers/codex_question_mapper.dart";
import "package:opencode_plugin/opencode_plugin.dart";
import "package:sesori_bridge/src/push/push_dispatcher.dart";
import "package:sesori_bridge/src/push/push_notification_client.dart";
import "package:sesori_bridge/src/push/push_notification_content_builder.dart";
import "package:sesori_bridge/src/push/push_session_state_tracker.dart";
import "package:sesori_bridge/src/runtime/plugin_registry.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

/// Stands for anything a request can say: a command, a path, a tool's name.
const _marker = "ZQMARKER";

void main() {
  for (final plugin in bridgePlugins(hermesEnvironment: () => const {})) {
    group("a ${plugin.displayName} permission push", () {
      final asker = (name: plugin.displayName, viaSesori: false);

      test("names the tool that asks and the kind of step", () async {
        final expected = switch (plugin.id) {
          "claude" => {_claude(tool: "Bash"): "run a command", _claude(tool: "Write"): "change a file"},
          "codex" => {_codex(item: "commandExecution"): "run a command", _codex(item: "fileChange"): "change a file"},
          "opencode" => {_openCode(action: "bash"): "run a command", _openCode(action: "edit"): "change a file"},
          _ => {_acp(kind: "execute"): "run a command", _acp(kind: "edit"): "change a file"},
        };
        for (final MapEntry(key: asked, value: step) in expected.entries) {
          final payload = await _payload(asked: asked, asker: asker);
          expect(payload.title, "Permission requested");
          expect(payload.body, "${plugin.displayName} wants to $step. Open Sesori to see it.");
          expect(jsonEncode(payload.toJson()), isNot(contains(_marker)));
        }
      });

      test("says only that a tool waits when the kind isn't known", () async {
        final payload = await _payload(
          asked: switch (plugin.id) {
            "claude" => _claude(tool: "mcp__${_marker}__$_marker"),
            "codex" => _codex(item: "permissions"),
            "opencode" => _openCode(action: _marker),
            _ => _acp(kind: _marker),
          },
          asker: asker,
        );
        expect(payload.body, "${plugin.displayName} wants to use a tool. Open Sesori to see it.");
        expect(jsonEncode(payload.toJson()), isNot(contains(_marker)));
      });
    });
  }

  test("a request through Sesori's own tools names the agent, never the request", () async {
    for (final (tool, name, body) in const [
      ("Sesori: wake-up command", "Ada", "Ada wants to run a command. Open Sesori to see it."),
      ("Sesori: create task", "Ada", "Ada needs your approval. Open Sesori to see it."),
      (_marker, null, "The assistant needs your approval. Open Sesori to see it."),
    ]) {
      final payload = await _payload(
        asked: _asked(tool: tool),
        asker: (name: name, viaSesori: true),
      );
      expect(payload.body, body);
      expect(jsonEncode(payload.toJson()), isNot(contains(_marker)));
    }
  });
}

BridgeSsePermissionAsked _asked({required String tool}) => BridgeSsePermissionAsked(
  requestID: "r-1",
  sessionID: "s-1",
  displaySessionId: null,
  tool: tool,
  description: _marker,
  allowAlways: false,
);

BridgeSsePermissionAsked _claude({required String tool}) {
  final events = <BridgeSseEvent>[];
  ClaudeApprovalRegistry(
    emit: events.add,
    respond: ({required sessionId, required requestId, required payload}) => true,
  ).handle(
    sessionId: "s-1",
    chatFolder: "/work/chat",
    message: switch (ClaudeStreamMessage.parse({
      "type": "control_request",
      "request_id": "r-1",
      "request": {
        "subtype": "can_use_tool",
        "tool_use_id": "toolu-1",
        "tool_name": tool,
        "description": _marker,
        "input": {"command": _marker, "file_path": "/$_marker", "content": _marker, "description": _marker},
      },
    })) {
      final ClaudeControlRequestMessage message => message,
      final other => fail("not a control request: $other"),
    },
  );
  return events.whereType<BridgeSsePermissionAsked>().single;
}

BridgeSsePermissionAsked _codex({required String item}) {
  final events = <BridgeSseEvent>[];
  ApprovalRegistry(
    emit: events.add,
    questionParser: const CodexQuestionParser(),
    questionMapper: const CodexQuestionMapper(),
    respond: (id, result) {},
    respondError: (id, code, message) {},
    sendAsyncAnswer: ({required sessionId, required text}) async {},
    resolvePendingInputScope: ({required sessionId}) => (sourceSessionIds: [sessionId], displaySessionId: sessionId),
    idGenerator: null,
  ).handleRequest(
    CodexPendingRequest(
      request: CodexServerRequest(
        id: 1,
        method: "item/$item/requestApproval",
        params: const {"threadId": "s-1", "command": _marker, "cwd": "/$_marker", "reason": _marker},
      ),
    ),
  );
  return events.whereType<BridgeSsePermissionAsked>().single;
}

BridgeSsePermissionAsked _acp({required String kind}) {
  final events = <BridgeSseEvent>[];
  AcpApprovalRegistry(
    emit: events.add,
    respond: (id, result) {},
    respondError: (id, code, message) {},
    idGenerator: null,
    activeSessionResolver: null,
  ).handleRequest(
    AcpServerRequest(
      id: 1,
      method: "session/request_permission",
      params: {
        "sessionId": "s-1",
        "toolCall": {"toolCallId": _marker, "title": _marker, "kind": kind},
        "options": const [
          {"optionId": "ok", "name": _marker, "kind": "allow_once"},
        ],
      },
    ),
  );
  return events.whereType<BridgeSsePermissionAsked>().single;
}

BridgeSsePermissionAsked _openCode({required String action}) {
  final asked = const PluginModelMapper(messagePartMapper: MessagePartMapper(), maxTranscriptAttachmentBytes: 0)
      .mapPermission(
        PermissionRequest(
          id: "r-1",
          sessionID: "s-1",
          permission: action,
          patterns: const [_marker],
          metadata: const {"command": _marker},
          always: const [_marker],
          tool: null,
        ),
        displaySessionId: null,
      );
  return BridgeSsePermissionAsked(
    requestID: asked.id,
    sessionID: asked.sessionID,
    displaySessionId: asked.displaySessionId,
    tool: asked.tool,
    description: asked.description,
    allowAlways: asked.allowAlways,
  );
}

/// The complete payload the bridge sends for [asked].
Future<SendNotificationPayload> _payload({
  required BridgeSsePermissionAsked asked,
  required PushPermissionAsker asker,
}) async {
  // The plugin's mapping really carried the text, so its absence means something.
  expect("${asked.tool} ${asked.description}", contains(_marker));
  final client = _RecordingClient();
  PushDispatcher(
    client: client,
    tracker: PushSessionStateTracker(now: DateTime.now),
    contentBuilder: const PushNotificationContentBuilder(),
    bridgeIdProvider: FakeBridgeIdProvider("br_1"),
  ).dispatchImmediateIfApplicable(
    event: SesoriSseEvent.permissionAsked(
      requestID: asked.requestID,
      sessionID: asked.sessionID,
      displaySessionId: asked.displaySessionId,
      tool: asked.tool,
      description: asked.description,
      allowAlways: asked.allowAlways,
    ),
    permissionAsker: asker,
    ownChat: null,
  );
  await pumpEventQueue();
  return client.sent.single;
}

class _RecordingClient() implements PushNotificationClient {
  final List<SendNotificationPayload> sent = [];

  @override
  Future<SendNotificationResponse> sendNotification({required SendNotificationPayload payload}) async {
    sent.add(payload);
    return const SendNotificationResponse(devicesNotified: 1, outcome: NotificationSendOutcome.sent);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
