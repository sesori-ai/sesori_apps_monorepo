import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:cursor_plugin/src/repositories/mappers/cursor_task_mapper.dart";
import "package:cursor_plugin/src/repositories/trackers/cursor_task_replay_tracker.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

const _sessionId = "root";

void main() {
  group("CursorTaskReplayTracker", () {
    test("forwards every notification before replay-local indexing", () {
      final standard = _RecordingReplayCollector();
      final tracker = _tracker(standardCollector: standard);
      const foreign = AcpNotification(method: "cursor/task", params: {"toolCallId": "task-1"});
      final task = _notification(update: _toolCall());
      tracker
        ..consumeNotification(notification: foreign)
        ..consumeNotification(notification: task);
      expect(standard.notifications, [foreign, task]);
    });
    test("two prompts without a reply between them stay two, each with its pictures", () {
      Map<String, dynamic> userChunk({required Map<String, dynamic> content}) => {
        "sessionUpdate": "user_message_chunk",
        "content": content,
      };
      final messages = _build(
        tracker: _load(
          updates: [
            userChunk(content: {"type": "text", "text": "Run the tests"}),
            userChunk(content: {"type": "image", "data": "iVBORw0KGgo=", "mimeType": "image/png"}),
            userChunk(content: {"type": "text", "text": "Then commit"}),
          ],
        ),
      );

      expect(messages.map((message) => message.parts.length), [2, 1]);
      expect(
        messages.map((message) => message.parts.whereType<PluginMessagePartText>().single.text),
        ["Run the tests", "Then commit"],
      );
    });
    test("preserves non-Task output and safely diagnoses malformed Task output", () {
      final update = _toolCall(input: const {"_toolName": "shell"}, status: "completed")
        ..["rawOutput"] = const {"stdout": "done"};
      final notification = _notification(update: update);
      final standard = _collector()..consumeNotification(notification: notification);
      final tracker = _tracker();
      final malformedTracker = _tracker();
      final stderrLines = <String>[];
      IOOverrides.runZoned(() {
        tracker.consumeNotification(notification: notification);
        malformedTracker
          ..consumeNotification(notification: _notification(update: _toolCall()))
          ..consumeNotification(
            notification: _notification(
              update: _terminal(rawOutput: {"isBackground": "false", "transcript": "secret"}),
            ),
          )
          ..consumeNotification(notification: _notification(update: _toolCall()..["toolCallId"] = 42));
      }, stderr: () => CapturingStdout(lines: stderrLines));
      expect(stderrLines.join(), allOf(contains("malformed replay Task output"), isNot(contains("secret"))));
      expect(stderrLines.join(), contains("malformed replay tool-call ID"));
      expect(
        _build(tracker: tracker),
        standard.buildWithAssistantSelection(modelId: "model", providerId: "cursor", variant: "high"),
      );
    });
    test("replaces one complete foreground generic part in order with stable replay identity", () {
      final updates = [
        _text(text: "before"),
        _toolCall(title: "Task: Inspect"),
        _terminal(
          rawOutput: {"durationMs": 42, "isBackground": false},
          content: const [
            {
              "type": "content",
              "content": {"type": "text", "text": "final report"},
            },
            {
              "type": "content",
              "content": {"type": "image", "data": "AA==", "mimeType": "image/png", "uri": null},
            },
          ],
        ),
        _terminal(status: "future"),
        _text(text: "after"),
      ];
      final first = _build(tracker: _load(updates: updates));
      final second = _build(tracker: _load(updates: updates));
      expect(second, first, reason: "independent loads use equivalent replay-local fields");
      expect(first.map((message) => message.parts.single.type), [
        PluginMessagePartType.text,
        PluginMessagePartType.subtask,
        PluginMessagePartType.text,
      ]);
      final message = first[1];
      final tile = message.parts.single as PluginMessagePartSubtask;
      final toolMessageId = AcpEventMapper.toolMessageId(sessionId: _sessionId, toolCallId: "task-1");
      expect((message.info.id, tile.id), (toolMessageId, AcpEventMapper.toolPartId(messageId: toolMessageId)));
      expect((tile.sessionID, tile.messageID), (_sessionId, message.info.id));
      expect((tile.prompt, tile.description, tile.agent), ("Inspect code", "Inspect", "unspecified"));
      expect(tile.childSessionID, isNull);
      // The title-only call names its tool by that title, so the title is not repeated.
      expect(
        (
          tile.taskState?.status,
          tile.taskState?.title,
          tile.taskState?.output,
          tile.taskState?.attachments.length,
        ),
        (PluginToolStatus.completed, null, "final report", 1),
      );
      expect(first.expand((message) => message.parts).whereType<PluginMessagePartTool>(), isEmpty);
    });
    test("merges separately replayed facts using an opaque tool-call ID", () {
      final updates = [
        _toolCall()..["toolCallId"] = " task-1 ",
        {"sessionUpdate": "tool_call_update", "toolCallId": " task-1 ", "status": "completed"},
        {
          "sessionUpdate": "tool_call_update",
          "toolCallId": " task-1 ",
          "rawOutput": {"isBackground": false},
        },
      ];
      expect(_build(tracker: _load(updates: updates)).single.parts.single, isA<PluginMessagePartSubtask>());
    });
    test("background, incomplete, malformed, unknown, and nonterminal facts stay generic", () {
      final foreground = {"isBackground": false};
      final cases = <(String, Object, Map<String, dynamic>?)>[
        ("background", _input(), _terminal(rawOutput: {"isBackground": true})),
        ("missing output", _input(), _terminal()),
        ("malformed output", _input(), _terminal(rawOutput: {"isBackground": "false"})),
        ("missing enum", _input(subagentType: const <String, Object?>{}), _terminal(rawOutput: foreground)),
        (
          "unknown tagged variant",
          _input(
            subagentType: const {"future": <String, Object?>{}},
          ),
          _terminal(rawOutput: foreground),
        ),
        ("malformed presentation", _input(subagentType: "unspecified"), _terminal(rawOutput: foreground)),
        ("blank prompt", _input(prompt: " "), _terminal(rawOutput: foreground)),
        ("blank description", _input(description: ""), _terminal(rawOutput: foreground)),
        ("malformed input", _input(prompt: 7), _terminal(rawOutput: foreground)),
        ("unknown tool", _input(toolName: "future"), _terminal(rawOutput: foreground)),
        ("pending", _input(), null),
        ("running", _input(), _terminal(status: "in_progress")),
        ("failed", _input(), _terminal(status: "failed")),
        ("unknown status", _input(), _terminal(status: "future")),
      ];
      for (final taskCase in cases) {
        final part = _build(
          tracker: _load(
            updates: [
              _toolCall(input: taskCase.$2, title: taskCase.$1),
              ?taskCase.$3,
            ],
          ),
        ).single.parts.single;
        expect(part, isA<PluginMessagePartTool>(), reason: taskCase.$1);
      }
    });
    test("update-only, unmatched, foreign-session, and absent facts never synthesize tiles", () {
      final updateOnly = _load(
        updates: [
          _terminal(rawOutput: {"isBackground": false}),
        ],
      );
      expect(_build(tracker: updateOnly).single.parts.single, isA<PluginMessagePartTool>());
      final unmatched = _load(
        updates: [
          _toolCall(),
          _terminal(rawOutput: {"isBackground": false})..["toolCallId"] = "other",
        ],
      );
      expect(_build(tracker: unmatched).expand((message) => message.parts), everyElement(isA<PluginMessagePartTool>()));
      final foreign = _tracker()
        ..consumeNotification(
          notification: _notification(
            update: _toolCall(status: "completed"),
            sessionId: "other",
          ),
        );
      expect(_build(tracker: foreign).single.parts.single, isA<PluginMessagePartTool>());
      expect(_build(tracker: _tracker()), isEmpty, reason: "native cancelled replay absence remains absence");
    });
  });
}

Map<String, dynamic> _input({
  String toolName = "task",
  Object? prompt = "Inspect code",
  Object? description = "Inspect",
  Object? subagentType = const {"unspecified": <String, Object?>{}},
}) => {
  "_toolName": toolName,
  "prompt": prompt,
  "description": description,
  "subagentType": subagentType,
};
Map<String, dynamic> _toolCall({Object? input, String title = "Task", String status = "pending"}) => {
  "sessionUpdate": "tool_call",
  "toolCallId": "task-1",
  "title": title,
  "status": status,
  "rawInput": input ?? _input(),
  if (status == "completed") "rawOutput": {"isBackground": false},
};
Map<String, dynamic> _terminal({String status = "completed", Object? rawOutput, Object? content}) => {
  "sessionUpdate": "tool_call_update",
  "toolCallId": "task-1",
  "status": status,
  "rawOutput": ?rawOutput,
  "content": ?content,
};
Map<String, dynamic> _text({required String text}) => {
  "sessionUpdate": "agent_message_chunk",
  "messageId": "m1",
  "content": {"type": "text", "text": text},
};
AcpNotification _notification({required Map<String, dynamic> update, String sessionId = _sessionId}) => AcpNotification(
  method: AcpMethods.sessionUpdate,
  params: {"sessionId": sessionId, "update": update},
);
CursorTaskReplayTracker _tracker({AcpReplayCollector? standardCollector}) => CursorTaskReplayTracker(
  sessionId: _sessionId,
  standardCollector: standardCollector ?? _collector(),
  taskMapper: const CursorTaskMapper(),
);
CursorTaskReplayTracker _load({required List<Map<String, dynamic>> updates}) {
  final tracker = _tracker();
  for (final update in updates) {
    tracker.consumeNotification(notification: _notification(update: update));
  }
  return tracker;
}

List<PluginMessageWithParts> _build({required CursorTaskReplayTracker tracker}) => tracker.buildWithAssistantSelection(
  modelId: "model",
  providerId: "cursor",
  variant: "high",
);
AcpReplayCollector _collector() => AcpReplayCollector(
  sessionUpdateNormalizer: null,
  shellCommandResolver: null,
  toolNameResolver: null,
  sesoriToolResolver: null,
  sessionId: _sessionId,
  agentId: "cursor",
  initialUserMessage: null,
  messageIdOverride: null,
  messageTimeResolver: null,
  haltClassifier: null,
  toolPartReplacement: null,
  toolPartSuppression: null,
);

final class _RecordingReplayCollector() extends AcpReplayCollector {
  this
    : super(
        sessionUpdateNormalizer: null,
        shellCommandResolver: null,
        toolNameResolver: null,
        sesoriToolResolver: null,
        sessionId: _sessionId,
        agentId: "cursor",
        initialUserMessage: null,
        messageIdOverride: null,
        messageTimeResolver: null,
        haltClassifier: null,
        toolPartReplacement: null,
        toolPartSuppression: null,
      );
  final List<AcpNotification> notifications = [];
  @override
  void consumeNotification({required AcpNotification notification}) {
    notifications.add(notification);
    super.consumeNotification(notification: notification);
  }
}
