import "dart:async";
import "dart:convert";
import "dart:math" as math;

import "package:bloc_test/bloc_test.dart";
import "package:clock/clock.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/agent_message_sheet.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/agent_talk_row.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/compaction_part_widget.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/handoff_card.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/handoff_marker_row.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/invocation_card.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/sent_bubble_landing.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/sesori_failure_card.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/sesori_notice_card.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/side_chat_merged_row.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_jump_notifier.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_motion.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_prompt_slot.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_sticky_layout.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_sticky_prompt_overlay.dart";
import "package:sesori_app_ui/src/widgets/chat_link.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/components/menus/anchored_spotlight_backdrop.dart";
import "package:theme_prego/module_prego.dart";

class const _SessionDetailMessageListHarness({
  super.key,
  required final List<MessageWithParts> initialMessages,
  required final Map<String, String> initialStreamingText,
  final List<QueuedSessionSubmission> initialQueuedMessages = const [],
  final List<QueuedSessionPrompt> initialBridgeQueuedPrompts = const [],
  final String? initialRetryErrorMessage,
  final Future<void> Function()? onLoadOlderMessages,
  final List<SessionPromptIndexEntry>? initialPromptIndex,
  final SessionPromptBefore? promptBefore,
  final Future<LoadThroughOutcome> Function({required String messageId, required int seq})? onLoadThrough,
  final TargetPlatform? platform,

  /// The app's scrolling, such as a desktop shell's with its scrollbar track.
  final ScrollBehavior? scrollBehavior,
  final EdgeInsets systemGestureInsets = EdgeInsets.zero,
  final double topInset = 0,
  final SessionLaunchHandoff? launchHandoff,
  final DateTime? launchStartedAt,
  final List<LaunchFollowUp> launchFollowUps = const [],
  final PromptTurnShapes promptTurnShapes = const PromptTurnShapes(),
  final SessionForkOrigin? forkedFrom,
  final void Function({required String sessionId, required String? sessionTitle})? onOpenForkOrigin,
  final void Function({required MessageWithParts message, required MessageEditRefusal? refusal})? onEditMessage,

  /// The chat's project; null as a list without one.
  final String? projectId,
}) extends StatefulWidget {
  @override
  State<_SessionDetailMessageListHarness> createState() => _SessionDetailMessageListHarnessState();
}

class _SessionDetailMessageListHarnessState() extends State<_SessionDetailMessageListHarness> {
  late List<MessageWithParts> _messages;
  late Map<String, String> _streamingText;
  late List<QueuedSessionSubmission> _queuedMessages;
  late List<QueuedSessionPrompt> _bridgeQueuedPrompts;
  LocalSendPhase _localSend = const LocalSendPhase.idle();
  int retriedFailedSends = 0;
  List<AwaitingBridgeSubmission> _awaitingBridgeSubmissions = const [];
  Map<String, List<ComposerAttachment>> _bridgePromptAttachments = const {};
  final List<String> cancelledBridgePromptIds = [];
  final List<String> retriedBridgePromptIds = [];
  final List<String> editedPromptIds = [];
  Set<String> lockedPromptIds = const {};
  Set<String> removingBridgePromptIds = const {};
  late String? _retryErrorMessage;
  bool _isBusy = false;
  bool _mainAgentRunning = false;
  List<ActiveSessionBackgroundCommand> _backgroundCommands = const [];
  Set<String> _stoppingBackgroundCommandIds = const {};
  final List<List<String>> stopBackgroundCommandTaps = [];
  List<Session> _children = const [];
  Map<String, SessionStatus> _childStatuses = const {};
  bool _isLoadingOlderMessages = false;
  bool _hasOlderMessages = true;
  bool _isRefreshing = false;
  late List<SessionPromptIndexEntry>? _promptIndex = widget.initialPromptIndex;
  String? lastCancelledQueuedPromptId;

  late PromptTurnShapes _promptTurnShapes = widget.promptTurnShapes;
  InterruptedTurnView _interruptedTurn = const InterruptedTurnView.absent();
  FailedTurnView _failedTurn = const FailedTurnView.absent();
  int continueTaps = 0;

  void setPromptTurnShapes(PromptTurnShapes shapes) => setState(() => _promptTurnShapes = shapes);

  void setFailedTurn(FailedTurnView turn) => setState(() => _failedTurn = turn);

  void setInterruptedTurn(InterruptedTurnView turn) => setState(() => _interruptedTurn = turn);

  void setPromptIndex(List<SessionPromptIndexEntry>? index) {
    setState(() => _promptIndex = index);
  }

  /// The focal points of the pinches in that asked for the Prompts screen.
  final List<Offset> pinchIns = [];

  final currentPromptId = ValueNotifier<String?>(null);
  final jumpNotifier = TranscriptJumpNotifier();

  @override
  void dispose() {
    currentPromptId.dispose();
    jumpNotifier.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _messages = widget.initialMessages;
    _streamingText = widget.initialStreamingText;
    _queuedMessages = widget.initialQueuedMessages;
    _bridgeQueuedPrompts = widget.initialBridgeQueuedPrompts;
    _retryErrorMessage = widget.initialRetryErrorMessage;
    _launchHandoff = widget.launchHandoff;
    _launchFollowUps = widget.launchFollowUps;
  }

  late List<LaunchFollowUp> _launchFollowUps;
  final List<String> retriedLaunchFollowUpIds = [];
  final List<String> removedLaunchFollowUpIds = [];

  /// The bridge lists the first message and releases the launch bubble in the
  /// same build, as the detail cubit emits it.
  void releaseLaunchTo({required List<QueuedSessionPrompt> prompts}) {
    setState(() {
      _bridgeQueuedPrompts = prompts;
      _launchHandoff = null;
    });
  }

  void setLaunchFollowUps(List<LaunchFollowUp> followUps) {
    setState(() => _launchFollowUps = followUps);
  }

  /// Mirrors the cubit parking an accepted launch follow-up: it leaves the
  /// launch's unsent list and joins the parked sends in one emission.
  void acceptLaunchFollowUp({required String promptId}) {
    setState(() {
      final accepted = _launchFollowUps.where((followUp) => followUp.submission.promptId == promptId);
      _awaitingBridgeSubmissions = [
        ..._awaitingBridgeSubmissions,
        for (final followUp in accepted) (submission: followUp.submission, since: clock.now()),
      ];
      _launchFollowUps = [..._launchFollowUps.where((followUp) => followUp.submission.promptId != promptId)];
    });
  }

  late SessionLaunchHandoff? _launchHandoff;

  /// The first message's echo arrives and releases the launch bubble in the
  /// same build, as the detail cubit emits it.
  void echoLaunch(MessageWithParts message) {
    setState(() {
      _messages = [..._messages, message];
      _launchHandoff = null;
    });
  }

  void startLoadingOlderMessages() {
    setState(() => _isLoadingOlderMessages = true);
  }

  void finishLoadingOlderMessages() {
    setState(() => _isLoadingOlderMessages = false);
  }

  void prependOlderMessages({required List<MessageWithParts> older, required bool hasOlderMessages}) {
    setState(() {
      _messages = [...older, ..._messages];
      _isLoadingOlderMessages = false;
      _hasOlderMessages = hasOlderMessages;
    });
  }

  void appendNewestMessage(MessageWithParts message) {
    setState(() => _messages = [..._messages, message]);
  }

  void removeMessage(String messageId) {
    setState(() => _messages = [..._messages.where((m) => m.info.id != messageId)]);
  }

  void replaceMessages(List<MessageWithParts> messages) {
    setState(() => _messages = messages);
  }

  void updateStreamingText({required String partId, required String text}) {
    setState(() => _streamingText = {..._streamingText, partId: text});
  }

  String? _editingMessageId;

  void setEditingMessage(String? messageId) => setState(() => _editingMessageId = messageId);

  void setBusy(bool isBusy) {
    setState(() => _isBusy = isBusy);
  }

  void setMainAgentRunning(bool running) {
    setState(() => _mainAgentRunning = running);
  }

  void setBackgroundCommands({required List<ActiveSessionBackgroundCommand> commands, required Set<String> stopping}) {
    setState(() {
      _backgroundCommands = commands;
      _stoppingBackgroundCommandIds = stopping;
    });
  }

  void setChildren({required List<Session> children, required Map<String, SessionStatus> childStatuses}) {
    setState(() {
      _children = children;
      _childStatuses = childStatuses;
    });
  }

  void clearStreamingText() {
    setState(() => _streamingText = const {});
  }

  void setRetryErrorMessage(String? message) {
    setState(() => _retryErrorMessage = message);
  }

  void setRefreshing({required bool refreshing}) {
    setState(() => _isRefreshing = refreshing);
  }

  void cancelQueuedMessage({required String promptId}) {
    lastCancelledQueuedPromptId = promptId;
    setState(() => _queuedMessages = [..._queuedMessages.where((message) => message.promptId != promptId)]);
  }

  void enqueueSubmission(QueuedSessionSubmission submission) {
    jumpNotifier.returnToLatest();
    setState(() => _queuedMessages = [..._queuedMessages, submission]);
  }

  void sendDirectly(QueuedSessionSubmission submission) {
    jumpNotifier.returnToLatest();
    setState(() => _localSend = LocalSendPhase.sending(submission: submission));
  }

  void beginSending() {
    setState(() {
      _localSend = LocalSendPhase.sending(submission: _queuedMessages.first);
      _queuedMessages = _queuedMessages.sublist(1);
    });
  }

  void failSending({String? reason}) => failSendingWith(failure: PromptSendFailure.rejected(reason: reason));

  void failSendingWith({required PromptSendFailure failure}) {
    if (_localSend case LocalSendSending(:final submission)) {
      setState(() => _localSend = LocalSendPhase.failed(submission: submission, failure: failure));
    }
  }

  void acceptSendingSubmission() {
    if (_localSend case LocalSendSending(:final submission)) {
      setState(() {
        _awaitingBridgeSubmissions = [..._awaitingBridgeSubmissions, (submission: submission, since: null)];
        _localSend = const LocalSendPhase.idle();
      });
    }
  }

  /// Mirrors the cubit parking a send the bridge accepted, as an edit's is.
  void parkAccepted(QueuedSessionSubmission submission) {
    setState(() => _awaitingBridgeSubmissions = [..._awaitingBridgeSubmissions, (submission: submission, since: null)]);
  }

  /// Mirrors the cubit settling a parked send once its echo lands.
  void echoParked({required String promptId, required MessageWithParts message}) {
    setState(() {
      _messages = [..._messages, message];
      _awaitingBridgeSubmissions = [
        ..._awaitingBridgeSubmissions.where((item) => item.submission.promptId != promptId),
      ];
    });
  }

  void updateBridgeQueue({
    required List<QueuedSessionPrompt> prompts,
    required Map<String, List<ComposerAttachment>> attachments,
  }) {
    setState(() {
      _bridgeQueuedPrompts = prompts;
      _bridgePromptAttachments = attachments;
      final bridgeIds = prompts.map((prompt) => prompt.id).toSet();
      _queuedMessages = _queuedMessages.where((submission) => !bridgeIds.contains(submission.promptId)).toList();
      _awaitingBridgeSubmissions = _awaitingBridgeSubmissions
          .where((item) => !bridgeIds.contains(item.submission.promptId))
          .toList();
      if (_localSend case LocalSendSending(:final submission) when bridgeIds.contains(submission.promptId)) {
        _localSend = const LocalSendPhase.idle();
      }
    });
  }

  void replaceFirstQueuedSubmission(QueuedSessionSubmission submission) {
    setState(() => _queuedMessages = [submission, ..._queuedMessages.skip(1)]);
  }

  /// Mirrors the cubit's atomic queued→sent swap: the delivered user message
  /// lands and the bridge entry leaves in one state emission.
  void deliverBridgePrompt({
    required String promptId,
    required MessageWithParts message,
    required int insertionIndex,
  }) {
    setState(() {
      _messages = [..._messages]..insert(insertionIndex, message);
      _bridgeQueuedPrompts = [..._bridgeQueuedPrompts.where((prompt) => prompt.id != promptId)];
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(platform: widget.platform, extensions: [PregoDesignSystem.light]),
      darkTheme: ThemeData(platform: widget.platform, extensions: [PregoDesignSystem.dark]),
      scrollBehavior: widget.scrollBehavior,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(systemGestureInsets: widget.systemGestureInsets),
        child: SentBubbleLanding(child: child ?? const SizedBox.shrink()),
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SessionDetailMessageList(
          onEditMessage: widget.onEditMessage,
          forkedFrom: widget.forkedFrom,
          onOpenForkOrigin: widget.onOpenForkOrigin ?? ({required sessionId, required sessionTitle}) {},
          editingMessageId: _editingMessageId,
          bridgeQueuedPrompts: _bridgeQueuedPrompts,
          bridgePromptAttachments: _bridgePromptAttachments,
          onRetryBridgeQueuedPrompt: retriedBridgePromptIds.add,
          removingBridgePromptIds: removingBridgePromptIds,
          onCancelBridgeQueuedPrompt: (promptId) {
            cancelledBridgePromptIds.add(promptId);
            setState(
              () => _bridgeQueuedPrompts = [..._bridgeQueuedPrompts.where((prompt) => prompt.id != promptId)],
            );
          },
          projectId: widget.projectId,
          onLoadOlderMessages: _hasOlderMessages ? widget.onLoadOlderMessages : null,
          promptBefore: widget.promptBefore,
          promptIndex: _promptIndex,
          onLoadThrough:
              widget.onLoadThrough ?? ({required messageId, required seq}) async => const LoadThroughFailed(),
          messages: _messages,
          localSend: _localSend,
          harnessName: "OpenCode",
          launchHandoff: _launchHandoff,
          launchStartedAt: widget.launchStartedAt ?? widget.launchHandoff?.startedAt,
          onRetryFailedSend: ({required promptId}) {
            if (_localSend case LocalSendFailed(:final submission) when submission.promptId == promptId) {
              setState(() {
                retriedFailedSends++;
                _localSend = LocalSendPhase.sending(submission: submission);
              });
            }
          },
          onRemoveFailedSend: ({required promptId}) => setState(() => _localSend = const LocalSendPhase.idle()),
          launchFollowUps: _launchFollowUps,
          onRetryLaunchFollowUp: ({required promptId}) => retriedLaunchFollowUpIds.add(promptId),
          onRemoveLaunchFollowUp: ({required promptId}) => removedLaunchFollowUpIds.add(promptId),
          awaitingBridgeSubmissions: _awaitingBridgeSubmissions,
          queuedMessages: _queuedMessages,
          lockedPromptIds: lockedPromptIds,
          isLoadingOlderMessages: _isLoadingOlderMessages,
          isRefreshing: _isRefreshing,
          currentPromptId: currentPromptId,
          jumpNotifier: jumpNotifier,
          onPinchIn: ({required focalPoint}) => pinchIns.add(focalPoint),
          topInset: widget.topInset,
          streamingText: _streamingText,
          children: _children,
          childStatuses: _childStatuses,
          isBusy: _isBusy,
          mainAgentRunning: _mainAgentRunning,
          backgroundCommands: _backgroundCommands,
          stoppingBackgroundCommandIds: _stoppingBackgroundCommandIds,
          onStopBackgroundCommands: ({required commandIds}) => stopBackgroundCommandTaps.add(commandIds),
          interruptedTurn: _interruptedTurn,
          failedTurn: _failedTurn,
          onContinueTurn: ({required afterMessageId}) async {
            continueTaps++;
            // Answers as the cubit does: the refusal of the live turn, when the tapped one still is it.
            return switch ((_failedTurn, _interruptedTurn)) {
              (FailedTurnShown(:final messageId, :final continueRefusal), _) when messageId == afterMessageId =>
                continueRefusal,
              (_, InterruptedTurnShown(afterMessageId: final id, :final continueRefusal)) when id == afterMessageId =>
                continueRefusal,
              _ => TurnContinueRefusal.noTurnToContinue,
            };
          },
          retryErrorMessage: _retryErrorMessage,
          onCancelQueuedMessage: cancelQueuedMessage,
          onEditUnsentMessage: ({required promptId}) => editedPromptIds.add(promptId),
          promptTurnShapes: _promptTurnShapes,
        ),
      ),
    );
  }
}

MessageWithParts _message({
  required String messageId,
  required String role,
  required String text,
  String? partId,
  int? createdAtMs,
  String? promptId,
}) {
  final resolvedPartId = partId ?? "$messageId-part";
  final time = createdAtMs == null ? null : MessageTime(created: createdAtMs, completed: null);

  final info = role == "user"
      ? Message.user(
          invocation: null,
          handoff: null,
          promptId: promptId,
          id: messageId,
          sessionID: "session-1",
          agent: null,
          time: time,
        )
      : Message.assistant(
          id: messageId,
          sessionID: "session-1",
          agent: null,
          modelID: null,
          providerID: null,
          time: time,
          notice: null,
        );
  return MessageWithParts(
    info: info,
    parts: [
      MessagePart.text(
        id: resolvedPartId,
        sessionID: "session-1",
        messageID: messageId,
        text: text,
      ),
    ],
  );
}

MessageWithParts _automatedMessage({
  required String messageId,
  required String text,
  required MessageSender sender,
}) {
  return MessageWithParts(
    info: Message.assistant(
      id: messageId,
      sessionID: "session-1",
      agent: null,
      modelID: null,
      providerID: null,
      sender: sender,
      time: null,
      notice: null,
    ),
    parts: [
      MessagePart.text(
        id: "$messageId-part",
        sessionID: "session-1",
        messageID: messageId,
        text: text,
      ),
    ],
  );
}

const _emptyUserMessage = MessageWithParts(
  info: Message.user(
    invocation: null,
    handoff: null,
    promptId: null,
    id: "empty-user",
    sessionID: "session-1",
    agent: null,
    time: null,
  ),
  parts: <MessagePart>[],
);

List<MessageWithParts> _userMessages({required int count}) {
  return List.generate(
    count,
    (index) => _message(
      messageId: "user-$index",
      role: "user",
      text: _multilineText(label: "Message $index", lines: 8),
    ),
  );
}

/// [count] one-line user messages, ids prefixed by [prefix].
List<MessageWithParts> _page({required String prefix, required int count}) => [
  for (var index = 0; index < count; index++)
    _message(messageId: "$prefix-$index", role: "user", text: "$prefix message $index"),
];

String _multilineText({required String label, required int lines}) {
  return List.generate(lines, (index) => "$label line $index").join("\n");
}

/// Eight tall turns, with the prompt of turn [id] replaced by [text].
List<MessageWithParts> _turnsWithPrompt({required String id, required String text}) => [
  for (final message in _turns(count: 8, promptLines: 40, answers: 4, paragraphs: 24))
    if (message.info.id == id) _message(messageId: id, role: "user", text: text) else message,
];

/// A prompt whose blocks each render taller than a line of body text.
const _markdownPrompt = '''
**Refactor** the parser

| field | type |
|---|---|
| id | String |
| name | String |

```dart
void main() {
  print("parsed");
}
```

![diagram](https://example.com/diagram.png)
''';

/// A prompt that is one short fenced code block.
const _fencedPrompt = '''
```dart
void main() {}
```
''';

/// A prompt whose words carry Markdown syntax around them.
const _decoratedPrompt = "Fix **bold** and `code` in [the spec](https://example.com/spec)";

const _listViewKey = Key("session-detail-message-list-view");
const _jumpToLatestKey = Key("session-detail-jump-to-latest");

Finder _messageKey(String messageId) => find.byKey(ValueKey(messageId));

ScrollPosition _position(WidgetTester tester) {
  final controller = tester.widget<ListView>(find.byKey(_listViewKey)).controller;
  return (controller ?? fail("The message list has no scroll controller.")).position;
}

extension on GlobalKey<_SessionDetailMessageListHarnessState> {
  /// The mounted harness state; fails the test when the harness is not on screen.
  _SessionDetailMessageListHarnessState get harness => currentState ?? fail("The harness is not mounted.");
}

Future<void> _pumpListUpdate(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

Future<void> _sendPointerScroll({required WidgetTester tester, required Finder target, required Offset delta}) async {
  final pointer = TestPointer(1, PointerDeviceKind.mouse);
  await tester.sendEventToBinding(pointer.hover(tester.getCenter(target)));
  await tester.pump();
  await tester.sendEventToBinding(pointer.scroll(delta));
}

const _topInset = 40.0;

/// [count] turns, each a prompt of [promptLines] lines answered by [answers]
/// messages of [paragraphs] paragraphs.
List<MessageWithParts> _turns({
  required int count,
  required int promptLines,
  required int answers,
  required int paragraphs,
}) => [
  for (var turn = 0; turn < count; turn++) ...[
    _message(
      messageId: "u$turn",
      role: "user",
      text: _multilineText(label: "Prompt $turn", lines: promptLines),
    ),
    for (var answer = 0; answer < answers; answer++)
      _message(
        messageId: "a$turn-$answer",
        role: "assistant",
        text: List.generate(paragraphs, (index) => "Answer $turn.$answer, paragraph $index").join("\n\n"),
      ),
  ],
];

Future<_SessionDetailMessageListHarnessState> _pumpTurns(
  WidgetTester tester, {
  required List<MessageWithParts> messages,
  PromptTurnShapes promptTurnShapes = const PromptTurnShapes(),
  void Function({required MessageWithParts message, required MessageEditRefusal? refusal})? onEditMessage,
}) async {
  await tester.pumpWidget(
    _SessionDetailMessageListHarness(
      initialMessages: messages,
      initialStreamingText: const {},
      topInset: _topInset,
      promptTurnShapes: promptTurnShapes,
      onEditMessage: onEditMessage,
    ),
  );
  await tester.pumpAndSettle();
  return tester.state<_SessionDetailMessageListHarnessState>(find.byType(_SessionDetailMessageListHarness));
}

/// Shows [messages] as [_pumpTurns] does, as the desktop shell presents them:
/// under a pointer, on a session page that can show a prompt's attachments.
Future<void> _pumpPointerTurns(
  WidgetTester tester, {
  required List<MessageWithParts> messages,
  PromptTurnShapes promptTurnShapes = const PromptTurnShapes(),
}) async {
  await tester.pumpWidget(
    PregoInteractionScope(
      mode: PregoInteractionMode.pointer,
      child: _presented(
        createPendingPageCubit: _unusedPage,
        child: _SessionDetailMessageListHarness(
          initialMessages: messages,
          initialStreamingText: const {},
          topInset: _topInset,
          promptTurnShapes: promptTurnShapes,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _MockPendingPageCubit() extends MockCubit<PendingPageState> implements PendingPageCubit {
  @override
  final VoiceSurface voiceSurface = VoiceSurface(
    item: "page",
    take: ({required field, required words}) => false,
    round: () => null,
  );
}

class _MockSessionDetailCubit() extends MockCubit<SessionDetailState> implements SessionDetailCubit;

PendingPageCubit _unusedPage({required String requestId, required String sessionId}) =>
    throw StateError("Unused fixture page");

/// [child] on a session page, for rows that read its presentation scope.
Widget _presented({required PendingPageCubitFactory createPendingPageCubit, required Widget child}) =>
    _presentedOpening(
      createPendingPageCubit: createPendingPageCubit,
      openExternalLink: ({required url, required mode}) async => false,
      child: child,
    );

/// [child] on a session page, as [_presented] has it, opening links with
/// [openExternalLink] and sessions with [openSession].
Widget _presentedOpening({
  required PendingPageCubitFactory createPendingPageCubit,
  required ExternalLinkOpener openExternalLink,
  required Widget child,
  SessionDetailSessionOpener? openSession,
}) => SessionDetailPresentationScope(
  messageImageRepository: _UnpreviewedImageRepository.new,
  sessionRepository: () => throw UnimplementedError("Prompt search is not under test"),
  createExternalActionCubit: ({required requestId, required sessionId}) =>
      throw UnimplementedError("External actions are not under test"),
  createPendingPageCubit: createPendingPageCubit,
  createPendingFormCubit: ({required requestId, required sessionId}) =>
      throw UnimplementedError("Forms are not under test"),
  createFilePreviewCubit: ({required reference}) => throw UnimplementedError("File previews are not under test"),
  openExternalLink: openExternalLink,
  openSession: openSession ?? ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
  returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
  openHarnessSettings: () {},
  openBridgeSettings: () {},
  openSideChat: null,
  child: child,
);

/// Previews no attachment, so an image keeps its placeholder: a tile the size
/// its preview takes.
class _UnpreviewedImageRepository() extends Mock implements MessageImageRepository {
  @override
  bool canLoad({required MessageAttachment attachment}) => false;

  @override
  bool canLoadOriginal({required MessageAttachment attachment}) => false;
}

/// A prompt of an attached screenshot and a line of [text].
MessageWithParts _imagePrompt({required String messageId, required String text}) => MessageWithParts(
  info: Message.user(
    invocation: null,
    handoff: null,
    promptId: null,
    id: messageId,
    sessionID: "session-1",
    agent: null,
    time: null,
  ),
  parts: [
    MessagePart.file(
      id: "$messageId-image",
      sessionID: "session-1",
      messageID: messageId,
      attachment: const MessageAttachment.storedImage(
        attachmentId: "screenshot",
        bridgeId: "bridge-1",
        mime: "image/png",
        filename: "screenshot.png",
        byteLength: 1024,
      ),
    ),
    MessagePart.text(id: "$messageId-part", sessionID: "session-1", messageID: messageId, text: text),
  ],
);

/// A bubble still waiting, which a delivered message's row no longer is.
final _waitingBubble = find.byWidgetPredicate(
  (widget) => widget is QueuedMessageBubble && widget.presentation is! DeliveredMessageBubblePresentation,
);

bool _rectsMatch(Rect a, Rect b) =>
    (a.left - b.left).abs() < 0.01 &&
    (a.top - b.top).abs() < 0.01 &&
    (a.right - b.right).abs() < 0.01 &&
    (a.bottom - b.bottom).abs() < 0.01;

double _topOf(WidgetTester tester, String rowId) => tester.getTopLeft(_messageKey(rowId)).dy;

/// The ids of the rows folding away.
List<String> _leavingRows(WidgetTester tester) {
  final rowIds = <String>[];
  for (final element in find.byType(TranscriptPresence).evaluate()) {
    if (element.widget case TranscriptPresence(exiting: true)) {
      element.visitAncestorElements((ancestor) {
        if (ancestor.widget.key case ValueKey<String>(:final value)) {
          rowIds.add(value);
          return false;
        }
        return true;
      });
    }
  }
  return rowIds;
}

/// Every scroll offset the list takes from now on.
List<double> _recordMoves(WidgetTester tester) {
  final position = _position(tester);
  final moves = <double>[];
  position.addListener(() => moves.add(position.pixels));
  return moves;
}

/// Scrolls up to the older row [rowId], less than a viewport at a time, and
/// rests its top at [top]. Scrolling away from the latest edge detaches.
Future<void> _scrollRowTo(WidgetTester tester, {required String rowId, required double top}) async {
  final position = _position(tester);
  while (_messageKey(rowId).evaluate().isEmpty) {
    position.jumpTo(position.pixels + 500);
    await tester.pump();
  }
  position.jumpTo(position.pixels + top - _topOf(tester, rowId));
  await tester.pumpAndSettle();
  expect(find.byKey(_jumpToLatestKey), findsOneWidget);
}

/// Shows [messages] in a 900x700 window whose bottom 300 px a keyboard covers,
/// leaving the list a 400 px viewport.
Future<void> _pumpBehindKeyboard(WidgetTester tester, {required List<MessageWithParts> messages}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(900, 700);
  tester.view.viewInsets = const FakeViewPadding(bottom: 300);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_SessionDetailMessageListHarness(initialMessages: messages, initialStreamingText: const {}));
  await tester.pumpAndSettle();
}

/// The keyboard closes, and the list's viewport grows by its height.
void _hideKeyboard(WidgetTester tester) => tester.view.viewInsets = FakeViewPadding.zero;

Future<void> _detachViewport(WidgetTester tester) async {
  await tester.drag(find.byKey(_listViewKey), const Offset(0, -500));
  await tester.pumpAndSettle();
  if (_position(tester).pixels <= 20) {
    await tester.drag(find.byKey(_listViewKey), const Offset(0, 500));
  }
  await tester.pumpAndSettle();
  expect(_position(tester).pixels, greaterThan(20));
  expect(find.byKey(_jumpToLatestKey), findsOneWidget);
}

const _pinchPlatforms = TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android, TargetPlatform.macOS});

/// Two fingers land [from] px apart across [center] along [axis] and spread to
/// [to] px apart. With [stillFinger], the first finger holds still and the
/// second travels the whole change.
Future<void> _touchPinch(
  WidgetTester tester, {
  required Offset center,
  required double from,
  required double to,
  Offset axis = const Offset(1, 0),
  bool stillFinger = false,
}) async {
  final first = await tester.startGesture(center - axis * (from / 2));
  final second = await tester.startGesture(center + axis * (from / 2));
  for (var step = 1; step <= 5; step++) {
    final gap = from + (to - from) * step / 5;
    if (!stillFinger) await first.moveTo(center - axis * (gap / 2));
    await second.moveTo(center - axis * (from / 2) + axis * (stillFinger ? gap : gap / 2 + from / 2));
    await tester.pump();
  }
  await first.up();
  await second.up();
  await tester.pumpAndSettle();
}

/// A trackpad pinch at [center] that scales to [scale].
Future<void> _trackpadPinch(WidgetTester tester, {required Offset center, required double scale}) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.trackpad);
  await gesture.panZoomStart(center);
  for (var step = 1; step <= 5; step++) {
    await gesture.panZoomUpdate(center, scale: 1 + (scale - 1) * step / 5);
    await tester.pump();
  }
  await gesture.panZoomEnd();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("a refresh that re-keys rows keeps them in place, while a new row still eases in", (tester) async {
    final harness = await _pumpTurns(
      tester,
      messages: [
        _message(messageId: "live-prompt", role: "user", text: "Keep going", createdAtMs: 100),
        _message(messageId: "live-reply", role: "assistant", text: "Context compacted", createdAtMs: 200),
      ],
    );
    final top = tester.getTopLeft(find.text("Context compacted")).dy;
    bool easing() =>
        tester.stateList(find.byType(TranscriptPresence)).any((state) => "$state".contains("tracking 1 ticker"));

    // The history twins replace both live rows at the same place, as the
    // refresh lands.
    harness.setRefreshing(refreshing: true);
    await tester.pump();
    harness
      ..replaceMessages([
        _message(messageId: "history-prompt", role: "user", text: "Keep going", createdAtMs: 100),
        _message(messageId: "history-reply", role: "assistant", text: "Context compacted", createdAtMs: 200),
      ])
      ..setRefreshing(refreshing: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(easing(), isFalse);
    expect(_leavingRows(tester), isEmpty);
    expect(find.text("Context compacted"), findsOneWidget);
    expect(tester.getTopLeft(find.text("Context compacted")).dy, top);

    harness.appendNewestMessage(_message(messageId: "new-reply", role: "assistant", text: "Next", createdAtMs: 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(easing(), isTrue);
  });

  group("a line as its message is delivered", () {
    const frame = Duration(milliseconds: 16);
    const sending = "Sending to OpenCode…";
    final fresh = find.ancestor(of: find.text("Fresh"), matching: find.byType(UserMessageBubble));
    final sendingLine = find.text(sending);

    MessageWithParts echo({String? promptId = "prm_sent"}) =>
        _message(messageId: "echo", role: "user", text: "Fresh", createdAtMs: 200, promptId: promptId);

    const listed = QueuedSessionPrompt(
      commandSource: null,
      handoff: null,
      id: "prm_sent",
      text: "Fresh",
      command: null,
      attachmentCount: 0,
      createdAt: 112,
    );

    double opacityOf(WidgetTester tester, Finder line) => tester
        .widgetList<FadeTransition>(find.ancestor(of: line, matching: find.byType(FadeTransition)))
        .fold(1, (opacity, fade) => opacity * fade.opacity.value);

    Future<_SessionDetailMessageListHarnessState> pumpChat(WidgetTester tester) => _pumpTurns(
      tester,
      messages: [_message(messageId: "old", role: "user", text: "Earlier", createdAtMs: 100)],
    );

    /// A message past its two seconds, its line fully showing.
    Future<_SessionDetailMessageListHarnessState> pumpSlowSend(WidgetTester tester) async {
      final harness = await pumpChat(tester);
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 300));
      return harness;
    }

    Future<_SessionDetailMessageListHarnessState> pumpSlowQueued(WidgetTester tester) async {
      final harness = await pumpChat(tester);
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 112));
      harness.updateBridgeQueue(prompts: const [listed], attachments: const {});
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 300));
      return harness;
    }

    /// Delivers the message, then on every frame holds the line to its fade and
    /// the row to the path a delivered row's height has always eased along.
    Future<void> expectFadesOutAsTheRowEases(
      WidgetTester tester, {
      required Finder line,
      required Finder bubble,
      required double height,
      required VoidCallback deliver,
    }) async {
      expect(opacityOf(tester, line), 1);
      final top = tester.getTopLeft(bubble).dy;
      final gap = tester.getTopLeft(line).dy - top;

      deliver();
      await tester.pump();
      expect(find.ancestor(of: bubble, matching: find.byType(UserMessageCard)), findsOneWidget);
      for (var ms = 0; ms <= 240; ms += 16) {
        expect(line, findsOneWidget, reason: "At $ms ms");
        expect(opacityOf(tester, line), moreOrLessEquals(1 - ms / 240, epsilon: 0.001), reason: "At $ms ms");
        expect(
          tester.getTopLeft(bubble).dy,
          moreOrLessEquals(top + height * Curves.easeInOutCubic.transform(ms / 240), epsilon: 0.01),
          reason: "At $ms ms",
        );
        expect(tester.getTopLeft(line).dy - tester.getTopLeft(bubble).dy, moreOrLessEquals(gap, epsilon: 0.01));
        await tester.pump(frame);
      }
      expect(line, findsNothing);
      expect(tester.getTopLeft(bubble).dy, moreOrLessEquals(top + height, epsilon: 0.01));
    }

    SessionLaunchHandoff launchOf(String text) => SessionLaunchHandoff(
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft.typed(text: text),
        attachments: const [],
      ),
      pluginId: "claude",
      startedAt: clock.now().subtract(const Duration(seconds: 3)),
      composer: null,
      followUpIds: const {},
      acceptedFollowUps: const [],
    );

    testWidgets("a send's fades out as the row eases, and the chat above moves as ever", (tester) async {
      final harness = await pumpSlowSend(tester);
      final earlier = tester.getTopLeft(find.text("Earlier")).dy;

      await expectFadesOutAsTheRowEases(
        tester,
        line: sendingLine,
        bubble: fresh,
        height: 22,
        deliver: () => harness.appendNewestMessage(echo()),
      );

      expect(tester.getTopLeft(find.text("Earlier")).dy, moreOrLessEquals(earlier + 22, epsilon: 0.01));
    });

    testWidgets("one the bridge accepted and hasn't listed fades too", (tester) async {
      final harness = await pumpSlowSend(tester);
      harness.acceptSendingSubmission();
      await tester.pump();

      await expectFadesOutAsTheRowEases(
        tester,
        line: sendingLine,
        bubble: fresh,
        height: 22,
        deliver: () => harness.appendNewestMessage(echo()),
      );
    });

    testWidgets("a bridge-queued prompt's fades with its Cancel, which is out of the way from the first frame", (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final harness = await pumpSlowQueued(tester);
      final cancel = find.text("Cancel");
      final tapAt = tester.getCenter(cancel);
      expect(find.semantics.byLabel("Cancel"), findsOneWidget);
      expect(Focus.of(tester.element(cancel)).canRequestFocus, isTrue);

      harness.deliverBridgePrompt(promptId: "prm_sent", message: echo(), insertionIndex: 1);
      await tester.pump();
      for (var ms = 0; ms < 192; ms += 48) {
        expect(opacityOf(tester, cancel), greaterThan(0));
        expect(find.semantics.byLabel("Cancel"), findsNothing, reason: "At $ms ms");
        expect(find.semantics.byLabel("Queued"), findsNothing, reason: "At $ms ms");
        expect(Focus.of(tester.element(cancel)).canRequestFocus, isFalse, reason: "At $ms ms");
        await tester.tapAt(tapAt);
        await tester.pump(const Duration(milliseconds: 48));
      }
      expect(harness.cancelledBridgePromptIds, isEmpty);
      semantics.dispose();
    });

    testWidgets("a bridge-queued prompt's fades out as the row eases", (tester) async {
      final harness = await pumpSlowQueued(tester);

      await expectFadesOutAsTheRowEases(
        tester,
        line: find.text("Queued"),
        bubble: fresh,
        height: 48,
        deliver: () => harness.deliverBridgePrompt(promptId: "prm_sent", message: echo(), insertionIndex: 1),
      );
    });

    Color outlineOf(WidgetTester tester) {
      final surface = tester.widget<AnimatedContainer>(
        find.descendant(of: fresh, matching: find.byType(AnimatedContainer)).first,
      );
      final renders = tester.renderObjectList<RenderDecoratedBox>(
        find.descendant(of: find.byWidget(surface), matching: find.byType(DecoratedBox)),
      );
      final foreground = renders.firstWhere((box) => box.position == DecorationPosition.foreground);
      return (foreground.decoration as BoxDecoration).border?.top.color ?? const Color(0x00000000);
    }

    for (final reduced in const [false, true]) {
      testWidgets("a queued outline fades with its line${reduced ? " under reduced motion" : ""}", (tester) async {
        if (reduced) {
          tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
            reduceMotion: true,
          );
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        }
        final harness = await pumpSlowQueued(tester);
        final full = outlineOf(tester).a;
        expect(full, greaterThan(0.5));

        harness.deliverBridgePrompt(promptId: "prm_sent", message: echo(), insertionIndex: 1);
        await tester.pump();
        expect(outlineOf(tester).a, moreOrLessEquals(full, epsilon: 0.001));
        await tester.pump();
        var last = full;
        for (var ms = 16; ms <= 240; ms += 16) {
          await tester.pump(frame);
          final alpha = outlineOf(tester).a;
          expect(alpha, inInclusiveRange(last - 0.12, last), reason: "At $ms ms");
          last = alpha;
        }
        await tester.pump(frame);
        await tester.pump(frame);
        expect(outlineOf(tester).a, 0);
      });
    }

    testWidgets("a dispatched prompt's fades out as the row eases", (tester) async {
      final harness = await pumpChat(tester);
      harness.updateBridgeQueue(
        prompts: [listed.copyWith(dispatchState: QueuedPromptDispatchState.dispatched)],
        attachments: const {},
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 300));

      await expectFadesOutAsTheRowEases(
        tester,
        line: sendingLine,
        bubble: fresh,
        height: 22,
        deliver: () => harness.deliverBridgePrompt(promptId: "prm_sent", message: echo(), insertionIndex: 1),
      );
    });

    testWidgets("a launch follow-up's fades out as the row eases", (tester) async {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: const [],
          initialStreamingText: const {},
          launchFollowUps: [
            LaunchFollowUp.sending(
              submission: _textSubmission(promptId: "prm_sent", text: "Fresh"),
              since: clock.now().subtract(const Duration(seconds: 3)),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final harness = tester.state<_SessionDetailMessageListHarnessState>(
        find.byType(_SessionDetailMessageListHarness),
      );

      await expectFadesOutAsTheRowEases(
        tester,
        line: sendingLine,
        bubble: fresh,
        height: 22,
        deliver: () {
          harness
            ..setLaunchFollowUps(const [])
            ..appendNewestMessage(echo());
        },
      );
    });

    for (final (name, promptId) in const [("its prompt id", "prm_first"), ("no prompt id", null)]) {
      testWidgets("the launch row's fades out into an echo with $name", (tester) async {
        await tester.pumpWidget(
          _SessionDetailMessageListHarness(
            initialMessages: const [],
            initialStreamingText: const {},
            launchHandoff: launchOf("Fresh"),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final harness = tester.state<_SessionDetailMessageListHarnessState>(
          find.byType(_SessionDetailMessageListHarness),
        );

        await expectFadesOutAsTheRowEases(
          tester,
          line: find.text("Sending to Claude Code…"),
          bubble: fresh,
          height: 22,
          deliver: () => harness.echoLaunch(echo(promptId: promptId)),
        );
      });
    }

    testWidgets("the launch row's fades out once listed and then delivered", (tester) async {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: const [],
          initialStreamingText: const {},
          launchHandoff: launchOf("Fresh"),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final harness = tester.state<_SessionDetailMessageListHarnessState>(
        find.byType(_SessionDetailMessageListHarness),
      );
      harness.releaseLaunchTo(prompts: const [listed]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await expectFadesOutAsTheRowEases(
        tester,
        line: find.text("Queued"),
        bubble: fresh,
        height: 48,
        deliver: () => harness.deliverBridgePrompt(promptId: "prm_sent", message: echo(), insertionIndex: 0),
      );
    });

    testWidgets("a failed send's fades out when its echo comes after all, and takes no tap", (tester) async {
      final harness = await pumpSlowSend(tester);
      harness.failSending();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final retryAt = tester.getCenter(find.text("Retry"));

      harness.appendNewestMessage(echo());
      await tester.pump();
      expect(opacityOf(tester, find.text("Retry")), 1);
      await tester.tapAt(retryAt);
      await tester.pump(const Duration(milliseconds: 112));
      expect(opacityOf(tester, find.text("Retry")), inExclusiveRange(0.4, 0.6));
      expect(harness.retriedFailedSends, 0);

      await tester.pump(const Duration(milliseconds: 144));
      expect(find.text("Retry"), findsNothing);
    });

    testWidgets("one still fading in carries on from where it had reached", (tester) async {
      final harness = await pumpChat(tester);
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 96));
      final reached = opacityOf(tester, sendingLine);
      expect(reached, inExclusiveRange(0.3, 0.5));

      harness.appendNewestMessage(echo());
      await tester.pump();
      expect(opacityOf(tester, sendingLine), reached);
      var last = reached;
      for (var i = 0; i < 5; i++) {
        await tester.pump(frame);
        expect(opacityOf(tester, sendingLine), inInclusiveRange(last - 0.07, last));
        last = opacityOf(tester, sendingLine);
      }
      await tester.pump(const Duration(milliseconds: 240));
      expect(sendingLine, findsNothing);
    });

    testWidgets("under reduced motion it still fades, and the row takes its height at once", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final semantics = tester.ensureSemantics();
      final harness = await pumpSlowSend(tester);
      final top = tester.getTopLeft(fresh).dy;
      expect(find.semantics.byLabel(RegExp(sending)), findsOneWidget);

      harness.appendNewestMessage(echo());
      await tester.pump();
      for (var ms = 0; ms <= 240; ms += 16) {
        expect(tester.getTopLeft(fresh).dy, moreOrLessEquals(top + 22, epsilon: 0.01), reason: "At $ms ms");
        expect(opacityOf(tester, sendingLine), moreOrLessEquals(1 - ms / 240, epsilon: 0.001), reason: "At $ms ms");
        expect(find.semantics.byLabel(RegExp(sending)), findsNothing, reason: "At $ms ms");
        await tester.pump(frame);
      }
      expect(sendingLine, findsNothing);
      semantics.dispose();
    });

    testWidgets("scrolling away and back mid-fade or after it doesn't replay it", (tester) async {
      final harness = await _pumpTurns(tester, messages: _userMessages(count: 30));
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 300));
      expect(sendingLine, findsOneWidget);

      harness.appendNewestMessage(echo());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 64));
      expect(opacityOf(tester, sendingLine), inExclusiveRange(0, 1));

      for (var trip = 0; trip < 2; trip++) {
        _position(tester).jumpTo(_position(tester).pixels + 3000);
        await tester.pump();
        expect(find.text("Fresh"), findsNothing, reason: "Its row is gone.");
        _position(tester).jumpTo(0);
        await tester.pump();
        expect(find.text("Fresh"), findsOneWidget);
        for (var i = 0; i < 20; i++) {
          expect(sendingLine, findsNothing, reason: "Trip $trip, frame $i");
          await tester.pump(frame);
        }
      }
    });
  });

  group("a send's status line", () {
    MessageWithParts delivered() =>
        _message(messageId: "echo", role: "user", text: "Fresh", createdAtMs: 200, promptId: "prm_sent");

    /// Where the row above the send's is on each of the next [frames] frames.
    Future<List<double>> tops(WidgetTester tester, {required int frames}) async {
      final tops = <double>[];
      for (var frame = 0; frame < frames; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        tops.add(tester.getTopLeft(find.text("Earlier")).dy);
      }
      return tops;
    }

    void expectAllAt(List<double> tops, double top) => expect(tops, everyElement(moreOrLessEquals(top, epsilon: 0.01)));

    testWidgets("a normal send shows none, and the chat stays put when it is delivered", (tester) async {
      final harness = await _pumpTurns(
        tester,
        messages: [_message(messageId: "old", role: "user", text: "Earlier", createdAtMs: 100)],
      );
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining("Sending"), findsNothing);
      final risen = tester.getTopLeft(find.text("Earlier")).dy;

      harness.appendNewestMessage(delivered());
      expectAllAt(await tops(tester, frames: 40), risen);
    });

    testWidgets("nor does the bridge accepting it bring one, ahead of its echo", (tester) async {
      final harness = await _pumpTurns(
        tester,
        messages: [_message(messageId: "old", role: "user", text: "Earlier", createdAtMs: 100)],
      );
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final risen = tester.getTopLeft(find.text("Earlier")).dy;

      harness.acceptSendingSubmission();
      expectAllAt(await tops(tester, frames: 20), risen);
      expect(find.text("Queued"), findsNothing);
      expect(
        tester.widget<UserMessageBubble>(find.byType(UserMessageBubble).last).outlined,
        isFalse,
        reason: "Nothing says it is queued.",
      );

      harness.appendNewestMessage(delivered());
      expectAllAt(await tops(tester, frames: 40), risen);
    });

    testWidgets("a slow send's fades in while the chat eases up for it", (tester) async {
      final harness = await _pumpTurns(
        tester,
        messages: [_message(messageId: "old", role: "user", text: "Earlier", createdAtMs: 100)],
      );
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1990));
      expect(find.textContaining("Sending"), findsNothing);
      final risen = tester.getTopLeft(find.text("Earlier")).dy;

      await tester.pump(const Duration(milliseconds: 16));
      final line = find.text("Sending to OpenCode…");
      expect(line, findsOneWidget);
      double lineOpacity() => tester
          .widget<FadeTransition>(find.ancestor(of: line, matching: find.byType(FadeTransition)).first)
          .opacity
          .value;
      expect(lineOpacity(), lessThan(0.1));

      final path = [risen, ...await tops(tester, frames: 30)];
      expect(lineOpacity(), 1);
      expect(path.last, moreOrLessEquals(risen - 22, epsilon: 0.01));
      for (var frame = 1; frame < path.length; frame++) {
        final step = path[frame - 1] - path[frame];
        expect(step, inInclusiveRange(0, 5), reason: "Frame $frame of ${path.join(", ")}");
      }
    });

    testWidgets("under reduced motion a slow send's fades in, and the chat takes its height at once", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final harness = await _pumpTurns(
        tester,
        messages: [_message(messageId: "old", role: "user", text: "Earlier", createdAtMs: 100)],
      );
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      final before = tester.getTopLeft(find.text("Earlier")).dy;
      expect(find.textContaining("Sending"), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      final line = find.text("Sending to OpenCode…");
      expect(line, findsOneWidget);
      expect(
        tester
            .widget<FadeTransition>(find.ancestor(of: line, matching: find.byType(FadeTransition)).first)
            .opacity
            .value,
        lessThan(0.1),
      );
      expect(tester.getTopLeft(find.text("Earlier")).dy, moreOrLessEquals(before - 22, epsilon: 0.01));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group("a queued line", () {
    final row = find.byKey(const ValueKey("session-detail-prompt-prm_sent")).first;
    final queuedLine = find.text("Queued");
    final bubble = find.descendant(of: find.byType(QueuedMessageBubble), matching: find.byType(UserMessageBubble));
    const frame = Duration(milliseconds: 16);

    QueuedSessionPrompt listed({QueuedPromptDispatchState state = QueuedPromptDispatchState.queued}) =>
        QueuedSessionPrompt(
          commandSource: null,
          handoff: null,
          id: "prm_sent",
          text: "Fresh",
          command: null,
          attachmentCount: 0,
          createdAt: 112,
          dispatchState: state,
        );

    MessageWithParts delivered() =>
        _message(messageId: "echo", role: "user", text: "Fresh", createdAtMs: 200, promptId: "prm_sent");

    Future<_SessionDetailMessageListHarnessState> pumpChat(WidgetTester tester) => _pumpTurns(
      tester,
      messages: [_message(messageId: "old", role: "user", text: "Earlier", createdAtMs: 100)],
    );

    double opacityOf(WidgetTester tester, Finder line) => tester
        .widgetList<FadeTransition>(find.ancestor(of: line, matching: find.byType(FadeTransition)))
        .fold(1, (opacity, fade) => opacity * fade.opacity.value);

    /// Sends a message and lets a harness list it as queued, as Claude's does,
    /// [listedAfter] later.
    Future<_SessionDetailMessageListHarnessState> sendAndList(
      WidgetTester tester, {
      Duration listedAfter = const Duration(milliseconds: 112),
    }) async {
      final harness = await pumpChat(tester);
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(listedAfter);
      harness.updateBridgeQueue(prompts: [listed()], attachments: const {});
      await tester.pump();
      return harness;
    }

    testWidgets("a send listed before it is written shows none, and delivery moves nothing", (tester) async {
      final harness = await pumpChat(tester);
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      final tops = <double>[];
      final heights = <double>[];
      for (var ms = 16; ms <= 1500; ms += 16) {
        await tester.pump(frame);
        if (ms == 112) harness.updateBridgeQueue(prompts: [listed()], attachments: const {});
        if (ms == 704) {
          harness.deliverBridgePrompt(promptId: "prm_sent", message: delivered(), insertionIndex: 1);
        }
        expect(queuedLine, findsNothing, reason: "At $ms ms");
        expect(find.text("Cancel"), findsNothing, reason: "At $ms ms");
        tops.add(tester.getTopLeft(row).dy);
        heights.add(tester.getSize(row).height);
        if (ms < 704) {
          expect(
            tester.widget<UserMessageBubble>(bubble).outlined,
            isFalse,
            reason: "Nothing says it is queued at $ms ms.",
          );
        }
      }
      // Risen once the row has eased in, at 240 ms, and still from then on.
      final risen = tops[15];
      expect(tops.skip(15), everyElement(moreOrLessEquals(risen, epsilon: 0.01)));
      expect(heights.skip(15), everyElement(moreOrLessEquals(heights[15], epsilon: 0.01)));
    });

    testWidgets("a Cancel fading out as its prompt is dispatched cancels nothing and is gone for a screen reader", (
      tester,
    ) async {
      final harness = await sendAndList(tester);
      final semantics = tester.ensureSemantics();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 400));
      final cancel = find.text("Cancel");
      // Inside its 44 px target, above the text of the line taking over from it.
      final tapAt = tester.getCenter(cancel).translate(0, -15);

      harness.updateBridgeQueue(
        prompts: [listed(state: QueuedPromptDispatchState.dispatched)],
        attachments: const {},
      );
      await tester.pump();
      for (final ms in const [16, 80, 64]) {
        await tester.pump(Duration(milliseconds: ms));
        expect(opacityOf(tester, cancel), greaterThan(0));
        expect(find.semantics.byLabel("Cancel"), findsNothing);
        await tester.tapAt(tapAt);
        await tester.pump();
      }

      expect(harness.cancelledBridgePromptIds, isEmpty);
      semantics.dispose();
    });

    testWidgets("one still queued at two seconds fades in as the chat eases up, and Cancel comes with it", (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final harness = await sendAndList(tester);
      await tester.pump(const Duration(milliseconds: 1400));
      final before = tester.getTopLeft(row).dy;
      final height = tester.getSize(row).height;
      expect(queuedLine, findsNothing);
      expect(find.text("Cancel"), findsNothing);
      expect(find.byType(TextButton), findsNothing, reason: "Nothing to tap or focus.");
      expect(find.bySemanticsLabel("Cancel"), findsNothing);

      await tester.pump(const Duration(milliseconds: 500));
      expect(queuedLine, findsOneWidget);
      expect(opacityOf(tester, queuedLine), lessThan(0.1));

      final path = [before];
      for (var i = 0; i < 30; i++) {
        await tester.pump(frame);
        path.add(tester.getTopLeft(row).dy);
      }
      expect(opacityOf(tester, queuedLine), 1);
      expect(tester.getSize(row).height, moreOrLessEquals(height + 48, epsilon: 0.01));
      expect(path.last, moreOrLessEquals(before - 48, epsilon: 0.01));
      for (var i = 1; i < path.length; i++) {
        expect(path[i - 1] - path[i], inInclusiveRange(0, 10), reason: "Frame $i of ${path.join(", ")}");
      }
      expect(tester.widget<UserMessageBubble>(bubble).outlined, isTrue);
      expect(find.bySemanticsLabel("Cancel"), findsOneWidget);

      await tester.tap(find.text("Cancel"));
      await tester.pump();
      expect(harness.cancelledBridgePromptIds, ["prm_sent"]);
      semantics.dispose();
    });

    for (final (state, label) in [
      (QueuedPromptDispatchState.notSent, "Couldn’t send"),
      (QueuedPromptDispatchState.maybeSent, "May not have been sent"),
    ]) {
      testWidgets("the bridge lists as ${state.name} says so, with Retry and Remove", (tester) async {
        final harness = await pumpChat(tester);
        harness.updateBridgeQueue(
          prompts: [listed(state: state)],
          attachments: const {},
        );
        await tester.pumpAndSettle();
        expect(queuedLine, findsNothing);
        expect(find.text("Cancel"), findsNothing);
        expect(find.text(label), findsOneWidget);

        await tester.tap(find.text("Retry"));
        expect(harness.retriedBridgePromptIds, ["prm_sent"]);
        await tester.tap(find.text("Remove"));
        expect(harness.cancelledBridgePromptIds, ["prm_sent"]);

        harness.removingBridgePromptIds = {"prm_sent"};
        harness.updateBridgeQueue(
          prompts: [listed(state: state)],
          attachments: const {},
        );
        await tester.pumpAndSettle();
        expect(find.text("Removing…"), findsOneWidget);
        expect(find.text(label), findsNothing);
        expect(find.text("Retry"), findsNothing);
        expect(find.text("Remove"), findsNothing);
      });
    }

    testWidgets("one queued behind another here waits too, and goes on to Sending with no gap", (tester) async {
      final harness = await pumpChat(tester);
      harness.enqueueSubmission(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1900));
      expect(queuedLine, findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      expect(queuedLine, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));

      harness.beginSending();
      await tester.pump();
      expect(find.text("Sending to OpenCode…"), findsOneWidget);
    });

    testWidgets("after a Sending line it shows at once, the row only growing", (tester) async {
      final harness = await pumpChat(tester);
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text("Sending to OpenCode…"), findsOneWidget);

      harness.updateBridgeQueue(prompts: [listed()], attachments: const {});
      var height = tester.getSize(row).height;
      await tester.pump();
      expect(queuedLine, findsOneWidget);
      for (var i = 0; i < 30; i++) {
        await tester.pump(frame);
        final next = tester.getSize(row).height;
        expect(next, greaterThanOrEqualTo(height - 0.01), reason: "Frame $i");
        height = next;
      }
      expect(opacityOf(tester, queuedLine), 1);
      expect(find.text("Sending to OpenCode…"), findsNothing);
    });

    testWidgets("dispatched after showing it, it says Sending at once, with no gap", (tester) async {
      final harness = await sendAndList(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 400));
      expect(queuedLine, findsOneWidget);

      harness.updateBridgeQueue(
        prompts: [listed(state: QueuedPromptDispatchState.dispatched)],
        attachments: const {},
      );
      await tester.pump();
      expect(find.text("Sending to OpenCode…"), findsOneWidget);
    });

    testWidgets("scrolling away and back neither restarts nor replays it", (tester) async {
      final harness = await _pumpTurns(tester, messages: _userMessages(count: 60));
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 112));
      harness.updateBridgeQueue(prompts: [listed()], attachments: const {});
      await tester.pump();

      // Away and back while it waits: the two seconds still run from the send.
      final position = _position(tester);
      await tester.pump(const Duration(milliseconds: 500));
      position.jumpTo(position.maxScrollExtent / 2);
      await tester.pump();
      expect(find.text("Fresh", skipOffstage: false), findsNothing);
      await tester.pump(const Duration(milliseconds: 500));
      position.jumpTo(0);
      await tester.pump();
      expect(queuedLine, findsNothing);
      await tester.pump(const Duration(milliseconds: 860));
      expect(queuedLine, findsNothing);
      await tester.pump(const Duration(milliseconds: 40));
      expect(queuedLine, findsOneWidget);
      await tester.pumpAndSettle();
      final settled = tester.getTopLeft(row).dy;

      // Away and back once shown: it is there on the first frame, at rest.
      position.jumpTo(position.maxScrollExtent / 2);
      await tester.pump();
      expect(find.text("Fresh", skipOffstage: false), findsNothing);
      position.jumpTo(0);
      await tester.pump();
      expect(queuedLine, findsOneWidget);
      expect(opacityOf(tester, queuedLine), 1);
      expect(tester.getTopLeft(row).dy, settled);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets("listed when the list opens it shows at once, and the chat never rises for it", (tester) async {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: [_message(messageId: "old", role: "user", text: "Earlier", createdAtMs: 100)],
          initialStreamingText: const {},
          initialBridgeQueuedPrompts: [listed()],
        ),
      );
      expect(queuedLine, findsOneWidget);
      expect(find.text("Cancel"), findsOneWidget);
      expect(opacityOf(tester, queuedLine), 1);
      final top = tester.getTopLeft(row).dy;

      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getTopLeft(row).dy, top);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets("one another surface sends while the chat is open waits as a send here does", (tester) async {
      final harness = await pumpChat(tester);
      harness.updateBridgeQueue(prompts: [listed()], attachments: const {});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1900));
      expect(queuedLine, findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      expect(queuedLine, findsOneWidget);
    });

    group("for a session's first message", () {
      SessionLaunchHandoff handoff({required DateTime startedAt}) => SessionLaunchHandoff(
        submission: NewSessionSubmissionSnapshot.text(
          draft: ComposerDraft.typed(text: "Fresh"),
          attachments: const [],
        ),
        pluginId: "claude",
        startedAt: startedAt,
        composer: null,
        followUpIds: const {},
        acceptedFollowUps: const [],
      );

      testWidgets("listed by the first load, it counts from when Send was pressed", (tester) async {
        await tester.pumpWidget(
          _SessionDetailMessageListHarness(
            initialMessages: const [],
            initialStreamingText: const {},
            initialBridgeQueuedPrompts: [listed()],
            launchStartedAt: clock.now().subtract(const Duration(seconds: 1)),
          ),
        );
        expect(queuedLine, findsNothing);
        await tester.pump(const Duration(milliseconds: 900));
        expect(queuedLine, findsNothing);
        await tester.pump(const Duration(milliseconds: 200));
        expect(queuedLine, findsOneWidget);
      });

      testWidgets("listed by the first load after its Sending line, it shows at once", (tester) async {
        await tester.pumpWidget(
          _SessionDetailMessageListHarness(
            initialMessages: const [],
            initialStreamingText: const {},
            initialBridgeQueuedPrompts: [listed()],
            launchStartedAt: clock.now().subtract(const Duration(seconds: 3)),
          ),
        );
        expect(queuedLine, findsOneWidget);
      });

      testWidgets("replacing a bubble with no line yet, it keeps the clock it had", (tester) async {
        await tester.pumpWidget(
          _SessionDetailMessageListHarness(
            initialMessages: const [],
            initialStreamingText: const {},
            launchHandoff: handoff(startedAt: clock.now()),
          ),
        );
        final harness = tester.state<_SessionDetailMessageListHarnessState>(
          find.byType(_SessionDetailMessageListHarness),
        );
        await tester.pump(const Duration(milliseconds: 1500));
        harness.releaseLaunchTo(prompts: [listed()]);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(queuedLine, findsNothing);
        await tester.pump(const Duration(milliseconds: 200));
        expect(queuedLine, findsOneWidget);
      });

      testWidgets("replacing a bubble's Sending line, it cross-fades with no gap", (tester) async {
        await tester.pumpWidget(
          _SessionDetailMessageListHarness(
            initialMessages: const [],
            initialStreamingText: const {},
            launchHandoff: handoff(startedAt: clock.now().subtract(const Duration(seconds: 3))),
          ),
        );
        final harness = tester.state<_SessionDetailMessageListHarnessState>(
          find.byType(_SessionDetailMessageListHarness),
        );
        await tester.pumpAndSettle();
        final sending = find.text("Sending to Claude Code…");
        expect(sending, findsOneWidget);
        var height = tester.getSize(find.byType(QueuedMessageBubble)).height;

        harness.releaseLaunchTo(prompts: [listed()]);
        await tester.pump();
        expect(queuedLine, findsOneWidget);
        expect(sending, findsOneWidget, reason: "Still fading out.");
        expect(opacityOf(tester, queuedLine), lessThan(0.1));
        for (var i = 0; i < 30; i++) {
          await tester.pump(frame);
          final next = tester.getSize(find.byType(QueuedMessageBubble)).height;
          expect(next, greaterThanOrEqualTo(height - 0.01), reason: "Frame $i");
          height = next;
        }
        expect(sending, findsNothing);
      });
    });

    testWidgets("under reduced motion it still fades, and the row takes its height at once", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await sendAndList(tester);
      await tester.pump(const Duration(milliseconds: 1500));
      final before = tester.getTopLeft(row).dy;
      expect(queuedLine, findsNothing);

      await tester.pump(const Duration(milliseconds: 400));
      expect(queuedLine, findsOneWidget);
      expect(opacityOf(tester, queuedLine), lessThan(0.1));
      expect(tester.getTopLeft(row).dy, moreOrLessEquals(before - 48, epsilon: 0.01));

      await tester.pump(const Duration(milliseconds: 120));
      expect(opacityOf(tester, queuedLine), inExclusiveRange(0.1, 0.9));
      expect(tester.getTopLeft(row).dy, moreOrLessEquals(before - 48, epsilon: 0.01));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets("a retried send starts its wait again", (tester) async {
      final harness = await pumpChat(tester);
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Fresh"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      harness.failSending();
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      await tester.tap(find.text("Retry"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1900));
      expect(find.textContaining("Sending"), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text("Sending to OpenCode…"), findsOneWidget);
    });
  });

  group("a dictated send's landing", () {
    SentBubbleLandingController landing(WidgetTester tester) =>
        SentBubbleLanding.of(context: tester.element(find.byType(SessionDetailMessageList)));

    testWidgets("holds the new row's bubble, across the message's own taking its place", (tester) async {
      final harness = await _pumpTurns(
        tester,
        messages: [_message(messageId: "old", role: "user", text: "Earlier", createdAtMs: 100)],
      );
      landing(tester).expect();
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Dictated"));
      await tester.pump();
      expect(landing(tester).heldText, "Dictated");

      harness.appendNewestMessage(
        _message(messageId: "echo", role: "user", text: "Dictated", createdAtMs: 200, promptId: "prm_sent"),
      );
      await tester.pump();
      expect(landing(tester).heldText, "Dictated");
      expect(landing(tester).heldRect(ancestor: tester.renderObject(find.byType(SessionDetailMessageList))), isNotNull);
    });

    testWidgets("the list rises for the row, as it does for any other prompt", (tester) async {
      final harness = await _pumpTurns(
        tester,
        messages: [_message(messageId: "old", role: "user", text: "Earlier", createdAtMs: 100)],
      );
      final before = tester.getTopLeft(find.text("Earlier")).dy;

      landing(tester).expect();
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Dictated"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final starting = tester.getTopLeft(find.text("Earlier")).dy;
      await tester.pumpAndSettle();
      final risen = tester.getTopLeft(find.text("Earlier")).dy;
      expect(risen, lessThan(before));
      expect(starting, greaterThan(risen));
    });

    testWidgets("doesn't take an old row built while scrolling back for the new one", (tester) async {
      final harness = await _pumpTurns(
        tester,
        messages: [
          for (var i = 0; i < 40; i++) _message(messageId: "user-$i", role: "user", text: "Row $i", createdAtMs: i),
        ],
      );
      await tester.drag(find.byKey(_listViewKey), const Offset(0, 2000));
      await tester.pump();
      // A list build past the first, as any send causes, knows its rows.
      harness.setBusy(true);
      await tester.pump();

      landing(tester).expect();
      await tester.drag(find.byKey(_listViewKey), const Offset(0, -600));
      await tester.pump();

      expect(landing(tester).heldText, isNull);
      expect(landing(tester).isExpecting, isTrue);
    });
  });

  testWidgets("renders system, Sesori and unknown senders as automation instead of agent output", (tester) async {
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          _message(messageId: "agent", role: "assistant", text: "Agent reply"),
          _automatedMessage(messageId: "system", text: "Automation report", sender: MessageSender.system),
          _automatedMessage(messageId: "sesori", text: "You allowed pausing it.", sender: MessageSender.sesori),
          _automatedMessage(messageId: "unknown", text: "Future sender", sender: MessageSender.unknown),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AssistantMessageCard), findsNWidgets(4));
    expect(find.byType(SystemMessageCard), findsNWidgets(3));
    expect(find.byType(PregoTag), findsNWidgets(3));
    expect(find.text("Automation"), findsNWidgets(2));
    expect(find.text("Sesori Automation"), findsOneWidget);
    expect(find.byIcon(TablerRegular.robot), findsNWidgets(2));
    expect(find.byIcon(TablerRegular.bell), findsOneWidget);
    expect(find.text("Agent reply"), findsOneWidget);
    expect(find.text("Automation report"), findsOneWidget);
    expect(find.text("You allowed pausing it."), findsOneWidget);
    expect(find.text("Future sender"), findsOneWidget);
  });

  testWidgets("a merged side chat's notice folds to its line instead of a card", (tester) async {
    const merged = MessageWithParts(
      info: Message.assistant(
        id: "merged",
        sessionID: "session-1",
        agent: null,
        modelID: null,
        providerID: null,
        sender: MessageSender.sesori,
        time: null,
        notice: null,
      ),
      parts: [
        MessagePart.text(
          id: "merged-part",
          sessionID: "session-1",
          messageID: "merged",
          text: "The cache lives in the store module.",
          mergedSideChatExchanges: 2,
        ),
      ],
    );
    await tester.pumpWidget(
      const _SessionDetailMessageListHarness(initialMessages: [merged], initialStreamingText: {}),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SystemMessageCard), findsNothing);
    expect(find.byType(SideChatMergedRow), findsOneWidget);
    expect(find.textContaining("Side chat merged · 2 exchanges", findRichText: true), findsOneWidget);
    expect(find.text("The cache lives in the store module."), findsNothing, reason: "the summary stays folded");
  });

  group("Sesori's chat", () {
    MessageWithParts sesoriRow(String id, {required SesoriNotice? notice, required List<MessagePart> parts}) =>
        MessageWithParts(
          info: Message.assistant(
            id: id,
            sessionID: "session-1",
            agent: null,
            modelID: null,
            providerID: null,
            sender: notice == null ? MessageSender.agent : MessageSender.sesori,
            time: null,
            notice: notice,
          ),
          parts: parts,
        );
    MessagePart text(String messageId, String text) =>
        MessagePart.text(id: "$messageId-text", sessionID: "session-1", messageID: messageId, text: text);
    MessagePart sesoriTool(
      String id, {
      required String name,
      required SesoriToolDetail detail,
      ToolStatus status = ToolStatus.completed,
    }) => MessagePart.tool(
      id: id,
      sessionID: "session-1",
      messageID: "turn",
      tool: "mcp__sesori_bridge__$name",
      state: ToolState(status: status, title: null, shellCommand: null, output: null, error: null),
      sesoriTool: name,
      sesoriDetail: detail,
    );
    SesoriNotice fromAgent(String name, {required int count}) => SesoriNotice.agentMessage(
      messageIds: [for (var index = 0; index < count; index++) "$name-$index"],
      agentId: name.toLowerCase(),
      agentName: name,
      direction: SesoriMessageDirection.toSesori,
    );
    Widget withActions({
      required Widget child,
      List<List<String>>? opened,
      List<String>? openedTodos,
      Future<SkillShareUndo> Function({required String skillId})? undo,
    }) => SesoriChatActions(
      openAnsweredPages: ({required pageIds}) => opened?.add(pageIds),
      openTodo: ({required todoId}) => openedTodos?.add(todoId),
      openSettledTodos: ({required todoIds}) {},
      undoSkillShare: undo ?? ({required skillId}) async => SkillShareUndo.undone,
      createPendingPageCubit: ({required pageId}) => throw UnimplementedError("Question pages are not under test"),
      composerTakesKeyboard: false,
      child: child,
    );

    testWidgets("a failure stands out from an automation card, and its icon says Failed", (tester) async {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: [
            sesoriRow(
              "failure",
              notice: const SesoriNotice.failure(),
              parts: [text("failure", "Tools aren't connected.\n\nThe agent can't ask.\n\nSesori was told.")],
            ),
          ],
          initialStreamingText: const {},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SystemMessageCard), findsNothing);
      final red = tester.element(find.byType(SesoriFailureCard)).prego.colors.textErrorPrimary;
      expect(tester.widget<Text>(find.text("Tools aren't connected.")).style?.color, red);
      final icon = tester.widget<Icon>(find.byIcon(TablerSolid.alert_circle));
      expect((icon.color, icon.semanticLabel), (red, "Failed"));
      expect(find.text("Sesori Automation"), findsOneWidget);
      expect(find.text("The agent can't ask."), findsOneWidget);
      expect(find.text("Sesori was told."), findsOneWidget);
    });

    testWidgets("Sesori's talk with its agents folds to one line that opens in place", (tester) async {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: [
            sesoriRow(
              "turn",
              notice: null,
              parts: [
                sesoriTool(
                  "ask",
                  name: "message_agent",
                  detail: const SesoriToolDetail.messageAgent(
                    truncated: false,
                    agentId: "seo",
                    agentName: "SEO",
                    preview: "Check /pricing.",
                    workItem: null,
                    messageId: "msg-1",
                    text: null,
                  ),
                ),
              ],
            ),
            sesoriRow(
              "seo",
              notice: fromAgent("SEO", count: 2),
              parts: [text("seo", "Dropped 4.\n\n---\n\nReverted.")],
            ),
            sesoriRow("billing", notice: fromAgent("Billing", count: 1), parts: [text("billing", "Needs a tax ID.")]),
          ],
          initialStreamingText: const {},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SystemMessageCard), findsNothing);
      expect(find.byType(AgentTalkRow), findsOneWidget);
      expect(
        find.textContaining("Sesori messaged SEO · 4 messages", findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining("Needs a tax ID.", findRichText: true), findsNothing);

      await tester.tap(find.byKey(AgentTalkRow.toggleKey));
      await tester.pumpAndSettle();

      expect(find.textContaining("Sesori · Check /pricing.", findRichText: true), findsOneWidget);
      expect(find.textContaining("SEO · Reverted.", findRichText: true), findsOneWidget);
      expect(find.textContaining("Billing · Needs a tax ID.", findRichText: true), findsOneWidget);
    });

    testWidgets("the folded line names only the agents on the first message's side", (tester) async {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: [
            sesoriRow("billing", notice: fromAgent("Billing", count: 1), parts: [text("billing", "Needs a tax ID.")]),
            sesoriRow(
              "turn",
              notice: null,
              parts: [
                sesoriTool(
                  "ask",
                  name: "message_agent",
                  detail: const SesoriToolDetail.messageAgent(
                    truncated: false,
                    agentId: "seo",
                    agentName: "SEO",
                    preview: "Check /pricing.",
                    workItem: null,
                    messageId: "msg-1",
                    text: null,
                  ),
                ),
              ],
            ),
          ],
          initialStreamingText: const {},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AgentTalkRow), findsOneWidget);
      expect(find.textContaining("Billing messaged Sesori · 2 messages", findRichText: true), findsOneWidget);
    });

    testWidgets("in Sesori's chat, a message and its reply open in one sheet, whose menu opens the agent", (
      tester,
    ) async {
      final opened = <(String, String)>[];
      await tester.pumpWidget(
        _presented(
          createPendingPageCubit: _unusedPage,
          child: SesoriAgentLinks(
            openAgent: ({required agentId, required agentName}) => opened.add((agentId, agentName)),
            child: _SessionDetailMessageListHarness(
              initialMessages: [
                sesoriRow(
                  "turn",
                  notice: null,
                  parts: [
                    sesoriTool(
                      "ask",
                      name: "message_agent",
                      detail: const SesoriToolDetail.messageAgent(
                        truncated: false,
                        agentId: "seo",
                        agentName: "SEO",
                        preview: "Check /pricing.",
                        workItem: null,
                        messageId: "msg-1",
                        text: null,
                      ),
                    ),
                  ],
                ),
                sesoriRow("seo", notice: fromAgent("SEO", count: 1), parts: [text("seo", "Dropped 4.")]),
              ],
              initialStreamingText: const {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(AgentTalkRow.toggleKey), findsNothing);
      await tester.tap(find.byKey(AgentTalkRow.openKey));
      await tester.pumpAndSettle();

      expect(find.text("Sesori → SEO"), findsOneWidget);
      expect(find.text("Check /pricing."), findsOneWidget);
      expect(find.byKey(AgentMessageSheetBody.replyKey), findsOneWidget);
      expect(find.textContaining("Reply from SEO", findRichText: true), findsOneWidget);
      expect(find.text("Dropped 4."), findsOneWidget);
      expect(find.byKey(AgentMessageSheetBody.workItemKey), findsNothing);
      expect(opened, isEmpty);

      await tester.tap(find.bySemanticsLabel("Message actions"));
      await tester.pumpAndSettle();
      expect(find.text("Open SEO"), findsOneWidget);
      await tester.tap(find.byKey(AgentMessageSheetBody.openAgentKey));
      await tester.pumpAndSettle();

      expect(opened, [("seo", "SEO")]);
      expect(find.byType(AgentMessageSheetBody), findsNothing);
    });

    testWidgets("in Sesori's chat, a message that handed over a work item shows its chip, which opens the agent", (
      tester,
    ) async {
      final opened = <(String, String)>[];
      await tester.pumpWidget(
        _presented(
          createPendingPageCubit: _unusedPage,
          child: SesoriAgentLinks(
            openAgent: ({required agentId, required agentName}) => opened.add((agentId, agentName)),
            child: _SessionDetailMessageListHarness(
              initialMessages: [
                sesoriRow(
                  "turn",
                  notice: null,
                  parts: [
                    sesoriTool(
                      "ask",
                      name: "message_agent",
                      detail: const SesoriToolDetail.messageAgent(
                        truncated: false,
                        agentId: "seo",
                        agentName: "SEO",
                        preview: "Fix the pricing titles.",
                        workItem: SesoriWorkItemRef(id: "w1", name: "Pricing titles"),
                        messageId: "msg-1",
                        text: null,
                      ),
                    ),
                  ],
                ),
              ],
              initialStreamingText: const {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AgentTalkRow.openKey));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: find.byKey(AgentMessageSheetBody.workItemKey), matching: find.text("Pricing titles")),
        findsOneWidget,
      );
      await tester.tap(find.byKey(AgentMessageSheetBody.workItemKey));
      await tester.pumpAndSettle();

      expect(opened, [("seo", "SEO")]);
      expect(find.byType(AgentMessageSheetBody), findsNothing);
    });

    testWidgets("in Sesori's chat, Sesori's message the app has only the start of is tagged Preview", (tester) async {
      final long = "a" * 200;
      Widget chat({required List<MessageWithParts> messages}) => _presented(
        createPendingPageCubit: _unusedPage,
        child: SesoriAgentLinks(
          openAgent: ({required agentId, required agentName}) {},
          child: _SessionDetailMessageListHarness(initialMessages: messages, initialStreamingText: const {}),
        ),
      );
      MessageWithParts ask(String preview, {bool truncated = false}) => sesoriRow(
        "turn",
        notice: null,
        parts: [
          sesoriTool(
            "ask",
            name: "message_agent",
            detail: SesoriToolDetail.messageAgent(
              truncated: truncated,
              agentId: "seo",
              agentName: "SEO",
              preview: preview,
              workItem: null,
              messageId: "msg-1",
              text: null,
            ),
          ),
        ],
      );
      final reply = sesoriRow("seo", notice: fromAgent("SEO", count: 1), parts: [text("seo", "Dropped 4.")]);

      // As the message itself, and not on the agent's whole reply.
      await tester.pumpWidget(chat(messages: [ask(long, truncated: true), reply]));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AgentTalkRow.openKey));
      await tester.pumpAndSettle();
      expect(find.text("Sesori → SEO"), findsOneWidget);
      expect(find.byKey(AgentMessageSheetBody.previewKey), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(AgentMessageSheetBody.replyKey),
          matching: find.byKey(AgentMessageSheetBody.previewKey),
        ),
        findsNothing,
      );
      expect(find.text("Preview"), findsOneWidget);

      // As the reply to the agent's message.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(chat(messages: [reply, ask(long, truncated: true)]));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AgentTalkRow.openKey));
      await tester.pumpAndSettle();
      expect(find.text("SEO → Sesori"), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(AgentMessageSheetBody.replyKey),
          matching: find.byKey(AgentMessageSheetBody.previewKey),
        ),
        findsOneWidget,
      );

      // The whole text, when the bridge sent it, shows untagged in place of
      // the preview.
      final whole = "${"a" * 200} and the rest of it.";
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        chat(
          messages: [
            sesoriRow(
              "turn",
              notice: null,
              parts: [
                sesoriTool(
                  "ask",
                  name: "message_agent",
                  detail: SesoriToolDetail.messageAgent(
                    agentId: "seo",
                    agentName: "SEO",
                    preview: long,
                    workItem: null,
                    messageId: "msg-1",
                    truncated: true,
                    text: whole,
                  ),
                ),
              ],
            ),
            reply,
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AgentTalkRow.openKey));
      await tester.pumpAndSettle();
      expect(find.text(whole), findsOneWidget);
      expect(find.byKey(AgentMessageSheetBody.previewKey), findsNothing);

      // A message shorter than the preview's limit is whole.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(chat(messages: [ask("Check /pricing."), reply]));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AgentTalkRow.openKey));
      await tester.pumpAndSettle();
      expect(find.byKey(AgentMessageSheetBody.previewKey), findsNothing);

      // A preview the bridge shortened to fit its line, and says it cut.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(chat(messages: [ask('"Fix" the titles', truncated: true), reply]));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AgentTalkRow.openKey));
      await tester.pumpAndSettle();
      expect(find.byKey(AgentMessageSheetBody.previewKey), findsOneWidget);
    });

    testWidgets("in Sesori's chat, Sesori's message shows its work item's chip as the message and as a reply", (
      tester,
    ) async {
      final opened = <String>[];
      const item = SesoriWorkItemRef(id: "w1", name: "Pricing titles");
      Widget chat({required List<MessageWithParts> messages}) => _presented(
        createPendingPageCubit: _unusedPage,
        child: SesoriAgentLinks(
          openAgent: ({required agentId, required agentName}) => opened.add(agentId),
          child: _SessionDetailMessageListHarness(initialMessages: messages, initialStreamingText: const {}),
        ),
      );
      MessageWithParts ask(String preview) => sesoriRow(
        "turn",
        notice: null,
        parts: [
          sesoriTool(
            "ask",
            name: "message_agent",
            detail: SesoriToolDetail.messageAgent(
              truncated: false,
              messageId: "msg-1",
              text: null,
              agentId: "seo",
              agentName: "SEO",
              preview: preview,
              workItem: item,
            ),
          ),
        ],
      );
      final agent = sesoriRow("seo", notice: fromAgent("SEO", count: 1), parts: [text("seo", "Dropped 4.")]);
      final chipInReply = find.descendant(
        of: find.byKey(AgentMessageSheetBody.replyKey),
        matching: find.byKey(AgentMessageSheetBody.workItemKey),
      );
      Future<void> open({required List<MessageWithParts> messages}) async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(chat(messages: messages));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(AgentTalkRow.openKey));
        await tester.pumpAndSettle();
      }

      // As the message, cut to its preview: the chip sits under it, not in the reply.
      await open(messages: [ask("a" * 200), agent]);
      expect(find.text("Sesori → SEO"), findsOneWidget);
      expect(find.byKey(AgentMessageSheetBody.workItemKey), findsOneWidget);
      expect(chipInReply, findsNothing);

      // As the reply, cut to its preview: the chip sits in the reply.
      await open(messages: [agent, ask("a" * 200)]);
      expect(find.text("SEO → Sesori"), findsOneWidget);
      expect(chipInReply, findsOneWidget);

      // As a whole short reply too, and it opens the agent.
      await open(messages: [agent, ask("Fix the titles.")]);
      expect(find.byKey(AgentMessageSheetBody.previewKey), findsNothing);
      expect(find.descendant(of: chipInReply, matching: find.text("Pricing titles")), findsOneWidget);
      await tester.tap(chipInReply);
      await tester.pumpAndSettle();
      expect(opened, ["seo"]);
      expect(find.byType(AgentMessageSheetBody), findsNothing);
    });

    testWidgets("in Sesori's chat, an agent's message without a reply opens its sheet alone", (tester) async {
      await tester.pumpWidget(
        _presented(
          createPendingPageCubit: _unusedPage,
          child: SesoriAgentLinks(
            openAgent: ({required agentId, required agentName}) {},
            child: _SessionDetailMessageListHarness(
              initialMessages: [
                sesoriRow("seo", notice: fromAgent("SEO", count: 1), parts: [text("seo", "Dropped 4.")]),
              ],
              initialStreamingText: const {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining("SEO messaged Sesori · 1 message", findRichText: true), findsOneWidget);
      await tester.tap(find.byKey(AgentTalkRow.openKey));
      await tester.pumpAndSettle();

      expect(find.text("SEO → Sesori"), findsOneWidget);
      expect(find.text("Dropped 4."), findsOneWidget);
      expect(find.byKey(AgentMessageSheetBody.replyKey), findsNothing);
    });

    testWidgets("in Sesori's chat, a talk with a recipient not yet known opens in place", (tester) async {
      final opened = <String>[];
      await tester.pumpWidget(
        SesoriAgentLinks(
          openAgent: ({required agentId, required agentName}) => opened.add(agentId),
          child: _SessionDetailMessageListHarness(
            initialMessages: [
              sesoriRow("seo", notice: fromAgent("SEO", count: 1), parts: [text("seo", "Dropped 4.")]),
              sesoriRow(
                "turn",
                notice: null,
                parts: const [
                  MessagePart.tool(
                    id: "ask",
                    sessionID: "session-1",
                    messageID: "turn",
                    tool: "mcp__sesori_bridge__message_agent",
                    state: ToolState(
                      status: ToolStatus.running,
                      title: null,
                      shellCommand: null,
                      output: null,
                      error: null,
                    ),
                    sesoriTool: "message_agent",
                    sesoriDetail: null,
                  ),
                ],
              ),
            ],
            initialStreamingText: const {},
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining("SEO messaged Sesori · 2 messages", findRichText: true), findsOneWidget);
      expect(find.byKey(AgentTalkRow.openKey), findsNothing);
      expect(find.byKey(AgentTalkRow.toggleKey), findsOneWidget);
      expect(opened, isEmpty);
    });

    testWidgets("Sesori's message to an agent not yet named says Sesori messaged an agent", (tester) async {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: [
            sesoriRow(
              "turn",
              notice: null,
              parts: const [
                MessagePart.tool(
                  id: "ask",
                  sessionID: "session-1",
                  messageID: "turn",
                  tool: "mcp__sesori_bridge__message_agent",
                  state: ToolState(
                    status: ToolStatus.running,
                    title: null,
                    shellCommand: null,
                    output: null,
                    error: null,
                  ),
                  sesoriTool: "message_agent",
                  sesoriDetail: null,
                ),
              ],
            ),
          ],
          initialStreamingText: const {},
        ),
      );
      await tester.pump();

      expect(find.textContaining("Sesori messaged an agent · 1 message", findRichText: true), findsOneWidget);
    });

    testWidgets("in Sesori's chat, an open talk stays open when its recipient becomes known", (tester) async {
      final seo = sesoriRow("seo", notice: fromAgent("SEO", count: 1), parts: [text("seo", "Dropped 4.")]);
      await tester.pumpWidget(
        SesoriAgentLinks(
          openAgent: ({required agentId, required agentName}) {},
          child: _SessionDetailMessageListHarness(
            initialMessages: [
              seo,
              sesoriRow(
                "turn",
                notice: null,
                parts: const [
                  MessagePart.tool(
                    id: "ask",
                    sessionID: "session-1",
                    messageID: "turn",
                    tool: "mcp__sesori_bridge__message_agent",
                    state: ToolState(
                      status: ToolStatus.running,
                      title: null,
                      shellCommand: null,
                      output: null,
                      error: null,
                    ),
                    sesoriTool: "message_agent",
                    sesoriDetail: null,
                  ),
                ],
              ),
            ],
            initialStreamingText: const {},
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(AgentTalkRow.toggleKey));
      // The running call's step keeps animating, so pump past the opening.
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining("SEO · Dropped 4.", findRichText: true), findsOneWidget);

      tester
          .state<_SessionDetailMessageListHarnessState>(find.byType(_SessionDetailMessageListHarness))
          .replaceMessages([
            seo,
            sesoriRow(
              "turn",
              notice: null,
              parts: [
                sesoriTool(
                  "ask",
                  name: "message_agent",
                  detail: const SesoriToolDetail.messageAgent(
                    truncated: false,
                    agentId: "seo",
                    agentName: "SEO",
                    preview: "Check /pricing.",
                    workItem: null,
                    messageId: "msg-1",
                    text: null,
                  ),
                ),
              ],
            ),
          ]);
      await tester.pumpAndSettle();

      expect(find.byKey(AgentTalkRow.openKey), findsNothing);
      expect(find.textContaining("SEO · Dropped 4.", findRichText: true), findsOneWidget);
      expect(find.textContaining("Sesori · Check /pricing.", findRichText: true), findsOneWidget);

      await tester.tap(find.byKey(AgentTalkRow.toggleKey));
      await tester.pumpAndSettle();

      expect(find.byKey(AgentTalkRow.openKey), findsOneWidget);
      expect(find.textContaining("SEO · Dropped 4.", findRichText: true), findsNothing);
    });

    testWidgets("in Sesori's chat, a longer talk opens in place and each line opens its message's sheet", (
      tester,
    ) async {
      final opened = <String>[];
      await tester.pumpWidget(
        _presented(
          createPendingPageCubit: _unusedPage,
          child: SesoriAgentLinks(
            openAgent: ({required agentId, required agentName}) => opened.add(agentId),
            child: _SessionDetailMessageListHarness(
              initialMessages: [
                sesoriRow("seo", notice: fromAgent("SEO", count: 1), parts: [text("seo", "Dropped 4.")]),
                sesoriRow(
                  "billing",
                  notice: fromAgent("Billing", count: 1),
                  parts: [text("billing", "Needs a tax ID.")],
                ),
              ],
              initialStreamingText: const {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(AgentTalkRow.openKey), findsNothing);
      await tester.tap(find.byKey(AgentTalkRow.toggleKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey("agentTalk.line.Billing-0")));
      await tester.pumpAndSettle();

      expect(find.text("Billing → Sesori"), findsOneWidget);
      expect(find.byKey(AgentMessageSheetBody.replyKey), findsNothing);
      await tester.tap(find.bySemanticsLabel("Message actions"));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AgentMessageSheetBody.openAgentKey));
      await tester.pumpAndSettle();

      expect(opened, ["billing"]);
    });

    testWidgets("a failed message to an agent says it was not sent, even with its text", (tester) async {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: [
            sesoriRow(
              "turn",
              notice: null,
              parts: [
                sesoriTool(
                  "ask",
                  name: "message_agent",
                  status: ToolStatus.error,
                  detail: const SesoriToolDetail.messageAgent(
                    truncated: false,
                    agentId: "seo",
                    agentName: "SEO",
                    preview: "Check /pricing.",
                    workItem: null,
                    messageId: "msg-1",
                    text: null,
                  ),
                ),
              ],
            ),
          ],
          initialStreamingText: const {},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining("Couldn't send a message · 1 message", findRichText: true), findsOneWidget);
      expect(find.textContaining("messaged", findRichText: true), findsNothing);
      await tester.tap(find.byKey(AgentTalkRow.toggleKey));
      await tester.pumpAndSettle();

      expect(find.textContaining("Check /pricing.", findRichText: true), findsNothing);
      expect(find.textContaining("Sesori · Couldn't send", findRichText: true), findsOneWidget);
    });

    testWidgets("a move's card opens the earlier conversation read-only", (tester) async {
      final opened = <({String projectId, String sessionId, bool readOnly})>[];
      Future<void> pumpMoved({required String? projectId}) async {
        await tester.pumpWidget(
          _presentedOpening(
            createPendingPageCubit: _unusedPage,
            openExternalLink: ({required url, required mode}) async => false,
            openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
                opened.add((projectId: projectId, sessionId: sessionId, readOnly: readOnly)),
            child: _SessionDetailMessageListHarness(
              projectId: projectId,
              initialMessages: [
                sesoriRow(
                  "moved",
                  notice: const SesoriNotice.harnessChanged(
                    pluginId: "codex",
                    harnessName: "Codex",
                    previousSessionId: "session-before",
                  ),
                  parts: [text("moved", "Sesori moved to a new conversation on Codex")],
                ),
              ],
              initialStreamingText: const {},
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpMoved(projectId: "project-1");
      expect(find.byType(SystemMessageCard), findsNothing);
      expect(find.text("Moved to Codex"), findsOneWidget);
      expect(find.textContaining("Earlier conversation", findRichText: true), findsOneWidget);
      expect(find.byIcon(TablerRegular.chevron_right), findsOneWidget);
      await tester.tap(find.byType(SesoriNoticeCard));
      expect(opened, [(projectId: "project-1", sessionId: "session-before", readOnly: true)]);

      // Without the chat's project there is nothing to open, so nothing offers it.
      await pumpMoved(projectId: null);
      expect(find.text("Moved to Codex"), findsOneWidget);
      expect(find.textContaining("Earlier conversation", findRichText: true), findsNothing);
      expect(find.byIcon(TablerRegular.chevron_right), findsNothing);
    });

    testWidgets("a one-off task's start line and answer card open its session", (tester) async {
      final opened = <({String projectId, String sessionId, String? title, bool readOnly})>[];
      Future<void> pumpTask({required double textScale, required bool done}) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _presentedOpening(
            createPendingPageCubit: _unusedPage,
            openExternalLink: ({required url, required mode}) async => false,
            openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
                opened.add((projectId: projectId, sessionId: sessionId, title: sessionTitle, readOnly: readOnly)),
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: textScale,
              child: _SessionDetailMessageListHarness(
                initialMessages: [
                  sesoriRow(
                    "turn",
                    notice: null,
                    parts: [
                      sesoriTool(
                        "start",
                        name: "start_one_off_task",
                        detail: const SesoriToolDetail.startedOneOffTask(
                          sessionId: "task",
                          projectId: "shop",
                          name: "Check the order form",
                          harnessName: "Codex",
                        ),
                      ),
                    ],
                  ),
                  sesoriRow(
                    "ended",
                    notice: SesoriNotice.oneOffTaskEnded(
                      sessionId: "task",
                      projectId: "shop",
                      name: "Check the order form",
                      harnessName: "Codex",
                      done: done,
                      preview: done ? "Found 2 problems." : "It ended without an answer.",
                    ),
                    parts: [text("ended", "“Check the order form” is done")],
                  ),
                ],
                initialStreamingText: const {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpTask(textScale: 1, done: true);
      expect(find.text("“Check the order form” is done · Codex"), findsOneWidget);
      expect(find.textContaining("Found 2 problems.", findRichText: true), findsOneWidget);
      await tester.tap(find.textContaining("Started “Check the order form” · Codex", findRichText: true));
      await tester.tap(find.text("“Check the order form” is done · Codex"));
      const task = (projectId: "shop", sessionId: "task", title: "Check the order form", readOnly: false);
      expect(opened, [task, task]);

      // The largest text size wraps both; an overflow would fail the test.
      await pumpTask(textScale: 3.1, done: false);
      expect(find.text("“Check the order form” didn't finish · Codex"), findsOneWidget);
      expect(find.textContaining("It ended without an answer.", findRichText: true), findsOneWidget);
      final started = tester.renderObject<RenderParagraph>(
        find.textContaining("Started “Check the order form” · Codex", findRichText: true).first,
      );
      expect(started.didExceedMaxLines, isFalse);
    });

    testWidgets("taken-over tasks show the bridge's line, which says how many are off", (tester) async {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: [
            sesoriRow(
              "tasks",
              notice: const SesoriNotice.reassignDuties(dutyIds: ["d1", "d2"]),
              parts: [text("tasks", "Sesori took over 2 scheduled tasks. 1 is off.")],
            ),
          ],
          initialStreamingText: const {},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SesoriNoticeCard), findsOneWidget);
      expect(find.text("Sesori took over 2 scheduled tasks. 1 is off."), findsOneWidget);
    });

    testWidgets("each declined form is a quiet line that says why, whole on a small phone with large text", (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 1400);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: [
            sesoriRow(
              "forms",
              notice: const SesoriNotice.formsDeclined(
                forms: [
                  SesoriDeclinedForm(serverName: "Team Notes", reason: SesoriFormDeclineReason.secret),
                  SesoriDeclinedForm(serverName: "Team Notes", reason: SesoriFormDeclineReason.unsupported),
                  SesoriDeclinedForm(serverName: null, reason: SesoriFormDeclineReason.secret),
                  SesoriDeclinedForm(serverName: null, reason: SesoriFormDeclineReason.unsupported),
                  SesoriDeclinedForm(serverName: "Team Notes", reason: SesoriFormDeclineReason.unknown),
                ],
              ),
              parts: [text("forms", "The bridge's own text")],
            ),
          ],
          initialStreamingText: const {},
        ),
      );
      await tester.pumpAndSettle();

      for (final line in [
        "Sesori declined a form · Team Notes asked for something secret",
        "Sesori declined a form · It can't show what Team Notes asked for",
        "Sesori declined a form · A tool asked for something secret",
        "Sesori declined a form · It can't show what a tool asked for",
        "Sesori declined a form",
      ]) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(line, findRichText: true).last);
        expect(paragraph.didExceedMaxLines, isFalse, reason: line);
      }
      // The last line is the short one, so its icon and its first line are easy to compare.
      final firstLine = tester
          .renderObject<RenderParagraph>(find.text("Sesori declined a form", findRichText: true).last)
          .getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 1))
          .first
          .toRect();
      final textTop = tester.getTopLeft(find.text("Sesori declined a form", findRichText: true).last).dy;
      expect(
        tester.getCenter(find.byIcon(TablerRegular.forms).last).dy,
        moreOrLessEquals(textTop + firstLine.center.dy, epsilon: 2),
      );
      expect(find.byType(SesoriNoticeCard), findsNothing);
      expect(find.textContaining("The bridge's own text", findRichText: true), findsNothing);
    });

    testWidgets("notices show as cards and dividers, and answered pages open from the shell", (tester) async {
      final opened = <List<String>>[];
      final openedTodos = <String>[];
      await tester.pumpWidget(
        withActions(
          opened: opened,
          openedTodos: openedTodos,
          child: _SessionDetailMessageListHarness(
            initialMessages: [
              sesoriRow(
                "codex",
                notice: const SesoriNotice.harnessSet(pluginId: "codex", harnessName: "Codex"),
                parts: [text("codex", "Sesori now runs on Codex")],
              ),
              sesoriRow("check", notice: const SesoriNotice.checkIn(), parts: [text("check", "Sesori checks in")]),
              sesoriRow(
                "skill",
                notice: const SesoriNotice.skillLearned(
                  skillId: "gsc",
                  name: "Search Console first",
                  agentId: "seo",
                  agentName: "SEO",
                ),
                parts: [text("skill", "SEO learned a skill")],
              ),
              sesoriRow(
                "script",
                notice: const SesoriNotice.dutyScriptFailing(
                  dutyId: "d1",
                  lastLines: ["```", "curl: (6) Could not resolve host"],
                ),
                parts: [text("script", "The script of duty “Uptime” failed 3 times in a row.")],
              ),
              sesoriRow(
                "output",
                notice: const SesoriNotice.dutyOutputAdded(dutyName: "Price watch", itemName: "Check prices"),
                parts: [text("output", "Duty “Price watch” added new output to “Check prices”.")],
              ),
              sesoriRow(
                "answers",
                notice: const SesoriNotice.pagesAnswered(pageIds: ["p1"], todoIds: []),
                parts: [text("answers", "You answered “Tax ID”.")],
              ),
              sesoriRow(
                "ask",
                notice: const SesoriNotice.todoQuestion(todoId: "t1", todoTitle: "Add DNS", question: "Which zone?"),
                parts: [text("ask", "You asked about “Add DNS”: Which zone?")],
              ),
            ],
            initialStreamingText: const {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SystemMessageCard), findsNothing);
      expect(find.text("Sesori now runs on Codex"), findsOneWidget);
      // The line sits in the middle and keeps the side margin the cards have.
      final chat = tester.getRect(find.byType(_SessionDetailMessageListHarness));
      final divider = find.byType(SesoriNoticeDivider);
      final lines = find.descendant(of: divider, matching: find.byType(PregoDivider));
      final left = tester.getRect(lines.first).left - chat.left;
      expect(left, greaterThanOrEqualTo(PregoSpacing.xl));
      expect(chat.right - tester.getRect(lines.last).right, moreOrLessEquals(left));
      expect(find.text("Sesori checked in on its own"), findsOneWidget);
      expect(find.text("SEO learned a skill"), findsOneWidget);
      expect(find.textContaining("“Search Console first”. SEO only.", findRichText: true), findsOneWidget);

      expect(find.text("Duty “Price watch” ran"), findsOneWidget);
      expect(find.textContaining("Added new output to “Check prices”.", findRichText: true), findsOneWidget);

      expect(find.text("A duty's script keeps failing"), findsOneWidget);
      expect(find.textContaining("Could not resolve host", findRichText: true), findsOneWidget);
      // A fence in the output stays output: the block's own fence is longer.
      expect(find.textContaining("```", findRichText: true), findsOneWidget);

      await tester.tap(find.text("Your answers went to Sesori"));
      expect(opened, [
        ["p1"],
      ]);

      await tester.tap(find.text("You sent “Add DNS” back to refine"));
      expect(openedTodos, ["t1"]);
      expect(find.textContaining("Which zone?", findRichText: true), findsOneWidget);
    });

    testWidgets("an answers card with only To-do outcomes opens them; one with pages opens the pages", (tester) async {
      final opened = <List<String>>[];
      final openedSettled = <List<String>>[];
      await tester.pumpWidget(
        SesoriChatActions(
          openAnsweredPages: ({required pageIds}) => opened.add(pageIds),
          openTodo: ({required todoId}) {},
          openSettledTodos: ({required todoIds}) => openedSettled.add(todoIds),
          undoSkillShare: ({required skillId}) async => SkillShareUndo.undone,
          createPendingPageCubit: ({required pageId}) => throw UnimplementedError("Question pages are not under test"),
          composerTakesKeyboard: false,
          child: _SessionDetailMessageListHarness(
            initialMessages: [
              sesoriRow(
                "done",
                notice: const SesoriNotice.pagesAnswered(pageIds: [], todoIds: ["dns"]),
                parts: [text("done", "You marked “Add DNS” done.")],
              ),
              sesoriRow(
                "both",
                notice: const SesoriNotice.pagesAnswered(pageIds: ["p1"], todoIds: ["mx"]),
                parts: [text("both", "You answered “Tax ID” and marked “Add MX” done.")],
              ),
            ],
            initialStreamingText: const {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      Finder card(String about) => find.ancestor(
        of: find.textContaining(about, findRichText: true),
        matching: find.byType(SesoriNoticeCard),
      );
      await tester.tap(card("Add DNS"));
      expect(openedSettled, [
        ["dns"],
      ]);
      expect(opened, isEmpty);

      await tester.tap(card("Add MX"));
      expect(opened, [
        ["p1"],
      ]);
      expect(openedSettled, hasLength(1));
    });

    testWidgets("a shared skill offers Undo only where the shell can take it back", (tester) async {
      final share = sesoriRow(
        "turn",
        notice: null,
        parts: [
          sesoriTool(
            "share",
            name: "share_skill",
            detail: const SesoriToolDetail.shareSkill(skillId: "fri", name: "No Friday pushes"),
          ),
        ],
      );
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(initialMessages: [share], initialStreamingText: const {}),
      );
      await tester.pumpAndSettle();

      expect(find.text("Sesori shared a skill with everyone"), findsOneWidget);
      expect(find.byKey(SesoriSkillShareCard.undoKey), findsNothing);

      final undone = <String>[];
      var outcome = SkillShareUndo.failed;
      Future<void> showCard() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          withActions(
            undo: ({required skillId}) async {
              undone.add(skillId);
              return outcome;
            },
            child: _SessionDetailMessageListHarness(initialMessages: [share], initialStreamingText: const {}),
          ),
        );
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(
        withActions(
          undo: ({required skillId}) async {
            undone.add(skillId);
            return outcome;
          },
          child: _SessionDetailMessageListHarness(initialMessages: [share], initialStreamingText: const {}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(SesoriSkillShareCard.undoKey));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't undo. Try again."), findsOneWidget);

      outcome = SkillShareUndo.undone;
      await tester.tap(find.byKey(SesoriSkillShareCard.undoKey));
      await tester.pumpAndSettle();
      expect(undone, ["fri", "fri"]);
      expect(find.text("Undone: it no longer applies to every agent."), findsOneWidget);
      expect(find.byKey(SesoriSkillShareCard.undoKey), findsNothing);

      // After a reload the card offers Undo again; the bridge answers that it
      // was already undone, or that the skill is gone.
      outcome = SkillShareUndo.alreadyUndone;
      await showCard();
      await tester.tap(find.byKey(SesoriSkillShareCard.undoKey));
      await tester.pumpAndSettle();
      expect(find.text("Already undone: it no longer applies to every agent."), findsOneWidget);
      expect(find.byKey(SesoriSkillShareCard.undoKey), findsNothing);

      outcome = SkillShareUndo.skillGone;
      await showCard();
      await tester.tap(find.byKey(SesoriSkillShareCard.undoKey));
      await tester.pumpAndSettle();
      expect(find.text("This skill no longer exists, so there is nothing to undo."), findsOneWidget);
      expect(find.byKey(SesoriSkillShareCard.undoKey), findsNothing);
    });
  });

  testWidgets("a Sesori notice about a page reopens it on tap; a notice without one is no button", (tester) async {
    final session = _MockSessionDetailCubit();
    whenListen(
      session,
      const Stream<SessionDetailState>.empty(),
      initialState: const SessionDetailState.loading(launchHandoff: null, seededComposer: null),
    );
    final page = _MockPendingPageCubit();
    whenListen(page, const Stream<PendingPageState>.empty(), initialState: const PageMissing());
    when(() => page.canReject).thenReturn(true);
    when(() => page.requiresAnswers).thenReturn(true);
    final opened = <({String requestId, String sessionId})>[];
    const answered = MessageWithParts(
      info: Message.assistant(
        id: "answered",
        // The root session the notice sits on, not the parts' session.
        sessionID: "session-root",
        agent: null,
        modelID: null,
        providerID: null,
        sender: MessageSender.sesori,
        time: null,
        notice: null,
      ),
      parts: [
        MessagePart.text(
          id: "answered-part",
          sessionID: "session-1",
          messageID: "answered",
          text: "You answered “Release plan”.",
          noticePageRequestId: "sesori-page-fixture",
        ),
      ],
    );
    await tester.pumpWidget(
      BlocProvider<SessionDetailCubit>.value(
        value: session,
        child: _presented(
          createPendingPageCubit: ({required requestId, required sessionId}) {
            opened.add((requestId: requestId, sessionId: sessionId));
            return page;
          },
          child: _SessionDetailMessageListHarness(
            initialMessages: [
              _automatedMessage(messageId: "plain", text: "You allowed pausing it.", sender: MessageSender.sesori),
              answered,
            ],
            initialStreamingText: const {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Finder buttonAround(String text) => find.ancestor(
      of: find.text(text),
      matching: find.byWidgetPredicate((widget) => widget is Semantics && (widget.properties.button ?? false)),
    );

    expect(buttonAround("You allowed pausing it."), findsNothing);
    expect(buttonAround("You answered “Release plan”."), findsOneWidget);
    expect(find.byIcon(TablerRegular.chevron_right), findsOneWidget);

    await tester.tap(find.text("You allowed pausing it."));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
    expect(find.byType(QuestionPageScreen), findsNothing);

    // The card takes the tap, around content that doesn't hit-test on Android.
    await tester.tap(find.widgetWithText(SystemMessageCard, "You answered “Release plan”."));
    await tester.pumpAndSettle();
    expect(opened, [(requestId: "sesori-page-fixture", sessionId: "session-root")]);
    // The lookup decides what the page shows; a page that is gone says so.
    expect(find.text("This page is no longer available."), findsOneWidget);
  });

  testWidgets(
    "an Automation card shows a lone step's row; a turn and a card of two steps, even split by text, keep their counts",
    (
      tester,
    ) async {
      MessagePart tool({required String messageId, required String id, required String name}) => MessagePart.tool(
        id: id,
        sessionID: "session-1",
        messageID: messageId,
        tool: name,
        state: const ToolState(
          status: ToolStatus.completed,
          title: null,
          shellCommand: null,
          output: null,
          error: null,
        ),
        sesoriTool: null,
        sesoriDetail: null,
      );
      MessageWithParts assistant({
        required String id,
        required MessageSender sender,
        required List<MessagePart> parts,
      }) => MessageWithParts(
        info: Message.assistant(
          id: id,
          sessionID: "session-1",
          agent: null,
          modelID: null,
          providerID: null,
          sender: sender,
          time: null,
          notice: null,
        ),
        parts: parts,
      );

      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: [
            assistant(
              id: "turn",
              sender: MessageSender.agent,
              parts: [tool(messageId: "turn", id: "turn-tool", name: "read")],
            ),
            assistant(
              id: "lone",
              sender: MessageSender.system,
              parts: [tool(messageId: "lone", id: "lone-tool", name: "lint report")],
            ),
            assistant(
              id: "pair",
              sender: MessageSender.system,
              parts: [
                tool(messageId: "pair", id: "pair-tool-1", name: "build report"),
                tool(messageId: "pair", id: "pair-tool-2", name: "test report"),
              ],
            ),
            // Text splits these steps into two groups; the card still holds two.
            assistant(
              id: "split",
              sender: MessageSender.system,
              parts: [
                tool(messageId: "split", id: "split-tool-1", name: "audit report"),
                const MessagePart.text(id: "split-text", sessionID: "session-1", messageID: "split", text: "Between"),
                tool(messageId: "split", id: "split-tool-2", name: "deploy report"),
              ],
            ),
          ],
          initialStreamingText: const {},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Between"), findsOneWidget);
      expect(find.text("Audit report"), findsNothing);
      expect(find.text("Deploy report"), findsNothing);
      // The agent turn's group and each of the split card's two groups.
      expect(find.text("1 step"), findsNWidgets(3));
      expect(find.text("Read"), findsNothing);
      expect(find.text("Lint report"), findsOneWidget);
      expect(find.text("2 steps"), findsOneWidget);
      expect(find.text("Build report"), findsNothing);
    },
  );

  testWidgets("renders bridge-queued prompts as cancellable queued bubbles", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: const [],
        initialStreamingText: const {},
        initialBridgeQueuedPrompts: const [
          QueuedSessionPrompt(
            commandSource: null,
            handoff: null,
            id: "prm_1",
            text: "steer it",
            command: null,
            attachmentCount: 1,
            createdAt: 100,
          ),
          QueuedSessionPrompt(
            commandSource: null,
            handoff: null,
            id: "prm_2",
            text: "src",
            command: "review",
            attachmentCount: 0,
            createdAt: 200,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("steer it"), findsOneWidget);
    expect(find.text("1 attachment"), findsOneWidget);
    expect(find.text("/review src"), findsOneWidget);
    expect(find.text("Cancel"), findsNWidgets(2));

    await tester.tap(
      find.descendant(
        of: find.ancestor(of: find.text("steer it"), matching: find.byType(QueuedMessageBubble)),
        matching: find.text("Cancel"),
      ),
    );
    await tester.pumpAndSettle();

    expect(harnessKey.currentState?.cancelledBridgePromptIds, ["prm_1"]);
    expect(find.text("steer it"), findsNothing);
    expect(find.text("/review src"), findsOneWidget);
  });

  for (final text in ["Review these images", ""]) {
    testWidgets("keeps local thumbnails through bridge sending with ${text.isEmpty ? 'no text' : 'text'}", (
      tester,
    ) async {
      final attachments = [
        for (var i = 0; i < 2; i++)
          ComposerImageAttachment(
            mime: "image/png",
            bytes: base64Decode(
              "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAAAAAA6fptVAAAACklEQVR4nGNgAAAAAgABSK+kcQAAAABJRU5ErkJggg==",
            ),
            filename: "Fixture $i.png",
          ),
      ];
      final submission = QueuedSessionSubmission.text(
        missingAttachmentCount: 0,
        promptId: "image-prompt",
        text: text,
        inputMode: ComposerInputMode.typed,
        attachments: attachments,
        agent: null,
        agentModel: null,
        fastMode: false,
      );
      final prompt = QueuedSessionPrompt(
        commandSource: null,
        handoff: null,
        id: submission.promptId,
        text: submission.displayText,
        command: null,
        attachmentCount: attachments.length,
        createdAt: 100,
      );
      final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: harnessKey,
          initialMessages: const [],
          initialStreamingText: const {},
          initialQueuedMessages: [submission],
        ),
      );
      await tester.pumpAndSettle();

      void expectThumbnails() {
        final previews = tester.widgetList<Image>(find.byType(Image)).toList();
        expect(previews, hasLength(attachments.length));
        for (var i = 0; i < previews.length; i++) {
          final provider = previews[i].image as ResizeImage;
          expect((provider.imageProvider as MemoryImage).bytes, same(attachments[i].bytes));
        }
        expect(tester.takeException(), isNull);
      }

      expectThumbnails();
      harnessKey.harness.beginSending();
      await tester.pump();
      expectThumbnails();

      harnessKey.harness.acceptSendingSubmission();
      await tester.pumpAndSettle();
      expectThumbnails();

      harnessKey.harness.updateBridgeQueue(prompts: [prompt], attachments: {submission.promptId: attachments});
      await tester.pumpAndSettle();
      expectThumbnails();

      harnessKey.harness.updateBridgeQueue(
        prompts: [prompt.copyWith(dispatchState: QueuedPromptDispatchState.dispatched)],
        attachments: {submission.promptId: attachments},
      );
      await tester.pump();
      expectThumbnails();
      await tester.pump(const Duration(milliseconds: 300));
      expectThumbnails();
      expect(find.byType(QueuedMessageBubble), findsOneWidget);

      harnessKey.harness.deliverBridgePrompt(
        promptId: submission.promptId,
        message: _message(
          messageId: "delivered-image-prompt",
          role: "user",
          text: "Delivered prompt",
          promptId: submission.promptId,
        ),
        insertionIndex: 0,
      );
      await tester.pumpAndSettle();
      expect(_waitingBubble, findsNothing);
      expect(find.byType(Image), findsNothing);
      expect(find.text("Delivered prompt"), findsOneWidget);
    });
  }

  testWidgets("coalesced handoff and scrolling keep previews while absent preview data falls back to counts", (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final attachment = ComposerImageAttachment(
      mime: "image/png",
      bytes: base64Decode(
        "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAAAAAA6fptVAAAACklEQVR4nGNgAAAAAgABSK+kcQAAAABJRU5ErkJggg==",
      ),
      filename: "Fixture.png",
    );
    final submission = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "image-prompt",
      text: "Review this image",
      inputMode: ComposerInputMode.typed,
      attachments: [attachment],
      agent: null,
      agentModel: null,
      fastMode: false,
    );
    const prompt = QueuedSessionPrompt(
      commandSource: null,
      handoff: null,
      id: "image-prompt",
      text: "Review this image",
      command: null,
      attachmentCount: 1,
      createdAt: 100,
      dispatchState: QueuedPromptDispatchState.dispatched,
    );
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 30),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();
    harnessKey.harness.sendDirectly(submission);
    // No pump: a fast bridge handoff can coalesce both local states away.
    harnessKey.harness.updateBridgeQueue(
      prompts: [prompt],
      attachments: {
        submission.promptId: [attachment],
      },
    );
    await _pumpListUpdate(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Image), findsOneWidget);

    await _sendPointerScroll(tester: tester, target: find.byKey(_listViewKey), delta: const Offset(0, -1600));
    await _pumpListUpdate(tester);
    expect(_position(tester).pixels, greaterThan(1000));
    expect(_waitingBubble, findsNothing);
    await tester.tap(find.byKey(_jumpToLatestKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    expect(
      tester.widget<QueuedMessageBubble>(find.byType(QueuedMessageBubble)).localAttachments.single,
      same(attachment),
    );

    // The bounded owner may evict an older preview while its row is pending.
    harnessKey.harness.updateBridgeQueue(prompts: [prompt], attachments: const {});
    await _pumpListUpdate(tester);
    expect(find.text("1 attachment"), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a failed send shows Couldn't send with Retry while later messages stay queued", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: const [],
        initialStreamingText: const {},
        initialQueuedMessages: [
          _textSubmission(promptId: "prm_failed", text: "first"),
          _textSubmission(promptId: "prm_later", text: "second"),
        ],
      ),
    );
    await tester.pumpAndSettle();
    harnessKey.harness.beginSending();
    await tester.pump();
    harnessKey.harness.failSending();
    await tester.pumpAndSettle();

    expect(find.text("Couldn’t send"), findsOneWidget);
    expect(find.text("Queued"), findsOneWidget);
    expect(find.widgetWithText(TextButton, "Remove"), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, "Retry"));
    await tester.pumpAndSettle();

    expect(harnessKey.harness.retriedFailedSends, 1);
    expect(find.text("Couldn’t send"), findsNothing);
    expect(find.text("first"), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a refused send shows the harness's reason under Couldn't send", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: const [],
        initialStreamingText: const {},
        initialQueuedMessages: [_textSubmission(promptId: "prm_failed", text: "first")],
      ),
    );
    await tester.pumpAndSettle();
    harnessKey.harness.beginSending();
    await tester.pump();
    final reason = List.filled(3, "Switch Codex back to proxy to continue it.").join(" ");
    harnessKey.harness.failSending(reason: reason);
    await tester.pumpAndSettle();

    expect(find.text("Couldn’t send"), findsOneWidget);
    expect(find.text(reason), findsOneWidget);
    expect(find.text("first"), findsOneWidget);
    expect(find.widgetWithText(TextButton, "Retry"), findsOneWidget);
    // It reads as part of the message: no wider than a bubble's text, and ending
    // where the status line ends rather than running across the pane.
    final row = tester.getSize(find.byType(UserMessageBubble).last);
    final line = tester.getRect(find.text(reason));
    final remove = tester.getRect(find.widgetWithText(TextButton, "Remove"));
    expect(line.width, lessThanOrEqualTo(UserMessageBubble.maxContentWidth(rowWidth: row.width)));
    expect(line.right, moreOrLessEquals(remove.right, epsilon: 0.01));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a send refused for a gone pick names it, and only a command can't be retried", (tester) async {
    final loc = AppLocalizationsEn();
    for (final (pick, name, reason, canRetry) in [
      (PromptPick.model, "Opus 5.5", loc.sessionDetailSendFailedModelUnavailable("Opus 5.5"), true),
      (PromptPick.effort, "high", loc.sessionDetailSendFailedEffortUnavailable("High"), true),
      (PromptPick.agent, "Plan", loc.sessionDetailSendFailedAgentUnavailable("Plan"), true),
      (PromptPick.command, "review", loc.sessionDetailSendFailedCommandUnavailable("review"), false),
    ]) {
      final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: harnessKey,
          initialMessages: const [],
          initialStreamingText: const {},
          initialQueuedMessages: [_textSubmission(promptId: "prm_gone", text: "first")],
        ),
      );
      await tester.pumpAndSettle();
      harnessKey.harness.beginSending();
      await tester.pump();
      harnessKey.harness.failSendingWith(
        failure: PromptSendFailure.pickUnavailable(pick: pick, name: name),
      );
      await tester.pumpAndSettle();

      expect(find.text(reason), findsOneWidget);
      expect(find.widgetWithText(TextButton, "Retry"), canRetry ? findsOneWidget : findsNothing);
      expect(find.widgetWithText(TextButton, "Remove"), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a restored message says in words that its attachment is gone, waiting and failed", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    final lost = find.text(AppLocalizationsEn().sessionDetailEditBannerLeftOut(1));
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: const [],
        initialStreamingText: const {},
        initialQueuedMessages: const [
          QueuedTextSubmission(
            promptId: "prm_restored",
            text: "",
            inputMode: ComposerInputMode.typed,
            attachments: [],
            missingAttachmentCount: 1,
            agent: null,
            agentModel: null,
            fastMode: false,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(lost, findsOneWidget);

    harnessKey.harness.beginSending();
    await tester.pump();
    harnessKey.harness.failSendingWith(failure: const PromptSendFailure.notFound(canRetry: false, accepted: false));
    await tester.pumpAndSettle();
    expect(lost, findsOneWidget);
    expect(find.widgetWithText(TextButton, "Retry"), findsNothing);
    expect(find.widgetWithText(TextButton, "Remove"), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("only a message that may have reached the harness says it may not have been sent", (tester) async {
    for (final (:accepted, :canRetry) in [
      (accepted: true, canRetry: true),
      (accepted: true, canRetry: false),
      (accepted: false, canRetry: true),
      (accepted: false, canRetry: false),
    ]) {
      final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: harnessKey,
          initialMessages: const [],
          initialStreamingText: const {},
          initialQueuedMessages: [_textSubmission(promptId: "prm_lost", text: "first")],
        ),
      );
      await tester.pumpAndSettle();
      harnessKey.harness.beginSending();
      await tester.pump();
      harnessKey.harness.failSendingWith(
        failure: PromptSendFailure.notFound(canRetry: canRetry, accepted: accepted),
      );
      await tester.pumpAndSettle();

      expect(find.text("May not have been sent"), accepted ? findsOneWidget : findsNothing);
      expect(find.text("Couldn’t send"), accepted ? findsNothing : findsOneWidget);
      expect(find.widgetWithText(TextButton, "Retry"), canRetry ? findsOneWidget : findsNothing);
      expect(find.widgetWithText(TextButton, "Remove"), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }

    // The bridge's own rows say what it knows, whatever this app's rows say.
    for (final (state, label, other) in [
      (QueuedPromptDispatchState.notSent, "Couldn’t send", "May not have been sent"),
      (QueuedPromptDispatchState.maybeSent, "May not have been sent", "Couldn’t send"),
    ]) {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: const [],
          initialStreamingText: const {},
          initialQueuedMessages: const [],
          initialBridgeQueuedPrompts: [
            QueuedSessionPrompt(
              id: "prm_lost",
              text: "first",
              command: null,
              commandSource: null,
              attachmentCount: 0,
              createdAt: 100,
              dispatchState: state,
              handoff: null,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
      expect(find.text(other), findsNothing);
      expect(find.widgetWithText(TextButton, "Retry"), findsOneWidget);
      expect(find.widgetWithText(TextButton, "Remove"), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets("a send without an answer says it may not have been sent, also a launch follow-up", (tester) async {
    for (final mayHaveArrived in [true, false]) {
      for (final followUp in [true, false]) {
        final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
        final submission = _textSubmission(promptId: "prm_silent", text: "first");
        final failure = PromptSendFailure.uncertain(mayHaveArrived: mayHaveArrived);
        await tester.pumpWidget(
          _SessionDetailMessageListHarness(
            key: harnessKey,
            initialMessages: const [],
            initialStreamingText: const {},
            initialQueuedMessages: [if (!followUp) submission],
            launchFollowUps: [if (followUp) LaunchFollowUp.failed(submission: submission, failure: failure)],
          ),
        );
        await tester.pumpAndSettle();
        if (!followUp) {
          harnessKey.harness.beginSending();
          await tester.pump();
          harnessKey.harness.failSendingWith(failure: failure);
          await tester.pumpAndSettle();
        }

        expect(find.text("May not have been sent"), mayHaveArrived ? findsOneWidget : findsNothing);
        expect(find.text("Couldn’t send"), mayHaveArrived ? findsNothing : findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
  });

  testWidgets("a send refused because another app holds the session names the harness, with Retry and Remove", (
    tester,
  ) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: const [],
        initialStreamingText: const {},
        initialQueuedMessages: [_textSubmission(promptId: "prm_held", text: "first")],
      ),
    );
    await tester.pumpAndSettle();
    harnessKey.harness.beginSending();
    await tester.pump();
    harnessKey.harness.failSendingWith(failure: const PromptSendFailure.sessionOpenElsewhere());
    await tester.pumpAndSettle();

    expect(find.text("Couldn’t send"), findsOneWidget);
    expect(find.text(AppLocalizationsEn().sessionDetailSendFailedSessionOpenInHarness("OpenCode")), findsOneWidget);
    expect(find.widgetWithText(TextButton, "Retry"), findsOneWidget);
    expect(find.widgetWithText(TextButton, "Remove"), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a long failure reason stops at four lines and opens on tap", (tester) async {
    final reason = List.filled(6, "This session uses another model provider.").join(" ");
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => SentBubbleLanding(child: child ?? const SizedBox.shrink()),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topRight,
            child: SizedBox(
              width: 280,
              child: QueuedMessageBubble(
                missingAttachmentCount: 0,
                body: null,
                displayText: "first",
                isCommand: false,
                attachmentCount: 0,
                localAttachments: const [],
                presentation: QueuedMessageBubblePresentation.failed(
                  mayHaveBeenSent: false,
                  reason: reason,
                  onRetry: () {},
                  onEdit: null,
                  onRemove: null,
                ),
                shape: const PromptTurnShape.bubble(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Text reasonText() => tester.widget<Text>(find.text(reason));
    expect(reasonText().maxLines, 4);

    await tester.tap(find.text(reason));
    await tester.pumpAndSettle();
    expect(reasonText().maxLines, isNull);
    expect(tester.takeException(), isNull);
  });

  group("in a narrow pane at large text", () {
    Future<void> pumpNarrowBubble(
      WidgetTester tester, {
      required QueuedMessageBubblePresentation presentation,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
            child: SentBubbleLanding(child: child ?? const SizedBox.shrink()),
          ),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topRight,
              child: SizedBox(
                width: 280,
                child: QueuedMessageBubble(
                  missingAttachmentCount: 0,
                  body: null,
                  displayText: "first",
                  isCommand: false,
                  attachmentCount: 0,
                  localAttachments: const [],
                  presentation: presentation,
                  shape: const PromptTurnShape.bubble(),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets("a failed send's actions wrap instead of overflowing", (tester) async {
      var retries = 0;
      var edits = 0;
      var removals = 0;
      await pumpNarrowBubble(
        tester,
        presentation: QueuedMessageBubblePresentation.failed(
          mayHaveBeenSent: false,
          reason: null,
          onRetry: () => retries++,
          onEdit: () => edits++,
          onRemove: () => removals++,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.tap(find.widgetWithText(TextButton, "Retry"));
      await tester.tap(find.widgetWithText(TextButton, "Edit"));
      await tester.tap(find.widgetWithText(TextButton, "Remove"));
      expect(retries, 1);
      expect(edits, 1);
      expect(removals, 1);
    });

    testWidgets("a queued message's line and Cancel wrap instead of overflowing", (tester) async {
      var edits = 0;
      var cancels = 0;
      await pumpNarrowBubble(
        tester,
        presentation: QueuedMessageBubblePresentation.pending(
          sentAt: null,
          onEdit: () => edits++,
          onCancel: () => cancels++,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.tap(find.widgetWithText(TextButton, "Edit"));
      await tester.tap(find.widgetWithText(TextButton, "Cancel"));
      expect(edits, 1);
      expect(cancels, 1);
    });

    testWidgets("a slow send's harness label wraps instead of overflowing", (tester) async {
      const harnessName = "A Very Long Custom Harness Name";
      await pumpNarrowBubble(
        tester,
        presentation: const QueuedMessageBubblePresentation.sending(
          harnessName: harnessName,
          sendingSince: null,
          reservesLine: false,
        ),
      );
      await tester.pump(const Duration(seconds: 3));

      expect(tester.takeException(), isNull);
      expect(find.text("Sending to $harnessName…"), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets("a slow send with no harness name yet just says it is sending", (tester) async {
      await pumpNarrowBubble(
        tester,
        presentation: const QueuedMessageBubblePresentation.sending(
          harnessName: null,
          sendingSince: null,
          reservesLine: false,
        ),
      );
      expect(find.text("Sending"), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      expect(find.text("Sending"), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  testWidgets("a send shows no line until it is slow, and then names the harness", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: const [],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();
    harnessKey.harness.sendDirectly(_textSubmission(promptId: "prm_slow", text: "slow"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text("slow"), findsOneWidget);
    expect(find.text("Sending"), findsNothing);
    await tester.pump(const Duration(milliseconds: 1800));
    expect(find.text("Sending"), findsNothing);
    expect(find.text("Sending to OpenCode…"), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text("Sending"), findsNothing);
    expect(find.text("Sending to OpenCode…"), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a launch's first message keeps its slow-send copy when the transcript takes it over", (tester) async {
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: const [],
        initialStreamingText: const {},
        launchHandoff: SessionLaunchHandoff(
          submission: NewSessionSubmissionSnapshot.text(
            draft: ComposerDraft.typed(text: "first message"),
            attachments: const [],
          ),
          pluginId: "claude",
          startedAt: clock.now().subtract(const Duration(seconds: 3)),
          composer: null,
          followUpIds: const {},
          acceptedFollowUps: const [],
        ),
      ),
    );

    expect(find.text("first message"), findsOneWidget);
    // Named from the launch's plugin, not the list's harness name, so it
    // reads as the new-session screen's bubble did.
    expect(find.text("Sending to Claude Code…"), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a launch's first message turns into its echo in place, above the working row", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: const [],
        initialStreamingText: const {},
        launchHandoff: SessionLaunchHandoff(
          submission: NewSessionSubmissionSnapshot.text(
            draft: ComposerDraft.typed(text: "first message"),
            attachments: const [],
          ),
          pluginId: "claude",
          startedAt: clock.now(),
          composer: null,
          followUpIds: const {},
          acceptedFollowUps: const [],
        ),
      ),
    );
    harnessKey.harness.setBusy(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final promptRow = find.ancestor(of: find.text("first message"), matching: find.byType(AnimatedSize));
    final before = tester.state(promptRow);
    expect(
      tester.getTopLeft(find.text("first message")).dy,
      lessThan(tester.getTopLeft(find.byType(TranscriptWorkingRow)).dy),
    );

    harnessKey.harness.echoLaunch(_message(messageId: "user-1", role: "user", text: "first message"));
    await tester.pump();

    // The bubble's row eases into the echo's instead of remounting elsewhere.
    expect(tester.state(promptRow), same(before));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_waitingBubble, findsNothing);
    expect(find.byType(UserMessageCard), findsOneWidget);
    expect(
      tester.getTopLeft(find.text("first message")).dy,
      lessThan(tester.getTopLeft(find.byType(TranscriptWorkingRow)).dy),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a prompt that wakes an idle session keeps Working… below it from send to delivery", (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [
          _message(messageId: "user-0", role: "user", text: "Earlier"),
          _message(messageId: "assistant-0", role: "assistant", text: "Earlier reply"),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();
    final harness = harnessKey.harness;
    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final working = find.byType(TranscriptWorkingRow);

    // Sent while idle; the session wakes for it, and a prompt sent after it
    // waits below Working.
    harness.sendDirectly(_textSubmission(promptId: "prm_wake", text: "wake it"));
    await tester.pump();
    harness.setBusy(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    harness.enqueueSubmission(_textSubmission(promptId: "prm_next", text: "next"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(top(find.text("wake it")), lessThan(top(working)));
    expect(top(working), lessThan(top(find.text("next"))));

    final workingTop = top(working);
    final workingHeight = tester.getSize(working).height;
    final workingRow = tester.element(working);
    Future<void> expectStill() async {
      for (var frame = 0; frame < 12; frame++) {
        await tester.pump(const Duration(milliseconds: 25));
        expect(top(working), moreOrLessEquals(workingTop, epsilon: 0.5), reason: "frame $frame");
        expect(tester.getSize(working).height, moreOrLessEquals(workingHeight, epsilon: 0.5), reason: "frame $frame");
        expect(tester.getBottomLeft(find.text("wake it")).dy, lessThan(workingTop), reason: "frame $frame");
      }
      expect(tester.element(working), same(workingRow));
    }

    harness.acceptSendingSubmission();
    await expectStill();
    harness.updateBridgeQueue(
      prompts: const [
        QueuedSessionPrompt(
          commandSource: null,
          handoff: null,
          id: "prm_wake",
          text: "wake it",
          command: null,
          attachmentCount: 0,
          createdAt: 100,
          dispatchState: QueuedPromptDispatchState.dispatched,
        ),
      ],
      attachments: const {},
    );
    await expectStill();
    harness.deliverBridgePrompt(
      promptId: "prm_wake",
      message: _message(messageId: "user-1", role: "user", text: "wake it", promptId: "prm_wake"),
      insertionIndex: 2,
    );
    await expectStill();
    expect(find.widgetWithText(UserMessageCard, "wake it"), findsOneWidget);
    expect(top(working), lessThan(top(find.text("next"))));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a bridge-queued summary request shows its writing marker from the start and keeps it on arrival", (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _presented(
        createPendingPageCubit: _unusedPage,
        child: _SessionDetailMessageListHarness(
          key: harnessKey,
          initialMessages: [
            _message(messageId: "user-0", role: "user", text: "Earlier"),
            _message(messageId: "assistant-0", role: "assistant", text: "Earlier reply"),
          ],
          initialStreamingText: const {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final harness = harnessKey.harness;
    const handoff = MessageHandoff.sent(targetSessionId: "target", targetTitle: "Codex review");
    const requestText = "Fixture summary request";
    final marker = find.byType(HandoffMarkerRow);
    void expectNoRawRequest({required String reason}) {
      // Offstage too: a row is measured before it eases in.
      expect(find.byType(HandoffMarkerRow, skipOffstage: false), findsOneWidget, reason: reason);
      expect(find.text(requestText, skipOffstage: false), findsNothing, reason: reason);
      expect(find.byType(TranscriptWorkingRow, skipOffstage: false), findsNothing, reason: reason);
    }

    harness.updateBridgeQueue(
      prompts: const [
        QueuedSessionPrompt(
          commandSource: null,
          handoff: handoff,
          id: "prm_request",
          text: requestText,
          command: null,
          createdAt: 100,
          dispatchState: QueuedPromptDispatchState.dispatched,
        ),
      ],
      attachments: const {},
    );
    await tester.pump();
    expectNoRawRequest(reason: "queued");
    harness.setBusy(true);
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 25));
      expectNoRawRequest(reason: "queued frame $frame");
    }
    expect(find.text("Writing a summary for Codex review…"), findsWidgets);
    final markerTop = tester.getTopLeft(marker).dy;
    final markerRow = tester.element(marker);

    final request = _message(messageId: "request", role: "user", text: requestText, promptId: "prm_request");
    final requestInfo = switch (request.info) {
      final MessageUser user => user.copyWith(handoff: handoff),
      final other => other,
    };
    // The user message can land before its parts, while the bridge still lists the prompt.
    harness.appendNewestMessage(MessageWithParts(info: requestInfo, parts: const []));
    for (var frame = 0; frame < 4; frame++) {
      await tester.pump(const Duration(milliseconds: 25));
      expectNoRawRequest(reason: "partless frame $frame");
    }
    harness.removeMessage("request");
    harness.deliverBridgePrompt(
      promptId: "prm_request",
      message: MessageWithParts(info: requestInfo, parts: request.parts),
      insertionIndex: 2,
    );
    for (var frame = 0; frame < 12; frame++) {
      await tester.pump(const Duration(milliseconds: 25));
      expectNoRawRequest(reason: "delivered frame $frame");
      expect(tester.getTopLeft(marker).dy, moreOrLessEquals(markerTop, epsilon: 0.5), reason: "frame $frame");
    }
    expect(tester.element(marker), same(markerRow));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a bridge-queued handoff prompt shows as its card, never as a bubble, and can be cancelled", (
    tester,
  ) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _presented(
        createPendingPageCubit: _unusedPage,
        child: _SessionDetailMessageListHarness(
          key: harnessKey,
          initialMessages: [_message(messageId: "assistant-0", role: "assistant", text: "Earlier reply")],
          initialStreamingText: const {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    const promptText = "Fixture handoff prompt";
    harnessKey.harness.updateBridgeQueue(
      prompts: const [
        QueuedSessionPrompt(
          commandSource: null,
          handoff: MessageHandoff.received(
            sourceSessionId: "source",
            sourceTitle: "Relay retries",
            summary: "Fixture summary",
            transcriptPath: "/tmp/fixture/transcript.md",
          ),
          id: "prm_handoff",
          text: promptText,
          command: null,
          createdAt: 100,
          dispatchState: QueuedPromptDispatchState.queued,
        ),
      ],
      attachments: const {},
    );
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
      // Offstage too: a row is measured before it eases in.
      expect(find.byType(HandoffCard, skipOffstage: false), findsOneWidget, reason: "frame $frame");
      expect(find.text(promptText, skipOffstage: false), findsNothing, reason: "frame $frame");
      expect(find.byType(UserMessageBubble, skipOffstage: false), findsNothing, reason: "frame $frame");
    }
    expect(find.byType(HandoffCard), findsOneWidget);
    // The source has finished its part, so only the target can withdraw the card.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Cancel"));
    await tester.pumpAndSettle();
    expect(harnessKey.harness.cancelledBridgePromptIds, ["prm_handoff"]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a prompt from another surface that wakes the session sits above Working… when busy lands first", (
    tester,
  ) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [_message(messageId: "user-0", role: "user", text: "Earlier")],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();
    final harness = harnessKey.harness..setBusy(true);
    await tester.pump();
    harness.updateBridgeQueue(
      prompts: const [
        QueuedSessionPrompt(
          commandSource: null,
          handoff: null,
          id: "prm_remote",
          text: "from the desktop",
          command: null,
          attachmentCount: 0,
          createdAt: 100,
          dispatchState: QueuedPromptDispatchState.dispatched,
        ),
      ],
      attachments: const {},
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final working = find.byType(TranscriptWorkingRow);
    expect(tester.getBottomLeft(find.text("from the desktop")).dy, lessThan(tester.getTopLeft(working).dy));

    harness.deliverBridgePrompt(
      promptId: "prm_remote",
      message: _message(messageId: "user-1", role: "user", text: "from the desktop", promptId: "prm_remote"),
      insertionIndex: 1,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getBottomLeft(find.text("from the desktop")).dy, lessThan(tester.getTopLeft(working).dy));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a steer sent while the session works waits below Working…", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [_message(messageId: "user-0", role: "user", text: "Earlier")],
        initialStreamingText: const {},
      ),
    );
    final harness = harnessKey.harness..setBusy(true);
    Future<void> settle() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    // The turn is under way: its reply has started.
    harness.appendNewestMessage(_message(messageId: "assistant-0", role: "assistant", text: "On it"));
    await settle();
    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final working = find.byType(TranscriptWorkingRow);

    harness.sendDirectly(_textSubmission(promptId: "prm_steer", text: "steer it"));
    await settle();
    expect(top(working), lessThan(top(find.text("steer it"))));
    harness.acceptSendingSubmission();
    await settle();
    expect(top(working), lessThan(top(find.text("steer it"))));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("launch follow-ups sit after the first message and ahead of this screen's queue, with their actions", (
    tester,
  ) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: const [],
        initialStreamingText: const {},
        initialQueuedMessages: [_textSubmission(promptId: "prm_own", text: "own")],
        launchHandoff: SessionLaunchHandoff(
          submission: NewSessionSubmissionSnapshot.text(
            draft: ComposerDraft.typed(text: "first message"),
            attachments: const [],
          ),
          pluginId: "claude",
          startedAt: clock.now(),
          composer: null,
          followUpIds: const {"prm_refused", "prm_waiting"},
          acceptedFollowUps: const [],
        ),
        launchFollowUps: [
          LaunchFollowUp.failed(
            submission: _textSubmission(promptId: "prm_refused", text: "refused"),
            failure: const PromptSendFailure.rejected(reason: null),
          ),
          LaunchFollowUp.queued(
            submission: _textSubmission(promptId: "prm_waiting", text: "waiting"),
            since: DateTime(2026),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final tops = [
      for (final text in ["first message", "refused", "waiting", "own"]) tester.getTopLeft(find.text(text)).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
    expect(find.text("Couldn’t send"), findsOneWidget);

    Finder inBubble(String text, String action) => find.descendant(
      of: find.ancestor(of: find.text(text), matching: find.byType(QueuedMessageBubble)),
      matching: find.text(action),
    );
    await tester.tap(inBubble("refused", "Retry"));
    await tester.tap(inBubble("refused", "Remove"));
    await tester.tap(inBubble("waiting", "Cancel"));
    final state = harnessKey.harness;
    expect(state.retriedLaunchFollowUpIds, ["prm_refused"]);
    expect(state.removedLaunchFollowUpIds, ["prm_refused", "prm_waiting"]);

    // A lost response may have reached the bridge: Retry only.
    state.setLaunchFollowUps([
      LaunchFollowUp.failed(
        submission: _textSubmission(promptId: "prm_refused", text: "refused"),
        failure: const PromptSendFailure.uncertain(mayHaveArrived: false),
      ),
    ]);
    await tester.pumpAndSettle();
    expect(inBubble("refused", "Retry"), findsOneWidget);
    expect(inBubble("refused", "Remove"), findsNothing);

    // Refused for options it no longer has: a resend would repeat them, so it
    // says why and offers only Remove.
    state.setLaunchFollowUps([
      LaunchFollowUp.failed(
        submission: _textSubmission(promptId: "prm_refused", text: "refused"),
        failure: const PromptSendFailure.optionsChanged(),
      ),
    ]);
    await tester.pumpAndSettle();
    expect(
      inBubble("refused", AppLocalizationsEn().sessionDetailSendFailedOptionsChanged),
      findsOneWidget,
    );
    expect(inBubble("refused", "Retry"), findsNothing);
    expect(inBubble("refused", "Remove"), findsOneWidget);

    // Refused because another app holds the session: it names the harness and
    // offers Retry for once that app lets go, and Remove.
    state.setLaunchFollowUps([
      LaunchFollowUp.failed(
        submission: _textSubmission(promptId: "prm_refused", text: "refused"),
        failure: const PromptSendFailure.sessionOpenElsewhere(),
      ),
    ]);
    await tester.pumpAndSettle();
    expect(
      inBubble("refused", AppLocalizationsEn().sessionDetailSendFailedSessionOpenInHarness("OpenCode")),
      findsOneWidget,
    );
    expect(inBubble("refused", "Retry"), findsOneWidget);
    expect(inBubble("refused", "Remove"), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a failed launch follow-up the bridge did take turns into its message in place", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    final submission = _textSubmission(promptId: "prm_late", text: "late");
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [_message(messageId: "user-1", role: "user", text: "first message")],
        initialStreamingText: const {},
        launchFollowUps: [
          LaunchFollowUp.failed(
            submission: submission,
            failure: const PromptSendFailure.uncertain(mayHaveArrived: false),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final row = find.ancestor(of: find.text("late"), matching: find.byType(AnimatedSize));
    final before = tester.state(row);

    // The echo lands and the launch forgets the follow-up in the same emission.
    harnessKey.harness
      ..appendNewestMessage(_message(messageId: "user-2", role: "user", text: "late", promptId: "prm_late"))
      ..setLaunchFollowUps(const []);
    await tester.pump();

    expect(tester.state(row), same(before));
    await tester.pumpAndSettle();
    expect(find.text("Couldn’t send"), findsNothing);
    expect(find.widgetWithText(UserMessageCard, "late"), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets("a prompt delivered mid-scroll keeps its row until the scroll ends", (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [
          _message(messageId: "u1", role: "user", text: "search", createdAtMs: 1),
          _message(messageId: "a1", role: "assistant", text: List.filled(60, "reply").join("\n\n"), createdAtMs: 2),
        ],
        initialStreamingText: const {},
        initialBridgeQueuedPrompts: const [
          QueuedSessionPrompt(
            commandSource: null,
            handoff: null,
            id: "prm_1",
            text: "thanks",
            command: null,
            attachmentCount: 0,
            createdAt: 3,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_listViewKey)));
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);

    harnessKey.harness.deliverBridgePrompt(
      promptId: "prm_1",
      message: _message(messageId: "u2", role: "user", text: "thanks", promptId: "prm_1", createdAtMs: 3),
      insertionIndex: 2,
    );
    await tester.pump();
    expect(find.text("thanks"), findsWidgets);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text("thanks"), findsWidgets);
  });

  testWidgets("pointer input that moves nothing at the newest edge stays following", (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          _message(messageId: "u1", role: "user", text: "search", createdAtMs: 1),
          _message(messageId: "a1", role: "assistant", text: List.filled(60, "reply").join("\n\n"), createdAtMs: 2),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();
    final center = tester.getCenter(find.byKey(_listViewKey));

    await tester.sendEventToBinding(PointerScrollEvent(position: center, scrollDelta: const Offset(0, 60)));
    await tester.pumpAndSettle();
    expect(find.byKey(_jumpToLatestKey), findsNothing);

    final trackpad = await tester.createGesture(kind: PointerDeviceKind.trackpad);
    await trackpad.panZoomStart(center);
    await trackpad.panZoomUpdate(center, pan: const Offset(0, -3));
    await tester.pump();
    await trackpad.panZoomEnd();
    await tester.pumpAndSettle();
    expect(find.byKey(_jumpToLatestKey), findsNothing);
  });

  testWidgets("a bridge-queued prompt transforms into its message without a blank frame", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [_message(messageId: "assistant-1", role: "assistant", text: "working on it")],
        initialStreamingText: const {},
        initialBridgeQueuedPrompts: const [
          QueuedSessionPrompt(
            commandSource: null,
            handoff: null,
            id: "prm_1",
            text: "steer it",
            command: null,
            attachmentCount: 0,
            createdAt: 100,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("steer it"), findsOneWidget);
    expect(find.byType(QueuedMessageBubble), findsOneWidget);

    harnessKey.harness.deliverBridgePrompt(
      promptId: "prm_1",
      message: _message(messageId: "replay-user-1", role: "user", text: "steer it", promptId: "prm_1"),
      insertionIndex: 1,
    );

    // The prompt's text must stay on screen through every frame of the
    // handoff — the row transforms in place, it never blinks out.
    await tester.pump();
    expect(find.text("steer it"), findsOneWidget);
    await tester.pump();
    expect(find.text("steer it"), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text("steer it"), findsOneWidget);
    expect(_waitingBubble, findsNothing);
    expect(find.byType(UserMessageCard), findsOneWidget);
  });

  testWidgets("a moved delivered prompt keeps its row state", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [
          _message(messageId: "assistant-1", role: "assistant", text: "First reply"),
          _message(messageId: "assistant-2", role: "assistant", text: "Second reply"),
        ],
        initialStreamingText: const {},
        initialBridgeQueuedPrompts: const [
          QueuedSessionPrompt(
            commandSource: null,
            handoff: null,
            id: "prm_1",
            text: "steer it",
            command: null,
            attachmentCount: 0,
            createdAt: 100,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final promptRow = find.ancestor(of: find.text("steer it"), matching: find.byType(AnimatedSize));
    final before = tester.state(promptRow);

    harnessKey.harness.deliverBridgePrompt(
      promptId: "prm_1",
      message: _message(messageId: "delivered", role: "user", text: "steer it", promptId: "prm_1"),
      insertionIndex: 1,
    );
    await tester.pump();

    expect(tester.state(promptRow), same(before));
  });

  testWidgets("moving a delivered bridge prompt through assistant rows keeps every row unique", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [
          _message(messageId: "assistant-before", role: "assistant", text: "Before steer", createdAtMs: 100),
          _message(messageId: "assistant-after-1", role: "assistant", text: "First reply", createdAtMs: 300),
          _message(messageId: "assistant-after-2", role: "assistant", text: "Second reply", createdAtMs: 400),
        ],
        initialStreamingText: const {},
        initialBridgeQueuedPrompts: const [
          QueuedSessionPrompt(
            commandSource: null,
            handoff: null,
            id: "prm_1",
            text: "steer it",
            command: null,
            attachmentCount: 0,
            createdAt: 200,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    harnessKey.harness.deliverBridgePrompt(
      promptId: "prm_1",
      message: _message(
        messageId: "replay-user-1",
        role: "user",
        text: "steer it",
        promptId: "prm_1",
        createdAtMs: 200,
      ),
      insertionIndex: 1,
    );

    for (var frame = 0; frame < 3; frame++) {
      await tester.pump();
      expect(find.text("steer it"), findsOneWidget);
      expect(find.text("Before steer"), findsOneWidget);
      expect(find.text("First reply"), findsOneWidget);
      expect(find.text("Second reply"), findsOneWidget);
    }
    await tester.pumpAndSettle();
    expect(find.byType(UserMessageCard), findsOneWidget);
    expect(find.text("First reply"), findsOneWidget);
    expect(find.text("Second reply"), findsOneWidget);
    expect(tester.getTopLeft(find.text("Before steer")).dy, lessThan(tester.getTopLeft(find.text("steer it")).dy));
    expect(tester.getTopLeft(find.text("steer it")).dy, lessThan(tester.getTopLeft(find.text("First reply")).dy));
  });

  testWidgets("does not render a user envelope until it has visible parts", (tester) async {
    final key = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: key,
        initialMessages: const [_emptyUserMessage],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    expect(_messageKey("empty-user"), findsNothing);

    key.harness.appendNewestMessage(
      _message(messageId: "visible-user", role: "user", text: "Visible prompt"),
    );
    await tester.pumpAndSettle();

    expect(find.text("Visible prompt"), findsOneWidget);
    expect(_messageKey("empty-user"), findsNothing);
  });

  testWidgets("an older page appears after it is prepended while scrolled back", (tester) async {
    final key = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: key,
        initialMessages: [
          for (var index = 10; index < 40; index++)
            _message(messageId: "m$index", role: "user", text: "message $index"),
        ],
        initialStreamingText: const {},
        onLoadOlderMessages: () async {},
      ),
    );
    await tester.pumpAndSettle();

    // Scrolling back detaches the follow tracker, which is what happens the
    // moment a user reaches for older history.
    await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 600));
    await tester.pumpAndSettle();

    key.harness.startLoadingOlderMessages();
    await tester.pump();
    key.harness.prependOlderMessages(
      older: [
        for (var index = 0; index < 10; index++) _message(messageId: "m$index", role: "user", text: "message $index"),
      ],
      hasOlderMessages: true,
    );
    await tester.pumpAndSettle();

    // Scroll the rest of the way back to look for the oldest message.
    for (var attempt = 0; attempt < 15; attempt++) {
      await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 600));
      await tester.pumpAndSettle();
    }

    expect(
      find.textContaining("message 0"),
      findsOneWidget,
      reason: "an older page must render once loaded, not wait for the user to return to the newest message",
    );
  });

  testWidgets("an older page still appears when a frozen message is removed during loading", (tester) async {
    final key = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: key,
        initialMessages: [
          for (var index = 10; index < 40; index++)
            _message(messageId: "m$index", role: "user", text: "message $index"),
        ],
        initialStreamingText: const {},
        onLoadOlderMessages: () async {},
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 600));
    await tester.pumpAndSettle();
    key.harness.startLoadingOlderMessages();
    await tester.pump();
    key.harness.removeMessage("m20");
    await tester.pump();
    key.harness.prependOlderMessages(
      older: [
        for (var index = 0; index < 10; index++) _message(messageId: "m$index", role: "user", text: "message $index"),
      ],
      hasOlderMessages: true,
    );
    await tester.pumpAndSettle();

    for (var attempt = 0; attempt < 15; attempt++) {
      await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 600));
      await tester.pumpAndSettle();
    }

    expect(find.textContaining("message 0"), findsOneWidget);
  });

  testWidgets("scrolling back through history requests the older page", (tester) async {
    var requested = 0;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          for (var index = 0; index < 40; index++) _message(messageId: "m$index", role: "user", text: "message $index"),
        ],
        initialStreamingText: const {},
        onLoadOlderMessages: () async => requested++,
      ),
    );
    await tester.pumpAndSettle();

    // Drag downward: in a reversed list that scrolls back through history.
    for (var attempt = 0; attempt < 12 && requested == 0; attempt++) {
      await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 600));
      await tester.pumpAndSettle();
    }

    expect(requested, greaterThan(0), reason: "reaching the oldest message must load the next page");
  });

  testWidgets("nearing the oldest edge prefetches the older page before reaching it", (tester) async {
    var requested = 0;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
        // The page stays on its way, as a real one does across the next frames.
        onLoadOlderMessages: () {
          requested++;
          return Completer<void>().future;
        },
      ),
    );
    await tester.pumpAndSettle();

    // Small increments so the scroll never lands exactly on the edge: the
    // request must come from a mid-scroll update inside the prefetch band.
    for (var attempt = 0; attempt < 60 && requested == 0; attempt++) {
      await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 200));
      await tester.pump();
    }

    expect(requested, 1);
    expect(
      _position(tester).extentAfter,
      greaterThan(0),
      reason: "the older page must be requested before the scroll reaches the oldest edge",
    );
  });

  testWidgets("older-page requests do not overlap and retry after completion", (tester) async {
    final completions = <Completer<void>>[];
    var requested = 0;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
        onLoadOlderMessages: () {
          requested++;
          final completion = Completer<void>();
          completions.add(completion);
          return completion.future;
        },
      ),
    );
    await tester.pumpAndSettle();

    for (var attempt = 0; attempt < 12 && requested == 0; attempt++) {
      await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 600));
      await tester.pump();
    }
    await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 100));
    await tester.pump();
    expect(requested, 1);

    completions.single.complete();
    await tester.pump();
    await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 100));
    await tester.pump();
    expect(requested, 2);
  });

  testWidgets("older-page request retries after error without an unhandled exception", (tester) async {
    var requested = 0;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
        onLoadOlderMessages: () async {
          requested++;
          throw StateError("load failed");
        },
      ),
    );
    await tester.pumpAndSettle();

    for (var attempt = 0; attempt < 12 && requested == 0; attempt++) {
      await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 600));
      await tester.pump();
    }
    await tester.pump();
    await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 100));
    await tester.pump();

    // An instant failure can be asked again by each scroll frame near the edge.
    expect(requested, greaterThan(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets("parent loading state suppresses older-page requests", (tester) async {
    final key = GlobalKey<_SessionDetailMessageListHarnessState>();
    var requested = 0;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: key,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
        onLoadOlderMessages: () async => requested++,
      ),
    );
    await tester.pumpAndSettle();
    key.harness.startLoadingOlderMessages();
    await tester.pump();

    for (var attempt = 0; attempt < 12; attempt++) {
      await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 600));
      await tester.pump();
    }
    expect(requested, 0);

    key.harness.finishLoadingOlderMessages();
    await tester.pump();
    await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 100));
    await tester.pump();
    expect(requested, 1);
  });

  group("a transcript shorter than the screen", () {
    testWidgets("pages back without a scroll until it fills the screen", (tester) async {
      final key = GlobalKey<_SessionDetailMessageListHarnessState>();
      var requested = 0;
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: key,
          initialMessages: _page(prefix: "newest", count: 2),
          initialStreamingText: const {},
          onLoadOlderMessages: () async {
            requested++;
            key.harness.prependOlderMessages(
              older: _page(prefix: "page$requested", count: 2),
              hasOlderMessages: true,
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(requested, greaterThan(1), reason: "each page still too short must ask for the next one");
      expect(requested, lessThan(20), reason: "paging must stop once the screen is filled");
      expect(_position(tester).maxScrollExtent, greaterThan(0));
    });

    testWidgets("stops when no older page remains, even if pages add no visible rows", (tester) async {
      final key = GlobalKey<_SessionDetailMessageListHarnessState>();
      var requested = 0;
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: key,
          initialMessages: _page(prefix: "newest", count: 2),
          initialStreamingText: const {},
          onLoadOlderMessages: () async {
            requested++;
            key.harness.prependOlderMessages(
              older: [
                MessageWithParts(
                  info: Message.user(
                    invocation: null,
                    handoff: null,
                    promptId: null,
                    id: "hidden-$requested",
                    sessionID: "session-1",
                    agent: null,
                    time: null,
                  ),
                  parts: const [],
                ),
              ],
              hasOlderMessages: requested < 3,
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(requested, 3);
    });

    testWidgets("asks for no older page while one is on its way", (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final key = GlobalKey<_SessionDetailMessageListHarnessState>();
      final pages = <Completer<void>>[];
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: key,
          initialMessages: _page(prefix: "newest", count: 2),
          initialStreamingText: const {},
          onLoadOlderMessages: () {
            final page = Completer<void>();
            pages.add(page);
            return page.future;
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(pages, hasLength(1));

      // A taller window and a new oldest message would each ask again.
      await tester.binding.setSurfaceSize(const Size(800, 700));
      key.harness.replaceMessages([
        _message(messageId: "earlier", role: "user", text: "earlier"),
        ..._page(prefix: "newest", count: 2),
      ]);
      await tester.pumpAndSettle();
      expect(pages, hasLength(1));

      // The page lands with its load, still too short, so the next one follows.
      key.harness.prependOlderMessages(older: _page(prefix: "older", count: 2), hasOlderMessages: true);
      pages.single.complete();
      await tester.pumpAndSettle();
      expect(pages, hasLength(2));
    });

    testWidgets("asks again when a refresh ends, for a page the refresh dropped", (tester) async {
      final key = GlobalKey<_SessionDetailMessageListHarnessState>();
      var requested = 0;
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: key,
          initialMessages: _page(prefix: "newest", count: 2),
          initialStreamingText: const {},
          // The cubit ignores a request while a refresh runs.
          onLoadOlderMessages: () async => requested++,
        ),
      );
      key.harness.setRefreshing(refreshing: true);
      await tester.pumpAndSettle();
      expect(requested, 1);

      // The refresh lands on the same newest page.
      key.harness.replaceMessages(_page(prefix: "newest", count: 2));
      key.harness.setRefreshing(refreshing: false);
      await tester.pumpAndSettle();
      expect(requested, 2);
    });

    testWidgets("asks again once a page the refresh discarded settles", (tester) async {
      final key = GlobalKey<_SessionDetailMessageListHarnessState>();
      final pages = <Completer<void>>[];
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: key,
          initialMessages: _page(prefix: "newest", count: 2),
          initialStreamingText: const {},
          onLoadOlderMessages: () {
            final page = Completer<void>();
            pages.add(page);
            return page.future;
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(pages, hasLength(1));

      key.harness.setRefreshing(refreshing: true);
      await tester.pump();
      key.harness.setRefreshing(refreshing: false);
      await tester.pumpAndSettle();
      expect(pages, hasLength(1));

      // The discarded page returns after the refresh landed.
      pages.single.complete();
      await tester.pumpAndSettle();
      expect(pages, hasLength(2));
    });

    testWidgets("asks for a failed page again on the next scroll, not in a loop", (tester) async {
      final key = GlobalKey<_SessionDetailMessageListHarnessState>();
      final pages = <Completer<void>>[];
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: key,
          initialMessages: _page(prefix: "newest", count: 2),
          initialStreamingText: const {},
          onLoadOlderMessages: () {
            key.harness.startLoadingOlderMessages();
            final page = Completer<void>();
            pages.add(page);
            return page.future;
          },
        ),
      );
      await tester.pump();
      expect(pages, hasLength(1));

      // The bridge fails the page: the cursor stays and loading stops.
      key.harness.finishLoadingOlderMessages();
      pages.single.complete();
      await tester.pumpAndSettle();
      expect(pages, hasLength(1));

      await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(pages, hasLength(2));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets("a transcript that shrinks below the screen without a scroll loads the older page", (tester) async {
    final key = GlobalKey<_SessionDetailMessageListHarnessState>();
    var requested = 0;
    final messages = _turns(count: 3, promptLines: 1, answers: 4, paragraphs: 4);
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: key,
        initialMessages: messages,
        initialStreamingText: const {},
        onLoadOlderMessages: () {
          requested++;
          return Completer<void>().future;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(requested, 0);

    // The oldest message stays, so only the shorter layout can ask for the page.
    key.harness.replaceMessages(messages.take(2).toList());
    // The removed turn keeps its room a moment for what might replace it.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(requested, 1);
  });

  testWidgets("a taller window loads the older page", (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var requested = 0;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: _userMessages(count: 6),
        initialStreamingText: const {},
        onLoadOlderMessages: () {
          requested++;
          return Completer<void>().future;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(requested, 0);

    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpAndSettle();
    expect(requested, 1);
  });

  testWidgets("a detached row keeps its card while the live shapes change", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
      ),
    );
    harnessKey.harness.setPromptTurnShapes(
      const PromptTurnShapes(
        messages: {
          "user-7": InvocationPromptTurnShape(name: "fixture-check", source: CommandSource.command, arguments: null),
        },
      ),
    );
    await tester.pumpAndSettle();

    await _detachViewport(tester);
    expect(find.text("You ran /fixture-check"), findsOneWidget);

    harnessKey.harness.setPromptTurnShapes(const PromptTurnShapes());
    await _pumpListUpdate(tester);

    expect(find.text("You ran /fixture-check"), findsOneWidget);
  });

  testWidgets("detached viewport stays stable when a new newest message arrives", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    await _detachViewport(tester);
    final anchor = _messageKey("user-7");
    final before = tester.getTopLeft(anchor).dy;

    harnessKey.harness.appendNewestMessage(
      _message(
        messageId: "user-new",
        role: "user",
        text: _multilineText(label: "Newest message", lines: 10),
      ),
    );
    await _pumpListUpdate(tester);

    final after = tester.getTopLeft(anchor).dy;
    expect(after, closeTo(before, 0.1));
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
  });

  testWidgets("detached viewport stays stable when newest streaming content grows", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const streamingPartId = "assistant-stream-part";
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [
          ..._userMessages(count: 12),
          _message(
            messageId: "assistant-newest",
            role: "assistant",
            text: "",
            partId: streamingPartId,
          ),
        ],
        initialStreamingText: {
          streamingPartId: _multilineText(label: "Streaming newest", lines: 2),
        },
      ),
    );
    await tester.pumpAndSettle();

    await _detachViewport(tester);
    final anchor = _messageKey("user-7");
    final before = tester.getTopLeft(anchor).dy;

    harnessKey.harness.updateStreamingText(
      partId: streamingPartId,
      text: _multilineText(label: "Streaming newest", lines: 18),
    );
    await _pumpListUpdate(tester);

    final after = tester.getTopLeft(anchor).dy;
    expect(after, closeTo(before, 0.1));
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
  });

  testWidgets("the jump button keeps its constant label whatever the session runs", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    MessageWithParts toolMessage({required String id, required ToolStatus status}) => MessageWithParts(
      info: Message.assistant(
        id: id,
        sessionID: "session-1",
        agent: null,
        modelID: null,
        providerID: null,
        time: null,
        notice: null,
      ),
      parts: [
        MessagePart.tool(
          id: "$id-tool",
          sessionID: "session-1",
          messageID: id,
          tool: "bash",
          state: ToolState(status: status, title: null, shellCommand: "make check", output: null, error: null),
          sesoriTool: null,
          sesoriDetail: null,
        ),
      ],
    );

    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();
    await _detachViewport(tester);
    expect(find.text("Jump to latest"), findsOneWidget);

    harnessKey.harness.appendNewestMessage(toolMessage(id: "run-1", status: ToolStatus.running));
    await _pumpListUpdate(tester);
    final pill = find.byKey(_jumpToLatestKey);
    expect(find.descendant(of: pill, matching: find.text("Jump to latest")), findsOneWidget);
    expect(find.descendant(of: pill, matching: find.byType(PregoShimmer)), findsNothing);

    harnessKey.harness.removeMessage("run-1");
    harnessKey.harness.appendNewestMessage(toolMessage(id: "queued", status: ToolStatus.pending));
    await _pumpListUpdate(tester);
    expect(find.descendant(of: pill, matching: find.text("Jump to latest")), findsOneWidget);

    harnessKey.harness.removeMessage("queued");
    harnessKey.harness.appendNewestMessage(toolMessage(id: "run-2", status: ToolStatus.completed));
    await _pumpListUpdate(tester);
    expect(find.descendant(of: pill, matching: find.text("Jump to latest")), findsOneWidget);
    expect(find.descendant(of: pill, matching: find.byType(PregoShimmer)), findsNothing);
  });

  testWidgets("a busy session with no live step or streaming text ends in a Working row that a live step replaces", (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    MessageWithParts toolMessage({required ToolStatus status}) => MessageWithParts(
      info: const Message.assistant(
        id: "assistant-1",
        sessionID: "session-1",
        agent: null,
        modelID: null,
        providerID: null,
        time: null,
        notice: null,
      ),
      parts: [
        MessagePart.tool(
          id: "assistant-1-tool",
          sessionID: "session-1",
          messageID: "assistant-1",
          tool: "read",
          state: ToolState(status: status, title: "notes.md", shellCommand: null, output: null, error: null),
          sesoriTool: null,
          sesoriDetail: null,
        ),
        // Shows only once it streams.
        const MessagePart.text(id: "assistant-1-text", sessionID: "session-1", messageID: "assistant-1", text: ""),
      ],
    );
    // The first frame starts the row's ease in or out; the second ends it.
    Future<void> settle() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    // The sparkle leads its row's label.
    void expectSparkleLeads(Finder label) {
      final row = find.ancestor(of: label, matching: find.byType(Row)).first;
      final sparkle = find.descendant(of: row, matching: find.byType(PregoAiLoader));
      expect(sparkle, findsOneWidget);
      expect(tester.getTopLeft(sparkle).dx, lessThan(tester.getTopLeft(label).dx));
    }

    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 2),
        initialStreamingText: const {},
      ),
    );
    await settle();
    expect(find.text("Working…"), findsNothing);

    harnessKey.harness.setBusy(true);
    await settle();
    expect(find.text("Working…"), findsOneWidget);
    expectSparkleLeads(find.text("Working…"));

    harnessKey.harness.appendNewestMessage(toolMessage(status: ToolStatus.running));
    await settle();
    expect(find.text("Working…"), findsNothing);
    expectSparkleLeads(find.text("Read notes.md"));

    harnessKey.harness
      ..removeMessage("assistant-1")
      ..appendNewestMessage(toolMessage(status: ToolStatus.completed));
    await settle();
    expect(find.text("Working…"), findsOneWidget);

    // Streaming text already shows progress.
    harnessKey.harness.updateStreamingText(partId: "assistant-1-text", text: "Reading the");
    await settle();
    expect(find.text("Working…"), findsNothing);

    // Once the stream ends, Working waits out a short grace before it returns.
    harnessKey.harness.clearStreamingText();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await settle();
    expect(find.text("Working…"), findsOneWidget);

    harnessKey.harness.setBusy(false);
    await settle();
    expect(find.text("Working…"), findsNothing);

    // A retry row already says the session works.
    harnessKey.harness
      ..setBusy(true)
      ..setRetryErrorMessage("Rate limited");
    await settle();
    expect(find.text("Working…"), findsNothing);
  });

  group("a streamed reply that ends", () {
    final prompt = _message(messageId: "prompt", role: "user", text: "Write a story", createdAtMs: 100);
    MessageWithParts reply({required String text}) =>
        _message(messageId: "reply", role: "assistant", text: text, createdAtMs: 200);

    /// Streams the reply while the session works, then installs its final
    /// part, which ends the stream with the session still busy.
    Future<_SessionDetailMessageListHarnessState> pumpStreamEnded(WidgetTester tester) async {
      final harness = await _pumpTurns(
        tester,
        messages: [
          prompt,
          reply(text: ""),
        ],
      );
      harness
        ..setBusy(true)
        ..updateStreamingText(partId: "reply-part", text: "Once upon");
      await tester.pumpAndSettle();
      expect(find.byType(TranscriptWorkingRow), findsNothing, reason: "streaming text already shows progress");
      harness
        ..replaceMessages([prompt, reply(text: "Once upon a time")])
        ..clearStreamingText();
      await tester.pump();
      return harness;
    }

    testWidgets("keeps Working… away, and the rows still, when idle lands just after", (tester) async {
      final harness = await pumpStreamEnded(tester);
      final top = tester.getTopLeft(find.text("Write a story")).dy;
      void expectStill(String reason) {
        expect(find.byType(TranscriptWorkingRow), findsNothing, reason: reason);
        expect(tester.getTopLeft(find.text("Write a story")).dy, moreOrLessEquals(top, epsilon: 0.01), reason: reason);
      }

      // The harness reports idle about 50 ms after its stream ends.
      for (var ms = 16; ms <= 64; ms += 16) {
        await tester.pump(const Duration(milliseconds: 16));
        expectStill("$ms ms after the stream ended");
      }
      harness.setBusy(false);
      for (var ms = 0; ms <= 600; ms += 16) {
        await tester.pump(const Duration(milliseconds: 16));
        expectStill("$ms ms after idle");
      }
    });

    testWidgets("brings Working… back once a real gap outlasts the grace", (tester) async {
      await pumpStreamEnded(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(TranscriptWorkingRow), findsNothing, reason: "a short gap may be the idle on its way");

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byType(TranscriptWorkingRow),
        findsOneWidget,
        reason: "the session still works with nothing else showing it",
      );
    });
  });

  testWidgets("a running compaction ticks in its own row instead of Working…, then settles in place", (tester) async {
    await withClock(Clock(() => tester.binding.clock.now()), () async {
      await tester.binding.setSurfaceSize(const Size(900, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final startedAt = tester.binding.clock.now().millisecondsSinceEpoch - 102000;
      MessageWithParts compaction({required CompactionState state}) => MessageWithParts(
        info: Message.assistant(
          id: "assistant-1",
          sessionID: "session-1",
          agent: null,
          modelID: null,
          providerID: null,
          time: MessageTime(created: startedAt, completed: null),
          notice: null,
        ),
        parts: [
          MessagePart.compaction(
            id: "assistant-1-compaction",
            sessionID: "session-1",
            messageID: "assistant-1",
            state: state,
          ),
        ],
      );
      final prompt = _userMessages(count: 1);
      final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: harnessKey,
          initialMessages: [
            ...prompt,
            compaction(state: const CompactionState.running(summary: null)),
          ],
          initialStreamingText: const {},
        ),
      );
      harnessKey.harness.setBusy(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // The row counts from its message's creation.
      expect(find.text("Working…"), findsNothing);
      expect(find.textContaining("Compacting context"), findsOneWidget);
      expect(find.text("1m 42s"), findsOneWidget);
      final row = tester.element(find.byType(CompactionPartWidget));
      final height = tester.getSize(find.byType(CompactionPartWidget)).height;

      harnessKey.harness.replaceMessages([
        ...prompt,
        compaction(
          state: const CompactionState.completed(summary: null, freedTokens: 142000, trigger: CompactionTrigger.auto),
        ),
      ]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text("Context compacted · freed 142k tokens · auto"), findsOneWidget);
      // The same row, never re-inserted, at the same height.
      expect(tester.element(find.byType(CompactionPartWidget)), same(row));
      expect(tester.getSize(find.byType(CompactionPartWidget)).height, height);
      // The turn goes on, so Working… returns under the settled row.
      expect(find.text("Working…"), findsOneWidget);
    });
  });

  testWidgets("the sub-agent row takes over from Working… with an ease while only sub-agents run", (tester) async {
    await withClock(Clock(() => tester.binding.clock.now()), () async {
      final harness = await _pumpTurns(
        tester,
        messages: _turns(count: 1, promptLines: 1, answers: 1, paragraphs: 1),
      );
      harness.setBusy(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text("Working…"), findsOneWidget);

      final startedAt = tester.binding.clock.now().millisecondsSinceEpoch - 185000;
      final child = Session(
        approvalOverride: null,
        id: "child-1",
        projectID: "p",
        directory: "/d",
        parentID: "session-1",
        title: "Explore",
        time: SessionTime(created: startedAt, updated: startedAt, archived: null),
        promptDefaults: null,
        branchName: null,
        lastUserActivityAt: null,
        autoContinuation: null,
        pinOrder: null,
        scheduledTask: null,
        interruption: null,
        forkedFrom: null,
        accountId: null,
      );
      harness.setChildren(children: [child], childStatuses: const {"child-1": SessionStatus.busy(since: null)});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // Mid-ease both rows show: Working… folds away as the sub-agent row grows in.
      expect(find.text("Working…"), findsOneWidget);
      expect(find.text("You can keep chatting meanwhile."), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text("Working…"), findsNothing);
      expect(find.text("1 sub-agent running in the background · "), findsOneWidget);
      expect(find.text("3m 05s"), findsOneWidget);
      expect(find.byType(PregoActivityIndicator), findsOneWidget);
      expect(find.byType(PregoAiLoader), findsNothing);

      // The main agent back mid-turn, or blocked on a foreground sub-agent:
      // a new prompt would wait, so the row gives way to Working….
      harness.setMainAgentRunning(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text("You can keep chatting meanwhile."), findsNothing);
      expect(find.text("Working…"), findsOneWidget);
      harness.setMainAgentRunning(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text("You can keep chatting meanwhile."), findsOneWidget);

      // A question or permission clears isBusy, and with it the row.
      harness.setBusy(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text("You can keep chatting meanwhile."), findsNothing);

      harness
        ..setBusy(true)
        ..setChildren(children: [child], childStatuses: const {"child-1": SessionStatus.idle()});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text("Working…"), findsOneWidget);
    });
  });

  testWidgets("the background commands row takes over from Working… once the turn ends on a command", (tester) async {
    await withClock(Clock(() => tester.binding.clock.now()), () async {
      final harness = await _pumpTurns(
        tester,
        messages: _turns(count: 1, promptLines: 1, answers: 1, paragraphs: 1),
      );
      harness
        ..setBusy(true)
        ..setMainAgentRunning(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text("Working…"), findsOneWidget);

      final command = ActiveSessionBackgroundCommand(
        id: "b1",
        command: "caffeinate -dimsu -t 7100",
        startedAt: tester.binding.clock.now().millisecondsSinceEpoch - 185000,
        stoppable: true,
      );
      // The bridge counts the turn done, so the session goes idle meanwhile.
      harness
        ..setBusy(false)
        ..setMainAgentRunning(false)
        ..setBackgroundCommands(commands: [command], stopping: const {});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text("Working…"), findsNothing);
      expect(find.text("1 command running in the background · "), findsOneWidget);
      expect(find.text("3m 05s"), findsOneWidget);
      expect(find.text("caffeinate -dimsu -t 7100"), findsOneWidget);

      await tester.tap(find.text("Stop"));
      expect(harness.stopBackgroundCommandTaps, [
        ["b1"],
      ]);

      // A stop on its way spins and takes no tap.
      harness.setBackgroundCommands(commands: [command], stopping: const {"b1"});
      await tester.pump();
      expect(tester.widget<PregoButtonsSolid>(find.byType(PregoButtonsSolid)).isLoading, isTrue);

      // A command no harness can stop shows no Stop.
      harness.setBackgroundCommands(commands: [command.copyWith(stoppable: false)], stopping: const {});
      await tester.pump();
      expect(find.text("Stop"), findsNothing);

      // The wake-up turn the command's end opens works as usual.
      harness
        ..setBusy(true)
        ..setMainAgentRunning(true)
        ..setBackgroundCommands(commands: const [], stopping: const {});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text("Working…"), findsOneWidget);
      expect(find.text("1 command running in the background · "), findsNothing);
    });
  });

  testWidgets("a reader pinned at the bottom stays pinned while a finished step folds into its group", (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    MessagePart tool({required String id, required ToolStatus status}) => MessagePart.tool(
      id: id,
      sessionID: "session-1",
      messageID: "assistant-1",
      tool: "read",
      state: ToolState(status: status, title: id, shellCommand: null, output: null, error: null),
      sesoriTool: null,
      sesoriDetail: null,
    );
    MessageWithParts assistant({required ToolStatus last}) => MessageWithParts(
      info: const Message.assistant(
        id: "assistant-1",
        sessionID: "session-1",
        agent: null,
        modelID: null,
        providerID: null,
        time: null,
        notice: null,
      ),
      parts: [
        tool(id: "first", status: ToolStatus.completed),
        tool(id: "second", status: last),
      ],
    );

    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 10),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();
    harnessKey.harness
      ..setBusy(true)
      ..appendNewestMessage(assistant(last: ToolStatus.running));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("Read second"), findsOneWidget);
    expect(_position(tester).pixels, 0);

    harnessKey.harness
      ..removeMessage("assistant-1")
      ..appendNewestMessage(assistant(last: ToolStatus.completed));
    // Every frame of the fold, and of the Working row easing in, keeps the
    // newest edge in view.
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 30));
      expect(_position(tester).pixels, 0);
      expect(find.byKey(_jumpToLatestKey), findsNothing);
    }
    expect(find.text("Read second"), findsNothing);
    expect(find.text("2 steps"), findsOneWidget);
    expect(find.text("Working…"), findsOneWidget);
  });

  testWidgets("a step that takes over from Working… moves nothing above it, opening a reply or joining one", (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    MessageWithParts assistant({required String id, required List<MessagePart> parts}) => MessageWithParts(
      info: Message.assistant(
        id: id,
        sessionID: "session-1",
        agent: null,
        modelID: null,
        providerID: null,
        time: null,
        notice: null,
      ),
      parts: parts,
    );
    MessagePart thought({required String text}) =>
        MessagePart.reasoning(id: "thought", sessionID: "session-1", messageID: "assistant-1", text: text);
    final reply = assistant(
      id: "assistant-1",
      parts: [thought(text: "")],
    );
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    final session = _MockSessionDetailCubit();
    when(() => session.state).thenReturn(const SessionDetailState.loading(launchHandoff: null, seededComposer: null));
    await tester.pumpWidget(
      BlocProvider<SessionDetailCubit>.value(
        value: session,
        child: _SessionDetailMessageListHarness(
          key: harnessKey,
          initialMessages: _userMessages(count: 2),
          initialStreamingText: const {},
          platform: TargetPlatform.iOS,
        ),
      ),
    );
    final harness = harnessKey.harness;
    harness.setBusy(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("Working…"), findsOneWidget);

    // Every frame keeps the prompt above where it was.
    Future<void> expectStill({required int frames}) async {
      final top = tester.getTopLeft(_messageKey("user-1")).dy;
      for (var frame = 0; frame < frames; frame++) {
        await tester.pump(const Duration(milliseconds: 20));
        expect(tester.getTopLeft(_messageKey("user-1")).dy, moreOrLessEquals(top, epsilon: 0.5));
      }
    }

    Future<void> expectStillThrough({required String step}) async {
      await expectStill(frames: 12);
      expect(find.text("Working…"), findsNothing);
      expect(find.text(step), findsOneWidget);
    }

    // A thought's first words can land before the thought; nothing shows them
    // yet, so Working stays.
    harness.updateStreamingText(partId: "thought", text: "Weighing");
    await expectStill(frames: 3);
    expect(find.text("Working…"), findsOneWidget);

    // The thought opens the reply, its card's padding and all.
    harness.appendNewestMessage(reply);
    await expectStillThrough(step: "Thinking...");

    final thoughtDone = assistant(
      id: "assistant-1",
      parts: [thought(text: "Weighing")],
    );
    harness
      ..replaceMessages([..._userMessages(count: 2), thoughtDone])
      ..clearStreamingText();
    // Working waits out a short grace after a stream before it returns.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("Working…"), findsOneWidget);

    // The next reply's envelope shows nothing; its first step joins the shown
    // reply's group.
    harness.appendNewestMessage(assistant(id: "assistant-2", parts: const []));
    await expectStill(frames: 3);
    MessageWithParts reading({required String id, required String file, required ToolStatus status}) => assistant(
      id: id,
      parts: [
        MessagePart.tool(
          id: "read-$id",
          sessionID: "session-1",
          messageID: id,
          tool: "read",
          state: ToolState(status: status, title: file, shellCommand: null, output: null, error: null),
          sesoriTool: null,
          sesoriDetail: null,
        ),
      ],
    );
    harness.replaceMessages([
      ..._userMessages(count: 2),
      thoughtDone,
      reading(id: "assistant-2", file: "notes.md", status: ToolStatus.running),
    ]);
    await expectStillThrough(step: "Read notes.md");

    // A user message that shows nothing still closes the group, so the next
    // step opens a card of its own.
    final readDone = reading(id: "assistant-2", file: "notes.md", status: ToolStatus.completed);
    final hiddenUser = _message(messageId: "user-hidden", role: "user", text: "");
    harness.replaceMessages([..._userMessages(count: 2), thoughtDone, readDone, hiddenUser]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("Working…"), findsOneWidget);
    harness.appendNewestMessage(reading(id: "assistant-3", file: "plan.md", status: ToolStatus.running));
    await expectStillThrough(step: "Read plan.md");
  });

  testWidgets("a step that opens a new card after the reply's text takes over from Working… without moving", (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    MessageWithParts assistant({required String id, required List<MessagePart> parts}) => MessageWithParts(
      info: Message.assistant(
        id: id,
        sessionID: "session-1",
        agent: null,
        modelID: null,
        providerID: null,
        time: null,
        notice: null,
      ),
      parts: parts,
    );
    final said = assistant(
      id: "assistant-1",
      parts: const [MessagePart.text(id: "said", sessionID: "session-1", messageID: "assistant-1", text: "Read it.")],
    );
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [..._userMessages(count: 2), said],
        initialStreamingText: const {},
        platform: TargetPlatform.iOS,
      ),
    );
    final harness = harnessKey.harness;
    harness.setBusy(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("Working…"), findsOneWidget);

    // The next reply's envelope lands first; its step will open a card of its
    // own, so Working makes room for that card's padding now.
    harness.appendNewestMessage(assistant(id: "assistant-2", parts: const []));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("Working…"), findsOneWidget);

    final top = tester.getTopLeft(_messageKey("user-1")).dy;
    harness.replaceMessages([
      ..._userMessages(count: 2),
      said,
      assistant(
        id: "assistant-2",
        parts: const [
          MessagePart.tool(
            id: "read",
            sessionID: "session-1",
            messageID: "assistant-2",
            tool: "read",
            state: ToolState(
              status: ToolStatus.running,
              title: "notes.md",
              shellCommand: null,
              output: null,
              error: null,
            ),
            sesoriTool: null,
            sesoriDetail: null,
          ),
        ],
      ),
    ]);
    // The step fades in where it will sit, rather than sliding in from the edge.
    final stepLefts = <double>[];
    for (var frame = 0; frame < 12; frame++) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(tester.getTopLeft(_messageKey("user-1")).dy, moreOrLessEquals(top, epsilon: 0.5), reason: "frame $frame");
      stepLefts.add(tester.getTopLeft(find.text("Read notes.md")).dx);
    }
    expect(stepLefts, everyElement(moreOrLessEquals(stepLefts.last, epsilon: 0.5)));
    expect(find.text("Working…"), findsNothing);
    expect(find.text("Read notes.md"), findsOneWidget);
  });

  testWidgets("following mode stays pinned to latest", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 10),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    expect(_position(tester).pixels, 0);
    expect(find.byKey(_jumpToLatestKey), findsNothing);

    harnessKey.harness.appendNewestMessage(
      _message(
        messageId: "user-following",
        role: "user",
        text: _multilineText(label: "Following newest", lines: 12),
      ),
    );
    await _pumpListUpdate(tester);

    expect(_position(tester).pixels, 0);
    expect(find.byKey(_jumpToLatestKey), findsNothing);
    await tester.pumpAndSettle();
    expect(_position(tester).pixels, 0);
    expect(_messageKey("user-following"), findsOneWidget);
  });

  testWidgets("small user drag detaches immediately and only reattaches after settling near latest", (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(_jumpToLatestKey), findsNothing);

    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_listViewKey)));
    await gesture.moveBy(const Offset(0, -12));
    await tester.pump();

    expect(find.byKey(_jumpToLatestKey), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();

    expect(_position(tester).pixels, lessThanOrEqualTo(20));
    expect(find.byKey(_jumpToLatestKey), findsNothing);
  }, variant: _pinchPlatforms);

  testWidgets("Jump to latest stays away while a message is edited, and comes back after", (tester) async {
    final harness = await _pumpTurns(tester, messages: _userMessages(count: 12));
    await _detachViewport(tester);
    expect(find.byKey(_jumpToLatestKey), findsOne);

    harness.setEditingMessage(_userMessages(count: 12).first.info.id);
    await tester.pumpAndSettle();
    expect(find.byKey(_jumpToLatestKey), findsNothing);

    harness.setEditingMessage(null);
    await tester.pumpAndSettle();
    expect(find.byKey(_jumpToLatestKey), findsOne);
  });

  testWidgets("a swipe that hides the keyboard leaves no Jump to latest once the transcript fits", (tester) async {
    await _pumpBehindKeyboard(tester, messages: _userMessages(count: 3));
    final position = _position(tester);
    expect(position.maxScrollExtent, greaterThan(20));

    // The swipe's touch closes the keyboard while it drags the list.
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_listViewKey)));
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
    _hideKeyboard(tester);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(position.maxScrollExtent, 0);
    expect(find.byKey(_jumpToLatestKey), findsNothing);
  }, variant: _pinchPlatforms);

  testWidgets("hiding the keyboard after scrolling away leaves no Jump to latest once the transcript fits", (
    tester,
  ) async {
    await _pumpBehindKeyboard(tester, messages: _userMessages(count: 3));
    await tester.drag(find.byKey(_listViewKey), const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(_position(tester).pixels, greaterThan(20));
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);

    _hideKeyboard(tester);
    await tester.pumpAndSettle();

    expect(_position(tester).maxScrollExtent, 0);
    expect(find.byKey(_jumpToLatestKey), findsNothing);
  }, variant: _pinchPlatforms);

  testWidgets("hiding the keyboard keeps Jump to latest while the list is still away from latest", (tester) async {
    await _pumpBehindKeyboard(tester, messages: _userMessages(count: 12));
    await tester.drag(find.byKey(_listViewKey), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
    final pixels = _position(tester).pixels;
    expect(pixels, greaterThan(320));

    _hideKeyboard(tester);
    await tester.pumpAndSettle();

    // The viewport grows below the rows being read, which stay where they were.
    expect(_position(tester).pixels, pixels - 300);
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
  }, variant: _pinchPlatforms);

  testWidgets("hiding the keyboard follows latest again once it reveals the newest message", (tester) async {
    await _pumpBehindKeyboard(tester, messages: _userMessages(count: 12));
    await tester.drag(find.byKey(_listViewKey), const Offset(0, 150));
    await tester.pumpAndSettle();
    expect(_position(tester).pixels, inInclusiveRange(21, 299));
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);

    _hideKeyboard(tester);
    await tester.pumpAndSettle();

    expect(_position(tester).pixels, 0);
    expect(find.byKey(_jumpToLatestKey), findsNothing);
  }, variant: _pinchPlatforms);

  testWidgets("desktop pointer scroll detaches immediately", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(_jumpToLatestKey), findsNothing);

    await _sendPointerScroll(
      tester: tester,
      target: find.byKey(_listViewKey),
      delta: const Offset(0, -500),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
  });

  testWidgets("programmatic scroll changes do not detach follow mode", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    await _detachViewport(tester);

    await tester.tap(find.byKey(_jumpToLatestKey));
    await tester.pump();

    expect(find.byKey(_jumpToLatestKey), findsNothing);

    await tester.pumpAndSettle();

    expect(_position(tester).pixels, 0);
  });

  testWidgets("canceling a queued row while detached removes its frozen row", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const submission = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prompt-1",
      text: "Queued while reading history",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      agent: "coder",
      agentModel: null,
      fastMode: false,
    );
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
        initialQueuedMessages: const [submission],
      ),
    );
    await tester.pumpAndSettle();

    await _sendPointerScroll(
      tester: tester,
      target: find.byKey(_listViewKey),
      delta: const Offset(0, -30),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
    expect(find.widgetWithText(TextButton, "Cancel"), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, "Cancel"));
    await _pumpListUpdate(tester);

    expect(harnessKey.harness.lastCancelledQueuedPromptId, "prompt-1");
    expect(find.text("Queued while reading history"), findsNothing);
    expect(find.widgetWithText(TextButton, "Cancel"), findsNothing);
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
  });

  testWidgets("every row with Cancel or Remove has Edit beside it, by its own prompt id", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: const [],
        initialStreamingText: const {},
        initialQueuedMessages: [
          _textSubmission(promptId: "refused", text: "same"),
          _textSubmission(promptId: "waiting", text: "same"),
          _textSubmission(promptId: "locked", text: "locked"),
        ],
      ),
    );
    final harness = harnessKey.harness..lockedPromptIds = {"locked"};
    QueuedSessionPrompt listed({
      required String id,
      required QueuedPromptDispatchState dispatchState,
    }) => QueuedSessionPrompt(
      dispatchState: dispatchState,
      commandSource: null,
      handoff: null,
      id: id,
      text: "same",
      command: null,
      attachmentCount: 0,
      createdAt: 1,
    );
    harness
      ..updateBridgeQueue(
        prompts: [
          listed(id: "maybe-sent", dispatchState: QueuedPromptDispatchState.maybeSent),
          listed(id: "listed", dispatchState: QueuedPromptDispatchState.queued),
        ],
        attachments: const {},
      )
      ..beginSending()
      ..failSending();
    // The working row never settles.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(find.widgetWithText(TextButton, "Cancel"), findsNWidgets(2));
    expect(find.widgetWithText(TextButton, "Remove"), findsNWidgets(2));
    final edit = find.widgetWithText(TextButton, "Edit");
    expect(edit, findsNWidgets(4), reason: "not the locked one");
    for (var i = 0; i < 4; i++) {
      await tester.tap(edit.at(i));
    }
    expect(harness.editedPromptIds, unorderedEquals(["maybe-sent", "listed", "refused", "waiting"]));
  });

  testWidgets("a row whose message Edit moved into the composer folds away", (tester) async {
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
        initialQueuedMessages: [_textSubmission(promptId: "waiting", text: "Take me back")],
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    final row = find.text("Take me back");
    final before = _topOf(tester, "user-11");
    await tester.tap(find.widgetWithText(TextButton, "Edit"));
    await tester.pumpAndSettle();
    expect(_topOf(tester, "user-11"), before, reason: "it stays until the composer has the message");

    harnessKey.harness.cancelQueuedMessage(promptId: "waiting");
    await tester.pump();
    expect(row, findsOneWidget);
    expect(_topOf(tester, "user-11"), before);
    await tester.pump(const Duration(milliseconds: 100));
    final partway = _topOf(tester, "user-11");
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    expect(partway, greaterThan(before));
    expect(_topOf(tester, "user-11"), greaterThan(partway));
  });

  testWidgets("submitting while detached returns to latest and shows the inline row", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const submission = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prompt-1",
      text: "New prompt from history",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      agent: "coder",
      agentModel: null,
      fastMode: false,
    );
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();
    await _detachViewport(tester);

    harnessKey.harness.enqueueSubmission(submission);
    await tester.pumpAndSettle();

    expect(find.text("New prompt from history"), findsOneWidget);
    expect(find.byKey(_jumpToLatestKey), findsNothing);
    expect(_position(tester).pixels, 0);
  });

  testWidgets("a send delivered before a frame shows it pending returns a detached reader to latest", (tester) async {
    final harness = await _pumpTurns(tester, messages: _userMessages(count: 60));
    await tester.drag(find.byKey(_listViewKey), const Offset(0, 280));
    await tester.pumpAndSettle();
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);

    harness.jumpNotifier.returnToLatest();
    harness.appendNewestMessage(_message(messageId: "sent", role: "user", text: "Sent and delivered at once"));
    await tester.pumpAndSettle();

    expect(find.text("Sent and delivered at once"), findsOneWidget);
    expect(find.byKey(_jumpToLatestKey), findsNothing);
    expect(_position(tester).pixels, 0);
  });

  testWidgets("a resent edit returns a detached reader to latest", (tester) async {
    final harness = await _pumpTurns(tester, messages: _userMessages(count: 60));
    await tester.drag(find.byKey(_listViewKey), const Offset(0, 280));
    await tester.pumpAndSettle();
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);

    harness.parkAccepted(_textSubmission(promptId: "prm_edit", text: "Edited and resent"));
    harness.jumpNotifier.returnToLatest();
    harness.replaceMessages(_userMessages(count: 40));
    // The parked row keeps its activity indicator turning, so nothing settles.
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(find.text("Edited and resent"), findsOneWidget);
    expect(find.byKey(_jumpToLatestKey), findsNothing);
    expect(_position(tester).pixels, 0);
  });

  testWidgets("promotion to sending stays live without reattaching a detached reader", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const submission = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prompt-1",
      text: "Queued before reconnect",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      agent: "coder",
      agentModel: null,
      fastMode: false,
    );
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
        initialQueuedMessages: const [submission],
      ),
    );
    await tester.pumpAndSettle();
    await _sendPointerScroll(
      tester: tester,
      target: find.byKey(_listViewKey),
      delta: const Offset(0, -30),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);

    harnessKey.harness.beginSending();
    await _pumpListUpdate(tester);

    // The outgoing status rail cross-fades out; settle it before asserting
    // the cancel affordance is gone.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.widgetWithText(TextButton, "Cancel"), findsNothing);
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
  });

  testWidgets("an accepted launch follow-up does not reattach a detached reader", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
        launchFollowUps: [
          LaunchFollowUp.sending(
            submission: _textSubmission(promptId: "prm_follow", text: "follow"),
            since: DateTime(2026),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await _detachViewport(tester);
    final detachedPixels = _position(tester).pixels;

    harnessKey.harness.acceptLaunchFollowUp(promptId: "prm_follow");
    await _pumpListUpdate(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
    expect(_position(tester).pixels, detachedPixels);
  });

  testWidgets("a new direct-to-sending submission returns a detached reader to latest", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const submission = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prompt-1",
      text: "Direct sending prompt",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      agent: "coder",
      agentModel: null,
      fastMode: false,
    );
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();
    await _detachViewport(tester);

    harnessKey.harness.sendDirectly(submission);
    await tester.pump();
    // The glide starts counting on the frame after the row appears.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 181));
    await tester.pump();
    // Its row eases in from when the glide reached it.
    await tester.pump(const Duration(milliseconds: 201));

    expect(find.text("Direct sending prompt"), findsOneWidget);
    expect(find.byKey(_jumpToLatestKey), findsNothing);
    expect(_position(tester).pixels, 0);
  });

  group("a send at the latest edge", () {
    Future<_SessionDetailMessageListHarnessState> pump(WidgetTester tester) => _pumpTurns(
      tester,
      messages: [_message(messageId: "old", role: "user", text: "Earlier", createdAtMs: 100)],
    );

    final sends = <String, void Function(_SessionDetailMessageListHarnessState harness)>{
      "sent directly": (harness) => harness.sendDirectly(_textSubmission(promptId: "prm_new", text: "Typed")),
      "queued": (harness) => harness.enqueueSubmission(_textSubmission(promptId: "prm_new", text: "Typed")),
    };
    for (final MapEntry(key: name, value: send) in sends.entries) {
      testWidgets("lifts the list over the rise when $name", (tester) async {
        final harness = await pump(tester);
        final before = tester.getTopLeft(find.text("Earlier")).dy;

        send(harness);
        await tester.pump();
        expect(tester.getTopLeft(find.text("Earlier")).dy, before);
        await tester.pump(const Duration(milliseconds: 100));
        final partway = tester.getTopLeft(find.text("Earlier")).dy;
        await tester.pumpAndSettle();
        final risen = tester.getTopLeft(find.text("Earlier")).dy;

        expect(partway, lessThan(before));
        expect(partway, greaterThan(risen));
      });
    }

    testWidgets("shows at once under reduced motion", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final harness = await pump(tester);

      harness.sendDirectly(_textSubmission(promptId: "prm_new", text: "Typed"));
      await tester.pump();
      final atOnce = tester.getTopLeft(find.text("Earlier")).dy;
      await tester.pumpAndSettle();

      expect(atOnce, tester.getTopLeft(find.text("Earlier")).dy);
    });
  });

  testWidgets("an open message menu holds a streaming reply still, and the list follows again once it closes", (
    tester,
  ) async {
    final harness = await _pumpTurns(
      tester,
      messages: [
        _message(messageId: "u", role: "user", text: "Ask", createdAtMs: 100),
        _message(messageId: "a", role: "assistant", text: "Streaming answer", createdAtMs: 200),
      ],
    );
    final reply = find.textContaining("Streaming answer", findRichText: true).first;
    final more = find.textContaining("More arrives", findRichText: true);
    await tester.longPress(reply);
    await tester.pumpAndSettle();
    expect(find.text("Copy"), findsOne);
    final top = tester.getTopLeft(reply).dy;

    harness.updateStreamingText(partId: "a-part", text: "Streaming answer\n\nMore arrives\n\nMore arrives");
    await tester.pumpAndSettle();
    expect(more, findsNothing, reason: "the spotlit reply must not grow past its cut-out");
    expect(tester.getTopLeft(reply).dy, top);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(more, findsWidgets);
    expect(find.byKey(_jumpToLatestKey), findsNothing);
  });

  group("returning to latest from history glides there", () {
    Future<_SessionDetailMessageListHarnessState> scrollUp(WidgetTester tester) async {
      final harness = await _pumpTurns(tester, messages: _userMessages(count: 60));
      await tester.drag(find.byKey(_listViewKey), const Offset(0, 2500));
      await tester.pumpAndSettle();
      expect(_position(tester).pixels, greaterThan(2000));
      return harness;
    }

    /// The scroll offset after each frame of the 180 ms glide and a little more.
    Future<List<double>> offsetsOverGlide(WidgetTester tester) async {
      final offsets = <double>[];
      for (var frame = 0; frame < 16; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        offsets.add(_position(tester).pixels);
      }
      return offsets;
    }

    void expectGlide(List<double> offsets, {required double from}) {
      final steps = [for (final (index, offset) in offsets.indexed) (index == 0 ? from : offsets[index - 1]) - offset];
      expect(steps.every((step) => step >= 0), isTrue, reason: "$offsets");
      expect(steps.reduce(math.max), lessThan(from / 4), reason: "No frame covers much of the way: $offsets");
      expect(offsets.last, 0);
    }

    testWidgets("after a send", (tester) async {
      final harness = await scrollUp(tester);
      final from = _position(tester).pixels;

      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Sent from history"));
      final offsets = await offsetsOverGlide(tester);

      expectGlide(offsets, from: from);
      expect(find.text("Sent from history"), findsOneWidget);
      expect(find.byKey(_jumpToLatestKey), findsNothing);
    });

    testWidgets("after a tap on Jump to latest", (tester) async {
      await scrollUp(tester);
      final from = _position(tester).pixels;

      await tester.tap(find.byKey(_jumpToLatestKey), warnIfMissed: false);
      final offsets = await offsetsOverGlide(tester);

      expectGlide(offsets, from: from);
      expect(find.byKey(_jumpToLatestKey), findsNothing);
    });

    testWidgets("through a rebuild on the way", (tester) async {
      final harness = await scrollUp(tester);
      final from = _position(tester).pixels;

      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Sent from history"));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      final partWay = _position(tester).pixels;
      expect(partWay, inExclusiveRange(0, from));
      harness.setBusy(true);
      await tester.pump(const Duration(milliseconds: 16));

      final next = _position(tester).pixels;
      expect(next, inExclusiveRange(0, partWay));
      await tester.pump(const Duration(milliseconds: 300));
      expect(_position(tester).pixels, 0);
    });

    testWidgets("until a touch stops it, leaving the reader where it did", (tester) async {
      final harness = await scrollUp(tester);

      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Sent from history"));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.startGesture(tester.getCenter(find.byKey(_listViewKey)));
      await tester.pump(const Duration(milliseconds: 16));
      final stopped = _position(tester).pixels;
      await tester.pump(const Duration(milliseconds: 300));

      expect(stopped, greaterThan(0));
      expect(_position(tester).pixels, stopped);
      expect(find.byKey(_jumpToLatestKey), findsOneWidget);
    });

    testWidgets("past old bubbles a dictated send's words must not land on", (tester) async {
      final harness = await scrollUp(tester);
      final landing = SentBubbleLanding.of(context: tester.element(find.byType(SessionDetailMessageList)));

      landing.expect();
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Dictated from history"));
      final taken = <String>{};
      for (var frame = 0; frame < 16; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (landing.heldText case final held?) taken.add(held);
      }

      expect(taken.where((held) => held != "Dictated from history"), isEmpty);
    });

    testWidgets("with a dictated send landing on a row that arrives on the same build", (tester) async {
      final harness = await _pumpTurns(tester, messages: _userMessages(count: 60));
      await tester.drag(find.byKey(_listViewKey), const Offset(0, 280));
      await tester.pumpAndSettle();
      final landing = SentBubbleLanding.of(context: tester.element(find.byType(SessionDetailMessageList)));

      landing.expect();
      await tester.tap(find.byKey(_jumpToLatestKey), warnIfMissed: false);
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Dictated on the way back"));
      await tester.pump();
      // Folded shut, it is too far off to stay built until the glide's first tick.
      await tester.pump(const Duration(milliseconds: 16));

      expect(landing.heldText, "Dictated on the way back");
    });

    testWidgets("with a dictated send's words aimed at where its row comes to rest", (tester) async {
      final harness = await _pumpTurns(tester, messages: _userMessages(count: 60));
      await tester.drag(find.byKey(_listViewKey), const Offset(0, 280));
      await tester.pumpAndSettle();
      final from = _position(tester).pixels;
      expect(from, greaterThan(100));
      final landing = SentBubbleLanding.of(context: tester.element(find.byType(SessionDetailMessageList)));
      final overlay = tester.renderObject(find.byType(SessionDetailMessageList));

      landing.expect();
      harness.sendDirectly(_textSubmission(promptId: "prm_sent", text: "Dictated near the end"));
      // Read as the words do, when the glide's tick has moved the position and
      // the frame has yet to lay out the rows.
      final aims = <double>[];
      void readAim() {
        if (landing.heldRect(ancestor: overlay) case final rect?) aims.add(rect.top);
      }

      _position(tester).addListener(readAim);
      final offsets = <double>[];
      for (var frame = 0; frame < 16; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        offsets.add(_position(tester).pixels);
      }
      _position(tester).removeListener(readAim);

      expect(offsets.first, greaterThan(from / 2), reason: "The list is still on its way: $offsets");
      expect(offsets.last, 0);
      expect(aims, isNotEmpty);
      // Up with the row as it opens, not along with the glide.
      for (final (index, aim) in aims.indexed.skip(1)) {
        expect(aim, lessThanOrEqualTo(aims[index - 1] + 1), reason: "$aims");
      }
      expect(aims.first - aims.last, lessThan(from / 2), reason: "$aims");
    });

    for (final from in const [150.0, 280.0]) {
      testWidgets("rising with a send from $from up in one motion", (tester) async {
        final harness = await _pumpTurns(tester, messages: _userMessages(count: 60));
        await tester.drag(find.byKey(_listViewKey), Offset(0, from));
        await tester.pumpAndSettle();
        final startOffset = _position(tester).pixels;
        final reference = find.byKey(const ValueKey("user-58"), skipOffstage: false);
        final start = tester.getTopLeft(reference).dy;

        harness.sendDirectly(
          _textSubmission(
            promptId: "prm_sent",
            text: _multilineText(label: "Sent nearby", lines: 8),
          ),
        );
        final tops = <double>[];
        for (var frame = 0; frame < 20; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          tops.add(tester.getTopLeft(reference).dy);
        }

        final rowHeight = start - tops.last - startOffset;
        expect(rowHeight, greaterThan(100));
        final steps = [for (final (index, top) in tops.indexed) (index == 0 ? start : tops[index - 1]) - top];
        expect(steps.every((step) => step >= 0), isTrue, reason: "$tops");
        expect(steps.reduce(math.max), lessThan(rowHeight * 0.75), reason: "No frame holds the row's height: $tops");
      });
    }

    testWidgets("not easing a queued row in again when scrolling brings it back", (tester) async {
      final harness = await _pumpTurns(tester, messages: _userMessages(count: 60));
      harness.enqueueSubmission(_textSubmission(promptId: "prm_kept", text: "Kept"));
      await tester.pumpAndSettle();
      final settled = tester.getTopLeft(find.text("Kept")).dy;

      final position = _position(tester);
      position.jumpTo(position.maxScrollExtent / 2);
      await tester.pump();
      expect(find.text("Kept", skipOffstage: false), findsNothing);
      position.jumpTo(0);
      await tester.pump();

      expect(tester.getTopLeft(find.text("Kept")).dy, settled);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets("not easing in a queued row that was there when the list opened", (tester) async {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: _userMessages(count: 60),
          initialStreamingText: const {},
          initialQueuedMessages: [_textSubmission(promptId: "prm_kept", text: "Kept")],
          topInset: _topInset,
        ),
      );
      await tester.pumpAndSettle();
      final settled = tester.getTopLeft(find.text("Kept")).dy;

      final position = _position(tester);
      position.jumpTo(position.maxScrollExtent / 2);
      await tester.pump();
      expect(find.text("Kept", skipOffstage: false), findsNothing);
      position.jumpTo(0);
      await tester.pump();

      expect(tester.getTopLeft(find.text("Kept")).dy, settled);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets("leaving a prompt from elsewhere to appear as it always has", (tester) async {
      final harness = await _pumpTurns(tester, messages: _userMessages(count: 60));
      await tester.drag(find.byKey(_listViewKey), const Offset(0, 150));
      await tester.pumpAndSettle();
      final from = _position(tester).pixels;

      harness.updateBridgeQueue(
        prompts: const [
          QueuedSessionPrompt(
            commandSource: null,
            handoff: null,
            id: "prm_other",
            text: "From elsewhere",
            command: null,
            attachmentCount: 0,
            createdAt: 1,
          ),
        ],
        attachments: const {},
      );
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
      expect(_position(tester).pixels, from);
    });
  });

  // --- Regression tests for the old "jump to top" / "view shifts" bugs ---

  testWidgets("detached chat stays away from edge during rapid appends", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    await _detachViewport(tester);
    final detachedOffset = _position(tester).pixels;
    expect(detachedOffset, greaterThan(20));

    // Simulates a burst of SSE-driven appends while the user reads
    // history. Before the rewrite, stale-capture post-frame jumps
    // would clamp the viewport back toward `0` — reproducing the
    // "jumps all the way to the oldest message" symptom. The two-pump
    // helper lets any delayed post-frame scroll adjustment run before
    // we assert.
    for (var i = 0; i < 10; i++) {
      harnessKey.harness.appendNewestMessage(
        _message(
          messageId: "burst-$i",
          role: "user",
          text: _multilineText(label: "Burst $i", lines: 6),
        ),
      );
      await _pumpListUpdate(tester);
      expect(_position(tester).pixels, greaterThan(20));
      expect(find.byKey(_jumpToLatestKey), findsOneWidget);
    }

    // Scroll offset must not have collapsed anywhere near the edge
    // during the burst — assert we're still comfortably detached.
    expect(_position(tester).pixels, greaterThan(20));
  });

  testWidgets("rapid streaming updates during an active drag never jump to edge", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const streamingPartId = "assistant-stream-part";
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [
          ..._userMessages(count: 12),
          _message(
            messageId: "assistant-newest",
            role: "assistant",
            text: "",
            partId: streamingPartId,
          ),
        ],
        initialStreamingText: {streamingPartId: _multilineText(label: "Streaming", lines: 2)},
      ),
    );
    await tester.pumpAndSettle();

    // Start a live drag INTO history. `reverse: true` maps positive-y
    // gesture to increasing scroll offset (i.e. scrolling toward older
    // content, away from the newest-at-bottom edge).
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_listViewKey)));
    // Establish vertical intent first so the timestamp recognizer leaves the
    // arena, matching the stream of move events produced by a real drag.
    await gesture.moveBy(const Offset(0, 12));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 288));
    await tester.pump();
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
    expect(_position(tester).pixels, greaterThan(20));

    // Interleave rapid streaming text updates with further drag
    // movement. Before the rewrite, each update queued a stale
    // post-frame jump that could yank the viewport to offset 0 mid-
    // drag — this test locks that door shut.
    for (var i = 0; i < 8; i++) {
      harnessKey.harness.updateStreamingText(
        partId: streamingPartId,
        text: _multilineText(label: "Streaming", lines: 2 + i * 2),
      );
      await tester.pump(const Duration(milliseconds: 16));

      await gesture.moveBy(const Offset(0, 24));
      await tester.pump(const Duration(milliseconds: 16));

      expect(_position(tester).pixels, greaterThan(20));
    }

    await gesture.up();
    await tester.pumpAndSettle();

    // After release we're still detached — drag moved well away from
    // the reattach zone — so the pill remains and the viewport has
    // not snapped to the newest message.
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);
    expect(_position(tester).pixels, greaterThan(20));
  });

  // --- Reattach and content-update coverage ---

  testWidgets("reattach catches up on messages that arrived while detached", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 12),
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    await _detachViewport(tester);

    // Arrives while frozen: the detached snapshot must not surface it yet.
    harnessKey.harness.appendNewestMessage(
      _message(
        messageId: "user-while-detached",
        role: "user",
        text: _multilineText(label: "Arrived while detached", lines: 6),
      ),
    );
    await _pumpListUpdate(tester);
    expect(_messageKey("user-while-detached"), findsNothing);

    // Reattaching must reveal the message at the newest edge.
    await tester.tap(find.byKey(_jumpToLatestKey));
    await tester.pumpAndSettle();

    expect(_position(tester).pixels, 0);
    expect(find.byKey(_jumpToLatestKey), findsNothing);
    expect(_messageKey("user-while-detached"), findsOneWidget);
  });

  testWidgets("retry error renders as the newest row and disappears when cleared", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // NOTE: RetryErrorMessageCard runs a repeating shimmer animation, so
    // this test must never call pumpAndSettle while the card is visible.
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: _userMessages(count: 3),
        initialStreamingText: const {},
        initialRetryErrorMessage: "Provider is overloaded",
      ),
    );
    await tester.pump();

    final retryCard = find.byType(RetryErrorMessageCard);
    expect(retryCard, findsOneWidget);

    // The synthetic row must sit at the visual bottom — below the
    // newest real message — exactly like the old reverse-list index 0.
    final newestMessageBottom = tester.getBottomLeft(_messageKey("user-2")).dy;
    expect(tester.getCenter(retryCard).dy, greaterThan(newestMessageBottom));

    harnessKey.harness.setRetryErrorMessage(null);
    await _pumpListUpdate(tester);
    // The card folds away rather than vanishing in one frame.
    expect(find.byType(RetryErrorMessageCard), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(RetryErrorMessageCard), findsNothing);
    expect(_messageKey("user-2"), findsOneWidget);
  });

  testWidgets("a retry the newest message already shows gets no second row", (tester) async {
    const retry = MessagePart.retry(
      id: "retry",
      sessionID: "session-1",
      messageID: "answer",
      attempt: 5,
      retryError: "Unable to connect",
    );
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [
          ..._userMessages(count: 1),
          _message(messageId: "answer", role: "assistant", text: "").copyWith(parts: [retry]),
        ],
        initialStreamingText: const {},
        initialRetryErrorMessage: "Unable to connect",
      ),
    );
    await tester.pump();

    expect(find.byType(RetryPartWidget), findsOneWidget);
    expect(find.byType(RetryErrorMessageCard), findsNothing);
  });

  group("a pinch", () {
    final shortTurns = _turns(count: 20, promptLines: 1, answers: 1, paragraphs: 12);
    Offset center(WidgetTester tester) => tester.getCenter(find.byKey(_listViewKey));

    testWidgets("in opens the Prompts screen once, and out does nothing", (tester) async {
      final harness = await _pumpTurns(tester, messages: shortTurns);

      await _touchPinch(tester, center: center(tester), from: 300, to: 40);
      expect(harness.pinchIns, hasLength(1));

      await _touchPinch(tester, center: center(tester), from: 40, to: 300);
      expect(harness.pinchIns, hasLength(1));
      expect(_position(tester).pixels, 0);
    }, variant: _pinchPlatforms);

    testWidgets("with one finger held still opens on a vertical pinch", (tester) async {
      final harness = await _pumpTurns(tester, messages: shortTurns);

      await _touchPinch(
        tester,
        center: center(tester),
        from: 300,
        to: 120,
        axis: const Offset(0, 1),
        stillFinger: true,
      );

      expect(harness.pinchIns, hasLength(1));
      expect(_position(tester).pixels, 0);
    }, variant: _pinchPlatforms);

    testWidgets("on a trackpad opens on a pinch in, not out", (tester) async {
      final harness = await _pumpTurns(tester, messages: shortTurns);

      await _trackpadPinch(tester, center: center(tester), scale: 0.6);
      expect(harness.pinchIns, [center(tester)]);

      await _trackpadPinch(tester, center: center(tester), scale: 1.6);
      expect(harness.pinchIns, hasLength(1));
    }, variant: _pinchPlatforms);

    testWidgets("below the threshold opens, scrolls and detaches nothing", (tester) async {
      final harness = await _pumpTurns(tester, messages: shortTurns);

      await _touchPinch(tester, center: center(tester), from: 200, to: 180, axis: const Offset(0, 1));
      await _trackpadPinch(tester, center: center(tester), scale: 0.9);

      expect(harness.pinchIns, isEmpty);
      expect(_position(tester).pixels, 0);
      expect(find.byKey(_jumpToLatestKey), findsNothing);
    }, variant: _pinchPlatforms);

    testWidgets("while following opens, moves nothing and keeps following", (tester) async {
      final harness = await _pumpTurns(tester, messages: shortTurns);
      final focalPoint = center(tester) + const Offset(-60, 90);

      await _trackpadPinch(tester, center: focalPoint, scale: 0.6);

      expect(harness.pinchIns, [focalPoint]);
      expect(_position(tester).pixels, 0);
      expect(find.byKey(_jumpToLatestKey), findsNothing);
    }, variant: _pinchPlatforms);

    testWidgets("while reading history opens, moves nothing and stays detached", (tester) async {
      final harness = await _pumpTurns(tester, messages: shortTurns);
      await _scrollRowTo(tester, rowId: "u8", top: 300);

      await _touchPinch(
        tester,
        center: Offset(400, tester.getBottomLeft(_messageKey("u8")).dy + 60),
        from: 300,
        to: 40,
      );

      expect(harness.pinchIns, hasLength(1));
      expect(_topOf(tester, "u8"), moreOrLessEquals(300, epsilon: 1));
      expect(find.byKey(_jumpToLatestKey), findsOneWidget);
    }, variant: _pinchPlatforms);

    testWidgets("while reading history near the latest edge stays detached as output arrives", (tester) async {
      final harness = await _pumpTurns(tester, messages: shortTurns);
      await _scrollRowTo(tester, rowId: "a18-0", top: _topInset - 100);
      final pixels = _position(tester).pixels;

      await _touchPinch(tester, center: tester.getCenter(_messageKey("a18-0")), from: 300, to: 40);
      expect(harness.pinchIns, hasLength(1));
      expect(_position(tester).pixels, pixels);

      harness.appendNewestMessage(_message(messageId: "late", role: "assistant", text: "Late output"));
      await tester.pumpAndSettle();

      expect(find.byKey(_jumpToLatestKey), findsOneWidget);
      expect(_messageKey("late"), findsNothing);
    }, variant: _pinchPlatforms);
  });

  group("the pinned prompt", () {
    final shortTurns = _turns(count: 20, promptLines: 1, answers: 1, paragraphs: 12);
    // Every prompt and answer is taller than the viewport.
    final tallTurns = _turns(count: 16, promptLines: 40, answers: 4, paragraphs: 24);
    // Short and long prompts in turn, each answered in less than a viewport.
    final mixedTurns = [
      for (var turn = 0; turn < 8; turn++) ...[
        _message(
          messageId: "u$turn",
          role: "user",
          text: _multilineText(label: "Prompt $turn", lines: turn.isOdd ? 12 : 1),
        ),
        for (var answer = 0; answer < 2; answer++)
          _message(
            messageId: "a$turn-$answer",
            role: "assistant",
            text: List.generate(5, (index) => "Answer $turn.$answer, paragraph $index").join("\n\n"),
          ),
      ],
    ];
    const pinTop = _topInset + 6;
    final overlay = find.byType(TranscriptStickyPromptOverlay);

    RenderTranscriptStickyPrompts pins(WidgetTester tester) => tester.renderObject(overlay);

    TranscriptPinnedPrompt? pinOf(WidgetTester tester, String openerId) =>
        pins(tester).stickyLayout.pinned.where((pin) => pin.openerId == openerId).firstOrNull;

    /// The pinned copy of [openerId]'s bubble content.
    Finder copyOf(String openerId) => find.descendant(
      of: find.descendant(of: overlay, matching: find.byKey(ValueKey((pinnedPrompt: openerId)))),
      matching: find.byType(UserMessageBubbleContent),
    );

    /// Where [openerId]'s pin paints its bubble.
    Rect pinnedBubble(WidgetTester tester, String openerId) {
      final pin = pinOf(tester, openerId) ?? fail("$openerId is not pinned");
      final content = tester.getRect(copyOf(openerId));
      return Rect.fromLTWH(content.left - 10, pin.top, content.width + 20, pin.height);
    }

    Finder slotOf(String openerId) =>
        find.descendant(of: _messageKey(openerId), matching: find.byType(TranscriptPromptSlot));

    /// Where [openerId]'s own bubble is, whether or not it paints.
    Rect ownBubble(WidgetTester tester, String openerId) => tester
        .getRect(find.descendant(of: slotOf(openerId), matching: find.byType(UserMessageBubbleContent)))
        .inflate(10);

    /// The one bubble the reader sees of each of [openerIds], pinned or its own.
    Map<String, Rect> seenBubbles(WidgetTester tester, {required List<String> openerIds, required Rect screen}) {
      final seen = <String, Rect>{};
      for (final openerId in openerIds) {
        final bubbles = [
          if (pinOf(tester, openerId) != null) pinnedBubble(tester, openerId),
          if (slotOf(openerId).evaluate().isNotEmpty &&
              !tester.renderObject<RenderTranscriptPromptSlot>(slotOf(openerId)).hidden)
            ownBubble(tester, openerId),
        ].where((bubble) => bubble.overlaps(screen)).toList();
        expect(bubbles.length, lessThanOrEqualTo(1), reason: "$openerId shows twice: $bubbles");
        if (bubbles.firstOrNull case final bubble?) seen[openerId] = bubble;
      }
      return seen;
    }

    testWidgets("shows one bubble per prompt, moving with the scroll and never against it", (tester) async {
      await _pumpTurns(tester, messages: mixedTurns);
      final openerIds = [for (var turn = 0; turn < 8; turn++) "u$turn"];
      final screen = tester.getRect(find.byKey(_listViewKey));
      final position = _position(tester);
      const step = 7.0;
      final pinnedIds = <String>{};
      // Clear of the latest edge, where the list snaps back to following.
      position.jumpTo(200);
      await tester.pumpAndSettle();

      // Slowly up through several short and long prompts, then back down.
      for (final direction in [1.0, -1.0]) {
        var before = seenBubbles(tester, openerIds: openerIds, screen: screen);
        for (var moved = 0.0; moved < 2400; moved += step) {
          position.jumpTo(position.pixels + direction * step);
          await tester.pump();
          final after = seenBubbles(tester, openerIds: openerIds, screen: screen);
          for (final openerId in {...before.keys, ...after.keys}) {
            final (was, now) = (before[openerId], after[openerId]);
            if (was != null && now != null) {
              // Older rows come down as the list scrolls up to them, a step a
              // frame at most, so a bubble never jumps, pops or backs up.
              final move = (now.top - was.top) * direction;
              expect(move, inInclusiveRange(-0.01, step + 0.01), reason: "$openerId moved $move from $was to $now");
            } else {
              // A bubble only comes and goes across the screen's edges.
              final edge = now ?? was ?? fail("unreachable");
              expect(
                edge.top >= screen.bottom - step - 0.01 || edge.bottom <= screen.top + step + 0.01,
                isTrue,
                reason: "$openerId ${now == null ? "vanished" : "popped in"} at $edge",
              );
            }
          }
          for (final pin in pins(tester).stickyLayout.pinned) {
            pinnedIds.add(pin.openerId);
            final compact = pin.fullHeight < pins(tester).compactHeight ? pin.fullHeight : pins(tester).compactHeight;
            expect(pin.top, lessThanOrEqualTo(pinTop + 0.01));
            expect(pin.height, inInclusiveRange(compact - 0.01, pin.fullHeight + 0.01));
          }
          before = after;
        }
      }
      expect(pinnedIds, containsAll(["u4", "u5", "u6"]), reason: "the sweep must pass short and long prompts");
    });

    testWidgets("an unsent message pushes the pin out instead of sliding under it", (tester) async {
      final harness = await _pumpTurns(tester, messages: shortTurns);
      harness.enqueueSubmission(
        _textSubmission(
          promptId: "unsent",
          text: _multilineText(label: "Unsent", lines: 60),
        ),
      );
      await tester.pumpAndSettle();
      const unsentRow = "session-detail-prompt-unsent";

      await _scrollRowTo(tester, rowId: unsentRow, top: pinTop - PregoSpacing.xs + 20);
      final pushed = pinOf(tester, "u19") ?? fail("u19 is not pinned");
      expect(pushed.top + pushed.height, moreOrLessEquals(pinTop + 20 - transcriptStickyGap, epsilon: 0.01));

      await _scrollRowTo(tester, rowId: unsentRow, top: pinTop - 300);
      expect(pins(tester).stickyLayout.pinned, isEmpty);
    });

    testWidgets("a long-press on the pin opens its own prompt's menu, not the reply's under it", (tester) async {
      final copied = <String?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == "Clipboard.setData") {
          copied.add((call.arguments as Map<Object?, Object?>)["text"] as String?);
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await _pumpTurns(tester, messages: mixedTurns);
      await _scrollRowTo(tester, rowId: "u5", top: pinTop - 200);
      expect(pinOf(tester, "u5"), isNotNull);

      await tester.longPressAt(pinnedBubble(tester, "u5").center);
      await tester.pumpAndSettle();
      expect(find.text("Select text"), findsNothing, reason: "the pin's copy is cut, so it selects nothing");
      await tester.tap(find.text("Copy"));
      await tester.pumpAndSettle();

      expect(copied, [_multilineText(label: "Prompt 5", lines: 12)]);
      await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    });

    /// The sharp part of the blurred page, where the reader sees it.
    Rect cutOut(WidgetTester tester) => tester.getRect(
      find.descendant(of: find.byType(AnchoredSpotlightBackdrop), matching: find.byType(DecoratedBox)),
    );

    void expectRect(Rect actual, Rect expected) =>
        expect(actual, within<Rect>(distance: 0.01, from: expected), reason: "$actual is not $expected");

    testWidgets("the pin's menu keeps just the pin sharp, not the lines it cuts", (tester) async {
      await _pumpTurns(tester, messages: mixedTurns);
      await _scrollRowTo(tester, rowId: "u5", top: pinTop - 200);
      final pin = pinOf(tester, "u5") ?? fail("u5 is not pinned");
      expect(pin.height, lessThan(pin.fullHeight));
      final bubble = pinnedBubble(tester, "u5");

      await tester.longPressAt(bubble.center);
      await tester.pumpAndSettle();

      expectRect(cutOut(tester), bubble);
    });

    testWidgets("a hold that closes the keyboard opens the menu on the bubble its pin went back to", (tester) async {
      tester.view.viewInsets = FakeViewPadding(bottom: 250 * tester.view.devicePixelRatio);
      addTearDown(tester.view.reset);
      // Its row goes by the prompt id, as for every message the app sent.
      await _pumpTurns(
        tester,
        messages: [
          ...mixedTurns.take(mixedTurns.length - 3),
          _message(
            messageId: "u7",
            role: "user",
            text: _multilineText(label: "Prompt 7", lines: 12),
            promptId: "prm_7",
          ),
          mixedTurns[mixedTurns.length - 2],
        ],
      );

      final hold = await tester.startGesture(pinnedBubble(tester, "u7").center);
      await tester.pump(const Duration(milliseconds: 50));
      _hideKeyboard(tester);
      await tester.pump(const Duration(milliseconds: 50));
      expect(pinOf(tester, "u7"), isNull, reason: "the rows moved down with the keyboard");
      await tester.pump(PregoContextMenu.longPressDuration);
      await hold.up();
      await tester.pumpAndSettle();

      expect(find.text("Copy"), findsOne);
      expectRect(cutOut(tester), ownBubble(tester, "session-detail-prompt-prm_7"));
    });

    testWidgets("the pin's menu edits its prompt, and the pin is outlined while the composer does", (tester) async {
      final edits = <(String, MessageEditRefusal?)>[];
      final harness = await _pumpTurns(
        tester,
        messages: [
          for (final message in mixedTurns)
            // As the app sent it: its row goes by the prompt id.
            message.info.id == "u5"
                ? _message(
                    messageId: "u5",
                    role: "user",
                    text: _multilineText(label: "Prompt 5", lines: 12),
                    promptId: "prm_5",
                  )
                : message,
        ],
        onEditMessage: ({required message, required refusal}) => edits.add((message.info.id, refusal)),
      );
      await _scrollRowTo(tester, rowId: "session-detail-prompt-prm_5", top: pinTop - 200);
      final outline = UserMessageCard.outlineOf(prego: PregoDesignSystem.light, outlined: true);
      final outlined = paints
        ..something(
          (method, arguments) => arguments.any((it) => it is Paint && it.color.toARGB32() == outline.toARGB32()),
        );
      expect(overlay, isNot(outlined));

      await tester.longPressAt(pinnedBubble(tester, "u5").center);
      await tester.pumpAndSettle();
      await tester.tap(find.text("Edit and resend"));
      await tester.pumpAndSettle();
      expect(edits, [("u5", null)]);

      harness.setEditingMessage("u5");
      await tester.pumpAndSettle();
      expect(overlay, outlined);
      await tester.longPressAt(pinnedBubble(tester, "u5").center);
      await tester.pumpAndSettle();
      expect(find.text("Copy"), findsOne);
      expect(find.text("Edit and resend"), findsNothing, reason: "the composer already edits it");
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      harness.setEditingMessage(null);
      await tester.pumpAndSettle();
      expect(overlay, isNot(outlined));
    });

    testWidgets("the pin of the running turn offers no edit", (tester) async {
      final harness = await _pumpTurns(
        tester,
        messages: mixedTurns,
        onEditMessage: ({required message, required refusal}) {},
      );
      harness.setBusy(true);
      await tester.pump(const Duration(seconds: 1));
      expect(pinOf(tester, "u7"), isNotNull);

      await tester.longPressAt(pinnedBubble(tester, "u7").center);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text("Copy"), findsOne);
      expect(find.text("Edit and resend"), findsNothing);
    });

    testWidgets("a screen reader can long-press the pin for its menu, and still tap it to jump", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpTurns(tester, messages: mixedTurns);
      await _scrollRowTo(tester, rowId: "u5", top: pinTop - 200);
      expect(pinOf(tester, "u5"), isNotNull);

      final pin = find.semantics.byLabel(RegExp("Prompt 5 line 0"));
      expect(pin, findsOne);
      final node = pin.evaluate().single;
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      final menu = find.semantics.byPredicate((candidate) => identical(candidate, node.parent));
      expect(node.parent?.getSemanticsData().hasAction(SemanticsAction.longPress), isTrue);

      tester.semantics.longPress(menu);
      await tester.pumpAndSettle();
      expect(find.text("Copy"), findsOne);
      semantics.dispose();
    });

    testWidgets("takes over from its bubble exactly where the two coincide", (tester) async {
      final semantics = tester.ensureSemantics();
      // The live tree: a hidden bubble's nodes keep their last labels.
      final spoken = find.semantics.byLabel(RegExp("Prompt 5 line 0"));
      await _pumpTurns(tester, messages: mixedTurns);
      await _scrollRowTo(tester, rowId: "u5", top: pinTop - PregoSpacing.xs + 1);
      expect(pinOf(tester, "u5"), isNull, reason: "a bubble below the pin line pins nothing");
      expect(tester.renderObject<RenderTranscriptPromptSlot>(slotOf("u5")).hidden, isFalse);
      expect(spoken, findsOne);

      await _scrollRowTo(tester, rowId: "u5", top: pinTop - PregoSpacing.xs);
      expect(spoken, findsOne, reason: "a screen reader meets the prompt once, as the pin");
      semantics.dispose();

      final pin = pinOf(tester, "u5") ?? fail("u5 is not pinned");
      expect(tester.renderObject<RenderTranscriptPromptSlot>(slotOf("u5")).hidden, isTrue);
      final own = ownBubble(tester, "u5");
      final pinned = pinnedBubble(tester, "u5");
      expect(pinned.left, moreOrLessEquals(own.left, epsilon: 0.01));
      expect(pinned.top, moreOrLessEquals(own.top, epsilon: 0.01));
      expect(pinned.width, moreOrLessEquals(own.width, epsilon: 0.01));
      expect(pinned.height, moreOrLessEquals(own.height, epsilon: 0.01));
      expect(pin.elevation, 0, reason: "nothing slides under a pin that is its whole bubble");
      expect(pin.view, const TranscriptPinStart(), reason: "a prompt that fits on screen pins its start");
    });

    testWidgets("a pin that has just started to compact fades its cut line out rather than slicing it", (
      tester,
    ) async {
      await _pumpTurns(tester, messages: mixedTurns);
      // The bubble's top rests 6 px past the pin line, as the first prompt of a
      // transcript barely taller than the screen does.
      await _scrollRowTo(tester, rowId: "u5", top: pinTop - PregoSpacing.xs - 6);

      final pin = pinOf(tester, "u5") ?? fail("u5 is not pinned");
      expect(pin.fullHeight - pin.height, moreOrLessEquals(6, epsilon: 0.01));
      final contentBottom = pin.top + pin.height - UserMessageBubble.padding;
      expect(
        pins(tester),
        paints..something(
          (method, arguments) => switch (arguments) {
            [final Rect fade, final Paint paint] when method == #drawRect && paint.shader != null =>
              (fade.bottom - contentBottom).abs() < 0.01 && (fade.height - 16).abs() < 0.01,
            _ => false,
          },
        ),
        reason: "the cut line fades out over the whole fade, not just the 6 px cut so far",
      );
    });

    group("across a far move", () {
      final openerIds = [for (var turn = 0; turn < 20; turn++) "u$turn"];

      /// Pumps a frame and checks what it painted: a pin, one bubble per prompt,
      /// and no bubble hidden on screen without its pin standing in for it.
      Future<void> pumpAndExpectPinned(WidgetTester tester, {required String step}) async {
        await tester.pump();
        expect(
          pins(tester),
          paints..something(
            (method, arguments) => switch (arguments) {
              [final RRect bubble, final Paint paint] when method == #drawRRect =>
                paint.color.toARGB32() == pins(tester).bubbleColor.toARGB32() && bubble.bottom > 0,
              _ => false,
            },
          ),
          reason: "no pin painted at $step",
        );
        seenBubbles(tester, openerIds: openerIds, screen: tester.getRect(find.byKey(_listViewKey)));
        for (final slot in tester.renderObjectList<RenderTranscriptPromptSlot>(find.byType(TranscriptPromptSlot))) {
          if (!slot.hidden || pinOf(tester, slot.openerId) != null) continue;
          final bottom = slot.localToGlobal(Offset(0, slot.size.height)).dy;
          expect(bottom, lessThanOrEqualTo(pinTop + 0.01), reason: "${slot.openerId} is hidden, unpinned, at $step");
        }
      }

      testWidgets("holds the last pin for the frame until the new one's copy is built", (tester) async {
        await _pumpTurns(tester, messages: shortTurns);
        await _scrollRowTo(tester, rowId: "u15", top: pinTop - 200);
        final position = _position(tester);

        // Far off and back; then near enough that the held pin's own bubble is on
        // screen, where it stays hidden so the prompt shows once.
        for (final (move, heldBubbleShown) in [(3000.0, false), (-3000.0, false), (600.0, true)]) {
          final held = pins(tester).stickyLayout.pinned.single;
          position.jumpTo(position.pixels + move);
          await pumpAndExpectPinned(tester, step: "$move, held");
          expect(pins(tester).stickyLayout.pinned.single, held);
          if (heldBubbleShown) {
            expect(tester.renderObject<RenderTranscriptPromptSlot>(slotOf(held.openerId)).hidden, isTrue);
          }
          await pumpAndExpectPinned(tester, step: "$move, next frame");
          expect(pins(tester).stickyLayout.pinned.single.openerId, isNot(held.openerId));
        }
      });

      testWidgets("keeps a pin up through a run of far frames", (tester) async {
        await _pumpTurns(tester, messages: shortTurns);
        await _scrollRowTo(tester, rowId: "u15", top: pinTop - 200);
        final position = _position(tester);

        // Each frame moves on before the last frame's copies are of use. At the
        // shorter step, the held pin's own bubble is still on screen.
        for (final step in [1500.0, -1500.0, 700.0, -700.0]) {
          for (var frame = 0; frame < 4; frame++) {
            position.jumpTo(position.pixels + step);
            await pumpAndExpectPinned(tester, step: "$step, frame $frame");
          }
        }
      });
    });

    group("a steer", () {
      // Turn 3 gains a twelve-line steer, sent before the agent answered.
      final withSteer = [
        for (final message in shortTurns) ...[
          message,
          if (message.info.id == "u3")
            _message(
              messageId: "u3s",
              role: "user",
              text: _multilineText(label: "Steer", lines: 12),
            ),
        ],
      ];

      testWidgets("pins, taking over from its bubble exactly where the two coincide", (tester) async {
        await _pumpTurns(tester, messages: withSteer);
        await _scrollRowTo(tester, rowId: "u3s", top: pinTop - PregoSpacing.xs + 1);
        expect(pinOf(tester, "u3s"), isNull, reason: "a bubble below the pin line pins nothing");
        expect(tester.renderObject<RenderTranscriptPromptSlot>(slotOf("u3s")).hidden, isFalse);

        await _scrollRowTo(tester, rowId: "u3s", top: pinTop - PregoSpacing.xs);

        final pin = pinOf(tester, "u3s") ?? fail("u3s is not pinned");
        expect(tester.renderObject<RenderTranscriptPromptSlot>(slotOf("u3s")).hidden, isTrue);
        final own = ownBubble(tester, "u3s");
        final pinned = pinnedBubble(tester, "u3s");
        expect(pinned.left, moreOrLessEquals(own.left, epsilon: 0.01));
        expect(pinned.top, moreOrLessEquals(own.top, epsilon: 0.01));
        expect(pinned.width, moreOrLessEquals(own.width, epsilon: 0.01));
        expect(pinned.height, moreOrLessEquals(own.height, epsilon: 0.01));
        expect(pin.view, const TranscriptPinStart());
      });

      testWidgets("compacts like a prompt and is pushed out by the next message", (tester) async {
        await _pumpTurns(tester, messages: withSteer);

        // The steer arrives under its prompt's pin and pushes it up.
        await _scrollRowTo(tester, rowId: "u3s", top: pinTop - PregoSpacing.xs + 20);
        final prompt = pinOf(tester, "u3") ?? fail("u3 is not pinned");
        expect(
          prompt.top,
          moreOrLessEquals(ownBubble(tester, "u3s").top - transcriptStickyGap - prompt.height, epsilon: 0.01),
        );

        // Read past it, the steer holds three lines at the pin line.
        await _scrollRowTo(tester, rowId: "a3-0", top: pinTop - 100);
        final steer = pinOf(tester, "u3s") ?? fail("u3s is not pinned");
        expect(steer.top, pinTop);
        expect(steer.height, moreOrLessEquals(pins(tester).compactHeight, epsilon: 0.01));
        expect(steer.height, lessThan(steer.fullHeight));
        expect(pinOf(tester, "u3"), isNull, reason: "only the latest message above the line stays pinned");

        // The next prompt pushes the steer up and out, step for step.
        await _scrollRowTo(tester, rowId: "u4", top: pinTop - PregoSpacing.xs + 20);
        final pushed = pinOf(tester, "u3s") ?? fail("u3s is not pinned");
        expect(
          pushed.top,
          moreOrLessEquals(ownBubble(tester, "u4").top - transcriptStickyGap - pushed.height, epsilon: 0.01),
        );
        expect(pushed.top, lessThan(pinTop));
      });

      testWidgets("a tap on the pinned steer glides back to it", (tester) async {
        await _pumpTurns(tester, messages: withSteer);
        await _scrollRowTo(tester, rowId: "a3-0", top: pinTop - 100);

        await tester.tapAt(pinnedBubble(tester, "u3s").center);
        await tester.pumpAndSettle(const Duration(milliseconds: 16));

        expect(ownBubble(tester, "u3s").top, moreOrLessEquals(pinTop, epsilon: 0.5));
        final pin = pinOf(tester, "u3s") ?? fail("u3s is not pinned");
        expect(pin.height, pin.fullHeight, reason: "the pin has grown back into its bubble");
      });
    });

    group("a tall message", () {
      final withTallPrompt = [
        for (final message in shortTurns)
          if (message.info.id == "u4")
            _message(
              messageId: "u4",
              role: "user",
              text: _multilineText(label: "Tall", lines: 60),
            )
          else
            message,
      ];

      // A copy keeps only the end of the pasted code, which collapses to a
      // short block.
      final pastedDocument =
          "${_multilineText(label: "Tall", lines: 60)}\n\n```\n"
          "${_multilineText(label: "// pasted", lines: 1000)}\n```";

      /// Moves the rows so [openerId]'s own bubble ends at [bottom].
      Future<void> endBubbleAt(WidgetTester tester, String openerId, double bottom) async {
        final position = _position(tester);
        position.jumpTo(position.pixels + bottom - ownBubble(tester, openerId).bottom);
        await tester.pumpAndSettle();
      }

      testWidgets("scrolls as a row until its last line is read", (tester) async {
        await _pumpTurns(tester, messages: withTallPrompt);
        await _scrollRowTo(tester, rowId: "u4", top: pinTop - PregoSpacing.xs - 200);
        final compact = pins(tester).compactHeight;
        expect(ownBubble(tester, "u4").bottom, greaterThan(tester.getRect(find.byKey(_listViewKey)).bottom));

        await endBubbleAt(tester, "u4", pinTop + compact + 1);

        expect(pinOf(tester, "u4"), isNull, reason: "a pin would hide the lines still to read");
        expect(tester.renderObject<RenderTranscriptPromptSlot>(slotOf("u4")).hidden, isFalse);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: slotOf("u4"), matching: find.byType(RichText)).last,
        );
        const lastLine = "Tall line 59";
        final text = paragraph.text.toPlainText();
        expect(text, endsWith(lastLine));
        final lastLineBox = paragraph
            .getBoxesForSelection(TextSelection(baseOffset: text.length - lastLine.length, extentOffset: text.length))
            .first;
        final lastLineTop = paragraph.localToGlobal(Offset(0, lastLineBox.top)).dy;
        expect(lastLineTop, greaterThan(pinTop), reason: "the last line shows below the pin line");
      });

      testWidgets("rests whole to its last line when it nearly fills the screen", (tester) async {
        await _pumpTurns(
          tester,
          messages: [
            _message(messageId: "u0", role: "user", text: "First"),
            _message(
              messageId: "a0",
              role: "assistant",
              text: _multilineText(label: "Older", lines: 60),
            ),
            _message(
              messageId: "u4",
              role: "user",
              text: _multilineText(label: "Long", lines: 24),
            ),
            _message(
              messageId: "a4",
              role: "assistant",
              text: _multilineText(label: "Answer", lines: 7),
            ),
          ],
        );
        final own = ownBubble(tester, "u4");
        expect(own.height, lessThan(pins(tester).size.height), reason: "it would fit the screen on its own");
        expect(own.top, lessThan(pinTop), reason: "the rows below have pushed its start past the pin line");

        expect(pinOf(tester, "u4"), isNull, reason: "a pin would cover its last lines at the list's end");
        expect(tester.renderObject<RenderTranscriptPromptSlot>(slotOf("u4")).hidden, isFalse);
      });

      testWidgets("pins its end exactly where it covers its bubble", (tester) async {
        await _pumpTurns(tester, messages: withTallPrompt);
        await _scrollRowTo(tester, rowId: "u4", top: pinTop - PregoSpacing.xs - 200);
        final compact = pins(tester).compactHeight;

        // Just inside, as the row's own measure can differ in the last bit.
        await endBubbleAt(tester, "u4", pinTop + compact - 0.001);

        final pin = pinOf(tester, "u4") ?? fail("u4 is not pinned");
        expect(pin.top, pinTop);
        expect(pin.height, moreOrLessEquals(compact, epsilon: 0.01));
        expect(pin.elevation, moreOrLessEquals(0, epsilon: 0.001));
        expect(
          pin.view,
          isA<TranscriptPinEnd>().having((view) => view.fade, "fade", moreOrLessEquals(0, epsilon: 0.001)),
          reason: "no fade yet where the pin takes over",
        );
        final own = ownBubble(tester, "u4");
        final pinned = pinnedBubble(tester, "u4");
        expect(pinned.left, moreOrLessEquals(own.left, epsilon: 0.01));
        expect(pinned.width, moreOrLessEquals(own.width, epsilon: 0.01));
        expect(pinned.bottom, moreOrLessEquals(own.bottom, epsilon: 0.01));
        // The copy's text sits exactly on the bubble's own, line for line.
        final ownContent = tester.getRect(
          find.descendant(of: slotOf("u4"), matching: find.byType(UserMessageBubbleContent)),
        );
        final copy = tester.getRect(copyOf("u4"));
        expect(copy.top, moreOrLessEquals(ownContent.top, epsilon: 0.01));
        expect(copy.height, moreOrLessEquals(ownContent.height, epsilon: 0.01));
        expect(
          tester.renderObject<RenderTranscriptPromptSlot>(slotOf("u4")).hidden,
          isFalse,
          reason: "the rest of the bubble scrolls on above the pin line",
        );

        // Read on, the pin holds its last three lines, its cut top faded in.
        await endBubbleAt(tester, "u4", pinTop + compact - 100);
        final held = pinOf(tester, "u4") ?? fail("u4 is not pinned");
        expect(held.top, pinTop);
        expect(held.height, moreOrLessEquals(compact, epsilon: 0.01));
        expect(held.view, const TranscriptPinEnd(fade: 1));
        expect(tester.getRect(copyOf("u4")).bottom, moreOrLessEquals(pinTop + compact - 10, epsilon: 0.01));
      });

      testWidgets("scrolls as a row when its copied end is far shorter than it", (tester) async {
        await _pumpTurns(
          tester,
          messages: [
            for (final message in shortTurns)
              if (message.info.id == "u4")
                _message(
                  messageId: "u4",
                  role: "user",
                  text: pastedDocument,
                )
              else
                message,
          ],
        );
        await _scrollRowTo(tester, rowId: "u4", top: pinTop - PregoSpacing.xs - 200);

        final own = ownBubble(tester, "u4");
        expect(own.bottom, greaterThan(tester.getRect(find.byKey(_listViewKey)).bottom));
        expect(pins(tester).pinHeights["u4"]?.full, lessThan(own.height / 2));
        expect(pinOf(tester, "u4"), isNull, reason: "a pin would hide the lines still to read");
        expect(tester.renderObject<RenderTranscriptPromptSlot>(slotOf("u4")).hidden, isFalse);
      });

      testWidgets("the bubble leaves out the end its pin shows as it scrolls away", (tester) async {
        await _pumpTurns(tester, messages: withTallPrompt);
        await _scrollRowTo(tester, rowId: "u4", top: pinTop - PregoSpacing.xs - 200);
        final compact = pins(tester).compactHeight;
        const moved = 12.0;
        await endBubbleAt(tester, "u4", pinTop + compact - moved);

        final own = ownBubble(tester, "u4");
        final list = find.byKey(_listViewKey);
        final (:width, :pixels) =
            await tester.runAsync(() async {
              final image = await captureImage(tester.element(list));
              final data = await image.toByteData();
              final result = (width: image.width, pixels: data ?? fail("no pixels"));
              image.dispose();
              return result;
            }) ??
            fail("not captured");
        final origin = tester.getTopLeft(
          find.ancestor(of: list, matching: find.byType(RepaintBoundary)).first,
        );
        Set<int> coloursBetween({required double top, required double bottom}) => {
          for (var y = (top - origin.dy).ceil(); y < (bottom - origin.dy).floor(); y++)
            for (var x = (own.left - origin.dx).ceil(); x < (own.right - origin.dx).floor(); x++)
              pixels.getUint32((y * width + x) * 4),
        };

        // The pin repeats what the bubble has from [moved] above the pin line on.
        expect(
          coloursBetween(top: pinTop - moved, bottom: pinTop),
          hasLength(1),
          reason: "a line shows twice",
        );
        expect(
          coloursBetween(top: origin.dy, bottom: origin.dy + 8).length,
          greaterThan(1),
          reason: "the rest of the bubble still scrolls on above the pin",
        );
      });

      testWidgets("keeps pinning a cut message's end once its row is no longer built", (tester) async {
        await _pumpTurns(
          tester,
          messages: _turnsWithPrompt(id: "u4", text: pastedDocument),
        );

        await _scrollRowTo(tester, rowId: "a4-3", top: _topInset - 100);

        expect(find.byKey(const ValueKey("u4")), findsNothing, reason: "the row is no longer built");
        expect(pinOf(tester, "u4")?.view, isA<TranscriptPinEnd>());
      });
    });

    testWidgets("lifts off the rows under it with a halo the pin line does not clip", (tester) async {
      debugDisableShadows = false;
      await _pumpTurns(tester, messages: tallTurns);
      await _scrollRowTo(tester, rowId: "a6-1", top: _topInset - 100);

      final pin = pinOf(tester, "u6") ?? fail("u6 is not pinned");
      expect(pin.elevation, 1);
      // The pins paint from the list's top edge, behind the bar, not from the
      // pin line, so the halo reaches up into the bar's fade.
      expect(tester.getTopLeft(overlay).dy, tester.getTopLeft(find.byKey(_listViewKey)).dy);
      final halo = RRect.fromRectAndRadius(
        pinnedBubble(tester, "u6"),
        const Radius.circular(UserMessageBubble.radius),
      ).inflate(14);
      expect(halo.top, lessThan(pinTop));
      expect(pins(tester), paints..rrect(rrect: halo));
      debugDisableShadows = true;
    });

    testWidgets("keeps the compacted pin's halo to the bubble's width and corners", (tester) async {
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      await _pumpTurns(tester, messages: tallTurns);
      await _scrollRowTo(tester, rowId: "a6-1", top: _topInset - 100);

      final pin = pinOf(tester, "u6") ?? fail("u6 is not pinned");
      expect(pin.elevation, 1);
      final bubble = pinnedBubble(tester, "u6");
      final halo = RRect.fromRectAndRadius(bubble, const Radius.circular(UserMessageBubble.radius)).inflate(14);
      expect(bubble.width, lessThan(pins(tester).size.width / 2), reason: "the fixture's bubble must not fill the row");
      expect(halo.outerRect.width, moreOrLessEquals(bubble.width + 28));
      expect(pins(tester), paints..rrect(rrect: halo));
      expect(pins(tester), _paintsNothingWiderThan(width: halo.outerRect.width, besideTopEdge: false));
    });

    testWidgets("compacts a long prompt to a three-line bubble", (tester) async {
      await _pumpTurns(tester, messages: tallTurns);
      await _scrollRowTo(tester, rowId: "a6-1", top: _topInset - 100);

      final long = pinOf(tester, "u6") ?? fail("u6 is not pinned");
      expect(long.top, pinTop);
      expect(long.height, pins(tester).compactHeight);
      expect(long.height, lessThan(long.fullHeight));
    });

    testWidgets("pins a short prompt whole", (tester) async {
      await _pumpTurns(tester, messages: shortTurns);
      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);

      final short = pinOf(tester, "u8") ?? fail("u8 is not pinned");
      expect(short.height, short.fullHeight);
    });

    /// Expects a 40-line prompt to compact exactly as tall as a prompt of
    /// three short lines, which pins whole, whatever a line measures here.
    Future<void> expectThreeLineCompaction(WidgetTester tester) async {
      await _pumpTurns(
        tester,
        messages: _turnsWithPrompt(id: "u4", text: "A\nB\nC"),
      );
      await _scrollRowTo(tester, rowId: "a4-1", top: _topInset - 100);
      final threeLines = pinOf(tester, "u4") ?? fail("u4 is not pinned");
      expect(threeLines.height, threeLines.fullHeight);

      await _scrollRowTo(tester, rowId: "a3-1", top: _topInset - 100);

      final long = pinOf(tester, "u3") ?? fail("u3 is not pinned");
      expect(long.fullHeight, greaterThan(threeLines.height), reason: "the fixture must compact");
      expect(long.height, moreOrLessEquals(threeLines.height, epsilon: 1));
    }

    testWidgets("compacts to three lines at a narrow width", (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await expectThreeLineCompaction(tester);
    });

    testWidgets("compacts to three lines at a large text scale", (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await expectThreeLineCompaction(tester);
    });

    group("under a pointer", () {
      // The desktop transcript column's narrow and wide measures.
      for (final width in [620.0, 960.0]) {
        testWidgets("lifts off the rows under it with a halo in a $width column", (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 600));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          debugDisableShadows = false;
          addTearDown(() => debugDisableShadows = true);
          await _pumpPointerTurns(tester, messages: tallTurns);
          await _scrollRowTo(tester, rowId: "a6-1", top: _topInset - 100);

          final pin = pinOf(tester, "u6") ?? fail("u6 is not pinned");
          expect(pin.elevation, 1);
          final halo = RRect.fromRectAndRadius(
            pinnedBubble(tester, "u6"),
            const Radius.circular(UserMessageBubble.radius),
          ).inflate(14);
          // The rows fade out at the top edge, and the halo, hugging the
          // bubble, lifts it off them.
          expect(
            pins(tester),
            paints
              ..rect(rect: Rect.fromLTWH(0, 0, width, 10))
              ..rrect(rrect: halo),
          );
          expect(pins(tester), _paintsNothingWiderThan(width: halo.outerRect.width, besideTopEdge: true));
        });

        testWidgets("compacts a prompt with an image to three lines in a $width column", (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 600));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await _pumpPointerTurns(
            tester,
            messages: [
              for (final message in _turnsWithPrompt(id: "u4", text: "A\nB\nC"))
                if (message.info.id == "u3") _imagePrompt(messageId: "u3", text: "See the screenshot") else message,
            ],
          );
          await _scrollRowTo(tester, rowId: "a4-1", top: _topInset - 100);
          final threeLines = pinOf(tester, "u4") ?? fail("u4 is not pinned");
          expect(threeLines.height, threeLines.fullHeight);

          await _scrollRowTo(tester, rowId: "a3-1", top: _topInset - 100);

          final image = pinOf(tester, "u3") ?? fail("u3 is not pinned");
          expect(image.fullHeight, greaterThan(threeLines.height), reason: "the fixture must compact");
          expect(image.height, moreOrLessEquals(threeLines.height, epsilon: 1));
        });
      }
    });

    testWidgets("pins nothing over the messages before the first prompt", (tester) async {
      await _pumpTurns(
        tester,
        messages: [
          _automatedMessage(
            messageId: "setup",
            text: List.generate(40, (index) => "Automation paragraph $index").join("\n\n"),
            sender: MessageSender.system,
          ),
          ...shortTurns,
        ],
      );

      await _scrollRowTo(tester, rowId: "setup", top: _topInset - 300);

      expect(pins(tester).stickyLayout.pinned, isEmpty);
    });

    testWidgets("renders the prompt as its own bubble does", (tester) async {
      await _pumpTurns(
        tester,
        messages: _turnsWithPrompt(id: "u4", text: _markdownPrompt),
      );

      await _scrollRowTo(tester, rowId: "a4-1", top: _topInset - 100);

      expect(pinOf(tester, "u4"), isNotNull);
      expect(find.descendant(of: copyOf("u4"), matching: find.byType(Table)), findsOneWidget);
      expect(find.descendant(of: copyOf("u4"), matching: find.byType(CodeBlock)), findsOneWidget);
      expect(find.descendant(of: copyOf("u4"), matching: find.textContaining("**", findRichText: true)), findsNothing);
    });

    testWidgets("builds only the end of a pasted document", (tester) async {
      await _pumpTurns(
        tester,
        messages: _turnsWithPrompt(
          id: "u4",
          text: _multilineText(label: "Pasted", lines: 2000),
        ),
      );

      await _scrollRowTo(tester, rowId: "a4-1", top: _topInset - 100);

      final built = tester
          .renderObject<RenderParagraph>(find.descendant(of: copyOf("u4"), matching: find.byType(RichText)).first)
          .text
          .toPlainText();
      expect(built, endsWith("Pasted line 1998\nPasted line 1999"));
      expect(built, matches(RegExp(r"^Pasted line \d+\n")), reason: "the cut starts at a line");
      expect(built, isNot(contains("Pasted line 500\n")));
    });

    testWidgets("pins a fence left open by the cut as a code block, not backticks", (tester) async {
      await _pumpTurns(
        tester,
        messages: _turnsWithPrompt(
          id: "u4",
          text: "```dart\n${_multilineText(label: "// pasted", lines: 1000)}\n```",
        ),
      );

      await _scrollRowTo(tester, rowId: "a4-1", top: _topInset - 100);

      expect(find.descendant(of: copyOf("u4"), matching: find.byType(CodeBlock)), findsOneWidget);
      expect(find.descendant(of: copyOf("u4"), matching: find.textContaining("```", findRichText: true)), findsNothing);
    });

    testWidgets("reopens no fence the other marker only seemed to open", (tester) async {
      await _pumpTurns(
        tester,
        messages: _turnsWithPrompt(
          id: "u4",
          // The tildes are code inside the backtick fence, which then closes.
          text: "```\n~~~\n```\n\n${_multilineText(label: "Pasted", lines: 1000)}",
        ),
      );

      await _scrollRowTo(tester, rowId: "a4-1", top: _topInset - 100);

      expect(pinOf(tester, "u4"), isNotNull);
      expect(find.descendant(of: copyOf("u4"), matching: find.byType(CodeBlock)), findsNothing);
    });

    testWidgets("keeps the end of a long last line rather than an empty copy", (tester) async {
      await _pumpTurns(
        tester,
        messages: _turnsWithPrompt(id: "u4", text: "Intro\n${"word " * 4000}\nEnd"),
      );

      await _scrollRowTo(tester, rowId: "a4-1", top: _topInset - 100);

      final built = tester
          .renderObject<RenderParagraph>(find.descendant(of: copyOf("u4"), matching: find.byType(RichText)).first)
          .text
          .toPlainText();
      expect(built.length, greaterThan(5000), reason: "the copy keeps most of the budget");
      expect(built, contains("word word"));
    });

    testWidgets("a pinned code block asks for no older page", (tester) async {
      var requested = 0;
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: _turnsWithPrompt(id: "u4", text: _fencedPrompt),
          initialStreamingText: const {},
          topInset: _topInset,
          onLoadOlderMessages: () async => requested++,
        ),
      );
      await tester.pumpAndSettle();

      await _scrollRowTo(tester, rowId: "a4-1", top: _topInset - 100);

      // The pins are the list's sibling, so a scroll view in a copy would
      // report its metrics at depth 0 and the list would read them as its own.
      expect(pinOf(tester, "u4"), isNotNull);
      expect(requested, 0, reason: "the pinned prompt must not page history the reader never asked for");
    });

    testWidgets("labels the pinned bubble with the prompt's words, not its Markdown", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpTurns(
        tester,
        messages: _turnsWithPrompt(id: "u4", text: _decoratedPrompt),
      );

      await _scrollRowTo(tester, rowId: "a4-1", top: _topInset - 100);

      // The copy is hidden from semantics, so this label is all a screen
      // reader gets; it must not read out markers, backticks and URLs.
      expect(
        tester.getSemantics(copyOf("u4")),
        isSemantics(
          label: "Fix bold and code in the spec",
          hint: "Jump to this prompt",
          isButton: true,
          hasTapAction: true,
        ),
      );

      semantics.dispose();
    });

    testWidgets("reads a pinned list, table and struck word as the row lays them out", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpTurns(
        tester,
        messages: _turnsWithPrompt(
          id: "u4",
          text: "- Fix login\n- Fix signup\n\n| col |\n| --- |\n| cell |\n\n~~dropped~~",
        ),
      );

      await _scrollRowTo(tester, rowId: "a4-1", top: _topInset - 100);

      // Each item, cell and paragraph has a line of its own in the row, so none
      // of them may run into the next word. And the label is read with the same
      // extensions the row is rendered with, or a table would be spoken as its
      // pipes and a struck word as its tildes.
      expect(
        tester.getSemantics(copyOf("u4")),
        isSemantics(label: "Fix login\nFix signup\ncol\ncell\ndropped", isButton: true),
      );

      semantics.dispose();
    });

    /// Pins a prompt that renders as a single image and checks that a screen
    /// reader hears [words], never the image's source.
    Future<void> expectPinnedImageNamed(WidgetTester tester, {required String prompt, required String words}) async {
      final semantics = tester.ensureSemantics();
      await _pumpTurns(
        tester,
        messages: _turnsWithPrompt(id: "u4", text: prompt),
      );

      await _scrollRowTo(tester, rowId: "a4-1", top: _topInset - 100);

      expect(
        tester.getSemantics(copyOf("u4")),
        isSemantics(label: words, hint: "Jump to this prompt", isButton: true, hasTapAction: true),
      );
      // A prompt can name any host, so pinning it must not contact that host.
      expect(find.descendant(of: copyOf("u4"), matching: find.byType(MarkdownMessageImage)), findsNothing);

      semantics.dispose();
    }

    testWidgets("reads an image-only prompt out as its alt text", (tester) async {
      await expectPinnedImageNamed(tester, prompt: "![diagram](https://example.com/diagram.png)", words: "diagram");
    });

    testWidgets("reads an image-only prompt with no alt text out as the row names it", (tester) async {
      await expectPinnedImageNamed(tester, prompt: "![](https://example.com/diagram.png)", words: "Open image");
    });

    testWidgets("a tap on the bubble glides back to its prompt, which the pin grows into", (tester) async {
      await _pumpTurns(tester, messages: shortTurns);
      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);
      final moves = _recordMoves(tester);

      await tester.tapAt(pinnedBubble(tester, "u8").center);
      await tester.pumpAndSettle(const Duration(milliseconds: 16));

      expect(moves.length, greaterThan(5), reason: "a glide, not a jump");
      for (final (index, pixels) in moves.indexed.skip(1)) {
        expect(pixels, greaterThanOrEqualTo(moves[index - 1]), reason: "the glide never turns back");
      }
      expect(ownBubble(tester, "u8").top, moreOrLessEquals(pinTop, epsilon: 0.5));
      final pin = pinOf(tester, "u8") ?? fail("u8 is not pinned");
      expect(pin.height, pin.fullHeight, reason: "the pin has grown back into its bubble");
      expect(find.byKey(_jumpToLatestKey), findsOneWidget);
    });

    testWidgets("a tap under reduced motion jumps back to its prompt", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await _pumpTurns(tester, messages: shortTurns);
      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);
      final moves = _recordMoves(tester);

      await tester.tapAt(pinnedBubble(tester, "u8").center);
      await tester.pumpAndSettle();

      expect(moves.length, lessThanOrEqualTo(2), reason: "a jump, not a glide");
      expect(ownBubble(tester, "u8").top, moreOrLessEquals(pinTop, epsilon: 0.5));
    });

    testWidgets("a mouse held on the bubble past a long-press still glides back on release", (tester) async {
      await _pumpTurns(tester, messages: shortTurns);
      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);

      final mouse = await tester.startGesture(pinnedBubble(tester, "u8").center, kind: PointerDeviceKind.mouse);
      await tester.pump(PregoContextMenu.longPressDuration + const Duration(milliseconds: 200));
      await mouse.up();
      await tester.pumpAndSettle(const Duration(milliseconds: 16));

      expect(ownBubble(tester, "u8").top, moreOrLessEquals(pinTop, epsilon: 0.5));
      final pin = pinOf(tester, "u8") ?? fail("u8 is not pinned");
      expect(pin.height, pin.fullHeight, reason: "the pin has grown back into its bubble");
    });

    // Answers whose lines run across the row, so their words lie under the
    // pin's halo and beyond it.
    final wideTurns = [
      for (var turn = 0; turn < 20; turn++) ...[
        _message(messageId: "u$turn", role: "user", text: "Prompt $turn"),
        _message(
          messageId: "a$turn-0",
          role: "assistant",
          text: List.generate(12, (index) => "Answer $turn, paragraph $index, ${"wide " * 40}").join("\n\n"),
        ),
      ],
    ];

    // Answers of nothing but links, so one lies under the pin's halo and
    // others beyond it.
    final linkedTurns = [
      for (var turn = 0; turn < 20; turn++) ...[
        _message(messageId: "u$turn", role: "user", text: "Prompt $turn"),
        _message(
          messageId: "a$turn-0",
          role: "assistant",
          text: List.generate(
            12,
            (paragraph) =>
                [for (var link = 0; link < 30; link++) "[w](https://example.com/$turn/$paragraph/$link)"].join(" "),
          ).join("\n\n"),
        ),
      ],
    ];

    /// A point on [bubble]'s halo, beside it, over a reply's words.
    Offset onHalo(WidgetTester tester, Rect bubble) {
      final point = Offset(bubble.left - 7, bubble.center.dy);
      expect(
        tester.hitTestOnBinding(point).path.any((entry) => entry.target is RenderParagraph),
        isTrue,
        reason: "a reply's words must lie under the halo",
      );
      return point;
    }

    testWidgets("a tap on the halo beside the bubble never reaches the link under it", (tester) async {
      final opened = <Uri>[];
      await tester.pumpWidget(
        _presentedOpening(
          createPendingPageCubit: _unusedPage,
          openExternalLink: ({required url, required mode}) async {
            opened.add(url);
            return true;
          },
          child: _SessionDetailMessageListHarness(
            initialMessages: linkedTurns,
            initialStreamingText: const {},
            topInset: _topInset,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);
      final offset = _position(tester).pixels;
      final bubble = pinnedBubble(tester, "u8");
      final halo = Rect.fromLTRB(bubble.left - 13, bubble.top + 2, bubble.left - 1, bubble.bottom - 2);
      final links = [
        for (final element in find.byType(ChatLink).evaluate()) tester.getRect(find.byWidget(element.widget)),
      ];
      final onHalo = links.map(halo.intersect).where((rect) => rect.width > 2 && rect.height > 2).firstOrNull;
      final beyond = links.where((rect) => rect.right < bubble.left - 30 && rect.top > bubble.bottom + 30).firstOrNull;
      if (onHalo == null || beyond == null) fail("the fixture must put links under the halo and beyond it");

      await tester.tapAt(onHalo.center);
      await tester.pumpAndSettle();

      expect(opened, isEmpty, reason: "the halo hides the link under it");
      expect(_position(tester).pixels, offset);
      expect(pinOf(tester, "u8"), isNotNull);

      await tester.tapAt(beyond.center);
      await tester.pumpAndSettle();
      expect(opened, hasLength(1), reason: "a link clear of the halo still opens");
    });

    testWidgets("a long-press or a right-click on the halo never opens the hidden reply's menu", (tester) async {
      await _pumpTurns(tester, messages: wideTurns);
      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);
      final beside = onHalo(tester, pinnedBubble(tester, "u8"));

      await tester.longPressAt(beside);
      await tester.pumpAndSettle();
      expect(find.text("Copy"), findsNothing);

      await tester.tapAt(beside, buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      expect(find.text("Copy"), findsNothing);
      expect(pinOf(tester, "u8"), isNotNull);
    });

    testWidgets("a long-press on a reply beyond the halo opens its menu", (tester) async {
      await _pumpTurns(tester, messages: wideTurns);
      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);
      final bubble = pinnedBubble(tester, "u8");
      final beyond = Offset(bubble.left - 40, bubble.center.dy);
      expect(
        tester.hitTestOnBinding(beyond).path.any((entry) => entry.target is RenderParagraph),
        isTrue,
        reason: "a reply's words must show beside the halo",
      );

      await tester.longPressAt(beyond);
      await tester.pumpAndSettle();
      expect(find.text("Copy"), findsOne);
    });

    testWidgets("a drag that starts on the halo still scrolls the rows beneath", (tester) async {
      await _pumpTurns(tester, messages: wideTurns);
      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);
      final offset = _position(tester).pixels;

      await tester.dragFrom(onHalo(tester, pinnedBubble(tester, "u8")), const Offset(0, -120));
      await tester.pumpAndSettle();

      expect(_position(tester).pixels, isNot(moreOrLessEquals(offset, epsilon: 1)));
    });

    testWidgets("the halo leaves the scrollbar's track to the rows, unpainted", (tester) async {
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: wideTurns,
          initialStreamingText: const {},
          topInset: _topInset,
          scrollBehavior: const PregoDesktopScrollBehavior(),
        ),
      );
      await tester.pumpAndSettle();
      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);
      final pin = pinOf(tester, "u8") ?? fail("u8 is not pinned");
      expect(pin.elevation, 1);
      final bubble = pinnedBubble(tester, "u8");
      final width = pins(tester).size.width;
      expect(bubble.right + 14, greaterThan(width - 12), reason: "the halo must reach into the track");

      final inTrack = tester.hitTestOnBinding(Offset(width - 6, bubble.center.dy)).path;
      expect(inTrack.any((entry) => entry.target is RenderTranscriptStickyPrompts), isFalse);
      final list = tester.renderObject(find.byKey(_listViewKey));
      expect(inTrack.any((entry) => entry.target == list), isTrue, reason: "the rows take the press");
      final onHalo = tester.hitTestOnBinding(Offset(bubble.right + 1, bubble.center.dy)).path;
      expect(onHalo.any((entry) => entry.target is RenderTranscriptStickyPrompts), isTrue);
      // The halo paints short of the track too, so the thumb shows over it.
      expect(
        pins(tester),
        paints
          ..something(
            (method, arguments) => switch ((method, arguments.firstOrNull)) {
              (#clipRect, final Rect clip) => clip.left == 0 && clip.right == width - 12,
              _ => false,
            },
          )
          ..rrect(rrect: RRect.fromRectAndRadius(bubble, const Radius.circular(UserMessageBubble.radius)).inflate(14)),
      );
    });

    /// Whether the pins claim a press at [point].
    bool claims(WidgetTester tester, Offset point) =>
        tester.hitTestOnBinding(point).path.any((entry) => entry.target is RenderTranscriptStickyPrompts);

    /// Pins u8 with its halo at [elevation]: its bubble's top on the pin line,
    /// where the pin takes over with no rows under it yet, then scrolled on
    /// over the 28 px its halo grows in. The list grows upwards from its
    /// newest row.
    Future<TranscriptPinnedPrompt> pinAtElevation(WidgetTester tester, {required double elevation}) async {
      await _pumpTurns(tester, messages: wideTurns);
      await _scrollRowTo(tester, rowId: "u8", top: _topInset);
      final position = _position(tester);
      position.jumpTo(position.pixels + pinTop - ownBubble(tester, "u8").top - elevation * 28);
      await tester.pumpAndSettle();
      final pin = pinOf(tester, "u8") ?? fail("u8 is not pinned");
      expect(pin.elevation, moreOrLessEquals(elevation));
      return pin;
    }

    testWidgets("a pin with no halo claims no press beside its bubble", (tester) async {
      await pinAtElevation(tester, elevation: 0);
      final bubble = pinnedBubble(tester, "u8");

      for (final point in [Offset(bubble.center.dx, bubble.bottom + 8), Offset(bubble.left - 8, bubble.center.dy)]) {
        expect(claims(tester, point), isFalse, reason: "at $point");
      }
      expect(claims(tester, bubble.center), isTrue);
    });

    testWidgets("a faint halo claims its whole solid spread, and its blur none", (tester) async {
      await pinAtElevation(tester, elevation: 0.5);
      final bubble = pinnedBubble(tester, "u8");

      expect(claims(tester, Offset(bubble.left - 10, bubble.center.dy)), isTrue);
      expect(claims(tester, Offset(bubble.center.dx, bubble.bottom + 10)), isTrue);
      expect(claims(tester, Offset(bubble.left - 20, bubble.center.dy)), isFalse);
      expect(claims(tester, Offset(bubble.center.dx, bubble.bottom + 20)), isFalse);
    });

    testWidgets("the halo claims presses within its rounded corners only", (tester) async {
      await _pumpTurns(tester, messages: wideTurns);
      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);
      expect(pinOf(tester, "u8")?.elevation, 1);
      final bubble = pinnedBubble(tester, "u8");

      // Inside the halo's square box, outside its rounded corner.
      expect(claims(tester, Offset(bubble.left - 12, bubble.bottom + 12)), isFalse);
      // On its straight edges, the whole spread.
      expect(claims(tester, Offset(bubble.left - 12, bubble.center.dy)), isTrue);
      expect(claims(tester, Offset(bubble.center.dx, bubble.bottom + 12)), isTrue);
    });

    testWidgets("a tap on the front pin's halo never reaches the pin it covers", (tester) async {
      // u8 just past the pin line, so its faint halo reaches up over the end
      // of u7's pin, pushed out the gap above it.
      await pinAtElevation(tester, elevation: 0.05);
      final offset = _position(tester).pixels;
      final front = pinnedBubble(tester, "u8");
      final behind = pinnedBubble(tester, "u7");
      final covered = behind.intersect(front.inflate(14));
      expect(covered.height, greaterThan(2), reason: "u8's halo must cover the end of u7's pin");

      await tester.tapAt(Offset(covered.center.dx, covered.top + 1));
      await tester.pumpAndSettle();

      expect(_position(tester).pixels, offset, reason: "the press glides to neither pin");
      expect(pinOf(tester, "u7"), isNotNull);
      expect(pinOf(tester, "u8"), isNotNull);
    });

    testWidgets("a drag that starts on the pin still scrolls the rows beneath", (tester) async {
      await _pumpTurns(tester, messages: shortTurns);
      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);
      final offset = _position(tester).pixels;

      await tester.dragFrom(pinnedBubble(tester, "u8").center, const Offset(0, -120));
      await tester.pumpAndSettle();

      expect(_position(tester).pixels, isNot(moreOrLessEquals(offset, epsilon: 1)));
    });

    testWidgets("while pinned is a labelled button that glides to its unbuilt prompt", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpTurns(tester, messages: tallTurns);
      await _scrollRowTo(tester, rowId: "a6-1", top: _topInset - 100);
      expect(find.byKey(const ValueKey("u6"), skipOffstage: false), findsNothing);

      final node = tester.getSemantics(copyOf("u6"));
      expect(
        node,
        isSemantics(
          label: _multilineText(label: "Prompt 6", lines: 40),
          hint: "Jump to this prompt",
          isButton: true,
          hasTapAction: true,
        ),
      );
      node.owner?.performAction(node.id, SemanticsAction.tap);
      await tester.pumpAndSettle();

      expect(ownBubble(tester, "u6").top, moreOrLessEquals(pinTop, epsilon: 0.5));
      semantics.dispose();
    });

    group("of a command the user ran", () {
      const name = "fixture-greeter";
      const title = "You ran /$name";

      /// Shows [mixedTurns] with u5 a skill run with [arguments], as a phone or,
      /// under a pointer, a desktop window shows it.
      Future<void> pumpCard(WidgetTester tester, {required bool desktop, required String? arguments}) async {
        await tester.binding.setSurfaceSize(desktop ? const Size(1280, 800) : const Size(390, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final shapes = PromptTurnShapes(
          messages: {
            "u5": InvocationPromptTurnShape(name: name, source: CommandSource.skill, arguments: arguments),
          },
        );
        // A message of its own, as the bridge sends the run's text with it.
        final messages = [
          for (final message in mixedTurns)
            message.info.id == "u5"
                ? _message(messageId: "u5", role: "user", text: "/$name ${arguments ?? ""}")
                : message,
        ];
        if (desktop) {
          await _pumpPointerTurns(tester, messages: messages, promptTurnShapes: shapes);
        } else {
          await _pumpTurns(tester, messages: messages, promptTurnShapes: shapes);
        }
      }

      Finder cardCopyOf(String openerId) => find.descendant(
        of: find.descendant(of: overlay, matching: find.byKey(ValueKey((pinnedPrompt: openerId)))),
        matching: find.byType(InvocationCardContent),
      );

      Finder ownCardOf(String openerId) =>
          find.descendant(of: slotOf(openerId), matching: find.byType(InvocationCardContent));

      for (final desktop in [false, true]) {
        final width = desktop ? "desktop" : "phone";

        testWidgets("takes over from its card exactly where the two coincide, at the leading edge ($width)", (
          tester,
        ) async {
          await pumpCard(tester, desktop: desktop, arguments: "Say hello to the fixture\nThen stop.");
          await _scrollRowTo(tester, rowId: "u5", top: pinTop - PregoSpacing.xs + 1);
          expect(pinOf(tester, "u5"), isNull);

          await _scrollRowTo(tester, rowId: "u5", top: pinTop - PregoSpacing.xs);

          final pin = pinOf(tester, "u5") ?? fail("u5 is not pinned");
          expect(tester.renderObject<RenderTranscriptPromptSlot>(slotOf("u5")).hidden, isTrue);
          expect(find.descendant(of: cardCopyOf("u5"), matching: find.text(title)), findsOneWidget);
          final own = tester.getRect(ownCardOf("u5"));
          final copy = tester.getRect(cardCopyOf("u5"));
          // The same content, laid out at the same width, on the same spot.
          expect(copy.topLeft, offsetMoreOrLessEquals(own.topLeft, epsilon: 0.01));
          expect(copy.width, moreOrLessEquals(own.width, epsilon: 0.01));
          expect(copy.height, moreOrLessEquals(own.height, epsilon: 0.01));
          final ownSurface = own.inflate(InvocationCard.inset);
          expect(ownSurface.left, moreOrLessEquals(UserMessageBubble.margin.left, epsilon: 0.01));
          expect(pin.top, moreOrLessEquals(ownSurface.top, epsilon: 0.01));
          expect(pin.height, moreOrLessEquals(ownSurface.height, epsilon: 0.01));
          expect(pin.view, const TranscriptPinStart());
          final surface = RRect.fromRectAndRadius(ownSurface, const Radius.circular(InvocationCard.radius));
          final fill = InvocationCard.fill(prego: tester.element(overlay).prego);
          expect(
            pins(tester),
            paints..something(
              (method, arguments) => switch (arguments) {
                [final RRect shape, final Paint paint] when method == #drawRRect =>
                  _rectsMatch(shape.outerRect, surface.outerRect) &&
                      shape.tlRadius == surface.tlRadius &&
                      paint.color.toARGB32() == fill.toARGB32(),
                _ => false,
              },
            ),
            reason: "the card's own fill and shape",
          );
        });

        testWidgets("compacts to its whole header and two lines of its arguments ($width)", (tester) async {
          await pumpCard(
            tester,
            desktop: desktop,
            arguments: [for (var line = 0; line < 12; line++) "Argument line $line"].join("\n\n"),
          );
          // The answer under the pin, the next prompt far below.
          await _scrollRowTo(tester, rowId: "a5-0", top: pinTop);

          final pin = pinOf(tester, "u5") ?? fail("u5 is not pinned");
          final pins = tester.renderObject<RenderTranscriptStickyPrompts>(overlay);
          final line = (pins.compactHeight - UserMessageBubble.padding * 2) / 3;
          final copy = tester.getRect(cardCopyOf("u5"));
          final titleRect = tester.getRect(find.descendant(of: cardCopyOf("u5"), matching: find.text(title)));
          // From the tag's top to the title's bottom.
          final header = titleRect.bottom - copy.top;
          expect(pin.top, pinTop);
          expect(pin.height, lessThan(pin.fullHeight));
          expect(
            pin.height,
            moreOrLessEquals(
              InvocationCard.inset * 2 + header + InvocationCardContent.bodyGap + line * 2,
              epsilon: 0.01,
            ),
          );
          expect(
            titleRect.bottom,
            lessThan(pin.top + pin.height - InvocationCard.inset),
            reason: "the header shows whole",
          );
        });
      }

      testWidgets("keeps a tall card's header: it takes over from the card's end, then turns to its start", (
        tester,
      ) async {
        await pumpCard(
          tester,
          desktop: false,
          arguments: [for (var line = 0; line < 40; line++) "Argument line $line"].join("\n\n"),
        );
        await _scrollRowTo(tester, rowId: "a5-0", top: pinTop);

        final pinned = pinOf(tester, "u5") ?? fail("u5 is not pinned");
        expect(pinned.fullHeight, greaterThan(transcriptStickyMaxStartHeight));
        expect(pinned.view, const TranscriptPinEnd(fade: 1));
        expect(
          tester.getRect(cardCopyOf("u5")).top,
          moreOrLessEquals(pinned.top + InvocationCard.inset, epsilon: 0.01),
          reason: "the pin shows the card's start",
        );
        final titleRect = tester.getRect(find.descendant(of: cardCopyOf("u5"), matching: find.text(title)));
        expect(titleRect.bottom, lessThan(pinned.top + pinned.height - InvocationCard.inset));

        // Back to where the pin first takes over, from the card's end.
        final position = _position(tester);
        final own = tester.getRect(ownCardOf("u5")).inflate(InvocationCard.inset);
        position.jumpTo(position.pixels + pinTop + pinned.height - own.bottom);
        await tester.pumpAndSettle();

        final takeover = pinOf(tester, "u5") ?? fail("u5 is not pinned");
        expect(takeover.view, const TranscriptPinEnd(fade: 0));
        final ownNow = tester.getRect(ownCardOf("u5"));
        final copyNow = tester.getRect(cardCopyOf("u5"));
        expect(copyNow.topLeft, offsetMoreOrLessEquals(ownNow.topLeft, epsilon: 0.01), reason: "nothing jumps");
        expect(copyNow.bottom, moreOrLessEquals(ownNow.bottom, epsilon: 0.01));

        // On its way from the end to the start, no line shows sliced through
        // at the card's top.
        final start = position.pixels;
        for (var moved = 7; moved < 14; moved++) {
          position.jumpTo(start - moved);
          await tester.pump();
          final pin = pinOf(tester, "u5") ?? fail("u5 is not pinned");
          final (:width, :pixels) =
              await tester.runAsync(() async {
                final image = await captureImage(tester.element(overlay));
                final data = await image.toByteData();
                final result = (width: image.width, pixels: data ?? fail("no pixels"));
                image.dispose();
                return result;
              }) ??
              fail("not captured");
          final copy = tester.getRect(cardCopyOf("u5")).shift(-tester.getTopLeft(overlay));
          expect(
            {
              // Inside the border, down to where the words begin.
              for (var y = (pin.top + 2).ceil(); y < (pin.top + InvocationCard.inset).floor(); y++)
                for (var x = copy.left.ceil(); x < copy.right.floor(); x++) pixels.getUint32((y * width + x) * 4),
            },
            hasLength(1),
            reason: "a sliced line shows $moved px into the change",
          );
        }
      });

      testWidgets("pins a bare command whole, with no room kept for arguments", (tester) async {
        await pumpCard(tester, desktop: false, arguments: null);
        await _scrollRowTo(tester, rowId: "a5-1", top: _topInset - 100);

        final pin = pinOf(tester, "u5") ?? fail("u5 is not pinned");
        expect(pin.height, pin.fullHeight);
        expect(
          pin.height,
          moreOrLessEquals(tester.getSize(cardCopyOf("u5")).height + InvocationCard.inset * 2, epsilon: 0.01),
        );
      });

      testWidgets("names the run to a screen reader, and jumps to its card", (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpCard(tester, desktop: false, arguments: "Say hello");
        await _scrollRowTo(tester, rowId: "a5-1", top: _topInset - 100);

        expect(
          tester.getSemantics(cardCopyOf("u5")),
          isSemantics(
            label: "You ran skill $name\nSay hello",
            hint: "Jump to this prompt",
            isButton: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      });

      testWidgets("pins an unloaded run as its card", (tester) async {
        await tester.pumpWidget(
          _SessionDetailMessageListHarness(
            initialMessages: shortTurns.skip(1).toList(),
            initialStreamingText: const {},
            topInset: _topInset,
            onLoadOlderMessages: () async {},
            initialPromptIndex: const [
              SessionPromptIndexEntry.opener(
                invocation: CommandInvocation(name: name, source: CommandSource.mcp, arguments: "Say hello"),
                messageId: "u0",
                seq: 0,
                number: 1,
                createdAt: null,
                preview: "/$name Say hello",
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await _scrollRowTo(tester, rowId: "a0-0", top: _topInset - 100);

        expect(pinOf(tester, "u0"), isNotNull);
        final preview = find.descendant(
          of: find.descendant(of: overlay, matching: find.byKey(const ValueKey((unloadedPrompt: "u0")))),
          matching: find.byType(InvocationCardContent),
        );
        expect(find.descendant(of: preview, matching: find.text(title)), findsOneWidget);
        expect(find.descendant(of: preview, matching: find.byIcon(TablerRegular.plug_connected)), findsOneWidget);
        expect(tester.getRect(preview).left, UserMessageBubble.margin.left + InvocationCard.inset);
      });
    });

    group("of an unloaded turn", () {
      // The loaded range starts inside the first turn; only the prompt index
      // knows the prompt that opened it.
      final partialTurns = shortTurns.skip(1).toList();
      final promptIndex = [
        for (var turn = 0; turn < 20; turn++)
          SessionPromptIndexEntry.opener(
            invocation: null,
            messageId: "u$turn",
            seq: turn * 2,
            number: turn + 1,
            createdAt: null,
            preview: "Preview u$turn",
          ),
      ];

      Future<_SessionDetailMessageListHarnessState> pumpPartial(
        WidgetTester tester, {
        required List<SessionPromptIndexEntry>? index,
        SessionPromptBefore? promptBefore,
        Future<LoadThroughOutcome> Function({required String messageId, required int seq})? onLoadThrough,
      }) async {
        await tester.pumpWidget(
          _SessionDetailMessageListHarness(
            initialMessages: partialTurns,
            initialStreamingText: const {},
            topInset: _topInset,
            onLoadOlderMessages: () async {},
            initialPromptIndex: index,
            promptBefore: promptBefore,
            onLoadThrough: onLoadThrough,
          ),
        );
        await tester.pumpAndSettle();
        await _scrollRowTo(tester, rowId: "a0-0", top: _topInset - 100);
        return tester.state(find.byType(_SessionDetailMessageListHarness));
      }

      Finder previewOf(String openerId) => find.descendant(
        of: find.descendant(of: overlay, matching: find.byKey(ValueKey((unloadedPrompt: openerId)))),
        matching: find.byType(UserMessageBubbleContent),
      );

      testWidgets("pins the prompt's preview above the turn it opened", (tester) async {
        await pumpPartial(tester, index: promptIndex);

        expect(pinOf(tester, "u0"), isNotNull);
        expect(
          find.descendant(of: previewOf("u0"), matching: find.textContaining("Preview u0", findRichText: true)),
          findsOneWidget,
        );
        expect(pins(tester).fade.value, 1, reason: "a pin there from the start shows at once");
      });

      testWidgets("pins the prompt sent with the page, without any index", (tester) async {
        await pumpPartial(
          tester,
          index: null,
          promptBefore: const SessionPromptBefore.prompt(
            messageId: "u0",
            seq: 0,
            number: 1,
            createdAt: null,
            preview: "Plan the bakery menu",
            invocation: null,
          ),
        );

        expect(pinOf(tester, "u0"), isNotNull);
        expect(
          find.descendant(
            of: previewOf("u0"),
            matching: find.textContaining("Plan the bakery menu", findRichText: true),
          ),
          findsOneWidget,
        );
        expect(pins(tester).fade.value, 1, reason: "a pin there from the start shows at once");
      });

      testWidgets("fades in as the index arrives, and stays while a refresh fetches it again", (tester) async {
        final harness = await pumpPartial(tester, index: null);
        expect(pins(tester).stickyLayout.pinned, isEmpty);

        harness.setPromptIndex(promptIndex);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(pinOf(tester, "u0"), isNotNull);
        expect(pins(tester).fadingOpenerId, "u0");
        expect(pins(tester).fade.value, allOf(greaterThan(0), lessThan(1)));

        harness.setPromptIndex(null);
        await tester.pumpAndSettle();
        expect(pinOf(tester, "u0"), isNotNull);
      });

      testWidgets("a tap loads through the prompt, crossfades the pin into it and glides back to it", (tester) async {
        final load = Completer<LoadThroughOutcome>();
        final calls = <(String, int)>[];
        final harness = await pumpPartial(
          tester,
          index: promptIndex,
          onLoadThrough: ({required messageId, required seq}) {
            calls.add((messageId, seq));
            return load.future;
          },
        );

        await tester.tapAt(tester.getCenter(previewOf("u0")));
        double spinnerOpacity() => tester
            .widget<AnimatedOpacity>(
              find.ancestor(of: find.byType(PregoActivityIndicator), matching: find.byType(AnimatedOpacity)),
            )
            .opacity;
        await tester.pump(const Duration(milliseconds: 100));
        expect(spinnerOpacity(), 0, reason: "a quick load flashes no spinner");
        await tester.pump(const Duration(milliseconds: 100));
        expect(spinnerOpacity(), 1);
        expect(calls, [("u0", 0)]);

        harness.prependOlderMessages(older: [shortTurns.first], hasOlderMessages: false);
        load.complete(const LoadThroughLoaded());
        await tester.pump();
        expect(pins(tester).hasLeavingCopy, isTrue, reason: "the preview crossfades into the loaded prompt");
        // Pinned every frame of the crossfade, never blinking out as its row builds.
        while (pins(tester).fade.value < 1) {
          expect(pinOf(tester, "u0"), isNotNull, reason: "at ${pins(tester).fade.value}");
          await tester.pump(const Duration(milliseconds: 16));
        }

        await tester.pumpAndSettle();
        expect(previewOf("u0"), findsNothing);
        expect(find.byType(PregoActivityIndicator), findsNothing);
        expect(ownBubble(tester, "u0").top, moreOrLessEquals(pinTop, epsilon: 0.5));
      });

      testWidgets("while reading history pins from the index as it stood, not a prompt sent since", (tester) async {
        await tester.pumpWidget(
          _SessionDetailMessageListHarness(
            initialMessages: [
              _message(
                messageId: "a0-0",
                role: "assistant",
                text: List.generate(60, (index) => "Answer 0.0, paragraph $index").join("\n\n"),
              ),
            ],
            initialStreamingText: const {},
            topInset: _topInset,
            onLoadOlderMessages: () async {},
            initialPromptIndex: promptIndex.take(1).toList(),
          ),
        );
        await tester.pumpAndSettle();
        await _detachViewport(tester);
        expect(pinOf(tester, "u0"), isNotNull);

        tester
            .state<_SessionDetailMessageListHarnessState>(find.byType(_SessionDetailMessageListHarness))
            .setPromptIndex(promptIndex.take(2).toList());
        await tester.pumpAndSettle();

        expect(pinOf(tester, "u0"), isNotNull);
        expect(pinOf(tester, "u1"), isNull);
      });

      testWidgets("a load that fails says why and keeps the pin", (tester) async {
        await pumpPartial(
          tester,
          index: promptIndex,
          onLoadThrough: ({required messageId, required seq}) async => const LoadThroughFailed(),
        );

        await tester.tapAt(tester.getCenter(previewOf("u0")));
        await tester.pump();
        await tester.pump();

        expect(find.text("Couldn't open this prompt. Check your connection and try again."), findsOneWidget);
        expect(pinOf(tester, "u0"), isNotNull);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
      });
    });

    group("while rows move in the frame its copies change", () {
      /// Rests 2000 px up from the latest edge, then drags on up far enough to
      /// build new rows, whose copies join the pins next frame.
      Future<TestGesture> dragUpThroughRows(WidgetTester tester) async {
        final position = _position(tester);
        for (var step = 0; step < 4; step++) {
          position.jumpTo(position.pixels + 500);
          await tester.pump();
        }
        await tester.pumpAndSettle();
        final gesture = await tester.startGesture(tester.getCenter(find.byKey(_listViewKey)));
        await gesture.moveBy(const Offset(0, 100));
        await tester.pump();
        await gesture.moveBy(const Offset(0, 500));
        await tester.pump();
        return gesture;
      }

      testWidgets("a send mid-drag pins from where the rows moved to, one bubble per prompt", (tester) async {
        final harness = await _pumpTurns(tester, messages: _userMessages(count: 40));
        final openerIds = [for (var index = 0; index < 40; index++) "user-$index"];
        final gesture = await dragUpThroughRows(tester);
        final pixels = _position(tester).pixels;

        harness.sendDirectly(_textSubmission(promptId: "new-prompt", text: "New prompt"));
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(_position(tester).pixels, pixels);
        final current = pins(tester).stickyLayout.pinned.last;
        final next = ownBubble(tester, openerIds[openerIds.indexOf(current.openerId) + 1]);
        expect(ownBubble(tester, current.openerId).top, lessThanOrEqualTo(pinTop));
        expect(next.top, greaterThan(pinTop));
        expect(current.top + current.height, lessThanOrEqualTo(next.top - transcriptStickyGap + 0.01));
        seenBubbles(tester, openerIds: openerIds, screen: tester.getRect(find.byKey(_listViewKey)));

        await gesture.up();
        await tester.pumpAndSettle();
        expect(_position(tester).pixels, 0);
        expect(find.text("New prompt"), findsOneWidget);
      });

      testWidgets("answers landing on consecutive frames leave a following reader at the latest edge", (tester) async {
        final harness = await _pumpTurns(tester, messages: _userMessages(count: 40));

        for (var answer = 0; answer < 30; answer++) {
          harness.appendNewestMessage(_message(messageId: "answer-$answer", role: "assistant", text: "Answer $answer"));
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.takeException(), isNull);
          expect(_position(tester).pixels, 0);
        }
      });
    });
  });

  group("a removed message's row", () {
    Future<_SessionDetailMessageListHarnessState> pump(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: harnessKey,
          initialMessages: _userMessages(count: 12),
          initialStreamingText: const {},
        ),
      );
      await tester.pumpAndSettle();
      return harnessKey.harness;
    }

    testWidgets("folds away while following, the rows above easing down after it", (tester) async {
      final harness = await pump(tester);
      final before = _topOf(tester, "user-10");

      harness.removeMessage("user-11");
      await tester.pump();
      expect(_topOf(tester, "user-10"), before);
      // With nothing joining, it keeps its room a moment for a replacement.
      await tester.pump(const Duration(milliseconds: 250));
      expect(_topOf(tester, "user-10"), before);
      await tester.pump(const Duration(milliseconds: 50));
      expect(_leavingRows(tester), contains("user-11"));
      await tester.pump(const Duration(milliseconds: 100));
      final partway = _topOf(tester, "user-10");
      await tester.pumpAndSettle();

      expect(_messageKey("user-11"), findsNothing);
      expect(partway, greaterThan(before));
      expect(_topOf(tester, "user-10"), greaterThan(partway));
      expect(_position(tester).pixels, 0);
      expect(find.byKey(_jumpToLatestKey), findsNothing);
    });

    testWidgets("goes at once under reduced motion", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final harness = await pump(tester);

      harness.removeMessage("user-11");
      await tester.pump();

      expect(_messageKey("user-11"), findsNothing);
      expect(_leavingRows(tester), isEmpty);
    });

    testWidgets("folds away while detached without moving the rows being read", (tester) async {
      final harness = await pump(tester);
      await _scrollRowTo(tester, rowId: "user-6", top: 200);
      final moves = <double>[];

      // One row shows below the reader's, one is built out of view below it,
      // and the newest is not built at all.
      harness
        ..removeMessage("user-7")
        ..removeMessage("user-9")
        ..removeMessage("user-11");
      await tester.pump();
      expect(_leavingRows(tester), contains("user-7"));
      for (var frame = 0; frame < 20; frame++) {
        moves.add(_topOf(tester, "user-6"));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();

      expect(moves, everyElement(200));
      expect(_topOf(tester, "user-6"), 200);
      for (final rowId in ["user-7", "user-9", "user-11"]) {
        expect(_messageKey(rowId), findsNothing);
      }
      expect(find.byKey(_jumpToLatestKey), findsOneWidget);
    });

    testWidgets("folding away while detached leaves the reader's own scrolling alone", (tester) async {
      final harness = await pump(tester);
      await _scrollRowTo(tester, rowId: "user-6", top: 200);

      harness.removeMessage("user-7");
      await tester.pump();
      final gesture = await tester.startGesture(tester.getCenter(find.byType(SessionDetailMessageList)));
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 16));
      final before = _topOf(tester, "user-6");
      for (var frame = 0; frame < 4; frame++) {
        await gesture.moveBy(const Offset(0, 10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final dragged = _topOf(tester, "user-6") - before;
      await gesture.up();
      await tester.pumpAndSettle();

      expect(_leavingRows(tester), isEmpty);
      expect(dragged, 40);
    });

    testWidgets("an edit's removals fold away together, with the edited prompt arriving below them", (tester) async {
      final harness = await pump(tester);
      final above = _topOf(tester, "user-8");

      // The echo can come first; the removals follow one event at a time.
      harness.appendNewestMessage(_message(messageId: "edited", role: "user", text: "Edited prompt"));
      await tester.pump();
      for (final messageId in ["user-9", "user-10", "user-11"]) {
        harness.removeMessage(messageId);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(_leavingRows(tester), containsAll(["user-9", "user-10", "user-11"]));
      expect(_topOf(tester, "edited"), greaterThan(_topOf(tester, "user-11")));
      await tester.pumpAndSettle();

      expect(_messageKey("user-9"), findsNothing);
      expect(_messageKey("user-11"), findsNothing);
      expect(_topOf(tester, "edited"), greaterThan(_topOf(tester, "user-8")));
      expect(_topOf(tester, "user-8"), greaterThan(above));
      expect(_position(tester).pixels, 0);
    });

    /// Removes the edited rows and parks the accepted edit in one frame, as
    /// they reach the client together, then marks the session busy on
    /// [busyFrame] (-1 for together) and echoes the prompt on frame 3.
    Future<void> editAndSettle(WidgetTester tester, {required int busyFrame}) async {
      final harness = await pump(tester);
      final text = _multilineText(label: "Edited", lines: 8);
      final tops = <double>[];

      harness
        ..removeMessage("user-10")
        ..removeMessage("user-11")
        ..parkAccepted(_textSubmission(promptId: "prm_edit", text: text));
      if (busyFrame < 0) harness.setBusy(true);
      await tester.pump();
      for (var frame = 0; frame < 20; frame++) {
        if (frame == busyFrame) harness.setBusy(true);
        if (frame == 3) {
          harness.echoParked(
            promptId: "prm_edit",
            message: _message(messageId: "edited", role: "user", text: text, promptId: "prm_edit"),
          );
        }
        tops.add(_topOf(tester, "user-9"));
        if (frame > 0) {
          expect(
            _topOf(tester, "session-detail-prompt-prm_edit"),
            lessThan(_topOf(tester, "session-detail-working-row")),
            reason: "The prompt woke the session, so it stays above the working row on frame $frame",
          );
        }
        await tester.pump(const Duration(milliseconds: 16));
      }
      // The working row animates for as long as the turn runs.
      await tester.pump(const Duration(milliseconds: 500));
      tops.add(_topOf(tester, "user-9"));

      final steps = [for (var i = 1; i < tops.length; i++) tops[i] - tops[i - 1]];
      expect(steps.where((step) => step < -0.5), isEmpty, reason: "user-9 turned back up: $tops");
      expect(_messageKey("user-11"), findsNothing);
      expect(find.textContaining("Edited line 0"), findsOneWidget);
      expect(_position(tester).pixels, 0);
    }

    testWidgets(
      "an accepted edit's prompt rises as its removals fold, so the rows above settle in one move",
      (tester) => editAndSettle(tester, busyFrame: -1),
    );

    testWidgets(
      "an accepted edit's working row rises with its prompt, so a busy status coming later moves nothing back",
      (tester) => editAndSettle(tester, busyFrame: 2),
    );

    testWidgets("comes back if its message does before it has folded", (tester) async {
      final harness = await pump(tester);
      final removed = _userMessages(count: 12).last;

      harness.removeMessage("user-11");
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      harness.appendNewestMessage(removed);
      await tester.pumpAndSettle();

      expect(_messageKey("user-11"), findsOneWidget);
      expect(_leavingRows(tester), isEmpty);
    });

    testWidgets("an edit watched from another surface moves the rows above one way only", (tester) async {
      final harness = await pump(tester);
      final tops = <double>[];

      // A watching surface hears of the edit's removals first, and of the
      // turn starting and the edited prompt's echo some frames later.
      harness
        ..removeMessage("user-10")
        ..removeMessage("user-11");
      await tester.pump();
      for (var frame = 0; frame < 30; frame++) {
        if (frame == 3) {
          harness
            ..setBusy(true)
            ..appendNewestMessage(
              _message(
                messageId: "edited",
                role: "user",
                text: _multilineText(label: "Edited", lines: 8),
              ),
            );
        }
        tops.add(_topOf(tester, "user-9"));
        await tester.pump(const Duration(milliseconds: 16));
      }
      // The Working row runs on, so the list never settles.
      await tester.pump(const Duration(milliseconds: 500));
      tops.add(_topOf(tester, "user-9"));

      final steps = [for (var i = 1; i < tops.length; i++) tops[i] - tops[i - 1]];
      // Two prompts leave and one comes back with the Working row, so the
      // rows above settle lower, without first overshooting.
      expect(steps.where((step) => step < -0.5), isEmpty, reason: "The rows above came back up: $tops");
      expect(tops.last, greaterThan(tops.first));
      expect(_messageKey("user-11"), findsNothing);
      expect(_position(tester).pixels, 0);
    });
  });

  testWidgets("streaming text growth is visible while following", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const streamingPartId = "assistant-stream-part";
    final harnessKey = GlobalKey<_SessionDetailMessageListHarnessState>();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        key: harnessKey,
        initialMessages: [
          _message(
            messageId: "assistant-newest",
            role: "assistant",
            text: "",
            partId: streamingPartId,
          ),
        ],
        initialStreamingText: const {streamingPartId: "Streaming start"},
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining("Streaming start", findRichText: true), findsOneWidget);
    expect(find.textContaining("freshly streamed token", findRichText: true), findsNothing);

    // Content updates must reach the visible row through the rebuilt list on the very
    // next frame while the list stays pinned to the newest edge.
    harnessKey.harness.updateStreamingText(
      partId: streamingPartId,
      text: "Streaming start with a freshly streamed token",
    );
    await tester.pump();

    expect(find.textContaining("freshly streamed token", findRichText: true), findsOneWidget);
    expect(_position(tester).pixels, 0);
    expect(find.byKey(_jumpToLatestKey), findsNothing);
  });

  testWidgets("horizontal drag peeks timestamps without scrolling, then springs back", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final created = DateTime.now().millisecondsSinceEpoch;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          for (var i = 0; i < 12; i++)
            _message(
              messageId: "u$i",
              role: "user",
              text: _multilineText(label: "Message $i", lines: 6),
              createdAtMs: created,
            ),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    // Every row is wrapped with the reveal widget, carrying its message's
    // creation time through to the timestamp gutter.
    final reveals = tester.widgetList<MessageTimestampReveal>(find.byType(MessageTimestampReveal));
    expect(reveals, isNotEmpty);
    expect(reveals.every((r) => r.createdAtMs == created), isTrue);
    expect(find.byKey(_jumpToLatestKey), findsNothing);

    final textFinder = find.textContaining("Message 11").first;
    final restX = tester.getTopLeft(textFinder).dx;
    final restPixels = _position(tester).pixels;

    // A horizontal drag should peek the timestamp — sliding the content
    // left — without scrolling the list or detaching follow mode.
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_listViewKey)));
    await gesture.moveBy(const Offset(-160, 0));
    await tester.pump();

    expect(
      tester.getTopLeft(textFinder).dx,
      lessThan(restX),
      reason: "content should slide left to expose the timestamp",
    );
    expect(_position(tester).pixels, restPixels, reason: "horizontal peek must not scroll the list");
    expect(find.byKey(_jumpToLatestKey), findsNothing, reason: "horizontal peek must not detach follow mode");

    // Releasing springs the transcript back to its resting position.
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(textFinder).dx, closeTo(restX, 0.5));
  }, variant: _pinchPlatforms);

  testWidgets("iOS system-back edge does not peek timestamps", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final created = DateTime.now().millisecondsSinceEpoch;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        platform: TargetPlatform.iOS,
        initialMessages: [
          for (var i = 0; i < 12; i++)
            _message(
              messageId: "u$i",
              role: "user",
              text: _multilineText(label: "Message $i", lines: 6),
              createdAtMs: created,
            ),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    final textFinder = find.textContaining("Message 11").first;
    final restX = tester.getTopLeft(textFinder).dx;
    final y = tester.getCenter(find.byKey(_listViewKey)).dy;

    final edgeGesture = await tester.startGesture(Offset(40, y));
    await edgeGesture.moveBy(const Offset(-160, 0));
    await tester.pump();
    expect(tester.getTopLeft(textFinder).dx, restX);
    await edgeGesture.up();

    final contentGesture = await tester.startGesture(Offset(140, y));
    await contentGesture.moveBy(const Offset(-160, 0));
    await tester.pump();
    expect(tester.getTopLeft(textFinder).dx, lessThan(restX));
    await contentGesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets("Android gesture navigation keeps both system-back edges out of timestamp peeks", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final created = DateTime.now().millisecondsSinceEpoch;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        platform: TargetPlatform.android,
        systemGestureInsets: const EdgeInsets.symmetric(horizontal: 24),
        initialMessages: [
          for (var i = 0; i < 12; i++)
            _message(
              messageId: "u$i",
              role: "user",
              text: _multilineText(label: "Message $i", lines: 6),
              createdAtMs: created,
            ),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    final textFinder = find.textContaining("Message 11").first;
    final restX = tester.getTopLeft(textFinder).dx;
    final y = tester.getCenter(find.byKey(_listViewKey)).dy;

    final startEdgeGesture = await tester.startGesture(Offset(40, y));
    await startEdgeGesture.moveBy(const Offset(-160, 0));
    await tester.pump();
    expect(tester.getTopLeft(textFinder).dx, restX);
    await startEdgeGesture.up();

    final endEdgeGesture = await tester.startGesture(Offset(860, y));
    await endEdgeGesture.moveBy(const Offset(-160, 0));
    await tester.pump();
    expect(tester.getTopLeft(textFinder).dx, restX);
    await endEdgeGesture.up();

    final contentGesture = await tester.startGesture(Offset(450, y));
    await contentGesture.moveBy(const Offset(-160, 0));
    await tester.pump();
    expect(tester.getTopLeft(textFinder).dx, lessThan(restX));
    await contentGesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets("a fenced code block scrolls horizontally without peeking timestamps", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final created = DateTime.now().millisecondsSinceEpoch;
    final longCode = List.filled(16, "final horizontalOverflow = true; ").join();
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          ..._userMessages(count: 10),
          _message(
            messageId: "assistant-code",
            role: "assistant",
            text: "```dart\n$longCode\n```",
            createdAtMs: created,
          ),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    final codeBlockFinder = find.byType(CodeBlock);
    expect(codeBlockFinder, findsOneWidget);
    final horizontalScrollableFinder = find.descendant(
      of: codeBlockFinder,
      matching: find.byWidgetPredicate(
        (widget) => widget is Scrollable && axisDirectionToAxis(widget.axisDirection) == Axis.horizontal,
      ),
    );
    expect(horizontalScrollableFinder, findsOneWidget);

    final codeBlockRestX = tester.getTopLeft(codeBlockFinder).dx;
    final transcriptRestPixels = _position(tester).pixels;
    final horizontalPosition = tester.state<ScrollableState>(horizontalScrollableFinder).position;
    expect(horizontalPosition.pixels, 0);

    final gesture = await tester.startGesture(tester.getCenter(find.byType(SingleChildScrollView)));
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(-40, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(horizontalPosition.pixels, greaterThan(0));
    expect(tester.getTopLeft(codeBlockFinder).dx, closeTo(codeBlockRestX, 0.5));
    expect(_position(tester).pixels, transcriptRestPixels);
    expect(find.byKey(_jumpToLatestKey), findsNothing);

    await gesture.up();
    await tester.pumpAndSettle();

    final touchScrollPixels = horizontalPosition.pixels;
    final trackpad = await tester.createGesture(kind: PointerDeviceKind.trackpad);
    final trackpadOrigin = tester.getCenter(find.byType(SingleChildScrollView));
    await trackpad.panZoomStart(trackpadOrigin);
    for (var i = 1; i <= 6; i++) {
      await trackpad.panZoomUpdate(trackpadOrigin, pan: Offset(40.0 * i, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(horizontalPosition.pixels, lessThan(touchScrollPixels));
    expect(tester.getTopLeft(codeBlockFinder).dx, closeTo(codeBlockRestX, 0.5));
    expect(find.byKey(_jumpToLatestKey), findsNothing);

    await trackpad.panZoomEnd();
    await tester.pumpAndSettle();
  }, variant: _pinchPlatforms);

  testWidgets("peeking timestamps while detached does not snap back to the latest edge", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final created = DateTime.now().millisecondsSinceEpoch;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          for (var i = 0; i < 12; i++)
            _message(
              messageId: "u$i",
              role: "user",
              text: _multilineText(label: "Message $i", lines: 6),
              createdAtMs: created,
            ),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    // Scroll up into history so the list is detached from the edge.
    await _detachViewport(tester);
    final detachedPixels = _position(tester).pixels;

    // A horizontal peek must reveal timestamps without re-attaching follow
    // mode or moving the reader's scroll position.
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_listViewKey)));
    await gesture.moveBy(const Offset(-160, 0));
    await tester.pump();

    expect(find.byKey(_jumpToLatestKey), findsOneWidget, reason: "peek must not re-attach follow mode while detached");
    expect(_position(tester).pixels, detachedPixels, reason: "peek must not move the scroll position");

    await gesture.up();
    await tester.pumpAndSettle();
    expect(
      find.byKey(_jumpToLatestKey),
      findsOneWidget,
      reason: "still detached at the same spot after the peek closes",
    );
  });

  testWidgets("a second finger during a peek does not hijack or cancel it", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final created = DateTime.now().millisecondsSinceEpoch;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          for (var i = 0; i < 12; i++)
            _message(
              messageId: "u$i",
              role: "user",
              text: _multilineText(label: "Message $i", lines: 6),
              createdAtMs: created,
            ),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    final textFinder = find.textContaining("Message 11").first;
    final restX = tester.getTopLeft(textFinder).dx;

    // Finger A engages the peek.
    final pointerA = await tester.startGesture(const Offset(450, 350));
    await pointerA.moveBy(const Offset(-160, 0));
    await tester.pump();
    final peekedX = tester.getTopLeft(textFinder).dx;
    expect(peekedX, lessThan(restX));

    // A stray second finger lands and lifts; it must not hijack the
    // gesture or spring the peek shut.
    final pointerB = await tester.startGesture(const Offset(200, 300));
    await pointerB.up();
    await tester.pump();
    expect(tester.getTopLeft(textFinder).dx, peekedX, reason: "secondary pointer must not cancel the active peek");

    // The owning finger lifts: now it springs back.
    await pointerA.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(textFinder).dx, closeTo(restX, 0.5));
  });

  testWidgets("a trackpad pan during a touch peek does not hijack or cancel it", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final created = DateTime.now().millisecondsSinceEpoch;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          for (var i = 0; i < 12; i++)
            _message(
              messageId: "u$i",
              role: "user",
              text: _multilineText(label: "Message $i", lines: 6),
              createdAtMs: created,
            ),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    final textFinder = find.textContaining("Message 11").first;
    final restX = tester.getTopLeft(textFinder).dx;

    // A finger drag engages the peek.
    final finger = await tester.startGesture(const Offset(450, 350));
    await finger.moveBy(const Offset(-160, 0));
    await tester.pump();
    final peekedX = tester.getTopLeft(textFinder).dx;
    expect(peekedX, lessThan(restX));

    // On a device with both a touchscreen and a trackpad, a stray trackpad
    // pan-zoom must not seize the shared reveal state from the active touch
    // drag — the finger owns the peek until it lifts.
    final trackpad = await tester.createGesture(kind: PointerDeviceKind.trackpad);
    await trackpad.panZoomStart(const Offset(200, 300));
    await trackpad.panZoomUpdate(const Offset(200, 300), pan: const Offset(-120, 0));
    await trackpad.panZoomEnd();
    // Settle so that any spurious spring-back the stray pan triggered would
    // run to completion (and fail the assertion) rather than hide behind an
    // in-flight animation.
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(textFinder).dx,
      peekedX,
      reason: "trackpad pan must not hijack or close the active touch peek",
    );

    // The owning finger lifts: now it springs back.
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(textFinder).dx, closeTo(restX, 0.5));
  });

  testWidgets("a rightward-first drag yields when it turns into a vertical scroll", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final created = DateTime.now().millisecondsSinceEpoch;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          for (var i = 0; i < 12; i++)
            _message(
              messageId: "u$i",
              role: "user",
              text: _multilineText(label: "Message $i", lines: 6),
              createdAtMs: created,
            ),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    final textFinder = find.textContaining("Message 11").first;
    final restX = tester.getTopLeft(textFinder).dx;

    // A rightward drag must be left for the system back-swipe / other
    // gestures — it must not slide the transcript.
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_listViewKey)));
    await gesture.moveBy(const Offset(160, 0));
    await tester.pump();

    expect(tester.getTopLeft(textFinder).dx, restX, reason: "rightward drag must not open the timestamp gutter");

    await gesture.moveBy(const Offset(0, 300));
    await tester.pump();

    expect(_position(tester).pixels, greaterThan(20));
    expect(find.byKey(_jumpToLatestKey), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets("a mouse click-and-drag does not peek (left free for text selection)", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final created = DateTime.now().millisecondsSinceEpoch;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          for (var i = 0; i < 12; i++)
            _message(
              messageId: "u$i",
              role: "user",
              text: _multilineText(label: "Message $i", lines: 6),
              createdAtMs: created,
            ),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    final textFinder = find.textContaining("Message 11").first;
    final restX = tester.getTopLeft(textFinder).dx;

    // A mouse press-and-drag is the text-selection gesture; it must NOT
    // slide the transcript, or selecting message text becomes impossible.
    // Gated by pointer device kind, so this holds on every platform.
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_listViewKey)),
      kind: PointerDeviceKind.mouse,
    );
    await gesture.moveBy(const Offset(-160, 0));
    await tester.pump();

    expect(tester.getTopLeft(textFinder).dx, restX, reason: "mouse click-drag must not open the gutter");

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets("a horizontal trackpad pan peeks timestamps without scrolling", (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final created = DateTime.now().millisecondsSinceEpoch;
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          for (var i = 0; i < 12; i++)
            _message(
              messageId: "u$i",
              role: "user",
              text: _multilineText(label: "Message $i", lines: 6),
              createdAtMs: created,
            ),
        ],
        initialStreamingText: const {},
      ),
    );
    await tester.pumpAndSettle();

    final textFinder = find.textContaining("Message 11").first;
    final restX = tester.getTopLeft(textFinder).dx;
    final restPixels = _position(tester).pixels;

    // A horizontal two-finger trackpad swipe (pan-zoom) is the trackpad
    // peek gesture — it slides the content left without scrolling the
    // list or detaching follow mode.
    final center = tester.getCenter(find.byKey(_listViewKey));
    final gesture = await tester.createGesture(kind: PointerDeviceKind.trackpad);
    await gesture.panZoomStart(center);
    await gesture.panZoomUpdate(center, pan: const Offset(-160, 0));
    await tester.pump();

    expect(
      tester.getTopLeft(textFinder).dx,
      lessThan(restX),
      reason: "horizontal trackpad pan should slide the content to expose the timestamp",
    );
    expect(_position(tester).pixels, restPixels, reason: "horizontal peek must not scroll the list");
    expect(find.byKey(_jumpToLatestKey), findsNothing, reason: "horizontal peek must not detach follow mode");

    await gesture.panZoomEnd();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(textFinder).dx, closeTo(restX, 0.5));
  }, variant: _pinchPlatforms);

  group("the Prompts screen's seams", () {
    final shortTurns = _turns(count: 20, promptLines: 1, answers: 1, paragraphs: 12);
    // Turn 3 gains a follow-up, sent before the agent answered.
    final withFollowUp = [
      for (final message in shortTurns) ...[
        message,
        if (message.info.id == "u3") _message(messageId: "u3f", role: "user", text: "Also this", promptId: "p3f"),
      ],
    ];
    // Where a jump rests a prompt's row: its bubble on the pin line.
    const promptRowTop = _topInset + 2;

    testWidgets("names the prompt the pin names, else the next one below", (tester) async {
      final lead = _message(
        messageId: "lead",
        role: "assistant",
        text: _multilineText(label: "Lead", lines: 60),
      );
      final harness = await _pumpTurns(tester, messages: [lead, ...shortTurns]);

      await _scrollRowTo(tester, rowId: "a8-0", top: _topInset - 100);
      expect(harness.currentPromptId.value, "u8");

      await _scrollRowTo(tester, rowId: "lead", top: _topInset);
      expect(harness.currentPromptId.value, "u0", reason: "no prompt opens the oldest turn");
    });

    testWidgets("a jump lands an unbuilt prompt on the pin line and stops following", (tester) async {
      final harness = await _pumpTurns(tester, messages: withFollowUp);
      expect(_messageKey("u3").evaluate(), isEmpty);

      var landed = false;
      unawaited(harness.jumpNotifier.jumpTo(messageId: "u3").then((_) => landed = true));
      await tester.pump();
      await tester.pump();
      expect(landed, isFalse, reason: "a far row takes more than one step");
      await tester.pumpAndSettle();

      expect(_topOf(tester, "u3"), moreOrLessEquals(promptRowTop, epsilon: 0.5));
      expect(find.byKey(_jumpToLatestKey), findsOneWidget);
      expect(landed, isTrue);
    });

    testWidgets("a jump lands a follow-up, by its own row, on the pin line, where it pins, every time", (tester) async {
      final harness = await _pumpTurns(tester, messages: withFollowUp);
      final pins = tester.renderObject<RenderTranscriptStickyPrompts>(find.byType(TranscriptStickyPromptOverlay));
      List<String> pinnedIds() => [for (final pin in pins.stickyLayout.pinned) pin.openerId];

      unawaited(harness.jumpNotifier.jumpTo(messageId: "u3f"));
      await tester.pumpAndSettle();
      expect(_topOf(tester, "session-detail-prompt-p3f"), moreOrLessEquals(promptRowTop, epsilon: 0.5));
      expect(pinnedIds(), contains("u3f"));

      _position(tester).jumpTo(_position(tester).pixels - 400);
      await tester.pumpAndSettle();
      unawaited(harness.jumpNotifier.jumpTo(messageId: "u3f"));
      await tester.pumpAndSettle();
      expect(_topOf(tester, "session-detail-prompt-p3f"), moreOrLessEquals(promptRowTop, epsilon: 0.5));
      expect(pinnedIds(), contains("u3f"));
    });

    testWidgets("a jump lands an unbuilt reply right under its prompt's pin", (tester) async {
      final harness = await _pumpTurns(tester, messages: _turns(count: 20, promptLines: 6, answers: 2, paragraphs: 12));
      final pins = tester.renderObject<RenderTranscriptStickyPrompts>(find.byType(TranscriptStickyPromptOverlay));
      for (final reply in ["a3-1", "a9-0", "a3-0"]) {
        expect(_messageKey(reply).evaluate(), isEmpty);
        var landed = false;
        unawaited(harness.jumpNotifier.jumpTo(messageId: reply).then((_) => landed = true));
        await tester.pumpAndSettle();

        expect(landed, isTrue);
        final pin = pins.stickyLayout.pinned.last;
        expect(pin.openerId, "u${reply.substring(1, 2)}");
        // Clear of the pin, and no farther than its gap.
        expect(
          _topOf(tester, reply),
          inInclusiveRange(pin.top + pin.height, pin.top + pin.height + transcriptStickyGap + 0.5),
        );
      }
    });

    testWidgets("a jump reaches a prompt that arrived after the reader scrolled away", (tester) async {
      final harness = await _pumpTurns(tester, messages: withFollowUp);
      _position(tester).jumpTo(_position(tester).pixels + 2000);
      await tester.pumpAndSettle();
      expect(find.byKey(_jumpToLatestKey), findsOneWidget);
      harness.appendNewestMessage(_message(messageId: "late", role: "user", text: "Late prompt"));
      harness.appendNewestMessage(
        _message(
          messageId: "late-answer",
          role: "assistant",
          text: [for (var line = 0; line < 40; line++) "Late paragraph $line"].join("\n\n"),
        ),
      );
      await tester.pumpAndSettle();
      expect(_messageKey("late").evaluate(), isEmpty);

      unawaited(harness.jumpNotifier.jumpTo(messageId: "late"));
      await tester.pumpAndSettle();

      expect(_topOf(tester, "late"), lessThan(_topInset + 100));
    });

    testWidgets("a jump to a message that is gone moves nothing", (tester) async {
      final harness = await _pumpTurns(tester, messages: withFollowUp);
      final offset = _position(tester).pixels;

      var landed = false;
      unawaited(harness.jumpNotifier.jumpTo(messageId: "gone").then((_) => landed = true));
      await tester.pump();
      expect(landed, isTrue, reason: "a jump that cannot move ends at once");
      await tester.pumpAndSettle();

      expect(_position(tester).pixels, offset);
      expect(find.byKey(_jumpToLatestKey), findsNothing);
    });
  });

  group("a text selection", () {
    const first = "The first reply's text";
    const second = "The second reply's text";
    final replies = [
      // Timestamped, so each row has one beside it to leave out.
      _message(messageId: "u0", role: "user", text: "A prompt", createdAtMs: 1700000000000),
      _message(messageId: "a0", role: "assistant", text: first, createdAtMs: 1700000001000),
      _message(messageId: "a1", role: "assistant", text: second, createdAtMs: 1700000002000),
    ];

    PregoReadableSelectionAreaState transcriptArea(WidgetTester tester) => tester.state(
      find.ancestor(
        of: find.byKey(const Key("session-detail-message-list-view")),
        matching: find.byType(PregoReadableSelectionArea),
      ),
    );

    PregoReadableSelectionAreaState messageArea(WidgetTester tester, String text) =>
        tester.state(find.ancestor(of: find.text(text), matching: find.byType(PregoReadableSelectionArea)).first);

    /// Drags from the start of the first reply to the end of the second.
    Future<void> dragFromFirstIntoSecond(WidgetTester tester) async {
      final start = tester.getTopLeft(find.text(first)) + const Offset(1, 5);
      final drag = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
      await tester.pump();
      await drag.moveTo(tester.getCenter(find.text(second)));
      await tester.pump();
      await drag.moveTo(tester.getTopRight(find.text(second)) + const Offset(-1, 5));
      await tester.pump();
      await drag.up();
      await tester.pumpAndSettle();
    }

    testWidgets(
      "dragged with a mouse runs from one message into the next, and copies their text in order",
      (tester) async {
        await _pumpPointerTurns(tester, messages: replies);

        await dragFromFirstIntoSecond(tester);

        // Line by line, without the prompt above or either row's timestamp,
        // and each message's menu copies all of it.
        expect(messageArea(tester, first).selectedText, "$first\n$second");
        expect(messageArea(tester, second).selectedText, "$first\n$second");
        expect(transcriptArea(tester).selectedText, "$first\n$second");
      },
      variant: const TargetPlatformVariant({TargetPlatform.macOS}),
    );

    testWidgets(
      "dragged across messages, paints one highlight through the gap between them, which follows a scroll",
      (tester) async {
        await _pumpPointerTurns(tester, messages: replies);
        await dragFromFirstIntoSecond(tester);

        expect(
          tester
              .renderObject<RenderParagraph>(find.descendant(of: find.text(first), matching: find.byType(RichText)))
              .selectionColor
              ?.a,
          0,
          reason: "the text paints no patches of its own",
        );
        final highlight = tester.renderObject<RenderBox>(find.byType(PregoNestedSelectionHighlight));
        final firstText = tester.getRect(find.text(first));
        final secondText = tester.getRect(find.text(second));
        final gap = Offset(secondText.right - 4, (firstText.bottom + secondText.top) / 2);
        final beforeStart = Offset(firstText.left - 4, firstText.center.dy);
        expect(
          highlight,
          paints..path(
            color: DefaultSelectionStyle.of(
              tester.element(find.byType(PregoNestedSelectionHighlight)),
            ).selectionColor,
            includes: [
              highlight.globalToLocal(firstText.centerRight + const Offset(20, 0)),
              highlight.globalToLocal(gap),
            ],
            excludes: [highlight.globalToLocal(beforeStart)],
          ),
        );

        // A scroll lays the rows out, and that layout repaints the highlight in
        // the same frame, not after it as the selection's own update would.
        _position(tester).jumpTo(_position(tester).pixels + 10);
        highlight.owner?.flushLayout();
        expect(highlight.debugNeedsPaint, isTrue);
        await tester.pump();
      },
      variant: const TargetPlatformVariant({TargetPlatform.macOS}),
    );

    testWidgets(
      "a right-click on it offers Copy selected text, and a message outside it still offers Copy",
      (tester) async {
        await _pumpPointerTurns(tester, messages: replies);
        await dragFromFirstIntoSecond(tester);
        final selected = transcriptArea(tester).selectedText;

        await tester.tapAt(
          tester.getCenter(find.text(first)),
          buttons: kSecondaryButton,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(find.text("Copy selected text"), findsOneWidget);
        expect(transcriptArea(tester).selectedText, selected, reason: "the open menu keeps the selection");
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        await tester.tapAt(
          tester.getCenter(find.text("A prompt")),
          buttons: kSecondaryButton,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(find.text("Copy"), findsOneWidget);
        expect(find.text("Copy selected text"), findsNothing);
      },
      variant: const TargetPlatformVariant({TargetPlatform.macOS}),
    );

    testWidgets("Select text selects only its own message, with the selection's toolbar", (tester) async {
      await _pumpTurns(tester, messages: replies);

      await tester.longPress(find.text(second));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Select text"));
      await tester.pumpAndSettle();

      expect(transcriptArea(tester).selectedText, second);
      expect(messageArea(tester, first).selectedText, isNull);
      expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
    });

    testWidgets(
      "after Select text, the start handle runs into the message above",
      (tester) async {
        await _pumpTurns(tester, messages: replies);
        await tester.longPress(find.text(second));
        await tester.pumpAndSettle();
        await tester.tap(find.text("Select text"));
        await tester.pumpAndSettle();

        // The start handle stands on the selection's first character.
        final handle = await tester.startGesture(tester.getTopLeft(find.text(second)) + const Offset(0, 4));
        await tester.pump();
        await handle.moveTo(tester.getCenter(find.text(second)) - const Offset(0, 20));
        await tester.pump();
        await handle.moveTo(tester.getTopLeft(find.text(first)) + const Offset(1, 5));
        await tester.pump();
        await handle.up();
        await tester.pumpAndSettle();

        expect(transcriptArea(tester).selectedText, "$first\n$second");
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  });

  group("a text selection while a reply streams", () {
    const older = "An older answer to keep";
    const start = "The streaming answer begins here";
    final messages = [
      for (var i = 0; i < 12; i++) _message(messageId: "h$i", role: "user", text: "History $i", createdAtMs: i),
      _message(messageId: "u0", role: "user", text: "A prompt", createdAtMs: 100),
      _message(messageId: "a0", role: "assistant", text: older, createdAtMs: 200),
      _message(messageId: "u1", role: "user", text: "Another prompt", createdAtMs: 300),
      _message(messageId: "a1", role: "assistant", text: start, createdAtMs: 400),
    ];
    var text = start;

    PregoReadableSelectionAreaState transcriptArea(WidgetTester tester) => tester.state(
      find.ancestor(of: find.byKey(_listViewKey), matching: find.byType(PregoReadableSelectionArea)),
    );

    _SessionDetailMessageListHarnessState harnessOf(WidgetTester tester) =>
        tester.state(find.byType(_SessionDetailMessageListHarness));

    /// Streams [words] more words into the newest reply, one every 240 ms.
    Future<void> stream(WidgetTester tester, {required int words}) async {
      for (var word = 0; word < words; word++) {
        text = [text, if (word % 6 == 5) "\n\nparagraph" else " word"].join();
        harnessOf(tester).updateStreamingText(partId: "a1-part", text: text);
        for (var frame = 0; frame < 15; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }
    }

    Future<void> pumpStreaming(WidgetTester tester) async {
      text = start;
      await _pumpTurns(tester, messages: messages);
      harnessOf(tester).setBusy(true);
      await stream(tester, words: 3);
    }

    Finder shown(String prefix) => find.textContaining(prefix, findRichText: true).first;

    Future<void> selectText(WidgetTester tester, {required String prefix}) async {
      await tester.longPress(shown(prefix));
      await stream(tester, words: 3);
      await tester.tap(find.text("Select text"));
      await tester.pump();
    }

    for (final (name, prefix) in [("the streaming message", start), ("an older message", older)]) {
      testWidgets("Select text selects $name, and the selection stays on its words", (tester) async {
        await pumpStreaming(tester);
        await selectText(tester, prefix: prefix);
        await stream(tester, words: 2);
        final selected = transcriptArea(tester).selectedText;
        expect(selected, startsWith(prefix));
        expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
        final top = tester.getTopLeft(shown(prefix)).dy;

        await stream(tester, words: 80);
        expect(transcriptArea(tester).selectedText, selected);
        expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
        expect(tester.getTopLeft(shown(prefix)).dy, top);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    }

    for (final (name, prefix) in [("the streaming message", start), ("an older message", older)]) {
      testWidgets("a selection made in $name between two words stays on its words", (tester) async {
        await pumpStreaming(tester);
        await tester.longPress(shown(prefix));
        await tester.pumpAndSettle();
        await tester.tap(find.text("Select text"));
        await tester.pumpAndSettle();
        final selected = transcriptArea(tester).selectedText;
        expect(selected, startsWith(prefix));

        await stream(tester, words: 80);
        expect(transcriptArea(tester).selectedText, selected);
        expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    }

    testWidgets("a handle dragged after more text arrived shortens the selection from where it was", (tester) async {
      await pumpStreaming(tester);
      await selectText(tester, prefix: older);
      await stream(tester, words: 40);
      expect(transcriptArea(tester).selectedText, older);

      final handle = await tester.startGesture(tester.getTopLeft(shown(older)) + const Offset(0, 4));
      await tester.pump();
      await handle.moveBy(const Offset(30, 0));
      await tester.pump();
      await handle.moveBy(const Offset(30, 0));
      await tester.pump();
      await handle.up();
      await tester.pumpAndSettle();
      final selected = transcriptArea(tester).selectedText;
      expect(selected, isNot(older));
      expect(older, endsWith(selected ?? "nothing"));
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    List<String> recordCopies(WidgetTester tester) {
      final copied = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call case MethodCall(method: "Clipboard.setData", arguments: {"text": final String value})) {
          copied.add(value);
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
      return copied;
    }

    /// Whether the list shows the newest text and rests on it, with no jump offered.
    void expectCaughtUp(WidgetTester tester) {
      expect(find.textContaining(text.split("\n\n").last, findRichText: true), findsWidgets);
      expect(_position(tester).pixels, 0);
      expect(find.byKey(_jumpToLatestKey), findsNothing);
    }

    testWidgets("the working row goes as soon as the work ends", (tester) async {
      await _pumpTurns(tester, messages: messages);
      harnessOf(tester).setBusy(true);
      await tester.pump();
      // It waits out the short gap an ending turn leaves.
      await tester.pump(const Duration(seconds: 3));
      bool workingShows() => Visibility.of(tester.element(find.byType(TranscriptWorkingRow)));
      transcriptArea(tester).selectAll();
      await tester.pump();
      await tester.pump();
      expect(workingShows(), isTrue);
      final text = tester.getRect(shown(older));
      harnessOf(tester).setBusy(false);
      await tester.pump();
      expect(workingShows(), isFalse);
      expect(tester.getRect(shown(older)), text);
      expect(transcriptArea(tester).selectedText, isNotNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    group("once the selection ends, the reply catches up:", () {
      Future<void> holdSelection(WidgetTester tester, {required String prefix}) async {
        await pumpStreaming(tester);
        await selectText(tester, prefix: prefix);
        await stream(tester, words: 80);
        expect(transcriptArea(tester).selectedText, startsWith(prefix));
        expect(
          find.text("paragraph word word word word word"),
          findsNothing,
          reason: "the list holds still",
        );
      }

      for (final (name, end) in <(String, Future<void> Function(WidgetTester))>[
        ("a tap on another message", (tester) => tester.tap(shown(older))),
        (
          "a tap between the messages",
          (tester) async {
            final top = tester.getRect(shown(start)).top;
            await tester.tapAt(Offset(400, top - 6));
          },
        ),
        ("a tap on the selected message", (tester) => tester.tap(shown(start))),
        ("a tap on Jump to latest", (tester) => tester.tap(find.byKey(_jumpToLatestKey))),
      ]) {
        testWidgets(name, (tester) async {
          await holdSelection(tester, prefix: start);
          await end(tester);
          await stream(tester, words: 3);
          expect(transcriptArea(tester).selectedText, isNull);
          expectCaughtUp(tester);

          await stream(tester, words: 12);
          expectCaughtUp(tester);
        }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
      }

      testWidgets("Copy in the selection toolbar", (tester) async {
        final copied = recordCopies(tester);
        await holdSelection(tester, prefix: start);
        final selected = transcriptArea(tester).selectedText;
        await tester.tap(find.text("Copy"));
        await stream(tester, words: 3);
        expect(copied, [selected]);
        expect(transcriptArea(tester).selectedText, isNull);
        expectCaughtUp(tester);
      }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS}));

      testWidgets("Copy selected text in the message's menu", (tester) async {
        final copied = recordCopies(tester);
        await holdSelection(tester, prefix: older);
        await tester.longPress(shown(older));
        await stream(tester, words: 3);
        await tester.tap(find.text("Copy selected text"));
        await stream(tester, words: 3);
        expect(copied, [older]);
        expect(transcriptArea(tester).selectedText, isNull);
        expectCaughtUp(tester);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

      testWidgets("a refresh after a lost connection replacing the transcript", (tester) async {
        await holdSelection(tester, prefix: older);
        harnessOf(tester).setRefreshing(refreshing: true);
        await tester.pump();
        harnessOf(tester)
          ..replaceMessages([_message(messageId: "new", role: "assistant", text: "All new", createdAtMs: 900)])
          ..clearStreamingText()
          ..setBusy(false)
          ..setRefreshing(refreshing: false);
        await tester.pumpAndSettle();
        if (transcriptArea(tester).selectedText != null) {
          expect(find.byKey(_jumpToLatestKey), findsOneWidget);
          await tester.tap(find.byKey(_jumpToLatestKey));
          await tester.pumpAndSettle();
        }
        expect(find.text("All new"), findsOneWidget);
        expect(find.text(older), findsNothing);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

      testWidgets("the selected message leaving the transcript", (tester) async {
        await holdSelection(tester, prefix: older);
        harnessOf(tester).removeMessage("a0");
        await stream(tester, words: 6);
        expect(transcriptArea(tester).selectedText, isNull);
        expectCaughtUp(tester);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

      testWidgets("the reply may have ended meanwhile", (tester) async {
        await holdSelection(tester, prefix: start);
        final selected = transcriptArea(tester).selectedText;
        harnessOf(tester)
          ..replaceMessages([
            ...messages.where((message) => message.info.id != "a1"),
            _message(messageId: "a1", role: "assistant", text: text, createdAtMs: 400),
          ])
          ..clearStreamingText()
          ..setBusy(false);
        await tester.pumpAndSettle();
        expect(transcriptArea(tester).selectedText, selected);
        expect(find.byKey(_jumpToLatestKey), findsOneWidget, reason: "the rest of the reply is out of view");

        await tester.tap(shown(older));
        await tester.pumpAndSettle();
        expectCaughtUp(tester);
        final reply = find.descendant(of: _messageKey("a1"), matching: find.byType(PregoReadableSelectionArea));
        tester.state<PregoReadableSelectionAreaState>(reply.first).selectAll();
        await tester.pump();
        expect(transcriptArea(tester).selectedText, text.replaceAll("\n\n", "\n"), reason: "nothing is missing");
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

      testWidgets("a reader who scrolled away stays there", (tester) async {
        await holdSelection(tester, prefix: older);
        await tester.dragFrom(const Offset(20, 300), const Offset(0, 60));
        await stream(tester, words: 4);
        final pixels = _position(tester).pixels;
        expect(pixels, greaterThan(20));
        expect(transcriptArea(tester).selectedText, older);

        transcriptArea(tester).clearSelection();
        await stream(tester, words: 4);
        expect(_position(tester).pixels, pixels);
        expect(find.byKey(_jumpToLatestKey), findsOneWidget);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

      testWidgets("Jump to latest shows for the streaming message growing alone", (tester) async {
        await pumpStreaming(tester);
        await tester.longPress(shown(start));
        await tester.pumpAndSettle();
        await tester.tap(find.text("Select text"));
        await tester.pumpAndSettle();
        expect(find.byKey(_jumpToLatestKey), findsNothing, reason: "nothing new is hidden yet");
        await stream(tester, words: 1);
        expect(find.byKey(_jumpToLatestKey), findsOneWidget);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

      for (final (name, change) in <(String, void Function(_SessionDetailMessageListHarnessState))>[
        ("an error", (harness) => harness.setRetryErrorMessage("Overloaded")),
        ("the session finishing", (harness) => harness.setBusy(false)),
      ]) {
        testWidgets("Jump to latest shows for $name alone, and leads to it", (tester) async {
          await pumpStreaming(tester);
          transcriptArea(tester).selectAll();
          await tester.pump();
          await tester.pump();
          expect(find.byKey(_jumpToLatestKey), findsNothing);
          change(harnessOf(tester));
          await tester.pump();
          expect(find.byKey(_jumpToLatestKey), findsOneWidget);
          await tester.tap(find.byKey(_jumpToLatestKey));
          await stream(tester, words: 3);
          expect(transcriptArea(tester).selectedText, isNull);
          expectCaughtUp(tester);
        }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
      }

      testWidgets("sending a message shows it", (tester) async {
        await holdSelection(tester, prefix: older);
        harnessOf(tester).sendDirectly(_textSubmission(promptId: "prm_sent", text: "Sent meanwhile"));
        await stream(tester, words: 3);
        expect(transcriptArea(tester).selectedText, isNull);
        expect(find.text("Sent meanwhile"), findsOneWidget);
        expectCaughtUp(tester);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

      testWidgets("coming back to the latest edge with it scrolled out of view", (tester) async {
        await pumpStreaming(tester);
        await stream(tester, words: 120);
        Future<void> scroll(double dy) async {
          await tester.dragFrom(const Offset(20, 300), Offset(0, dy));
          await tester.pumpAndSettle();
        }

        while (find.text(older).evaluate().isEmpty || tester.getTopLeft(shown(older)).dy < 100) {
          await scroll(200);
        }
        await tester.longPress(shown(older));
        await tester.pumpAndSettle();
        await tester.tap(find.text("Select text"));
        await tester.pumpAndSettle();
        expect(transcriptArea(tester).selectedText, older);

        await scroll(-100);
        expect(transcriptArea(tester).selectedText, older);
        for (var i = 0; i < 30 && _position(tester).pixels > 0; i++) {
          await scroll(-200);
        }
        await stream(tester, words: 3);
        expect(transcriptArea(tester).selectedText, isNull);
        expectCaughtUp(tester);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

      testWidgets("leaving and reopening the chat with it open", (tester) async {
        await holdSelection(tester, prefix: start);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await pumpStreaming(tester);
        expect(transcriptArea(tester).selectedText, isNull);
        expectCaughtUp(tester);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    });

    testWidgets("Jump to latest hides under a menu, and shows as it closes with the reply over", (tester) async {
      await pumpStreaming(tester);
      await selectText(tester, prefix: older);
      await stream(tester, words: 3);
      final pill = find.byKey(_jumpToLatestKey);
      expect(pill, findsOneWidget);

      await tester.longPress(shown(older));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(pill, findsNothing, reason: "as the menu opens, with nothing new arriving");
      await stream(tester, words: 3);
      harnessOf(tester).setBusy(false);
      await tester.pump(const Duration(seconds: 1));
      expect(pill, findsNothing);

      await tester.tapAt(const Offset(5, 5));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text("Copy selected text"), findsNothing);
      expect(transcriptArea(tester).selectedText, older);
      expect(pill, findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("selecting in a list already held hides the working row of work that ended", (tester) async {
      await _pumpTurns(tester, messages: messages);
      harnessOf(tester).setBusy(true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      await tester.dragFrom(const Offset(20, 300), const Offset(0, 60));
      await tester.pump(const Duration(seconds: 1));
      harnessOf(tester).setBusy(false);
      await tester.pump(const Duration(seconds: 1));
      bool workingShows() => Visibility.of(tester.element(find.byType(TranscriptWorkingRow)));
      expect(workingShows(), isTrue);
      transcriptArea(tester).selectAll();
      await tester.pump();
      await tester.pump();
      expect(workingShows(), isFalse);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("Cmd+C on a phone's keyboard keeps the selection", (tester) async {
      final copied = recordCopies(tester);
      await pumpStreaming(tester);
      await selectText(tester, prefix: older);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await stream(tester, words: 3);
      expect(copied, [older]);
      expect(transcriptArea(tester).selectedText, older);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("Copy without a selection copies the whole message as it stands", (tester) async {
      final copied = recordCopies(tester);
      await pumpStreaming(tester);
      await tester.longPress(shown(start));
      await tester.pump(const Duration(milliseconds: 400));
      final asShown = text;
      await stream(tester, words: 8);
      await tester.tap(find.text("Copy"));
      await stream(tester, words: 3);

      expect(copied, [asShown]);
      expectCaughtUp(tester);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    group("with a mouse", () {
      Future<void> pumpPointerStreaming(WidgetTester tester) async {
        text = start;
        await _pumpPointerTurns(tester, messages: messages);
        harnessOf(tester).setBusy(true);
        await stream(tester, words: 3);
      }

      testWidgets("a drag across messages stays on its words until a click clears it", (tester) async {
        await pumpPointerStreaming(tester);
        final drag = await tester.startGesture(
          tester.getTopLeft(shown(older)) + const Offset(1, 5),
          kind: PointerDeviceKind.mouse,
        );
        await stream(tester, words: 1);
        await drag.moveTo(tester.getTopLeft(shown(older)) + const Offset(60, 5));
        await stream(tester, words: 2);
        await drag.moveTo(tester.getTopRight(shown(start)) + const Offset(-1, 5));
        await stream(tester, words: 2);
        final selected = transcriptArea(tester).selectedText;
        expect(selected, startsWith("$older\nAnother prompt\n$start"));
        await drag.up();
        final top = tester.getTopLeft(shown(start)).dy;

        await stream(tester, words: 80);
        expect(transcriptArea(tester).selectedText, selected);
        expect(tester.getTopLeft(shown(start)).dy, top);

        await tester.tap(shown(older), kind: PointerDeviceKind.mouse);
        await stream(tester, words: 3);
        expect(transcriptArea(tester).selectedText, isNull);
        expectCaughtUp(tester);
      }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

      testWidgets("Escape drops it, and Cmd+C does not", (tester) async {
        await pumpPointerStreaming(tester);
        final word = tester.getTopLeft(shown(older)) + const Offset(20, 5);
        await tester.tapAt(word, kind: PointerDeviceKind.mouse);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(word, kind: PointerDeviceKind.mouse);
        await stream(tester, words: 9);
        expect(transcriptArea(tester).selectedText, "An");

        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await stream(tester, words: 2);
        expect(transcriptArea(tester).selectedText, "An");

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await stream(tester, words: 3);
        expect(transcriptArea(tester).selectedText, isNull);
        expectCaughtUp(tester);
      }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

      testWidgets("a click that selects nothing holds nothing", (tester) async {
        await pumpPointerStreaming(tester);
        await tester.tap(shown(older), kind: PointerDeviceKind.mouse);
        await stream(tester, words: 9);
        expectCaughtUp(tester);
      }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
    });
  });

  group("a turn that ends early", () {
    final prompt = _message(messageId: "prompt", role: "user", text: "Write a story", createdAtMs: 100);
    final reply = _message(messageId: "reply", role: "assistant", text: "Half a story", createdAtMs: 200);
    MessageWithParts ended({required MessageErrorKind kind}) => MessageWithParts(
      info: Message.error(
        id: reply.info.id,
        sessionID: "session-1",
        agent: null,
        modelID: null,
        providerID: null,
        errorName: "aborted",
        errorMessage: "Step interrupted",
        kind: kind,
        time: reply.info.time,
      ),
      parts: reply.parts,
    );

    Future<_SessionDetailMessageListHarnessState> pumpWorking(WidgetTester tester) async {
      final harness = await _pumpTurns(tester, messages: [prompt, reply]);
      harness.setBusy(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(TranscriptWorkingRow), findsOneWidget);
      return harness;
    }

    Future<void> expectStill(WidgetTester tester, {required double top}) async {
      for (var ms = 0; ms <= 300; ms += 20) {
        expect(
          tester.getTopLeft(find.text("Half a story")).dy,
          moreOrLessEquals(top, epsilon: 0.01),
          reason: "At $ms ms",
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    testWidgets("a stop keeps the streamed reply and grows Stopped in under it as Working folds away", (tester) async {
      final harness = await pumpWorking(tester);
      final top = tester.getTopLeft(find.text("Half a story")).dy;

      harness
        ..replaceMessages([prompt, ended(kind: MessageErrorKind.stopped)])
        ..setBusy(false);
      await tester.pump();
      await expectStill(tester, top: top);

      expect(find.byType(TranscriptWorkingRow), findsNothing);
      expect(find.text("Stopped", findRichText: true), findsOneWidget);
      expect(find.text("Step interrupted"), findsNothing);
      expect(
        tester.getTopLeft(find.text("Stopped", findRichText: true)).dy,
        greaterThan(tester.getBottomLeft(find.text("Half a story")).dy),
      );
    });

    testWidgets("a stop whose idle lands after its stopped row still holds the reply in place", (tester) async {
      final harness = await pumpWorking(tester);
      final top = tester.getTopLeft(find.text("Half a story")).dy;

      harness.replaceMessages([prompt, ended(kind: MessageErrorKind.stopped)]);
      await tester.pump();
      await expectStill(tester, top: top);
      harness.setBusy(false);
      await tester.pump();
      await expectStill(tester, top: top);

      expect(find.byType(TranscriptWorkingRow), findsNothing);
      expect(find.text("Stopped", findRichText: true), findsOneWidget);
    });

    testWidgets("a stop mid-stream grows Stopped in over frames, never in one jump", (tester) async {
      final harness = await _pumpTurns(tester, messages: [prompt, reply]);
      harness
        ..setBusy(true)
        ..updateStreamingText(partId: "reply-part", text: "Half a story");
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(TranscriptWorkingRow), findsNothing, reason: "streaming text already shows progress");
      final start = tester.getTopLeft(find.text("Half a story")).dy;

      harness
        ..replaceMessages([prompt, ended(kind: MessageErrorKind.stopped)])
        ..clearStreamingText()
        ..setBusy(false);
      await tester.pump();
      final rises = <double>[];
      for (var ms = 0; ms <= 300; ms += 16) {
        rises.add(start - tester.getTopLeft(find.text("Half a story")).dy);
        await tester.pump(const Duration(milliseconds: 16));
      }

      final lineHeight = tester.getSize(find.byType(ErrorMessageCard)).height;
      expect(rises.last, moreOrLessEquals(lineHeight, epsilon: 0.01), reason: "the line lands under the reply");
      for (var i = 1; i < rises.length; i++) {
        expect(rises[i], greaterThanOrEqualTo(rises[i - 1]), reason: "the reply only rises");
        expect(rises[i] - rises[i - 1], lessThan(lineHeight / 3), reason: "frame $i moves a fraction of the line");
      }
    });

    testWidgets("a failed turn keeps its streamed reply above the error", (tester) async {
      await _pumpTurns(
        tester,
        messages: [
          prompt,
          ended(kind: MessageErrorKind.failure),
        ],
      );

      expect(find.text("Half a story"), findsOneWidget);
      expect(
        tester.getTopLeft(find.text("Step interrupted")).dy,
        greaterThan(tester.getBottomLeft(find.text("Half a story")).dy),
      );
    });

    testWidgets("a turn that failed before any message shows its error alone", (tester) async {
      await _pumpTurns(
        tester,
        messages: [
          MessageWithParts(
            info: ended(kind: MessageErrorKind.failure).info,
            parts: const [],
          ),
        ],
      );

      expect(find.text("Step interrupted"), findsOneWidget);
    });
  });

  group("a turn a bridge stop cut off", () {
    final prompt = _message(messageId: "prompt", role: "user", text: "Write a story", createdAtMs: 100);
    final reply = _message(messageId: "reply", role: "assistant", text: "Half a story", createdAtMs: 200);
    final interruptedLine = find.textContaining(
      "Interrupted · Sesori's bridge stopped during this turn",
      findRichText: true,
    );
    final continueButton = find.widgetWithText(PregoButtonsSolid, "Continue");
    InterruptedTurnView shownAfter({required String messageId, required TurnContinueRefusal? refusal}) =>
        InterruptedTurnView.shown(
          afterMessageId: messageId,
          lineAfterMessageId: messageId,
          supersededStoppedIds: const {},
          continueRefusal: refusal,
        );

    testWidgets("ends the turn under its reply, and Continue sends", (tester) async {
      final harness = await _pumpTurns(tester, messages: [prompt, reply]);
      harness.setInterruptedTurn(shownAfter(messageId: "reply", refusal: null));
      await tester.pumpAndSettle();

      expect(interruptedLine, findsOneWidget);
      expect(
        tester.getTopLeft(interruptedLine).dy,
        greaterThan(tester.getBottomLeft(find.text("Half a story")).dy),
      );
      await tester.tap(continueButton);
      await tester.pump();
      expect(harness.continueTaps, 1);
    });

    testWidgets("ends a turn cut off before any reply under its prompt", (tester) async {
      final harness = await _pumpTurns(tester, messages: [prompt]);
      harness.setInterruptedTurn(shownAfter(messageId: "prompt", refusal: null));
      await tester.pumpAndSettle();

      expect(interruptedLine, findsOneWidget);
      expect(continueButton, findsOneWidget);
      expect(
        tester.getTopLeft(interruptedLine).dy,
        greaterThan(tester.getBottomLeft(find.text("Write a story")).dy),
      );
    });

    testWidgets("draws no Stopped line for a stopped row the Interrupted line replaces", (tester) async {
      final stopped = MessageWithParts(
        info: Message.error(
          id: reply.info.id,
          sessionID: "session-1",
          agent: null,
          modelID: null,
          providerID: null,
          errorName: "aborted",
          errorMessage: "Step interrupted",
          kind: MessageErrorKind.stopped,
          time: reply.info.time,
        ),
        parts: reply.parts,
      );
      final harness = await _pumpTurns(tester, messages: [prompt, stopped]);
      harness.setInterruptedTurn(
        const InterruptedTurnView.shown(
          afterMessageId: "reply",
          lineAfterMessageId: "reply",
          supersededStoppedIds: {"reply"},
          continueRefusal: null,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Half a story"), findsOneWidget);
      expect(find.text("Stopped", findRichText: true), findsNothing);
      expect(interruptedLine, findsOneWidget);
    });

    testWidgets("folds Continue away over frames while the line and the reply stay", (tester) async {
      final harness = await _pumpTurns(tester, messages: [prompt, reply]);
      harness.setInterruptedTurn(shownAfter(messageId: "reply", refusal: null));
      await tester.pumpAndSettle();
      final lineTop = tester.getTopLeft(interruptedLine).dy;
      final replyTop = tester.getTopLeft(find.text("Half a story")).dy;
      final buttonHeight = tester.getSize(continueButton).height;

      harness.setInterruptedTurn(
        shownAfter(messageId: "reply", refusal: TurnContinueRefusal.promptPending),
      );
      await tester.pump();
      final drops = <double>[];
      for (var ms = 0; ms <= 300; ms += 16) {
        drops.add(tester.getTopLeft(interruptedLine).dy - lineTop);
        expect(
          tester.getTopLeft(find.text("Half a story")).dy - replyTop,
          moreOrLessEquals(drops.last, epsilon: 0.01),
          reason: "the reply moves with the line",
        );
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(continueButton, findsNothing);
      expect(interruptedLine, findsOneWidget);
      for (var i = 1; i < drops.length; i++) {
        expect(drops[i] - drops[i - 1], lessThan(buttonHeight / 3), reason: "frame $i moves a fraction of the button");
      }
    });

    testWidgets("an open edit dims Continue, and each tap says why it waits", (tester) async {
      final harness = await _pumpTurns(tester, messages: [prompt, reply]);
      harness.setInterruptedTurn(shownAfter(messageId: "reply", refusal: TurnContinueRefusal.editOpen));
      await tester.pumpAndSettle();

      final opacity = tester.widget<AnimatedOpacity>(
        find.ancestor(of: continueButton, matching: find.byType(AnimatedOpacity)).first,
      );
      expect(opacity.opacity, 0.6);
      for (var tap = 1; tap <= 2; tap++) {
        await tester.tap(continueButton);
        await tester.pump();
        expect(harness.continueTaps, tap);
        expect(find.text("Finish or cancel your edit first."), findsOneWidget, reason: "tap $tap");
        await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
      }
    });

    testWidgets("a tap on Continue while it folds away says why", (tester) async {
      final harness = await _pumpTurns(tester, messages: [prompt, reply]);
      harness.setInterruptedTurn(shownAfter(messageId: "reply", refusal: null));
      await tester.pumpAndSettle();

      harness.setInterruptedTurn(
        shownAfter(messageId: "reply", refusal: TurnContinueRefusal.promptPending),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(continueButton, warnIfMissed: false);
      await tester.pump();

      expect(harness.continueTaps, 1);
      expect(find.text("Your message is already on its way."), findsOneWidget);
      await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    });

    testWidgets("after Continue, its prompt and the Working row ease in with no frame jumping", (tester) async {
      final harness = await _pumpTurns(tester, messages: [prompt, reply]);
      harness.setInterruptedTurn(shownAfter(messageId: "reply", refusal: null));
      await tester.pumpAndSettle();
      var lineTop = tester.getTopLeft(interruptedLine).dy;

      harness
        ..setInterruptedTurn(shownAfter(messageId: "reply", refusal: TurnContinueRefusal.promptPending))
        ..sendDirectly(
          _textSubmission(promptId: "prm_continue", text: SessionDetailCubit.continueInterruptedTurnPrompt),
        );
      await tester.pump();
      for (var ms = 0; ms <= 1000; ms += 16) {
        if (ms == 160) harness.setBusy(true);
        if (ms == 320) harness.acceptSendingSubmission();
        await tester.pump(const Duration(milliseconds: 16));
        final top = tester.getTopLeft(interruptedLine).dy;
        // The three-line Continue prompt eases the transcript up about 100 px,
        // so its fastest frames move about 14 px; a jump moves it all at once.
        expect((top - lineTop).abs(), lessThan(16), reason: "the transcript glides at $ms ms");
        lineTop = top;
      }
      expect(find.byType(TranscriptWorkingRow), findsOneWidget);
    });

    testWidgets("offers no Continue once a later turn follows", (tester) async {
      final harness = await _pumpTurns(tester, messages: [prompt, reply]);
      harness.setInterruptedTurn(
        shownAfter(messageId: "reply", refusal: TurnContinueRefusal.laterTurn),
      );
      await tester.pumpAndSettle();

      expect(interruptedLine, findsOneWidget);
      expect(continueButton, findsNothing);
    });
  });

  group("a failed turn", () {
    final prompt = _message(messageId: "prompt", role: "user", text: "Write a story", createdAtMs: 100);
    const error = MessageWithParts(
      info: Message.error(
        id: "error",
        sessionID: "session-1",
        agent: null,
        modelID: null,
        providerID: null,
        errorName: "api_error",
        errorMessage: "API Error: Connection closed mid-response.",
        time: null,
      ),
      parts: [],
    );
    final errorText = find.text("API Error: Connection closed mid-response.");
    final continueButton = find.widgetWithText(PregoButtonsSolid, "Continue");

    testWidgets("offers Continue under its error, and a tap sends", (tester) async {
      final harness = await _pumpTurns(tester, messages: [prompt, error]);
      expect(continueButton, findsNothing);
      harness.setFailedTurn(const FailedTurnView.shown(messageId: "error", continueRefusal: null));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(continueButton).dy, greaterThan(tester.getBottomLeft(errorText).dy));
      await tester.tap(continueButton);
      await tester.pump();
      expect(harness.continueTaps, 1);
    });

    testWidgets("folds Continue in and away over frames, and a tap meanwhile says why", (tester) async {
      final harness = await _pumpTurns(tester, messages: [prompt, error]);
      Future<void> glides({required FailedTurnView turn, required bool taps}) async {
        harness.setFailedTurn(turn);
        await tester.pump();
        var top = tester.getTopLeft(errorText).dy;
        for (var ms = 0; ms <= 400; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          if (taps && ms == 48) {
            await tester.tap(continueButton, warnIfMissed: false);
            await tester.pump();
            expect(find.text("Auto continuation on"), findsOneWidget);
          }
          final next = tester.getTopLeft(errorText).dy;
          expect((next - top).abs(), lessThan(16), reason: "the error glides at $ms ms");
          top = next;
        }
      }

      await glides(
        turn: const FailedTurnView.shown(messageId: "error", continueRefusal: null),
        taps: false,
      );
      expect(continueButton, findsOneWidget);
      await glides(
        turn: const FailedTurnView.shown(messageId: "error", continueRefusal: TurnContinueRefusal.autoContinuing),
        taps: true,
      );
      expect(continueButton, findsNothing);
      expect(errorText, findsOneWidget);
      await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    });

    testWidgets("a detached reader's tap names the turn it sits under, not a newer failed one, and gets an answer", (
      tester,
    ) async {
      final harness = await _pumpTurns(
        tester,
        messages: [
          ..._page(prefix: "older", count: 20),
          prompt,
          error,
        ],
      );
      harness.setFailedTurn(const FailedTurnView.shown(messageId: "error", continueRefusal: null));
      await tester.pumpAndSettle();
      // Just far enough to detach with the button still in view.
      await tester.drag(find.byKey(_listViewKey), const Offset(0, 45));
      await tester.pumpAndSettle();
      expect(find.byKey(_jumpToLatestKey), findsOneWidget);
      expect(continueButton, findsOneWidget);

      harness
        ..appendNewestMessage(_message(messageId: "later", role: "user", text: "Go on", createdAtMs: 200))
        ..appendNewestMessage(error.copyWith(info: error.info.copyWith(id: "later-error")))
        ..setFailedTurn(const FailedTurnView.shown(messageId: "later-error", continueRefusal: null));
      await tester.pumpAndSettle();
      expect(continueButton, findsOneWidget);
      await tester.tap(continueButton);
      await tester.pump();

      expect(harness.continueTaps, 1);
      expect(find.text("This answer was already continued."), findsOneWidget);
      await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
      expect(find.byKey(_jumpToLatestKey), findsNothing, reason: "the reader is back at the newest rows");
    });
  });

  group("a fork's Forked from line", () {
    const origin = SessionForkOrigin(sessionId: "origin", title: "Math Utilities Summary");
    final forkedFromLine = find.byKey(const ValueKey("forked-from-row"));

    testWidgets("shows above the oldest message only once no older page is left", (tester) async {
      final key = GlobalKey<_SessionDetailMessageListHarnessState>();
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          key: key,
          initialMessages: _page(prefix: "newest", count: 2),
          initialStreamingText: const {},
          forkedFrom: origin,
          onLoadOlderMessages: () => Completer<void>().future,
        ),
      );
      await tester.pumpAndSettle();
      expect(forkedFromLine, findsNothing);

      key.harness.prependOlderMessages(older: _page(prefix: "oldest", count: 1), hasOlderMessages: false);
      await tester.pumpAndSettle();

      expect(find.text("Forked from Math Utilities Summary"), findsOneWidget);
      expect(
        tester.getBottomLeft(forkedFromLine).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.text("oldest message 0")).dy),
      );
    });

    testWidgets("shows for a fork only", (tester) async {
      await _pumpTurns(tester, messages: _page(prefix: "turn", count: 2));

      expect(forkedFromLine, findsNothing);
    });

    testWidgets("a tap returns to the origin", (tester) async {
      final opened = <(String, String?)>[];
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: _page(prefix: "turn", count: 1),
          initialStreamingText: const {},
          forkedFrom: origin,
          onOpenForkOrigin: ({required sessionId, required sessionTitle}) => opened.add((sessionId, sessionTitle)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(forkedFromLine);
      await tester.pump();

      expect(opened, [("origin", "Math Utilities Summary")]);
    });

    testWidgets("a deleted untitled origin leaves plain text", (tester) async {
      final opened = <String>[];
      await tester.pumpWidget(
        _SessionDetailMessageListHarness(
          initialMessages: _page(prefix: "turn", count: 1),
          initialStreamingText: const {},
          forkedFrom: const SessionForkOrigin(sessionId: null, title: null),
          onOpenForkOrigin: ({required sessionId, required sessionTitle}) => opened.add(sessionId),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Forked from an untitled session"), findsOneWidget);
      expect(tester.widget(forkedFromLine), isNot(isA<TextButton>()), reason: "Plain text, not a dimmed button.");
      await tester.tap(forkedFromLine, warnIfMissed: false);
      await tester.pump();
      expect(opened, isEmpty);
    });
  });

  testWidgets("Edit and resend on a follow-up sent mid-turn says why it cannot be edited", (tester) async {
    final refusals = <MessageEditRefusal?>[];
    await tester.pumpWidget(
      _SessionDetailMessageListHarness(
        initialMessages: [
          _message(messageId: "opener", role: "user", text: "Fix the build"),
          _message(messageId: "follow-up", role: "user", text: "Also the tests"),
        ],
        initialStreamingText: const {},
        onEditMessage: ({required message, required refusal}) => refusals.add(refusal),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.text("Also the tests"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Edit and resend"));
    await tester.pumpAndSettle();

    expect(refusals, [MessageEditRefusal.sentMidTurn]);
  });

  testWidgets(
    "a right-click offers Edit and resend on a prompt and not on a reply",
    (tester) async {
      final edits = <String>[];
      await tester.pumpWidget(
        PregoInteractionScope(
          mode: PregoInteractionMode.pointer,
          child: _presented(
            createPendingPageCubit: _unusedPage,
            child: _SessionDetailMessageListHarness(
              initialMessages: [
                _message(messageId: "prompt", role: "user", text: "Fix the build"),
                _message(messageId: "reply", role: "assistant", text: "Fixed it"),
              ],
              initialStreamingText: const {},
              onEditMessage: ({required message, required refusal}) => edits.add(message.info.id),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> rightClick(String text) async {
        await tester.tapAt(tester.getCenter(find.text(text)), buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
        await tester.pumpAndSettle();
      }

      await rightClick("Fix the build");
      await tester.tap(find.text("Edit and resend"));
      await tester.pumpAndSettle();
      expect(edits, ["prompt"]);

      await rightClick("Fixed it");
      expect(find.text("Copy"), findsWidgets);
      expect(find.text("Edit and resend"), findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );
}

QueuedSessionSubmission _textSubmission({required String promptId, required String text}) =>
    QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: promptId,
      text: text,
      inputMode: ComposerInputMode.typed,
      attachments: const [],
      agent: null,
      agentModel: null,
      fastMode: false,
    );

/// Fails when the pins paint any surface wider than [width]: a band of the page
/// across the row rather than a halo hugging the bubble. Under a pointer the
/// rows' fade over the top edge's first 10 pixels spans the row, so it is
/// allowed [besideTopEdge].
PaintPattern _paintsNothingWiderThan({required double width, required bool besideTopEdge}) =>
    paints..everything((method, arguments) {
      final rect = switch ((method, arguments.firstOrNull)) {
        (#drawRect, final Rect rect) => rect,
        (#drawRRect, final RRect rrect) => rrect.outerRect,
        _ => null,
      };
      if (rect == null || rect.width <= width + 0.5) return true;
      if (besideTopEdge && rect.top == 0 && rect.height == 10) return true;
      throw "painted $rect, ${rect.width} wide, wider than the halo's $width";
    });
