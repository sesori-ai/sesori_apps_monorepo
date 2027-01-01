import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

/// Exercises [AcpReplayCollector] — the `session/load` history reconstruction
/// that the bridge serves to the mobile chat screen.
void main() {
  group("AcpReplayCollector", () {
    Map<String, dynamic> upd(Map<String, dynamic> body) => {"update": body};

    test("collects only canonical session update notifications", () {
      final collector = AcpReplayCollector(
        sessionUpdateNormalizer: null,
        shellCommandResolver: null,
        toolNameResolver: null,
        sesoriToolResolver: null,
        sessionId: "s1",
        agentId: "ACP",
        initialUserMessage: null,
        messageIdOverride: null,
        messageTimeResolver: null,
        haltClassifier: null,
        toolPartReplacement: null,
        toolPartSuppression: null,
      );
      final foreignParams = {
        "sessionId": "s1",
        "update": {
          "sessionUpdate": "user_message_chunk",
          "content": {"type": "text", "text": "Foreign prompt"},
        },
      };
      final canonicalParams = {
        "sessionId": "s1",
        "update": {
          "sessionUpdate": "user_message_chunk",
          "content": {"type": "text", "text": "Canonical prompt"},
        },
      };

      collector
        ..consumeNotification(
          notification: AcpNotification(method: "foreign/update", params: foreignParams),
        )
        ..consumeNotification(
          notification: AcpNotification(method: AcpMethods.sessionUpdate, params: canonicalParams),
        );

      final messages = collector.build();
      expect(messages, hasLength(1));
      expect(messages.single.parts, hasLength(1));
      expect(
        messages.single.parts.single,
        isA<PluginMessagePartText>().having((part) => part.text, "text", "Canonical prompt"),
      );
    });

    test("replayed history keeps the initial user message's time", () {
      const initialTime = PluginMessageTime(created: 1000, completed: null);
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "ACP",
              initialUserMessage: (id: "s1-initial-user", time: initialTime, texts: const {"first"}),
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "user_message_chunk",
                "content": {"type": "text", "text": "first"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": "reply"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "user_message_chunk",
                "content": {"type": "text", "text": "second"},
              }),
            );

      final messages = collector.build();
      expect(messages.map((message) => (message.info.id, message.info.time)), [
        ("s1-initial-user", initialTime),
        ("s1-h1-assistant", null),
        ("s1-h2-user", null),
      ]);
    });

    AcpReplayCollector sentOpening({required Set<String> texts}) => AcpReplayCollector(
      sessionUpdateNormalizer: null,
      shellCommandResolver: null,
      toolNameResolver: null,
      sesoriToolResolver: null,
      sessionId: "s1",
      agentId: "ACP",
      initialUserMessage: (
        id: "s1-initial-user",
        time: const PluginMessageTime(created: 1000, completed: null),
        texts: texts,
      ),
      messageIdOverride: null,
      messageTimeResolver: null,
      haltClassifier: null,
      toolPartReplacement: null,
      toolPartSuppression: null,
    );

    Map<String, dynamic> userChunk({required String text, required String? messageId}) => upd({
      "sessionUpdate": "user_message_chunk",
      "messageId": ?messageId,
      "content": {"type": "text", "text": text},
    });

    test("a replay that starts after a compaction leaves the opening prompt its identity", () {
      final collector = sentOpening(texts: const {"Fix it"})
        ..consume(userChunk(text: "Fix it in the tests too", messageId: "u7"));

      expect(collector.build().map((message) => (message.info.id, message.info.time)), [("s1-mu7-user", null)]);
    });

    test("an opening prompt replayed in chunks and trimmed keeps its identity", () {
      final collector = sentOpening(texts: const {"Context.\n\nFix it\n", "Fix it\n"})
        ..consume(userChunk(text: "Context.", messageId: null))
        ..consume(userChunk(text: "Fix it", messageId: null));

      expect(collector.build().single.info.id, "s1-initial-user");
    });

    final assistantParityCases = <({String name, List<Map<String, dynamic>> updates})>[
      (
        name: "mixed content in one chunk",
        updates: [
          {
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
          },
        ],
      ),
      (
        name: "inline and metadata images across chunks",
        updates: [
          {
            "sessionUpdate": "agent_message_chunk",
            "messageId": "chunked",
            "content": {"type": "text", "text": "one "},
          },
          {
            "sessionUpdate": "agent_message_chunk",
            "messageId": "chunked",
            "content": {"type": "text", "text": "two"},
          },
          {
            "sessionUpdate": "agent_message_chunk",
            "messageId": "chunked",
            "content": {
              "type": "image",
              "data": "AA==",
              "mimeType": "image/svg+xml",
              "uri": "https://private.example/unsupported.svg",
            },
          },
          {
            "sessionUpdate": "agent_message_chunk",
            "messageId": "chunked",
            "content": {
              "type": "image",
              "data": "AQ==",
              "mimeType": "image/png",
              "uri": null,
            },
          },
          {
            "sessionUpdate": "agent_message_chunk",
            "messageId": "chunked",
            "content": {"type": "text", "text": "last"},
          },
        ],
      ),
    ];

    for (final testCase in assistantParityCases) {
      test("matches live assistant image parts for ${testCase.name}", () {
        final configurationTracker = AcpSessionConfigurationTracker();
        final mapper = AcpEventMapper(
          launchDirectory: "/repo",
          pluginId: "acp",
          configurationTracker: configurationTracker,
          childSessions: AcpChildSessionTracker(),
        )..beginTurn(sessionId: "s1", messageId: null);
        final collector = AcpReplayCollector(
          sessionUpdateNormalizer: null,
          shellCommandResolver: null,
          toolNameResolver: null,
          sesoriToolResolver: null,
          sessionId: "s1",
          agentId: "ACP",
          initialUserMessage: null,
          messageIdOverride: null,
          messageTimeResolver: null,
          haltClassifier: null,
          toolPartReplacement: null,
          toolPartSuppression: null,
        );
        final liveEvents = <BridgeSseEvent>[];

        for (final body in testCase.updates) {
          collector.consume(upd(body));
          liveEvents.addAll(
            mapper.map(
              AcpNotification(
                method: "session/update",
                params: {"sessionId": "s1", "update": body},
              ),
            ),
          );
        }

        final replayParts = collector.build().single.parts;
        expect(replayParts, _materializedLiveParts(events: liveEvents));
        expect(
          replayParts.where((part) => part.type == PluginMessagePartType.file),
          isNotEmpty,
        );
      });
    }

    for (final content in [
      const [
        {"type": "text", "text": "before"},
        {"type": "image", "data": "AA==", "mimeType": "image/png", "uri": "file:///private/image.png"},
        {"type": "text", "text": "after"},
      ],
      const [
        {"type": "image", "data": "AA==", "mimeType": "image/png", "uri": "file:///private/image.png"},
      ],
    ]) {
      test(
        "replays ${content.length == 1 ? "attachment-only" : "mixed"} user content with stable initial identity",
        () {
          final collector =
              AcpReplayCollector(
                  sessionUpdateNormalizer: null,
                  shellCommandResolver: null,
                  toolNameResolver: null,
                  sesoriToolResolver: null,
                  sessionId: "s1",
                  agentId: "Cursor",
                  initialUserMessage: (
                    id: "s1-initial-user",
                    time: const PluginMessageTime(created: 1000, completed: null),
                    texts: {if (content.length > 1) "beforeafter" else ""},
                  ),
                  messageIdOverride: null,
                  messageTimeResolver: null,
                  haltClassifier: null,
                  toolPartReplacement: null,
                  toolPartSuppression: null,
                )
                ..consume(
                  upd({
                    "sessionUpdate": "user_message_chunk",
                    "content": content,
                  }),
                )
                ..consume(
                  upd({
                    "sessionUpdate": "agent_message_chunk",
                    "content": {"type": "text", "text": "Hi"},
                  }),
                );

          final messages = collector.build();
          final initial = messages.first;
          expect(initial.info.id, "s1-initial-user");
          expect(initial.parts.map((part) => part.type), [
            if (content.length > 1) PluginMessagePartType.text,
            PluginMessagePartType.file,
            if (content.length > 1) PluginMessagePartType.text,
          ]);
          expect(initial.parts.first.id, content.length == 1 ? "s1-initial-user-image-1" : "s1-initial-user-text");
          expect(initial.parts.every((part) => part.messageID == initial.info.id), isTrue);
          final attachment = initial.parts.where((part) => part.type == PluginMessagePartType.file).single.attachment;
          expect(attachment, isA<PluginMessageAttachmentInlineImage>());
          expect((attachment as PluginMessageAttachmentInlineImage).base64, "AA==");
          expect(attachment.filename, isNull);
          expect(initial.parts.toString(), isNot(contains("/private/image.png")));
          expect(messages.last.info.id, "s1-h1-assistant");
        },
      );
    }

    test("reconstructs a user/tool/assistant exchange in order", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "user_message_chunk",
                "content": {"type": "text", "text": "list md files"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "tool_call",
                "toolCallId": "t1",
                "kind": "execute",
                "title": "find . -name '*.md'",
                "status": "pending",
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "tool_call_update",
                "toolCallId": "t1",
                "status": "completed",
                "rawOutput": {"exitCode": 0, "stdout": "README.md\n", "stderr": ""},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": "There is 1 file."},
              }),
            );

      final messages = collector.buildWithAssistantSelection(
        modelId: "gpt-5.5",
        providerId: "cursor",
        variant: null,
      );
      expect(messages, hasLength(3));

      final user = messages.first;
      expect(user.info, isA<PluginMessageUser>());
      expect(user.info.time, isNull, reason: "a prompt read back from history has no observed instant");
      expect(user.parts.single.text, "list md files");

      final toolMessage = messages[1];
      expect(toolMessage.info, isA<PluginMessageAssistant>());
      final toolPart = toolMessage.parts.single;
      expect(toolPart.state.status, PluginToolStatus.completed);
      expect(toolPart.state.output, "README.md");
      expect(messages.last.parts.single.text, "There is 1 file.");
    });

    test("replays standard tool content text without materializing other variants", () {
      final collector =
          AcpReplayCollector(
            sessionUpdateNormalizer: null,
            shellCommandResolver: null,
            toolNameResolver: null,
            sesoriToolResolver: null,
            sessionId: "s1",
            agentId: "Cursor",
            initialUserMessage: null,
            messageIdOverride: null,
            messageTimeResolver: null,
            haltClassifier: null,
            toolPartReplacement: null,
            toolPartSuppression: null,
          )..consume(
            upd({
              "sessionUpdate": "tool_call",
              "toolCallId": "t1",
              "kind": "read",
              "status": "completed",
              "content": [
                {
                  "type": "content",
                  "content": {"type": "text", "text": "replayed output"},
                },
                {
                  "type": "diff",
                  "path": "/private/source.dart",
                  "oldText": "old",
                  "newText": "new",
                },
                {"type": "terminal", "terminalId": "private-terminal"},
              ],
            }),
          );

      final tool = collector.build().single.parts.single;
      expect(tool.state.output, "replayed output");
      expect(tool.state.attachments, isEmpty);
    });

    test("replays the adapter's tool name before the standard kind", () {
      final collector =
          AcpReplayCollector(
            sessionUpdateNormalizer: null,
            shellCommandResolver: null,
            toolNameResolver: ({required update}) => update["name"] == "task" ? "task" : null,
            sesoriToolResolver: null,
            sessionId: "s1",
            agentId: "omp",
            initialUserMessage: null,
            messageIdOverride: null,
            messageTimeResolver: null,
            haltClassifier: null,
            toolPartReplacement: null,
            toolPartSuppression: null,
          )..consume(
            upd({
              "sessionUpdate": "tool_call",
              "toolCallId": "t1",
              "name": "task",
              "kind": "other",
              "status": "completed",
            }),
          );

      expect(collector.build().single.parts.single.tool, "task");
    });

    test("replays the Sesori tool an adapter recognizes, through later updates that name none", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: ({required update}) => update["name"] == "sesori" ? "send_page" : null,
              sessionId: "s1",
              agentId: "omp",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(upd({"sessionUpdate": "tool_call", "toolCallId": "t1", "kind": "other", "status": "pending"}))
            ..consume(upd({"sessionUpdate": "tool_call_update", "toolCallId": "t1", "name": "sesori"}))
            ..consume(upd({"sessionUpdate": "tool_call_update", "toolCallId": "t1", "status": "completed"}));

      expect(collector.build().single.parts.single.asTool.sesoriTool, "send_page");
    });

    test("standalone tool identity matches live mapping for an opaque typed key", () {
      const sessionId = "s1";
      const toolCallId = "opaque tool:/?[]{}";
      final configurationTracker = AcpSessionConfigurationTracker();
      final mapper = AcpEventMapper(
        launchDirectory: "/repo",
        pluginId: "acp",
        configurationTracker: configurationTracker,
        childSessions: AcpChildSessionTracker(),
      )..beginTurn(sessionId: sessionId, messageId: null);
      final collector = AcpReplayCollector(
        sessionUpdateNormalizer: null,
        shellCommandResolver: null,
        toolNameResolver: null,
        sesoriToolResolver: null,
        sessionId: sessionId,
        agentId: "ACP",
        initialUserMessage: null,
        messageIdOverride: null,
        messageTimeResolver: null,
        haltClassifier: null,
        toolPartReplacement: null,
        toolPartSuppression: null,
      );
      final update = {
        "sessionUpdate": "tool_call",
        "toolCallId": toolCallId,
        "kind": "execute",
        "status": "completed",
      };

      collector.consume(upd(update));
      final liveEvents = mapper.map(
        AcpNotification(
          method: AcpMethods.sessionUpdate,
          params: {"sessionId": sessionId, "update": update},
        ),
      );

      final liveMessage = liveEvents.whereType<BridgeSseMessageUpdated>().single.info;
      final livePart = liveEvents.whereType<BridgeSseMessagePartUpdated>().single.part;
      final replayMessage = collector.build().single;
      expect(replayMessage.info.id, liveMessage.id);
      expect(replayMessage.parts.single.id, livePart.id);
      expect(replayMessage.parts.single.messageID, replayMessage.info.id);
    });

    test("empty tool identity is ignored equally by live mapping and replay", () {
      const sessionId = "s1";
      final mapper = AcpEventMapper(
        launchDirectory: "/repo",
        pluginId: "acp",
        configurationTracker: AcpSessionConfigurationTracker(),
        childSessions: AcpChildSessionTracker(),
      )..beginTurn(sessionId: sessionId, messageId: null);
      final collector = AcpReplayCollector(
        sessionUpdateNormalizer: null,
        shellCommandResolver: null,
        toolNameResolver: null,
        sesoriToolResolver: null,
        sessionId: sessionId,
        agentId: "ACP",
        initialUserMessage: null,
        messageIdOverride: null,
        messageTimeResolver: null,
        haltClassifier: null,
        toolPartReplacement: null,
        toolPartSuppression: null,
      );
      final update = {
        "sessionUpdate": "tool_call",
        "toolCallId": "",
        "kind": "execute",
        "status": "completed",
      };

      final warnings = _captureWarnings(() {
        collector.consume(upd(update));
        expect(
          mapper.map(
            AcpNotification(
              method: AcpMethods.sessionUpdate,
              params: {"sessionId": sessionId, "update": update},
            ),
          ),
          isEmpty,
        );
      });

      expect(collector.build(), isEmpty);
      expect(warnings, isEmpty);
    });

    test("a tool after stamped reasoning gets the live tool message", () {
      const sessionId = "s1";
      const toolCallId = "call-1";
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: sessionId,
              agentId: "ACP",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_thought_chunk",
                "messageId": "explicit",
                "content": {"type": "text", "text": "thinking"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "tool_call",
                "toolCallId": toolCallId,
                "kind": "execute",
                "status": "completed",
              }),
            );

      final messages = collector.build();
      final toolMessageId = AcpEventMapper.toolMessageId(sessionId: sessionId, toolCallId: toolCallId);
      expect(messages.map((message) => message.info.id), ["$sessionId-mexplicit-assistant", toolMessageId]);
      expect(messages.last.parts.single.id, AcpEventMapper.toolPartId(messageId: toolMessageId));
    });

    test("id-less text after a tool stays chronologically after the tool", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": "Before"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "tool_call",
                "toolCallId": "t1",
                "kind": "read",
                "status": "completed",
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": "After"},
              }),
            );

      final messages = collector.build();
      expect(messages, hasLength(3));
      expect(messages[0].parts.single.text, "Before");
      expect(messages[1].parts.single.type, PluginMessagePartType.tool);
      expect(messages[2].parts.single.text, "After");
    });

    test("a partial (output-only) update does not reset a completed tool to pending", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "tool_call",
                "toolCallId": "t1",
                "kind": "execute",
                "status": "pending",
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "tool_call_update",
                "toolCallId": "t1",
                "status": "completed",
                "rawOutput": {"stdout": "done"},
              }),
            )
            // An output-only update with NO status must keep the completed state.
            ..consume(
              upd({
                "sessionUpdate": "tool_call_update",
                "toolCallId": "t1",
                "rawOutput": {"stdout": "done (final)"},
              }),
            )
            // Grok streams a backgrounded shell's output `in_progress` after `completed`.
            ..consume(
              upd({
                "sessionUpdate": "tool_call_update",
                "toolCallId": "t1",
                "status": "in_progress",
                "rawOutput": {"stdout": "done (final)"},
              }),
            );

      final toolPart = collector.build().single.parts.firstWhere((p) => p.type == PluginMessagePartType.tool);
      expect(
        toolPart.state.status,
        PluginToolStatus.completed,
        reason: "neither a status-less nor a later in_progress update reopens a finished tool",
      );
      expect(toolPart.state.output, "done (final)");
    });

    test("a title-only tool_call_update merges onto an existing draft (matches live)", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "tool_call",
                "toolCallId": "t1",
                "kind": "edit",
                "status": "pending",
              }),
            )
            // A separate title-only update after the tool_call: replay must apply it
            // (the live mapper does), not silently drop it.
            ..consume(
              upd({
                "sessionUpdate": "tool_call_update",
                "toolCallId": "t1",
                "title": "Edit main.dart",
                "status": "in_progress",
              }),
            );
      final toolPart = collector.build().single.parts.firstWhere((p) => p.type == PluginMessagePartType.tool);
      expect(toolPart.tool, "edit");
      expect(toolPart.state.title, "Edit main.dart");
    });

    test("a non-string tool title does not throw mid-replay", () {
      final collector =
          AcpReplayCollector(
            sessionUpdateNormalizer: null,
            shellCommandResolver: null,
            toolNameResolver: null,
            sesoriToolResolver: null,
            sessionId: "s1",
            agentId: "Cursor",
            initialUserMessage: null,
            messageIdOverride: null,
            messageTimeResolver: null,
            haltClassifier: null,
            toolPartReplacement: null,
            toolPartSuppression: null,
          )..consume(
            upd({
              "sessionUpdate": "tool_call",
              "toolCallId": "t1",
              "kind": "read",
              "title": {"unexpected": "object"},
              "status": "completed",
              "rawOutput": {"stdout": "x"},
            }),
          );
      final toolPart = collector.build().single.parts.firstWhere((p) => p.type == PluginMessagePartType.tool);
      expect(toolPart.tool, "read");
      expect(toolPart.state.title, isNull);
    });

    test("stamps replayed assistant messages with the loaded session selection", () {
      final collector =
          AcpReplayCollector(
            sessionUpdateNormalizer: null,
            shellCommandResolver: null,
            toolNameResolver: null,
            sesoriToolResolver: null,
            sessionId: "s1",
            agentId: "Cursor",
            initialUserMessage: null,
            messageIdOverride: null,
            messageTimeResolver: null,
            haltClassifier: null,
            toolPartReplacement: null,
            toolPartSuppression: null,
          )..consume(
            upd({
              "sessionUpdate": "agent_message_chunk",
              "content": {"type": "text", "text": "hi"},
            }),
          );
      final assistant =
          collector
                  .buildWithAssistantSelection(
                    modelId: "claude-opus-4-8",
                    providerId: "cursor",
                    variant: "high",
                  )
                  .single
                  .info
              as PluginMessageAssistant;
      expect(assistant.modelID, "claude-opus-4-8");
      expect(assistant.providerID, "cursor");
      expect(assistant.variant, "high");
    });

    test("a messageId change splits consecutive same-role chunks into two messages", () {
      // ACP v1: chunks of one message share a messageId; a change starts a new
      // message. Without honouring it, distinct same-role messages collapse.
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "m1",
                "content": {"type": "text", "text": "first"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "m1",
                "content": {"type": "text", "text": " message"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "m2",
                "content": {"type": "text", "text": "second message"},
              }),
            );

      final messages = collector.build();
      expect(messages, hasLength(2));
      expect(messages[0].parts.single.text, "first message");
      expect(messages[1].parts.single.text, "second message");
      expect(messages[0].info.id, isNot(messages[1].info.id));
    });

    test("chunks without a messageId keep the role-grouping behaviour", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": "one"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": " flow"},
              }),
            );
      expect(collector.build().single.parts.single.text, "one flow");
    });

    test("unrenderable assistant chunks do not create empty replay messages", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": ""},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "audio", "data": "private", "mimeType": "audio/wav"},
              }),
            );

      expect(collector.build(), isEmpty);
    });

    test("a non-string session update discriminator is ignored", () {
      final collector = AcpReplayCollector(
        sessionUpdateNormalizer: null,
        shellCommandResolver: null,
        toolNameResolver: null,
        sesoriToolResolver: null,
        sessionId: "s1",
        agentId: "Cursor",
        initialUserMessage: null,
        messageIdOverride: null,
        messageTimeResolver: null,
        haltClassifier: null,
        toolPartReplacement: null,
        toolPartSuppression: null,
      );

      expect(
        () => collector.consume(upd({"sessionUpdate": 42})),
        returnsNormally,
      );
      expect(collector.build(), isEmpty);
    });

    test("malformed replay chunks share warning state without creating a message", () {
      final collector = AcpReplayCollector(
        sessionUpdateNormalizer: null,
        shellCommandResolver: null,
        toolNameResolver: null,
        sesoriToolResolver: null,
        sessionId: "s1",
        agentId: "Cursor",
        initialUserMessage: null,
        messageIdOverride: null,
        messageTimeResolver: null,
        haltClassifier: null,
        toolPartReplacement: null,
        toolPartSuppression: null,
      );
      final output = _captureWarnings(() {
        for (var index = 0; index < 2; index++) {
          collector.consume(
            upd({
              "sessionUpdate": "agent_message_chunk",
              "messageId": "m1",
              "content": {"type": "text", "text": 42, "private": "secret"},
            }),
          );
        }
      });

      expect("malformed content block".allMatches(output), hasLength(1));
      expect(output, isNot(contains("secret")));
      expect(collector.build(), isEmpty);
    });

    test("replay materializes mixed assistant images in order", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "mixed",
                "content": {"type": "text", "text": "before"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "mixed",
                "content": {
                  "type": "image",
                  "data": "AA==",
                  "mimeType": "image/png",
                  "uri": "file:///private/output.png",
                },
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "mixed",
                "content": {"type": "text", "text": "after"},
              }),
            );

      final message = collector.build().single;
      expect(message.parts, hasLength(3));
      expect(
        message.parts.map((part) => part.id),
        [
          "s1-mmixed-assistant-text",
          "s1-mmixed-assistant-image-1",
          "s1-mmixed-assistant-text-1",
        ],
      );
      expect(message.parts.map((part) => part.type), [
        PluginMessagePartType.text,
        PluginMessagePartType.file,
        PluginMessagePartType.text,
      ]);
      expect(
        message.parts.map(
          (part) => switch (part) {
            PluginMessagePartText(:final text) => text,
            PluginMessagePartFile() => null,
            _ => throw StateError("Unexpected mixed assistant part: ${part.type.name}"),
          },
        ),
        ["before", null, "after"],
      );
      final attachment = message.parts[1].attachment as PluginMessageAttachmentInlineImage;
      expect(attachment.base64, "AA==");
      expect(attachment.filename, "output.png");
    });

    final stampedAssistantChronologyCases = [
      (
        name: "text/tool/image",
        beforeTool: <String, dynamic>{"type": "text", "text": "before"},
        afterTool: <String, dynamic>{
          "type": "image",
          "data": "AA==",
          "mimeType": "image/png",
          "uri": null,
        },
        expectedTypes: <PluginMessagePartType>[
          PluginMessagePartType.text,
          PluginMessagePartType.tool,
          PluginMessagePartType.file,
        ],
      ),
      (
        name: "image/tool/text",
        beforeTool: <String, dynamic>{
          "type": "image",
          "data": "AA==",
          "mimeType": "image/png",
          "uri": null,
        },
        afterTool: <String, dynamic>{"type": "text", "text": "after"},
        expectedTypes: <PluginMessagePartType>[
          PluginMessagePartType.file,
          PluginMessagePartType.tool,
          PluginMessagePartType.text,
        ],
      ),
      (
        name: "text/tool/text",
        beforeTool: <String, dynamic>{"type": "text", "text": "before"},
        afterTool: <String, dynamic>{"type": "text", "text": "after"},
        expectedTypes: <PluginMessagePartType>[
          PluginMessagePartType.text,
          PluginMessagePartType.tool,
          PluginMessagePartType.text,
        ],
      ),
    ];

    for (final testCase in stampedAssistantChronologyCases) {
      test("preserves ${testCase.name} chronology around a stamped message's tool", () {
        final collector =
            AcpReplayCollector(
                sessionUpdateNormalizer: null,
                shellCommandResolver: null,
                toolNameResolver: null,
                sesoriToolResolver: null,
                sessionId: "s1",
                agentId: "Cursor",
                initialUserMessage: null,
                messageIdOverride: null,
                messageTimeResolver: null,
                haltClassifier: null,
                toolPartReplacement: null,
                toolPartSuppression: null,
              )
              ..consume(
                upd({
                  "sessionUpdate": "agent_message_chunk",
                  "messageId": "m1",
                  "content": testCase.beforeTool,
                }),
              )
              ..consume(
                upd({
                  "sessionUpdate": "tool_call_update",
                  "toolCallId": "t1",
                  "status": "completed",
                  "rawOutput": {"stdout": "done"},
                }),
              )
              ..consume(
                upd({
                  "sessionUpdate": "agent_message_chunk",
                  "messageId": "m1",
                  "content": testCase.afterTool,
                }),
              )
              ..consume(
                upd({
                  "sessionUpdate": "tool_call",
                  "toolCallId": "t1",
                  "kind": "read",
                  "title": "Read source.dart",
                }),
              );

        final messages = collector.build();
        final toolMessageId = AcpEventMapper.toolMessageId(sessionId: "s1", toolCallId: "t1");
        expect(messages.map((message) => message.info.id), [
          "s1-mm1-assistant",
          toolMessageId,
          "s1-mm1-assistant-segment-2",
        ]);
        final parts = [for (final message in messages) ...message.parts];
        expect(parts.map((part) => part.type), testCase.expectedTypes);
        expect(parts.map((part) => part.id).toSet(), hasLength(parts.length));
        final tool = parts.singleWhere((part) => part.type == PluginMessagePartType.tool);
        expect(tool.tool, "read");
        expect(tool.state.status, PluginToolStatus.completed);
        expect(tool.state.title, "Read source.dart");
        expect(tool.state.output, "done");
      });
    }

    test("an id-less image closes its replay draft before a following tool", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "content": {
                  "type": "image",
                  "data": "AA==",
                  "mimeType": "image/png",
                  "uri": null,
                },
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "tool_call",
                "toolCallId": "t1",
                "kind": "read",
                "status": "completed",
              }),
            );

      final messages = collector.build();
      expect(messages, hasLength(2));
      expect(messages.first.parts.single.type, PluginMessagePartType.file);
      expect(
        messages.first.parts.single.attachment,
        isA<PluginMessageAttachmentInlineImage>(),
      );
      expect(messages.last.parts.single.type, PluginMessagePartType.tool);
    });

    test("an explicit messageId after id-less text starts a new message", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": "id-less draft"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "m2",
                "content": {"type": "text", "text": "identified message"},
              }),
            );

      final messages = collector.build();
      expect(messages, hasLength(2));
      expect(messages[0].parts.single.text, "id-less draft");
      expect(messages[1].parts.single.text, "identified message");
    });

    test("id-less text after an explicit messageId starts a new message", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "m1",
                "content": {"type": "text", "text": "identified message"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": "id-less message"},
              }),
            );

      final messages = collector.build();
      expect(messages, hasLength(2));
      expect(messages[0].parts.single.text, "identified message");
      expect(messages[1].parts.single.text, "id-less message");
    });

    test("a tool between a stamped message's thought and text gets its own message", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "Cursor",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_thought_chunk",
                "messageId": "m1",
                "content": {"type": "text", "text": "thinking"},
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "tool_call",
                "toolCallId": "t1",
                "kind": "read",
                "status": "completed",
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "m1",
                "content": {"type": "text", "text": "answer"},
              }),
            );

      final messages = collector.build();
      final toolMessageId = AcpEventMapper.toolMessageId(sessionId: "s1", toolCallId: "t1");
      expect(messages.map((message) => message.info.id), [
        "s1-mm1-assistant",
        toolMessageId,
        "s1-mm1-assistant-segment-2",
      ]);
      expect(messages.map((message) => message.parts.single.type), [
        PluginMessagePartType.reasoning,
        PluginMessagePartType.tool,
        PluginMessagePartType.text,
      ]);
    });

    test("a halt notice replays as an error message with no text part", () {
      final collector =
          AcpReplayCollector(
            sessionUpdateNormalizer: null,
            shellCommandResolver: null,
            toolNameResolver: null,
            sesoriToolResolver: null,
            sessionId: "s1",
            agentId: "Cursor",
            initialUserMessage: null,
            messageIdOverride: null,
            messageTimeResolver: null,
            haltClassifier: ({required text}) => text.trim() == "Check your settings to continue"
                ? const AcpHaltNotice(errorName: "cursor_gate", kind: PluginErrorKind.failure)
                : null,
            toolPartReplacement: null,
            toolPartSuppression: null,
          )..consume(
            upd({
              "sessionUpdate": "agent_message_chunk",
              "content": {"type": "text", "text": "\n\nCheck your settings to continue"},
            }),
          );

      final message = collector
          .buildWithAssistantSelection(
            modelId: "claude-fable-5",
            providerId: "cursor",
            variant: null,
          )
          .single;
      expect(message.info, isA<PluginMessageError>());
      expect((message.info as PluginMessageError).errorMessage, "\n\nCheck your settings to continue");
      expect(message.parts, isEmpty);
    });

    test("an identified halt-like message remains assistant content", () {
      final collector =
          AcpReplayCollector(
            sessionUpdateNormalizer: null,
            shellCommandResolver: null,
            toolNameResolver: null,
            sesoriToolResolver: null,
            sessionId: "s1",
            agentId: "Cursor",
            initialUserMessage: null,
            messageIdOverride: null,
            messageTimeResolver: null,
            haltClassifier: ({required text}) =>
                const AcpHaltNotice(errorName: "cursor_gate", kind: PluginErrorKind.failure),
            toolPartReplacement: null,
            toolPartSuppression: null,
          )..consume(
            upd({
              "sessionUpdate": "agent_message_chunk",
              "messageId": "m1",
              "content": {"type": "text", "text": "Check your settings to continue"},
            }),
          );

      expect(collector.build().single.info, isA<PluginMessageAssistant>());
    });

    test("an image-bearing halt-like message remains an assistant message", () {
      final collector =
          AcpReplayCollector(
            sessionUpdateNormalizer: null,
            shellCommandResolver: null,
            toolNameResolver: null,
            sesoriToolResolver: null,
            sessionId: "s1",
            agentId: "Cursor",
            initialUserMessage: null,
            messageIdOverride: null,
            messageTimeResolver: null,
            haltClassifier: ({required text}) =>
                const AcpHaltNotice(errorName: "cursor_gate", kind: PluginErrorKind.failure),
            toolPartReplacement: null,
            toolPartSuppression: null,
          )..consume(
            upd({
              "sessionUpdate": "agent_message_chunk",
              "content": [
                {
                  "type": "image",
                  "data": "AA==",
                  "mimeType": "image/png",
                  "uri": null,
                },
                {"type": "text", "text": "Check your settings to continue"},
              ],
            }),
          );

      final message = collector.build().single;
      expect(message.info, isA<PluginMessageAssistant>());
      expect(message.parts.map((part) => part.type), [
        PluginMessagePartType.file,
        PluginMessagePartType.text,
      ]);
      expect(message.parts.last.text, "Check your settings to continue");
    });

    test("unsupported content keeps halt-like replay text as an assistant message", () {
      final collector =
          AcpReplayCollector(
            sessionUpdateNormalizer: null,
            shellCommandResolver: null,
            toolNameResolver: null,
            sesoriToolResolver: null,
            sessionId: "s1",
            agentId: "Cursor",
            initialUserMessage: null,
            messageIdOverride: null,
            messageTimeResolver: null,
            haltClassifier: ({required text}) =>
                const AcpHaltNotice(errorName: "cursor_gate", kind: PluginErrorKind.failure),
            toolPartReplacement: null,
            toolPartSuppression: null,
          )..consume(
            upd({
              "sessionUpdate": "agent_message_chunk",
              "content": [
                {"type": "text", "text": "Check your settings to continue"},
                {"type": "audio", "data": "private", "mimeType": "audio/wav"},
              ],
            }),
          );

      final message = collector.build().single;
      expect(message.info, isA<PluginMessageAssistant>());
      expect(message.parts.single.text, "Check your settings to continue");
    });

    test("without a halt classifier the same chunk stays assistant text", () {
      final collector =
          AcpReplayCollector(
            sessionUpdateNormalizer: null,
            shellCommandResolver: null,
            toolNameResolver: null,
            sesoriToolResolver: null,
            sessionId: "s1",
            agentId: "Cursor",
            initialUserMessage: null,
            messageIdOverride: null,
            messageTimeResolver: null,
            haltClassifier: null,
            toolPartReplacement: null,
            toolPartSuppression: null,
          )..consume(
            upd({
              "sessionUpdate": "agent_message_chunk",
              "content": {"type": "text", "text": "Check your settings to continue"},
            }),
          );
      final message = collector.build().single;
      expect(message.info, isA<PluginMessageAssistant>());
      expect(message.parts, isNotEmpty);
    });

    test("a replay-local callback can replace one generic tool part", () {
      final collector =
          AcpReplayCollector(
            sessionUpdateNormalizer: null,
            shellCommandResolver: null,
            toolNameResolver: null,
            sesoriToolResolver: null,
            sessionId: "s1",
            agentId: "ACP",
            initialUserMessage: null,
            messageIdOverride: null,
            messageTimeResolver: null,
            haltClassifier: null,
            toolPartReplacement: ({required toolCallId, required toolPart}) {
              expect(toolCallId, "call-1");
              return PluginMessagePart.subtask(
                id: toolPart.id,
                sessionID: toolPart.sessionID,
                messageID: toolPart.messageID,
                prompt: "Synthetic prompt",
                description: "Synthetic child",
                agent: "synthetic",
                taskState: const PluginToolState(
                  status: PluginToolStatus.running,
                  title: null,
                  shellCommand: null,
                  output: null,
                  error: null,
                  attachments: [],
                ),
                childSessionID: "child-1",
              );
            },
            toolPartSuppression: null,
          )..consume(
            upd({
              "sessionUpdate": "tool_call",
              "toolCallId": "call-1",
              "title": "delegate",
              "status": "in_progress",
            }),
          );

      final part = collector.build().single.parts.single as PluginMessagePartSubtask;
      expect(
        part.id,
        AcpEventMapper.toolPartId(
          messageId: AcpEventMapper.toolMessageId(sessionId: "s1", toolCallId: "call-1"),
        ),
      );
      expect(part.childSessionID, "child-1");
    });

    test("suppression removes only classified tools and leaves no empty message", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "ACP",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: ({required update}) => update["_meta"] == "suppress",
            )
            ..consume(
              upd({
                "sessionUpdate": "tool_call",
                "toolCallId": "hidden",
                "_meta": "suppress",
              }),
            )
            ..consume(
              upd({
                "sessionUpdate": "tool_call",
                "toolCallId": "visible",
                "title": "ordinary",
              }),
            );

      final messages = collector.build();
      expect(messages, hasLength(1));
      expect(messages.single.parts.single, isA<PluginMessagePartTool>());
      expect((messages.single.parts.single as PluginMessagePartTool).tool, "ordinary");
      expect(messages.every((message) => message.parts.isNotEmpty), isTrue);
    });

    test("build-time tool replacement keeps ordered materialization and constructor behavior", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "ACP",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: ({required toolCallId, required toolPart}) =>
                  toolPart.copyWith(tool: "configured-$toolCallId"),
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "m1",
                "content": {"type": "text", "text": "before"},
              }),
            )
            ..consume(upd({"sessionUpdate": "tool_call", "toolCallId": "task-1", "status": "completed"}))
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "m1",
                "content": {"type": "text", "text": "after"},
              }),
            );

      final configured = collector.buildWithAssistantSelection(modelId: "m", providerId: "p", variant: "v");
      final overridden = collector.buildWithToolPartReplacement(
        modelId: "m",
        providerId: "p",
        variant: "v",
        toolPartReplacement: ({required toolCallId, required toolPart}) =>
            toolPart.copyWith(tool: "override-$toolCallId"),
      );

      List<PluginMessagePart> parts(List<PluginMessageWithParts> messages) => [
        for (final message in messages) ...message.parts,
      ];
      expect(parts(configured).map((part) => part.type), [
        PluginMessagePartType.text,
        PluginMessagePartType.tool,
        PluginMessagePartType.text,
      ]);
      expect((parts(configured)[1] as PluginMessagePartTool).tool, "configured-task-1");
      expect((parts(overridden)[1] as PluginMessagePartTool).tool, "override-task-1");
      expect(parts(overridden).map((part) => part.id), parts(configured).map((part) => part.id));
      for (final message in overridden) {
        final assistant = message.info as PluginMessageAssistant;
        expect((assistant.modelID, assistant.providerID, assistant.variant), ("m", "p", "v"));
      }
      expect(
        (parts(collector.build())[1] as PluginMessagePartTool).tool,
        "configured-task-1",
        reason: "override does not mutate configuration",
      );
    });

    test("inserted messages split an explicit assistant id into unique deterministic segments", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "ACP",
              initialUserMessage: null,
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "m1",
                "content": {"type": "text", "text": "before"},
              }),
            )
            ..upsertAssistantMessage(
              messageId: "s1-child",
              parts: const [],
              time: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "agent_message_chunk",
                "messageId": "m1",
                "content": {"type": "text", "text": "after"},
              }),
            );

      final messages = collector.build();
      expect(
        messages.map((message) => message.info.id),
        ["s1-mm1-assistant", "s1-child", "s1-mm1-assistant-segment-2"],
      );
      expect(messages[0].parts.single.id, "s1-mm1-assistant-text");
      expect(messages[2].parts.single.id, "s1-mm1-assistant-segment-2-text");
      expect(messages.map((message) => message.info.id).toSet(), hasLength(3));
    });

    test("inserted messages split a user override id without replacing its identity", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "ACP",
              initialUserMessage: null,
              messageIdOverride: ({required acpMessageId}) => "authoritative-$acpMessageId",
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "user_message_chunk",
                "messageId": "u1",
                "content": {"type": "text", "text": "before"},
              }),
            )
            ..upsertAssistantMessage(
              messageId: "s1-child",
              parts: const [],
              time: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "user_message_chunk",
                "messageId": "u1",
                "content": {"type": "text", "text": "after"},
              }),
            );

      final messages = collector.build();
      expect(
        messages.map((message) => message.info.id),
        ["authoritative-u1", "s1-child", "authoritative-u1-segment-2"],
      );
      expect(messages[0].parts.single.id, "authoritative-u1-text");
      expect(messages[2].parts.single.id, "authoritative-u1-segment-2-text");
      expect(messages.map((message) => message.info.id).toSet(), hasLength(3));
    });

    test("inserted messages retain one collector's deterministic identity continuity", () {
      final collector =
          AcpReplayCollector(
              sessionUpdateNormalizer: null,
              shellCommandResolver: null,
              toolNameResolver: null,
              sesoriToolResolver: null,
              sessionId: "s1",
              agentId: "ACP",
              initialUserMessage: (
                id: "s1-initial-user",
                time: const PluginMessageTime(created: 1000, completed: null),
                texts: const {"before"},
              ),
              messageIdOverride: null,
              messageTimeResolver: null,
              haltClassifier: null,
              toolPartReplacement: null,
              toolPartSuppression: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "user_message_chunk",
                "content": {"type": "text", "text": "before"},
              }),
            )
            ..upsertAssistantMessage(
              messageId: "s1-child",
              parts: const [],
              time: null,
            )
            ..consume(
              upd({
                "sessionUpdate": "user_message_chunk",
                "content": {"type": "text", "text": "after"},
              }),
            );

      expect(
        collector.build().map((message) => message.info.id),
        ["s1-initial-user", "s1-child", "s1-h1-user"],
      );
    });
  });
}

List<PluginMessagePart> _materializedLiveParts({
  required List<BridgeSseEvent> events,
}) {
  final parts = <String, PluginMessagePart>{};
  for (final event in events) {
    if (event case BridgeSseMessagePartUpdated(:final part)) {
      parts[part.id] = part;
    } else if (event case BridgeSseMessagePartDelta(
      :final partID,
      field: "text",
      :final delta,
    )) {
      final prior = parts[partID] ?? fail("text delta for unknown part $partID");
      parts[partID] = switch (prior) {
        PluginMessagePartText(:final text) => prior.copyWith(text: "$text$delta"),
        PluginMessagePartReasoning(:final text) => prior.copyWith(text: "$text$delta"),
        _ => throw StateError("Cannot apply text delta to ${prior.type.name}"),
      };
    }
  }
  return parts.values.toList(growable: false);
}

String _captureWarnings(void Function() action) {
  final previousLevel = Log.level;
  final stderr = BufferingStdout();
  try {
    Log.level = LogLevel.warning;
    IOOverrides.runZoned(action, stderr: () => stderr);
  } finally {
    Log.level = previousLevel;
  }
  return stderr.text;
}
