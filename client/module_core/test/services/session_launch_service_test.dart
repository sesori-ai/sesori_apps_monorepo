import "dart:async";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  late MockSessionRepository sessionRepository;
  late SessionLaunchStorage storage;
  late SessionLaunchRepository launchRepository;
  late FakeFeedbackPromptService feedbackPromptService;
  late MockProductAnalyticsService productAnalyticsService;
  late FakeAuthSession authSession;
  late SessionLaunchService service;
  late Completer<ApiResponse<Session>> response;
  late List<SessionLaunchOutcome> outcomes;
  final submission = NewSessionSubmissionSnapshot.text(
    draft: ComposerDraft.typed(text: "Hello"),
    attachments: const [],
  );

  setUpAll(registerAllFallbackValues);

  setUp(() {
    sessionRepository = MockSessionRepository();
    storage = SessionLaunchStorage();
    launchRepository = SessionLaunchRepository(storage: storage);
    feedbackPromptService = FakeFeedbackPromptService();
    productAnalyticsService = stubbedProductAnalyticsService();
    authSession = FakeAuthSession(initialState: const AuthState.initial());
    addTearDown(authSession.dispose);
    service = SessionLaunchService(
      sessionRepository: sessionRepository,
      launchRepository: launchRepository,
      feedbackPromptService: feedbackPromptService,
      productAnalyticsService: productAnalyticsService,
      authSession: authSession,
    );
    response = Completer<ApiResponse<Session>>();
    outcomes = [];
    final subscription = service.outcomes.listen(outcomes.add);
    addTearDown(subscription.cancel);
  });

  /// Records a launch as its composer does, and once the bridge answered hands
  /// its session over, so the follow-ups go out.
  Future<void> launch({String pluginId = "plugin-1"}) async {
    launchRepository.start(
      launchId: "launch-1",
      projectId: "project-1",
      pluginId: pluginId,
      bridgeId: "bridge",
      startedAt: DateTime.utc(2026, 9, 27),
      projectName: null,
      submission: submission,
    );
    service.holdFollowUps(sessionId: "session-1");
    switch (await response.future) {
      case SuccessResponse(data: final session):
        launchRepository.promote(launchId: "launch-1", session: session);
        service.resumeFollowUps(sessionId: session.id);
      case ErrorResponse():
        launchRepository.fail(launchId: "launch-1", reason: RemoteFailureReason.unknown);
    }
  }

  test("signing out drops every launch, so a create that fails afterwards reaches no one", () async {
    var discarded = 0;
    final discards = service.discarded.listen((_) => discarded++);
    addTearDown(discards.cancel);
    final pending = launch();
    service.releaseHandoff(launchId: "launch-1");

    authSession.emit(const AuthState.unauthenticated());
    await Future<void>.delayed(Duration.zero);
    expect(service.launches.value, isEmpty, reason: "no launching row outlives the account");
    expect(discarded, 1, reason: "the shell drops an alert it has not shown yet or still shows");

    response.complete(ApiResponse.error(ApiError.generic()));
    await pending;
    await Future<void>.delayed(Duration.zero);
    expect(outcomes, isEmpty, reason: "the old project's name never reaches the login screen or the next account");
  });

  group("follow-ups", () {
    late List<String> sentPromptIds;
    late List<ApiResponse<void>> sendResponses;

    QueuedSessionSubmission followUp({required String promptId}) => QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: promptId,
      text: "and then $promptId",
      inputMode: ComposerInputMode.typed,
      attachments: const [],
      agent: null,
      agentModel: null,
      fastMode: false,
    );

    setUp(() {
      sentPromptIds = [];
      sendResponses = [];
      when(
        () => sessionRepository.sendMessage(
          sessionId: "session-1",
          promptId: any(named: "promptId"),
          text: any(named: "text"),
          attachments: any(named: "attachments"),
          agent: any(named: "agent"),
          model: any(named: "model"),
          variant: any(named: "variant"),
          fastMode: any(named: "fastMode"),
          command: any(named: "command"),
          commandSource: any(named: "commandSource"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((invocation) async {
        sentPromptIds.add(invocation.namedArguments[#promptId] as String);
        return sendResponses.isEmpty ? ApiResponse.success(null) : sendResponses.removeAt(0);
      });
    });

    Future<void> launchWithFollowUps({String pluginId = "plugin-1"}) async {
      final pending = launch(pluginId: pluginId);
      service.addFollowUp(
        launchId: "launch-1",
        submission: followUp(promptId: "prm_a"),
      );
      service.addFollowUp(
        launchId: "launch-1",
        submission: followUp(promptId: "prm_b"),
      );
      // The composer closes before the bridge answers; nothing watches.
      service.releaseHandoff(launchId: "launch-1");
      expect(sentPromptIds, isEmpty, reason: "follow-ups wait for the session");
      response.complete(ApiResponse.success(testSession(id: "session-1")));
      await pending;
      await Future<void>.delayed(Duration.zero);
    }

    test("are delivered in press order once the session exists, with no screen open", () async {
      await launchWithFollowUps();

      expect(sentPromptIds, ["prm_a", "prm_b"]);
      expect(storage.readAll(), isEmpty);
      expect(feedbackPromptService.failedSessions, isEmpty);
      verify(
        () => productAnalyticsService.logEvent(
          event: const ProductAnalyticsEvent.sessionMessageSent(
            submission: AnalyticsSubmission.text(inputMode: AnalyticsInputMode.typed),
            harness: AnalyticsHarness.other,
          ),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).called(2);
    });

    test("every follow-up reports the launch's harness", () async {
      await launchWithFollowUps(pluginId: Harness.codex.name);

      verify(
        () => productAnalyticsService.logEvent(
          event: const ProductAnalyticsEvent.sessionMessageSent(
            submission: AnalyticsSubmission.text(inputMode: AnalyticsInputMode.typed),
            harness: AnalyticsHarness.codex,
          ),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).called(2);
    });

    test("a follow-up with files reports them once it is accepted, not when it fails", () async {
      sendResponses.add(ApiResponse.error(ApiError.generic()));
      final pending = launch();
      service.addFollowUp(
        launchId: "launch-1",
        submission: QueuedSessionSubmission.text(
          missingAttachmentCount: 0,
          promptId: "prm_a",
          text: "and then this",
          inputMode: ComposerInputMode.typed,
          attachments: [
            ComposerFileAttachment(bytes: Uint8List(1), filename: "notes.pdf", source: ComposerAttachmentSource.picker),
          ],
          agent: null,
          agentModel: null,
          fastMode: false,
        ),
      );
      response.complete(ApiResponse.success(testSession(id: "session-1")));
      await pending;
      await Future<void>.delayed(Duration.zero);

      verifyNever(
        () => productAnalyticsService.logEvent(
          event: any(named: "event", that: isA<PromptFilesSentEvent>()),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      );

      service.retryFollowUp(promptId: "prm_a");
      await Future<void>.delayed(Duration.zero);

      expect(sentPromptIds, ["prm_a", "prm_a"]);
      verifyInOrder([
        () => productAnalyticsService.logEvent(
          event: const ProductAnalyticsEvent.sessionMessageSent(
            submission: AnalyticsSubmission.text(inputMode: AnalyticsInputMode.typed),
            harness: AnalyticsHarness.other,
          ),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
        () => productAnalyticsService.logEvent(
          event: const ProductAnalyticsEvent.promptFilesSent(
            fileCount: AnalyticsFileCountBucket.one,
            source: AnalyticsFileSource.picker,
          ),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ]);
    });

    test("a dictated follow-up reaches the bridge marked", () async {
      final pending = launch();
      service.addFollowUp(
        launchId: "launch-1",
        submission: const QueuedSessionSubmission.text(
          missingAttachmentCount: 0,
          promptId: "prm_a",
          text: "and then this",
          inputMode: ComposerInputMode.voiceAssisted,
          attachments: [],
          agent: null,
          agentModel: null,
          fastMode: false,
        ),
      );
      response.complete(ApiResponse.success(testSession(id: "session-1")));
      await pending;
      await Future<void>.delayed(Duration.zero);

      verify(
        () => sessionRepository.sendMessage(
          sessionId: "session-1",
          promptId: "prm_a",
          text: wrapDictatedText(text: "and then this"),
          attachments: const [],
          agent: null,
          model: null,
          variant: null,
          fastMode: false,
          command: null,
          commandSource: null,
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("a failure is kept and logged with the original error, holds the rest, and retries unchanged", () async {
      final records = <LogRecord>[];
      setLogSink(sink: _RecordingSink(records: records));
      addTearDown(() => setLogSink(sink: const StdoutLogSink()));
      sendResponses.add(ApiResponse.error(ApiError.generic()));

      await launchWithFollowUps();

      expect(sentPromptIds, ["prm_a"]);
      expect(storage.read(launchId: "launch-1")?.followUps.first, isA<FailedLaunchFollowUp>());
      expect(records.single.message, "Failed to send follow-up prm_a of launch launch-1 to session session-1");
      expect(records.single.diagnosticError, isNotNull);
      expect(feedbackPromptService.failedSessions, ["session-1"]);

      service.retryFollowUp(promptId: "prm_a");
      await Future<void>.delayed(Duration.zero);

      expect(sentPromptIds, ["prm_a", "prm_a", "prm_b"]);
      expect(storage.readAll(), isEmpty);
    });

    test("a follow-up and its retry are for the computer the chat is made on", () async {
      sendResponses.add(ApiResponse.error(ApiError.generic()));
      await launchWithFollowUps();
      service.retryFollowUp(promptId: "prm_a");
      await pumpEventQueue();

      final computers = verify(
        () => sessionRepository.sendMessage(
          sessionId: "session-1",
          promptId: "prm_a",
          text: any(named: "text"),
          attachments: any(named: "attachments"),
          agent: any(named: "agent"),
          model: any(named: "model"),
          variant: any(named: "variant"),
          fastMode: any(named: "fastMode"),
          command: any(named: "command"),
          commandSource: any(named: "commandSource"),
          computer: captureAny(named: "computer"),
        ),
      ).captured;
      expect(computers, hasLength(2));
      expect(computers, everyElement(isA<OnlyComputer>().having((it) => it.bridgeId, "bridgeId", "bridge")));
    });

    test("cancelling a failed follow-up lets the next one go", () async {
      sendResponses.add(ApiResponse.error(ApiError.generic()));
      await launchWithFollowUps();

      service.cancelFollowUp(promptId: "prm_a");
      await Future<void>.delayed(Duration.zero);

      expect(sentPromptIds, ["prm_a", "prm_b"]);
      expect(storage.readAll(), isEmpty);
    });

    test("a follow-up the bridge settled while its send was in flight neither fails nor holds the rest", () async {
      when(
        () => sessionRepository.sendMessage(
          sessionId: "session-1",
          promptId: any(named: "promptId"),
          text: any(named: "text"),
          attachments: any(named: "attachments"),
          agent: any(named: "agent"),
          model: any(named: "model"),
          variant: any(named: "variant"),
          fastMode: any(named: "fastMode"),
          command: any(named: "command"),
          commandSource: any(named: "commandSource"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((invocation) async {
        final promptId = invocation.namedArguments[#promptId] as String;
        sentPromptIds.add(promptId);
        if (promptId != "prm_a") return ApiResponse.success(null);
        // The bridge runs it and says so before the request itself errors.
        service.settleFollowUp(promptId: promptId);
        return ApiResponse.error(ApiError.generic());
      });

      await launchWithFollowUps();

      expect(sentPromptIds, ["prm_a", "prm_b"]);
      expect(storage.readAll(), isEmpty);
      expect(feedbackPromptService.failedSessions, isEmpty);
    });
  });
}

class _RecordingSink({required final List<LogRecord> records}) implements LogSink {
  @override
  void write({required LogRecord record}) => records.add(record);

  @override
  Future<void> flush() => Future<void>.value();
}
