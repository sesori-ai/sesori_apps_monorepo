import "dart:convert";

import "package:codex_plugin/src/api/models/codex_rollout_dto.dart";
import "package:codex_plugin/src/repositories/codex_mcp_script_tracker.dart";
import "package:codex_plugin/src/repositories/mappers/codex_image_attachment_mapper.dart";
import "package:codex_plugin/src/repositories/mappers/codex_rollout_tool_mapper.dart";
import "package:test/test.dart";

// Line shapes recorded from Codex 0.180.0.
const _listTasks = "const r = await tools.mcp__sesori_bridge__list_tasks({}); text(JSON.stringify(r));";
const _printedResult = '{"content":[{"type":"text","text":"No scheduled tasks."}],"isError":false}';
const _structuredResult = '{"content":[{"type":"text","text":"Two notes."}],"structuredContent":{"count":2}}';
const _resourceResult = '{"content":[{"type":"resource_link","uri":"file:///notes.md","name":"notes"}]}';
const _done = "Script completed\nWall time 0.1 seconds\nOutput:\n";

CodexRolloutLineDto _response(Map<String, Object?> payload) =>
    CodexRolloutLineDto.fromJson({"type": "response_item", "payload": payload});

CodexRolloutLineDto _script({String id = "call-1", String input = _listTasks}) =>
    _response({"type": "custom_tool_call", "call_id": id, "name": "exec", "input": input});

CodexRolloutLineDto _output({String id = "call-1", String header = _done, List<String> printed = const []}) =>
    _response({
      "type": "custom_tool_call_output",
      "call_id": id,
      // Codex writes a script that printed nothing as a plain string.
      "output": printed.isEmpty
          ? header
          : [
              for (final text in [header, ...printed]) {"type": "input_text", "text": text},
            ],
    });

CodexRolloutLineDto _item(Map<String, Object?> item) => CodexRolloutLineDto.fromJson({
  "type": "event_msg",
  "payload": {"type": "item_completed", "thread_id": "t", "turn_id": "u", "item": item},
});

CodexRolloutLineDto _call({String id = "exec-1", String server = "sesori_bridge", String result = _printedResult}) =>
    _item({
      "type": "McpToolCall",
      "id": id,
      "server": server,
      "tool": "list_tasks",
      "arguments": <String, Object?>{},
      "status": "completed",
      "result": jsonDecode(result),
    });

List<String> _replaced(List<CodexRolloutLineDto> lines) {
  final tracker = CodexMcpScriptTracker(
    rolloutToolMapper: const CodexRolloutToolMapper(imageAttachmentMapper: CodexImageAttachmentMapper()),
  );
  return [for (final line in lines) ?tracker.observe(threadId: "t", line: line)];
}

void main() {
  test("the tool's row replaces a script that only called one MCP tool", () {
    for (final printed in [
      <String>[],
      [_printedResult],
      ["No scheduled tasks."],
    ]) {
      expect(_replaced([_script(), _call(), _output(printed: printed)]), ["call-1"], reason: "$printed");
    }
  });

  test("another server's tool replaces its script too", () {
    expect(
      _replaced([
        _script(input: "text(JSON.stringify(await tools.mcp__other__list_tasks({})));"),
        _call(server: "other"),
        _output(printed: [_printedResult]),
      ]),
      ["call-1"],
    );
  });

  final kept = {
    "printed words of its own": [
      _script(),
      _call(),
      _output(printed: [_printedResult, "All clear"]),
    ],
    "ran a command": [
      _script(),
      _call(),
      _item({"type": "CommandExecution", "id": "exec-2"}),
      _output(),
    ],
    "called two MCP tools": [_script(), _call(), _call(id: "exec-2"), _output()],
    "names a second tool that left no item": [
      _script(input: "await tools.mcp__sesori_bridge__list_tasks({}); await tools.other({});"),
      _call(),
      _output(),
    ],
    "failed": [
      _script(),
      _call(),
      _output(header: "Script failed\nWall time 0.1 seconds\nOutput:\n", printed: ["Script error:\nboom"]),
    ],
    "goes on in the background": [
      _script(),
      _call(),
      _output(header: "Script running with cell ID 7\nWall time 10.0 seconds\nOutput:\n"),
    ],
    "got structured data the tool's row leaves out": [
      _script(),
      _call(result: _structuredResult),
      _output(printed: [_structuredResult]),
    ],
    "got structured data and printed nothing": [_script(), _call(result: _structuredResult), _output()],
    "got content the tool's row cannot show": [
      _script(),
      _call(result: _resourceResult),
      _output(printed: [_resourceResult]),
    ],
    "called no tool": [_script(), _output()],
    "ran beside another script": [
      _script(),
      _script(id: "call-2"),
      _call(),
      _call(id: "exec-2"),
      _output(),
      _output(id: "call-2"),
    ],
  };
  for (final MapEntry(key: name, value: lines) in kept.entries) {
    test("a script that $name keeps its row", () => expect(_replaced(lines), isEmpty));
  }

  test("a call the model made itself leaves an open script alone", () {
    expect(_replaced([_script(), _call(id: "call-9"), _output()]), isEmpty);
  });
}
