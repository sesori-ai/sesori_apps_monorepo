import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/widgets/voice_text_field.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../support/image_actions_fixture.dart";

class _MockPendingPageCubit() extends MockCubit<PendingPageState> implements PendingPageCubit;

/// The real page, which tells [spy] what is written and sent, and sends nothing.
class _PageCubit({
  required final PendingPageCubit spy,
  required Stream<PendingPageState> states,
  required super.source,
  required super.drafts,
  required super.filePreviews,
  required super.connectionService,
  required super.fileReferenceOpener,
}) extends PendingPageCubit {
  this {
    states.listen(emit);
  }

  @override
  bool get canReject => true;

  @override
  bool get takesRejectNote => true;

  @override
  List<PageQuestion> unanswered({
    required PendingPage page,
    required PageDraft draft,
    required QuestionPageReplies replies,
  }) => const [];

  @override
  void setText({required String questionId, required String? text}) {
    spy.setText(questionId: questionId, text: text);
    super.setText(questionId: questionId, text: text);
  }

  @override
  void setQuestionNote({required String questionId, required String? note}) {
    spy.setQuestionNote(questionId: questionId, note: note);
    super.setQuestionNote(questionId: questionId, note: note);
  }

  @override
  void setNote({required String? note}) {
    spy.setNote(note: note);
    super.setNote(note: note);
  }

  @override
  void setRefineNote({required String note}) {
    spy.setRefineNote(note: note);
    super.setRefineNote(note: note);
  }

  @override
  void setRejectNote({required String note}) {
    spy.setRejectNote(note: note);
    super.setRejectNote(note: note);
  }

  @override
  Future<void> sendAnswers() => spy.sendAnswers();

  @override
  Future<void> submit() => spy.submit();

  @override
  Future<void> refine({required String note}) => spy.refine(note: note);

  @override
  Future<void> reject({required String? note}) => spy.reject(note: note);
}

class _MockFilePreviewRepository() extends Mock implements FilePreviewRepository;

class _MockFileReferenceOpenService() extends Mock implements FileReferenceOpenService;

/// A page on the bridge, which another device can answer or bring back.
class _Source({required var QuestionPageLookup onBridge}) implements QuestionPageSource {
  final StreamController<void> _changes = StreamController<void>.broadcast();

  void change({required QuestionPageLookup to}) {
    onBridge = to;
    _changes.add(null);
  }

  @override
  String get pageId => "page";

  @override
  OnlyComputer get computer => throw UnimplementedError();

  @override
  bool get requiresAnswers => false;

  @override
  Stream<PageSettledElsewhere> get settledElsewhere => const Stream.empty();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<QuestionPageLookup> lookup() async => onBridge;

  @override
  Future<PageSubmitResult> submit({required PendingPage page, required PageDraft draft}) => throw UnimplementedError();
}

PageQuestion _question({required String id, required String title, required PageQuestionKind kind}) => PageQuestion(
  id: id,
  title: title,
  body: null,
  images: const [],
  kind: kind,
  isRequired: false,
);

final PageQuestion _sign = _question(id: "sign", title: "What goes on the sign?", kind: const PageTextInput());
final PageQuestion _menu = _question(id: "menu", title: "What is on the menu?", kind: const PageTextInput());
final PageQuestion _payment = _question(
  id: "payment",
  title: "How do people pay?",
  kind: const PageQuestionKind.single(
    options: [PageOption(id: "cash", label: "Cash only", description: null, image: null, recommended: false)],
  ),
);
final PageQuestion _key = _question(
  id: "key",
  title: "What is the key?",
  kind: const PageQuestionKind.secret(
    name: null,
    note: null,
    form: PageSecretForm.key,
    retention: PageSecretRetention.ephemeral,
  ),
);

PendingPage _page({required List<PageQuestion> questions}) => PendingPage(
  id: "page",
  sessionId: "orchestrator",
  displaySessionId: null,
  title: "Spring market",
  intro: "What we bring.",
  sections: [
    for (final question in questions) PageSection(heading: null, body: null, images: const [], questions: [question]),
  ],
);

PageEditing _editing({required PendingPage page, required PageDraft draft}) => PageEditing(
  page: page,
  round: const QuestionPageRound(
    replies: QuestionPageReplies.parts,
    whatChanged: null,
    sentEarlier: [],
    updatedQuestionIds: {},
  ),
  draft: draft,
  feedback: const PageFeedbackNone(),
);

void main() {
  late _MockPendingPageCubit cubit;
  late StreamController<PendingPageState> states;
  late FakeAuthSession authSession;
  late MockVoiceTranscriptionService service;
  late StreamController<VoiceLiveEvent> liveEvents;

  /// What the next recordings answer with.
  late Future<String> Function() transcribe;
  late bool showsPage;
  late StateSetter rebuild;

  final page = _page(questions: [_sign, _menu, _key]);
  final typed = PageDraft.empty.withText(questionId: "sign", text: "Bread");
  final answeredElsewhere = PageReadOnly(
    page: page,
    sentEarlier: const [],
    draft: typed,
    reason: const PageAnsweredElsewhere(followUp: null),
  );

  setUpAll(() {
    registerFallbackValue(page);
    registerFallbackValue(PageDraft.empty);
    registerFallbackValue(QuestionPageReplies.parts);
    registerFallbackValue(MockVoiceTranscriptionSession());
  });

  setUp(() {
    service = MockVoiceTranscriptionService();
    liveEvents = StreamController<VoiceLiveEvent>.broadcast(sync: true);
    addTearDown(liveEvents.close);
    final session = stubVoiceTranscriptionService(service: service, liveEventStream: liveEvents.stream);
    when(() => service.stopAndTranscribe(session: session))
        .thenAnswer((_) => afterRecordingResultOf(transcript: transcribe()));
    transcribe = () async => "and honey";
    showsPage = true;
    cubit = _MockPendingPageCubit();
    states = StreamController<PendingPageState>.broadcast();
    addTearDown(states.close);
    authSession = FakeAuthSession(initialState: AuthState.authenticated(user: testAuthUser()));
    addTearDown(authSession.dispose);
    when(() => cubit.sendAnswers()).thenAnswer((_) async {});
    when(() => cubit.submit()).thenAnswer((_) async {});
    when(() => cubit.refine(note: any(named: "note"))).thenAnswer((_) async {});
    when(() => cubit.reject(note: any(named: "note"))).thenAnswer((_) async {});
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    required PageDraft draft,
    PregoInteractionMode mode = PregoInteractionMode.touch,
    Size size = const Size(375, 1500),
    double textScale = 1,
    PendingPageCubit Function()? createCubit,
    bool reducedMotion = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final connection = MockConnectionService();
    when(() => connection.status).thenAnswer((_) => BehaviorSubject.seeded(const ConnectionStatus.disconnected()));
    when(() => connection.currentStatus).thenReturn(const ConnectionStatus.disconnected());
    final pageCubit = _PageCubit(
      spy: cubit,
      states: states.stream,
      source: _Source(
        onBridge: QuestionPageLookup.pending(
          page: page,
          round: _editing(page: page, draft: draft).round,
        ),
      ),
      drafts: inMemoryPageDraftRepository(authSession: authSession)..save(requestId: "page", draft: draft),
      filePreviews: _MockFilePreviewRepository(),
      connectionService: connection,
      fileReferenceOpener: _MockFileReferenceOpenService(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: reducedMotion),
          child: PregoInteractionScope(
            mode: mode,
            child: VoiceFieldsScope(
              createCubit: () => VoiceFieldsCubit(
                service: service,
                connectionService: connection,
                authSession: authSession,
              ),
              child: imageActionsScope(saver: RecordingImageSaver(), child: child),
            ),
          ),
        ),
        home: SessionDetailPresentationScope(
          returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
          openHarnessSettings: () {},
          openBridgeSettings: () {},
          openSideChat: null,
          messageImageRepository: () => throw UnimplementedError(),
          sessionRepository: () => throw UnimplementedError(),
          createPendingPageCubit: ({required requestId, required sessionId}) => pageCubit,
          createPendingFormCubit: ({required computer, required requestId, required sessionId}) =>
              throw UnimplementedError(),
          createFilePreviewCubit: ({required reference}) => throw UnimplementedError(),
          createExternalActionCubit: ({required computer, required requestId, required sessionId}) =>
              throw UnimplementedError(),
          openExternalLink: ({required url, required mode}) async => false,
          openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
          child: BlocProvider<PendingPageCubit>.value(
            value: pageCubit,
            child: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                if (!showsPage) return const Scaffold();
                final screen = QuestionPageScreen(title: null, source: null, onClose: () {}, onSettledHere: () {});
                return createCubit == null ? screen : BlocProvider(create: (_) => createCubit(), child: screen);
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  Finder voiceField({required VoiceFieldKind kind, required String id}) => find.byWidgetPredicate(
    (widget) => widget is VoiceTextField && widget.field.kind == kind && widget.field.id == id,
  );
  Finder within(Finder field, Finder finder) => find.descendant(of: field, matching: finder);
  Finder microphone(Finder field) => within(field, find.byKey(const ValueKey("voice-field-microphone")));

  final sign = voiceField(kind: VoiceFieldKind.answer, id: "sign");
  final menu = voiceField(kind: VoiceFieldKind.answer, id: "menu");
  final closingNote = voiceField(kind: VoiceFieldKind.note, id: "page");
  final waveform = find.byType(PregoVoiceWaveform);
  final finishFirst = find.text("Finish recording first.");

  String textOf(WidgetTester tester, Finder field) =>
      tester.widget<TextField>(within(field, find.byType(TextField))).controller?.text ?? "";

  /// The waveform never settles, so frames are pumped one by one.
  Future<TestGesture> hold(WidgetTester tester, Finder field) async {
    final gesture = await tester.startGesture(tester.getCenter(microphone(field)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return gesture;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> letAlertsGo(WidgetTester tester) => tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);

  testWidgets("words spoken for an answer go after its text and into the page's draft", (tester) async {
    await pumpPage(tester, draft: typed);
    final gesture = await hold(tester, sign);
    expect(within(sign, waveform), findsOneWidget);
    expect(within(menu, waveform), findsNothing);
    await gesture.up();
    await settle(tester);

    expect(textOf(tester, sign), "Bread and honey");
    verify(() => cubit.setText(questionId: "sign", text: "Bread and honey")).called(1);
    verifyNever(() => cubit.sendAnswers());
    expect(tester.takeException(), isNull);
  });

  testWidgets("a secret has no microphone", (tester) async {
    await pumpPage(tester, draft: typed);
    expect(find.byKey(const Key("question-page-secret-key-key")), findsOneWidget);
    expect(
      [for (final field in tester.widgetList<VoiceTextField>(find.byType(VoiceTextField))) field.field.id],
      ["sign", "menu", "page"],
    );
  });

  testWidgets("a press too short to hold speech says how to record", (tester) async {
    await pumpPage(tester, draft: typed);
    final gesture = await tester.startGesture(tester.getCenter(microphone(sign)));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await settle(tester);
    expect(find.text("Hold the button while you speak."), findsOneWidget);
    expect(textOf(tester, sign), "Bread");
    verifyNever(
      () => cubit.setText(
        questionId: any(named: "questionId"),
        text: any(named: "text"),
      ),
    );
    await letAlertsGo(tester);
  });

  testWidgets("dragging onto the X keeps the text as it was", (tester) async {
    await pumpPage(tester, draft: typed);
    final gesture = await hold(tester, sign);
    await gesture.moveTo(tester.getCenter(find.byType(PregoVoiceTarget)));
    await gesture.up();
    await settle(tester);
    expect(textOf(tester, sign), "Bread");
    expect(waveform, findsNothing);
  });

  testWidgets("a mouse clicks to start and clicks to stop", (tester) async {
    await pumpPage(tester, draft: typed, mode: PregoInteractionMode.pointer);
    await tester.tap(microphone(sign));
    await tester.pump(const Duration(milliseconds: 300));
    expect(within(sign, waveform), findsOneWidget);
    await tester.tap(microphone(sign));
    await settle(tester);
    expect(textOf(tester, sign), "Bread and honey");
    expect(find.text("Hold the button while you speak."), findsNothing);
  });

  testWidgets("nothing is sent while the user speaks or the words are written out", (tester) async {
    final transcript = Completer<String>();
    transcribe = () => transcript.future;
    await pumpPage(tester, draft: typed);
    final gesture = await hold(tester, sign);
    await tester.tap(find.byKey(const Key("question-page-submit")));
    await settle(tester);
    expect(finishFirst, findsOneWidget);
    await tester.pump(PregoPopupAlertPresenter.defaultDuration);
    await settle(tester);

    await gesture.up();
    await settle(tester);
    await tester.tap(find.byKey(const Key("question-page-submit")));
    await settle(tester);
    expect(finishFirst, findsOneWidget);
    verifyNever(() => cubit.sendAnswers());
    verifyNever(() => cubit.submit());

    transcript.complete("and honey");
    await letAlertsGo(tester);
    await tester.tap(find.byKey(const Key("question-page-submit")));
    await settle(tester);
    expect(finishFirst, findsNothing);
  });

  testWidgets("a page update while the user speaks loses neither the recording nor the words", (tester) async {
    await pumpPage(tester, draft: typed);
    final gesture = await hold(tester, sign);
    final renamed = _question(id: "sign", title: "What does the sign say?", kind: const PageTextInput());
    states.add(
      _editing(
        page: _page(questions: [_menu, renamed]),
        draft: typed,
      ),
    );
    await settle(tester);
    expect(find.text("What does the sign say?", findRichText: true), findsOneWidget);
    expect(within(sign, waveform), findsOneWidget);
    await gesture.up();
    await settle(tester);
    expect(textOf(tester, sign), "Bread and honey");
    verify(() => cubit.setText(questionId: "sign", text: "Bread and honey")).called(1);
  });

  testWidgets("words for a question that left the page go to Anything else?", (tester) async {
    await pumpPage(tester, draft: typed.withNote(note: "Thanks"));
    final gesture = await hold(tester, sign);
    states.add(
      _editing(
        page: _page(questions: [_menu]),
        draft: PageDraft.empty.withNote(note: "Thanks"),
      ),
    );
    await settle(tester);
    expect(sign, findsNothing);
    await gesture.up();
    await settle(tester);
    expect(textOf(tester, closingNote), "Thanks and honey");
    verify(() => cubit.setNote(note: "Thanks and honey")).called(1);
    verifyNever(
      () => cubit.setText(
        questionId: any(named: "questionId"),
        text: any(named: "text"),
      ),
    );
  });

  testWidgets("words for a page answered elsewhere meanwhile are offered to copy", (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == "Clipboard.setData") {
        if (call.arguments case {"text": final String text}) copied = text;
      }
      return null;
    });
    await pumpPage(tester, draft: typed);
    final gesture = await hold(tester, sign);
    states.add(answeredElsewhere);
    await settle(tester);
    await gesture.up();
    await settle(tester);
    expect(find.text("This is already closed. What you said wasn't added."), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    await tester.tap(find.text("Copy text"));
    await settle(tester);
    expect(find.text("Copied to clipboard"), findsOneWidget);
    await letAlertsGo(tester);
    expect(copied, "and honey");
    verifyNever(
      () => cubit.setText(
        questionId: any(named: "questionId"),
        text: any(named: "text"),
      ),
    );
  });

  testWidgets("each field keeps its own words when the user moves on to the next one", (tester) async {
    final first = Completer<String>();
    final answers = [first.future, Future.value("Soup")];
    transcribe = () => answers.removeAt(0);
    await pumpPage(tester, draft: typed);
    await (await hold(tester, sign)).up();
    await tester.pump();
    final next = await hold(tester, menu);
    expect(within(menu, waveform), findsOneWidget);
    expect(within(sign, find.text("Transcribing...")), findsOneWidget);
    await next.up();
    await settle(tester);
    first.complete("and honey");
    await settle(tester);
    expect(textOf(tester, sign), "Bread and honey");
    expect(textOf(tester, menu), "Soup");
  });

  group("after the user left the page,", () {
    late _Source source;
    late PageDraftRepository drafts;
    late List<PendingPageCubit> opened;
    late Completer<String> transcript;
    final waiting = QuestionPageLookup.pending(page: page, round: QuestionPageRound.whole);

    setUp(() {
      source = _Source(onBridge: waiting);
      drafts = inMemoryPageDraftRepository(authSession: authSession)..save(requestId: "page", draft: typed);
      opened = [];
    });

    PendingPageCubit create() {
      final connection = MockConnectionService();
      when(() => connection.status).thenAnswer((_) => BehaviorSubject.seeded(const ConnectionStatus.disconnected()));
      final cubit = PendingPageCubit(
        source: source,
        drafts: drafts,
        filePreviews: _MockFilePreviewRepository(),
        connectionService: connection,
        fileReferenceOpener: _MockFileReferenceOpenService(),
      );
      opened.add(cubit);
      return cubit;
    }

    /// Also what a cubit closing waits for outside the test's fake time.
    Future<void> settleAll(WidgetTester tester) async {
      await tester.runAsync(pumpEventQueue);
      await settle(tester);
    }

    Future<void> leaveWhileSpeaking(WidgetTester tester) async {
      transcript = Completer<String>();
      transcribe = () => transcript.future;
      await pumpPage(tester, draft: typed, createCubit: create);
      await settle(tester);
      final gesture = await hold(tester, sign);
      rebuild(() => showsPage = false);
      await settle(tester);
      await gesture.up();
      await settleAll(tester);
    }

    testWidgets("words go into its draft while it still waits", (tester) async {
      await pumpPage(tester, draft: typed, createCubit: create);
      await settleAll(tester);
      opened.single.setSecretKey(questionId: "key", key: "fixture");
      await leaveWhileSpeaking(tester);
      final state = opened.single.state;
      expect(state is PageEditing && !state.draft.answers.containsKey("key"), isTrue);
      transcript.complete("and honey");
      await settleAll(tester);
      expect(
        drafts.get(requestId: "page")?.answers,
        typed.withText(questionId: "sign", text: "Bread and honey").answers,
      );
      expect(find.text("Copy text"), findsNothing);
      expect(opened.single.isClosed, isTrue);

      rebuild(() => showsPage = true);
      await settleAll(tester);
      expect(textOf(tester, sign), "Bread and honey");
    });

    testWidgets("a saved recording's words do too", (tester) async {
      await leaveWhileSpeaking(tester);
      transcript.completeError(VoiceTranscriptionError.networkError(innerError: null));
      await settleAll(tester);
      expect(find.text("Recording saved"), findsOneWidget);
      when(() => service.retry(session: any(named: "session"))).thenAnswer((_) async => "and honey");
      await tester.tap(find.text("Retry"));
      await settleAll(tester);
      expect(
        drafts.get(requestId: "page")?.answers,
        typed.withText(questionId: "sign", text: "Bread and honey").answers,
      );
      expect(find.text("Copy text"), findsNothing);
      await letAlertsGo(tester);
    });

    testWidgets("words for a question that left it go to Anything else?", (tester) async {
      await leaveWhileSpeaking(tester);
      source.change(
        to: QuestionPageLookup.pending(
          page: _page(questions: [_menu]),
          round: QuestionPageRound.whole,
        ),
      );
      await settleAll(tester);
      transcript.complete("and honey");
      await settleAll(tester);
      expect(drafts.get(requestId: "page")?.note, "and honey");
    });

    const tooLate = "This is already closed. What you said wasn't added.";
    const pageChanged = "This page has changed. What you said wasn't added.";
    final answered = QuestionPageLookup.answered(
      page: page,
      answers: const [],
      note: null,
      sentEarlier: const [],
      followUp: null,
    );
    for (final (what, changes, title) in [
      ("answered elsewhere", [answered], tooLate),
      ("answered elsewhere and back", [answered, waiting], pageChanged),
    ]) {
      testWidgets("words are offered to copy when it was $what", (tester) async {
        await leaveWhileSpeaking(tester);
        for (final change in changes) {
          source.change(to: change);
          await settleAll(tester);
        }
        transcript.complete("and honey");
        await settleAll(tester);
        expect(find.text("Copy text"), findsOneWidget);
        expect(find.text(title), findsOneWidget);
        expect(drafts.get(requestId: "page"), isNull);
      });
    }

    testWidgets("words go into their field when it is open again, which waits for them", (tester) async {
      await leaveWhileSpeaking(tester);
      rebuild(() => showsPage = true);
      await settle(tester);
      expect(within(sign, find.text("Transcribing...")), findsOneWidget);
      expect(within(menu, find.text("Transcribing...")), findsNothing);
      await tester.tap(find.byKey(const Key("question-page-submit")));
      await settle(tester);
      expect(finishFirst, findsOneWidget, reason: "The page is not sent without them.");
      transcript.complete("and honey");
      await settleAll(tester);
      expect(textOf(tester, sign), "Bread and honey");
      expect(textOf(tester, menu), "");
      expect(find.text("Copy text"), findsNothing);
      expect(opened.first.isClosed, isTrue);
      await letAlertsGo(tester);
    });

    testWidgets("a saved recording waits in its field when it is open again", (tester) async {
      await leaveWhileSpeaking(tester);
      transcript.completeError(VoiceTranscriptionError.networkError(innerError: null));
      await settleAll(tester);
      rebuild(() => showsPage = true);
      await settleAll(tester);
      // The card above the app closes.
      await settle(tester);
      expect(find.text("Recording saved"), findsOneWidget);
      expect(within(sign, find.text("Recording saved")), findsOneWidget);
      await letAlertsGo(tester);
    });

    testWidgets("words are offered to copy when it is open again in a new round", (tester) async {
      await leaveWhileSpeaking(tester);
      for (final change in [answered, waiting]) {
        source.change(to: change);
        await settleAll(tester);
      }
      rebuild(() => showsPage = true);
      await settleAll(tester);
      transcript.complete("and honey");
      await settleAll(tester);
      expect(textOf(tester, sign), "");
      expect(find.text("Copy text"), findsOneWidget);
      expect(find.text(pageChanged), findsOneWidget);
    });

    for (final isKnown in [true, false]) {
      testWidgets(
        "words are offered to copy when it is open again and changed, ${isKnown ? "also" : "not yet"} for the first opening",
        (tester) async {
          await leaveWhileSpeaking(tester);
          final changed = QuestionPageLookup.pending(
            page: _page(questions: [_sign]),
            round: QuestionPageRound.whole,
          );
          if (isKnown) {
            source.change(to: changed);
            await settleAll(tester);
            expect(opened.single.state, isA<PageEditing>().having((state) => state.page, "page", isNot(page)));
          } else {
            source.onBridge = changed;
          }
          rebuild(() => showsPage = true);
          await settleAll(tester);
          transcript.complete("and honey");
          await settleAll(tester);
          expect(textOf(tester, sign), "Bread");
          expect(find.text("Copy text"), findsOneWidget);
          expect(find.text(pageChanged), findsOneWidget);
        },
      );
    }

    testWidgets("signing out drops the words", (tester) async {
      await leaveWhileSpeaking(tester);
      authSession.emit(const AuthState.unauthenticated());
      await settleAll(tester);
      transcript.complete("and honey");
      await settleAll(tester);
      expect(drafts.get(requestId: "page"), isNull);
      expect(find.text("Copy text"), findsNothing);
      expect(opened.single.isClosed, isTrue);
    });
  });

  testWidgets("words for a page that settled and then closed are offered to copy", (tester) async {
    final transcript = Completer<String>();
    transcribe = () => transcript.future;
    await pumpPage(tester, draft: typed);
    await (await hold(tester, sign)).up();
    states.add(answeredElsewhere);
    await settle(tester);
    rebuild(() => showsPage = false);
    await settle(tester);
    transcript.complete("and honey");
    await settle(tester);
    expect(find.text("Copy text"), findsOneWidget);
  });

  /// Has the words for [sign] arrive after its page was answered elsewhere.
  Future<void> loseWords(WidgetTester tester) async {
    await pumpPage(tester, draft: typed);
    final gesture = await hold(tester, sign);
    states.add(answeredElsewhere);
    await settle(tester);
    await gesture.up();
    await settle(tester);
    expect(find.text("Copy text"), findsOneWidget);
  }

  testWidgets("another alert does not take the offered words away", (tester) async {
    await loseWords(tester);
    PregoPopupAlertPresenter.fromOverlayState(tester.state<OverlayState>(find.byType(Overlay).first))
        .show(title: "Saved");
    await settle(tester);
    expect(find.text("Saved"), findsOneWidget);
    await letAlertsGo(tester);
    expect(find.text("Saved"), findsNothing);
    expect(find.text("Copy text"), findsOneWidget);
  });

  testWidgets("signing out takes the offered words away", (tester) async {
    await loseWords(tester);
    authSession.emit(const AuthState.unauthenticated());
    await settle(tester);
    expect(find.text("Copy text"), findsNothing);
  });

  testWidgets("words never go into the page's next round", (tester) async {
    final transcript = Completer<String>();
    transcribe = () => transcript.future;
    await pumpPage(tester, draft: typed);
    await (await hold(tester, sign)).up();
    states.add(answeredElsewhere);
    await settle(tester);
    states.add(_editing(page: page, draft: PageDraft.empty));
    await settle(tester);
    transcript.complete("and honey");
    await settle(tester);
    expect(textOf(tester, sign), "");
    expect(find.text("Copy text"), findsOneWidget);
  });

  testWidgets("words for a choice's note go to Anything else? once the question takes text", (tester) async {
    final transcript = Completer<String>();
    transcribe = () => transcript.future;
    await pumpPage(tester, draft: PageDraft.empty);
    states.add(
      _editing(
        page: _page(questions: [_payment]),
        draft: PageDraft.empty,
      ),
    );
    await settle(tester);
    await (await hold(tester, voiceField(kind: VoiceFieldKind.questionNote, id: "payment"))).up();
    states.add(
      _editing(
        page: _page(
          questions: [_question(id: "payment", title: "How do people pay?", kind: const PageTextInput())],
        ),
        draft: PageDraft.empty,
      ),
    );
    await settle(tester);
    transcript.complete("Card too");
    await settle(tester);
    expect(textOf(tester, closingNote), "Card too");
    verify(() => cubit.setNote(note: "Card too")).called(1);
    verifyNever(
      () => cubit.setQuestionNote(
        questionId: any(named: "questionId"),
        note: any(named: "note"),
      ),
    );
  });

  testWidgets("a recording saved in the closed Refine sheet holds Submit back and stays in reach", (tester) async {
    transcribe = () async => throw VoiceTranscriptionError.networkError(innerError: null);
    await pumpPage(tester, draft: typed);
    await tester.tap(find.byKey(const Key("question-page-refine")));
    await tester.pumpAndSettle();
    await (await hold(tester, voiceField(kind: VoiceFieldKind.refineNote, id: "page"))).up();
    await settle(tester);
    await tester.tap(find.byKey(const Key("question-page-refine-cancel")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("question-page-submit")));
    await settle(tester);
    verifyNever(() => cubit.submit());
    verifyNever(() => cubit.sendAnswers());
    // The card pushes the page down, and the reason shows below it.
    final card = tester.getRect(
      find.ancestor(of: find.text("Recording saved"), matching: find.byType(PregoPopupAlertsNotifications)),
    );
    expect(tester.getRect(find.byType(QuestionPageScreen)).top, greaterThanOrEqualTo(card.bottom));
    expect(
      tester.getRect(find.text("Retry or discard your recording first.")).top,
      greaterThanOrEqualTo(card.bottom),
    );
    await letAlertsGo(tester);

    when(
      () => service.retry(session: any(named: "session")),
    ).thenAnswer((_) async => "Shorter");
    await tester.tap(find.text("Retry"));
    await settle(tester);
    verify(() => cubit.setRefineNote(note: "Shorter")).called(1);
    expect(find.text("Recording saved"), findsNothing);
  });

  group("the hint to retry or discard", () {
    final hint = find.text("Retry or discard your recording first.");

    Future<void> submitTooSoon(WidgetTester tester) async {
      transcribe = () async => throw VoiceTranscriptionError.networkError(innerError: null);
      await pumpPage(tester, draft: typed);
      await (await hold(tester, sign)).up();
      await settle(tester);
      await tester.tap(find.byKey(const Key("question-page-submit")));
      await settle(tester);
      expect(hint, findsOneWidget);
    }

    testWidgets("goes by itself, and the recording stays", (tester) async {
      await submitTooSoon(tester);
      await tester.pump(PregoPopupAlertPresenter.defaultDuration);
      await settle(tester);
      expect(hint, findsNothing);
      expect(find.text("Recording saved"), findsOneWidget);
    });

    for (final action in ["Retry", "Discard"]) {
      testWidgets("goes at once on $action", (tester) async {
        await submitTooSoon(tester);
        when(() => service.retry(session: any(named: "session"))).thenAnswer((_) => Completer<String>().future);
        when(() => service.discard(session: any(named: "session"))).thenAnswer((_) async {});
        await tester.tap(find.text(action));
        await settle(tester);
        expect(hint, findsNothing);
      });
    }
  });

  testWidgets("the cursor stays in view when the card takes room from the page", (tester) async {
    final transcript = Completer<String>();
    transcribe = () => transcript.future;
    await pumpPage(tester, draft: typed, size: const Size(393, 760));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await (await hold(tester, sign)).up();
    // The question leaves before its words fail, and the user types elsewhere.
    states.add(
      _editing(
        page: _page(questions: [_payment, _menu]),
        draft: PageDraft.empty,
      ),
    );
    await settle(tester);
    final box = within(menu, find.byType(EditableText));
    final page = tester.getRect(find.byType(QuestionPageScreen));
    Rect cursor() {
      final editable = tester.state<EditableTextState>(box).renderEditable;
      return editable.getLocalRectForCaret(const TextPosition(offset: 0)).shift(editable.localToGlobal(Offset.zero));
    }

    double barTop() => tester.getTopLeft(find.byKey(const Key("question-page-submit"))).dy;
    // Right above the bar, where the moving page would push it out of view.
    await tester.drag(find.byType(CustomScrollView), Offset(0, barTop() - cursor().bottom - 24));
    await settle(tester);
    await tester.showKeyboard(box);
    await settle(tester);
    final before = cursor();
    expect(before.bottom, inInclusiveRange(barTop() - 60, barTop()));

    transcript.completeError(VoiceTranscriptionError.networkError(innerError: null));
    await settle(tester);
    expect(find.text("Recording saved"), findsOneWidget);
    expect(tester.getRect(find.byType(QuestionPageScreen)).top, greaterThan(page.top));
    expect(cursor().bottom, lessThan(barTop()));
    await letAlertsGo(tester);
  });

  for (final reducedMotion in [false, true]) {
    testWidgets("the card and its space come and go ${reducedMotion ? "at once with reduced motion" : "smoothly"}", (
      tester,
    ) async {
      double pageTop() => tester.getRect(find.byType(QuestionPageScreen)).top;
      final words = Completer<String>();
      transcribe = () => words.future;
      await pumpPage(tester, draft: typed, size: const Size(393, 760), reducedMotion: reducedMotion);
      tester.view.padding = const FakeViewPadding(top: 40);
      await (await hold(tester, sign)).up();
      states.add(answeredElsewhere);
      await settle(tester);
      final title = find.text("Spring market").first;
      double titleTop() => tester.getRect(title).top;
      final (closedPage, closedTitle) = (pageTop(), titleTop());

      Future<List<double>> follow() async {
        final tops = <double>[];
        for (var frame = 0; frame < 25; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          tops.add(titleTop());
        }
        return tops;
      }

      words.complete("and honey");
      await tester.pump();
      final opening = await follow();
      expect(pageTop(), greaterThan(closedPage));
      final open = titleTop();

      tester
          .widget<PregoPopupAlertsNotifications>(
            find.ancestor(of: find.text("Copy text"), matching: find.byType(PregoPopupAlertsNotifications)),
          )
          .onClose
          ?.call();
      await tester.pump();
      if (!reducedMotion) expect(find.text("Copy text"), findsOneWidget, reason: "It leaves with its space.");
      final closing = await follow();
      expect(find.text("Copy text"), findsNothing);
      expect(titleTop(), closedTitle);

      if (reducedMotion) {
        expect({...opening}, {open});
        expect({...closing}, {closedTitle});
      } else {
        expect(opening, orderedEquals([...opening]..sort()), reason: "The page never jumps back.");
        expect(opening.first, lessThan(closedTitle + (open - closedTitle) / 2));
        expect(closing, orderedEquals(([...closing]..sort()).reversed));
        expect(closing.first, greaterThan(closedTitle + (open - closedTitle) / 2));
      }
    });
  }

  testWidgets("a recording saved for a question that left the page can still be retried", (tester) async {
    transcribe = () async => throw VoiceTranscriptionError.networkError(innerError: null);
    await pumpPage(tester, draft: typed);
    await (await hold(tester, sign)).up();
    await settle(tester);
    states.add(
      _editing(
        page: _page(questions: [_menu]),
        draft: PageDraft.empty,
      ),
    );
    await settle(tester);
    when(
      () => service.retry(session: any(named: "session")),
    ).thenAnswer((_) async => "and honey");
    await tester.tap(find.text("Retry"));
    await settle(tester);
    verify(() => cubit.setNote(note: "and honey")).called(1);
  });

  testWidgets("signing out drops what the user says", (tester) async {
    final transcript = Completer<String>();
    transcribe = () => transcript.future;
    await pumpPage(tester, draft: typed);
    await (await hold(tester, sign)).up();
    authSession.emit(const AuthState.unauthenticated());
    rebuild(() => showsPage = false);
    await settle(tester);
    transcript.complete("and honey");
    await settle(tester);
    expect(find.text("Copy text"), findsNothing);
    verifyNever(
      () => cubit.setText(
        questionId: any(named: "questionId"),
        text: any(named: "text"),
      ),
    );
  });

  testWidgets("a touch the system takes away keeps the words", (tester) async {
    await pumpPage(tester, draft: typed);
    final gesture = await hold(tester, sign);
    await gesture.cancel();
    await settle(tester);
    expect(textOf(tester, sign), "Bread and honey");
  });

  testWidgets("the app leaving the screen finishes the recording into its field", (tester) async {
    await pumpPage(tester, draft: typed);
    final gesture = await hold(tester, sign);
    // What the voice service tells a recording then; the finger is still down.
    liveEvents.add(const VoiceTakenOver());
    await settle(tester);
    expect(textOf(tester, sign), "Bread and honey");
    await gesture.up();
  });

  testWidgets("without a network the recording waits with Retry and Discard, fitting a narrow phone", (tester) async {
    transcribe = () async => throw VoiceTranscriptionError.networkError(innerError: null);
    await pumpPage(tester, draft: typed, size: const Size(320, 2600), textScale: 2);
    await (await hold(tester, sign)).up();
    await settle(tester);
    expect(within(sign, find.text("Recording saved")), findsOneWidget);
    expect(tester.takeException(), isNull, reason: "Nothing overflows.");
    await tester.tap(find.byKey(const Key("question-page-submit")));
    await settle(tester);
    expect(find.text("Retry or discard your recording first."), findsOneWidget);
    verifyNever(() => cubit.sendAnswers());
    await letAlertsGo(tester);
    when(
      () => service.retry(session: any(named: "session")),
    ).thenAnswer((_) async => "and honey");
    await tester.tap(within(sign, find.text("Retry")));
    await settle(tester);
    expect(textOf(tester, sign), "Bread and honey");

    await (await hold(tester, menu)).up();
    await settle(tester);
    await tester.tap(within(menu, find.text("Discard")));
    await settle(tester);
    expect(find.text("Recording saved"), findsNothing);
    expect(textOf(tester, menu), "");
    expect(tester.takeException(), isNull);
  });

  testWidgets("sending scrolls to the first recording that waits, on a page longer than the screen", (tester) async {
    transcribe = () async => throw VoiceTranscriptionError.networkError(innerError: null);
    await pumpPage(tester, draft: typed, size: const Size(375, 560));
    final submit = find.byKey(const Key("question-page-submit"));
    final list = find.byType(CustomScrollView);

    for (final field in [menu, sign]) {
      await tester.ensureVisible(field);
      await settle(tester);
      await (await hold(tester, field)).up();
      await settle(tester);
      await letAlertsGo(tester);
    }
    await tester.fling(list, const Offset(0, -2000), 5000);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(sign).dy, lessThan(tester.getTopLeft(list).dy));

    await tester.tap(submit);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(tester.getTopLeft(sign).dy, greaterThanOrEqualTo(tester.getTopLeft(list).dy));
    expect(tester.getBottomLeft(sign).dy, lessThanOrEqualTo(tester.getBottomLeft(list).dy));
  });

  testWidgets("the server's limit on recordings says to wait", (tester) async {
    transcribe = () async => throw VoiceTranscriptionError.retryableServerError(statusCode: 429, innerError: null);
    await pumpPage(tester, draft: typed);
    await (await hold(tester, sign)).up();
    await settle(tester);
    expect(
      within(sign, find.text("Too many recordings in a short time. Wait a minute, then try again.")),
      findsOneWidget,
    );
    expect(within(sign, find.text("Retry")), findsOneWidget);
  });

  testWidgets("the refine message is spoken in its sheet, which waits for the words", (tester) async {
    await pumpPage(tester, draft: typed);
    await tester.tap(find.byKey(const Key("question-page-refine")));
    await tester.pumpAndSettle();
    final note = voiceField(kind: VoiceFieldKind.refineNote, id: "page");
    final gesture = await hold(tester, note);
    await tester.tap(find.byKey(const Key("question-page-refine-confirm")));
    await settle(tester);
    expect(finishFirst, findsOneWidget);
    await gesture.up();
    await letAlertsGo(tester);
    verify(() => cubit.setRefineNote(note: "and honey")).called(1);
    await tester.tap(find.byKey(const Key("question-page-refine-confirm")));
    await tester.pumpAndSettle();
    verify(() => cubit.refine(note: "and honey")).called(1);
  });

  testWidgets("closing the refine sheet while the user speaks keeps the words in it", (tester) async {
    await pumpPage(tester, draft: typed);
    await tester.tap(find.byKey(const Key("question-page-refine")));
    await tester.pumpAndSettle();
    final gesture = await hold(tester, voiceField(kind: VoiceFieldKind.refineNote, id: "page"));
    await tester.tap(find.byKey(const Key("question-page-refine-cancel")));
    await settle(tester);
    await gesture.up();
    await tester.pumpAndSettle();
    verify(() => cubit.setRefineNote(note: "and honey")).called(1);
    await tester.tap(find.byKey(const Key("question-page-refine")));
    await tester.pumpAndSettle();
    expect(textOf(tester, voiceField(kind: VoiceFieldKind.refineNote, id: "page")), "and honey");
  });

  testWidgets("the reject reason is spoken in its sheet", (tester) async {
    await pumpPage(tester, draft: typed);
    await tester.tap(find.byKey(const Key("question-page-menu")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("question-page-reject")));
    await tester.pumpAndSettle();
    await (await hold(tester, voiceField(kind: VoiceFieldKind.rejectNote, id: "page"))).up();
    await settle(tester);
    verify(() => cubit.setRejectNote(note: "and honey")).called(1);
    await tester.tap(find.byKey(const Key("question-page-reject-confirm")));
    await tester.pumpAndSettle();
    verify(() => cubit.reject(note: "and honey")).called(1);
  });
}
