import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockInboxRepository() extends Mock implements InboxRepository;

class _MockFilePreviewRepository() extends Mock implements FilePreviewRepository;

class _MockFileReferenceOpenService() extends Mock implements FileReferenceOpenService;

PageQuestion _choice({required String id, String title = "Pick"}) => PageQuestion(
  id: id,
  title: title,
  body: null,
  images: const [],
  kind: const PageSingleChoice(
    options: [
      PageOption(id: "a", label: "A", description: null, image: null, recommended: false),
      PageOption(id: "b", label: "B", description: null, image: null, recommended: false),
    ],
  ),
  isRequired: false,
);

PageQuestion _open({required String id, String title = "Write", PageQuestionKind kind = const PageTextInput()}) =>
    PageQuestion(id: id, title: title, body: null, images: const [], kind: kind, isRequired: false);

/// A page Sesori has waiting, as the bridge lists it.
SesoriInboxPage _entry({
  required List<PageQuestion> questions,
  int revision = 0,
  SesoriInboxPageReplyMode? replyMode = SesoriInboxPageReplyMode.parts,
  SesoriInboxPageState state = const SesoriInboxPageState.pending(),
  int? openedAt = 2,
  int? handedOverAt,
  String? result,
  String? refineNote,
  List<SesoriInboxSentPart>? sentParts = const [],
}) => SesoriInboxPage(
  page: PendingPage(
    id: "page",
    sessionId: "orchestrator",
    displaySessionId: null,
    title: "Launch",
    intro: null,
    sections: [PageSection(heading: null, body: null, images: const [], questions: questions)],
  ),
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  openedAt: openedAt,
  updatedAt: null,
  revision: revision,
  state: state,
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  returnedAt: null,
  notificationId: null,
  handedOverAt: handedOverAt,
  result: result,
  sentParts: sentParts,
  refineNote: refineNote,
  replyMode: replyMode,
  opening: null,
);

const _pickA = PageAnswer(
  questionId: "when",
  value: PageChoiceAnswer(optionId: "a"),
  note: null,
);

void main() {
  late _MockInboxRepository repository;
  late InMemoryStringPersister persister;
  late FakeAuthSession authSession;
  late PageDraftRepository drafts;
  late MockConnectionService connection;
  late StreamController<InboxCounts> counts;
  late InboxQuestionPageSource source;

  final whenIsIt = _choice(id: "when");
  final where = _choice(id: "where");
  final why = _open(id: "why");

  void inboxHas(SesoriInboxPage entry, {bool tracksRead = false}) => when(
    () => repository.findPage(profileId: "main", pageId: "page"),
  ).thenAnswer((_) async => ApiResponse.success((page: entry, tracksRead: tracksRead)));

  void returnAnswers(ApiResponse<PageSubmitResult> result) => when(
    () => repository.returnPage(
      pageId: any(named: "pageId"),
      revision: any(named: "revision"),
      answers: any(named: "answers"),
      note: any(named: "note"),
      computer: any(named: "computer"),
    ),
  ).thenAnswer((_) async => result);

  void sentNothing() => verifyNever(
    () => repository.returnPage(
      pageId: any(named: "pageId"),
      revision: any(named: "revision"),
      answers: any(named: "answers"),
      note: any(named: "note"),
      computer: any(named: "computer"),
    ),
  );

  /// Sesori or another surface changed something in the inbox.
  void inboxChanged({String profileId = "main"}) =>
      counts.add(InboxCounts(profileId: profileId, questions: 1, todos: 0, unread: 1));

  setUpAll(registerAllFallbackValues);

  /// The drafts as a fresh app start has them, over the same stored values.
  Future<void> launchApp({DateTime? now}) async {
    final storage = ComposerDraftStorage(persister: persister);
    await storage.load();
    drafts = PageDraftRepository(
      storage: storage,
      authSession: authSession,
      clock: _FixedClock(now: now ?? DateTime(2027)),
    )..restore();
    addTearDown(drafts.dispose);
  }

  setUp(() async {
    repository = _MockInboxRepository();
    persister = InMemoryStringPersister();
    authSession = FakeAuthSession(initialState: AuthState.authenticated(user: testAuthUser()));
    await launchApp();
    connection = MockConnectionService();
    counts = StreamController<InboxCounts>.broadcast(sync: true);
    addTearDown(counts.close);
    when(() => repository.countChanges).thenAnswer((_) => counts.stream);
    when(
      () => repository.openPage(
        computer: any(named: "computer"),
        pageId: "page",
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    when(() => connection.status).thenAnswer((_) => BehaviorSubject.seeded(const ConnectionStatus.disconnected()));
  });

  PendingPageCubit create() {
    source = InboxQuestionPageSource(
      repository: repository,
      productAnalyticsService: stubbedProductAnalyticsService(),
      connectionService: connection,
      profileId: "main",
      pageId: "page",
    );
    final cubit = PendingPageCubit(
      source: source,
      drafts: drafts,
      filePreviews: _MockFilePreviewRepository(),
      connectionService: connection,
      fileReferenceOpener: _MockFileReferenceOpenService(),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<S> until<S extends PendingPageState>(PendingPageCubit cubit, {bool Function(S state)? that}) async =>
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is S && (that == null || that(state)),
        description: "$S",
      ) as S;

  Future<PendingPageCubit> opened() async {
    final cubit = create();
    await until<PageEditing>(cubit);
    return cubit;
  }

  group("after the app was closed", () {
    final key = _open(
      id: "key",
      kind: const PageSecretInput(
        form: PageSecretForm.key,
        retention: PageSecretRetention.persistent,
        name: null,
        note: null,
      ),
    );

    Future<PendingPageCubit> reopened({DateTime? now}) async {
      await pumpEventQueue();
      await launchApp(now: now);
      return await opened();
    }

    test("everything written is there again, and only a changed question loses its pick", () async {
      inboxHas(_entry(questions: [whenIsIt, where, why]));
      (await opened())
        ..setChoice(questionId: "when", optionId: "a")
        ..setChoice(questionId: "where", optionId: "b")
        ..setQuestionNote(questionId: "where", note: "Near the hall")
        ..setText(questionId: "why", text: "Typed")
        ..setNote(note: "Thanks")
        ..setRefineNote(note: "Shorter")
        ..setRejectNote(note: "Too late");

      final same = await reopened();
      expect((same.refineNote, same.rejectNote), ("Shorter", "Too late"));
      final PageEditing(:draft, :round) = await until<PageEditing>(same);
      expect(round.updatedQuestionIds, isEmpty);
      expect(draft.note, "Thanks");
      expect(draft.answers, {
        "when": _pickA,
        "where": const PageAnswer(
          questionId: "where",
          value: PageChoiceAnswer(optionId: "b"),
          note: "Near the hall",
        ),
        "why": const PageAnswer(
          questionId: "why",
          value: PageTextAnswer(text: "Typed"),
          note: null,
        ),
      });

      inboxHas(
        _entry(
          questions: [
            whenIsIt,
            _choice(id: "where", title: "Where, by city"),
            why,
          ],
          revision: 1,
        ),
      );
      final changed = await until<PageEditing>(await reopened());
      expect(changed.round.updatedQuestionIds, {"where"});
      expect(changed.draft.answers["when"], _pickA);
      expect(changed.draft.answers["where"], const PageAnswer(questionId: "where", value: null, note: "Near the hall"));
      expect(changed.draft.textOf(questionId: "why"), "Typed");
    });

    test("nothing of a secret question was stored, not even that something was typed", () async {
      inboxHas(_entry(questions: [key, why]));
      final cubit = await opened()
        ..setSecretKey(questionId: "key", key: "typed-secret");
      await pumpEventQueue();
      expect(persister.strings, isEmpty);

      cubit.setText(questionId: "why", text: "Typed");
      await pumpEventQueue();
      final before = {...persister.strings};
      expect(before, isNotEmpty);
      await launchApp(now: DateTime(2027, 1, 2));
      (await opened()).setSecretKey(questionId: "key", key: "typed-secret");
      await pumpEventQueue();
      expect(persister.strings, before);
      expect((await reopened()).state, isA<PageEditing>().having((s) => s.draft.answers.keys, "answers", ["why"]));
    });

    test("a question that asks for a secret now loses what was written for it", () async {
      inboxHas(
        _entry(
          questions: [
            _open(id: "key"),
            why,
          ],
        ),
      );
      (await opened())
        ..setText(questionId: "key", text: "typed-secret")
        ..setText(questionId: "why", text: "Typed");
      inboxHas(_entry(questions: [key, why], revision: 1));

      final state = await until<PageEditing>(await reopened());
      expect(state.draft.answers.keys, ["why"]);
      await pumpEventQueue();
      expect(persister.strings.values.single, isNot(contains("typed-secret")));
    });

    test("a page answered on another device shows what was sent, and its draft is gone", () async {
      inboxHas(_entry(questions: [whenIsIt]));
      (await opened())
        ..setChoice(questionId: "when", optionId: "a")
        ..setNote(note: "Mine");
      inboxHas(
        _entry(
          questions: [whenIsIt],
          state: const SesoriInboxPageState.answered(
            answers: [
              PageAnswer(
                questionId: "when",
                value: PageChoiceAnswer(optionId: "b"),
                note: null,
              ),
            ],
            note: "Theirs",
            settledAt: 3,
          ),
        ),
      );
      await pumpEventQueue();
      await launchApp();
      final PageReadOnly(:draft) = await until<PageReadOnly>(create());
      expect(draft.note, "Theirs");
      expect(draft.answers["when"]?.value, const PageChoiceAnswer(optionId: "b"));
      await pumpEventQueue();
      expect(persister.strings, isEmpty);
    });

    test("what was sent or rejected is not there again", () async {
      when(
        () => repository.submitPage(
          pageId: any(named: "pageId"),
          revision: any(named: "revision"),
          answers: any(named: "answers"),
          note: any(named: "note"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const PageSubmitResult.accepted()));
      when(
        () => repository.rejectPage(
          pageId: any(named: "pageId"),
          note: any(named: "note"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const PageSubmitResult.accepted()));
      inboxHas(_entry(questions: [whenIsIt]));
      for (final send in <Future<void> Function(PendingPageCubit cubit)>[
        (cubit) => cubit.submit(),
        (cubit) => cubit.reject(note: "Too late"),
      ]) {
        final cubit = await opened()
          ..setChoice(questionId: "when", optionId: "a")
          ..setRejectNote(note: "Too late");
        await pumpEventQueue();
        expect(persister.strings, isNotEmpty);
        await send(cubit);
        await pumpEventQueue();
        expect(persister.strings, isEmpty);
      }
    });

    test("a draft nobody touched for 30 days goes at the next start", () async {
      inboxHas(_entry(questions: [whenIsIt]));
      (await opened()).setChoice(questionId: "when", optionId: "a");
      expect((await until<PageEditing>(await reopened(now: DateTime(2027, 1, 31)))).draft.hasInput, isTrue);
      expect((await until<PageEditing>(await reopened(now: DateTime(2027, 2)))).draft.hasInput, isFalse);
      await pumpEventQueue();
      expect(persister.strings, isEmpty);
    });

    for (final (description, ended) in [
      ("signing out", const AuthState.unauthenticated()),
      ("another account", AuthState.authenticated(user: testAuthUser().copyWith(id: "user-2"))),
    ]) {
      test("$description leaves none of it on the device", () async {
        inboxHas(_entry(questions: [whenIsIt]));
        (await opened()).setChoice(questionId: "when", optionId: "a");
        await reopened();
        authSession.emit(ended);
        await pumpEventQueue();
        expect(persister.strings, isEmpty);
      });
    }

    test("a storage that can't be read is left alone, and the page opens empty", () async {
      inboxHas(_entry(questions: [whenIsIt]));
      (await opened()).setChoice(questionId: "when", optionId: "a");
      await pumpEventQueue();
      final before = {...persister.strings};
      persister = _UnreadablePersister()..strings.addAll(before);
      final cubit = await reopened();
      drafts.removeClosed(requestIds: {"other"});
      await pumpEventQueue();
      expect(persister.strings, before);
      expect((await until<PageEditing>(cubit)).draft.hasInput, isFalse);
      cubit.setChoice(questionId: "when", optionId: "b");
      expect((await until<PageEditing>(cubit)).draft.hasInput, isTrue);
    });
  });

  group("when the Inbox lists the page as closed", () {
    Future<PendingPageCubit> written() async {
      inboxHas(_entry(questions: [whenIsIt]));
      return await opened()
        ..setChoice(questionId: "when", optionId: "a");
    }

    test("a page not open here loses its draft", () async {
      await (await written()).close();
      drafts.removeClosed(requestIds: {"page"});
      expect(drafts.get(requestId: "page"), isNull);
    });

    test("an open page keeps it", () async {
      await written();
      drafts.removeClosed(requestIds: {"page"});
      expect(drafts.get(requestId: "page")?.answers, {"when": _pickA});
    });

    for (final (description, result, kept) in [
      ("failed", ApiResponse<PageSubmitResult>.error(ApiError.generic()), true),
      ("got no clear answer", ApiResponse<PageSubmitResult>.success(const PageSubmitResult.unknown()), false),
    ]) {
      test("a page closed while it sends keeps it; once the send $description, kept is $kept", () async {
        final answer = Completer<ApiResponse<PageSubmitResult>>();
        when(
          () => repository.returnPage(
            pageId: any(named: "pageId"),
            revision: any(named: "revision"),
            answers: any(named: "answers"),
            note: any(named: "note"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) => answer.future);
        final cubit = await written();
        final sending = cubit.sendAnswers();
        await cubit.close();
        drafts.removeClosed(requestIds: {"page"});
        expect(drafts.get(requestId: "page"), isNotNull);
        answer.complete(result);
        await sending;
        drafts.removeClosed(requestIds: {"page"});
        expect(drafts.get(requestId: "page") != null, kept);
      });
    }
  });

  group("sending the page back", () {
    test("refine sends only the message and keeps the answers for the page's return", () async {
      inboxHas(_entry(questions: [whenIsIt, why], revision: 3));
      returnAnswers(ApiResponse.success(const PageSubmitResult.accepted()));
      final cubit = await opened()
        ..setChoice(questionId: "when", optionId: "a");
      final sending = cubit.refine(note: "Shorter, please");
      expect(cubit.state, isA<PageSubmitting>().having((s) => s.action, "action", PageAction.refine));
      // A second tap while it sends does nothing.
      await cubit.refine(note: "Shorter, please");
      await sending;

      verify(
        () => repository.returnPage(
          pageId: "page",
          revision: 3,
          answers: [],
          note: "Shorter, please",
          computer: any(named: "computer"),
        ),
      ).called(1);
      expect(cubit.state, isA<PageSettledHere>());
      expect(drafts.get(requestId: "page")?.answers, {"when": _pickA});
    });

    test("sending part sends the answers given, with the note, and drops them here", () async {
      inboxHas(_entry(questions: [whenIsIt, why]));
      returnAnswers(ApiResponse.success(const PageSubmitResult.accepted()));
      final cubit = await opened()
        ..setChoice(questionId: "when", optionId: "a")
        ..setNote(note: "More tomorrow")
        ..setRefineNote(note: "Shorter");
      await cubit.sendAnswers();

      verify(
        () => repository.returnPage(
          pageId: "page",
          revision: 0,
          answers: [_pickA],
          note: "More tomorrow",
          computer: any(named: "computer"),
        ),
      ).called(1);
      expect(cubit.state, isA<PageSettledHere>().having((s) => s.action, "action", PageAction.sendAnswers));
      expect(drafts.get(requestId: "page"), isNull);
      expect(cubit.refineNote, "Shorter", reason: "it did not go out with the answers");
    });

    test("with nothing answered it sends nothing and names the first question", () async {
      inboxHas(_entry(questions: [whenIsIt, why]));
      final cubit = await opened()
        ..setNote(note: "Only a note");
      await cubit.sendAnswers();
      sentNothing();
      final feedback = (cubit.state as PageEditing).feedback;
      expect(
        feedback,
        isA<PageFeedbackNothingAnswered>().having((f) => f.firstQuestionId, "first", "when"),
      );
    });

    test("a failed send keeps every answer, typed secrets included", () async {
      inboxHas(
        _entry(
          questions: [
            whenIsIt,
            _open(
              id: "key",
              kind: const PageSecretInput(
                form: PageSecretForm.key,
                retention: PageSecretRetention.ephemeral,
                name: null,
                note: null,
              ),
            ),
          ],
        ),
      );
      returnAnswers(ApiResponse.error(ApiError.generic()));
      final cubit = await opened()
        ..setChoice(questionId: "when", optionId: "a")
        ..setSecretKey(questionId: "key", key: "sk-fixture");
      await cubit.sendAnswers();
      await pumpEventQueue();
      // Only the user sends it again.
      verify(
        () => repository.returnPage(
          pageId: any(named: "pageId"),
          revision: any(named: "revision"),
          answers: any(named: "answers"),
          note: any(named: "note"),
          computer: any(named: "computer"),
        ),
      ).called(1);
      final state = cubit.state as PageEditing;
      expect(state.feedback, isA<PageFeedbackFailed>().having((f) => f.action, "action", PageAction.sendAnswers));
      expect(state.draft.answers.keys, ["when", "key"]);
      // The secret never reaches what is kept while the page is closed.
      expect(drafts.get(requestId: "page")?.answers.keys, ["when"]);
    });

    test("a page only taking a decision, or already back with Sesori, says so and keeps the answers", () async {
      inboxHas(_entry(questions: [whenIsIt]));
      returnAnswers(ApiResponse.success(const PageSubmitResult.decisionOnly()));
      final cubit = await opened()
        ..setChoice(questionId: "when", optionId: "a");
      await cubit.sendAnswers();
      expect((cubit.state as PageEditing).feedback, isA<PageFeedbackDecisionOnly>());

      returnAnswers(ApiResponse.success(const PageSubmitResult.withSesori()));
      await cubit.sendAnswers();
      final state = cubit.state as PageEditing;
      expect(state.feedback, isA<PageFeedbackWithSesori>());
      expect(state.draft.answers, {"when": _pickA});

      // Once the inbox shows it there, the page reads as with Sesori.
      inboxHas(_entry(questions: [whenIsIt], handedOverAt: 5, refineNote: "From the phone"));
      await cubit.refine(note: "From here");
      final refused = isA<PageWithSesori>().having((r) => r.sendRefused, "sendRefused", isTrue);
      expect((cubit.state as PageReadOnly).reason, refused);
      // It still says so after the next look at the page.
      inboxChanged();
      await pumpEventQueue();
      expect((cubit.state as PageReadOnly).reason, refused);
    });

    test("unsent refine and reject notes survive closing the page; a sent refine drops only its own", () async {
      inboxHas(_entry(questions: [whenIsIt]));
      returnAnswers(ApiResponse.error(ApiError.generic()));
      final first = await opened()
        ..setChoice(questionId: "when", optionId: "a")
        ..setRefineNote(note: "Shorter")
        ..setRejectNote(note: "Not now");
      await first.refine(note: "Shorter");
      expect(first.refineNote, "Shorter", reason: "a failed send keeps it");
      await first.close();

      final second = await opened();
      expect(second.refineNote, "Shorter");
      expect(second.rejectNote, "Not now");
      returnAnswers(ApiResponse.success(const PageSubmitResult.accepted()));
      await second.refine(note: "Shorter");
      expect(second.refineNote, isNull);
      expect(second.rejectNote, "Not now");
      expect(drafts.get(requestId: "page")?.answers, {"when": _pickA});
    });

    test("what the user writes on the reopened page while an earlier send is on its way stays", () async {
      inboxHas(_entry(questions: [whenIsIt, why]));
      Future<void> send({
        required Future<void> Function(PendingPageCubit cubit) action,
        required void Function(PendingPageCubit cubit) thenWrite,
        required PageSubmitResult result,
      }) async {
        final answer = Completer<ApiResponse<PageSubmitResult>>();
        when(
          () => repository.returnPage(
            pageId: any(named: "pageId"),
            revision: any(named: "revision"),
            answers: any(named: "answers"),
            note: any(named: "note"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) => answer.future);
        final first = await opened()
          ..setText(questionId: "why", text: "Rain")
          ..setRefineNote(note: "Shorter");
        final sending = action(first);
        await first.close();
        thenWrite(await opened());
        answer.complete(ApiResponse.success(result));
        await sending;
      }

      await send(
        action: (cubit) => cubit.refine(note: "Shorter"),
        thenWrite: (cubit) => cubit.setRefineNote(note: "And in English"),
        result: const PageSubmitResult.accepted(),
      );
      expect(drafts.refineNote(requestId: "page"), "And in English");

      await send(
        action: (cubit) => cubit.sendAnswers(),
        thenWrite: (cubit) => cubit.setText(questionId: "why", text: "Snow"),
        result: const PageSubmitResult.accepted(),
      );
      expect(drafts.get(requestId: "page")?.answers["why"]?.value, const PageTextAnswer(text: "Snow"));

      await send(
        action: (cubit) => cubit.refine(note: "Shorter"),
        thenWrite: (cubit) => cubit.setRefineNote(note: "In French"),
        result: const PageSubmitResult.alreadySettled(),
      );
      expect(drafts.refineNote(requestId: "page"), "In French");
    });

    test("a send that finds the page settled drops what was unsent, also after the page closed", () async {
      inboxHas(_entry(questions: [whenIsIt, why]));
      returnAnswers(ApiResponse.success(const PageSubmitResult.alreadySettled()));
      final cubit = await opened()
        ..setText(questionId: "why", text: "Rain")
        ..setRefineNote(note: "Shorter")
        ..setRejectNote(note: "Not now");
      final sending = cubit.refine(note: "Shorter");
      await cubit.close();
      await sending;
      expect(drafts.get(requestId: "page"), isNull);
      expect((drafts.refineNote(requestId: "page"), drafts.rejectNote(requestId: "page")), (null, null));
    });

    test("a page answered elsewhere drops its unsent notes, and takes none after", () async {
      inboxHas(_entry(questions: [whenIsIt]));
      final cubit = await opened()
        ..setRefineNote(note: "Shorter")
        ..setRejectNote(note: "Not now");
      inboxHas(
        _entry(
          questions: [whenIsIt],
          state: const SesoriInboxPageState.answered(answers: [_pickA], note: null, settledAt: 5),
        ),
      );
      inboxChanged();
      await until<PageReadOnly>(cubit);
      expect((cubit.refineNote, cubit.rejectNote), (null, null));
      // The sheet may still be up.
      cubit
        ..setRefineNote(note: "Shorter still")
        ..setRejectNote(note: "Never");
      expect((cubit.refineNote, cubit.rejectNote), (null, null));
    });

    test("closing the page while answers are on their way leaves none of them behind", () async {
      inboxHas(_entry(questions: [whenIsIt, why]));
      final answer = Completer<ApiResponse<PageSubmitResult>>();
      when(
        () => repository.returnPage(
          pageId: any(named: "pageId"),
          revision: any(named: "revision"),
          answers: any(named: "answers"),
          note: any(named: "note"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => answer.future);
      final cubit = await opened()
        ..setChoice(questionId: "when", optionId: "a")
        ..setNote(note: "More tomorrow");
      final sending = cubit.sendAnswers();
      await cubit.close();
      answer.complete(ApiResponse.success(const PageSubmitResult.accepted()));
      await sending;
      expect(drafts.get(requestId: "page"), isNull);
    });
  });

  group("a page back from Sesori", () {
    test("says what changed, marks the new questions and drops only the picks that no longer fit", () async {
      inboxHas(
        _entry(
          questions: [
            whenIsIt,
            where,
            why,
            _open(id: "gone"),
          ],
        ),
      );
      returnAnswers(ApiResponse.success(const PageSubmitResult.accepted()));
      final first = await opened()
        ..setChoice(questionId: "when", optionId: "a")
        ..setChoice(questionId: "where", optionId: "b")
        ..setQuestionNote(questionId: "where", note: "Near the hall")
        ..setText(questionId: "why", text: "Typed")
        ..setText(questionId: "gone", text: "Dropped with its question");
      await first.refine(note: "Rework it");
      await first.close();

      inboxHas(
        _entry(
          questions: [
            _open(id: "why", title: "Why now?"),
            whenIsIt,
            _choice(id: "where", title: "Where, by city"),
            _choice(id: "new"),
          ],
          revision: 1,
          result: "Split by city.",
        ),
      );
      final state = (await opened()).state as PageEditing;
      expect(state.round.whatChanged, "Split by city.");
      expect(state.round.updatedQuestionIds, {"why", "where", "new"});
      expect(state.draft.answers.keys, unorderedEquals(["when", "why", "where"]));
      expect(state.draft.answers["when"], _pickA);
      expect(state.draft.answers["why"]?.value, const PageTextAnswer(text: "Typed"));
      expect(state.draft.answers["where"]?.value, isNot(isA<PageChoiceAnswer>()));
      expect(state.draft.answers["where"]?.note, "Near the hall");
    });

    test("lists what went earlier, apart from the page's own questions", () async {
      final sent = SesoriInboxSentPart(question: whenIsIt, answer: _pickA);
      inboxHas(_entry(questions: [why], revision: 1, sentParts: [sent]));
      expect(((await opened()).state as PageEditing).round.sentEarlier, [sent]);
    });

    test("an open page takes a live change: picks and typed text stay, and it says it was updated", () async {
      inboxHas(_entry(questions: [whenIsIt, why]));
      final cubit = await opened()
        ..setChoice(questionId: "when", optionId: "a")
        ..setText(questionId: "why", text: "Half a sent");
      inboxHas(
        _entry(
          questions: [
            whenIsIt,
            why,
            _choice(id: "new"),
          ],
          revision: 1,
        ),
      );
      // Another profile's change is not this page's.
      inboxChanged(profileId: "other");
      await pumpEventQueue();
      expect((cubit.state as PageEditing).round.updatedQuestionIds, isEmpty);

      inboxChanged();
      final state = await until<PageEditing>(cubit, that: (state) => state.round.updatedQuestionIds.isNotEmpty);
      expect(state.round.updatedQuestionIds, {"new"});
      expect(state.feedback, isA<PageFeedbackChanged>());
      expect(state.draft.answers.keys, ["when", "why"]);

      // The same version again changes nothing.
      cubit.setText(questionId: "why", text: "Half a sentence");
      inboxChanged();
      await pumpEventQueue();
      final again = cubit.state as PageEditing;
      expect(again.feedback, isA<PageFeedbackNone>());
      expect(again.round.updatedQuestionIds, {"new"});
      expect(again.draft.answers["why"]?.value, const PageTextAnswer(text: "Half a sentence"));
    });

    test("a lookup that lands after a newer one is dropped", () async {
      inboxHas(_entry(questions: [whenIsIt]));
      final cubit = await opened();
      final slow = Completer<ApiResponse<InboxPageFound?>>();
      when(() => repository.findPage(profileId: "main", pageId: "page")).thenAnswer((_) => slow.future);
      inboxChanged();
      inboxHas(_entry(questions: [whenIsIt, where], revision: 2));
      inboxChanged();
      await until<PageEditing>(cubit, that: (state) => state.page.sections.first.questions.length == 2);
      slow.complete(
        ApiResponse.success((page: _entry(questions: [whenIsIt, why, where], revision: 1), tracksRead: false)),
      );
      await pumpEventQueue();
      expect((cubit.state as PageEditing).page.sections.first.questions, [whenIsIt, where]);
    });

    test("can say again that it changed, once an edit cleared that", () async {
      inboxHas(_entry(questions: [whenIsIt]));
      final cubit = await opened();
      inboxHas(_entry(questions: [whenIsIt, where], revision: 1));
      inboxChanged();
      await until<PageEditing>(cubit, that: (state) => state.feedback is PageFeedbackChanged);
      cubit.setChoice(questionId: "when", optionId: "a");
      expect((cubit.state as PageEditing).feedback, isA<PageFeedbackNone>());

      cubit.showPageChanged();
      final state = cubit.state as PageEditing;
      expect(state.feedback, isA<PageFeedbackChanged>());
      expect(state.draft.answers, {"when": _pickA});
    });

    test("a change that arrives while the page still loads is not lost", () async {
      final first = Completer<ApiResponse<InboxPageFound?>>();
      when(() => repository.findPage(profileId: "main", pageId: "page")).thenAnswer((_) => first.future);
      final cubit = create();
      await pumpEventQueue();
      inboxHas(_entry(questions: [whenIsIt, where], revision: 1));
      inboxChanged();
      await pumpEventQueue();
      first.complete(ApiResponse.success((page: _entry(questions: [whenIsIt]), tracksRead: false)));
      await pumpEventQueue();
      expect((cubit.state as PageEditing).page.sections.first.questions, [whenIsIt, where]);
    });

    test("the change that opening the page makes itself is looked up once, without opening it again", () async {
      final unopened = _entry(questions: [whenIsIt], openedAt: null);
      inboxHas(unopened, tracksRead: true);
      when(
        () => repository.openPage(
          computer: any(named: "computer"),
          pageId: "page",
        ),
      ).thenAnswer((_) async {
        inboxHas(unopened.copyWith(openedAt: 2, readAt: 2), tracksRead: true);
        inboxChanged();
        return ApiResponse.success(const SuccessEmptyResponse());
      });
      final cubit = await opened();
      await pumpEventQueue();
      expect(cubit.state, isA<PageEditing>());
      verify(
        () => repository.openPage(
          computer: any(named: "computer"),
          pageId: "page",
        ),
      ).called(1);
      // The first lookup before and after opening, and the one for the change.
      verify(() => repository.findPage(profileId: "main", pageId: "page")).called(3);
    });

    test("a version no lookup showed still marks its changes and drops their picks", () async {
      inboxHas(_entry(questions: [whenIsIt]));
      final cubit = await opened()
        ..setChoice(questionId: "when", optionId: "a");
      final changed = _choice(id: "when", title: "When, by month");
      final lookups = [Completer<ApiResponse<InboxPageFound?>>(), Completer<ApiResponse<InboxPageFound?>>()];
      final waiting = lookups.iterator;
      when(
        () => repository.findPage(profileId: "main", pageId: "page"),
      ).thenAnswer((_) => (waiting..moveNext()).current.future);
      inboxChanged();
      inboxChanged();
      // The first lands while the second runs, so its version never shows.
      for (final (index, questions) in [
        [changed],
        [changed, where],
      ].indexed) {
        lookups[index].complete(
          ApiResponse.success((page: _entry(questions: questions, revision: index + 1), tracksRead: false)),
        );
        await pumpEventQueue();
      }
      final state = cubit.state as PageEditing;
      expect(state.round.updatedQuestionIds, {"when", "where"});
      expect(state.draft.answers, isEmpty);
    });
  });

  group("a page with Sesori", () {
    test("shows what was sent, is never opened or read, and opens for editing when it comes back", () async {
      inboxHas(
        _entry(
          questions: [whenIsIt, why],
          openedAt: null,
          handedOverAt: 5,
          sentParts: [
            SesoriInboxSentPart(
              question: where,
              answer: const PageAnswer(
                questionId: "where",
                value: PageChoiceAnswer(optionId: "b"),
                note: null,
              ),
            ),
            SesoriInboxSentPart(question: whenIsIt, answer: _pickA),
          ],
        ),
        tracksRead: true,
      );
      final cubit = create();
      final state = await until<PageReadOnly>(cubit);
      expect(state.reason, isA<PageWithSesori>().having((r) => r.refineNote, "refineNote", isNull));
      expect(state.draft.answers, {"when": _pickA});
      expect(state.sentEarlier.map((part) => part.question.id), ["where"]);
      verifyNever(
        () => repository.openPage(
          computer: any(named: "computer"),
          pageId: "page",
        ),
      );

      inboxHas(_entry(questions: [why], revision: 1, result: "Narrowed it down."));
      inboxChanged();
      expect((await until<PageEditing>(cubit)).round.whatChanged, "Narrowed it down.");
    });

    test("closes in place when Sesori finishes it instead", () async {
      inboxHas(_entry(questions: [whenIsIt], handedOverAt: 5, refineNote: "Is it needed?"));
      final cubit = create();
      final asked = await until<PageReadOnly>(cubit);
      expect(asked.reason, isA<PageWithSesori>().having((r) => r.refineNote, "refineNote", "Is it needed?"));
      expect(asked.draft.note, isNull);

      inboxHas(
        _entry(
          questions: [whenIsIt],
          state: const SesoriInboxPageState.withdrawn(reason: "No longer needed.", settledAt: 9),
        ),
      );
      inboxChanged();
      await until<PageReadOnly>(cubit, that: (state) => state.reason is PageWithdrawn);
    });
  });

  test("on a page that needs a decision a note alone answers nothing", () async {
    inboxHas(_entry(questions: [whenIsIt], replyMode: SesoriInboxPageReplyMode.decision));
    final cubit = await opened()
      ..setQuestionNote(questionId: "when", note: "Not sure");
    final state = cubit.state as PageEditing;
    expect(state.round.replies, QuestionPageReplies.decision);
    expect(cubit.unanswered(page: state.page, draft: state.draft, replies: state.round.replies), [whenIsIt]);
    expect(
      cubit.unanswered(page: state.page, draft: state.draft, replies: QuestionPageReplies.parts),
      isEmpty,
    );
  });

  for (final replyMode in [null, SesoriInboxPageReplyMode.unknown]) {
    test("with reply mode $replyMode the page takes one reply and keeps every pick through a change", () async {
      inboxHas(_entry(questions: [whenIsIt], replyMode: replyMode, sentParts: null));
      final cubit = await opened()
        ..setChoice(questionId: "when", optionId: "a");
      inboxHas(
        _entry(
          questions: [_choice(id: "when", title: "When?")],
          revision: 1,
          replyMode: replyMode,
          sentParts: null,
        ),
      );
      inboxChanged();
      final state = await until<PageEditing>(cubit, that: (state) => state.feedback is PageFeedbackChanged);
      expect(state.round, QuestionPageRound.whole);
      expect(state.draft.answers, {"when": _pickA});
      expect(drafts.get(requestId: "page")?.answers, {"when": _pickA}, reason: "stored as shown");
    });

    test("with reply mode $replyMode a text whose question now asks for a secret goes from the screen too", () async {
      inboxHas(_entry(questions: [whenIsIt, why], replyMode: replyMode, sentParts: null));
      final cubit = await opened()
        ..setText(questionId: "why", text: "Because");
      final secret = _open(
        id: "why",
        kind: const PageSecretInput(
          form: PageSecretForm.key,
          retention: PageSecretRetention.persistent,
          name: null,
          note: null,
        ),
      );
      inboxHas(_entry(questions: [whenIsIt, secret], revision: 1, replyMode: replyMode, sentParts: null));
      inboxChanged();
      final state = await until<PageEditing>(cubit, that: (state) => state.feedback is PageFeedbackChanged);
      expect(state.draft.answers, isEmpty);
      cubit.setChoice(questionId: "when", optionId: "a");
      expect(drafts.get(requestId: "page")?.answers, {"when": _pickA});
    });
  }
}

class _UnreadablePersister() extends InMemoryStringPersister {
  @override
  Future<String?> readString({required StringPersistenceKey key}) => Future.error(const FormatException("unreadable"));
}

class _FixedClock({required final DateTime now}) extends ClockProvider {
  @override
  DateTime call() => now;
}
