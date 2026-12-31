import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../helpers/composer_attachment_dispatcher_fixture.dart";

class _MockVoiceInputCubit() extends MockCubit<VoiceInputState> implements VoiceInputCubit;

class _MockSessionDetailCubit() extends MockCubit<SessionDetailState> implements SessionDetailCubit;

void main() {
  setUpAll(() {
    registerFallbackValue(ComposerDraft.typed(text: ""));
    registerFallbackValue(<ComposerAttachment>[]);
  });

  /// Pumps a loaded composer holding "half typed", inside [wrap], and returns
  /// the states to push and the draft the cubit reports.
  Future<
    ({
      StreamController<SessionDetailState> states,
      SessionDetailLoaded initial,
      ValueNotifier<ComposerDraft> draft,
      _MockSessionDetailCubit cubit,
    })
  >
  pumpComposer(WidgetTester tester, {required Widget Function(Widget child) wrap}) async {
    final draft = ValueNotifier(ComposerDraft.typed(text: "half typed"));
    addTearDown(draft.dispose);
    final voiceCubit = _MockVoiceInputCubit();
    addTearDown(voiceCubit.close);
    whenListen(voiceCubit, const Stream<VoiceInputState>.empty(), initialState: const VoiceInputState.idle());
    when(() => voiceCubit.amplitudeStream).thenAnswer((_) => const Stream<double>.empty());

    final provider = testProviderListResponse().items.first;
    final initial = SessionDetailLoaded(
      interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
      messages: const [],
      launchHandoff: null,
      olderMessagesCursor: null,
      userMessagesBeforeOldest: null,
      promptBeforeOldest: null,
      promptIndex: null,
      streamingText: const {},
      sessionStatus: const SessionStatus.idle(),
      pendingQuestions: const [],
      pendingPermissions: const [],
      sessionTitle: "Session",
      session: testConstSession,
      pluginId: "claude",
      supportsPromptAttachments: true,
      supportsFileUploads: false,
      offersSessionMcp: true,
      sideQuestions: SideQuestionAvailability.unresolved,
      assistantAgentModel: null,
      children: const [],
      childStatuses: const {},
      isRootSession: true,
      isArchived: false,
      queuedMessages: const [],
      bridgePromptAttachments: const {},
      localSend: const LocalSendPhase.idle(),
      availableAgents: [testAgentInfo()],
      availableProviders: [provider],
      availableCommands: const [],
      selectedAgent: "coder",
      selectedAgentModel: AgentModel(providerID: provider.id, modelID: "model", variant: null),
      promptDefaults: null,
      fastMode: false,
      stagedCommand: null,
      isRefreshing: false,
      cannotContinueMessage: null,
      namesCommandInvocations: false,
      account: null,
      computerAccountEmail: null,
    );

    final detailStates = StreamController<SessionDetailState>();
    addTearDown(detailStates.close);
    final detailCubit = _MockSessionDetailCubit();
    addTearDown(detailCubit.close);
    whenListen(detailCubit, detailStates.stream, initialState: initial);
    when(() => detailCubit.composerDraft).thenAnswer((_) => draft.value);
    when(() => detailCubit.saveComposerDraft(draft: any(named: "draft"))).thenReturn(null);
    when(detailCubit.clearComposerDraft).thenReturn(null);
    when(() => detailCubit.restoredAttachments).thenReturn(const []);
    when(detailCubit.acknowledgeRestoredAttachments).thenReturn(null);
    when(() => detailCubit.trackComposerAttachments(attachments: any(named: "attachments"))).thenReturn(null);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<VoiceInputCubit>.value(value: voiceCubit),
            BlocProvider<SessionDetailCubit>.value(value: detailCubit),
          ],
          child: ComposerPresentationScope(
            voiceSupport: ComposerVoiceSupport.supported,
            inputMode: ChatInputMode.textFirst,
            isKeyboardVisible: false,
            sendKeyPolicy: ComposerSendKeyPolicy.modifierEnterSends,
            presentation: ComposerPresentation.pointer,
            attachmentDispatcher: () => composerAttachmentDispatcherForTest(
              filePicker: const NoOpComposerFilePicker(),
              downscaleBuilder: const ComposerImageDownscaleBuilder(),
              bridgeIsLocal: false,
            ),
            imageClipboard: _NoOpImageClipboard.new,
            fileClipboard: null,
            droppedPaths: null,
            attachKind: ComposerAttachKind.photosAndFiles,
            child: SessionDetailPresentationScope(
              messageImageRepository: () => throw UnimplementedError(),
              sessionRepository: () => throw UnimplementedError(),
              createPendingPageCubit: ({required requestId, required sessionId}) =>
                  throw StateError("Unused fixture page"),
              createPendingFormCubit: ({required requestId, required sessionId}) => throw UnimplementedError(),
              createFilePreviewCubit: ({required reference}) => throw UnimplementedError(),
              createExternalActionCubit: ({required requestId, required sessionId}) => throw UnimplementedError(),
              openExternalLink: ({required url, required mode}) async => true,
              openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
              returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
              openHarnessSettings: () {},
              openBridgeSettings: () {},
              openSideChat: null,
              child: wrap(
                Scaffold(
                  body: BlocBuilder<SessionDetailCubit, SessionDetailState>(
                    builder: (context, state) => Align(
                      alignment: Alignment.bottomCenter,
                      child: SessionDetailComposerControls(
                        projectId: "project-1",
                        sessionId: "session-1",
                        source: LoadedSessionComposerSource(state: state is SessionDetailLoaded ? state : initial),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return (states: detailStates, initial: initial, draft: draft, cubit: detailCubit);
  }

  // A session can end with the next frame, which closes the chat.
  testWidgets("each letter reaches the draft as it is typed, not at the next frame", (tester) async {
    final composer = await pumpComposer(tester, wrap: (child) => child);
    await tester.showKeyboard(find.byType(TextField));

    tester.testTextInput.updateEditingValue(const TextEditingValue(text: "half typed, one more"));
    await tester.idle();

    final saved = verify(() => composer.cubit.saveComposerDraft(draft: captureAny(named: "draft"))).captured.last;
    expect(saved, isA<ComposerDraft>().having((draft) => draft.text, "text", "half typed, one more"));
  });

  testWidgets("a stop's restoration puts the returned messages into the open composer", (tester) async {
    final composer = await pumpComposer(tester, wrap: (child) => child);
    expect(find.text("half typed"), findsOneWidget);
    clearInteractions(composer.cubit);

    // The stop folded the queued message ahead of what the composer held.
    composer.draft.value = ComposerDraft.typed(text: "steer it\n\nhalf typed");
    composer.states.add(composer.initial.copyWith(composerRestorations: 1));
    await tester.pump();
    await tester.pump();

    expect(find.text("steer it\n\nhalf typed"), findsOneWidget);
    verify(composer.cubit.acknowledgeRestoredAttachments).called(1);
  });

  testWidgets("text landing in a Sesori chat that takes the keyboard focuses the composer at its end", (tester) async {
    final composer = await pumpComposer(
      tester,
      wrap: (child) => SesoriChatActions(
        openAnsweredPages: ({required pageIds}) {},
        openTodo: ({required todoId}) {},
        openSettledTodos: ({required todoIds}) {},
        undoSkillShare: ({required skillId}) async => SkillShareUndo.undone,
        createPendingPageCubit: ({required pageId}) => throw UnimplementedError("Question pages are not under test"),
        composerTakesKeyboard: true,
        child: child,
      ),
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    final field = find.byType(EditableText);
    expect(tester.widget<EditableText>(field).focusNode.hasFocus, isFalse);

    composer.draft.value = ComposerDraft.typed(text: "half typed About SEO: ");
    composer.states.add(composer.initial.copyWith(composerRestorations: 1));
    await tester.pump();
    await tester.pump();

    final editable = tester.widget<EditableText>(field);
    expect(editable.focusNode.hasFocus, isTrue);
    expect(editable.controller.selection, const TextSelection.collapsed(offset: 22));
  });

  testWidgets("Sesori's chat offers no slash commands, while an ordinary session does", (tester) async {
    await pumpComposer(tester, wrap: (child) => child);
    expect(find.byIcon(TablerRegular.slash), findsOneWidget);

    await pumpComposer(
      tester,
      wrap: (child) => SesoriChatActions(
        openAnsweredPages: ({required pageIds}) {},
        openTodo: ({required todoId}) {},
        openSettledTodos: ({required todoIds}) {},
        undoSkillShare: ({required skillId}) async => SkillShareUndo.undone,
        createPendingPageCubit: ({required pageId}) => throw UnimplementedError("Question pages are not under test"),
        composerTakesKeyboard: false,
        child: child,
      ),
    );
    expect(find.byIcon(TablerRegular.slash), findsNothing);
  });
}

class _NoOpImageClipboard() implements ImageClipboard {
  @override
  Future<Uint8List?> readImage() async => null;

  @override
  Future<void> writeImage({required Uint8List bytes}) async {}
}
