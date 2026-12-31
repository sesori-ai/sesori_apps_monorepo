import "dart:async";
import "dart:math" as math;
import "dart:typed_data";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show KeyedParallelLock, ParallelLock;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show Log, PluginSessionHistoryBusyException, PluginSessionUnrestorableException;
import "package:sesori_shared/sesori_shared.dart";

import "../api/attachment_spill_storage.dart";
import "../api/models/archived_session_file_dto.dart";
import "../auth/bridge_id_provider.dart";
import "../repositories/attachment_thumbnail_builder.dart";
import "../repositories/catalog_import_repository.dart" show SessionBackendActivity;
import "../repositories/chat_history_repository.dart";
import "../repositories/models/history_window.dart";
import "../repositories/models/sesori_message.dart";
import "../repositories/models/session_running_turn_record.dart";
import "../repositories/models/stored_session.dart";
import "../repositories/models/tool_output_lookup.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_message_repository.dart";
import "../repositories/session_interruption_repository.dart";
import "../repositories/session_repository.dart";
import "session_mutation_dispatcher.dart";
import "session_options_service.dart";

sealed class const SessionAttachmentResult();

final class const SessionAttachmentFound({required final Uint8List bytes, required final String mime})
    extends SessionAttachmentResult;

final class const SessionAttachmentMissing() extends SessionAttachmentResult;

final class const SessionAttachmentUnsupported() extends SessionAttachmentResult;

final class const SessionAttachmentTooLarge() extends SessionAttachmentResult;

/// What an edit of a stored user message removes from the session, by the
/// shared prompt-turn rule.
sealed class const RewindRemoval();

/// The message opens the session's first turn, so the edit keeps no earlier
/// turn.
final class const RewindRemovalFirstTurn({
  /// The edited message and every later stored message, oldest first.
  required final List<String> removedMessageIds,
}) extends RewindRemoval;

/// The message opens a later turn, so the edit keeps every turn before it.
final class const RewindRemovalLaterTurn({
  /// The edited message and every later stored message, oldest first.
  required final List<String> removedMessageIds,
}) extends RewindRemoval;

/// The message does not open a turn: it is a follow-up, not a user message,
/// or not in the session's history.
final class const RewindRemovalNotTurnOpener() extends RewindRemoval;

/// Where a fork cuts its origin's history, by the shared prompt-turn rule.
sealed class const ForkBoundary();

/// The fork keeps the origin's conversation through [messageId], inclusive,
/// the last message of a finished turn.
final class const ForkBoundaryThroughMessage({required final String messageId}) extends ForkBoundary;

/// The fork keeps nothing: it forks before the origin's first turn.
final class const ForkBoundaryEmpty() extends ForkBoundary;

/// A fork after the latest finished turn found no finished turn.
final class const ForkBoundaryNothingToFork() extends ForkBoundary;

/// The named message is in the turn that is still running.
final class const ForkBoundaryTurnRunning() extends ForkBoundary;

/// The named message is not in the history, or does not open a turn when the
/// fork starts before it.
final class const ForkBoundaryNotBranchPoint() extends ForkBoundary;

/// The outcome of storing one finalized part whose delivery shape depends on
/// that write having landed.
sealed class const CapturedPartDelivery();

/// The part as stored, projected once per delivery mode.
final class const CapturedPartShapes({
  /// The released shape: bounded inline images, excess degraded to metadata.
  required final MessagePart inlinePart,

  /// The capable shape: stored images carry an identifier instead of bytes.
  required final MessagePart storedReferencePart,
}) extends CapturedPartDelivery;

/// The write did not land, so no reference may be advertised for it. The
/// fallback is bounded to the released inline-wire budget.
final class const CapturedPartUnavailable({required final MessagePart inlineFallbackPart}) extends CapturedPartDelivery;

/// A session whose stored pages changed under the clients that read them: a
/// background re-read's transcript landed, the backend newly refused to
/// restore the session, finalizing dead tool parts rewrote the store, or a
/// handoff request was marked not sent.
typedef SessionHistoryRefresh = ({
  String sessionId,

  /// The prompt defaults the re-read stored from the harness's history, as a
  /// blocking stale read would have returned them; `null` when it stored none.
  SessionPromptDefaults? replayedPromptDefaults,
});

typedef SessionMessagesPage = ({
  List<MessageWithParts> messages,
  int? nextCursor,
  SessionPromptDefaults? replayedPromptDefaults,

  /// Whether the store served this page while behind the harness, so newer
  /// messages may be missing. Only a store-only read, a read whose backfill
  /// the backend refused because it cannot restore the session, a read the
  /// backend cannot replay until the running turn ends, or a
  /// `backgroundRefresh` read served from the store while a re-read is due or
  /// already running, can report this.
  bool awaitingHarnessSync,

  /// How many of the session's user messages are older than [messages].
  int userMessagesBefore,

  /// The newest prompt older than [messages].
  SessionPromptBefore promptBefore,

  /// The plugin's explanation when the backend cannot restore the session, so
  /// it cannot be continued; `null` when nothing restricts it.
  String? cannotContinueMessage,
});

/// The single writer of the chat history store.
///
/// Every mutation runs through a per-session queue so writes for one session
/// never interleave, while unrelated sessions stay independent.
class ChatHistoryService({
  required final ChatHistoryRepository _chatHistoryRepository,
  required final SessionRepository _sessionRepository,
  required final AttachmentThumbnailBuilder _attachmentThumbnailBuilder,
  required final BridgeIdProvider _bridgeIdProvider,
  required final SessionInterruptionRepository _interruptions,
  required final SessionMutationDispatcher _mutations,
  required final SessionOptionsService _sessionOptions,
  required final SesoriAgentRepository _sesoriAgents,
  required final SesoriMessageRepository _sesoriMessages,
}) {
  final KeyedParallelLock<String> _writeLock = KeyedParallelLock<String>();
  final Map<String, Future<SessionPromptDefaults?>> _inFlightBackfills = {};
  final ParallelLock _thumbnailGenerationLock = ParallelLock(maxParallelOperations: 1);
  final StreamController<SessionHistoryRefresh> _historyRefreshes = StreamController<SessionHistoryRefresh>.broadcast();
  // Synchronous, so a marked request goes out before the send announces its
  // queue empty and its marker never drops out in between.
  final StreamController<MessageWithParts> _notSentRequests = StreamController<MessageWithParts>.broadcast(sync: true);

  /// The plugin's explanation for each session a background re-read found it
  /// cannot restore, served with its stored pages until a re-read succeeds.
  final Map<String, String> _cannotContinueMessages = {};
  final Set<Future<void>> _backgroundRefreshes = {};

  /// Sessions whose import waited for the running turn, re-read once it ends.
  final Set<String> _importsAwaitingTurnEnd = {};

  /// Each session re-read in the background after a read served it behind its
  /// harness, once its stored pages changed: the re-read transcript landed,
  /// the backend newly reported it cannot restore the session, or dead tool
  /// parts were finalized.
  Stream<SessionHistoryRefresh> get historyRefreshes => _historyRefreshes.stream;

  /// Each summary request [markHandoffNotSent] stamped, as stored, so open
  /// chats turn its marker at once instead of after a history reload.
  Stream<MessageWithParts> get notSentRequests => _notSentRequests.stream;

  /// The [window] of the session's messages, served from the store whenever
  /// it is known to be current and falling back to the backend otherwise.
  ///
  /// The store is preferred only when a backfill has completed *and* no
  /// backend activity has been observed past the captured watermark, so a
  /// session advanced outside Sesori still reads correctly.
  ///
  /// [storedOnly] hands the whole read to [_storedOnlyPage] instead, which
  /// answers from the store alone. Callers that cannot wake the harness —
  /// because it is disabled, needs authentication, or is slow right after a
  /// start — ask for that instead of a page they may never receive.
  ///
  /// [backgroundRefresh] callers refetch on [historyRefreshes]. A session
  /// that is behind its harness but was read before is served from the store
  /// at once for them. Opening it re-reads it in the background, after asking
  /// the harness, without starting it, whether it moved on; an older page
  /// leaves the re-read to the next open. Other callers wait for the re-read,
  /// and opening does not ask.
  Future<SessionMessagesPage> getSessionMessages({
    required String sessionId,
    required HistoryWindow window,
    required MessageAttachmentDelivery attachmentDelivery,
    required ToolOutputDelivery toolOutputDelivery,
    required bool storedOnly,
    required bool backgroundRefresh,
  }) async {
    final attachmentProjection = _attachmentProjectionFor(delivery: attachmentDelivery);
    if (storedOnly) {
      return await _storedOnlyPage(
        sessionId: sessionId,
        window: window,
        attachmentProjection: attachmentProjection,
        toolOutputDelivery: toolOutputDelivery,
      );
    }
    // Opening reads the newest messages. An older page or a load-through is
    // the reader scrolling back, where a re-read would only move the cursor.
    final opensSession = switch (window) {
      HistoryWindowAll() => true,
      HistoryWindowNewest(:final before) => before == null,
      HistoryWindowThrough() || HistoryWindowFrom() => false,
    };
    if (opensSession && backgroundRefresh) await _noticeBackendActivity(sessionId: sessionId);
    // The archive check, the freshness decision, and the read all run inside
    // the session queue, so they observe one state. Deciding outside it would
    // let queued work — an observed import, or a failed capture clearing
    // `syncedAt` — commit in between, and the caller would receive a
    // transcript the store already knew was stale.
    final activeBackfill = _inFlightBackfills[sessionId];
    // A re-read runs inside the session queue, so a queued read would wait out
    // its harness start. A session read before is served from the store.
    if (backgroundRefresh && activeBackfill != null) {
      final state = await _chatHistoryRepository.getSyncState(sessionId: sessionId);
      if (state?.syncedAt != null) {
        final stored = await _storedOnlyPage(
          sessionId: sessionId,
          window: window,
          attachmentProjection: attachmentProjection,
          toolOutputDelivery: toolOutputDelivery,
        );
        // An open joins the running backfill, so this reader is told when it
        // lands.
        return _servedBehindHarness(
          sessionId: sessionId,
          opensSession: opensSession,
          messages: stored.messages,
          nextCursor: stored.nextCursor,
          userMessagesBefore: stored.userMessagesBefore,
          promptBefore: stored.promptBefore,
        );
      }
    }
    final decided = await _enqueueRead(
      sessionId: sessionId,
      read: () async {
        // The audit file is authoritative only once the session is actually
        // archived. Export writes it *before* the archive flip, so a failed or
        // interrupted archive can leave a file for a session that is still
        // live — serving that would hide newer messages still in the store.
        final stored = await _sessionRepository.getStoredSession(sessionId: sessionId);
        if (stored == null) return null;
        final storageScope = _storageScopeFor(session: stored);
        if (stored.archivedAt != null) {
          final archived = await _chatHistoryRepository.getArchivedSessionMessages(
            sessionId: sessionId,
            storageScope: storageScope,
            window: window,
            attachmentProjection: attachmentProjection,
            toolOutputDelivery: toolOutputDelivery,
          );
          if (archived != null) return (page: archived, behindHarness: false);
        }

        final state = await _chatHistoryRepository.getSyncState(sessionId: sessionId);
        if (state == null || state.syncedAt == null) return null;
        final behindHarness = state.watermark < state.backendActivityAt;
        if (behindHarness && !backgroundRefresh) return null;
        final page = await _chatHistoryRepository.getSessionMessages(
          sessionId: sessionId,
          storageScope: storageScope,
          window: window,
          attachmentProjection: attachmentProjection,
          toolOutputDelivery: toolOutputDelivery,
        );
        return (page: page, behindHarness: behindHarness);
      },
    );
    if (decided case (:final page, behindHarness: true)) {
      // Waiting would hold the open on a harness start, and fail it when the
      // harness cannot start, so the reader gets the stored copy now.
      return _servedBehindHarness(
        sessionId: sessionId,
        opensSession: opensSession,
        messages: page.messages,
        nextCursor: page.nextCursor,
        userMessagesBefore: page.userMessagesBefore,
        promptBefore: page.promptBefore,
      );
    }
    if (decided case (:final page, behindHarness: false)) {
      final replayedPromptDefaults = activeBackfill == null ? null : await activeBackfill;
      // A store that stayed "fresh" across an abrupt bridge death still holds
      // the dead turn's open tool parts — no idle event ever fired and no
      // backfill will run. The page is already in memory, so detecting them is
      // free; only a page that actually contains one pays for a status read.
      if (!_containsUnfinishedPart(page: page)) {
        return _messagesPage(page: page, replayedPromptDefaults: replayedPromptDefaults);
      }
      if (!await _sweepUnlessTurnRunning(sessionId: sessionId)) {
        return _messagesPage(page: page, replayedPromptDefaults: replayedPromptDefaults);
      }
      final storageScope = await _requireStorageScope(sessionId: sessionId);
      final swept = await _enqueueRead(
        sessionId: sessionId,
        read: () => _chatHistoryRepository.getSessionMessages(
          sessionId: sessionId,
          storageScope: storageScope,
          window: window,
          attachmentProjection: attachmentProjection,
          toolOutputDelivery: toolOutputDelivery,
        ),
      );
      return _messagesPage(page: swept, replayedPromptDefaults: replayedPromptDefaults);
    }

    final SessionPromptDefaults? replayedPromptDefaults;
    try {
      replayedPromptDefaults = await _backfillSessionForRead(sessionId: sessionId);
    } on PluginSessionHistoryBusyException catch (error) {
      // A turn is running and its history can be imported only between
      // turns. The store holds what the live stream captured, and nothing is
      // written, so the turn's end re-reads it. Open tool parts belong to the
      // running turn, so there is nothing to sweep.
      Log.d("Session $sessionId is mid-turn; serving stored history until it ends (${error.message})");
      _importsAwaitingTurnEnd.add(sessionId);
      final stored = await _storedOnlyPage(
        sessionId: sessionId,
        window: window,
        attachmentProjection: attachmentProjection,
        toolOutputDelivery: toolOutputDelivery,
      );
      return (
        messages: stored.messages,
        nextCursor: stored.nextCursor,
        replayedPromptDefaults: null,
        awaitingHarnessSync: true,
        userMessagesBefore: stored.userMessagesBefore,
        promptBefore: stored.promptBefore,
        cannotContinueMessage: null,
      );
    } on PluginSessionUnrestorableException catch (error, stackTrace) {
      // The backend refuses to reopen the session as stored, so serve what the
      // store already holds with the plugin's explanation. Nothing is written:
      // the store stays stale, so a later open retries and recovers once the
      // backend can restore the session again.
      // The typed error's description keeps its cause and any local detail,
      // such as a missing folder's path.
      Log.w("Backend cannot restore session $sessionId; serving stored history", error, stackTrace);
      // No backfill will finalize a dead turn's open tool parts while the
      // session stays unrestorable, so sweep them here as the success path does.
      await _sweepUnlessTurnRunning(sessionId: sessionId);
      final stored = await _storedOnlyPage(
        sessionId: sessionId,
        window: window,
        attachmentProjection: attachmentProjection,
        toolOutputDelivery: toolOutputDelivery,
      );
      return (
        messages: stored.messages,
        nextCursor: stored.nextCursor,
        replayedPromptDefaults: null,
        awaitingHarnessSync: true,
        userMessagesBefore: stored.userMessagesBefore,
        promptBefore: stored.promptBefore,
        cannotContinueMessage: error.message,
      );
    }
    // A backend transcript reports no result for a tool whose turn died, so a
    // fresh backfill can import open tool parts that will never complete.
    await _sweepUnlessTurnRunning(sessionId: sessionId);
    final storageScope = await _requireStorageScope(sessionId: sessionId);
    // The backfill is itself queued, so this read lands after it and after
    // any capture that raced its fetch.
    final page = await _enqueueRead(
      sessionId: sessionId,
      read: () => _chatHistoryRepository.getSessionMessages(
        sessionId: sessionId,
        storageScope: storageScope,
        window: window,
        attachmentProjection: attachmentProjection,
        toolOutputDelivery: toolOutputDelivery,
      ),
    );
    return _messagesPage(page: page, replayedPromptDefaults: replayedPromptDefaults);
  }

  /// A stored page served behind the harness. Opening the session starts or
  /// joins a background re-read so [historyRefreshes] announces when the store
  /// lands. An older page does not: the announcement makes the open view reload
  /// its newest page, which would drop the history the reader just paged back
  /// to. The next open re-reads instead.
  SessionMessagesPage _servedBehindHarness({
    required String sessionId,
    required bool opensSession,
    required List<MessageWithParts> messages,
    required int? nextCursor,
    required int userMessagesBefore,
    required SessionPromptBefore promptBefore,
  }) {
    if (opensSession) _startBackgroundRefresh(sessionId: sessionId);
    return (
      messages: messages,
      nextCursor: nextCursor,
      replayedPromptDefaults: null,
      awaitingHarnessSync: true,
      userMessagesBefore: userMessagesBefore,
      promptBefore: promptBefore,
      cannotContinueMessage: _cannotContinueMessages[sessionId],
    );
  }

  void _startBackgroundRefresh({required String sessionId}) {
    final refresh = _refreshFromHarness(sessionId: sessionId);
    _backgroundRefreshes.add(refresh);
    unawaited(refresh.whenComplete(() => _backgroundRefreshes.remove(refresh)));
  }

  /// Has [reimportAfterTurn] re-read [sessionId] even if no read is made until
  /// its running turn ends.
  void expectReimportAfterTurn({required String sessionId}) => _importsAwaitingTurnEnd.add(sessionId);

  /// Whether the stored chat shows the user message sent as [promptId].
  Future<bool> hasUserPrompt({required String sessionId, required String promptId}) => _enqueueRead(
    sessionId: sessionId,
    read: () => _chatHistoryRepository.hasUserPrompt(sessionId: sessionId, promptId: promptId),
  );

  /// Whether the stored chat shows the user message [messageId].
  Future<bool> hasUserMessage({required String sessionId, required String messageId}) => _enqueueRead(
    sessionId: sessionId,
    read: () => _chatHistoryRepository.hasUserMessage(sessionId: sessionId, messageId: messageId),
  );

  /// Reads the transcript of [sessionId] from its harness now and announces it
  /// on [historyRefreshes]. A failure only leaves the stored one.
  Future<void> reimport({required String sessionId}) => _refreshFromHarness(sessionId: sessionId);

  /// Re-reads the session in the background when an import waited for the
  /// turn that just ended, or is still fetching, and announces it on
  /// [historyRefreshes].
  ///
  /// The plugin reports idle before the bridge has stored the turn's last
  /// events, so a read in that gap can import while those events wait behind
  /// it. That import never saw the reply's final text, keeps the live row
  /// beside the replayed one, and the text then fills the live row: the reply
  /// shows twice. So a fetching import is not joined; a fresh one runs after
  /// it and drops the live row the earlier import already covered.
  void reimportAfterTurn({required String sessionId}) {
    final awaited = _importsAwaitingTurnEnd.remove(sessionId);
    final inFlight = _inFlightBackfills[sessionId];
    if (inFlight != null) {
      _startRefreshAfter(sessionId: sessionId, inFlight: inFlight);
    } else if (awaited) {
      _startBackgroundRefresh(sessionId: sessionId);
    }
  }

  void _startRefreshAfter({required String sessionId, required Future<void> inFlight}) {
    // The in-flight import's own reader handles its failure.
    final refresh = inFlight
        .then<void>((_) {}, onError: (Object _) {})
        .then((_) => _refreshFromHarness(sessionId: sessionId));
    _backgroundRefreshes.add(refresh);
    unawaited(refresh.whenComplete(() => _backgroundRefreshes.remove(refresh)));
  }

  /// Waits for the background re-reads, which never throw, during shutdown.
  Future<void> drain() => Future.wait(_backgroundRefreshes.toList());

  Future<void> dispose() async {
    await _historyRefreshes.close();
    await _notSentRequests.close();
  }

  /// Re-reads a session a read served behind its harness, then announces it
  /// on [historyRefreshes]. A failure leaves the stored transcript, still
  /// marked behind, so the next read tries again. A backend that cannot
  /// restore the session is announced once, so an open view shows why, and
  /// again only when finalizing dead tool parts changes the stored transcript.
  Future<void> _refreshFromHarness({required String sessionId}) async {
    bool announce;
    SessionPromptDefaults? replayedPromptDefaults;
    try {
      replayedPromptDefaults = await _backfillSessionForRead(sessionId: sessionId);
      _cannotContinueMessages.remove(sessionId);
      announce = true;
    } on PluginSessionUnrestorableException catch (error, stackTrace) {
      Log.w("Backend cannot restore session $sessionId; serving stored history", error, stackTrace);
      final message = error.message;
      announce = message != null && _cannotContinueMessages[sessionId] != message;
      if (message != null) _cannotContinueMessages[sessionId] = message;
    } on PluginSessionHistoryBusyException catch (error) {
      // The live stream delivers the running turn; its end re-reads.
      Log.d("Session $sessionId is mid-turn; re-reading it after the turn (${error.message})");
      _importsAwaitingTurnEnd.add(sessionId);
      return;
    } on Object catch (error, stackTrace) {
      Log.w("Background re-read of session $sessionId failed; serving its stored history", error, stackTrace);
      return;
    }
    // A backend transcript reports no result for a tool whose turn died, and
    // no backfill finalizes one while the session stays unrestorable. A failed
    // sweep still announces what the re-read already committed.
    try {
      if (await _sweepUnlessTurnRunning(sessionId: sessionId)) announce = true;
    } on Object catch (error, stackTrace) {
      Log.w("Failed to finalize open tool parts for session $sessionId", error, stackTrace);
    }
    if (announce && !_historyRefreshes.isClosed) {
      _historyRefreshes.add((sessionId: sessionId, replayedPromptDefaults: replayedPromptDefaults));
    }
  }

  /// Messages read for [latestReply]. The reply closes the turn, so it is
  /// among the newest few, even after a short notice turn.
  static const int _latestReplyWindow = 10;

  /// The agent's last reply in a turn a prompt started, and the error that
  /// ended the turn after it, if one did. A turn a Sesori notice started (the
  /// agent's answer to an outcome) is skipped. Reads only what the bridge
  /// stored, so it never starts a harness.
  Future<({String? reply, MessageError? error})> latestReply({required String sessionId}) async {
    final page = await getSessionMessages(
      sessionId: sessionId,
      window: const HistoryWindowNewest(limit: _latestReplyWindow, before: null),
      attachmentDelivery: MessageAttachmentDelivery.storedReference,
      toolOutputDelivery: ToolOutputDelivery.inline,
      storedOnly: true,
      backgroundRefresh: false,
    );
    String? reply;
    MessageError? error;
    for (final message in page.messages.reversed) {
      switch (message.info) {
        case MessageAssistant(sender: MessageSender.sesori):
          reply = null;
          error = null;
        case MessageAssistant(sender: MessageSender.agent) when reply == null:
          final text = [
            for (final part in message.parts)
              if (part case MessagePartText(:final text) when text.trim().isNotEmpty) text.trim(),
          ].join("\n\n");
          if (text.isNotEmpty) reply = text;
        case final MessageError failed when reply == null:
          error ??= failed;
        case MessageUser() when reply != null || error != null:
          return (reply: reply, error: error);
        case MessageAssistant() || MessageUser() || MessageError():
          break;
      }
    }
    return (reply: reply, error: error);
  }

  /// One page answered by the store alone: no backfill, no harness contact,
  /// and — deliberately — no session queue.
  ///
  /// Staying out of the queue is the point. A store-only read exists for a
  /// caller that cannot wake the harness, so queueing behind another read's
  /// in-flight backfill would make it wait on exactly the thing it opted out
  /// of, and a backfill that fails or stalls would take the stored transcript
  /// down with it. Consistency comes from the database instead: the rows and
  /// the sync marker are read in one snapshot, so a backfill or purge lands
  /// wholly before or wholly after them.
  ///
  /// Dead open tool parts are not swept here for the same reason: the sweep is
  /// a queued write, and repairing a tool tile left spinning by a bridge death
  /// does not justify reintroducing that wait. The next ordinary read sweeps.
  Future<SessionMessagesPage> _storedOnlyPage({
    required String sessionId,
    required HistoryWindow window,
    required MessageAttachmentProjection attachmentProjection,
    required ToolOutputDelivery toolOutputDelivery,
  }) => _readStoredHistory(
    sessionId: sessionId,
    // A store-only read has no backfill with which to create the missing row.
    noStoredSession: (
      messages: const <MessageWithParts>[],
      nextCursor: null,
      replayedPromptDefaults: null,
      awaitingHarnessSync: true,
      userMessagesBefore: 0,
      promptBefore: const SessionPromptBefore.none(),
      cannotContinueMessage: null,
    ),
    readArchive: (storageScope) async {
      final archived = await _chatHistoryRepository.getArchivedSessionMessages(
        sessionId: sessionId,
        storageScope: storageScope,
        window: window,
        attachmentProjection: attachmentProjection,
        toolOutputDelivery: toolOutputDelivery,
      );
      // An audit file is the whole transcript of a session the harness can no
      // longer advance, so it owes nothing.
      return archived == null ? null : _messagesPage(page: archived, replayedPromptDefaults: null);
    },
    readStore: (storageScope) async {
      // One snapshot for the marker and the rows: outside the queue a backfill
      // or purge could otherwise commit between them and hand back a page
      // whose parts belong to a different transcript than its messages, or a
      // freshness verdict describing neither.
      final read = await _chatHistoryRepository.getSessionMessagesWithSyncState(
        sessionId: sessionId,
        storageScope: storageScope,
        window: window,
        attachmentProjection: attachmentProjection,
        toolOutputDelivery: toolOutputDelivery,
      );
      final state = read.syncState;
      final synced = state != null && state.syncedAt != null && state.watermark >= state.backendActivityAt;
      return _messagesPage(page: read.page, replayedPromptDefaults: null, awaitingHarnessSync: !synced);
    },
  );

  /// The [window] of the session's stored messages, read like
  /// [getPromptIndex]. An unknown or empty session has an empty one.
  Future<ChatHistoryPage> getMessageWindow({
    required String sessionId,
    required HistoryWindowFrom window,
    required MessageAttachmentDelivery attachmentDelivery,
    required ToolOutputDelivery toolOutputDelivery,
  }) {
    final attachmentProjection = _attachmentProjectionFor(delivery: attachmentDelivery);
    return _readStoredHistory(
      sessionId: sessionId,
      noStoredSession: (
        messages: const <MessageWithParts>[],
        nextCursor: null,
        newerCursor: null,
        userMessagesBefore: 0,
        promptBefore: const SessionPromptBefore.none(),
      ),
      readArchive: (storageScope) => _chatHistoryRepository.getArchivedSessionMessages(
        sessionId: sessionId,
        storageScope: storageScope,
        window: window,
        attachmentProjection: attachmentProjection,
        toolOutputDelivery: toolOutputDelivery,
      ),
      readStore: (storageScope) => _chatHistoryRepository.getSessionMessages(
        sessionId: sessionId,
        storageScope: storageScope,
        window: window,
        attachmentProjection: attachmentProjection,
        toolOutputDelivery: toolOutputDelivery,
      ),
    );
  }

  /// Every prompt in the session's history, oldest first, kinded by the
  /// shared prompt-turn rule with the transcript's turn ends.
  ///
  /// Read like [_storedOnlyPage]: from the store or the audit file alone,
  /// outside the session queue and without a backfill. The app asks after a
  /// page read, which has already backfilled when it could. An unknown or
  /// empty session has no prompts.
  Future<List<SessionPromptIndexEntry>> getPromptIndex({required String sessionId}) => _readStoredHistory(
    sessionId: sessionId,
    noStoredSession: const <SessionPromptIndexEntry>[],
    readArchive: (_) async => await _chatHistoryRepository.getArchivedPromptIndex(
      sessionId: sessionId,
      turnEndMessageIds: await _turnEndMessageIds(sessionId: sessionId),
    ),
    readStore: (_) async => await _chatHistoryRepository.getPromptIndex(
      sessionId: sessionId,
      turnEndMessageIds: await _turnEndMessageIds(sessionId: sessionId),
    ),
  );

  /// Up to [limit] prompts of the session's history at [position], read like
  /// [getPromptIndex].
  Future<SessionPromptPage> getPromptPage({
    required String sessionId,
    required SessionPromptPagePosition position,
    required int limit,
  }) => _readStoredHistory(
    sessionId: sessionId,
    noStoredSession: (
      entries: const <SessionPromptIndexEntry>[],
      olderCursor: null,
      newerCursor: null,
      total: 0,
    ),
    readArchive: (_) async => await _chatHistoryRepository.getArchivedPromptPage(
      sessionId: sessionId,
      position: position,
      limit: limit,
      turnEndMessageIds: await _turnEndMessageIds(sessionId: sessionId),
    ),
    readStore: (_) async => await _chatHistoryRepository.getPromptPage(
      sessionId: sessionId,
      position: position,
      limit: limit,
      turnEndMessageIds: await _turnEndMessageIds(sessionId: sessionId),
    ),
  );

  /// The messages after which [sessionId]'s turns ended without a reply, so
  /// edits, forks and the prompt index split turns as the app shows them: the message a bridge
  /// stop cut the turn off after, when one did.
  Future<Set<String>> _turnEndMessageIds({required String sessionId}) async => {
    if ((await _interruptions.readMany(sessionIds: {sessionId}))[sessionId] case final interruption?)
      interruption.afterMessageId,
  };

  /// What editing [messageId] removes from [sessionId]'s history.
  ///
  /// Reads the whole history the way a client open does, so a store that is
  /// behind its harness is backfilled first and the turn rule never runs on a
  /// partial transcript. Only a prompt that opens a turn can be edited; the
  /// removal is that message and every later stored message by id, hidden
  /// ones included.
  Future<RewindRemoval> removalForRewind({required String sessionId, required String messageId}) async {
    final page = await getSessionMessages(
      sessionId: sessionId,
      window: const HistoryWindowAll(),
      attachmentDelivery: MessageAttachmentDelivery.storedReference,
      toolOutputDelivery: ToolOutputDelivery.onExpand,
      storedOnly: false,
      backgroundRefresh: false,
    );
    final openers = [
      for (final segment in splitPromptTurns(
        messages: page.messages,
        turnEndMessageIds: await _turnEndMessageIds(sessionId: sessionId),
      ))
        if (segment case PromptSegment(:final opener)) opener.info.id,
    ];
    final turnIndex = openers.indexOf(messageId);
    if (turnIndex == -1) return const RewindRemovalNotTurnOpener();
    final removedMessageIds = List<String>.unmodifiable(
      page.messages.map((message) => message.info.id).skipWhile((id) => id != messageId),
    );
    return turnIndex == 0
        ? RewindRemovalFirstTurn(removedMessageIds: removedMessageIds)
        : RewindRemovalLaterTurn(removedMessageIds: removedMessageIds);
  }

  /// Which of [messageIds] [sessionId]'s harness no longer has, read from its
  /// own transcript. An edit whose resend failed after the harness rewound
  /// (Codex reverts, then starts the turn) leaves the store showing messages
  /// the harness dropped; a failure that changed nothing finds none.
  Future<List<String>> messagesMissingFromHarness({
    required String sessionId,
    required List<String> messageIds,
  }) async {
    final snapshot = await _sessionRepository.getSessionMessages(sessionId: sessionId);
    // A rewind always keeps the first turn, so an empty transcript is a read
    // that failed (Codex answers [] when it can't read the rollout), not a
    // harness that dropped everything.
    if (snapshot.messages.isEmpty) return const [];
    final kept = {for (final message in snapshot.messages) message.info.id};
    return [
      for (final id in messageIds)
        if (!kept.contains(id)) id,
    ];
  }

  /// Where a fork of [sessionId] at [point] cuts its history.
  ///
  /// Reads the whole history like [removalForRewind], from the archive audit
  /// record for an archived session. Only the last turn can be running, and
  /// only when [running]; a fork never keeps part of a turn. A fork through a
  /// turn ends at its last shown message, which is always the turn's own.
  Future<ForkBoundary> forkBoundary({
    required String sessionId,
    required ForkPoint point,
    required bool running,
  }) async {
    final page = await getSessionMessages(
      sessionId: sessionId,
      window: const HistoryWindowAll(),
      attachmentDelivery: MessageAttachmentDelivery.storedReference,
      toolOutputDelivery: ToolOutputDelivery.onExpand,
      storedOnly: false,
      backgroundRefresh: false,
    );
    // Messages before the first prompt belong to no turn, so no fork keeps them.
    final turns = splitPromptTurns(
      messages: page.messages,
      turnEndMessageIds: await _turnEndMessageIds(sessionId: sessionId),
    ).whereType<PromptSegment>().toList();
    final finishedTurns = running && turns.isNotEmpty ? turns.length - 1 : turns.length;
    ForkBoundary throughTurn(int index) => ForkBoundaryThroughMessage(messageId: turns[index].messages.last.info.id);
    switch (point) {
      case ForkPointLatest():
        return finishedTurns == 0 ? const ForkBoundaryNothingToFork() : throughTurn(finishedTurns - 1);
      case ForkPointAfterMessage(:final messageId):
        // A follow-up sent mid-turn keeps the whole turn that holds it.
        final index = turns.indexWhere((turn) => turn.messages.any((message) => message.info.id == messageId));
        if (index == -1) return const ForkBoundaryNotBranchPoint();
        return index < finishedTurns ? throughTurn(index) : const ForkBoundaryTurnRunning();
      case ForkPointBeforeMessage(:final messageId):
        final index = turns.indexWhere((turn) => turn.opener.info.id == messageId);
        if (index == -1) return const ForkBoundaryNotBranchPoint();
        return index == 0 ? const ForkBoundaryEmpty() : throughTurn(index - 1);
    }
  }

  /// Whether the store holds [sessionId]'s whole history and it has no
  /// messages, as for a fork that kept nothing and has not had its first
  /// prompt. Read from the store alone, so a session the store has not caught
  /// up with is not known to be empty.
  Future<bool> isKnownEmpty({required String sessionId}) async {
    final page = await _storedOnlyPage(
      sessionId: sessionId,
      window: const HistoryWindowNewest(limit: 1, before: null),
      // Every send asks this, including wake-ups and task runs the bridge
      // starts before it registers, and the page never leaves this method, so
      // its references take a placeholder instead of the bridge id.
      attachmentProjection: const StoredReferenceMessageAttachmentProjection(bridgeId: "history-emptiness-check"),
      toolOutputDelivery: ToolOutputDelivery.onExpand,
    );
    return page.messages.isEmpty && !page.awaitingHarnessSync;
  }

  /// The prompts in the session's history whose whole text holds [query],
  /// ignoring case, oldest first, each with the words around its first match.
  ///
  /// Read like [getPromptIndex]. A blank query, like an unknown or empty
  /// session, matches nothing.
  Future<List<SessionPromptSearchMatch>> searchPrompts({required String sessionId, required String query}) async {
    final pattern = promptSearchPattern(query: query);
    if (pattern == null) return const [];
    return await _readStoredHistory(
      sessionId: sessionId,
      noStoredSession: const <SessionPromptSearchMatch>[],
      readArchive: (_) => _chatHistoryRepository.searchArchivedPrompts(sessionId: sessionId, pattern: pattern),
      readStore: (_) => _chatHistoryRepository.searchPrompts(sessionId: sessionId, pattern: pattern),
    );
  }

  /// The output and error a summary tool part withheld, read like
  /// [getPromptIndex]: from the store or the audit file alone, outside the
  /// session queue and without a backfill. The app asks only for a part a page
  /// already delivered.
  Future<ToolOutputLookup> getToolOutput({
    required String sessionId,
    required String messageId,
    required String partId,
  }) => _readStoredHistory(
    sessionId: sessionId,
    noStoredSession: const ToolOutputMissing(),
    readArchive: (_) => _chatHistoryRepository.getArchivedToolOutput(
      sessionId: sessionId,
      messageId: messageId,
      partId: partId,
    ),
    readStore: (_) => _chatHistoryRepository.getToolOutput(
      sessionId: sessionId,
      messageId: messageId,
      partId: partId,
    ),
  );

  /// Where a read that answers from stored history alone looks: nowhere when
  /// the bridge holds no row for the session, else an archived session's
  /// audit file when it has one, else the store.
  ///
  /// The audit file is authoritative only once the session is archived:
  /// export writes it before the archive flip, so a file can exist for a
  /// session whose newer messages are still in the store.
  Future<T> _readStoredHistory<T>({
    required String sessionId,
    required T noStoredSession,
    required Future<T?> Function(AttachmentStorageScope storageScope) readArchive,
    required Future<T> Function(AttachmentStorageScope storageScope) readStore,
  }) async {
    final stored = await _sessionRepository.getStoredSession(sessionId: sessionId);
    if (stored == null) return noStoredSession;
    final storageScope = _storageScopeFor(session: stored);
    if (stored.archivedAt != null) {
      final archived = await readArchive(storageScope);
      if (archived != null) return archived;
    }
    return await readStore(storageScope);
  }

  SessionMessagesPage _messagesPage({
    required ChatHistoryPage page,
    required SessionPromptDefaults? replayedPromptDefaults,
    bool awaitingHarnessSync = false,
  }) => (
    messages: page.messages,
    nextCursor: page.nextCursor,
    replayedPromptDefaults: replayedPromptDefaults,
    awaitingHarnessSync: awaitingHarnessSync,
    userMessagesBefore: page.userMessagesBefore,
    promptBefore: page.promptBefore,
    cannotContinueMessage: null,
  );

  MessageAttachmentProjection _attachmentProjectionFor({required MessageAttachmentDelivery delivery}) =>
      switch (delivery) {
        MessageAttachmentDelivery.inline => const InlineMessageAttachmentProjection(),
        MessageAttachmentDelivery.storedReference => StoredReferenceMessageAttachmentProjection(
          bridgeId:
              _bridgeIdProvider.bridgeId ??
              (throw StateError("stored attachment delivery requires bridge registration")),
        ),
      };

  Future<SessionAttachmentResult> getSessionAttachment({
    required String sessionId,
    required String attachmentId,
    required SessionAttachmentRendition rendition,
  }) {
    return _enqueueRead(
      sessionId: sessionId,
      read: () async {
        final session = await _sessionRepository.getStoredSession(sessionId: sessionId);
        if (session == null) return const SessionAttachmentMissing();
        final storageScope = _storageScopeFor(session: session);
        if (rendition == SessionAttachmentRendition.thumbnail) {
          final cached = await _chatHistoryRepository.readStoredAttachmentThumbnail(
            storageScope: storageScope,
            attachmentId: attachmentId,
          );
          if (cached != null) {
            return SessionAttachmentFound(bytes: cached.bytes, mime: cached.format.mime);
          }
          return await _generateThumbnail(
            sessionId: sessionId,
            storageScope: storageScope,
            attachmentId: attachmentId,
          );
        }

        final original = await _chatHistoryRepository.readStoredAttachment(
          storageScope: storageScope,
          attachmentId: attachmentId,
        );
        if (original == null) return const SessionAttachmentMissing();
        if (original.length > maxTranscriptImageBytes) {
          return const SessionAttachmentTooLarge();
        }

        final mime = _attachmentThumbnailBuilder.detectSupportedMime(bytes: original);
        return mime == null
            ? const SessionAttachmentUnsupported()
            : SessionAttachmentFound(bytes: original, mime: mime);
      },
    );
  }

  Future<SessionAttachmentResult> _generateThumbnail({
    required String sessionId,
    required AttachmentStorageScope storageScope,
    required String attachmentId,
  }) {
    return _thumbnailGenerationLock.use(
      operation: () async {
        final original = await _chatHistoryRepository.readStoredAttachment(
          storageScope: storageScope,
          attachmentId: attachmentId,
        );
        if (original == null) return const SessionAttachmentMissing();
        if (original.length > maxTranscriptImageBytes) {
          return const SessionAttachmentTooLarge();
        }
        final built = await _attachmentThumbnailBuilder.build(bytes: original);
        return switch (built) {
          AttachmentThumbnailRendered(:final bytes, :final format) =>
            await _chatHistoryRepository.writeStoredAttachmentThumbnail(
                  storageScope: storageScope,
                  attachmentId: attachmentId,
                  format: format,
                  bytes: bytes,
                )
                ? SessionAttachmentFound(bytes: bytes, mime: format.mime)
                : const SessionAttachmentMissing(),
          AttachmentThumbnailUnsupported() => const SessionAttachmentUnsupported(),
          AttachmentThumbnailTooLarge() => const SessionAttachmentTooLarge(),
          AttachmentThumbnailFailed(:final cause, :final stackTrace) => _logThumbnailFailure(
            sessionId: sessionId,
            attachmentId: attachmentId,
            cause: cause,
            stackTrace: stackTrace,
          ),
        };
      },
    );
  }

  SessionAttachmentResult _logThumbnailFailure({
    required String sessionId,
    required String attachmentId,
    required Object cause,
    required StackTrace stackTrace,
  }) {
    Log.w(
      "Failed to generate attachment thumbnail for session $sessionId, attachment $attachmentId",
      cause,
      stackTrace,
    );
    return const SessionAttachmentUnsupported();
  }

  /// Records backend activity observed outside the live event stream, so a
  /// session advanced through the backend's own CLI is detected as stale.
  ///
  /// Only sessions the store already holds are tracked; an unknown session has
  /// nothing to be stale against. One read finds them, so the rest of the
  /// batch, usually most of an import, costs no lock and no per-session read.
  /// Never throws: a missed observation only costs a redundant plugin fetch
  /// later, so each failure is logged and skipped.
  Future<void> observeBackendActivity({required List<SessionBackendActivity> activity}) async {
    if (activity.isEmpty) return;
    final Set<String> storedSessionIds;
    try {
      storedSessionIds = await _chatHistoryRepository.getStoredSessionIds();
    } on Object catch (error, stackTrace) {
      Log.w(
        "Failed to read stored history sessions; skipping ${activity.length} backend activity update(s)",
        error,
        stackTrace,
      );
      return;
    }
    // Enqueue every session before awaiting any of them. Each session has its
    // own write queue, so awaiting one at a time would let a read for a later
    // session slip in before its staleness update was even queued.
    await Future.wait([
      for (final observed in activity)
        if (storedSessionIds.contains(observed.sessionId))
          _observeSessionActivity(
            sessionId: observed.sessionId,
            activityAt: observed.activityAt,
          ).catchError((Object error, StackTrace stackTrace) {
            Log.w("Failed to record backend activity for session ${observed.sessionId}", error, stackTrace);
          }),
    ]);
  }

  /// Asks the session's harness, without starting it, whether the session
  /// moved on since the store last caught up — a turn run in its terminal or
  /// desktop app — and records that as backend activity, so the read that
  /// follows re-reads the transcript instead of serving the stored copy.
  ///
  /// Only a store that is current is worth checking: a stale one is re-read
  /// anyway. The activity write is queued before that read, so the read sees
  /// it. A failure costs only the notice: the open proceeds as before.
  Future<void> _noticeBackendActivity({required String sessionId}) async {
    try {
      final stored = await _sessionRepository.getStoredSession(sessionId: sessionId);
      if (stored == null || stored.archivedAt != null) return;
      final state = await _chatHistoryRepository.getSyncState(sessionId: sessionId);
      if (state == null || state.syncedAt == null || state.watermark < state.backendActivityAt) return;
      final activityAt = await _sessionRepository.readBackendActivity(session: stored);
      if (activityAt == null || activityAt <= state.watermark) return;
      Log.d("Session $sessionId changed in its harness since the store caught up; re-reading it");
      await _observeSessionActivity(sessionId: sessionId, activityAt: activityAt);
    } on Object catch (error, stackTrace) {
      Log.w("Failed to check backend activity for session $sessionId", error, stackTrace);
    }
  }

  /// A failure only costs one extra re-read on the next open, so it is logged
  /// and the backfill proceeds.
  Future<int?> _readFirstBackfillActivity({required String sessionId}) async {
    try {
      final stored = await _sessionRepository.getStoredSession(sessionId: sessionId);
      return stored == null ? null : await _sessionRepository.readBackendActivity(session: stored);
    } on Object catch (error, stackTrace) {
      Log.w("Failed to read backend activity before backfilling session $sessionId", error, stackTrace);
      return null;
    }
  }

  Future<void> _observeSessionActivity({required String sessionId, required int activityAt}) {
    return _enqueue(
      sessionId: sessionId,
      write: () async {
        final state = await _chatHistoryRepository.getSyncState(sessionId: sessionId);
        if (state == null) return;
        await _chatHistoryRepository.advanceSyncState(
          sessionId: sessionId,
          watermark: state.watermark,
          backendActivityAt: activityAt,
        );
      },
    );
  }

  /// Marks this plugin's stored live transcripts incomplete across an event
  /// stream gap. Later captures preserve that state because only a full
  /// backfill writes a non-null sync marker.
  Future<void> invalidatePluginHistory({required String pluginId}) async {
    try {
      final results = await Future.wait<Set<String>>([
        _chatHistoryRepository.getStoredSessionIds(),
        _sessionRepository.getStoredSessionIdsForPlugin(pluginId: pluginId),
      ]);
      final sessionIds = results[0].intersection(results[1]).toList(growable: false)..sort();
      if (sessionIds.isEmpty) return;
      await _enqueueAll(
        sessionIds: sessionIds,
        write: () => _chatHistoryRepository.clearSyncedAtForSessions(sessionIds: sessionIds),
      );
    } on Object catch (error, stackTrace) {
      Log.w(
        "Failed to invalidate chat history after the $pluginId event stream connected; "
        "stored transcripts may remain stale until a later invalidation succeeds",
        error,
        stackTrace,
      );
    }
  }

  /// Records that the live events left out part of the session's transcript,
  /// so the next open reads it from the harness again.
  Future<void> markIncomplete({required String sessionId}) => _enqueue(
    sessionId: sessionId,
    write: () async {
      try {
        await _chatHistoryRepository.markIncomplete(sessionId: sessionId);
      } on Object catch (error, stackTrace) {
        Log.w("Failed to mark the stored transcript of session $sessionId incomplete", error, stackTrace);
        await _clearSyncedAtQuietly(sessionId: sessionId);
      }
    },
  );

  /// Records a finalized message from the live event stream.
  Future<void> captureMessage({required String sessionId, required Message message}) {
    return _capture(
      sessionId: sessionId,
      description: "message ${message.id}",
      write: (observedAt) async {
        await _chatHistoryRepository.upsertMessage(
          sessionId: sessionId,
          message: message,
          updatedAt: observedAt,
        );
        return true;
      },
    );
  }

  /// [part] with the whole text of Sesori's message to an agent, read by the
  /// id its detail names, as the tool's output carries only the message's
  /// start; any other part, or one whose message the bridge no longer keeps,
  /// as it is.
  Future<MessagePart> withSesoriMessageText({required MessagePart part}) async {
    if (part case MessagePartTool(
      sesoriDetail: SesoriToolDetailMessageAgent(messageId: final messageId?, text: null) && final detail,
    )) {
      try {
        if (await _sesoriMessages.messageById(messageId: messageId) case final message?) {
          // The sheet shows the work item as its own chip.
          final text = switch (detail.workItem) {
            final item? => withoutHandOverLine(text: message.text, itemId: item.id),
            null => message.text,
          };
          return part.copyWith(sesoriDetail: detail.copyWith(text: text));
        }
      } on Object catch (error, stackTrace) {
        Log.w("Showing Sesori's message $messageId by its preview", error, stackTrace);
      }
    }
    return part;
  }

  /// Records a finalized part snapshot. Streaming deltas are never stored.
  Future<void> capturePart({required String sessionId, required MessagePart part}) {
    return _capture(
      sessionId: sessionId,
      description: "part ${part.id}",
      write: (observedAt) async {
        final storageScope = await _requireStorageScope(sessionId: sessionId);
        await _chatHistoryRepository.upsertPart(
          sessionId: sessionId,
          storageScope: storageScope,
          part: part,
          updatedAt: observedAt,
        );
        return true;
      },
    );
  }

  /// Whether [part] carries bridge-owned image bytes, so its live event cannot
  /// be shaped until the capture that spills those bytes has landed.
  ///
  /// The Orchestrator uses this single predicate so "needs an awaited capture"
  /// and "may be delivered as a reference" can never disagree.
  bool requiresAwaitedAttachmentCapture({required MessagePart part}) => switch (part) {
    MessagePartFile(:final attachment) => attachment is MessageAttachmentInlineImage,
    MessagePartTool(:final state) => state.attachments.any(
      (attachment) => attachment is MessageAttachmentInlineImage,
    ),
    MessagePartText() ||
    MessagePartReasoning() ||
    MessagePartSubtask() ||
    MessagePartStepStart() ||
    MessagePartStepFinish() ||
    MessagePartSnapshot() ||
    MessagePartPatch() ||
    MessagePartAgent() ||
    MessagePartRetry() ||
    MessagePartCompaction() => false,
  };

  /// Records a finalized part and returns it in every delivery shape.
  ///
  /// Runs in the same per-session queue as every other capture, so the spill
  /// write it performs cannot race an archive export, purge, or backfill, and
  /// the returned reference is addressable the moment it reaches the wire.
  ///
  /// The legacy shape is projected from the complete stored logical collection
  /// rather than this event alone, so separately delivered image parts keep the
  /// released aggregate inline budget.
  Future<CapturedPartDelivery> capturePartForDelivery({
    required String sessionId,
    required MessagePart part,
    required bool Function() shouldCapture,
  }) {
    final observedAt = DateTime.now().millisecondsSinceEpoch;
    return _enqueueRead(
      sessionId: sessionId,
      read: () async {
        try {
          if (!shouldCapture()) return CapturedPartUnavailable(inlineFallbackPart: _metadataFallbackPart(part: part));
          final storageScope = await _requireStorageScope(sessionId: sessionId);
          if (!shouldCapture()) return CapturedPartUnavailable(inlineFallbackPart: _metadataFallbackPart(part: part));
          await _chatHistoryRepository.upsertPart(
            sessionId: sessionId,
            storageScope: storageScope,
            part: part,
            updatedAt: observedAt,
          );
          await _chatHistoryRepository.advanceSyncState(
            sessionId: sessionId,
            watermark: observedAt,
            backendActivityAt: observedAt,
          );
          final inlinePart = await _projectStoredPart(
            sessionId: sessionId,
            storageScope: storageScope,
            part: part,
            delivery: MessageAttachmentDelivery.inline,
          );
          final storedReferencePart = await _projectStoredPart(
            sessionId: sessionId,
            storageScope: storageScope,
            part: part,
            delivery: MessageAttachmentDelivery.storedReference,
          );
          if (inlinePart == null || storedReferencePart == null) {
            return CapturedPartUnavailable(inlineFallbackPart: _metadataFallbackPart(part: part));
          }
          return CapturedPartShapes(inlinePart: inlinePart, storedReferencePart: storedReferencePart);
        } on Object catch (error, stackTrace) {
          Log.w(
            "Failed to capture part ${part.id} of message ${part.messageID} for session $sessionId; "
            "dropping the synced marker so the next read re-backfills and delivering bounded metadata",
            error,
            stackTrace,
          );
          await _clearSyncedAtQuietly(sessionId: sessionId);
          return CapturedPartUnavailable(inlineFallbackPart: _metadataFallbackPart(part: part));
        }
      },
    );
  }

  Future<MessagePart?> _projectStoredPart({
    required String sessionId,
    required AttachmentStorageScope storageScope,
    required MessagePart part,
    required MessageAttachmentDelivery delivery,
  }) {
    return _chatHistoryRepository.projectStoredPart(
      sessionId: sessionId,
      storageScope: storageScope,
      messageId: part.messageID,
      partId: part.id,
      attachmentProjection: _attachmentProjectionFor(delivery: delivery),
    );
  }

  MessagePart _metadataFallbackPart({required MessagePart part}) {
    MessageAttachment bound({required MessageAttachment attachment}) {
      if (attachment case MessageAttachmentInlineImage(:final mime, :final filename)) {
        return MessageAttachment.metadata(mime: mime, filename: filename);
      }
      return attachment;
    }

    return switch (part) {
      MessagePartFile(:final attachment) => part.copyWith(attachment: bound(attachment: attachment)),
      MessagePartTool(:final state) => part.copyWith(
        state: state.copyWith(
          attachments: state.attachments.map((attachment) => bound(attachment: attachment)).toList(),
        ),
      ),
      MessagePartText() ||
      MessagePartReasoning() ||
      MessagePartSubtask() ||
      MessagePartStepStart() ||
      MessagePartStepFinish() ||
      MessagePartSnapshot() ||
      MessagePartPatch() ||
      MessagePartAgent() ||
      MessagePartRetry() ||
      MessagePartCompaction() => part,
    };
  }

  /// Finalizes tool, subtask and compaction parts left open after the
  /// session's turn ended, returning each rewritten part in both delivery
  /// shapes for live emission.
  ///
  /// A stored `pending`/`running` tool part or running compaction whose turn
  /// is over can never finish, so it would spin forever on every later read. The
  /// sweep does not touch the session's freshness marks: rewriting local rows
  /// is neither a live capture nor backend activity, and advancing the
  /// watermark here could make a stale store look current.
  Future<List<CapturedPartShapes>> finalizeOpenToolParts({required String sessionId}) {
    final observedAt = DateTime.now().millisecondsSinceEpoch;
    return _enqueueRead(
      sessionId: sessionId,
      read: () async {
        try {
          final refs = await _endUnfinishedStoredParts(sessionId: sessionId, updatedAt: observedAt);
          if (refs.isEmpty) return const <CapturedPartShapes>[];
          final storageScope = await _requireStorageScope(sessionId: sessionId);
          final shapes = <CapturedPartShapes>[];
          for (final ref in refs) {
            final inlinePart = await _chatHistoryRepository.projectStoredPart(
              sessionId: sessionId,
              storageScope: storageScope,
              messageId: ref.messageId,
              partId: ref.partId,
              attachmentProjection: _attachmentProjectionFor(delivery: MessageAttachmentDelivery.inline),
            );
            final storedReferencePart = await _chatHistoryRepository.projectStoredPart(
              sessionId: sessionId,
              storageScope: storageScope,
              messageId: ref.messageId,
              partId: ref.partId,
              attachmentProjection: _attachmentProjectionFor(delivery: MessageAttachmentDelivery.storedReference),
            );
            if (inlinePart != null && storedReferencePart != null) {
              shapes.add(CapturedPartShapes(inlinePart: inlinePart, storedReferencePart: storedReferencePart));
            }
          }
          return shapes;
        } on Object catch (error, stackTrace) {
          Log.w(
            "Failed to finalize open tool parts for session $sessionId; "
            "dropping the synced marker so the next read re-backfills",
            error,
            stackTrace,
          );
          await _clearSyncedAtQuietly(sessionId: sessionId);
          return const <CapturedPartShapes>[];
        }
      },
    );
  }

  /// Whether any served part is still unfinished.
  bool _containsUnfinishedPart({required ChatHistoryPage page}) =>
      page.messages.any((message) => message.parts.any((part) => _endUnfinishedPart(part: part) != null));

  /// Rewrites the session's stored unfinished parts to how they end when
  /// their turn has ended, and returns the rewritten rows.
  Future<List<StoredPartRef>> _endUnfinishedStoredParts({required String sessionId, required int updatedAt}) {
    return _chatHistoryRepository.rewriteStoredParts(
      sessionId: sessionId,
      statuses: _unfinishedStatuses,
      updatedAt: updatedAt,
      rewrite: _endUnfinishedPart,
    );
  }

  /// The stored statuses the sweep prefilters on. A running compaction's
  /// stored `"status":"running"` matches [ToolStatus.running]'s marker.
  static const _unfinishedStatuses = {ToolStatus.pending, ToolStatus.running};

  /// How [part] ends when its turn ended before it finished, or null when it
  /// is already finished or has no lifecycle.
  ///
  /// A tool left `pending`/`running` after its turn ended can never receive a
  /// result — the backend reports tool completion only within the turn that
  /// ran it — so it ends as an error. A subtask's sub-agent died with its
  /// turn, which is a cancellation, not a tool error. A compaction still
  /// running when its turn ended never compacted, so it ends as failed.
  MessagePart? _endUnfinishedPart({required MessagePart part}) => switch (part) {
    // Stored tool parts are always full; only page reads summarize them.
    MessagePartTool(:final ToolStateFull state) && final tool when _unfinishedStatuses.contains(state.status) =>
      tool.copyWith(
        state: state.copyWith(status: ToolStatus.error, error: "The turn ended before this tool reported a result."),
      ),
    MessagePartSubtask(:final taskState?) && final subtask when _unfinishedStatuses.contains(taskState.status) =>
      subtask.copyWith(taskState: taskState.copyWith(status: ToolStatus.cancelled)),
    MessagePartCompaction(state: CompactionStateRunning()) && final compaction => compaction.copyWith(
      state: const CompactionState.failed(reason: CompactionFailureReason.turnEnded),
    ),
    MessagePartText() ||
    MessagePartReasoning() ||
    MessagePartTool() ||
    MessagePartSubtask() ||
    MessagePartStepStart() ||
    MessagePartStepFinish() ||
    MessagePartFile() ||
    MessagePartSnapshot() ||
    MessagePartPatch() ||
    MessagePartAgent() ||
    MessagePartRetry() ||
    MessagePartCompaction() => null,
  };

  /// Finalizes the session's unfinished parts (tools, subtasks, compactions)
  /// unless a turn is running now, and reports whether anything was rewritten.
  ///
  /// A read-path sweep, so it mutates rows without projecting delivery shapes:
  /// the caller re-reads the page itself, and projection could fail for
  /// reasons — an unregistered bridge — that must not fail the sweep. A null
  /// status — no binding, stopped plugin, failed read — cannot host a live
  /// tool, so it sweeps too. A turn that starts between the check and the
  /// sweep may transiently mark its first tool as errored; the next live
  /// capture of that part overwrites it, which is proportional to the damage.
  Future<bool> _sweepUnlessTurnRunning({required String sessionId}) async {
    final status = await _sessionRepository.getSessionStatus(sessionId: sessionId);
    if (status is SessionStatusBusy || status is SessionStatusRetry) return false;
    final observedAt = DateTime.now().millisecondsSinceEpoch;
    return await _enqueueRead(
      sessionId: sessionId,
      read: () async {
        try {
          final refs = await _endUnfinishedStoredParts(sessionId: sessionId, updatedAt: observedAt);
          return refs.isNotEmpty;
        } on Object catch (error, stackTrace) {
          Log.w(
            "Failed to finalize open tool parts for session $sessionId; "
            "dropping the synced marker so the next read re-backfills",
            error,
            stackTrace,
          );
          await _clearSyncedAtQuietly(sessionId: sessionId);
          return false;
        }
      },
    );
  }

  Future<void> captureMessageRemoved({
    required String sessionId,
    required String messageId,
    required bool Function() shouldCapture,
  }) {
    return _capture(
      sessionId: sessionId,
      description: "removal of message $messageId",
      write: (_) {
        if (!shouldCapture()) return Future.value(false);
        return _chatHistoryRepository.deleteMessage(sessionId: sessionId, messageId: messageId).then((_) => true);
      },
    );
  }

  Future<void> capturePartRemoved({
    required String sessionId,
    required String messageId,
    required String partId,
    required bool Function() shouldCapture,
  }) {
    return _capture(
      sessionId: sessionId,
      description: "removal of part $partId",
      write: (_) {
        if (!shouldCapture()) return Future.value(false);
        return _chatHistoryRepository
            .deletePart(
              sessionId: sessionId,
              messageId: messageId,
              partId: partId,
            )
            .then((_) => true);
      },
    );
  }

  /// Fills the store from the backend's transcript as it stands after this
  /// call. Failures propagate so a cache miss never looks like an empty thread.
  ///
  /// Unlike a read, this never joins a backfill already running: that one may
  /// have fetched before the change the caller waited for reached the backend,
  /// such as a send's summary finishing mid-fetch. The fetch queues behind it.
  Future<void> backfillSession({required String sessionId}) async {
    await _backfillSession(sessionId: sessionId);
  }

  /// Stamps the user message [messageId] with [notSent] in place of its
  /// stored `sent` handoff, or of none, after the session's pending captures,
  /// and announces the marked message on [notSentRequests].
  Future<void> markHandoffNotSent({
    required String sessionId,
    required String messageId,
    required MessageHandoffNotSent notSent,
  }) async {
    final marked = await _enqueue(
      sessionId: sessionId,
      write: () => _chatHistoryRepository.markHandoffNotSent(
        sessionId: sessionId,
        messageId: messageId,
        notSent: notSent,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    if (marked != null && !_notSentRequests.isClosed) _notSentRequests.add(marked);
  }

  Future<SessionPromptDefaults?> _backfillSessionForRead({required String sessionId}) {
    final inFlight = _inFlightBackfills[sessionId];
    if (inFlight != null) return inFlight;

    final backfill = _backfillSession(sessionId: sessionId);
    _inFlightBackfills[sessionId] = backfill;
    return backfill.whenComplete(() => _inFlightBackfills.remove(sessionId));
  }

  /// Fetches and applies the transcript as one queued unit.
  ///
  /// The fetch is deliberately inside the session's write queue. A transcript
  /// is a snapshot of the backend at fetch time, so any capture that races it
  /// is strictly newer; queueing those captures behind the whole backfill
  /// applies them *after* the snapshot lands, which is the order they actually
  /// happened. Fetching outside the queue instead would let a stale snapshot
  /// overwrite newer updates and resurrect removed messages and parts —
  /// reconciling that afterwards needs per-row tombstones for every
  /// granularity, whereas ordering the two correctly needs none.
  ///
  /// Captures for this session wait for the fetch, but they never block the
  /// event pipeline: the listener dispatches them without awaiting.
  Future<SessionPromptDefaults?> _backfillSession({required String sessionId}) {
    return _enqueue(
      sessionId: sessionId,
      write: () async {
        await _requireImportableNow(sessionId: sessionId);
        // Read inside the queue too, so it cannot miss a capture that landed
        // between the read and the write.
        final observedBefore = await _chatHistoryRepository.getSyncState(sessionId: sessionId);
        // A first backfill has no activity to stamp yet. The harness's own
        // time, read before the fetch, keeps the next open from re-reading the
        // snapshot this one is about to take.
        final firstActivityAt = observedBefore?.syncedAt == null
            ? await _readFirstBackfillActivity(sessionId: sessionId)
            : null;
        final backendActivityAt = math.max(observedBefore?.backendActivityAt ?? 0, firstActivityAt ?? 0);
        final shouldReconcilePromptDefaults =
            observedBefore == null || observedBefore.syncedAt == null || observedBefore.watermark < backendActivityAt;
        final storageScope = await _requireStorageScope(sessionId: sessionId);
        final snapshot = await _sessionRepository.getSessionMessages(sessionId: sessionId);
        final messages = [
          for (final message in snapshot.messages)
            message.copyWith(parts: [for (final part in message.parts) await withSesoriMessageText(part: part)]),
        ];
        // A turn can start while the fetch runs, such as a wake-up sent the
        // moment the previous turn ended. The snapshot can then hold its prompt
        // under the replayed id while its live rows wait behind this import,
        // and both would be kept. That turn's end imports it instead.
        final isTurnOver = await _requireImportableNow(sessionId: sessionId);
        // The row the session's last turn ends on when a bridge stop cut it
        // off. Its running row stays until the plugin is ready to turn it into
        // the interruption, which can come after the first read imports.
        final interruptedAfterMessageId = await _interruptions.hasRunningTurn(sessionId: sessionId)
            ? await _chatHistoryRepository.getNewestMessageId(sessionId: sessionId)
            : (await _interruptions.readMany(sessionIds: {sessionId}))[sessionId]?.afterMessageId;
        final replacementIds = await _chatHistoryRepository.replaceSessionMessages(
          sessionId: sessionId,
          storageScope: storageScope,
          messages: messages,
          lastImportedAt: observedBefore?.syncedAt,
          watermark: backendActivityAt,
          backendActivityAt: backendActivityAt,
          syncedAt: DateTime.now().millisecondsSinceEpoch,
          interruptedAfterMessageId: interruptedAfterMessageId,
          isTurnOver: isTurnOver,
          replayRenamesMessages: await _replayRenamesMessages(sessionId: sessionId),
        );
        await _reanchorInterruption(sessionId: sessionId, replacementIds: replacementIds);
        final promptDefaults = shouldReconcilePromptDefaults
            ? await keepingStoredModel(sessionId: sessionId, imported: snapshot.promptDefaults)
            : null;
        if (promptDefaults == null) return null;
        try {
          // The stored value carries the session's fast mode, which history
          // does not record.
          return await _sessionRepository.updatePromptDefaults(
            sessionId: sessionId,
            agent: promptDefaults.agent,
            agentModel: promptDefaults.model,
          );
        } on Object catch (error, stackTrace) {
          // Replaying without the stored fast mode would reset the client's.
          Log.w("Failed to persist replayed prompt defaults for session $sessionId", error, stackTrace);
          return null;
        }
      },
    );
  }

  /// Whether [sessionId]'s harness replays its messages under other ids than
  /// it streams them, so their ids can't tell a removed message.
  Future<bool> _replayRenamesMessages({required String sessionId}) async {
    final stored = await _sessionRepository.getStoredSession(sessionId: sessionId);
    return stored != null && !_sessionRepository.replaysHistoryDuringTurn(pluginId: stored.pluginId);
  }

  /// Throws [PluginSessionHistoryBusyException], as a backend that cannot
  /// replay mid-turn does, when the session's plugin declares its history
  /// unsafe to import while a turn runs and one is running. The replay would
  /// hold the streaming reply under other ids than the live rows, which later
  /// live updates keep filling, so the reply would show twice.
  ///
  /// Returns whether the last turn is known to be over. A backend whose replay
  /// is safe mid-turn isn't asked, so its session answers false.
  Future<bool> _requireImportableNow({required String sessionId}) async {
    final stored = await _sessionRepository.getStoredSession(sessionId: sessionId);
    if (stored == null || _sessionRepository.replaysHistoryDuringTurn(pluginId: stored.pluginId)) return false;
    final status = await _sessionRepository.getSessionStatus(sessionId: sessionId);
    if (status is! SessionStatusBusy && status is! SessionStatusRetry) return true;
    throw const PluginSessionHistoryBusyException(
      operation: "history import",
      message: "the backend replays a running turn under other message ids",
    );
  }

  /// The prompt defaults [imported] from [sessionId]'s harness history, with
  /// the session's stored model kept when the harness catalog doesn't offer
  /// the imported one.
  ///
  /// History records the model name the backend's API answered with, which a
  /// gateway can rename; sending that name back fails. A model the catalog
  /// offers still wins, so a model changed natively in the harness carries
  /// over, unless the stored model is offered too and the backend reports
  /// both under the same name (Claude's `opus` and `opus[1m]`): history can't
  /// tell those apart, so the stored id stays with the imported effort. Without a cached catalog to judge by, the stored model
  /// is kept: a session only Sesori prompts, such as an agent's, often has
  /// none. Sesori's orchestrator and agents always keep their stored model.
  /// Without a stored model, [imported] is returned unchanged.
  Future<SessionPromptDefaults?> keepingStoredModel({
    required String sessionId,
    required SessionPromptDefaults? imported,
  }) async {
    if (imported == null) return null;
    final importedModel = imported.model;
    try {
      final session = await _sessionRepository.getCatalogSession(sessionId: sessionId);
      final storedModel = session?.promptDefaults?.model;
      if (session == null || storedModel == null || storedModel == importedModel) return imported;
      // Sesori sets the model and effort of its orchestrator and agents, also
      // when history names no model.
      if (_sesoriAgents.isPivotSession(sessionId: sessionId)) return imported.copyWith(model: storedModel);
      if (importedModel == null) return imported;
      final catalog = await _sessionOptions.loadCacheOnly(pluginId: session.pluginId, projectId: session.projectID);
      if (catalog is! SessionOptionsAvailable) {
        Log.i("Kept the stored model of session $sessionId: no cached catalog can confirm the one its history names");
        return imported.copyWith(model: storedModel);
      }
      final providers = catalog.response.providers.items;
      const calculator = SessionOptionsCatalogCalculator();
      if (!calculator.isModelAvailable(providers: providers, model: importedModel)) {
        Log.i("Kept the stored model of session $sessionId: its history names a model the catalog doesn't offer");
        return imported.copyWith(model: storedModel);
      }
      if (storedModel.providerID == importedModel.providerID &&
          storedModel.modelID != importedModel.modelID &&
          calculator.isModelAvailable(providers: providers, model: storedModel) &&
          await _sessionRepository.historyConflatesModels(
            pluginId: session.pluginId,
            modelId: storedModel.modelID,
            otherModelId: importedModel.modelID,
          )) {
        // History does record the effort, so a native effort change carries over.
        Log.i("Kept the stored model of session $sessionId: its history can't tell it from the model it names");
        return imported.copyWith(model: storedModel.copyWith(variant: importedModel.variant ?? storedModel.variant));
      }
      return imported;
    } on Object catch (error, stackTrace) {
      Log.w("Could not check the imported model of session $sessionId against its catalog", error, stackTrace);
      return imported;
    }
  }

  /// Records the [leftover] running turn an earlier bridge run left as the
  /// session's interruption after its newest stored message. Queued with the
  /// session's other history work, so a re-import cannot replace that message
  /// between the read and the write, and a later re-import moves the anchor
  /// along with it. Returns whether an interruption was written.
  Future<bool> convertInterruptedTurn({required SessionRunningTurnRecord leftover}) => _enqueue(
    sessionId: leftover.sessionId,
    write: () async {
      final afterMessageId = await _chatHistoryRepository.getNewestMessageId(sessionId: leftover.sessionId);
      return await _interruptions.convertLeftover(leftover: leftover, afterMessageId: afterMessageId);
    },
  );

  /// Keeps the session's interruption on the message a re-import replaced it
  /// with, since replayed ids can differ from the live ones. The transcript
  /// already landed, so a failure only leaves the old anchor and is logged.
  Future<void> _reanchorInterruption({
    required String sessionId,
    required Map<String, String> replacementIds,
  }) async {
    if (replacementIds.isEmpty) return;
    try {
      if (await _interruptions.reanchor(sessionId: sessionId, replacementIds: replacementIds)) {
        await _mutations.interruptionUpdated(sessionId: sessionId);
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not move the interruption of session $sessionId to its re-imported message", error, stackTrace);
    }
  }

  /// Writes the session's audit file before it is archived.
  ///
  /// Brings the store current first so the archive captures everything the
  /// backend knows. When the backend cannot be consulted the export proceeds
  /// with whatever the store holds and records that honestly: archiving never
  /// touches backend storage, so its own copy survives, and refusing to
  /// archive would trap the session.
  Future<void> exportSessionHistory({
    required StoredSession session,
    required String? title,
    required int createdAt,
    required int updatedAt,
    required int archivedAt,
  }) async {
    // A completed archive is durable and its live rows are gone, so a repeated
    // request must not overwrite a real transcript with an empty store-only
    // one. Enforced here rather than only at the caller, because this service
    // owns the archive file.
    if (session.archivedAt != null && await _chatHistoryRepository.hasArchive(sessionId: session.id)) {
      Log.i("[archive] session ${session.id} already has an audit file; keeping it");
      return;
    }

    var completeness = ArchivedSessionCompleteness.complete;
    try {
      // Outside the queue because it may fetch from the backend; the freshness
      // it establishes is re-checked inside the queue below.
      await _refreshForExport(sessionId: session.id);
    } on Object catch (error, stackTrace) {
      completeness = ArchivedSessionCompleteness.storeOnly;
      Log.w(
        "[archive] could not bring session ${session.id} current before archiving; "
        "exporting what the store holds (the backend keeps its own copy)",
        error,
        stackTrace,
      );
    }
    await _enqueue(
      sessionId: session.id,
      write: () async {
        // Re-check inside the queue: a capture or an observed import may have
        // landed after the refresh, which would make the rows about to be
        // exported stale. Claiming `complete` then would be a lie, and the
        // post-flip purge would delete the only copy of those messages.
        final state = await _chatHistoryRepository.getSyncState(sessionId: session.id);
        final current = state != null && state.syncedAt != null && state.watermark >= state.backendActivityAt;
        await _chatHistoryRepository.exportSession(
          session: session,
          title: title,
          createdAt: createdAt,
          updatedAt: updatedAt,
          archivedAt: archivedAt,
          completeness: current ? completeness : ArchivedSessionCompleteness.storeOnly,
        );
      },
    );
  }

  Future<void> _refreshForExport({required String sessionId}) async {
    final state = await _chatHistoryRepository.getSyncState(sessionId: sessionId);
    if (state != null && state.syncedAt != null && state.watermark >= state.backendActivityAt) return;
    await backfillSession(sessionId: sessionId);
  }

  /// The archived transcript for [sessionId], or null when it has no audit
  /// file.
  Future<ChatHistoryPage?> getArchivedSessionMessages({
    required String sessionId,
    required HistoryWindow window,
    required MessageAttachmentDelivery attachmentDelivery,
    required ToolOutputDelivery toolOutputDelivery,
  }) async {
    final session = await _sessionRepository.getStoredSession(sessionId: sessionId);
    if (session == null) return null;
    final attachmentProjection = _attachmentProjectionFor(delivery: attachmentDelivery);
    return await _chatHistoryRepository.getArchivedSessionMessages(
      sessionId: sessionId,
      storageScope: _storageScopeFor(session: session),
      window: window,
      attachmentProjection: attachmentProjection,
      toolOutputDelivery: toolOutputDelivery,
    );
  }

  Future<Set<String>> getArchivedSessionIds() => _chatHistoryRepository.getArchivedSessionIds();

  Future<bool> hasArchive({required String sessionId}) => _chatHistoryRepository.hasArchive(sessionId: sessionId);

  /// Removes the session's data-directory-local stored transcript.
  Future<void> purgeSessionHistory({required String sessionId, bool includeArchive = false}) {
    return purgeSessionsHistory(sessionIds: [sessionId], includeArchive: includeArchive);
  }

  /// Removes stored history and any archive file for a whole session family in
  /// one pass. Shared attachment bytes retain their manual lifetime.
  ///
  /// The batch is serialized behind every listed session's write queue, so no
  /// concurrent capture can re-create rows the purge is removing.
  Future<void> purgeSessionsHistory({
    required List<String> sessionIds,
    bool includeArchive = false,
  }) {
    if (sessionIds.isEmpty) return Future<void>.value();
    // The write runs later, so own the ids rather than trusting the caller's
    // list to stay unchanged until then.
    final owned = List<String>.unmodifiable(sessionIds);
    return _enqueueAll(
      sessionIds: owned,
      write: () => _chatHistoryRepository.purgeSessions(sessionIds: owned, includeArchive: includeArchive),
    );
  }

  Future<Set<String>> getStoredSessionIds() => _chatHistoryRepository.getStoredSessionIds();

  Future<AttachmentStorageScope> _requireStorageScope({required String sessionId}) async {
    final session = await _sessionRepository.getStoredSession(sessionId: sessionId);
    if (session == null) {
      throw StateError("Cannot resolve attachment storage for unknown session $sessionId");
    }
    return _storageScopeFor(session: session);
  }

  AttachmentStorageScope _storageScopeFor({required StoredSession session}) => AttachmentStorageScope(
    pluginId: session.pluginId,
    backendSessionId: session.backendSessionId,
  );

  /// Applies one captured event and advances the session's freshness marks.
  ///
  /// A failed capture clears `syncedAt`, so the next read falls back to the
  /// plugin and re-backfills. That self-heals without a retry queue, and it is
  /// why capture never rethrows into the event pipeline.
  Future<void> _capture({
    required String sessionId,
    required String description,
    required Future<bool> Function(int observedAt) write,
  }) {
    final observedAt = DateTime.now().millisecondsSinceEpoch;
    return _enqueue(
      sessionId: sessionId,
      write: () async {
        try {
          final committed = await write(observedAt);
          if (!committed) return;
          await _chatHistoryRepository.advanceSyncState(
            sessionId: sessionId,
            watermark: observedAt,
            backendActivityAt: observedAt,
          );
        } on Object catch (error, stackTrace) {
          Log.w(
            "Failed to capture $description for session $sessionId; "
            "dropping the synced marker so the next read re-backfills",
            error,
            stackTrace,
          );
          await _clearSyncedAtQuietly(sessionId: sessionId);
        }
      },
    );
  }

  Future<void> _clearSyncedAtQuietly({required String sessionId}) async {
    try {
      await _chatHistoryRepository.clearSyncedAt(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w(
        "Failed to drop the synced marker for session $sessionId; the store "
        "may serve a stale transcript until the next backend activity",
        error,
        stackTrace,
      );
    }
  }

  Future<T> _enqueue<T>({required String sessionId, required Future<T> Function() write}) =>
      _writeLock.use(key: sessionId, operation: write);

  /// Runs [read] after the session's pending writes and holds the queue for
  /// its duration, so a write enqueued while it runs commits after it rather
  /// than underneath it.
  ///
  /// Reads of one session therefore serialize with each other too. History
  /// reads are bounded local queries. Attachment rendition reads deliberately
  /// hold the queue through decode and derived-file persistence so archive or
  /// purge cannot invalidate their selected source underneath them.
  Future<T> _enqueueRead<T>({required String sessionId, required Future<T> Function() read}) =>
      _writeLock.use(key: sessionId, operation: read);

  /// Runs [write] after every listed session's pending writes, and holds all
  /// listed session lanes for its duration.
  ///
  /// Deadlock-freedom rests on submitting every reservation in this one
  /// synchronous burst: `use` takes its FIFO position on each lane before
  /// returning, so two multi-session writes meet in the same relative order on
  /// every lane they share. Do not await between the submissions. Duplicate
  /// ids collapse to one lane because a second reservation on the same lane
  /// would wait behind the first forever.
  Future<void> _enqueueAll({required List<String> sessionIds, required Future<void> Function() write}) async {
    final lanes = [for (final sessionId in sessionIds.toSet()) (sessionId: sessionId, acquired: Completer<void>())];
    final release = Completer<void>();
    final reservations = [
      for (final lane in lanes)
        _writeLock.use(
          key: lane.sessionId,
          operation: () async {
            lane.acquired.complete();
            await release.future;
          },
        ),
    ];
    await Future.wait([for (final lane in lanes) lane.acquired.future]);
    try {
      await write();
    } finally {
      release.complete();
      await Future.wait(reservations);
    }
  }
}
