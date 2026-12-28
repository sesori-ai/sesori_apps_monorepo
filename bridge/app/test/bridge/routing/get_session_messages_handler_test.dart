import "dart:convert";

import "package:sesori_bridge/src/repositories/models/sesori_message.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/routing/get_session_messages_handler.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/messages/message_tool_group.dart";
import "package:sesori_bridge/src/services/session_prompt_service.dart";
import "package:sesori_bridge/src/services/streaming_text_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "routing_test_helpers.dart";

void main() {
  group("GetSessionMessagesHandler", () {
    late FakeBridgePlugin plugin;
    late TestChatHistory history;
    late GetSessionMessagesHandler handler;
    late _RecordingPrompts prompts;

    setUp(() {
      plugin = FakeBridgePlugin();
      history = createTestChatHistory(
        sessionRepository: _MessageSessionRepository(plugin: plugin),
      );
      handler = GetSessionMessagesHandler(
        chatHistoryService: history.service,
        sessionPromptService: prompts = _RecordingPrompts(),
        streamingTextService: StreamingTextService(),
      );
    });

    tearDown(() => plugin.close());

    test("canHandle POST /session/messages", () {
      expect(handler.canHandle(makeRequest("POST", "/session/messages")), isTrue);
    });

    test("does not handle GET /session/messages", () {
      expect(handler.canHandle(makeRequest("GET", "/session/messages")), isFalse);
    });

    test("does not handle POST /session (wrong path)", () {
      expect(handler.canHandle(makeRequest("GET", "/session")), isFalse);
    });

    test("returns 400 for a non-positive limit", () async {
      for (final limit in const [0, -1]) {
        await expectLater(
          () => handler.handle(
            request: makeRequest("POST", "/session/messages"),
            body: SessionMessagesRequest(sessionId: "session-1", limit: limit, before: null),
          ),
          throwsA(isA<RelayResponse>().having((response) => response.status, "status", 400)),
        );
      }
    });

    test("returns 400 when session id is empty", () async {
      await expectLater(
        () => handler.handle(
          request: makeRequest("POST", "/session/messages"),
          body: const SessionMessagesRequest(sessionId: "", limit: null, before: null),
        ),
        throwsA(isA<RelayResponse>().having((r) => r.status, "status", equals(400))),
      );
    });

    test("uses request body sessionId as the session ID passed to plugin", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/messages"),
        body: const SessionMessagesRequest(sessionId: "session-xyz", limit: null, before: null),
      );
      expect(plugin.lastGetMessagesSessionId, equals("session-xyz"));
    });

    test("reconciles the harness selection when a harness read opens the session", () async {
      for (final (before, storedOnly) in const [(null, false), (1000, false), (null, true)]) {
        await handler.handle(
          request: makeRequest("POST", "/session/messages"),
          body: SessionMessagesRequest(sessionId: "s1", limit: 20, before: before, storedOnly: storedOnly),
        );
      }
      expect(prompts.reconciled, ["s1"]);
    });

    test("answers with the defaults the reconcile published", () async {
      const reconciled = SessionPromptDefaults(
        agent: "build",
        model: AgentModel(providerID: "openai", modelID: "gpt-5", variant: null),
      );
      prompts.result = reconciled;

      final response = await handler.handle(
        request: makeRequest("POST", "/session/messages"),
        body: const SessionMessagesRequest(sessionId: "s1", limit: 20, before: null),
      );

      expect(response.replayedPromptDefaults, reconciled);
    });

    test("returns typed response", () async {
      final response = await handler.handle(
        request: makeRequest("POST", "/session/messages"),
        body: const SessionMessagesRequest(sessionId: "s1", limit: null, before: null),
      );
      expect(response, isA<MessageWithPartsResponse>());
    });

    test("returns empty list when plugin has no messages", () async {
      final response = await handler.handle(
        request: makeRequest("POST", "/session/messages"),
        body: const SessionMessagesRequest(sessionId: "s1", limit: null, before: null),
      );
      expect(response.messages, isEmpty);
    });

    test("returns serialised message list", () async {
      plugin.messagesResult = [
        const PluginMessageWithParts(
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
        const PluginMessageWithParts(
          info: PluginMessage.assistant(
            id: "m2",
            sessionID: "s1",
            agent: "build",
            modelID: "gpt-5",
            providerID: "openai",
            variant: "high",
            sender: PluginMessageSender.agent,
            time: null,
          ),
          parts: [],
        ),
      ];

      final response = await handler.handle(
        request: makeRequest("POST", "/session/messages"),
        body: const SessionMessagesRequest(sessionId: "s1", limit: null, before: null),
      );

      expect(response.messages.length, equals(2));
      expect(
        response.replayedPromptDefaults,
        const SessionPromptDefaults(
          agent: "build",
          model: AgentModel(providerID: "openai", modelID: "gpt-5", variant: "high"),
        ),
      );
    });

    test(
      "serves Sesori's message to an agent whole, with its work item, from a result cut at the output limit",
      () async {
        final text = [
          "Check this fixture: ",
          for (var i = 1; i <= 10; i++) '{"id": $i, "path": "fixtures/record-$i.json", "status": "ok"}',
        ].join("\n");
        const item = SesoriWorkItemRef(
          id: "item-1",
          name: "Review the pricing fixture records and flag each stale entry",
        );
        expect(item.name.runes.length, 60);
        final result = MessageToolGroup.sentResult(
          agentId: "reviewer",
          agentName: "PR Reviewer",
          text: text,
          item: item,
          messageId: "msg-1",
        );
        expect(result.runes.length, greaterThan(maxToolOutputLength));
        final history = createTestChatHistory(
          sessionRepository: _MessageSessionRepository(plugin: plugin),
          sesoriMessages: FakeSesoriMessages(
            byId: {
              "msg-1": SesoriMessage(
                id: "msg-1",
                direction: SesoriMessageDirection.toAgent,
                text: withHandOverLine(text: text, name: item.name, itemId: item.id),
                createdAt: DateTime.utc(2026, 12, 13),
                sentAt: null,
              ),
            },
          ),
        );
        plugin.messagesResult = [
          PluginMessageWithParts(
            info: const PluginMessage.assistant(
              id: "m1",
              sessionID: "s1",
              agent: "build",
              modelID: "gpt-5",
              providerID: "openai",
              variant: null,
              sender: PluginMessageSender.agent,
              time: null,
            ),
            parts: [
              PluginMessagePart.tool(
                id: "t1",
                sessionID: "s1",
                messageID: "m1",
                tool: "mcp__sesori_bridge__message_agent",
                state: PluginToolState(
                  status: PluginToolStatus.completed,
                  title: null,
                  shellCommand: null,
                  output: String.fromCharCodes(result.runes.take(maxToolOutputLength)),
                  error: null,
                  attachments: const [],
                ),
                sesoriTool: "message_agent",
              ),
            ],
          ),
        ];

        final response =
            await GetSessionMessagesHandler(
              chatHistoryService: history.service,
              sessionPromptService: _RecordingPrompts(),
              streamingTextService: StreamingTextService(),
            ).handle(
              request: makeRequest("POST", "/session/messages"),
              body: const SessionMessagesRequest(sessionId: "s1", limit: null, before: null),
            );

        expect(
          response.messages.single.parts.single,
          isA<MessagePartTool>().having(
            (part) => part.sesoriDetail,
            "sesoriDetail",
            isA<SesoriToolDetailMessageAgent>()
                .having((detail) => detail.agentName, "agentName", "PR Reviewer")
                .having((detail) => detail.workItem, "workItem", item)
                .having((detail) => detail.text, "text", text.trim()),
          ),
        );
      },
    );

    test("sends how many user messages precede the page", () async {
      plugin.messagesResult = [
        for (final id in const ["m1", "m2", "m3"])
          PluginMessageWithParts(
            info: PluginMessage.user(
              promptId: null,
              invocation: null,
              id: id,
              sessionID: "s1",
              agent: null,
              time: null,
            ),
            parts: const [],
          ),
      ];

      final response = await handler.handle(
        request: makeRequest("POST", "/session/messages"),
        body: const SessionMessagesRequest(sessionId: "s1", limit: 1, before: null),
      );

      expect(response.messages.single.info.id, "m3");
      expect(response.toJson()["userMessagesBefore"], 2);
    });

    test("serves a shell tool without the title that repeats its command", () async {
      plugin.messagesResult = [
        const PluginMessageWithParts(
          info: PluginMessage.user(
            promptId: null,
            invocation: null,
            id: "m1",
            sessionID: "s1",
            agent: null,
            time: null,
          ),
          parts: [
            PluginMessagePart.tool(
              id: "p1",
              sessionID: "s1",
              messageID: "m1",
              tool: "bash",
              state: PluginToolState(
                status: PluginToolStatus.completed,
                title: "Check the tree",
                shellCommand: "git status",
                output: "clean",
                error: null,
                attachments: [],
              ),
              sesoriTool: null,
            ),
          ],
        ),
      ];

      final response = await handler.handle(
        request: makeRequest("POST", "/session/messages"),
        body: const SessionMessagesRequest(sessionId: "s1", limit: null, before: null),
      );

      // The released alias sets the title to the command, so the page omits it
      // and its wire JSON carries no title key.
      final state = (response.messages.single.parts.single as MessagePartTool).state;
      expect(state.toJson(), {
        "status": "completed",
        "shellCommand": "git status",
        "output": "clean",
        "attachments": <Object>[],
        "form": "full",
      });
    });

    test("keeps default delivery inline and threads explicit stored references", () async {
      plugin.messagesResult = [
        PluginMessageWithParts(
          info: const PluginMessage.user(
            promptId: null,
            invocation: null,
            id: "m1",
            sessionID: "s1",
            agent: null,
            time: null,
          ),
          parts: [
            PluginMessagePart.file(
              id: "p1",
              sessionID: "s1",
              messageID: "m1",
              attachment: PluginMessageAttachment.inlineImage(
                mime: "image/png",
                base64: base64Encode(const [1, 2, 3]),
                filename: "shot.png",
              ),
            ),
          ],
        ),
      ];

      final inlineResponse = await handler.handle(
        request: makeRequest("POST", "/session/messages"),
        body: const SessionMessagesRequest(sessionId: "s1", limit: null, before: null),
      );
      expect(
        (inlineResponse.messages.single.parts.single as MessagePartFile).attachment,
        isA<MessageAttachmentInlineImage>(),
      );

      final response = await handler.handle(
        request: makeRequest("POST", "/session/messages"),
        body: const SessionMessagesRequest(
          sessionId: "s1",
          limit: null,
          before: null,
          attachmentDelivery: MessageAttachmentDelivery.storedReference,
        ),
      );

      expect(
        (response.messages.single.parts.single as MessagePartFile).attachment,
        isA<MessageAttachmentStoredImage>().having((image) => image.bridgeId, "bridgeId", "br_test1234"),
      );
    });

    test("handleInternal returns 502 for upstream incompatibility", () async {
      plugin.throwOnGetMessagesError = PluginApiException(endpoint: "GET /session/s1/message", statusCode: 502);

      final response = await handler.routeForTest(
        makeRequest(
          "POST",
          "/session/messages",
          body: jsonEncode(const SessionMessagesRequest(sessionId: "s1", limit: null, before: null).toJson()),
        ),
      );

      expect(response.status, equals(502));
      expect(response.body, contains("PluginApiException"));
    });
  });
}

class _MessageSessionRepository({required super.plugin}) extends FakeSessionRepository {
  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async => StoredSession(
    id: sessionId,
    backendSessionId: sessionId,
    pluginId: "fake",
    projectId: "project-1",
    parentSessionId: null,
    directory: "/tmp/project-1",
    worktreePath: null,
    branchName: null,
    isDedicated: false,
    archivedAt: null,
    baseBranch: null,
    baseCommit: null,
  );
}

class _RecordingPrompts() implements SessionPromptService {
  final List<String> reconciled = [];
  SessionPromptDefaults? result;

  @override
  Future<SessionPromptDefaults?> reconcileBackendPromptDefaults({required String sessionId}) async {
    reconciled.add(sessionId);
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
