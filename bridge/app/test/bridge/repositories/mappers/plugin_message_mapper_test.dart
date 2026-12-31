import "package:sesori_bridge/src/repositories/mappers/plugin_message_mapper.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_to_shared_mapping.dart";
import "package:sesori_bridge/src/sse/bridge_event_mapper.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show SessionNoticeFrame, SessionNoticePage, SessionNoticeSideChatMerge, buildSessionNotice, withSesoriToolDetail;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../../helpers/test_helpers.dart";

void main() {
  group("PluginMessageMapper.toSharedMessage()", () {
    test("preserves time on a user message", () {
      const message = PluginMessage.user(
        promptId: null,
        invocation: null,
        id: "m1",
        sessionID: "s1",
        agent: null,
        time: PluginMessageTime(created: 1718400000000, completed: null),
      );

      expect(
        message.toSharedMessage(sessionId: "stable-session"),
        equals(
          const Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "m1",
            sessionID: "stable-session",
            agent: null,
            time: MessageTime(created: 1718400000000, completed: null),
          ),
        ),
      );
    });

    test("preserves created + completed on an assistant message", () {
      const message = PluginMessage.assistant(
        id: "m2",
        sessionID: "s1",
        agent: "build",
        modelID: "gpt",
        providerID: "openai",
        variant: "high",
        sender: PluginMessageSender.agent,
        time: PluginMessageTime(created: 1718400000000, completed: 1718400005000),
      );

      expect(
        message.toSharedMessage(sessionId: "stable-session"),
        equals(
          const Message.assistant(
            id: "m2",
            sessionID: "stable-session",
            agent: "build",
            modelID: "gpt",
            providerID: "openai",
            sender: MessageSender.agent,
            time: MessageTime(created: 1718400000000, completed: 1718400005000),
            notice: null,
          ),
        ),
      );

      expect(
        [const PluginMessageWithParts(info: message, parts: [])].latestPromptDefaults(),
        const SessionPromptDefaults(
          agent: "build",
          model: AgentModel(providerID: "openai", modelID: "gpt", variant: "high"),
        ),
      );
    });

    test("maps system attribution without using it as prompt defaults", () {
      const message = PluginMessage.assistant(
        id: "m-system",
        sessionID: "s1",
        agent: null,
        modelID: null,
        providerID: null,
        variant: null,
        sender: PluginMessageSender.system,
        time: PluginMessageTime(created: 1718400000000, completed: null),
      );

      final shared = message.toSharedMessage(sessionId: "stable-session");

      expect(shared, isA<MessageAssistant>());
      expect((shared as MessageAssistant).sender, MessageSender.system);
      expect([const PluginMessageWithParts(info: message, parts: [])].latestPromptDefaults(), isNull);
    });

    test("preserves time on an error message", () {
      const message = PluginMessage.error(
        id: "m3",
        sessionID: "s1",
        agent: null,
        modelID: "gpt",
        providerID: "openai",
        variant: null,
        kind: PluginErrorKind.failure,
        errorName: "ProviderError",
        errorMessage: "boom",
        time: PluginMessageTime(created: 1718400000000, completed: 1718400001000),
      );

      expect(
        message.toSharedMessage(sessionId: "stable-session"),
        equals(
          const Message.error(
            id: "m3",
            sessionID: "stable-session",
            agent: null,
            modelID: "gpt",
            providerID: "openai",
            errorName: "ProviderError",
            errorMessage: "boom",
            time: MessageTime(created: 1718400000000, completed: 1718400001000),
          ),
        ),
      );
    });

    test("carries each error kind", () {
      for (final (kind, expected, permissionRefused) in const [
        (PluginErrorKind.failure, MessageErrorKind.failure, false),
        (PluginErrorKind.stopped, MessageErrorKind.stopped, false),
        (PluginErrorKind.permissionRefused, MessageErrorKind.stopped, true),
      ]) {
        final message = PluginMessage.error(
          id: "m3",
          sessionID: "s1",
          agent: null,
          modelID: null,
          providerID: null,
          variant: null,
          kind: kind,
          errorName: "Fixture",
          errorMessage: "Fixture text",
          time: null,
        );

        expect(
          message.toSharedMessage(sessionId: "s1"),
          isA<MessageError>()
              .having((info) => info.kind, "kind", expected)
              .having((info) => info.permissionRefused, "permissionRefused", permissionRefused),
        );
      }
    });

    test("maps a null time to null", () {
      const message = PluginMessage.user(
        promptId: null,
        invocation: null,
        id: "m4",
        sessionID: "s1",
        agent: null,
        time: null,
      );

      expect(message.toSharedMessage(sessionId: "stable-session").time, isNull);
    });

    test("latestPromptDefaults uses the newest assistant or error attribution", () {
      const messages = [
        PluginMessageWithParts(
          info: PluginMessage.assistant(
            id: "m1",
            sessionID: "s1",
            agent: "build",
            modelID: "gpt",
            providerID: "openai",
            variant: "low",
            sender: PluginMessageSender.agent,
            time: null,
          ),
          parts: [],
        ),
        PluginMessageWithParts(
          info: PluginMessage.user(
            promptId: null,
            invocation: null,
            id: "m2",
            sessionID: "s1",
            agent: null,
            time: null,
          ),
          parts: [],
        ),
        PluginMessageWithParts(
          info: PluginMessage.error(
            id: "m3",
            sessionID: "s1",
            agent: "review",
            modelID: "gpt",
            providerID: null,
            variant: "high",
            kind: PluginErrorKind.failure,
            errorName: "ProviderError",
            errorMessage: "boom",
            time: null,
          ),
          parts: [],
        ),
      ];

      expect(
        messages.latestPromptDefaults(),
        const SessionPromptDefaults(agent: "review", model: null),
      );
    });

    test("latestPromptDefaults skips renderer-only assistant messages", () {
      const messages = [
        PluginMessageWithParts(
          info: PluginMessage.assistant(
            id: "m1",
            sessionID: "s1",
            agent: "pi",
            modelID: "claude-sonnet-4-5",
            providerID: "anthropic",
            variant: "high",
            sender: PluginMessageSender.agent,
            time: null,
          ),
          parts: [],
        ),
        PluginMessageWithParts(
          info: PluginMessage.assistant(
            id: "m2",
            sessionID: "s1",
            agent: "pi",
            modelID: null,
            providerID: null,
            variant: null,
            sender: PluginMessageSender.agent,
            time: null,
          ),
          parts: [],
        ),
      ];

      expect(
        messages.latestPromptDefaults(),
        const SessionPromptDefaults(
          agent: "pi",
          model: AgentModel(providerID: "anthropic", modelID: "claude-sonnet-4-5", variant: "high"),
        ),
      );
    });

    test("latestPromptDefaults ignores transcripts without assistant or error messages", () {
      const messages = [
        PluginMessageWithParts(
          info: PluginMessage.user(
            promptId: null,
            invocation: null,
            id: "m1",
            sessionID: "s1",
            agent: null,
            time: null,
          ),
          parts: [],
        ),
      ];

      expect(messages.latestPromptDefaults(), isNull);
    });
  });

  group("PluginMessageWithPartsMapper.toSharedMessageWithParts()", () {
    final notice = buildSessionNotice(
      summary: "Fixture summary",
      guidance: "Fixture guidance",
      reference: null,
      frame: null,
    );
    PluginMessageWithParts userTurn({required List<String> texts}) => PluginMessageWithParts(
      info: const PluginMessage.user(
        promptId: null,
        invocation: null,
        id: "m1",
        sessionID: "s1",
        agent: "build",
        time: PluginMessageTime(created: 1234, completed: null),
      ),
      parts: [
        for (final (index, text) in texts.indexed)
          PluginMessagePart.text(id: "p$index", sessionID: "s1", messageID: "m1", text: text),
      ],
    );

    test("replays a notice as a Sesori row showing only its summary", () {
      expect(
        userTurn(texts: [notice]).toSharedMessageWithParts(sessionId: "stable-session"),
        const MessageWithParts(
          info: Message.assistant(
            id: "m1",
            sessionID: "stable-session",
            agent: null,
            modelID: null,
            providerID: null,
            sender: MessageSender.sesori,
            time: MessageTime(created: 1234, completed: null),
            notice: null,
          ),
          parts: [MessagePart.text(id: "p0", sessionID: "stable-session", messageID: "m1", text: "Fixture summary")],
        ),
      );
    });

    test("replays a page notice with its page reference", () {
      final pageNotice = buildSessionNotice(
        summary: "You answered “Palette”.",
        guidance: "Fixture guidance",
        reference: const SessionNoticePage(requestId: "sesori-page-1"),
        frame: null,
      );
      expect(
        userTurn(texts: [pageNotice]).toSharedMessageWithParts(sessionId: "s1").parts,
        const [
          MessagePart.text(
            id: "p0",
            sessionID: "s1",
            messageID: "m1",
            text: "You answered “Palette”.",
            noticePageRequestId: "sesori-page-1",
          ),
        ],
      );
    });

    test("replays a side chat merge notice with its exchange count", () {
      final mergeNotice = buildSessionNotice(
        summary: "- Fixture point one\n- Fixture point two",
        guidance: "Fixture guidance",
        reference: const SessionNoticeSideChatMerge(exchangeCount: 4),
        frame: null,
      );
      expect(
        userTurn(texts: [mergeNotice]).toSharedMessageWithParts(sessionId: "s1").parts,
        const [
          MessagePart.text(
            id: "p0",
            sessionID: "s1",
            messageID: "m1",
            text: "- Fixture point one\n- Fixture point two",
            mergedSideChatExchanges: 4,
          ),
        ],
      );
    });

    test("keeps a user turn that only quotes a notice", () {
      final shared = userTurn(texts: [notice, "Why did this arrive?"]).toSharedMessageWithParts(sessionId: "s1");

      expect(shared.info, isA<MessageUser>());
    });

    group("notice detail", () {
      const harnessSet = SesoriNotice.harnessSet(pluginId: "fixture-plugin", harnessName: "Fixture");
      Message replayed({required SessionNoticeFrame frame}) => userTurn(
        texts: [
          buildSessionNotice(
            summary: "Fixture summary",
            guidance: "Fixture guidance",
            reference: null,
            frame: frame,
          ),
        ],
      ).toSharedMessageWithParts(sessionId: "s1").info;

      test("replays as the row its live echo became", () {
        final live = sesoriNoticeRow(
          id: "m1",
          sessionId: "s1",
          time: const MessageTime(created: 1234, completed: null),
          notice: harnessSet,
        );

        expect(replayed(frame: harnessSet.toFrame()), live);
        expect(live.toJson()["notice"], {"kind": "harnessSet", "pluginId": "fixture-plugin", "harnessName": "Fixture"});
      });

      test("shows a kind this bridge does not know as unknown", () {
        final message = replayed(frame: (kind: "fromANewerBridge", payload: {"anything": 1}));

        expect(message, isA<MessageAssistant>().having((row) => row.notice, "notice", const SesoriNotice.unknown()));
      });

      test("shows a known kind whose payload does not fit as unknown", () {
        final message = replayed(frame: (kind: "harnessSet", payload: {"pluginId": 7}));

        expect(message, isA<MessageAssistant>().having((row) => row.notice, "notice", const SesoriNotice.unknown()));
      });
    });
  });

  group("Sesori tool detail", () {
    PluginMessagePart toolPart({required String? sesoriTool, required String output}) => PluginMessagePart.tool(
      id: "t1",
      sessionID: "s1",
      messageID: "m1",
      tool: "mcp__sesori_bridge__share_skill",
      state: PluginToolState(
        status: PluginToolStatus.completed,
        title: null,
        shellCommand: null,
        output: output,
        error: null,
        attachments: const [],
      ),
      sesoriTool: sesoriTool,
    );
    SesoriToolDetail? detailOf(MessagePart part) => (part as MessagePartTool).sesoriDetail;
    const detail = SesoriToolDetail.shareSkill(skillId: "deploy", name: "Deploy");

    test("history reads a Sesori tool's detail from the plugin's output", () {
      final part = toolPart(
        sesoriTool: "share_skill",
        output: detail.leading(text: "Shared “Deploy”."),
      );

      expect(detailOf(part.toShared(sessionId: "s1")), detail);
    });

    test("reads the detail of message_agent, watch_pr, file_question_page and create_duty", () {
      const details = {
        "message_agent": SesoriToolDetail.messageAgent(
          agentId: "seo",
          agentName: "SEO",
          preview: "Fix the titles.",
          workItem: SesoriWorkItemRef(id: "w1", name: "Pricing titles"),
          truncated: false,
          messageId: "msg-1",
          text: null,
        ),
        "watch_pr": SesoriToolDetail.watchPr(pr: 3160),
        "file_question_page": SesoriToolDetail.filedQuestionPage(title: "Pick a launch date"),
        "create_duty": SesoriToolDetail.createdDuty(name: "Weekly deps"),
      };

      for (final MapEntry(key: tool, value: detail) in details.entries) {
        final part = toolPart(
          sesoriTool: tool,
          output: detail.leading(text: "Done."),
        );
        expect(detailOf(part.toShared(sessionId: "s1")), detail, reason: tool);
      }
    });

    test("the live path reads it past the output limit", () {
      final long = SesoriToolDetail.messageAgent(
        agentId: "seo",
        agentName: "SEO",
        preview: "a" * 280,
        workItem: null,
        truncated: true,
        messageId: "msg-1",
        text: null,
      );
      final part = toolPart(
        sesoriTool: "message_agent",
        output: long.leading(text: "b" * maxToolOutputLength),
      );

      expect(detailOf(BridgeEventMapper(failureReporter: FakeFailureReporter()).mapMessagePart(part: part)), long);
    });

    test("ignores a detail line in another tool's output, a Sesori tool's too", () {
      final output = detail.leading(text: "Shared “Deploy”.");

      expect(detailOf(toolPart(sesoriTool: null, output: output).toShared(sessionId: "s1")), isNull);
      // read_skill returns a skill's text, which an agent wrote.
      expect(detailOf(toolPart(sesoriTool: "read_skill", output: output).toShared(sessionId: "s1")), isNull);
    });

    test("shows a kind this bridge does not know as unknown", () {
      final part = toolPart(
        sesoriTool: "share_skill",
        output: withSesoriToolDetail(text: "Done", detail: (kind: "fromANewerBridge", payload: {"anything": 1})),
      );

      expect(detailOf(part.toShared(sessionId: "s1")), const SesoriToolDetail.unknown());
    });
  });
}
