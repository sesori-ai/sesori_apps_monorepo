import "dart:convert";

import "package:drift/drift.dart" show Value;
import "package:sesori_bridge/src/api/database/history/chat_history_database.dart";
import "package:sesori_bridge/src/repositories/models/tool_output_lookup.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_chat_history.dart";

const _sessionId = "ses_a";
const _messageId = "msg_1";

void main() {
  test("a page loads when a stored part no longer decodes", () async {
    final history = createTestChatHistory();
    await history.service.captureMessage(sessionId: _sessionId, message: _assistant);
    for (final part in [
      _messageAgentPart(id: "p1", output: null),
      _messageAgentPart(id: "p2", output: null),
      const MessagePart.text(id: "p3", sessionID: _sessionId, messageID: _messageId, text: "Done."),
    ]) {
      await history.service.capturePart(sessionId: _sessionId, part: part);
    }
    // p1 as a bridge before the message sheet stored it; p2 with a detail no
    // build can read.
    await _rewritePartJson(
      history: history,
      partId: "p1",
      rewrite: (json) => (json["sesoriDetail"] as Map<String, dynamic>)
        ..remove("truncated")
        ..remove("messageId"),
    );
    await _rewritePartJson(
      history: history,
      partId: "p2",
      rewrite: (json) => (json["sesoriDetail"] as Map<String, dynamic>)["agentId"] = 42,
    );

    final parts = (await history.repository.getSessionMessages(
      sessionId: _sessionId,
      storageScope: testAttachmentStorageScope(sessionId: _sessionId),
    )).messages.single.parts;

    expect(parts.map((part) => part.id), ["p1", "p2", "p3"]);
    expect(
      parts[0],
      isA<MessagePartTool>().having(
        (part) => part.sesoriDetail,
        "sesoriDetail",
        const SesoriToolDetail.messageAgent(
          agentId: "a1",
          agentName: "SEO",
          preview: "Revert it.",
          workItem: null,
          messageId: null,
          text: null,
        ),
      ),
    );
    expect(parts[1], isA<MessagePartTool>().having((part) => part.sesoriDetail, "sesoriDetail", isNull));
    expect(parts[2], isA<MessagePartText>());
  });

  test("an expanded tool whose stored detail no longer decodes still shows its output", () async {
    final history = createTestChatHistory();
    await history.service.captureMessage(sessionId: _sessionId, message: _assistant);
    await history.service.capturePart(
      sessionId: _sessionId,
      part: _messageAgentPart(id: "p1", output: "Sent."),
    );
    await _rewritePartJson(
      history: history,
      partId: "p1",
      rewrite: (json) => (json["sesoriDetail"] as Map<String, dynamic>)["agentId"] = 42,
    );

    final lookup = await history.repository.getToolOutput(sessionId: _sessionId, messageId: _messageId, partId: "p1");

    expect(lookup, isA<ToolOutputFound>().having((found) => found.output, "output", "Sent."));
  });

  test("the prompt index lists prompts when a stored part no longer decodes", () async {
    final history = createTestChatHistory();
    await history.service.captureMessage(
      sessionId: _sessionId,
      message: const Message.user(
        invocation: null,
        handoff: null,
        id: "u1",
        sessionID: _sessionId,
        agent: null,
        time: MessageTime(created: 0, completed: null),
        promptId: null,
      ),
    );
    await history.service.capturePart(
      sessionId: _sessionId,
      part: const MessagePart.text(id: "u1-text", sessionID: _sessionId, messageID: "u1", text: "Revert it"),
    );
    await history.service.captureMessage(sessionId: _sessionId, message: _assistant);
    await history.service.capturePart(
      sessionId: _sessionId,
      part: _messageAgentPart(id: "p1", output: null),
    );
    await _rewritePartJson(
      history: history,
      partId: "p1",
      rewrite: (json) => json["state"] = 42,
    );

    final entries = await history.repository.getPromptIndex(sessionId: _sessionId, turnEndMessageIds: const {});

    expect([for (final entry in entries) (entry.messageId, entry.preview)], [("u1", "Revert it")]);
  });
}

const _assistant = Message.assistant(
  id: _messageId,
  sessionID: _sessionId,
  agent: "sesori",
  modelID: "test-model",
  providerID: "test-provider",
  time: MessageTime(created: 1, completed: 2),
  notice: null,
);

MessagePart _messageAgentPart({required String id, required String? output}) => MessagePart.tool(
  id: id,
  sessionID: _sessionId,
  messageID: _messageId,
  tool: "mcp__sesori_bridge__message_agent",
  state: ToolState(status: ToolStatus.completed, title: null, shellCommand: null, output: output, error: null),
  sesoriTool: "message_agent",
  sesoriDetail: const SesoriToolDetail.messageAgent(
    agentId: "a1",
    agentName: "SEO",
    preview: "Revert it.",
    workItem: null,
    truncated: true,
    messageId: "msg-1",
    text: null,
  ),
);

Future<void> _rewritePartJson({
  required TestChatHistory history,
  required String partId,
  required void Function(Map<String, dynamic> json) rewrite,
}) async {
  final table = history.database.historyPartsTable;
  final row = await (history.database.select(table)..where((row) => row.partId.equals(partId))).getSingle();
  final json = jsonDecode(row.partJson) as Map<String, dynamic>;
  rewrite(json);
  await (history.database.update(table)..where((row) => row.partId.equals(partId))).write(
    HistoryPartsTableCompanion(partJson: Value(jsonEncode(json))),
  );
}
