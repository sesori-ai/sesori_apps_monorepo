import "package:claude_plugin/claude_plugin.dart";
import "package:opencode_plugin/opencode_plugin.dart";
import "package:opencode_plugin/src/models/openapi/tool_part.g.dart";
import "package:pi_plugin/src/api/models/pi_event.dart";
import "package:pi_plugin/src/api/models/pi_session_history_dto.dart";
import "package:pi_plugin/src/repositories/mappers/pi_history_mapper.dart";
import "package:pi_plugin/src/repositories/mappers/pi_message_identity_builder.dart";
import "package:pi_plugin/src/services/pi_event_dispatcher.dart";
import "package:pi_plugin/src/trackers/pi_message_identity_tracker.dart";
import "package:pi_plugin/src/trackers/pi_tool_tracker.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_to_shared_mapping.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

ToolStateFull _state({required PluginMessagePart part}) =>
    (part.toShared(sessionId: "s") as MessagePartTool).state as ToolStateFull;

void main() {
  test("a step that is no shell command shows why it was not run, and no other error", () {
    for (final (error, shown) in [
      ("Not run: refused or not answered in time", "Not run: refused or not answered in time"),
      ("You didn't allow this step", "You didn't allow this step"),
      ("write_file failed for a.txt: No space", null),
    ]) {
      final state = PluginToolState(
        status: PluginToolStatus.error,
        title: "write_file: a.txt",
        shellCommand: null,
        output: null,
        error: error,
        attachments: const [],
      ).toShared(retainSummary: false);
      expect(state.error, shown);
    }
  });

  for (final failed in [false, true]) {
    test("Claude Agent outcome survives common projection failed=$failed", () {
      final prompt = "😀" * (maxToolOutputLength + 2);
      final block =
          const ClaudeContentMapper()
                  .map(
                    content: {
                      "type": "tool_use",
                      "id": "task",
                      "name": "Agent",
                      "input": {"description": "Explore", "prompt": prompt, "subagent_type": "explore"},
                    },
                  )
                  .single
              as ClaudeMappedToolUseContentBlock;
      final tracker = ClaudeToolTracker();
      tracker.start(
        sessionId: "s",
        messageId: "m",
        blockIndex: 0,
        toolId: block.id,
        name: block.name,
        input: block.input,
      );
      final outcome = "😀" * (maxToolOutputLength + 2);
      final completed =
          tracker.complete(
            sessionId: "s",
            toolId: block.id,
            output: outcome,
            isError: failed,
            attachments: const [],
            result: ClaudeToolUseResult.parse({"status": "completed", "agentId": "child"}),
          ) ??
          fail("the tracker did not complete the task tool");
      final livePart = completed.toPart() ?? fail("the completed task tool has no part");
      final part = MessagePart.fromJson(livePart.toShared(sessionId: "stable").toJson()) as MessagePartSubtask;
      final replayPart = const ClaudeHistoryMapper(content: ClaudeContentMapper())
          .map(
            sessionId: "s",
            agentId: null,
            commands: const [],
            residentTaskToolUseIds: const {},
            catalogModelId: null,
            records: [
              ClaudeTranscriptAssistantRecord(
                id: "m",
                model: null,
                effort: null,
                content: [
                  {
                    "type": "tool_use",
                    "id": "task",
                    "name": "Agent",
                    "input": {"description": "Explore", "prompt": prompt, "subagent_type": "explore"},
                  },
                ],
                cwd: null,
                timestamp: null,
                isSidechain: null,
                agentId: null,
                sessionId: "s",
              ),
              ClaudeTranscriptUserRecord(
                id: "u",
                content: [
                  {"type": "tool_result", "tool_use_id": "task", "content": outcome, "is_error": failed},
                ],
                isMeta: false,
                isVisibleInTranscriptOnly: false,
                toolUseResult: ClaudeToolUseResult.parse({"status": "completed", "agentId": "child"}),
                originKind: ClaudeMessageOriginKind.unknown,
                isUnattributedSdkRecord: false,
                isCompactSummary: false,
                cwd: null,
                timestamp: null,
                isSidechain: null,
                agentId: null,
                sessionId: "s",
              ),
            ],
          )
          .expand((message) => message.parts)
          .whereType<PluginMessagePartSubtask>()
          .single;
      final replay = MessagePart.fromJson(replayPart.toShared(sessionId: "stable").toJson()) as MessagePartSubtask;
      expect(replay, part);
      expect(part.childSessionID, "agent-child");
      expect(part.prompt, "😀" * maxToolOutputLength);
      expect(part.description, "Explore");
      expect(part.agent, "explore");
      final taskState = part.taskState ?? fail("the subtask has no task state");
      expect(taskState.status, failed ? ToolStatus.error : ToolStatus.completed);
      final fullState = taskState as ToolStateFull;
      expect(failed ? fullState.error : fullState.output, "😀" * maxToolOutputLength);
    });
    for (final shell in [false, true]) {
      test("Claude backend content live tracker/history projection shell=$shell failed=$failed", () {
        final name = shell ? "Bash" : "Read";
        final input = {"command": "pwd", "file_path": "lib/main.dart"};
        final content = {"type": "tool_use", "id": "c", "name": name, "input": input};
        final blocks = const ClaudeContentMapper().map(content: content);
        final block = blocks.single as ClaudeMappedToolUseContentBlock;
        final tracker = ClaudeToolTracker();
        tracker.start(
          sessionId: "s",
          messageId: "m",
          blockIndex: 0,
          toolId: block.id,
          name: block.name,
          input: block.input,
        );
        final result =
            const ClaudeContentMapper()
                    .map(
                      content: {
                        "type": "tool_result",
                        "tool_use_id": "c",
                        "content": "result",
                        "is_error": failed,
                      },
                    )
                    .single
                as ClaudeMappedToolResultContentBlock;
        final completed =
            tracker.complete(
              sessionId: "s",
              toolId: "c",
              output: result.output,
              isError: failed,
              attachments: const [],
              result: const ClaudeToolUseResultAbsent(),
            ) ??
            fail("the tracker did not complete the tool");
        final live = completed.toPart() ?? fail("the completed tool has no part");
        final history = const ClaudeHistoryMapper(content: ClaudeContentMapper())
            .map(
              sessionId: "s",
              agentId: null,
              commands: const [],
              residentTaskToolUseIds: const {},
              catalogModelId: null,
              records: [
                ClaudeTranscriptAssistantRecord(
                  id: "m",
                  model: null,
                  effort: null,
                  content: [content],
                  cwd: null,
                  timestamp: null,
                  isSidechain: null,
                  agentId: null,
                  sessionId: "s",
                ),
                ClaudeTranscriptUserRecord(
                  id: "u",
                  content: [
                    {"type": "tool_result", "tool_use_id": "c", "content": "result", "is_error": failed},
                  ],
                  isMeta: false,
                  isVisibleInTranscriptOnly: false,
                  toolUseResult: const ClaudeToolUseResultAbsent(),
                  originKind: ClaudeMessageOriginKind.unknown,
                  isUnattributedSdkRecord: false,
                  isCompactSummary: false,
                  cwd: null,
                  timestamp: null,
                  isSidechain: null,
                  agentId: null,
                  sessionId: "s",
                ),
              ],
            )
            .expand((message) => message.parts)
            .whereType<PluginMessagePartTool>()
            .single;
        final state = _state(part: live);
        expect(state, _state(part: history));
        expect(state.shellCommand, shell ? "pwd" : null);
        expect(state.title, shell ? "pwd" : "lib/main.dart");
        expect(state.output, shell && !failed ? "result" : null);
        expect(state.error, shell && failed ? "result" : null);
        expect(state.status, failed ? ToolStatus.error : ToolStatus.completed);
      });

      test("Pi backend live/history projection shell=$shell failed=$failed", () {
        final name = shell ? "bash" : "read";
        final assistant = <String, dynamic>{
          "role": "assistant",
          "provider": "p",
          "model": "m",
          "timestamp": 1,
          "stopReason": "toolUse",
          "content": [
            {
              "type": "toolCall",
              "id": "c",
              "name": name,
              "arguments": {"command": "pwd", "path": "lib/main.dart"},
            },
          ],
        };
        final content = [
          {"type": "text", "text": "result"},
        ];
        final history = PiHistoryMapper(pluginId: "pi");
        final dispatcher = PiEventDispatcher(
          historyMapper: history,
          identityTracker: PiMessageIdentityTracker(pluginId: "pi"),
          toolTracker: PiToolTracker(),
        );
        dispatcher.map(
          sessionId: "s",
          event: PiEvent.parse(type: "message_end", json: {"type": "message_end", "message": assistant}),
          now: DateTime.utc(2026),
        );
        final live = dispatcher
            .map(
              sessionId: "s",
              event: PiEvent.parse(
                type: "tool_execution_end",
                json: {
                  "type": "tool_execution_end",
                  "toolCallId": "c",
                  "toolName": name,
                  "isError": failed,
                  "result": {"content": content},
                },
              ),
              now: DateTime.utc(2026),
            )
            .whereType<BridgeSseMessagePartUpdated>()
            .single
            .part;
        final replay = history
            .map(
              sessionId: "s",
              leafId: "r",
              identities: PiMessageIdentityBuilder(pluginId: "pi", sessionId: "s"),
              entries: [
                PiSessionEntryDto.fromJson({
                  "type": "message",
                  "id": "a",
                  "parentId": null,
                  "timestamp": "2026-09-08T10:00:00Z",
                  "message": assistant,
                }),
                PiSessionEntryDto.fromJson({
                  "type": "message",
                  "id": "r",
                  "parentId": "a",
                  "timestamp": "2026-09-08T10:00:01Z",
                  "message": {
                    "role": "toolResult",
                    "toolCallId": "c",
                    "toolName": name,
                    "content": content,
                    "isError": failed,
                    "timestamp": 2,
                  },
                }),
              ],
            )
            .expand((message) => message.parts)
            .whereType<PluginMessagePartTool>()
            .single;
        final state = _state(part: live);
        expect(state, _state(part: replay));
        expect(state.shellCommand, shell ? "pwd" : null);
        expect(state.title, shell ? "pwd" : "lib/main.dart");
        expect(state.output, shell && !failed ? "result" : null);
        expect(state.error, shell && failed ? "result" : null);
        expect(state.status, failed ? ToolStatus.error : ToolStatus.completed);
      });

      test("OpenCode typed live/REST tool projection shell=$shell failed=$failed", () {
        final raw = <String, dynamic>{
          "type": "tool",
          "id": "t",
          "sessionID": "s",
          "messageID": "m",
          "callID": "c",
          "tool": shell ? "bash" : "read",
          "state": {
            "status": failed ? "error" : "completed",
            "input": {"command": "pwd"},
            "title": "not authority",
            if (failed) "error": "result" else "output": "result",
            "metadata": <String, dynamic>{},
            "time": {"start": 0, "end": 1},
          },
        };
        // Both SSE and REST use the owning generated ToolPart and MessagePartMapper.
        final state = _state(part: const MessagePartMapper().mapPart(ToolPart.fromJson(raw)));
        expect(state.shellCommand, shell ? "pwd" : null);
        // OpenCode's own title is display data; only the command is authority.
        // Its error state carries no title, so a failed ordinary tool has none.
        expect(
          state.title,
          shell
              ? "pwd"
              : failed
              ? null
              : "not authority",
        );
        expect(state.output, shell && !failed ? "result" : null);
        expect(state.error, shell && failed ? "result" : null);
        expect(state.status, failed ? ToolStatus.error : ToolStatus.completed);
      });
    }
  }
}
