import "dart:async";
import "dart:math" as math;

import "package:collection/collection.dart";
import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/storage/composer_draft_storage.dart";
import "../api/storage/queued_message_storage.dart";
import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/models/sse_event.dart";
import "../foundation/models/composer/composer_attachment.dart";
import "../foundation/models/composer/composer_draft.dart";
import "../foundation/models/composer/question_draft.dart";
import "../foundation/models/composer/queued_session_submission.dart";
import "../foundation/models/composer/restored_submission.dart";

/// What waited in the bridge's queue of [sessionId] when it was stopped, and
/// whether that stop surely took it off the queue.
typedef StoppedPrompts = ({String sessionId, List<QueuedSessionPrompt> prompts, bool bridgeDropped});

/// Whether a stop of [sessionId] from outside its chat is [running] or answered.
typedef StopElsewhere = ({String sessionId, bool running});

/// One open chat, told apart by identity: a const one would be every chat's.
class OpenChatKey();

/// The words of each session its computer does not have yet: the composer's
/// draft, and the messages it has not accepted or has lost. A session id is unique across
/// accounts, profiles and computers, so it alone names them.
@lazySingleton
class ComposerDraftRepository({
  required final ComposerDraftStorage _storage,
  required final QueuedMessageStorage _queuedMessages,
  required final AuthSession _authSession,
  required final ConnectionService _connectionService,
}) {
  late final StreamSubscription<void> _accountEnds;
  late final StreamSubscription<AuthState> _authStates;

  /// The files each open chat last said it holds, by that chat's own key: a
  /// session can open again before its earlier screen closed.
  final Map<OpenChatKey, int> _openChatFileCounts = {};
  late final StreamSubscription<SseEvent> _events;
  final StreamController<StopElsewhere> _stops = StreamController.broadcast(sync: true);
  final StreamController<StoppedPrompts> _returned = StreamController.broadcast(sync: true);

  /// The files of the composers a session's end closed, in memory only.
  final Map<String, List<ComposerAttachment>> _attachments = {};
  bool _sessionEnded = false;

  /// Unsent picks, in memory only: they outlive the sheet and its chat, not
  /// the app.
  final Map<QuestionDraftKey, List<QuestionDraft>> _questionDrafts = {};

  this {
    // The words belong to the account that typed them: logging out drops them,
    // so the next account's chats never open with them.
    _accountEnds = _authSession.accountEnded.listen((_) {
      _attachments.clear();
      _questionDrafts.clear();
      unawaited(_clearStored());
    });
    _authStates = _authSession.authStateStream.listen(
      (state) => _sessionEnded = state is AuthUnauthenticated && state.sessionEnded,
    );
    _events = _connectionService.events.listen((event) {
      if (event.data case SesoriSessionDeleted(:final info)) {
        _attachments.remove(info.id);
        unawaited(clearForSession(sessionId: info.id));
        unawaited(_storage.clear(key: _sideQuestionKey(sessionId: info.id)));
        unawaited(_queuedMessages.write(sessionId: info.id, messages: const []));
      }
    });
  }

  Future<void> _clearStored() async {
    final (drafts, messages) = await (_storage.clearAll(), _queuedMessages.clearAll()).wait;
    if (drafts && messages) await _authSession.confirmReplacedAccountCleared();
  }

  /// How many files the chats hold in messages their computer doesn't have yet:
  /// the open ones, and those a session's end closed. Only their words are
  /// stored, so closing the app drops the files.
  int get unsentFileCount =>
      _openChatFileCounts.values.sum +
      _attachments.values.expand((files) => files).where((file) => file is! ComposerHostFileAttachment).length;

  /// Takes over how many files the open chat [chatKey] holds now, until
  /// [forgetUnsentFiles].
  void setUnsentFiles({required OpenChatKey chatKey, required int count}) => _openChatFileCounts[chatKey] = count;

  void forgetUnsentFiles({required OpenChatKey chatKey}) => _openChatFileCounts.remove(chatKey);

  /// Reads what earlier launches stored, once at launch and before a composer
  /// opens.
  Future<void> load() => (_storage.load(), _queuedMessages.load()).wait;

  ComposerDraft readForSession({required String sessionId}) => switch (_storage.read(key: sessionId)) {
    null => ComposerDraft.typed(text: ""),
    StoredComposerDraft(:final text, :final voiceSpans) => ComposerDraft(
      text: text,
      voiceSpans: [for (final span in voiceSpans) VoiceOriginSpan(start: span.start, end: span.end)],
    ),
  };

  /// Names [question] as the open account and computer ask it now. Take it when
  /// the sheet opens: either may have changed by the time it closes.
  QuestionDraftKey questionKey({required SesoriQuestionAsked question}) => (
    accountId: _accountId,
    bridgeId: _connectionService.currentStatus.targetBridgeId,
    // Where it shows says nothing about what is asked.
    question: question.copyWith(displaySessionId: null),
  );

  String? get _accountId => switch (_authSession.currentState) {
    AuthAuthenticated(:final user) => user.id,
    AuthInitial() || AuthUnauthenticated() || AuthAuthenticating() || AuthFailed() => null,
  };

  /// The unsent picks kept under [key], one per question.
  List<QuestionDraft>? readQuestion({required QuestionDraftKey key}) => _questionDrafts[key];

  void keepQuestion({required QuestionDraftKey key, required List<QuestionDraft> drafts}) {
    // Signing out already dropped that account's picks.
    if (key.accountId == _accountId) _questionDrafts[key] = drafts;
  }

  void clearQuestion({required QuestionDraftKey key}) => _questionDrafts.remove(key);

  /// Returns whether [draft] reached the device.
  Future<bool> saveForSession({required String sessionId, required ComposerDraft draft}) => draft.text.trim().isEmpty
      ? clearForSession(sessionId: sessionId)
      : _storage.write(
          key: sessionId,
          draft: StoredComposerDraft(
            text: draft.text,
            voiceSpans: [for (final span in draft.voiceSpans) StoredVoiceSpan(start: span.start, end: span.end)],
          ),
        );

  Future<bool> clearForSession({required String sessionId}) => _storage.clear(key: sessionId);

  /// Keeps what a chat's composer holds as the chat closes, if it closes because
  /// the session ended under the user. [draft] is null when the stored one
  /// already says it all. Leaving a chat any other way drops its files.
  void keepIfSessionEnded({
    required String sessionId,
    required ComposerDraft? draft,
    required List<ComposerAttachment> attachments,
  }) {
    if (!_sessionEnded) return;
    if (draft != null) unawaited(saveForSession(sessionId: sessionId, draft: draft));
    if (attachments.isNotEmpty) _attachments[sessionId] = attachments;
  }

  /// Hands the files [keepIfSessionEnded] kept to the chat's next composer.
  List<ComposerAttachment> takeAttachments({required String sessionId}) => _attachments.remove(sessionId) ?? const [];

  static String _sideQuestionKey({required String sessionId}) => "side-chat:$sessionId";

  /// The question typed in [sessionId]'s side chat and not asked yet.
  String readSideQuestion({required String sessionId}) =>
      _storage.read(key: _sideQuestionKey(sessionId: sessionId))?.text ?? "";

  /// An answer can fail after the user signed out, whose words are gone then.
  Future<void> saveSideQuestion({required String sessionId, required String text}) async {
    if (_authSession.currentState is AuthUnauthenticated) return;
    final key = _sideQuestionKey(sessionId: sessionId);
    await (text.trim().isEmpty
        ? _storage.clear(key: key)
        : _storage.write(
            key: key,
            draft: StoredComposerDraft(text: text, voiceSpans: const []),
          ));
  }

  /// The messages of [sessionId] its computer does not have, oldest first.
  List<RestoredSubmission> readQueued({required String sessionId}) => [
    for (final message in _queuedMessages.read(sessionId: sessionId))
      RestoredSubmission(
        submission: _submission(message: message),
        queuedAt: DateTime.fromMillisecondsSinceEpoch(message.queuedAt),
        delivery: switch (message) {
          // An accepted one was sent; should its time be missing, it was not
          // before it was queued.
          StoredQueuedMessage(accepted: true, :final firstSentAt, :final queuedAt, :final removalUnclear) =>
            AcceptedDelivery(
              sentAt: DateTime.fromMillisecondsSinceEpoch(firstSentAt ?? queuedAt),
              removalUnclear: removalUnclear,
            ),
          StoredQueuedMessage(:final firstSentAt?) => UnconfirmedDelivery(
            sentAt: DateTime.fromMillisecondsSinceEpoch(firstSentAt),
          ),
          StoredQueuedMessage(firstSentAt: null) => const NeverSentDelivery(),
        },
      ),
  ];

  /// The [prompt] a bridge queue lists as a message of this app's own, to be
  /// sent with what the composer shows, as the list does not say what it was
  /// sent with. [attachments] are those the app still has.
  QueuedSessionSubmission bridgePromptSubmission({
    required QueuedSessionPrompt prompt,
    required List<ComposerAttachment> attachments,
    required String? agent,
    required AgentModel? agentModel,
    required bool fastMode,
  }) {
    final text = prompt.text ?? "";
    if (prompt.command case final command?) {
      return QueuedSessionSubmission.command(
        promptId: prompt.id,
        text: text,
        command: command,
        commandSource: prompt.commandSource,
        agent: agent,
        agentModel: agentModel,
        fastMode: fastMode,
      );
    }
    final words = unwrapDictatedText(text: text);
    final dictated = words != text && words.isNotEmpty;
    return QueuedSessionSubmission.text(
      promptId: prompt.id,
      text: dictated ? words : text,
      inputMode: dictated ? ComposerInputMode.voiceAssisted : ComposerInputMode.typed,
      attachments: attachments,
      missingAttachmentCount: math.max(0, prompt.attachmentCount - attachments.length),
      agent: agent,
      agentModel: agentModel,
      fastMode: fastMode,
    );
  }

  /// Keeps a message the user just sent, which has not left the app.
  Future<void> addQueued({
    required String sessionId,
    required QueuedSessionSubmission submission,
    required DateTime queuedAt,
  }) => _queuedMessages.write(
    sessionId: sessionId,
    messages: [
      ..._queuedMessages.read(sessionId: sessionId),
      _stored(
        submission: submission,
        queuedAt: queuedAt.millisecondsSinceEpoch,
        firstSentAt: null,
        accepted: false,
        removalUnclear: false,
      ),
    ],
  );

  /// Keeps messages the bridge accepted, or was still to get, ahead of the ones
  /// sent after them and behind those it accepted before. One already kept
  /// stays with the time it was first sent, which says how far back to look.
  /// Returns whether that reached the device.
  Future<bool> keepOwed({required String sessionId, required List<RestoredSubmission> messages}) {
    final promptIds = {for (final message in messages) message.submission.promptId};
    final stored = _queuedMessages.read(sessionId: sessionId);
    final storedSentAt = {for (final message in stored) message.promptId: message.firstSentAt};
    final removalUnclear = {
      for (final message in stored)
        if (message.removalUnclear) message.promptId,
      for (final message in messages)
        if (message.delivery case AcceptedDelivery(removalUnclear: true)) message.submission.promptId,
    };
    final others = [
      for (final message in stored)
        if (!promptIds.contains(message.promptId)) message,
    ];
    return _queuedMessages.write(
      sessionId: sessionId,
      messages: [
        ...others.where((message) => message.accepted),
        for (final RestoredSubmission(:submission, :queuedAt, :firstSentAt, :delivery) in messages)
          _stored(
            submission: submission,
            queuedAt: queuedAt.millisecondsSinceEpoch,
            firstSentAt: storedSentAt[submission.promptId] ?? firstSentAt?.millisecondsSinceEpoch,
            accepted: delivery is AcceptedDelivery,
            removalUnclear: removalUnclear.contains(submission.promptId),
          ),
        ...others.whereNot((message) => message.accepted),
      ],
    );
  }

  /// Records that the bridge accepted [promptId], unless a sign-out, the chat's
  /// deletion or the user dropped it meanwhile. It stays until the bridge lists
  /// it or the chat shows it, as a harness may still lose it.
  Future<void> markAccepted({required String sessionId, required String promptId}) async {
    final messages = _queuedMessages.read(sessionId: sessionId);
    if (!messages.any((message) => message.promptId == promptId)) return;
    await _queuedMessages.write(
      sessionId: sessionId,
      messages: [
        for (final message in messages) message.promptId == promptId ? message.copyWith(accepted: true) : message,
      ],
    );
  }

  /// Keeps the message [promptId] as [submission], a new one the user just
  /// sent in its place.
  Future<void> replaceQueued({
    required String sessionId,
    required String promptId,
    required QueuedSessionSubmission submission,
    required DateTime queuedAt,
  }) => _queuedMessages.write(
    sessionId: sessionId,
    messages: [
      for (final message in _queuedMessages.read(sessionId: sessionId))
        if (message.promptId == promptId)
          _stored(
            submission: submission,
            queuedAt: queuedAt.millisecondsSinceEpoch,
            firstSentAt: null,
            accepted: false,
            removalUnclear: false,
          )
        else
          message,
    ],
  );

  /// Records that [submission] is about to leave the app. Await it before
  /// sending: from then on a restart must not send the message by itself.
  Future<void> markSending({
    required String sessionId,
    required QueuedSessionSubmission submission,
    required DateTime sentAt,
  }) async {
    final messages = _queuedMessages.read(sessionId: sessionId);
    if (!messages.any((message) => message.promptId == submission.promptId)) return;
    final marked = await _queuedMessages.write(
      sessionId: sessionId,
      messages: [
        for (final message in messages)
          if (message.promptId == submission.promptId)
            _stored(
              submission: submission,
              queuedAt: message.queuedAt,
              firstSentAt: message.firstSentAt ?? sentAt.millisecondsSinceEpoch,
              accepted: false,
              removalUnclear: false,
            )
          else
            message,
      ],
    );
    // The device may still hold it as never sent. Rather lose it with the app
    // than have a restart send it by itself.
    if (!marked) await removeQueued(sessionId: sessionId, promptIds: {submission.promptId});
  }

  /// Forgets messages the bridge listed, the chat showed, or that were removed
  /// or returned to the composer. It writes even when they are gone from memory already, as the write that
  /// dropped them may have failed.
  Future<void> removeQueued({required String sessionId, required Set<String> promptIds}) => _queuedMessages.write(
    sessionId: sessionId,
    messages: [
      for (final message in _queuedMessages.read(sessionId: sessionId))
        if (!promptIds.contains(message.promptId)) message,
    ],
  );

  /// The sends still running per chat, also those of a screen already closed.
  final Map<String, Future<void>> _runningSends = {};

  Future<void>? runningSend({required String sessionId}) => _runningSends[sessionId];

  void trackSend({required String sessionId, required Future<void> send}) {
    _runningSends[sessionId] = send;
    unawaited(
      send.whenComplete(() {
        if (identical(_runningSends[sessionId], send)) unawaited(_runningSends.remove(sessionId));
      }),
    );
  }

  static StoredQueuedMessage _stored({
    required QueuedSessionSubmission submission,
    required int queuedAt,
    required int? firstSentAt,
    required bool accepted,
    required bool removalUnclear,
  }) => StoredQueuedMessage(
    promptId: submission.promptId,
    text: submission.text,
    dictated: switch (submission.inputMode) {
      ComposerInputMode.typed => false,
      ComposerInputMode.voiceAssisted => true,
    },
    command: submission.command,
    commandSource: submission.commandSource,
    agent: submission.agent,
    agentModel: submission.agentModel,
    fastMode: submission.fastMode,
    attachmentCount: submission.attachments.length + submission.missingAttachmentCount,
    queuedAt: queuedAt,
    firstSentAt: firstSentAt,
    accepted: accepted,
    removalUnclear: removalUnclear,
  );

  static QueuedSessionSubmission _submission({required StoredQueuedMessage message}) => switch (message.command) {
    null => QueuedSessionSubmission.text(
      promptId: message.promptId,
      text: message.text,
      inputMode: message.dictated ? ComposerInputMode.voiceAssisted : ComposerInputMode.typed,
      attachments: const [],
      missingAttachmentCount: message.attachmentCount,
      agent: message.agent,
      agentModel: message.agentModel,
      fastMode: message.fastMode,
    ),
    final command => QueuedSessionSubmission.command(
      promptId: message.promptId,
      text: message.text,
      command: command,
      commandSource: message.commandSource,
      agent: message.agent,
      agentModel: message.agentModel,
      fastMode: message.fastMode,
    ),
  };

  /// The stops sent from outside a session's chat, each before it is sent and
  /// again once it is answered and [returnedElsewhere] has what it returned.
  Stream<StopElsewhere> get stopsElsewhere => _stops.stream;

  /// What a stop outside the chat put into the stored draft, for an open chat,
  /// whose composer no longer reads that draft.
  Stream<StoppedPrompts> get returnedElsewhere => _returned.stream;

  void announceStop({required String sessionId, required bool running}) =>
      _stops.add((sessionId: sessionId, running: running));

  void announceReturned({
    required String sessionId,
    required List<QueuedSessionPrompt> prompts,
    required bool bridgeDropped,
  }) => _returned.add((sessionId: sessionId, prompts: prompts, bridgeDropped: bridgeDropped));

  @disposeMethod
  Future<void> dispose() async {
    await _accountEnds.cancel();
    await _stops.close();
    await _returned.close();
    await _authStates.cancel();
    await _events.cancel();
  }
}
