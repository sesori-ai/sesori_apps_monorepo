import "dart:async";
import "dart:convert";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/session_api.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_attachment.dart";
import "package:sesori_dart_core/src/foundation/models/session_options/session_options_request_mode.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  setUpAll(() => registerFallbackValue(Duration.zero));

  late MockRelayHttpApiClient client;
  late SessionApi api;

  setUp(() {
    client = MockRelayHttpApiClient();
    api = SessionApi(client: client);
  });

  group("SessionApi", () {
    void stubAbortError(NonSuccessCodeError error) {
      when(
        () => client.post<SessionAbortResponse>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(error));
    }

    const options = SessionOptionsResponse(
      agents: Agents(agents: <AgentInfo>[]),
      providers: ProviderListResponse(items: <ProviderInfo>[], connectedOnly: false),
      commands: CommandListResponse(items: <CommandInfo>[]),
      lastUsedPromptDefaults: null,
      lastUsedAccountId: null,
    );

    test("loadSessionOptions omits the query for dynamic loading", () async {
      when(
        () => client.post<SessionOptionsResponse>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          queryParameters: any(named: "queryParameters"),
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((invocation) async {
        final parser = invocation.namedArguments[#fromJson] as SessionOptionsResponse Function(Map<String, dynamic>);
        return ApiResponse.success(parser(options.toJson()));
      });

      final response = await api.loadSessionOptions(
        projectId: "project-1",
        pluginId: "plugin-1",
        mode: SessionOptionsRequestMode.dynamic,
      );

      expect((response as SuccessResponse<SessionOptionsResponse>).data, options);
      verify(
        () => client.post<SessionOptionsResponse>(
          "/session/options",
          fromJson: any(named: "fromJson"),
          body: const PluginProjectIdRequest(projectId: "project-1", pluginId: "plugin-1"),
          queryParameters: null,
          // Discovery can outlast an ordinary request, so this must exceed the
          // bridge's own deadline rather than abandon a healthy slow catalog.
          timeout: const Duration(minutes: 2),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("loadSessionOptions sends refresh=true only for an explicit refresh", () async {
      when(
        () => client.post<SessionOptionsResponse>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          queryParameters: any(named: "queryParameters"),
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(options));

      await api.loadSessionOptions(
        projectId: "project-1",
        pluginId: "plugin-1",
        mode: SessionOptionsRequestMode.forceRefresh,
      );

      verify(
        () => client.post<SessionOptionsResponse>(
          "/session/options",
          fromJson: any(named: "fromJson"),
          body: const PluginProjectIdRequest(projectId: "project-1", pluginId: "plugin-1"),
          queryParameters: const {"refresh": "true"},
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("loadSessionOptions sends refresh=false for cache-only loading", () async {
      when(
        () => client.post<SessionOptionsResponse>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          queryParameters: any(named: "queryParameters"),
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(options));

      await api.loadSessionOptions(
        projectId: "project-1",
        pluginId: "plugin-1",
        mode: SessionOptionsRequestMode.cacheOnly,
      );

      verify(
        () => client.post<SessionOptionsResponse>(
          "/session/options",
          fromJson: any(named: "fromJson"),
          body: const PluginProjectIdRequest(projectId: "project-1", pluginId: "plugin-1"),
          queryParameters: const {"refresh": "false"},
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("createSessionWithMessage builds a request body with null variant when omitted", () async {
      const session = Session(
        approvalOverride: null,
        autoContinuation: null,
        branchName: null,
        id: "session-1",
        pluginId: "plugin-1",
        projectID: "project-1",
        directory: "/tmp/project-1",
        parentID: null,
        title: "Session",
        time: SessionTime(created: 1, updated: 1, archived: null),
        promptDefaults: null,
        lastUserActivityAt: null,
        pinOrder: null,
        scheduledTask: null,
        interruption: null,
        forkedFrom: null,
        accountId: null,
      );

      when(
        () => client.post<Session>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(session));

      await api.createSessionWithMessage(
        attachments: const [],
        projectId: "project-1",
        pluginId: "plugin-1",
        text: "hello",
        agent: "build",
        model: const PromptModel(providerID: "openai", modelID: "gpt-5.4"),
        variant: null,
        fastMode: false,
        command: "review",
        dedicatedWorktree: true,
        commandSource: CommandSource.skill,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      final verification = verify(
        () => client.post<Session>(
          "/session/create",
          fromJson: any(named: "fromJson"),
          body: captureAny(named: "body"),
          // Creation can start a cold harness, so it outlasts an ordinary request.
          timeout: const Duration(seconds: 180),
          computer: any(named: "computer"),
        ),
      )..called(1);
      final request = verification.captured.single as CreateSessionRequest;
      expect(request.variant, isNull);
      expect(request.pluginId, "plugin-1");
      expect(request.commandSource, CommandSource.skill);
    });

    test("attachment create yields before preserving exact generated request JSON", () async {
      const session = Session(
        approvalOverride: null,
        autoContinuation: null,
        branchName: null,
        id: "session-1",
        pluginId: "plugin-1",
        projectID: "project-1",
        directory: "/tmp/project-1",
        parentID: null,
        title: "Session",
        time: SessionTime(created: 1, updated: 1, archived: null),
        promptDefaults: null,
        lastUserActivityAt: null,
        pinOrder: null,
        scheduledTask: null,
        interruption: null,
        forkedFrom: null,
        accountId: null,
      );
      var priorEventLoopTurnRan = false;
      unawaited(
        Future<void>.delayed(Duration.zero, () {
          priorEventLoopTurnRan = true;
        }),
      );
      when(
        () => client.post<Session>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        expect(priorEventLoopTurnRan, isTrue);
        return ApiResponse.success(session);
      });
      final attachment = ComposerImageAttachment(
        mime: "image/png",
        bytes: Uint8List.fromList(List<int>.generate(19, (index) => index)),
        filename: 'screen"shot.png',
      );
      final expected = CreateSessionRequest(
        commandSource: null,
        projectId: "project-1",
        pluginId: "plugin-1",
        parts: [
          const PromptPart.text(text: "hello"),
          PromptPart.fileData(
            mime: attachment.mime,
            base64: base64Encode(attachment.bytes),
            filename: attachment.filename,
          ),
        ],
        agent: "build",
        model: const PromptModel(providerID: "openai", modelID: "gpt-5.4"),
        variant: null,
        command: null,
        dedicatedWorktree: true,
        accountId: null,
      );

      await api.createSessionWithMessage(
        projectId: "project-1",
        pluginId: "plugin-1",
        text: "hello",
        attachments: [attachment],
        agent: "build",
        model: const PromptModel(providerID: "openai", modelID: "gpt-5.4"),
        variant: null,
        fastMode: false,
        command: null,
        dedicatedWorktree: true,
        commandSource: null,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      final verification = verify(
        () => client.post<Session>(
          "/session/create",
          fromJson: any(named: "fromJson"),
          body: captureAny(named: "body"),
          // Creation can start a cold harness, so it outlasts an ordinary request.
          timeout: const Duration(seconds: 180),
          computer: any(named: "computer"),
        ),
      )..called(1);
      expect(verification.captured.single, jsonEncode(expected.toJson()));
    });

    test("attachment create omits a null filename and matches generated request JSON exactly", () async {
      const session = Session(
        approvalOverride: null,
        autoContinuation: null,
        branchName: null,
        id: "session-1",
        pluginId: "plugin-1",
        projectID: "project-1",
        directory: "/tmp/project-1",
        parentID: null,
        title: "Session",
        time: SessionTime(created: 1, updated: 1, archived: null),
        promptDefaults: null,
        lastUserActivityAt: null,
        pinOrder: null,
        scheduledTask: null,
        interruption: null,
        forkedFrom: null,
        accountId: null,
      );
      when(
        () => client.post<Session>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(session));
      final attachment = ComposerImageAttachment(
        mime: "image/png",
        bytes: Uint8List.fromList(const [1, 2, 3]),
        filename: null,
      );
      final expected = CreateSessionRequest(
        commandSource: null,
        projectId: "project-1",
        pluginId: "plugin-1",
        parts: [
          PromptPart.fileData(
            mime: attachment.mime,
            base64: base64Encode(attachment.bytes),
            filename: null,
          ),
        ],
        agent: null,
        model: null,
        variant: null,
        command: null,
        dedicatedWorktree: false,
        accountId: null,
      );

      await api.createSessionWithMessage(
        projectId: "project-1",
        pluginId: "plugin-1",
        text: "",
        attachments: [attachment],
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
        command: null,
        dedicatedWorktree: false,
        commandSource: null,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      final verification = verify(
        () => client.post<Session>(
          "/session/create",
          fromJson: any(named: "fromJson"),
          body: captureAny(named: "body"),
          // Creation can start a cold harness, so it outlasts an ordinary request.
          timeout: const Duration(seconds: 180),
          computer: any(named: "computer"),
        ),
      )..called(1);
      final body = verification.captured.single as String;
      expect(body, jsonEncode(expected.toJson()));
      expect(body, isNot(contains('"filename"')));
    });

    test("sendMessage builds a request body with null variant when omitted", () async {
      when(
        () => client.post<void>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse<void>.success(null));

      await api.sendMessage(
        promptId: "prompt-1",
        attachments: const [],
        sessionId: "session-1",
        text: "hello",
        agent: "build",
        model: const PromptModel(providerID: "openai", modelID: "gpt-5.4"),
        variant: null,
        fastMode: false,
        command: "review",
        commandSource: null,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      final verification = verify(
        () => client.post<void>(
          "/session/prompt_async",
          fromJson: any(named: "fromJson"),
          body: captureAny(named: "body"),
          computer: any(named: "computer"),
        ),
      )..called(1);
      final request = verification.captured.single as SendPromptRequest;
      expect(request.variant, isNull);
    });

    test("sendMessage appends attachments as inline file_data parts after the text part", () async {
      when(
        () => client.post<void>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse<void>.success(null));

      final attachment = ComposerImageAttachment(
        mime: "image/png",
        bytes: Uint8List.fromList(const [1, 2, 3]),
        filename: "screenshot.png",
      );
      await api.sendMessage(
        promptId: "prompt-1",
        sessionId: "session-1",
        text: "look at this",
        attachments: [attachment],
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
        command: null,
        commandSource: null,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      final verification = verify(
        () => client.post<void>(
          "/session/prompt_async",
          fromJson: any(named: "fromJson"),
          body: captureAny(named: "body"),
          computer: any(named: "computer"),
        ),
      )..called(1);
      final request = verification.captured.single as SendPromptRequest;
      expect(request.parts, [
        const PromptPart.text(text: "look at this"),
        PromptPart.fileData(
          mime: "image/png",
          base64: base64Encode(const [1, 2, 3]),
          filename: "screenshot.png",
        ),
      ]);
    });

    test("an attachment-only prompt omits the empty text part", () async {
      when(
        () => client.post<void>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse<void>.success(null));

      await api.sendMessage(
        promptId: "prompt-1",
        sessionId: "session-1",
        text: "",
        attachments: [
          ComposerImageAttachment(
            mime: "image/jpeg",
            bytes: Uint8List.fromList(const [7]),
            filename: null,
          ),
        ],
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
        command: null,
        commandSource: null,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      final verification = verify(
        () => client.post<void>(
          "/session/prompt_async",
          fromJson: any(named: "fromJson"),
          body: captureAny(named: "body"),
          computer: any(named: "computer"),
        ),
      )..called(1);
      final request = verification.captured.single as SendPromptRequest;
      expect(request.parts, [
        PromptPart.fileData(mime: "image/jpeg", base64: base64Encode(const [7]), filename: null),
      ]);
    });

    test("sendMessage sends a staged file as application/octet-stream, whatever its bytes are", () async {
      when(
        () => client.post<void>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse<void>.success(null));

      await api.sendMessage(
        promptId: "prompt-1",
        sessionId: "session-1",
        text: "read this",
        attachments: [
          // An image staged as a file for a harness that takes no images.
          ComposerFileAttachment(
            source: ComposerAttachmentSource.picker,
            bytes: Uint8List.fromList(const [1, 2]),
            filename: "shot.png",
          ),
        ],
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
        command: null,
        commandSource: null,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      final verification = verify(
        () => client.post<void>(
          "/session/prompt_async",
          fromJson: any(named: "fromJson"),
          body: captureAny(named: "body"),
          computer: any(named: "computer"),
        ),
      )..called(1);
      final request = verification.captured.single as SendPromptRequest;
      expect(request.parts, [
        const PromptPart.text(text: "read this"),
        PromptPart.fileData(
          mime: "application/octet-stream",
          base64: base64Encode(const [1, 2]),
          filename: "shot.png",
        ),
      ]);
    });

    test("sendMessage sends a file the bridge holds by its path, without its bytes", () async {
      when(
        () => client.post<void>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse<void>.success(null));

      await api.sendMessage(
        promptId: "prompt-1",
        sessionId: "session-1",
        text: "again",
        attachments: const [
          ComposerHostFileAttachment(path: "/uploads/ses_1/2026-11-01-abc/notes.txt", filename: "notes.txt"),
        ],
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
        command: null,
        commandSource: null,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      final verification = verify(
        () => client.post<void>(
          "/session/prompt_async",
          fromJson: any(named: "fromJson"),
          body: captureAny(named: "body"),
          computer: any(named: "computer"),
        ),
      )..called(1);
      final request = verification.captured.single as SendPromptRequest;
      expect(request.parts, const [
        PromptPart.text(text: "again"),
        PromptPart.filePath(
          mime: "application/octet-stream",
          path: "/uploads/ses_1/2026-11-01-abc/notes.txt",
          filename: "notes.txt",
        ),
      ]);
    });

    test("attachment create sends a staged file as application/octet-stream", () async {
      when(
        () => client.post<Session>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          const Session(
            approvalOverride: null,
            autoContinuation: null,
            branchName: null,
            id: "session-1",
            pluginId: "plugin-1",
            projectID: "project-1",
            directory: "/tmp/project-1",
            parentID: null,
            title: "Session",
            time: SessionTime(created: 1, updated: 1, archived: null),
            promptDefaults: null,
            lastUserActivityAt: null,
            pinOrder: null,
            scheduledTask: null,
            interruption: null,
            forkedFrom: null,
            accountId: null,
          ),
        ),
      );

      await api.createSessionWithMessage(
        projectId: "project-1",
        pluginId: "plugin-1",
        text: "",
        attachments: [
          ComposerFileAttachment(
            source: ComposerAttachmentSource.picker,
            bytes: Uint8List.fromList(const [4, 5, 6]),
            filename: "report.pdf",
          ),
        ],
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
        command: null,
        dedicatedWorktree: false,
        commandSource: null,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      final verification = verify(
        () => client.post<Session>(
          "/session/create",
          fromJson: any(named: "fromJson"),
          body: captureAny(named: "body"),
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      )..called(1);
      final body = jsonDecode(verification.captured.single as String) as Map<String, dynamic>;
      expect(body["parts"], [
        {
          "mime": "application/octet-stream",
          "base64": base64Encode(const [4, 5, 6]),
          "filename": "report.pdf",
          "type": "file_data",
        },
      ]);
    });

    test("listCommands posts the project request body", () async {
      when(
        () => client.post<CommandListResponse>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])));

      await api.listCommands(projectId: "project-1", pluginId: "plugin-1");

      verify(
        () => client.post<CommandListResponse>(
          "/command",
          fromJson: any(named: "fromJson"),
          body: const PluginProjectIdRequest(projectId: "project-1", pluginId: "plugin-1"),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("getAttachment posts a typed rendition request with the attachment timeout", () async {
      const expected = SessionAttachmentResponse(mime: "image/png", base64: "AQID", byteLength: 3);
      when(
        () => client.postWithTimeout<SessionAttachmentResponse>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((invocation) async {
        final parser =
            invocation.namedArguments[#fromJson]
                as SessionAttachmentResponse Function(
                  Map<String, dynamic>,
                );
        return ApiResponse.success(parser(expected.toJson()));
      });

      final response = await api.getAttachment(
        sessionId: "session-1",
        attachmentId: "attachment-1",
        rendition: SessionAttachmentRendition.thumbnail,
      );

      expect((response as SuccessResponse<SessionAttachmentResponse>).data, expected);
      verify(
        () => client.postWithTimeout<SessionAttachmentResponse>(
          "/session/attachment",
          fromJson: any(named: "fromJson"),
          body: const SessionAttachmentRequest(
            sessionId: "session-1",
            attachmentId: "attachment-1",
            rendition: SessionAttachmentRendition.thumbnail,
          ),
          timeout: const Duration(minutes: 2),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("getMessages requests stored attachment references", () async {
      when(
        () => client.post<MessageWithPartsResponse>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          const MessageWithPartsResponse(
            messages: <MessageWithParts>[],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        ),
      );

      await api.getMessages(
        sessionId: "session-1",
        limit: 50,
        before: 100,
        storedOnly: false,
      );

      final verification = verify(
        () => client.post<MessageWithPartsResponse>(
          "/session/messages",
          fromJson: any(named: "fromJson"),
          body: captureAny(named: "body"),
          computer: any(named: "computer"),
        ),
      )..called(1);
      final request = verification.captured.single as SessionMessagesRequest;
      expect(request.toJson()["attachmentDelivery"], "storedReference");
      expect(request.toJson()["toolOutputDelivery"], "onExpand");
    });

    test("getToolOutput posts the stored part's identity", () async {
      when(
        () => client.post<SessionToolOutputResponse>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const SessionToolOutputResponse(output: "clean", error: null)));

      final response = await api.getToolOutput(sessionId: "session-1", messageId: "message-1", partId: "part-1");

      expect(response, isA<SuccessResponse<SessionToolOutputResponse>>());
      final verification = verify(
        () => client.post<SessionToolOutputResponse>(
          "/session/tool-output",
          fromJson: any(named: "fromJson"),
          body: captureAny(named: "body"),
          computer: any(named: "computer"),
        ),
      )..called(1);
      expect(
        (verification.captured.single as SessionToolOutputRequest).toJson(),
        {"sessionId": "session-1", "messageId": "message-1", "partId": "part-1"},
      );
    });

    test("abort trusts recognized not-performed kind with a future reason", () async {
      final transportError = NonSuccessCodeError(
        errorCode: 409,
        rawErrorString: jsonEncode(const <String, Object?>{"kind": "notPerformed", "reason": "future"}),
      );
      stubAbortError(transportError);

      await expectLater(
        api.abortSession(sessionId: "session-1", subAgents: SessionAbortSubAgentPolicy.confirm),
        throwsA(
          isA<SessionAbortApiNotAcceptedException>()
              .having((error) => error.innerError, "cause", same(transportError))
              .having((error) => error.refusal.reason, "reason", SessionAbortRefusalReason.unknownEnumValue),
        ),
      );
    });

    test("abort leaves malformed, missing, and unknown-kind 409s ambiguous", () async {
      for (final body in [
        "not-json",
        jsonEncode(const <String, Object?>{"kind": "notPerformed"}),
        jsonEncode(const {"kind": "future", "reason": "residentWorkCompletionUnknown"}),
        jsonEncode(const {"kind": "future", "reason": "future", "runningSubAgentCount": 1, "mainAgentRunning": true}),
      ]) {
        final transportError = NonSuccessCodeError(errorCode: 409, rawErrorString: body);
        stubAbortError(transportError);

        final result = await api.abortSession(
          sessionId: "session-1",
          subAgents: SessionAbortSubAgentPolicy.confirm,
        );
        expect((result as ErrorResponse<SessionAbortResponse>).error, same(transportError));
      }
    });
  });
}
