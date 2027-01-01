import "package:codex_plugin/codex_plugin.dart";
import "package:codex_plugin/src/api/parsers/codex_image_bearing_item_parser.dart";
import "package:codex_plugin/src/repositories/mappers/codex_image_attachment_mapper.dart";
import "package:codex_plugin/src/repositories/mappers/codex_user_content_mapper.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_message_mapper.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_to_shared_mapping.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_chat_history.dart";

const _sessionId = "ses_a";
const _threadId = "t-1";
const _startedAt = 1794729600000;

/// Codex's rollout of the cut-off turn: the prompt and the abort, no reply.
const _rollout = [
  MessageWithParts(
    info: Message.user(
      id: "u-prompt",
      sessionID: _sessionId,
      agent: null,
      time: MessageTime(created: _startedAt - 1000, completed: null),
      promptId: null,
      invocation: null,
      handoff: null,
    ),
    parts: [
      MessagePart.text(id: "u-prompt-text", sessionID: _sessionId, messageID: "u-prompt", text: "Write a poem"),
    ],
  ),
  MessageWithParts(
    info: Message.error(
      id: "turn-1",
      sessionID: _sessionId,
      agent: "codex",
      modelID: "test-model",
      providerID: "test-provider",
      kind: MessageErrorKind.stopped,
      errorName: "Interrupted",
      errorMessage: "Stopped",
      time: MessageTime(created: _startedAt + 5000, completed: null),
    ),
    parts: [],
  ),
];

void main() {
  /// Streams a reply, imports as opening the chat mid-reply does, ends the
  /// turn as a stopping bridge does if [snapshot], and imports again as the
  /// first open after the restart does.
  Future<List<String>> storedAfterRestart({required bool snapshot}) async {
    final history = createTestChatHistory();
    final mapper = _mapper();
    Future<void> capture(List<BridgeSseEvent> events) async {
      for (final event in events) {
        switch (event) {
          case BridgeSseMessageUpdated(:final info):
            await history.service.captureMessage(
              sessionId: _sessionId,
              message: info.toSharedMessage(sessionId: _sessionId),
            );
          case BridgeSseMessagePartUpdated(:final part):
            await history.service.capturePart(
              sessionId: _sessionId,
              part: part.toShared(sessionId: _sessionId),
            );
          default:
            break;
        }
      }
    }

    Future<int> import({required List<MessageWithParts> messages, required int? lastImportedAt}) async {
      // Row times have millisecond precision; keep each step apart.
      await Future<void>.delayed(const Duration(milliseconds: 2));
      final syncedAt = DateTime.now().millisecondsSinceEpoch;
      await history.repository.replaceSessionMessages(
        sessionId: _sessionId,
        storageScope: testAttachmentStorageScope(sessionId: _sessionId),
        messages: messages,
        lastImportedAt: lastImportedAt,
        watermark: syncedAt,
        backendActivityAt: syncedAt,
        syncedAt: syncedAt,
        interruptedAfterMessageId: null,
        isTurnOver: lastImportedAt != null,
        replayRenamesMessages: false,
      );
      await Future<void>.delayed(const Duration(milliseconds: 2));
      return syncedAt;
    }

    await capture(
      mapper.map(
        correlatableItem: null,
        notification: const CodexServerNotification(
          method: "item/started",
          params: {
            "threadId": _threadId,
            "startedAtMs": _startedAt,
            "item": {"type": "agentMessage", "id": "i-reply", "text": ""},
          },
        ),
      ),
    );
    await capture(
      mapper.map(
        correlatableItem: null,
        notification: const CodexServerNotification(
          method: "item/agentMessage/delta",
          params: {"threadId": _threadId, "itemId": "i-reply", "delta": "Roses are"},
        ),
      ),
    );
    final openedAt = await import(messages: _rollout.sublist(0, 1), lastImportedAt: null);
    if (snapshot) await capture(mapper.snapshotStreamedReplies(threadId: _threadId));
    await import(messages: _rollout, lastImportedAt: openedAt);

    final stored = (await history.repository.getSessionMessages(
      sessionId: _sessionId,
      storageScope: testAttachmentStorageScope(sessionId: _sessionId),
    )).messages;
    return [
      for (final message in stored)
        [message.info.id, for (final part in message.parts) (part as MessagePartText).text].join(": "),
    ];
  }

  test("a reply cut off by a bridge stop stays above the stopped row in a chat opened mid-reply", () async {
    expect(await storedAfterRestart(snapshot: true), ["u-prompt: Write a poem", "i-reply: Roses are", "turn-1"]);
  });

  test("a reply Codex no longer holds is still removed", () async {
    expect(await storedAfterRestart(snapshot: false), ["u-prompt: Write a poem", "turn-1"]);
  });
}

CodexEventMapper _mapper() => CodexEventMapper(
  pluginId: CodexPlugin.pluginId,
  projectCwd: "/repo",
  imageAttachmentMapper: const CodexImageAttachmentMapper(),
  imageBearingItemParser: const CodexImageBearingItemParser(),
  rolloutToolMapper: const CodexRolloutToolMapper(imageAttachmentMapper: CodexImageAttachmentMapper()),
  userContentMapper: const CodexUserContentMapper(),
  clock: const ServerClock(),
  config: const CodexConfigDefaults(model: "test-model", modelProvider: "test-provider"),
);
