import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/storage/composer_draft_storage.dart";
import "../api/storage/queued_message_storage.dart";
import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/sse_event.dart";
import "../foundation/models/composer/composer_draft.dart";
import "../foundation/models/composer/queued_session_submission.dart";
import "../foundation/models/composer/restored_submission.dart";

/// The words of each session its computer does not have yet: the composer's
/// draft, and the messages sent but not accepted. A session id is unique across
/// accounts, profiles and computers, so it alone names them.
@lazySingleton
class ComposerDraftRepository({
  required final ComposerDraftStorage _storage,
  required final QueuedMessageStorage _queuedMessages,
  required final AuthSession _authSession,
  required final ConnectionService _connectionService,
}) {
  late final StreamSubscription<AuthState> _authStates;
  late final StreamSubscription<SseEvent> _events;

  this {
    // The words belong to the account that typed them: signing out drops them,
    // so the next account's chats never open with them.
    _authStates = _authSession.authStateStream.listen((state) {
      if (state is! AuthUnauthenticated) return;
      _storage.clearAll();
      unawaited(_queuedMessages.clearAll());
    });
    _events = _connectionService.events.listen((event) {
      if (event.data case SesoriSessionDeleted(:final info)) {
        clearForSession(sessionId: info.id);
        unawaited(_queuedMessages.write(sessionId: info.id, messages: const []));
      }
    });
  }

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

  void saveForSession({required String sessionId, required ComposerDraft draft}) {
    _save(key: sessionId, draft: draft);
  }

  void clearForSession({required String sessionId}) => _storage.clear(key: sessionId);

  void _save({required String key, required ComposerDraft draft}) {
    if (draft.text.trim().isEmpty) {
      _storage.clear(key: key);
    } else {
      _storage.write(
        key: key,
        draft: StoredComposerDraft(
          text: draft.text,
          voiceSpans: [for (final span in draft.voiceSpans) StoredVoiceSpan(start: span.start, end: span.end)],
        ),
      );
    }
  }

  /// The messages of [sessionId] its computer has not accepted, oldest first.
  List<RestoredSubmission> readQueued({required String sessionId}) => [
    for (final message in _queuedMessages.read(sessionId: sessionId))
      RestoredSubmission(
        submission: _submission(message: message),
        queuedAt: DateTime.fromMillisecondsSinceEpoch(message.queuedAt),
        firstSentAt: switch (message.firstSentAt) {
          null => null,
          final sentAt => DateTime.fromMillisecondsSinceEpoch(sentAt),
        },
      ),
  ];

  /// Keeps a message the user just sent, which has not left the app.
  Future<void> addQueued({
    required String sessionId,
    required QueuedSessionSubmission submission,
    required DateTime queuedAt,
  }) => _queuedMessages.write(
    sessionId: sessionId,
    messages: [
      ..._queuedMessages.read(sessionId: sessionId),
      _stored(submission: submission, queuedAt: queuedAt.millisecondsSinceEpoch, firstSentAt: null),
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
            )
          else
            message,
      ],
    );
    // The device may still hold it as never sent. Rather lose it with the app
    // than have a restart send it by itself.
    if (!marked) await removeQueued(sessionId: sessionId, promptIds: {submission.promptId});
  }

  /// Forgets messages that were accepted, removed or returned to the composer.
  /// It writes even when they are gone from memory already, as the write that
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
    attachmentCount: submission.attachments.length,
    queuedAt: queuedAt,
    firstSentAt: firstSentAt,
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

  @disposeMethod
  Future<void> dispose() async {
    await _authStates.cancel();
    await _events.cancel();
  }
}
