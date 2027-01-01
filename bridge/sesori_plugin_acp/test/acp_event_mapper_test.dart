import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared;
import "package:test/test.dart";

class _EnvelopeTimeEventMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
}) extends AcpEventMapper {
  @override
  PluginMessageTime? messageTimeForNotification({required AcpNotification notification}) {
    final created = notification.params["messageCreatedAt"];
    return created is int ? PluginMessageTime(created: created, completed: null) : null;
  }
}

class _BackendPromptTimeEventMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
}) extends AcpEventMapper {
  @override
  PluginMessageTime localUserMessageTime({required int createdAtMs}) =>
      const PluginMessageTime(created: 42, completed: null);
}

class _SesoriToolEventMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
}) extends AcpEventMapper {
  @override
  String? sesoriToolForToolUpdate({required Map<String, dynamic> update}) =>
      update["name"] == "sesori" ? "send_page" : null;
}

/// Asserts the mapper emits sesori-schema payloads — message envelopes must
/// round-trip through `Message.fromJson`, exactly like the codex mapper.
void main() {
  group("AcpEventMapper", () {
    late AcpEventMapper mapper;
    late AcpSessionConfigurationTracker configurationTracker;

    setUp(() {
      configurationTracker = AcpSessionConfigurationTracker()
        ..setProcessDefaults(modelId: "gpt-5.4", providerId: "cursor");
      mapper = AcpEventMapper(
        launchDirectory: "/repo",
        pluginId: "cursor",
        configurationTracker: configurationTracker,
        childSessions: AcpChildSessionTracker(),
      );
    });

    AcpNotification update(Map<String, dynamic> body) => AcpNotification(
      method: "session/update",
      params: {"sessionId": "s1", "update": body},
    );

    test("agent_message_chunk emits envelope + part + delta on first chunk", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final events = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "Hello"},
        }),
      );

      final updated = events.whereType<BridgeSseMessageUpdated>().single;
      final message = updated.info;
      expect(message, isA<PluginMessageAssistant>());

      expect(events.whereType<BridgeSseMessagePartUpdated>(), hasLength(1));
      final delta = events.whereType<BridgeSseMessagePartDelta>().single;
      expect(delta.delta, "Hello");
      expect(delta.field, "text");
    });

    test("session variant reaches live assistant tool and error envelopes", () {
      configurationTracker.setSessionSelection(
        sessionId: "s1",
        modelId: "model-family",
        providerId: "cursor",
        variantId: "high",
      );
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final assistant =
          mapper
                  .map(
                    update({
                      "sessionUpdate": "agent_message_chunk",
                      "content": {"type": "text", "text": "Hello"},
                    }),
                  )
                  .whereType<BridgeSseMessageUpdated>()
                  .single
                  .info
              as PluginMessageAssistant;
      final tool =
          mapper
                  .map(
                    update({
                      "sessionUpdate": "tool_call",
                      "toolCallId": "tool-variant",
                      "status": "pending",
                    }),
                  )
                  .whereType<BridgeSseMessageUpdated>()
                  .single
                  .info
              as PluginMessageAssistant;
      final error = mapper.mapPromptError(sessionId: "s1", message: "failed").info as PluginMessageError;

      expect((assistant.modelID, assistant.variant), ("model-family", "high"));
      expect((tool.modelID, tool.variant), ("model-family", "high"));
      expect((error.modelID, error.variant), ("model-family", "high"));
    });

    test("a Sesori tool an adapter recognizes stays marked through later updates that name none", () {
      final target = _SesoriToolEventMapper(
        launchDirectory: "/repo",
        pluginId: "omp",
        configurationTracker: configurationTracker,
        childSessions: AcpChildSessionTracker(),
      )..beginTurn(sessionId: "s1", messageId: null);
      String? sesoriTool(Map<String, dynamic> body) =>
          target.map(update(body)).whereType<BridgeSseMessagePartUpdated>().single.part.sesoriTool;

      expect(sesoriTool({"sessionUpdate": "tool_call", "toolCallId": "t1", "status": "pending"}), isNull);
      expect(sesoriTool({"sessionUpdate": "tool_call_update", "toolCallId": "t1", "name": "sesori"}), "send_page");
      expect(sesoriTool({"sessionUpdate": "tool_call_update", "toolCallId": "t1", "status": "completed"}), "send_page");
    });

    test("accepted prompt ids keep id-less replies unique across mapper restarts", () {
      String assistantId({required AcpEventMapper target, required String promptId}) {
        target.beginTurn(
          sessionId: "s1",
          messageId: AcpEventMapper.sentUserMessageId(promptId: promptId),
        );
        final events = target.map(
          update({
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "reply"},
          }),
        );
        return events.whereType<BridgeSseMessageUpdated>().single.info.id;
      }

      final beforeRestart = assistantId(target: mapper, promptId: "prompt-one");
      final replacementMapper = AcpEventMapper(
        launchDirectory: "/repo",
        pluginId: "cursor",
        configurationTracker: configurationTracker,
        childSessions: AcpChildSessionTracker(),
      );
      final afterRestart = assistantId(target: replacementMapper, promptId: "prompt-two");

      expect(beforeRestart, "prompt-one-user-assistant-a0");
      expect(afterRestart, "prompt-two-user-assistant-a0");
      expect(afterRestart, isNot(beforeRestart));
    });

    test("subsequent chunks emit only a delta on the same part", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "Hel"},
        }),
      );
      final second = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "lo"},
        }),
      );
      expect(second.whereType<BridgeSseMessageUpdated>(), isEmpty);
      expect(second.whereType<BridgeSseMessagePartDelta>().single.delta, "lo");
    });

    test("reasoning transition and turn final emit complete snapshots", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({
          "sessionUpdate": "agent_thought_chunk",
          "content": {"type": "text", "text": "thinking"},
        }),
      );
      final transition = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "Hello "},
        }),
      );
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "world"},
        }),
      );

      final parts =
          [
                ...transition.whereType<BridgeSseMessagePartUpdated>(),
                ...mapper.finalizeTurn(sessionId: "s1").whereType<BridgeSseMessagePartUpdated>(),
              ]
              .map((event) => event.part)
              .where(
                (part) => switch (part) {
                  PluginMessagePartText(:final text) || PluginMessagePartReasoning(:final text) => text.isNotEmpty,
                  _ => false,
                },
              )
              .toList();

      expect(parts.map((part) => part.id), [
        "s1-t1-assistant-a0-reasoning",
        "s1-t1-assistant-a0-text",
      ]);
      expect(parts.map((part) => part.type), [
        PluginMessagePartType.reasoning,
        PluginMessagePartType.text,
      ]);
      expect(parts.map((part) => part.text), ["thinking", "Hello world"]);
      expect(mapper.finalizeTurn(sessionId: "s1"), isEmpty);
    });

    test("tool activity finalizes active reasoning before the turn ends", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({
          "sessionUpdate": "agent_thought_chunk",
          "content": {"type": "text", "text": "Inspecting workflows"},
        }),
      );

      final toolEvents = mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tool-1",
          "kind": "search",
          "status": "pending",
        }),
      );

      final parts = toolEvents.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part).toList();
      expect(parts, hasLength(2));
      expect(parts.first.type, PluginMessagePartType.reasoning);
      expect(parts.first.text, "Inspecting workflows");
      expect(parts.last.type, PluginMessagePartType.tool);

      final updateEvents = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tool-1",
          "status": "completed",
        }),
      );
      expect(
        updateEvents.whereType<BridgeSseMessagePartUpdated>().where(
          (event) => event.part.type == PluginMessagePartType.reasoning,
        ),
        isEmpty,
      );
      expect(
        mapper
            .finalizeTurn(sessionId: "s1")
            .whereType<BridgeSseMessagePartUpdated>()
            .where(
              (event) => event.part.type == PluginMessagePartType.reasoning,
            ),
        isEmpty,
      );
    });

    test("tool activity finalizes active assistant text before the turn ends", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "Before the first tool."},
        }),
      );

      final firstToolEvents = mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tool-1",
          "kind": "search",
          "status": "completed",
        }),
      );
      expect(
        firstToolEvents.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.text).whereType<String>(),
        contains("Before the first tool."),
      );

      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "Before the second tool."},
        }),
      );
      final secondToolEvents = mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tool-2",
          "kind": "read",
          "status": "completed",
        }),
      );
      expect(
        secondToolEvents.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.text).whereType<String>(),
        contains("Before the second tool."),
      );
    });

    test("a first-seen tool update finalizes active id-less assistant text", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "Before the reordered tool update."},
        }),
      );

      final toolEvents = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tool-1",
          "kind": "search",
          "status": "completed",
        }),
      );

      expect(
        toolEvents.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.text).whereType<String>(),
        contains("Before the reordered tool update."),
      );
    });

    test("a tool call does not finalize an explicit assistant message", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "m1",
          "content": {"type": "text", "text": "Before the tool."},
        }),
      );

      final toolEvents = mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tool-1",
          "kind": "search",
          "status": "completed",
        }),
      );
      expect(
        toolEvents.whereType<BridgeSseMessagePartUpdated>().where(
          (event) => event.part.type == PluginMessagePartType.text,
        ),
        isEmpty,
      );

      final afterTool = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "m1",
          "content": {"type": "text", "text": " After the tool."},
        }),
      );
      expect(afterTool.whereType<BridgeSseMessagePartDelta>().single.delta, " After the tool.");
      expect(
        mapper.finalizeTurn(sessionId: "s1").whereType<BridgeSseMessagePartUpdated>().single.part.text,
        "Before the tool. After the tool.",
      );
    });

    test("forgetSession drops pending text snapshots", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "discarded"},
        }),
      );

      mapper.forgetSession("s1");

      expect(mapper.finalizeTurn(sessionId: "s1"), isEmpty);
    });

    test("agent message content preserves mixed text and image order", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final events = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "mixed",
          "content": [
            {"type": "text", "text": "before"},
            {
              "type": "image",
              "data": "AA==",
              "mimeType": "image/png",
              "uri": "file:///private/output.png",
            },
            {"type": "text", "text": "after"},
          ],
        }),
      );

      expect(events.whereType<BridgeSseMessageUpdated>(), hasLength(1));
      final parts = events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part).toList();
      expect(
        parts.map((part) => part.id),
        ["s1-mmixed-assistant-text", "s1-mmixed-assistant-image-1", "s1-mmixed-assistant-text-1"],
      );
      expect(parts.map((part) => part.type), [
        PluginMessagePartType.text,
        PluginMessagePartType.file,
        PluginMessagePartType.text,
      ]);
      expect(parts[1].attachment, isA<PluginMessageAttachmentInlineImage>());
      expect(parts[1].attachment.filename, "output.png");
      expect(events.whereType<BridgeSseMessagePartDelta>().map((event) => event.delta), ["before", "after"]);
    });

    test("message trackers persist across chunks and reset at turn boundaries", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "m1",
          "content": {
            "type": "image",
            "data": "AA==",
            "mimeType": "image/png",
            "uri": null,
          },
        }),
      );
      final text = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "m1",
          "content": {"type": "text", "text": "after"},
        }),
      );
      expect(text.whereType<BridgeSseMessageUpdated>(), isEmpty);
      expect(
        text.whereType<BridgeSseMessagePartUpdated>().single.part.id,
        "s1-mm1-assistant-text",
      );

      mapper.beginTurn(sessionId: "s1", messageId: null);
      final reset = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "m1",
          "content": {
            "type": "image",
            "data": "AA==",
            "mimeType": "image/png",
            "uri": null,
          },
        }),
      );
      expect(
        reset.whereType<BridgeSseMessagePartUpdated>().single.part.id,
        "s1-mm1-assistant-image-1",
      );
    });

    test("agent_thought_chunk maps to a reasoning part", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final events = mapper.map(
        update({
          "sessionUpdate": "agent_thought_chunk",
          "content": {"type": "text", "text": "thinking"},
        }),
      );
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.type, PluginMessagePartType.reasoning);
    });

    test("an accepted prompt maps to one canonical live user message", () {
      final events = mapper.mapSentPrompt(
        messageId: "s1-sent-1-user",
        promptId: "prompt-1",
        sessionId: "s1",
        createdAtMs: 1,
        parts: [
          const PluginPromptPart.text(text: "Hello"),
          const PluginPromptPart.text(text: "Cursor"),
        ],
      );

      final message = events.whereType<BridgeSseMessageUpdated>().single.info;
      expect(message, isA<PluginMessageUser>());
      expect(
        events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.text),
        ["Hello", "Cursor"],
      );
    });

    test("a sent and an initial prompt carry the instant the bridge observed", () {
      final sent = mapper.mapSentPrompt(
        messageId: "s1-sent-1-user",
        promptId: "prompt-1",
        sessionId: "s1",
        createdAtMs: 1700000000000,
        parts: [const PluginPromptPart.text(text: "Hello")],
      );
      final initial = mapper.mapInitialPrompt(
        sessionId: "s2",
        createdAtMs: 1700000000500,
        parts: [const PluginPromptPart.text(text: "Hi")],
      );

      expect(
        sent.whereType<BridgeSseMessageUpdated>().single.info.time,
        const PluginMessageTime(created: 1700000000000, completed: null),
      );
      expect(
        initial.whereType<BridgeSseMessageUpdated>().single.info.time,
        const PluginMessageTime(created: 1700000000500, completed: null),
      );
    });

    test("a harness override still decides the prompt's time", () {
      mapper = _BackendPromptTimeEventMapper(
        launchDirectory: "/repo",
        pluginId: "cursor",
        configurationTracker: configurationTracker,
        childSessions: AcpChildSessionTracker(),
      );

      final events = mapper.mapSentPrompt(
        messageId: "s1-sent-1-user",
        promptId: "prompt-1",
        sessionId: "s1",
        createdAtMs: 1700000000000,
        parts: [const PluginPromptPart.text(text: "Hello")],
      );

      expect(events.whereType<BridgeSseMessageUpdated>().single.info.time?.created, 42);
    });

    for (final parts in [
      const [
        PluginPromptPart.text(text: "before"),
        PluginPromptPart.fileData(mime: "image/png", base64: "AA==", filename: "private.png"),
        PluginPromptPart.text(text: "after"),
      ],
      const [
        PluginPromptPart.fileData(mime: "image/png", base64: "AA==", filename: "private.png"),
      ],
    ]) {
      test("an accepted prompt preserves ${parts.length == 1 ? "attachment-only" : "mixed"} content", () {
        final events = mapper.mapSentPrompt(
          messageId: "s1-sent-1-user",
          promptId: "prompt-1",
          sessionId: "s1",
          createdAtMs: 1,
          parts: parts,
        );

        final mapped = events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part).toList();
        expect(mapped.map((part) => part.type), [
          if (parts.length > 1) PluginMessagePartType.text,
          PluginMessagePartType.file,
          if (parts.length > 1) PluginMessagePartType.text,
        ]);
        final attachment = mapped.where((part) => part.type == PluginMessagePartType.file).single.attachment;
        expect(attachment, isA<PluginMessageAttachmentInlineImage>());
        expect((attachment as PluginMessageAttachmentInlineImage).base64, "AA==");
        expect(events.toString(), isNot(contains("private.png")));
      });
    }

    test("an initial prompt uses the history-stable message and part identity", () {
      final events = mapper.mapInitialPrompt(
        sessionId: "s1",
        createdAtMs: 1,
        parts: const [
          PluginPromptPart.text(text: "Hello"),
          PluginPromptPart.fileData(mime: "image/png", base64: "AA==", filename: "private.png"),
        ],
      );

      final message = events.whereType<BridgeSseMessageUpdated>().single.info;
      final parts = events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part).toList();
      expect(message.id, "s1-initial-user");
      expect(parts.map((part) => part.id), ["s1-initial-user-text", "s1-initial-user-image-1"]);
      expect(parts.every((part) => part.messageID == message.id), isTrue);
      expect(parts.first.text, "Hello");
      expect(parts.last.attachment, isA<PluginMessageAttachmentInlineImage>());
      expect(events.toString(), isNot(contains("private.png")));
    });

    test("a live agent user echo is dropped", () {
      mapper.mapSentPrompt(
        messageId: "s1-sent-1-user",
        promptId: "prompt-1",
        sessionId: "s1",
        createdAtMs: 1,
        parts: [const PluginPromptPart.text(text: "Hello")],
      );

      final events = mapper.map(
        update({
          "sessionUpdate": "user_message_chunk",
          "content": {"type": "text", "text": "Hello"},
        }),
      );

      expect(events, isEmpty);
    });

    test("id-less assistant content after a tool opens a later envelope", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final beforeTool = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {
            "type": "image",
            "data": "AA==",
            "mimeType": "image/png",
            "uri": null,
          },
        }),
      );
      mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tc-order",
          "kind": "read",
          "status": "completed",
        }),
      );
      final afterTool = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "After"},
        }),
      );

      final beforeId = beforeTool.whereType<BridgeSseMessageUpdated>().single.info.id;
      final afterId = afterTool.whereType<BridgeSseMessageUpdated>().single.info.id;
      expect(afterId, isNot(beforeId));
      expect(
        afterTool.whereType<BridgeSseMessagePartDelta>().single.delta,
        "After",
      );
    });

    test("an explicit assistant message closes the prior id-less envelope", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final before = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "before"},
        }),
      );
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "m1",
          "content": {"type": "text", "text": "explicit"},
        }),
      );
      final after = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {
            "type": "image",
            "data": "AA==",
            "mimeType": "image/png",
            "uri": null,
          },
        }),
      );

      final beforeId = before.whereType<BridgeSseMessageUpdated>().single.info.id;
      final afterId = after.whereType<BridgeSseMessageUpdated>().single.info.id;
      expect(afterId, isNot(beforeId));
      expect(after.whereType<BridgeSseMessagePartUpdated>().single.part.type, PluginMessagePartType.file);
    });

    test("tool_call maps to an assistant message with a tool part", () {
      final events = mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tc-1",
          "title": "Read file",
          "kind": "read",
          "status": "pending",
        }),
      );
      final updated = events.whereType<BridgeSseMessageUpdated>().single;
      expect(updated.info, isA<PluginMessageAssistant>());
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.type, PluginMessagePartType.tool);
      expect(part.tool, "read");
      expect(part.state.status, PluginToolStatus.pending);
    });

    test("tool_call falls through an empty kind to title and never throws", () {
      // Same fail-soft name resolution as tool_call_update: an empty-string
      // `kind` must fall through to `title`, and a non-string `kind` must not
      // throw during live mapping.
      final emptyKind = mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tc-empty",
          "kind": "",
          "title": "Search files",
          "status": "pending",
        }),
      );
      final emptyKindPart = emptyKind.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(emptyKindPart.tool, "Search files");
      expect(emptyKindPart.state.title, isNull, reason: "a title that became the tool name is not repeated");

      final nonStringKind = mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tc-bad",
          "kind": 123,
          // A non-string title must not throw either — it renders as null.
          "title": {"unexpected": "object"},
          "status": "pending",
        }),
      );
      final badPart = nonStringKind.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(badPart.tool, "tool");
      expect(badPart.state.title, isNull);
    });

    test("tool_call reads output from the standard ACP content wrapper", () {
      // A spec-compliant ACP agent reports tool output as
      // content: [{type:content, content:{type:text, text:...}}] rather than
      // Cursor's rawOutput. The nested wrapper must be unwrapped, else the tool
      // card renders blank.
      final events = mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tc-wrap",
          "kind": "read",
          "status": "completed",
          "content": [
            {
              "type": "content",
              "content": {"type": "text", "text": "wrapped output"},
            },
          ],
        }),
      );
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.state.output, "wrapped output");
    });

    PluginMessagePartTool failedStep({required String id, required String text}) => mapper
        .map(
          update({
            "sessionUpdate": "tool_call_update",
            "toolCallId": id,
            "status": "failed",
            "content": [
              {
                "type": "content",
                "content": {"type": "text", "text": text},
              },
            ],
          }),
        )
        .whereType<BridgeSseMessagePartUpdated>()
        .map((event) => event.part)
        .whereType<PluginMessagePartTool>()
        .single;

    test("a step the user refused says so, in place of the harness's wording", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({"sessionUpdate": "tool_call", "toolCallId": "tc-r", "kind": "execute", "status": "pending"}),
      );
      mapper.recordPermissionReply(sessionId: "s1", toolCallId: "tc-r", reply: PluginPermissionReply.reject);
      final events = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-r",
          "status": "failed",
          "content": [
            {
              "type": "content",
              "content": {"type": "text", "text": "User denied permission."},
            },
          ],
        }),
      );
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.state.status, PluginToolStatus.error);
      expect(part.state.error, "You didn't allow this step");
    });

    test("a failed step the user did not refuse keeps the harness's wording", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({"sessionUpdate": "tool_call", "toolCallId": "tc-a", "kind": "execute", "status": "pending"}),
      );
      mapper.recordPermissionReply(sessionId: "s1", toolCallId: "tc-a", reply: PluginPermissionReply.reject);
      // A different step fails; it was not the one refused, so its own words stand.
      final events = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-b",
          "status": "failed",
          "content": [
            {
              "type": "content",
              "content": {"type": "text", "text": "boom"},
            },
          ],
        }),
      );
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.state.status, PluginToolStatus.error);
      expect(part.state.error, "boom");
    });

    test("concurrent refusals each keep the refusal wording, not just the last", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({"sessionUpdate": "tool_call", "toolCallId": "tc-a", "kind": "execute", "status": "pending"}),
      );
      mapper.map(
        update({"sessionUpdate": "tool_call", "toolCallId": "tc-b", "kind": "execute", "status": "pending"}),
      );
      // Both requests are answered before either step's closing update arrives;
      // the earlier refusal must not lose its attribution to the later one.
      mapper.recordPermissionReply(sessionId: "s1", toolCallId: "tc-a", reply: PluginPermissionReply.reject);
      mapper.recordPermissionReply(sessionId: "s1", toolCallId: "tc-b", reply: PluginPermissionReply.reject);
      final aEvents = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-a",
          "status": "failed",
          "content": [
            {
              "type": "content",
              "content": {"type": "text", "text": "User denied permission."},
            },
          ],
        }),
      );
      final aPart = aEvents.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(aPart.state.error, "You didn't allow this step");
      final bEvents = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-b",
          "status": "failed",
          "content": [
            {
              "type": "content",
              "content": {"type": "text", "text": "User denied permission."},
            },
          ],
        }),
      );
      final bPart = bEvents.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(bPart.state.error, "You didn't allow this step");
    });

    test("a refused step says so when it fails after the user allowed another step", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      for (final id in ["tc-a", "tc-b"]) {
        mapper.map(update({"sessionUpdate": "tool_call", "toolCallId": id, "kind": "execute", "status": "pending"}));
      }
      mapper.recordPermissionReply(sessionId: "s1", toolCallId: "tc-a", reply: PluginPermissionReply.reject);
      mapper.recordPermissionReply(sessionId: "s1", toolCallId: "tc-b", reply: PluginPermissionReply.once);

      expect(failedStep(id: "tc-a", text: "User denied permission.").state.error, "You didn't allow this step");
      expect(failedStep(id: "tc-b", text: "boom").state.error, "boom");
      // The agent was allowed to go on, so the turn did not stop at the refusal.
      expect(mapper.mapPermissionRefusal(sessionId: "s1"), isEmpty);
    });

    test("a refused step still says so when it updates after the agent wrote on", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({"sessionUpdate": "tool_call", "toolCallId": "tc-a", "kind": "execute", "status": "pending"}),
      );
      mapper.recordPermissionReply(sessionId: "s1", toolCallId: "tc-a", reply: PluginPermissionReply.reject);
      expect(failedStep(id: "tc-a", text: "User denied permission.").state.error, "You didn't allow this step");
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "I will try something else."},
        }),
      );

      expect(failedStep(id: "tc-a", text: "Rejected by user.").state.error, "You didn't allow this step");
      expect(mapper.mapPermissionRefusal(sessionId: "s1"), isEmpty);
    });

    test("a partial tool_call_update preserves the tool's prior name/title/output", () {
      // Seed the tool card.
      mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tc-1",
          "kind": "execute",
          "title": "Run tests",
          "status": "pending",
          "rawOutput": {"stdout": "starting"},
        }),
      );

      // A status-only update (the common shape) must NOT reset the name/title
      // to defaults or drop the earlier output.
      final events = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-1",
          "status": "completed",
        }),
      );
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.tool, "execute", reason: "name preserved across a partial update");
      expect(part.state.title, "Run tests", reason: "title preserved");
      expect(part.state.status, PluginToolStatus.completed, reason: "status advanced");
      expect(part.state.output, "starting", reason: "prior output preserved when the update omits it");
    });

    test("a title-only tool_call_update keeps the canonical tool id", () {
      mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tc-2",
          "kind": "edit",
          "title": "Edit main.dart",
          "status": "pending",
        }),
      );
      // An update with a new title but no kind must not overwrite the canonical
      // "edit" identifier with the title text.
      final events = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-2",
          "title": "Edit main.dart (revised)",
          "status": "in_progress",
        }),
      );
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.tool, "edit", reason: "no kind → canonical id preserved");
      expect(part.state.title, "Edit main.dart (revised)");
    });

    test("a first-seen tool_call_update synthesizes the message envelope", () {
      // No prior tool_call (reordered on reconnect/resume/replay, or after the
      // completed entry was pruned): the update must still carry an envelope so
      // the client can render the part instead of dropping an orphan.
      final events = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-orphan",
          "kind": "read",
          "status": "in_progress",
        }),
      );
      expect(events.whereType<BridgeSseMessageUpdated>(), hasLength(1));
      expect(events.whereType<BridgeSseMessagePartUpdated>(), hasLength(1));
    });

    test("a reordered tool call corrects its synthesized envelope time", () {
      mapper = _EnvelopeTimeEventMapper(
        launchDirectory: "/repo",
        pluginId: "cursor",
        configurationTracker: configurationTracker,
        childSessions: AcpChildSessionTracker(),
      );
      AcpNotification timedUpdate(Map<String, dynamic> body, int createdAt) => AcpNotification(
        method: "session/update",
        params: {
          "sessionId": "s1",
          "update": body,
          "messageCreatedAt": createdAt,
        },
      );

      final updateEvents = mapper.map(
        timedUpdate({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-reordered",
          "status": "completed",
        }, 20),
      );
      expect(
        updateEvents.whereType<BridgeSseMessageUpdated>().single.info.time?.created,
        20,
      );

      final callEvents = mapper.map(
        timedUpdate({
          "sessionUpdate": "tool_call",
          "toolCallId": "tc-reordered",
          "kind": "read",
        }, 10),
      );
      expect(
        callEvents.whereType<BridgeSseMessageUpdated>().single.info.time?.created,
        10,
      );
    });

    test("a completed tool retains its state for a late in-turn update; beginTurn clears it", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tc-3",
          "kind": "read",
          "status": "pending",
        }),
      );
      mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-3",
          "status": "completed",
          "rawOutput": {"stdout": "done"},
        }),
      );
      // A late, reordered output-only update must merge onto the retained
      // terminal state, not blank the finished card.
      final late = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-3",
          "rawOutput": {"stdout": "final"},
        }),
      );
      expect(late.whereType<BridgeSseMessageUpdated>(), isEmpty, reason: "retained → not first-seen");
      final latePart = late.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(latePart.state.status, PluginToolStatus.completed, reason: "terminal status preserved");
      expect(latePart.tool, "read");
      expect(latePart.state.output, "final");

      // Grok streams a backgrounded shell's output as `in_progress` after
      // reporting it `completed`; the card stays finished.
      final reopened = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-3",
          "status": "in_progress",
          "rawOutput": {"stdout": "more"},
        }),
      );
      expect(
        reopened.whereType<BridgeSseMessagePartUpdated>().single.part.state.status,
        PluginToolStatus.completed,
      );

      // The next turn clears the prior turn's tools to keep the cache bounded.
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final afterTurn = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-3",
          "status": "in_progress",
        }),
      );
      expect(afterTurn.whereType<BridgeSseMessageUpdated>(), hasLength(1), reason: "cleared on beginTurn → first-seen");
    });

    test("forgetSession drops live tool state for the session", () {
      mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "tc-4",
          "kind": "read",
          "status": "pending",
        }),
      );
      mapper.forgetSession("s1");
      final after = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-4",
          "status": "in_progress",
        }),
      );
      expect(after.whereType<BridgeSseMessageUpdated>(), hasLength(1), reason: "state cleared → first-seen");
    });

    test("forgetSession is exact — a session id that is a colon-prefix of another is unaffected", () {
      AcpNotification updFor(String sid, Map<String, dynamic> body) =>
          AcpNotification(method: "session/update", params: {"sessionId": sid, "update": body});

      // "s1" and "s1:2" collide under a naive "s1:" composite-key prefix match.
      mapper.map(updFor("s1", {"sessionUpdate": "tool_call", "toolCallId": "a", "kind": "read", "status": "pending"}));
      mapper.map(
        updFor("s1:2", {"sessionUpdate": "tool_call", "toolCallId": "b", "kind": "read", "status": "pending"}),
      );

      mapper.forgetSession("s1");

      // "s1:2"'s tool must survive → a follow-up update for it is NOT first-seen.
      final ev = mapper.map(
        updFor("s1:2", {"sessionUpdate": "tool_call_update", "toolCallId": "b", "status": "in_progress"}),
      );
      expect(
        ev.whereType<BridgeSseMessageUpdated>(),
        isEmpty,
        reason: "forgetSession('s1') must not wipe 's1:2' — exact per-session removal",
      );
    });

    test("chunks group by ACP messageId when present", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final first = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "m1",
          "content": {"type": "text", "text": "one"},
        }),
      );
      final firstEnvelope = first.whereType<BridgeSseMessageUpdated>().single;
      final firstId = firstEnvelope.info.id;

      // Same id, same role → same message, delta only.
      final more = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "m1",
          "content": {"type": "text", "text": " more"},
        }),
      );
      expect(more.whereType<BridgeSseMessageUpdated>(), isEmpty);

      // A change in messageId starts a NEW message even within one turn and
      // one role — the spec's message-boundary signal.
      final second = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "m2",
          "content": {"type": "text", "text": "two"},
        }),
      );
      final secondEnvelope = second.whereType<BridgeSseMessageUpdated>().single;
      final secondId = secondEnvelope.info.id;
      expect(secondId, isNot(firstId));

      // A later chunk for the FIRST message merges back into it (no envelope,
      // delta targets the first message id).
      final late = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "m1",
          "content": {"type": "text", "text": " tail"},
        }),
      );
      expect(late.whereType<BridgeSseMessageUpdated>(), isEmpty);
      expect(late.whereType<BridgeSseMessagePartDelta>().single.messageID, firstId);
    });

    test("plan maps to a todo update, commands invalidate the session's options", () {
      expect(
        mapper.map(update({"sessionUpdate": "plan", "entries": const <Object?>[]})).single,
        isA<BridgeSseTodoUpdated>(),
      );
      // The originating session is what resolves the catalog to refresh, so the
      // options-change event alone carries this; no session-less twin is sent.
      final events = mapper.map(update({"sessionUpdate": "available_commands_update"}));
      expect(events.whereType<BridgeSseCommandCatalogUpdated>(), isEmpty);
      expect(
        events.whereType<BridgeSseSessionOptionsChanged>().single.sessionID,
        "s1",
      );
    });

    test("tool_call_update surfaces rawOutput stdout/stderr as the part output", () {
      final events = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-3",
          "kind": "execute",
          "title": "ls",
          "status": "completed",
          "rawOutput": {"exitCode": 0, "stdout": "a.dart\nb.dart\n", "stderr": ""},
        }),
      );
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.state.status, PluginToolStatus.completed);
      expect(part.state.output, "a.dart\nb.dart");
      expect(part.state.error, isNull);
    });

    test("read-style tool surfaces rawOutput.content", () {
      final events = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-read",
          "kind": "read",
          "title": "Read notes.txt",
          "status": "completed",
          "rawOutput": {"content": "hello from cursor e2e\n"},
        }),
      );
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.state.output, "hello from cursor e2e");
    });

    test("failed tool_call_update carries its output once, as the error", () {
      final events = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-4",
          "kind": "execute",
          "status": "failed",
          "rawOutput": {"exitCode": 1, "stdout": "", "stderr": "boom"},
        }),
      );
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part.state.status, PluginToolStatus.error);
      expect(part.state.output, isNull);
      expect(part.state.error, "boom");
    });

    test("oversized tool output is truncated", () {
      final big = "x" * (maxToolOutputLength + 50);
      final events = mapper.map(
        update({
          "sessionUpdate": "tool_call_update",
          "toolCallId": "tc-5",
          "kind": "execute",
          "status": "completed",
          "rawOutput": {"stdout": big, "stderr": ""},
        }),
      );
      final output = events.whereType<BridgeSseMessagePartUpdated>().single.part.state.output;
      expect(output, hasLength(maxToolOutputLength + 1)); // 500 chars + ellipsis
      expect(output, endsWith("…"));
    });

    test("session_info_update surfaces the title as a session update", () {
      final events = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "title": "Fix the parser",
        }),
      );
      final updated = events.whereType<BridgeSseSessionUpdated>().single;
      expect(updated.titleChanged, isTrue);
      final session = shared.Session.fromJson(updated.info);
      expect(session.id, "s1");
      expect(session.pluginId, "cursor");
      expect(session.title, "Fix the parser");
      // No per-session project recorded -> falls back to the launch cwd.
      expect(session.projectID, "/repo");
      expect(session.directory, "/repo");
    });

    test("session_info_update files the title under the session's own project", () {
      // A session opened outside the launch cwd: its title update must carry
      // that project's id, or the mobile session list (which drops updates whose
      // projectID != the active project) ignores it.
      mapper.setSessionProject(sessionId: "s1", directory: "/repo/opened-elsewhere");
      final events = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "title": "Title in opened project",
        }),
      );
      final session = shared.Session.fromJson(events.whereType<BridgeSseSessionUpdated>().single.info);
      expect(session.projectID, "/repo/opened-elsewhere");
      expect(session.directory, "/repo/opened-elsewhere");
    });

    test("clearing a session's project reverts to the launch cwd", () {
      mapper.setSessionProject(sessionId: "s1", directory: "/repo/opened-elsewhere");
      mapper.setSessionProject(sessionId: "s1", directory: null);
      final events = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "title": "Back to default",
        }),
      );
      final session = shared.Session.fromJson(events.whereType<BridgeSseSessionUpdated>().single.info);
      expect(session.projectID, "/repo");
    });

    test("session_info_update with an explicit null title forwards a clear", () {
      // ACP v1: title is nullable, null clears it. Dropping the update would
      // leave the phone showing the stale title until a refresh.
      final events = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "title": null,
        }),
      );
      final session = shared.Session.fromJson(events.whereType<BridgeSseSessionUpdated>().single.info);
      expect(session.title, isNull);
    });

    test("timestamp-only session_info_update preserves the cached title and emits a session update", () {
      mapper.setSessionSnapshot(
        sessionId: "s1",
        title: "Existing title",
        createdMs: 1000,
        updatedMs: 2000,
      );
      final events = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "updatedAt": DateTime.fromMillisecondsSinceEpoch(3000, isUtc: true).toIso8601String(),
        }),
      );
      final updated = events.whereType<BridgeSseSessionUpdated>().single;
      expect(updated.titleChanged, isFalse);
      final session = shared.Session.fromJson(updated.info);
      expect(session.title, "Existing title");
      expect(session.time?.updated, 3000);
    });

    test("accepted activity advances recency and stale backend timestamps cannot regress it", () {
      mapper.setSessionSnapshot(
        sessionId: "s1",
        title: "Existing title",
        createdMs: 1000,
        updatedMs: 2000,
      );

      final activity = mapper.mapSessionActivity(sessionId: "s1", updatedAtMs: 2000);
      final activeSession = shared.Session.fromJson(activity.info);
      expect(activity.titleChanged, isFalse);
      expect(activeSession.title, "Existing title");
      expect(activeSession.time, const shared.SessionTime(created: 1000, updated: 2001, archived: null));

      final staleEvents = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "updatedAt": 1500,
        }),
      );
      final staleSession = shared.Session.fromJson(staleEvents.whereType<BridgeSseSessionUpdated>().single.info);
      expect(staleSession.time?.updated, 2001);

      final newerEvents = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "updatedAt": 3000,
        }),
      );
      final newerSession = shared.Session.fromJson(newerEvents.whereType<BridgeSseSessionUpdated>().single.info);
      expect(newerSession.time?.updated, 3000);
    });

    test("session_info_update without a title or timestamp emits nothing", () {
      final events = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "_meta": {"tags": <String>[]},
        }),
      );
      expect(events, isEmpty);
    });

    test("session_info_update carries the snapshot time instead of nulling it", () {
      // The mobile list REPLACES the whole session on session.updated, so a
      // null time would drop the row's sort position to epoch 0 whenever no
      // stored bridge row exists to enrich from.
      mapper.setSessionSnapshot(
        sessionId: "s1",
        title: "Old title",
        createdMs: 1000,
        updatedMs: 2000,
      );
      final events = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "title": "New title",
        }),
      );
      final session = shared.Session.fromJson(events.whereType<BridgeSseSessionUpdated>().single.info);
      expect(session.title, "New title");
      expect(session.time?.created, 1000);
      expect(session.time?.updated, 2000);
    });

    test("session_info_update honours the notification's own updatedAt", () {
      mapper.setSessionSnapshot(
        sessionId: "s1",
        title: null,
        createdMs: 1000,
        updatedMs: 2000,
      );
      final at = DateTime.fromMillisecondsSinceEpoch(5000, isUtc: true);
      final events = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "title": "Fresh",
          "updatedAt": at.toIso8601String(),
        }),
      );
      final session = shared.Session.fromJson(events.whereType<BridgeSseSessionUpdated>().single.info);
      expect(session.time?.updated, 5000);
      expect(session.time?.created, 1000, reason: "creation time is kept, not dragged forward");
    });

    test("snapshot keeps the earliest created and the latest updated", () {
      mapper.setSessionSnapshot(sessionId: "s1", title: null, createdMs: 3000, updatedMs: 3000);
      // An enumeration may report a stale last-activity time. It must not
      // drag either timestamp backwards.
      mapper.setSessionSnapshot(sessionId: "s1", title: null, createdMs: 1000, updatedMs: 4000);
      mapper.setSessionSnapshot(sessionId: "s1", title: null, createdMs: 5000, updatedMs: 3500);
      final events = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "title": "T",
        }),
      );
      final session = shared.Session.fromJson(events.whereType<BridgeSseSessionUpdated>().single.info);
      expect(session.time?.created, 1000);
      expect(session.time?.updated, 4000);
    });

    test("with no snapshot at all the emitted time stays null", () {
      final events = mapper.map(
        update({
          "sessionUpdate": "session_info_update",
          "title": "Unknown session",
        }),
      );
      final session = shared.Session.fromJson(events.whereType<BridgeSseSessionUpdated>().single.info);
      expect(session.time, isNull);
    });

    test("a per-session model overrides the global stamp", () {
      configurationTracker
        ..setProcessDefaults(modelId: "composer-2.5", providerId: "cursor")
        ..setSessionOverride(
          sessionId: "s1",
          modelId: "claude-opus-4-8",
          providerId: "cursor",
        );
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final events = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "hi"},
        }),
      );
      final message = events.whereType<BridgeSseMessageUpdated>().single.info as PluginMessageAssistant;
      expect(message.modelID, "claude-opus-4-8");
      expect(message.providerID, "cursor");
    });

    test("unknown variants are dropped", () {
      expect(mapper.map(update({"sessionUpdate": "current_mode_update"})), isEmpty);
    });

    test("base mapper never classifies a chunk as a halt notice", () {
      expect(mapper.classifyHaltNotice(text: "Check your settings to continue"), isNull);
    });
  });

  group("AcpEventMapper halt notices", () {
    late _HaltMapper mapper;
    late AcpSessionConfigurationTracker configurationTracker;

    setUp(() {
      configurationTracker = AcpSessionConfigurationTracker()
        ..setProcessDefaults(modelId: "claude-fable-5", providerId: "cursor");
      mapper = _HaltMapper(configurationTracker: configurationTracker);
    });

    AcpNotification update(Map<String, dynamic> body) => AcpNotification(
      method: "session/update",
      params: {"sessionId": "s1", "update": body},
    );

    test("a classified halt notice becomes a lone error message, not assistant text", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final events = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "\n\nHALT: fix it"},
        }),
      );

      final message = events.whereType<BridgeSseMessageUpdated>().single.info;
      expect(message, isA<PluginMessageError>());
      expect((message as PluginMessageError).errorMessage, "\n\nHALT: fix it");
      // No assistant text part or delta — the notice rides in the error message.
      expect(events.whereType<BridgeSseMessagePartUpdated>(), isEmpty);
      expect(events.whereType<BridgeSseMessagePartDelta>(), isEmpty);
    });

    test("a repeated identical halt chunk does not stack duplicate error cards", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "HALT: fix it"},
        }),
      );
      final again = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "HALT: fix it"},
        }),
      );
      expect(again, isEmpty);
    });

    test("a stopped turn that showed a halt notice keeps the notice as its one row", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "HALT: fix it"},
        }),
      );

      expect(mapper.mapUserStop(sessionId: "s1"), isEmpty);
    });

    test("a tool clears unrendered id-less state before a later halt", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      expect(
        mapper.map(
          update({
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "audio", "data": "private", "mimeType": "audio/wav"},
          }),
        ),
        isEmpty,
      );
      mapper.map(
        update({
          "sessionUpdate": "tool_call",
          "toolCallId": "t1",
          "kind": "read",
          "status": "completed",
        }),
      );
      final halt = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "HALT: fix it"},
        }),
      );

      expect(
        halt.whereType<BridgeSseMessageUpdated>().single.info,
        isA<PluginMessageError>(),
      );
    });

    test("id-less assistant text after a halt opens a fresh envelope", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final before = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "Before"},
        }),
      );
      mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "HALT: fix it"},
        }),
      );
      final after = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "After"},
        }),
      );

      final beforeId = before.whereType<BridgeSseMessageUpdated>().single.info.id;
      // The halt abandons the pre-halt envelope, so the post-halt chunk must
      // open a new one (its own envelope + a different message id), not append a
      // delta to the abandoned envelope.
      final afterId = after.whereType<BridgeSseMessageUpdated>().single.info.id;
      expect(afterId, isNot(beforeId));
      expect(after.whereType<BridgeSseMessagePartDelta>().single.delta, "After");
    });

    test("a reasoning chunk is never classified as a halt notice", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final events = mapper.map(
        update({
          "sessionUpdate": "agent_thought_chunk",
          "content": {"type": "text", "text": "HALT: fix it"},
        }),
      );
      expect(
        events.whereType<BridgeSseMessagePartUpdated>().single.part.type,
        PluginMessagePartType.reasoning,
      );
    });

    test("an image-bearing halt-like message remains an assistant message", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final events = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": [
            {
              "type": "image",
              "data": "AA==",
              "mimeType": "image/png",
              "uri": null,
            },
            {"type": "text", "text": "HALT: fix it"},
          ],
        }),
      );

      final message = events.whereType<BridgeSseMessageUpdated>().single.info;
      expect(message, isA<PluginMessageAssistant>());
      expect(events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.type), [
        PluginMessagePartType.file,
        PluginMessagePartType.text,
      ]);
    });

    test("an identified halt-like text chunk can receive a later image", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final text = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "mixed",
          "content": {"type": "text", "text": "HALT: fix it"},
        }),
      );
      final image = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "messageId": "mixed",
          "content": {
            "type": "image",
            "data": "AA==",
            "mimeType": "image/png",
            "uri": null,
          },
        }),
      );

      expect(
        text.whereType<BridgeSseMessageUpdated>().single.info,
        isA<PluginMessageAssistant>(),
      );
      expect(text.whereType<BridgeSseMessagePartDelta>().single.delta, "HALT: fix it");
      expect(image.whereType<BridgeSseMessageUpdated>(), isEmpty);
      expect(image.whereType<BridgeSseMessagePartUpdated>().single.part.type, PluginMessagePartType.file);
    });

    test("ordinary assistant text still streams as an assistant message", () {
      mapper.beginTurn(sessionId: "s1", messageId: null);
      final events = mapper.map(
        update({
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "real answer"},
        }),
      );
      final message = events.whereType<BridgeSseMessageUpdated>().single.info;
      expect(message, isA<PluginMessageAssistant>());
      expect(events.whereType<BridgeSseMessagePartDelta>().single.delta, "real answer");
    });
  });

  group("AcpEventMapper harness sub-agent seam", () {
    late _SpawnHookMapper mapper;

    setUp(() {
      mapper = _SpawnHookMapper();
      mapper.beginTurn(sessionId: "root", messageId: null);
    });

    AcpNotification update({required String sessionId, required Map<String, dynamic> body}) =>
        AcpNotification(method: AcpMethods.sessionUpdate, params: {"sessionId": sessionId, "update": body});

    List<BridgeSseEvent> spawnFrame({required String kind, required Map<String, dynamic>? rawInput}) => mapper.map(
      update(
        sessionId: "root",
        body: {
          "sessionUpdate": kind,
          "toolCallId": "spawn-1",
          "title": "Task",
          "rawInput": ?rawInput,
        },
      ),
    );

    test("only session/update kinds the base does not handle reach the hook", () {
      mapper.map(update(sessionId: "root", body: {"sessionUpdate": "plan", "entries": <Object?>[]}));
      expect(mapper.harnessUpdates, isEmpty);

      final events = mapper.map(update(sessionId: "root", body: {"sessionUpdate": "harness_kind", "value": 1}));
      expect(mapper.harnessUpdates.single, (sessionId: "root", kind: "harness_kind"));
      expect(events.single, isA<BridgeSseTodoUpdated>());

      final base = AcpEventMapper(
        launchDirectory: "/repo",
        pluginId: "acp",
        configurationTracker: AcpSessionConfigurationTracker(),
        childSessions: AcpChildSessionTracker(),
      );
      expect(
        base.map(update(sessionId: "root", body: {"sessionUpdate": "current_mode_update", "currentModeId": "x"})),
        isEmpty,
      );
    });

    test("a suppressed spawn call keeps its latest non-null input for its lifetime", () {
      expect(spawnFrame(kind: "tool_call", rawInput: {"spawn": true, "prompt": "first"}), isEmpty);
      expect(mapper.spawnToolCallInput(sessionId: "root", toolCallId: "spawn-1"), {"spawn": true, "prompt": "first"});

      expect(spawnFrame(kind: "tool_call_update", rawInput: null), isEmpty);
      expect(mapper.spawnToolCallInput(sessionId: "root", toolCallId: "spawn-1"), {"spawn": true, "prompt": "first"});

      expect(spawnFrame(kind: "tool_call_update", rawInput: {"spawn": true, "prompt": "full"}), isEmpty);
      expect(mapper.spawnToolCallInput(sessionId: "root", toolCallId: "spawn-1"), {"spawn": true, "prompt": "full"});
      expect(mapper.spawnToolCallInput(sessionId: "other", toolCallId: "spawn-1"), isNull);

      mapper.beginTurn(sessionId: "root", messageId: null);
      expect(mapper.spawnToolCallInput(sessionId: "root", toolCallId: "spawn-1"), isNull);

      spawnFrame(kind: "tool_call", rawInput: {"spawn": true});
      mapper.forgetSession("root");
      expect(mapper.spawnToolCallInput(sessionId: "root", toolCallId: "spawn-1"), isNull);
    });

    test("a reordered spawn update is suppressed and records its input", () {
      expect(spawnFrame(kind: "tool_call_update", rawInput: {"spawn": true, "prompt": "early"}), isEmpty);
      expect(mapper.spawnToolCallInput(sessionId: "root", toolCallId: "spawn-1"), {"spawn": true, "prompt": "early"});
      expect(spawnFrame(kind: "tool_call", rawInput: null), isEmpty);
      expect(mapper.spawnToolCallInput(sessionId: "root", toolCallId: "spawn-1"), {"spawn": true, "prompt": "early"});
    });

    test("reasoning streamed before a suppressed spawn is finalized at the spawn", () {
      mapper.map(
        update(
          sessionId: "root",
          body: {
            "sessionUpdate": "agent_thought_chunk",
            "content": {"type": "text", "text": "plan the delegation"},
          },
        ),
      );

      final events = spawnFrame(kind: "tool_call", rawInput: {"spawn": true});

      final reasoning = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(reasoning, isA<PluginMessagePartReasoning>());
      expect((reasoning as PluginMessagePartReasoning).text, "plan the delegation");
      expect(
        events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part),
        isNot(contains(isA<PluginMessagePartTool>())),
      );
    });

    test("a child's last streamed text or reasoning is finalized when it finishes", () {
      for (final (childSessionId, kind, partType) in const [
        ("child-text", "agent_message_chunk", PluginMessagePartType.text),
        ("child-reasoning", "agent_thought_chunk", PluginMessagePartType.reasoning),
      ]) {
        mapper.mapChildSpawned(
          sessionId: "root",
          spawn: AcpChildSpawn(
            childSessionId: childSessionId,
            description: "Inspect",
            agent: "explore",
            prompt: "Inspect",
            isBackground: false,
          ),
        );
        mapper.map(
          update(
            sessionId: childSessionId,
            body: {
              "sessionUpdate": kind,
              "content": {"type": "text", "text": "last words"},
            },
          ),
        );

        final events = mapper.mapChildFinished(
          childSessionId: childSessionId,
          status: PluginToolStatus.completed,
          output: null,
          error: null,
        );

        final finalized = (events.first as BridgeSseMessagePartUpdated).part;
        expect(finalized.sessionID, childSessionId);
        expect(finalized.type, partType);
        expect(
          events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part),
          contains(isA<PluginMessagePartSubtask>()),
        );
        expect(
          mapper
              .mapChildFinished(
                childSessionId: childSessionId,
                status: PluginToolStatus.completed,
                output: null,
                error: null,
              )
              .whereType<BridgeSseMessagePartUpdated>()
              .where((event) => event.part.sessionID == childSessionId),
          isEmpty,
        );
      }
    });
  });
}

/// Test double: classifies any message whose trimmed text starts with "HALT:"
/// while the base mapper preserves the original text as the shown message.
class _HaltMapper({required super.configurationTracker}) extends AcpEventMapper {
  this
    : super(
        launchDirectory: "/repo",
        pluginId: "cursor",
        childSessions: AcpChildSessionTracker(),
      );

  @override
  AcpHaltNotice? classifyHaltNotice({required String text}) {
    final trimmed = text.trim();
    if (trimmed.startsWith("HALT:")) {
      return const AcpHaltNotice(errorName: "test_halt", kind: PluginErrorKind.failure);
    }
    return null;
  }
}

/// Test double: classifies `rawInput.spawn == true` as a spawn and records
/// every harness `session/update` it receives.
class _SpawnHookMapper() extends AcpEventMapper {
  this
    : super(
        launchDirectory: "/repo",
        pluginId: "acp",
        configurationTracker: AcpSessionConfigurationTracker(),
        childSessions: AcpChildSessionTracker(),
      );

  final List<({String sessionId, String? kind})> harnessUpdates = [];

  @override
  bool isSubagentSpawnToolCall({required Map<String, dynamic> update}) {
    final rawInput = update["rawInput"];
    return rawInput is Map && rawInput["spawn"] == true;
  }

  @override
  List<BridgeSseEvent> mapHarnessSessionUpdate({
    required String sessionId,
    required Map<String, dynamic> update,
  }) {
    harnessUpdates.add((sessionId: sessionId, kind: update["sessionUpdate"] as String?));
    return [BridgeSseTodoUpdated(sessionID: sessionId)];
  }
}
