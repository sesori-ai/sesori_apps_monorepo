import "dart:async";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/testing/test_helpers.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  late InMemoryStringPersister persister;
  late FakeAuthSession authSession;
  late MockConnectionService connectionService;
  late StreamController<SseEvent> events;

  /// The repository as a fresh app start sees it, over the same stored values.
  Future<ComposerDraftRepository> launch({required PersisterRepository persister}) async {
    connectionService = MockConnectionService();
    when(() => connectionService.events).thenAnswer((_) => events.stream);
    final repository = ComposerDraftRepository(
      storage: ComposerDraftStorage(persister: persister),
      queuedMessages: QueuedMessageStorage(persister: persister),
      authSession: authSession,
      connectionService: connectionService,
    );
    addTearDown(repository.dispose);
    await repository.load();
    return repository;
  }

  setUp(() {
    persister = InMemoryStringPersister();
    authSession = FakeAuthSession(initialState: const AuthState.initial());
    events = StreamController<SseEvent>.broadcast();
    addTearDown(events.close);
  });

  test("a prompt the bridge lists becomes a message of the app's own", () async {
    final repository = await launch(persister: persister);
    final image = ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null);
    QueuedSessionSubmission own({required String text, required String? command}) => repository.bridgePromptSubmission(
      prompt: QueuedSessionPrompt(
        id: "prm_1",
        text: text,
        command: command,
        commandSource: null,
        attachmentCount: 2,
        createdAt: 100,
        dispatchState: QueuedPromptDispatchState.queued,
        handoff: null,
      ),
      attachments: [image],
      agent: "build",
      agentModel: null,
      fastMode: true,
    );

    final dictated = own(text: wrapDictatedText(text: "hello"), command: null);
    expect(dictated.promptId, "prm_1");
    expect(dictated.text, "hello");
    expect(dictated.inputMode, ComposerInputMode.voiceAssisted);
    expect(dictated.attachments, [image]);
    expect(dictated.missingAttachmentCount, 1);
    expect((dictated.agent, dictated.fastMode), ("build", true));
    expect(own(text: "now", command: "compact").plainText, "/compact now");
  });

  test("files of a chat the session's end closed stay counted until its next composer takes them", () async {
    final repository = await launch(persister: persister);
    authSession.emit(const AuthState.unauthenticated(sessionEnded: true));
    await pumpEventQueue();

    repository.keepIfSessionEnded(
      sessionId: "session",
      draft: null,
      attachments: [
        ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null),
        const ComposerHostFileAttachment(path: "/project/notes.txt", filename: "notes.txt"),
      ],
    );
    expect(repository.unsentFileCount, 1);

    repository.takeAttachments(sessionId: "session");
    expect(repository.unsentFileCount, 0);
  });

  test("a screen that closes leaves the files of the same session's next one counted", () async {
    final repository = await launch(persister: persister);
    final (earlier, next) = (OpenChatKey(), OpenChatKey());
    repository
      ..setUnsentFiles(chatKey: earlier, count: 2)
      ..setUnsentFiles(chatKey: next, count: 1)
      ..setUnsentFiles(chatKey: next, count: 3);
    expect(repository.unsentFileCount, 5);

    repository.forgetUnsentFiles(chatKey: earlier);
    expect(repository.unsentFileCount, 3);
  });

  test("a message kept again keeps when it was first sent", () async {
    final repository = await launch(persister: persister);
    for (final minute in [1, 9]) {
      final at = DateTime(2026, 1, 1, 0, minute);
      await repository.keepOwed(
        sessionId: "session",
        messages: [
          RestoredSubmission(
            submission: _spoken,
            queuedAt: at,
            delivery: AcceptedDelivery(sentAt: at, removalUnclear: true),
          ),
        ],
      );
    }
    expect(repository.readQueued(sessionId: "session").single.firstSentAt, DateTime(2026, 1, 1, 0, 1));
  });

  test("a stored accepted message without a send time never sends by itself", () async {
    final writer = QueuedMessageStorage(persister: persister);
    await writer.load();
    await writer.write(
      sessionId: "session",
      messages: [
        const StoredQueuedMessage(
          promptId: "prm_1",
          text: "hello",
          dictated: false,
          command: null,
          commandSource: null,
          agent: null,
          agentModel: null,
          fastMode: false,
          attachmentCount: 0,
          queuedAt: 1000,
          firstSentAt: null,
          accepted: true,
        ),
      ],
    );

    final repository = await launch(persister: persister);
    final restored = repository.readQueued(sessionId: "session").single;
    expect(restored.firstSentAt, DateTime.fromMillisecondsSinceEpoch(1000));
    expect(restored.sendsByItself(now: DateTime.fromMillisecondsSinceEpoch(2000)), isFalse);
  });

  test("a relaunch restores each session's own words with their mixed attribution", () async {
    final draft = ComposerDraft(
      text: "typed voice",
      voiceSpans: [VoiceOriginSpan(start: 6, end: 11)],
    );
    final repository = await launch(persister: persister);
    await repository.saveForSession(sessionId: "session", draft: draft);
    await repository.saveForSession(
      sessionId: "other",
      draft: ComposerDraft.typed(text: "else"),
    );
    expect(repository.readForSession(sessionId: "session"), draft);
    await pumpEventQueue();

    final relaunched = await launch(persister: persister);
    expect(relaunched.readForSession(sessionId: "session"), draft);
    expect(relaunched.readForSession(sessionId: "other").text, "else");
    expect(relaunched.readForSession(sessionId: "third").text, isEmpty);
  });

  group("unsent picks of a question", () {
    const picks = [
      QuestionDraft(selectedLabels: {"Blue"}, customText: "", customSelected: false, isDeclined: false),
    ];

    SesoriQuestionAsked asked({String sessionId = "ses-1", String text = "Which colour?"}) => SesoriQuestionAsked(
      id: "br-1",
      sessionID: sessionId,
      displaySessionId: null,
      questions: [
        QuestionInfo(question: text, header: "Pick", multiple: false, custom: false, options: const []),
      ],
    );

    AuthState account({required String id}) => AuthState.authenticated(
      user: AuthUser(
        id: id,
        provider: AuthProvider.github,
        providerUserId: id,
        providerUsername: null,
        email: null,
      ),
    );

    late ComposerDraftRepository repository;

    void target({required String bridgeId}) => when(() => connectionService.currentStatus).thenReturn(
      ConnectionReconnecting(
        config: ServerConnectionConfig(relayUrl: "relay", authToken: null, bridgeId: bridgeId),
      ),
    );

    List<QuestionDraft>? read({required SesoriQuestionAsked question}) =>
        repository.readQuestion(key: repository.questionKey(question: question));

    setUp(() async {
      repository = await launch(persister: persister);
      authSession.emit(account(id: "a"));
      target(bridgeId: "studio");
      repository.keepQuestion(
        key: repository.questionKey(question: asked()),
        drafts: picks,
      );
    });

    test("come back for the same question, also when it shows in another chat", () {
      expect(read(question: asked()), picks);
      expect(read(question: asked().copyWith(displaySessionId: "ses-parent")), picks);
    });

    test("go once it settles", () {
      repository.clearQuestion(key: repository.questionKey(question: asked()));
      expect(read(question: asked()), isNull);
    });

    test("never reach a question of another computer under the same id", () {
      target(bridgeId: "laptop");
      expect(read(question: asked()), isNull);
    });

    test("never reach a question of another session under the same id", () {
      expect(read(question: asked(sessionId: "ses-2")), isNull);
    });

    test("never reach another question the same session asks under the same id after a bridge restart", () {
      expect(read(question: asked(text: "Which size?")), isNull);
    });

    test("never reach another account, and a sheet closing after its sign-out keeps nothing", () async {
      final key = repository.questionKey(question: asked());
      authSession.emit(const AuthState.unauthenticated());
      await pumpEventQueue();
      repository.keepQuestion(key: key, drafts: picks);
      authSession.emit(account(id: "b"));
      expect(read(question: asked()), isNull);
      authSession.emit(account(id: "a"));
      expect(read(question: asked()), isNull);
    });
  });

  test("whitespace-only save clears the stored draft and attribution", () async {
    final repository = await launch(persister: persister);
    await repository.saveForSession(
      sessionId: "session",
      draft: ComposerDraft(
        text: "voice",
        voiceSpans: [VoiceOriginSpan(start: 0, end: 5)],
      ),
    );

    await repository.saveForSession(
      sessionId: "session",
      draft: ComposerDraft.typed(text: "  \n"),
    );

    expect(repository.readForSession(sessionId: "session"), ComposerDraft.typed(text: ""));
    await pumpEventQueue();
    expect(persister.strings, isEmpty);
  });

  test("a sent draft never comes back, even while an older save is still being written", () async {
    final slow = _SlowPersister();
    final repository = await launch(persister: slow);
    unawaited(
      repository.saveForSession(
        sessionId: "session",
        draft: ComposerDraft.typed(text: "one"),
      ),
    );
    unawaited(
      repository.saveForSession(
        sessionId: "session",
        draft: ComposerDraft.typed(text: "one two"),
      ),
    );
    unawaited(repository.clearForSession(sessionId: "session"));

    slow.firstWrite.complete();
    await pumpEventQueue();

    expect(slow.strings, isEmpty);
  });

  test("signing out drops every draft, also the stored ones", () async {
    final repository = await launch(persister: persister);
    await repository.saveForSession(
      sessionId: "session",
      draft: ComposerDraft.typed(text: "existing"),
    );

    authSession.emit(const AuthState.unauthenticated());
    await pumpEventQueue();

    expect(repository.readForSession(sessionId: "session").text, isEmpty);
    expect(persister.strings, isEmpty);
  });

  test("the replaced account is only forgotten once its words are off the device", () async {
    for (final (stored, confirmed) in [(persister, 1), (_UndeletablePersister(), 0)]) {
      authSession = FakeAuthSession(initialState: const AuthState.initial());
      final repository = await launch(persister: stored);
      await repository.saveForSession(
        sessionId: "session",
        draft: ComposerDraft.typed(text: "existing"),
      );

      authSession.emit(AuthState.authenticated(user: testAuthUser(), replacesAccount: true));
      await pumpEventQueue();

      expect(stored.strings.isEmpty, confirmed == 1);
      expect(authSession.replacedAccountClearedCount, confirmed);
    }
  });

  test("a deleted session's draft goes with it", () async {
    final repository = await launch(persister: persister);
    await repository.saveForSession(
      sessionId: "session",
      draft: ComposerDraft.typed(text: "gone"),
    );
    await repository.saveSideQuestion(sessionId: "session", text: "gone too");
    await repository.saveForSession(
      sessionId: "other",
      draft: ComposerDraft.typed(text: "kept"),
    );

    events.add(
      SseEvent(
        data: SesoriSseEvent.sessionDeleted(info: testSession(id: "session")),
        directory: null,
      ),
    );
    await pumpEventQueue();

    final relaunched = await launch(persister: persister);
    expect(relaunched.readForSession(sessionId: "session").text, isEmpty);
    expect(relaunched.readForSession(sessionId: "other").text, "kept");
    expect(repository.readSideQuestion(sessionId: "session"), isEmpty);
  });

  test("a side question is kept per session, beside the composer's draft, across a relaunch", () async {
    final repository = await launch(persister: persister);
    await repository.saveForSession(
      sessionId: "session",
      draft: ComposerDraft.typed(text: "message"),
    );
    await repository.saveSideQuestion(sessionId: "session", text: "question");
    await repository.clearForSession(sessionId: "session");

    final relaunched = await launch(persister: persister);
    expect(relaunched.readSideQuestion(sessionId: "session"), "question");
    expect(relaunched.readSideQuestion(sessionId: "other"), isEmpty);
    expect(relaunched.readForSession(sessionId: "session").text, isEmpty);

    await relaunched.saveSideQuestion(sessionId: "session", text: " ");
    expect(persister.strings, isEmpty);
  });

  test("a side question goes with sign-out, and none is stored after it", () async {
    final repository = await launch(persister: persister);
    await repository.saveSideQuestion(sessionId: "session", text: "question");

    authSession.emit(const AuthState.unauthenticated());
    await pumpEventQueue();
    await repository.saveSideQuestion(sessionId: "session", text: "late");

    expect(persister.strings, isEmpty);
  });

  test("neither an unreadable value nor a failed write puts the words into a log", () async {
    final sink = _RecordingSink();
    setLogSink(sink: sink);
    addTearDown(() => setLogSink(sink: const StdoutLogSink()));
    persister.strings["composer_drafts_v1"] = "{secret words";
    final repository = await launch(persister: persister);
    expect(repository.readForSession(sessionId: "session").text, isEmpty);

    final failing = await launch(persister: _FailingPersister());
    await failing.saveForSession(
      sessionId: "session",
      draft: ComposerDraft.typed(text: "secret words"),
    );
    await pumpEventQueue();

    expect(sink.lines, hasLength(2));
    expect(sink.lines.last, contains("SQLite code 13"));
    expect(sink.lines.join("\n"), isNot(contains("secret")));
  });

  group("sent messages waiting for the computer", () {
    final sentAt = DateTime(2026, 12, 28);

    test("come back in order with what they were sent with", () async {
      const command = QueuedSessionSubmission.command(
        promptId: "prompt-2",
        text: "main",
        command: "review",
        commandSource: CommandSource.skill,
        agent: "reviewer",
        agentModel: AgentModel(providerID: "openai", modelID: "gpt", variant: "high"),
        fastMode: true,
      );
      final repository = await launch(persister: persister);
      await repository.addQueued(sessionId: "session", submission: _spoken, queuedAt: sentAt);
      await repository.addQueued(sessionId: "session", submission: command, queuedAt: sentAt);
      await repository.markSending(sessionId: "session", submission: _spoken, sentAt: sentAt);

      final restored = (await launch(persister: persister)).readQueued(sessionId: "session");
      expect([for (final message in restored) _fields(message.submission)], [_fields(_spoken), _fields(command)]);
      expect([for (final message in restored) message.firstSentAt], [sentAt, null]);
    });

    test("go with sign-out, and with their deleted chat", () async {
      final repository = await launch(persister: persister);
      await repository.addQueued(sessionId: "session", submission: _spoken, queuedAt: sentAt);
      await repository.addQueued(sessionId: "other", submission: _spoken, queuedAt: sentAt);

      events.add(
        SseEvent(
          data: SesoriSseEvent.sessionDeleted(info: testSession(id: "session")),
          directory: null,
        ),
      );
      await pumpEventQueue();
      final relaunched = await launch(persister: persister);
      expect(relaunched.readQueued(sessionId: "session"), isEmpty);
      expect(relaunched.readQueued(sessionId: "other"), hasLength(1));

      authSession.emit(const AuthState.unauthenticated());
      await pumpEventQueue();
      expect(relaunched.readQueued(sessionId: "other"), isEmpty);
      expect(persister.strings, isEmpty);
    });

    test("never reach a log when they can't be read or written", () async {
      final sink = _RecordingSink();
      setLogSink(sink: sink);
      addTearDown(() => setLogSink(sink: const StdoutLogSink()));
      persister.strings["queued_messages_v1"] = "{secret words";
      expect((await launch(persister: persister)).readQueued(sessionId: "session"), isEmpty);

      final failing = await launch(persister: _FailingPersister());
      await failing.addQueued(sessionId: "session", submission: _spoken, queuedAt: sentAt);

      expect(sink.lines, hasLength(2));
      expect(sink.lines.last, contains("SQLite code 13"));
      expect(sink.lines.join("\n"), isNot(contains("secret")));
    });
  });
}

/// Everything a submission is sent with, as submissions compare by identity.
List<Object?> _fields(QueuedSessionSubmission submission) => [
  submission.promptId,
  submission.text,
  submission.inputMode,
  submission.command,
  submission.commandSource,
  submission.agent,
  submission.agentModel,
  submission.fastMode,
];

const _spoken = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  text: "secret words",
  inputMode: ComposerInputMode.voiceAssisted,
  attachments: [],
  agent: null,
  agentModel: null,
  fastMode: false,
);

class _SlowPersister() extends InMemoryStringPersister {
  final Completer<void> firstWrite = Completer<void>();

  @override
  Future<void> writeString({required StringPersistenceKey key, required String value}) async {
    await firstWrite.future;
    await super.writeString(key: key, value: value);
  }
}

class _UndeletablePersister() extends InMemoryStringPersister {
  @override
  Future<void> deleteString({required StringPersistenceKey key}) async => throw StateError("disk is full");
}

class _FailingPersister() extends InMemoryStringPersister {
  @override
  Future<void> writeString({required StringPersistenceKey key, required String value}) async =>
      throw StateError("SqliteException(13): database or disk is full, parameters: $value");
}

class _RecordingSink() implements LogSink {
  final List<String> lines = [];

  @override
  void write({required LogRecord record}) =>
      lines.add("${record.message} ${record.diagnosticError} ${record.stackTrace}");

  @override
  Future<void> flush() async {}
}
