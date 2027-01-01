import "dart:async";
import "dart:convert";
import "dart:math";
import "dart:typed_data";

import "package:collection/collection.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginPermissionEnd;
import "package:sesori_shared/sesori_shared.dart";

import "../api/archived_session_storage.dart";
import "../api/attachment_spill_storage.dart";
import "../api/database/history/chat_history_dao.dart";
import "../api/database/history/chat_history_database.dart";
import "../api/models/archived_session_file_dto.dart";
import "mappers/duplicated_shell_title_mapper.dart";
import "mappers/message_text_mapper.dart";
import "mappers/prompt_index_mapper.dart";
import "mappers/prompt_search_mapper.dart";
import "mappers/summarized_tool_output_mapper.dart";
import "models/history_window.dart";
import "models/message_text.dart";
import "models/stored_session.dart";
import "models/tool_output_lookup.dart";

final class _HistoryReplayComparisonError({required final Object innerError}) implements Exception {
  @override
  String toString() => "Unable to normalize stored history for replay comparison";
}

/// Raised when an audit file was written by a newer bridge than this one.
class ChatHistoryArchiveVersionException({
  required final String sessionId,
  required final int fileVersion,
  required final int supportedVersion,
}) implements Exception {
  @override
  String toString() =>
      "archived history for session $sessionId is schema "
      "${fileVersion < 0 ? "unreadable" : "v$fileVersion"}, "
      "which this bridge (v$supportedVersion) cannot read";
}

/// One page of stored history, oldest-first, plus the cursor for the next
/// older page (null when the caller has reached the start of the transcript),
/// the one for the messages after it (null when it is known to reach the
/// newest one)
/// and how many of the session's user messages are older than the page, with the
/// newest of them the transcript shows.
typedef ChatHistoryPage = ({
  List<MessageWithParts> messages,
  int? nextCursor,
  int? newerCursor,
  int userMessagesBefore,
  SessionPromptBefore promptBefore,
});

/// Prompts of a session, oldest first, with the cursors to the ones before and
/// after them (null when there are none) and how many the session has.
typedef SessionPromptPage = ({
  List<SessionPromptIndexEntry> entries,
  int? olderCursor,
  int? newerCursor,
  int total,
});

/// Messages of a session that were written or removed, with their parts.
typedef StoredMessagesWritten = ({String sessionId, Set<String> messageIds});

/// Identity of one stored part inside its session.
typedef StoredPartRef = ({String messageId, String partId});
typedef _SemanticPartFingerprints = ({
  String content,
  String contentWithoutText,
  String? text,
});
typedef _SemanticMessageFingerprints = ({
  String content,
  String context,
  String info,
  List<_SemanticPartFingerprints> parts,
  int? createdAt,
  bool isAssistant,
  bool isStandaloneTool,
  bool isCompaction,
});

/// How fresh a session's stored transcript is.
///
/// [syncedAt] is null until a backfill completes, so a row created by live
/// capture never claims to be a complete transcript.
typedef ChatHistorySyncState = ({int watermark, int backendActivityAt, int? syncedAt});

typedef StoredAttachmentThumbnail = ({
  Uint8List bytes,
  AttachmentThumbnailFormat format,
});

sealed class const MessageAttachmentProjection();

final class const InlineMessageAttachmentProjection() extends MessageAttachmentProjection;

final class const StoredReferenceMessageAttachmentProjection({required final String bridgeId})
    extends MessageAttachmentProjection;

/// Hands the event loop to other work every few milliseconds of a long
/// comparison, which would otherwise hold every request of the bridge.
final class _EventLoopPace() {
  static const _slice = Duration(milliseconds: 8);
  final Stopwatch _running = Stopwatch()..start();

  Future<void> letOthersRun() async {
    if (_running.elapsed < _slice) return;
    await Future<void>.delayed(Duration.zero);
    _running.reset();
  }
}

/// Owns the stored representation of chat history: database rows, their JSON
/// payloads, and the attachment spill files those payloads reference.
class ChatHistoryRepository({
  required final ChatHistoryDao _chatHistoryDao,
  required final AttachmentSpillStorage _attachmentSpillStorage,
  required final ArchivedSessionStorage _archivedSessionStorage,
}) {
  static const _archiveSchemaVersion = 1;
  static const _semanticMatchBridgeId = "history-semantic-match";

  /// Below SQLite's bound-variable limit, as each message is one variable of
  /// the read of its parts.
  static const _rowsPerStep = 500;

  /// How many prompts before a page of them are read first to find its turns.
  static const _earlierPromptsRead = 5;
  final StreamController<StoredMessagesWritten> _messagesWritten = StreamController.broadcast(sync: true);

  /// The messages of each write that can change their words, once it landed. A
  /// purge is not one.
  Stream<StoredMessagesWritten> get messagesWritten => _messagesWritten.stream;

  static const _promptIndexMapper = PromptIndexMapper();
  static const _promptSearchMapper = PromptSearchMapper();
  static const _messageTextMapper = MessageTextMapper();

  Future<Uint8List?> readStoredAttachment({
    required AttachmentStorageScope storageScope,
    required String attachmentId,
  }) async {
    if (!AttachmentSpillStorage.isContentAddress(digest: attachmentId)) return null;
    return await _attachmentSpillStorage.read(scope: storageScope, digest: attachmentId);
  }

  Future<StoredAttachmentThumbnail?> readStoredAttachmentThumbnail({
    required AttachmentStorageScope storageScope,
    required String attachmentId,
  }) async {
    if (!AttachmentSpillStorage.isContentAddress(digest: attachmentId)) return null;
    final thumbnail = await _attachmentSpillStorage.readThumbnail(
      scope: storageScope,
      digest: attachmentId,
    );
    return thumbnail == null ? null : (bytes: thumbnail.bytes, format: thumbnail.format);
  }

  Future<bool> writeStoredAttachmentThumbnail({
    required AttachmentStorageScope storageScope,
    required String attachmentId,
    required AttachmentThumbnailFormat format,
    required Uint8List bytes,
  }) {
    if (!AttachmentSpillStorage.isContentAddress(digest: attachmentId)) return Future.value(false);
    return _attachmentSpillStorage.writeThumbnail(
      scope: storageScope,
      digest: attachmentId,
      format: format,
      bytes: bytes,
    );
  }

  Future<ChatHistorySyncState?> getSyncState({required String sessionId}) async {
    final row = await _chatHistoryDao.getSyncState(sessionId: sessionId);
    return row == null
        ? null
        : (watermark: row.watermark, backendActivityAt: row.backendActivityAt, syncedAt: row.syncedAt);
  }

  /// The [window] of the session's stored transcript, oldest first, with
  /// attachments rehydrated from their spill files.
  Future<ChatHistoryPage> getSessionMessages({
    required String sessionId,
    required AttachmentStorageScope storageScope,
    required HistoryWindow window,
    required MessageAttachmentProjection attachmentProjection,
    required ToolOutputDelivery toolOutputDelivery,
  }) async {
    final read = await getSessionMessagesWithSyncState(
      sessionId: sessionId,
      storageScope: storageScope,
      window: window,
      attachmentProjection: attachmentProjection,
      toolOutputDelivery: toolOutputDelivery,
    );
    return read.page;
  }

  /// The session's freshness and the [window] of its transcript, read
  /// together.
  ///
  /// For a caller that must read outside the history service's per-session
  /// queue: the rows and the sync marker come from one database snapshot, so
  /// the page cannot mix two transcripts and its freshness cannot describe a
  /// different one. Attachments rehydrate afterwards, outside the snapshot.
  Future<({ChatHistorySyncState? syncState, ChatHistoryPage page})> getSessionMessagesWithSyncState({
    required String sessionId,
    required AttachmentStorageScope storageScope,
    required HistoryWindow window,
    required MessageAttachmentProjection attachmentProjection,
    required ToolOutputDelivery toolOutputDelivery,
  }) async {
    final PagedHistoryRows rows;
    final int? nextCursor;
    final int? newerCursor;
    switch (window) {
      case HistoryWindowAll():
        rows = await _chatHistoryDao.getPageRowsWithSyncState(sessionId: sessionId, limit: null, before: null);
        nextCursor = null;
        newerCursor = null;
      case HistoryWindowNewest(:final limit, :final before):
        rows = await _chatHistoryDao.getPageRowsWithSyncState(sessionId: sessionId, limit: limit, before: before);
        // A full page implies there may be more; a short one proves there is
        // not, which avoids an extra count query on every read. An empty page
        // is never "full": there is nothing older to point a cursor at.
        final full = rows.messages.isNotEmpty && rows.messages.length == limit;
        nextCursor = full ? rows.messages.first.seq : null;
        newerCursor = before == null ? null : rows.messages.lastOrNull?.seq;
      case HistoryWindowThrough(:final throughSeq, :final before):
        final read = await _chatHistoryDao.getRowsThroughWithSyncState(
          sessionId: sessionId,
          throughSeq: throughSeq,
          before: before,
        );
        rows = read.rows;
        nextCursor = read.hasOlder ? throughSeq : null;
        newerCursor = rows.messages.lastOrNull?.seq;
      case HistoryWindowFrom(:final from, :final older, :final newer):
        final read = await _chatHistoryDao.getWindowRowsWithSyncState(
          sessionId: sessionId,
          from: from,
          older: older,
          newer: newer,
        );
        rows = read.rows;
        nextCursor = read.hasOlder ? rows.messages.firstOrNull?.seq : null;
        newerCursor = read.hasNewer ? rows.messages.lastOrNull?.seq : null;
    }
    final syncState = rows.syncState;
    return (
      syncState: syncState == null
          ? null
          : (
              watermark: syncState.watermark,
              backendActivityAt: syncState.backendActivityAt,
              syncedAt: syncState.syncedAt,
            ),
      page: await _assemblePage(
        messageRows: rows.messages,
        partRows: rows.parts,
        storageScope: storageScope,
        nextCursor: nextCursor,
        newerCursor: newerCursor,
        userMessagesBefore: rows.userMessagesBefore,
        promptBefore: _promptIndexMapper.promptBefore(
          userMessages: [
            for (final row in rows.userRowsBefore.messages)
              (
                seq: row.seq,
                message: MessageWithParts(
                  info: Message.fromJson(jsonDecodeMap(row.infoJson)),
                  parts: [
                    for (final part in rows.userRowsBefore.parts)
                      if (part.messageId == row.messageId) _indexPart(json: jsonDecodeMap(part.partJson)),
                  ],
                ),
              ),
          ],
          userMessagesBefore: rows.userMessagesBefore,
        ),
        attachmentProjection: attachmentProjection,
        toolOutputDelivery: toolOutputDelivery,
      ),
    );
  }

  Future<ChatHistoryPage> _assemblePage({
    required List<HistoryMessagesTableData> messageRows,
    required List<HistoryPartsTableData> partRows,
    required AttachmentStorageScope storageScope,
    required int? nextCursor,
    required int? newerCursor,
    required int userMessagesBefore,
    required SessionPromptBefore promptBefore,
    required MessageAttachmentProjection attachmentProjection,
    required ToolOutputDelivery toolOutputDelivery,
  }) async {
    final partJsonByMessage = <String, List<String>>{};
    for (final row in partRows) {
      partJsonByMessage.putIfAbsent(row.messageId, () => []).add(row.partJson);
    }
    final messages = [
      for (final row in messageRows)
        _pageMessage(
          message: MessageWithParts(
            info: Message.fromJson(jsonDecodeMap(row.infoJson)),
            parts: await _rehydrateParts(
              storageScope: storageScope,
              partJsons: partJsonByMessage[row.messageId] ?? const [],
              attachmentProjection: attachmentProjection,
            ),
          ),
          toolOutputDelivery: toolOutputDelivery,
        ),
    ];
    return (
      messages: messages,
      nextCursor: nextCursor,
      newerCursor: newerCursor,
      userMessagesBefore: userMessagesBefore,
      promptBefore: promptBefore,
    );
  }

  /// A rehydrated message as every transcript page delivers it.
  MessageWithParts _pageMessage({
    required MessageWithParts message,
    required ToolOutputDelivery toolOutputDelivery,
  }) {
    final projected = message.withoutDuplicatedShellTitles();
    return switch (toolOutputDelivery) {
      ToolOutputDelivery.inline => projected,
      ToolOutputDelivery.onExpand => projected.withSummarizedToolOutput(),
    };
  }

  /// Stores one message, appending it after the current maximum when new.
  Future<void> upsertMessage({
    required String sessionId,
    required Message message,
    required int updatedAt,
  }) async {
    final existing = await _chatHistoryDao.getMessage(sessionId: sessionId, messageId: message.id);
    final seq = existing?.seq ?? (await _chatHistoryDao.getMaxSeq(sessionId: sessionId) ?? 0) + 1;
    final stored = switch (existing) {
      HistoryMessagesTableData(:final infoJson) => Message.fromJson(jsonDecodeMap(infoJson)),
      null => null,
    };
    await _chatHistoryDao.upsertMessage(
      row: HistoryMessagesTableData(
        sessionId: sessionId,
        messageId: message.id,
        seq: seq,
        infoJson: jsonEncode(_withStoredStamps(update: message, stored: stored).toJson()),
        updatedAt: updatedAt,
      ),
    );
    _messagesWritten.add((sessionId: sessionId, messageIds: {message.id}));
  }

  /// Stamps the user message [messageId] with [notSent] in place of its stored
  /// `sent` handoff, or of none when the harness stored the request without
  /// its live echo. It is an update at [updatedAt], so a later replay still
  /// pairs the row with its replayed turn. Any other stored stamp is left as it is.
  ///
  /// Returns the marked message with its text, which a request stored without
  /// its echo has not shown yet, or null when nothing was marked. A summary
  /// request is text only.
  Future<MessageWithParts?> markHandoffNotSent({
    required String sessionId,
    required String messageId,
    required MessageHandoffNotSent notSent,
    required int updatedAt,
  }) async {
    final existing = await _chatHistoryDao.getMessage(sessionId: sessionId, messageId: messageId);
    if (existing == null) return null;
    final stored = Message.fromJson(jsonDecodeMap(existing.infoJson));
    if (stored case MessageUser(handoff: MessageHandoffSent() || null)) {
      final marked = stored.copyWith(handoff: notSent);
      await _chatHistoryDao.upsertMessage(
        row: existing.copyWith(infoJson: jsonEncode(marked.toJson()), updatedAt: updatedAt),
      );
      final partRows = await _chatHistoryDao.getParts(sessionId: sessionId, messageIds: [messageId]);
      return MessageWithParts(
        info: marked,
        parts: [
          for (final row in partRows)
            if (_decodeStoredPart(json: jsonDecodeMap(row.partJson)) case final MessagePartText text) text,
        ],
      );
    }
    return null;
  }

  /// [update] with the prompt id, command invocation and handoff [stored]
  /// already carries, for each that [update] lacks: a later update or a replay
  /// of the same user turn doesn't know the stamps the bridge applied live. A
  /// notice stored as a Sesori row stays one when a later update of its echo
  /// arrives unstamped.
  Message _withStoredStamps({required Message update, required Message? stored}) {
    if ((update, stored) case (MessageUser(), final MessageAssistant sesori)
        when sesori.sender == MessageSender.sesori) {
      return sesori;
    }
    if ((update, stored) case (final MessageUser user, final MessageUser storedUser)
        when (user.promptId == null && storedUser.promptId != null) ||
            (user.invocation == null && storedUser.invocation != null) ||
            (user.handoff == null && storedUser.handoff != null)) {
      return user.copyWith(
        promptId: user.promptId ?? storedUser.promptId,
        invocation: user.invocation ?? storedUser.invocation,
        handoff: user.handoff ?? storedUser.handoff,
      );
    }
    return update;
  }

  /// Imported index -> stored context row index, pairing a replayed user turn
  /// with the stored invocation whose arguments are its whole text.
  ///
  /// Some harnesses record only a command's arguments, as a user turn of
  /// their own (DeepSeek `/plan <text>`, Hermes `/queue <text>`), and never the
  /// command. That turn is the run the stored card names, so it takes the
  /// card instead of showing as a bubble beside it. Only leftovers take part:
  /// a stored card with no replayed row of the same content, and a replayed
  /// turn with no stored row of the same content. The text must equal the
  /// arguments exactly, with one candidate on each side.
  Map<int, int> _argumentTurnPairs({
    required List<MessageWithParts> messages,
    required List<_SemanticMessageFingerprints?> importedFingerprints,
    required List<HistoryMessagesTableData> storedRows,
    required List<_SemanticMessageFingerprints?> storedFingerprints,
    required Set<String> storedIds,
    required Set<String> importedIds,
    required Set<String> pairedStoredIds,
    required Message Function({required HistoryMessagesTableData row}) infoOf,
  }) {
    final importedContents = {
      for (var index = 0; index < messages.length; index++)
        if (!storedIds.contains(messages[index].info.id)) ?importedFingerprints[index]?.content,
    };
    final storedContents = <String>{};
    final storedIndexesByArguments = <String, List<int>>{};
    for (var index = 0; index < storedRows.length; index++) {
      final row = storedRows[index];
      final fingerprint = storedFingerprints[index];
      if (importedIds.contains(row.messageId) || pairedStoredIds.contains(row.messageId) || fingerprint == null) {
        continue;
      }
      storedContents.add(fingerprint.content);
      if (importedContents.contains(fingerprint.content)) continue;
      if (infoOf(row: row) case MessageUser(
        invocation: CommandInvocation(:final arguments?),
      )) {
        storedIndexesByArguments.putIfAbsent(arguments, () => []).add(index);
      }
    }
    if (storedIndexesByArguments.isEmpty) return const {};

    final importedIndexesByText = <String, List<int>>{};
    for (var index = 0; index < messages.length; index++) {
      final message = messages[index];
      final content = importedFingerprints[index]?.content;
      if (storedIds.contains(message.info.id) || content == null || storedContents.contains(content)) continue;
      if (message.info case MessageUser(invocation: null)) {
        final text = message.parts.whereType<MessagePartText>().singleOrNull?.text;
        if (text != null && storedIndexesByArguments.containsKey(text)) {
          importedIndexesByText.putIfAbsent(text, () => []).add(index);
        }
      }
    }
    return {
      for (final MapEntry(key: text, value: importedIndexes) in importedIndexesByText.entries)
        if ((importedIndexes, storedIndexesByArguments[text]) case ([final importedIndex], [final storedIndex]))
          importedIndex: storedIndex,
    };
  }

  /// Stored context row indexes of the invocation turns the replay has no row
  /// of the same content for, other than [pairedStoredIndexes].
  Set<int> _leftoverInvocationIndexes({
    required List<_SemanticMessageFingerprints?> importedFingerprints,
    required List<HistoryMessagesTableData> storedRows,
    required List<_SemanticMessageFingerprints?> storedFingerprints,
    required Set<String> importedIds,
    required Set<String> pairedStoredIds,
    required Set<int> pairedStoredIndexes,
    required Message Function({required HistoryMessagesTableData row}) infoOf,
  }) {
    final importedContents = {for (final fingerprint in importedFingerprints) ?fingerprint?.content};
    final leftovers = <int>{};
    for (var index = 0; index < storedRows.length; index++) {
      final row = storedRows[index];
      final content = storedFingerprints[index]?.content;
      if (content == null ||
          importedContents.contains(content) ||
          importedIds.contains(row.messageId) ||
          pairedStoredIds.contains(row.messageId) ||
          pairedStoredIndexes.contains(index)) {
        continue;
      }
      if (_isInvocation(info: infoOf(row: row))) leftovers.add(index);
    }
    return leftovers;
  }

  bool _isStopped({required Message info}) => switch (info) {
    MessageError(kind: MessageErrorKind.stopped || MessageErrorKind.permissionRefused) => true,
    MessageUser() || MessageAssistant() || MessageError() => false,
  };

  bool _isInvocation({required Message info}) => switch (info) {
    MessageUser(invocation: CommandInvocation()) => true,
    MessageUser() || MessageAssistant() || MessageError() => false,
  };

  /// Imported index -> stored context row index, pairing a leftover stored
  /// invocation turn with the replayed user turn in its place.
  ///
  /// Some harnesses record a command run in a shape of their own, such as Oh
  /// My Pi replaying a prompt template as its expanded text. That turn is the
  /// run the stored card names, so it takes the card instead of showing as a
  /// bubble beside it. Only leftovers take part: [leftoverStoredIndexes], and
  /// a replayed user turn with no stored row of the same content. Both must
  /// sit between neighbors of the same content, with one candidate each side.
  Map<int, int> _reshapedTurnPairs({
    required List<MessageWithParts> messages,
    required List<_SemanticMessageFingerprints?> importedFingerprints,
    required List<_SemanticMessageFingerprints?> storedFingerprints,
    required Set<String> storedIds,
    required Set<int> leftoverStoredIndexes,
    required Set<int> pairedImportedIndexes,
  }) {
    if (leftoverStoredIndexes.isEmpty) return const {};
    final storedContents = {for (final fingerprint in storedFingerprints) ?fingerprint?.content};
    final storedIndexesBySlot = <String, List<int>>{};
    for (final index in leftoverStoredIndexes) {
      storedIndexesBySlot.putIfAbsent(_slot(fingerprints: storedFingerprints, index: index), () => []).add(index);
    }
    final importedIndexesBySlot = <String, List<int>>{};
    for (var index = 0; index < messages.length; index++) {
      final content = importedFingerprints[index]?.content;
      if (storedIds.contains(messages[index].info.id) ||
          pairedImportedIndexes.contains(index) ||
          content == null ||
          storedContents.contains(content)) {
        continue;
      }
      if (messages[index].info case MessageUser(invocation: null)) {
        final slot = _slot(fingerprints: importedFingerprints, index: index);
        if (storedIndexesBySlot.containsKey(slot)) importedIndexesBySlot.putIfAbsent(slot, () => []).add(index);
      }
    }
    return {
      for (final MapEntry(key: slot, value: importedIndexes) in importedIndexesBySlot.entries)
        if ((importedIndexes, storedIndexesBySlot[slot]) case ([final importedIndex], [final storedIndex]))
          importedIndex: storedIndex,
    };
  }

  /// The contents of the nearest comparable rows before and after [index].
  String _slot({required List<_SemanticMessageFingerprints?> fingerprints, required int index}) {
    String? previous;
    for (var before = index - 1; before >= 0 && previous == null; before--) {
      previous = fingerprints[before]?.content;
    }
    String? next;
    for (var after = index + 1; after < fingerprints.length && next == null; after++) {
      next = fingerprints[after]?.content;
    }
    return jsonEncode([previous, next]);
  }

  /// Imported indexes in transcript order, with each user turn that only the
  /// bridge names put back in front of the row that followed it in the store.
  ///
  /// The bridge's card is the record of that run, so it keeps the place it had
  /// live. A harness that records only a command's arguments can replay them
  /// after the command's own reply (DeepSeek `/plan <text>` replays "Plan mode
  /// on" first), and the card would otherwise drop below that reply.
  ///
  /// Turns go from the last stored one back, so a move never carries an
  /// already placed turn past its own successor.
  List<int> _importedOrder({
    required int importedCount,
    required Map<int, int> storedNamedTurns,
    required Map<int, int> importedIndexByStoredIndex,
  }) {
    final order = [for (var index = 0; index < importedCount; index++) index];
    final turnsFromLast = storedNamedTurns.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    for (final MapEntry(key: importedIndex, value: storedIndex) in turnsFromLast) {
      final successor = importedIndexByStoredIndex[storedIndex + 1];
      if (successor == null) continue;
      final from = order.indexOf(importedIndex);
      final to = order.indexOf(successor);
      if (to < from) {
        order
          ..removeAt(from)
          ..insert(to, importedIndex);
      }
    }
    return order;
  }

  /// Stores one part, spilling any inline attachment bytes to disk first.
  Future<void> upsertPart({
    required String sessionId,
    required AttachmentStorageScope storageScope,
    required MessagePart part,
    required int updatedAt,
  }) async {
    final existingOrder = await _chatHistoryDao.getPartOrderIndex(
      sessionId: sessionId,
      messageId: part.messageID,
      partId: part.id,
    );
    final orderIndex =
        existingOrder ??
        (await _chatHistoryDao.getMaxPartOrderIndex(sessionId: sessionId, messageId: part.messageID) ?? -1) + 1;
    final boundedPart = _hasInlineImage(part: part)
        ? await _boundPartForTranscriptRetention(sessionId: sessionId, part: part, orderIndex: orderIndex)
        : part;
    await _chatHistoryDao.upsertPart(
      row: HistoryPartsTableData(
        sessionId: sessionId,
        messageId: boundedPart.messageID,
        partId: boundedPart.id,
        orderIndex: orderIndex,
        partJson: await _encodePart(storageScope: storageScope, part: boundedPart),
        updatedAt: updatedAt,
      ),
    );
    _messagesWritten.add((sessionId: sessionId, messageIds: {part.messageID}));
  }

  Future<MessagePart> _boundPartForTranscriptRetention({
    required String sessionId,
    required MessagePart part,
    required int orderIndex,
  }) async {
    final rows = await _chatHistoryDao.getParts(sessionId: sessionId, messageIds: [part.messageID]);
    var remainingBytes = maxTranscriptImageCollectionBytes;
    for (final row in rows) {
      if (row.orderIndex == orderIndex) continue;
      remainingBytes -= _storedImageBytes(partJson: row.partJson);
    }

    MessageAttachment bound({required MessageAttachment attachment}) {
      if (attachment case MessageAttachmentInlineImage(:final mime, :final base64, :final filename)) {
        final decodedBytes = decodedBase64Length(base64Data: base64);
        if (decodedBytes > remainingBytes) {
          return MessageAttachment.metadata(mime: mime, filename: filename);
        }
        remainingBytes -= decodedBytes;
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

  bool _hasInlineImage({required MessagePart part}) => switch (part) {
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

  int _storedImageBytes({required String partJson}) {
    final json = jsonDecodeMap(partJson);
    var total = 0;

    void add(Map<String, dynamic> attachment) {
      if (attachment["source"] != "stored_file") return;
      final byteLength = attachment["byteLength"];
      if (byteLength is int && byteLength > 0) total += byteLength;
    }

    final Object? attachmentValue = json["attachment"];
    if (attachmentValue case final Map<dynamic, dynamic> attachment) {
      add(Map<String, dynamic>.from(attachment));
    }
    final Object? stateValue = json["state"];
    if (stateValue case final Map<dynamic, dynamic> state) {
      final typedState = Map<String, dynamic>.from(state);
      final Object? attachmentsValue = typedState["attachments"];
      if (attachmentsValue case final List<dynamic> attachments) {
        for (final attachment in attachments) {
          final Object? attachmentValue = attachment;
          if (attachmentValue is Map<dynamic, dynamic>) add(Map<String, dynamic>.from(attachmentValue));
        }
      }
    }
    return total;
  }

  /// One stored part projected for delivery, or null when the row is gone.
  ///
  /// The legacy inline budget is consumed by the part's stored siblings in
  /// collection order first, so a message whose images arrive as separate part
  /// updates degrades exactly where one combined page would.
  Future<MessagePart?> projectStoredPart({
    required String sessionId,
    required AttachmentStorageScope storageScope,
    required String messageId,
    required String partId,
    required MessageAttachmentProjection attachmentProjection,
  }) async {
    final rows = await _chatHistoryDao.getParts(sessionId: sessionId, messageIds: [messageId]);
    var remainingInlineBytes = maxInlineMessageAttachmentBytes;
    for (final row in rows) {
      final projected = await _rehydratePart(
        storageScope: storageScope,
        partJson: row.partJson,
        attachmentProjection: attachmentProjection,
        remainingInlineBytes: remainingInlineBytes,
      );
      if (row.partId == partId) return projected.part;
      remainingInlineBytes = projected.remainingInlineBytes;
    }
    return null;
  }

  /// Replaces each stored part that [rewrite] returns a replacement for, in
  /// place, and returns the identity of each rewritten row.
  ///
  /// Only rows whose JSON holds a `status` of one of [statuses] are read and
  /// offered to [rewrite], so a sweep does not load a whole transcript.
  /// Spilled attachments do not survive a decode, so a replacement keeps the
  /// row's stored attachments: a rewrite may change a part's state, never its
  /// attachments.
  Future<List<StoredPartRef>> rewriteStoredParts({
    required String sessionId,
    required Set<ToolStatus> statuses,
    required int updatedAt,
    required MessagePart? Function({required MessagePart part}) rewrite,
  }) async {
    // Every ToolStatus wire value equals its enum name.
    final statusMarkers = [for (final status in statuses) '"status":"${status.name}"'];
    final rows = await _chatHistoryDao.getPartsContaining(sessionId: sessionId, markers: statusMarkers);
    final rewritten = <StoredPartRef>[];
    for (final row in rows) {
      final Map<String, dynamic> storedJson;
      final MessagePart part;
      try {
        storedJson = jsonDecodeMap(row.partJson);
        part = MessagePart.fromJson(storedJson);
      } on Object catch (error, stackTrace) {
        Log.w(
          "Skipping an undecodable stored part ${row.partId} of session $sessionId during a rewrite",
          error,
          stackTrace,
        );
        continue;
      }
      final replacement = rewrite(part: part);
      if (replacement == null) continue;
      await _chatHistoryDao.upsertPart(
        row: row.copyWith(
          partJson: jsonEncode(_withStoredAttachments(json: replacement.toJson(), storedJson: storedJson)),
          updatedAt: updatedAt,
        ),
      );
      rewritten.add((messageId: row.messageId, partId: row.partId));
    }
    return rewritten;
  }

  /// [json] with the attachments of [storedJson], at the places
  /// [_encodePart] spills them.
  Map<String, dynamic> _withStoredAttachments({
    required Map<String, dynamic> json,
    required Map<String, dynamic> storedJson,
  }) {
    if (storedJson.containsKey("attachment")) json["attachment"] = storedJson["attachment"];
    if ((storedJson["state"], json["state"])
        case (
          final Map<String, dynamic> storedState,
          final Map<String, dynamic> state,
        )
        when storedState.containsKey("attachments")) {
      state["attachments"] = storedState["attachments"];
    }
    return json;
  }

  Future<void> deleteMessage({required String sessionId, required String messageId}) async {
    await _chatHistoryDao.deleteMessage(sessionId: sessionId, messageId: messageId);
    _messagesWritten.add((sessionId: sessionId, messageIds: {messageId}));
  }

  Future<void> deletePart({
    required String sessionId,
    required String messageId,
    required String partId,
  }) async {
    await _chatHistoryDao.deletePart(sessionId: sessionId, messageId: messageId, partId: partId);
    _messagesWritten.add((sessionId: sessionId, messageIds: {messageId}));
  }

  /// Replaces the session's transcript with [messages], numbering them in
  /// transcript order.
  ///
  /// Rows the transcript does not contain are retained only when they were
  /// written after [lastImportedAt], the moment the previous import finished.
  /// Those are the rows that import could not have covered: a live capture
  /// since, or one the backend never reports at all. An older row was in an
  /// earlier transcript and is not in this one, so the backend removed it —
  /// an edited message rolls its session back, and a bridge that was not
  /// watching that backend sees the removal only as this gap. Keeping it would
  /// restore messages the user deleted elsewhere. A session with no completed
  /// import has no such line to draw, so stored rows are otherwise kept. So are
  /// the turns before the first row the transcript still holds: a harness can
  /// replay a compacted session from its compaction on, and a removal elsewhere
  /// ends a transcript instead of cutting its start.
  ///
  /// Backend replay identities can differ from the live identities Sesori
  /// assigned to the same visible messages. Normalized semantic matching in the
  /// same nearest-distinct visible-message context drops retained duplicates up
  /// to the imported multiplicity while preserving truly live-only rows and
  /// additional identical messages. Exact identities consume replay capacity
  /// first and anchor neighboring context by ID even when their payload changes.
  /// Only stored rows whose content the replay holds shape semantic context,
  /// stale rows due for removal included, so a row the replay doesn't hold
  /// never separates the replayed rows around it. A compaction row matches by
  /// its creation time instead of its neighbors and is no neighbor itself, and a
  /// repeated run matches only occurrences with equal creation times. A unique
  /// exact standalone-tool identity can additionally anchor one adjacent
  /// assistant/tool/assistant replay window when replay strictly completes the
  /// retained final text; every other field, part, order, and known time must
  /// agree. Conflicting known times also keep singleton rows distinct, while
  /// internal parts hidden from clients do not affect visible equivalence. The
  /// imported row remains authoritative for replay metadata.
  ///
  /// [interruptedAfterMessageId] is the stored row a bridge stop may have cut
  /// its turn off after, if any. While that row is still the store's newest,
  /// it matches by its previous neighbor and content alone (see
  /// [_interruptedTailPair]).
  ///
  /// Unless [isTurnOver], a reply row without content may still fill, so it
  /// stays; afterwards it goes once the replay holds its prompt.
  ///
  /// With [replayRenamesMessages] a stored user message never goes only because
  /// the replay lacks it (see [_turnsTheReplayLacks]).
  ///
  /// Returns, for each stored row an imported row replaced under a different
  /// id, that imported row's id, and for a removed one the row now in its place.
  ///
  /// Retained rows rejoin the imported transcript at their recorded message
  /// time while their relative order stays stable. Thus an older backend-only
  /// row cannot jump to the newest edge on re-import, while a genuinely newer
  /// live row stays there. A user turn named only by the bridge keeps its
  /// stored place before its stored successor (see [_importedOrder]). Any row
  /// the replay doesn't hold at all, retained without a time the import can
  /// order it by, keeps its place before the closest stored row below it; only
  /// a row with no imported row below it stays at the newest edge.
  Future<Map<String, String>> replaceSessionMessages({
    required String sessionId,
    required AttachmentStorageScope storageScope,
    required List<MessageWithParts> messages,
    required int? lastImportedAt,
    required int watermark,
    required int backendActivityAt,
    required int syncedAt,
    required String? interruptedAfterMessageId,
    required bool isTurnOver,
    required bool replayRenamesMessages,
  }) async {
    final pace = _EventLoopPace();
    final importedIds = {for (final message in messages) message.info.id};
    final (messages: writtenRows, parts: writtenPartRows) = await _storedRowsInSteps(sessionId: sessionId);
    // After every row already stored: one captured in the same millisecond
    // would pass for a row this import wrote.
    final importedAt = writtenRows.map((row) => row.updatedAt + 1).fold(syncedAt, max);
    final (:newIds, :keptPlaces) = replayRenamesMessages && lastImportedAt != null
        ? await _turnsTheReplayLacks(
            messages: messages,
            storedRows: writtenRows,
            storedPartRows: writtenPartRows,
            lastImportedAt: lastImportedAt,
            syncedAt: importedAt,
            pace: pace,
          )
        : (newIds: const <String, String>{}, keptPlaces: const <String, int>{});
    final storedRows = [
      for (final row in writtenRows)
        if (newIds[row.messageId] case final id?) _withMessageId(row: row, messageId: id) else row,
    ];
    final storedPartRows = [
      for (final row in writtenPartRows)
        if (newIds[row.messageId] case final id?) _partWithMessageId(row: row, messageId: id) else row,
    ];
    final storedIds = {for (final row in storedRows) row.messageId};
    final storedPartJsonByMessage = <String, List<String>>{};
    for (final row in storedPartRows) {
      storedPartJsonByMessage.putIfAbsent(row.messageId, () => []).add(row.partJson);
    }

    // Decoded once: the matching below asks for a row's message many times.
    final storedInfoById = <String, Message>{};
    Message infoOf({required HistoryMessagesTableData row}) =>
        storedInfoById[row.messageId] ??= Message.fromJson(jsonDecodeMap(row.infoJson));
    for (final row in storedRows) {
      await pace.letOthersRun();
      infoOf(row: row);
    }

    final importedMessageRows = <HistoryMessagesTableData>[];
    final importedPartJsonByMessage = <String, List<String>>{};
    final partRows = <HistoryPartsTableData>[];
    // Imported index -> where its parts start in [partRows].
    final partRowStarts = <int>[];
    var seq = 0;
    for (final message in messages) {
      await pace.letOthersRun();
      partRowStarts.add(partRows.length);
      seq++;
      final infoJson = jsonEncode(message.info.toJson());
      importedMessageRows.add(
        HistoryMessagesTableData(
          sessionId: sessionId,
          messageId: message.info.id,
          seq: seq,
          infoJson: infoJson,
          updatedAt: importedAt,
        ),
      );
      for (var index = 0; index < message.parts.length; index++) {
        final part = message.parts[index];
        final partJson = await _encodePart(storageScope: storageScope, part: part);
        importedPartJsonByMessage.putIfAbsent(message.info.id, () => []).add(partJson);
        partRows.add(
          HistoryPartsTableData(
            sessionId: sessionId,
            messageId: message.info.id,
            partId: part.id,
            orderIndex: index,
            partJson: partJson,
            updatedAt: importedAt,
          ),
        );
      }
    }

    // A replay that holds every stored row under its own id leaves nothing to
    // match by content, so no row needs a fingerprint.
    final matchesByContent = storedRows.any((row) => !importedIds.contains(row.messageId));
    final importedSemanticFingerprints = <_SemanticMessageFingerprints?>[];
    for (var index = 0; index < messages.length; index++) {
      if (!matchesByContent) {
        importedSemanticFingerprints.add(null);
        continue;
      }
      await pace.letOthersRun();
      final message = messages[index];
      importedSemanticFingerprints.add(
        await _semanticMessageFingerprints(
          sessionId: sessionId,
          messageId: message.info.id,
          storageScope: storageScope,
          infoJson: importedMessageRows[index].infoJson,
          partJsons: importedPartJsonByMessage[message.info.id] ?? const [],
        ),
      );
    }

    final importedIndexById = {
      for (var index = 0; index < messages.length; index++) messages[index].info.id: index,
    };
    final storedFingerprintById = <String, _SemanticMessageFingerprints?>{};
    for (final row in storedRows) {
      if (!matchesByContent) break;
      await pace.letOthersRun();
      if (importedIndexById[row.messageId] case final index?
          when importedMessageRows[index].infoJson == row.infoJson &&
              const ListEquality<String>().equals(
                importedPartJsonByMessage[row.messageId],
                storedPartJsonByMessage[row.messageId],
              )) {
        storedFingerprintById[row.messageId] = importedSemanticFingerprints[index];
        continue;
      }
      storedFingerprintById[row.messageId] = await _semanticMessageFingerprints(
        sessionId: sessionId,
        messageId: row.messageId,
        storageScope: storageScope,
        infoJson: row.infoJson,
        partJsons: storedPartJsonByMessage[row.messageId] ?? const [],
      );
    }
    bool isCurrent(HistoryMessagesTableData row) => lastImportedAt == null || row.updatedAt > lastImportedAt;
    final storedContextRows = [
      for (final row in storedRows)
        if (importedIds.contains(row.messageId) || isCurrent(row)) row,
    ];
    final storedSemanticFingerprints = [for (final row in storedContextRows) storedFingerprintById[row.messageId]];

    final anchoredReplayExtensionStoredIds = _anchoredReplayExtensionStoredIds(
      importedMessages: messages,
      importedFingerprints: importedSemanticFingerprints,
      storedRows: storedContextRows,
      storedFingerprints: storedSemanticFingerprints,
      importedIds: importedIds,
      storedIds: storedIds,
    );

    final argumentTurnPairsByText = _argumentTurnPairs(
      messages: messages,
      importedFingerprints: importedSemanticFingerprints,
      storedRows: storedContextRows,
      storedFingerprints: storedSemanticFingerprints,
      storedIds: storedIds,
      importedIds: importedIds,
      pairedStoredIds: anchoredReplayExtensionStoredIds,
      infoOf: infoOf,
    );
    final leftoverInvocationIndexes = _leftoverInvocationIndexes(
      importedFingerprints: importedSemanticFingerprints,
      storedRows: storedContextRows,
      storedFingerprints: storedSemanticFingerprints,
      importedIds: importedIds,
      pairedStoredIds: anchoredReplayExtensionStoredIds,
      pairedStoredIndexes: argumentTurnPairsByText.values.toSet(),
      infoOf: infoOf,
    );
    // Imported index -> the stored invocation row its replayed turn replaces,
    // by argument text or by place. Both sides anchor their neighbors as one
    // identity, as exact ids do.
    final invocationTurnPairs = {
      ...argumentTurnPairsByText,
      ..._reshapedTurnPairs(
        messages: messages,
        importedFingerprints: importedSemanticFingerprints,
        storedFingerprints: storedSemanticFingerprints,
        storedIds: storedIds,
        leftoverStoredIndexes: leftoverInvocationIndexes,
        pairedImportedIndexes: argumentTurnPairsByText.keys.toSet(),
      ),
    };
    final invocationTurnAnchors = {
      for (final MapEntry(key: importedIndex, value: storedIndex) in invocationTurnPairs.entries)
        importedIndex: _exactIdentityAnchor(messageId: storedContextRows[storedIndex].messageId),
    };
    final storedInvocationTurnAnchors = {
      for (final MapEntry(key: importedIndex, value: storedIndex) in invocationTurnPairs.entries)
        storedIndex: invocationTurnAnchors[importedIndex],
    };

    final importedSemanticContexts = _semanticContextFingerprints(
      fingerprints: importedSemanticFingerprints,
      anchorOverrides: [
        for (var index = 0; index < messages.length; index++)
          storedIds.contains(messages[index].info.id)
              ? _exactIdentityAnchor(messageId: messages[index].info.id)
              : invocationTurnAnchors[index],
      ],
    );
    // Neighbors come from every stored row the replay holds by id or by its
    // neighbor fingerprint, stale ones included: Oh My Pi replays under fresh ids, so a live turn
    // after an import otherwise has no stored row before it. A row the replay
    // doesn't hold at all sits between its neighbors without separating them,
    // such as a command Hermes runs itself or a failed reply Oh My Pi never
    // replays.
    final importedNeighbors = {for (final fingerprint in importedSemanticFingerprints) ?fingerprint?.context};
    final storedContextIndexById = {
      for (var index = 0; index < storedContextRows.length; index++) storedContextRows[index].messageId: index,
    };
    final neighborContexts = _semanticContextFingerprints(
      fingerprints: [
        for (final row in storedRows)
          switch (storedFingerprintById[row.messageId]) {
            final fingerprint?
                when importedIds.contains(row.messageId) || importedNeighbors.contains(fingerprint.context) =>
              fingerprint,
            _ => null,
          },
      ],
      anchorOverrides: [
        for (final row in storedRows)
          importedIds.contains(row.messageId)
              ? _exactIdentityAnchor(messageId: row.messageId)
              : storedInvocationTurnAnchors[storedContextIndexById[row.messageId]],
      ],
    );
    final storedSemanticContexts = List<String?>.filled(storedContextRows.length, null);
    for (var index = 0; index < storedRows.length; index++) {
      if (storedContextIndexById[storedRows[index].messageId] case final contextIndex?) {
        storedSemanticContexts[contextIndex] = neighborContexts[index];
      }
    }
    final importedIndexesByContext = <String, List<int>>{};
    for (var index = 0; index < importedSemanticContexts.length; index++) {
      if (storedIds.contains(messages[index].info.id) || invocationTurnPairs.containsKey(index)) continue;
      final fingerprint = importedSemanticContexts[index];
      if (fingerprint != null) importedIndexesByContext.putIfAbsent(fingerprint, () => []).add(index);
    }

    final storedIndexesByContext = <String, List<int>>{};
    for (var index = 0; index < storedContextRows.length; index++) {
      final row = storedContextRows[index];
      if (importedIds.contains(row.messageId) || storedInvocationTurnAnchors.containsKey(index)) continue;
      final fingerprint = storedSemanticContexts[index];
      if (fingerprint != null) storedIndexesByContext.putIfAbsent(fingerprint, () => []).add(index);
    }

    // A stale row the replay holds stands for a replayed occurrence too. A
    // current row sharing its context is no unique match: skipping a live row
    // the replay doesn't hold can make a live-only reply look like it.
    final staleContexts = {
      for (var index = 0; index < storedRows.length; index++)
        if (!storedContextIndexById.containsKey(storedRows[index].messageId)) ?neighborContexts[index],
    };

    final semanticallyImportedStoredIds = <String>{...anchoredReplayExtensionStoredIds};
    // Imported index -> the stored context row it replaces by content.
    final semanticPairs = <int, int>{};
    for (final entry in storedIndexesByContext.entries) {
      final importedIndexes = importedIndexesByContext[entry.key] ?? const [];
      final storedIndexes = entry.value;
      if (importedIndexes.length == 1 && storedIndexes.length == 1 && !staleContexts.contains(entry.key)) {
        final importedCreatedAt = importedSemanticFingerprints[importedIndexes.single]?.createdAt;
        final storedCreatedAt = storedSemanticFingerprints[storedIndexes.single]?.createdAt;
        if (importedCreatedAt == null || storedCreatedAt == null || importedCreatedAt == storedCreatedAt) {
          semanticallyImportedStoredIds.add(storedContextRows[storedIndexes.single].messageId);
          semanticPairs[importedIndexes.single] = storedIndexes.single;
        }
        continue;
      }

      // A repeated run is ambiguous by content and order alone, even when both
      // sides have the same count. Match only equal creation times; null or
      // differing times stay retained rather than risking deletion of a
      // separate live-only occurrence.
      final storedIndexesByCreatedAt = <int, List<int>>{};
      for (final index in storedIndexes) {
        final createdAt = storedSemanticFingerprints[index]?.createdAt;
        if (createdAt != null) storedIndexesByCreatedAt.putIfAbsent(createdAt, () => []).add(index);
      }
      final importedIndexesByCreatedAt = <int, List<int>>{};
      for (final index in importedIndexes) {
        final createdAt = importedSemanticFingerprints[index]?.createdAt;
        if (createdAt != null) importedIndexesByCreatedAt.putIfAbsent(createdAt, () => []).add(index);
      }
      for (final entry in importedIndexesByCreatedAt.entries) {
        final matchingStoredIndexes = storedIndexesByCreatedAt[entry.key] ?? const [];
        final matchCount = min(entry.value.length, matchingStoredIndexes.length);
        for (var index = 0; index < matchCount; index++) {
          semanticallyImportedStoredIds.add(storedContextRows[matchingStoredIndexes[index]].messageId);
          semanticPairs[entry.value[index]] = matchingStoredIndexes[index];
        }
      }
    }

    for (final MapEntry(key: importedIndex, value: storedIndex) in invocationTurnPairs.entries) {
      semanticallyImportedStoredIds.add(storedContextRows[storedIndex].messageId);
      semanticPairs[importedIndex] = storedIndex;
    }

    // A notice is the bridge's own words, so its replayed row is the one
    // saying the same wherever the harness put it: a notice sent while a turn
    // runs is stored where the bridge sent it, but a harness that queues it
    // replays it where the turn took it in. Equal notices stay ambiguous.
    final importedNoticesByContent = <String, List<(int, _SemanticMessageFingerprints)>>{};
    for (var index = 0; index < messages.length; index++) {
      if (storedIds.contains(messages[index].info.id) || semanticPairs.containsKey(index)) continue;
      if ((messages[index].info, importedSemanticFingerprints[index]) case (
        MessageAssistant(sender: MessageSender.sesori),
        final fingerprint?,
      )) {
        importedNoticesByContent.putIfAbsent(fingerprint.content, () => []).add((index, fingerprint));
      }
    }
    final storedNoticesByContent = <String, List<(int, _SemanticMessageFingerprints)>>{};
    for (var index = 0; index < storedContextRows.length; index++) {
      final row = storedContextRows[index];
      if (importedIds.contains(row.messageId) || semanticallyImportedStoredIds.contains(row.messageId)) continue;
      // A row the comparison couldn't read can't be decoded here either.
      final fingerprint = storedSemanticFingerprints[index];
      if (fingerprint == null) continue;
      if (infoOf(row: row) case MessageAssistant(sender: MessageSender.sesori)) {
        storedNoticesByContent.putIfAbsent(fingerprint.content, () => []).add((index, fingerprint));
      }
    }
    for (final MapEntry(key: content, value: storedIndexes) in storedNoticesByContent.entries) {
      // A notice can repeat word for word, so known times that differ mark
      // two occurrences.
      if ((storedIndexes, importedNoticesByContent[content])
          case (
            [(final storedIndex, final storedFingerprint)],
            [(final importedIndex, final importedFingerprint)],
          )
          when _knownTimesAgree(imported: importedFingerprint, stored: storedFingerprint)) {
        semanticallyImportedStoredIds.add(storedContextRows[storedIndex].messageId);
        semanticPairs[importedIndex] = storedIndex;
      }
    }

    for (final (:importedIndex, :storedIndex) in _turnPairs(
      messages: messages,
      importedFingerprints: importedSemanticFingerprints,
      storedRows: storedRows,
      storedFingerprintById: storedFingerprintById,
      storedContextIndexById: storedContextIndexById,
      semanticPairs: semanticPairs,
      infoOf: infoOf,
    )) {
      semanticallyImportedStoredIds.add(storedContextRows[storedIndex].messageId);
      semanticPairs[importedIndex] = storedIndex;
    }

    if (_interruptedTailPair(
          interruptedAfterMessageId: newIds[interruptedAfterMessageId] ?? interruptedAfterMessageId,
          staleContexts: staleContexts,
          messages: messages,
          importedFingerprints: importedSemanticFingerprints,
          importedContexts: importedSemanticContexts,
          storedRows: storedContextRows,
          storedFingerprints: storedSemanticFingerprints,
          storedContexts: storedSemanticContexts,
          storedIds: storedIds,
          // A row the replay holds under its own id is that row already.
          pairedStoredIds: {...importedIds, ...semanticallyImportedStoredIds},
          pairedImportedIndexes: semanticPairs.keys.toSet(),
        )
        case (:final importedIndex, :final storedIndex)) {
      semanticallyImportedStoredIds.add(storedContextRows[storedIndex].messageId);
      semanticPairs[importedIndex] = storedIndex;
    }

    final importedIndexByStoredIndex = <int, int>{};
    // Imported index -> its stored row, for a user turn named only by the bridge.
    final storedNamedTurns = <int, int>{};
    for (var index = 0; index < messages.length; index++) {
      final imported = messages[index].info;
      final exactStoredIndex = storedContextIndexById[imported.id];
      final storedIndex = exactStoredIndex ?? semanticPairs[index];
      if (storedIndex != null) importedIndexByStoredIndex[storedIndex] = index;
      if (storedIndex == null || (matchesByContent && storedSemanticFingerprints[storedIndex] == null)) continue;
      await pace.letOthersRun();
      final stored = infoOf(row: storedContextRows[storedIndex]);
      if ((imported, stored) case (MessageUser(invocation: null), MessageUser(invocation: _?))) {
        storedNamedTurns[index] = storedIndex;
      }
      // The stored row's stamps and time survive the import that replaces it,
      // unless the import carries its own: a replay that can't date a row
      // keeps the time it was captured live with.
      final dated = imported.time == null && stored.time != null ? imported.copyWith(time: stored.time) : imported;
      final notice = _reconciledNotice(imported: dated, stored: stored, sameIdentity: exactStoredIndex != null);
      final reconciled = notice ?? _withStoredStamps(update: dated, stored: stored);
      if (!identical(reconciled, imported)) {
        importedMessageRows[index] = importedMessageRows[index].copyWith(infoJson: jsonEncode(reconciled.toJson()));
      }
      final storedPartJsons = storedPartJsonByMessage[stored.id] ?? const [];
      for (final (partIndex, part) in messages[index].parts.indexed) {
        final refused = _withStoredRefusal(part: part, storedPartJsons: storedPartJsons);
        if (identical(refused, part)) continue;
        final rowIndex = partRowStarts[index] + partIndex;
        partRows[rowIndex] = partRows[rowIndex].copyWith(
          partJson: await _encodePart(storageScope: storageScope, part: refused),
        );
      }
    }

    // Stored row id -> the index of the imported row that replaces it.
    final importedIndexByStoredId = {
      for (var index = 0; index < messages.length; index++)
        if (storedIds.contains(messages[index].info.id)) messages[index].info.id: index,
      for (final MapEntry(key: importedIndex, value: storedIndex) in semanticPairs.entries)
        storedContextRows[storedIndex].messageId: importedIndex,
    };

    // Rows an earlier import wrote are replaced by this one, but an invocation
    // turn among them keeps its name: the replayed turn of the same content
    // takes it, and one the replay doesn't hold (Oh My Pi drops its own skill
    // runs) stays in its place with the reply rows the replay doesn't hold.
    // Its place comes from the stale rows the replay holds once by content.
    final keptStaleIds = {...keptPlaces.keys};
    final staleRows = [
      for (final row in storedRows)
        if (!importedIds.contains(row.messageId) && !isCurrent(row)) row,
    ];
    if (staleRows.any((row) => _isInvocation(info: infoOf(row: row)))) {
      final importedIndexesByContent = <String, List<int>>{};
      for (var index = 0; index < messages.length; index++) {
        if (importedSemanticFingerprints[index]?.content case final content?) {
          importedIndexesByContent.putIfAbsent(content, () => []).add(index);
        }
      }
      final staleRowsByContent = <String, List<HistoryMessagesTableData>>{};
      for (final row in staleRows) {
        if (storedFingerprintById[row.messageId] case final fingerprint?) {
          staleRowsByContent.putIfAbsent(fingerprint.content, () => []).add(row);
        }
      }
      // A row the previous import wrote and this replay lacks was removed by
      // the harness (an edit or a rollback), so only live rows can stay. An
      // import writes its rows at its own sync time, the line [isCurrent]
      // draws too.
      final unreplayedStaleIds = <String>{};
      for (final MapEntry(key: content, value: rows) in staleRowsByContent.entries) {
        final importedIndexes = importedIndexesByContent[content];
        if (importedIndexes == null) {
          final liveRows = [
            for (final row in rows)
              if (row.updatedAt != lastImportedAt) row,
          ];
          unreplayedStaleIds.addAll([for (final row in liveRows) row.messageId]);
          keptStaleIds.addAll([
            for (final row in liveRows)
              if (_isInvocation(info: infoOf(row: row))) row.messageId,
          ]);
          continue;
        }
        if ((rows, importedIndexes) case ([final row], [final index])) {
          importedIndexByStoredId[row.messageId] = index;
          final imported = messages[index].info;
          final pairedInImport = storedIds.contains(imported.id) || semanticPairs.containsKey(index);
          if (!pairedInImport && imported is MessageUser && imported.invocation == null) {
            final reconciled = _withStoredStamps(
              update: imported,
              stored: infoOf(row: row),
            );
            if (!identical(reconciled, imported)) {
              importedMessageRows[index] = importedMessageRows[index].copyWith(
                infoJson: jsonEncode(reconciled.toJson()),
              );
            }
          }
        }
      }
      // A run the replay doesn't hold keeps the reply rows it doesn't hold
      // either (Hermes records neither for `/compress`). Any other row, the
      // replayed turns included, ends the run.
      var inUnreplayedRun = false;
      for (final row in storedRows) {
        if (keptStaleIds.contains(row.messageId)) {
          inUnreplayedRun = true;
        } else if (inUnreplayedRun && unreplayedStaleIds.contains(row.messageId) && infoOf(row: row) is! MessageUser) {
          keptStaleIds.add(row.messageId);
        } else {
          inUnreplayedRun = false;
        }
      }
    }
    // A stopped turn keeps the rows the replay doesn't hold, up to its stopped
    // row: Codex records none of the reply it was streaming, and most ACP
    // harnesses record no stop at all. The turn lasts while the replay still
    // holds its prompt; a rollback that removes the prompt removes the rest.
    bool replayHolds(HistoryMessagesTableData row) =>
        importedIds.contains(row.messageId) || semanticallyImportedStoredIds.contains(row.messageId);
    // Removed empty reply -> the row an interruption recorded after it moves
    // to: the kept row above it, or else the end of the replayed turn.
    final emptyReplyAnchors = <String, String>{};
    var turnStart = 0;
    for (var index = 0; index <= storedRows.length; index++) {
      if (index < storedRows.length && infoOf(row: storedRows[index]) is! MessageUser) continue;
      final turn = storedRows.sublist(turnStart, index);
      turnStart = index;
      if (turn.isEmpty || infoOf(row: turn.first) is! MessageUser || !replayHolds(turn.first)) continue;
      if (importedIndexByStoredId[turn.first.messageId] case final promptIndex? when isTurnOver) {
        var anchorId = messages[_importedTurnEnd(messages: messages, promptIndex: promptIndex)].info.id;
        for (final row in turn) {
          if (replayHolds(row) || !isCurrent(row)) continue;
          final fingerprint = storedFingerprintById[row.messageId];
          if (fingerprint != null && _hasNoReplyContent(row: fingerprint)) {
            emptyReplyAnchors[row.messageId] = anchorId;
          } else {
            anchorId = row.messageId;
          }
        }
      }
      final stoppedIndex = turn.lastIndexWhere((row) => _isStopped(info: infoOf(row: row)));
      if (stoppedIndex < 0) continue;
      keptStaleIds.addAll([
        for (final row in turn.sublist(1, stoppedIndex + 1))
          if (!replayHolds(row)) row.messageId,
      ]);
    }

    // A compacted session can replay from the compaction on. The turns stored
    // before the first row it still holds stay, unless the replay has another
    // user message in their place.
    final firstHeld = storedRows.indexWhere((row) => importedIndexByStoredId.containsKey(row.messageId));
    if (firstHeld > 0) {
      final before = storedRows.sublist(0, firstHeld);
      final replayedBefore = messages.take(importedIndexByStoredId[storedRows[firstHeld].messageId] ?? 0);
      if (before.any((row) => infoOf(row: row) is MessageUser) &&
          !replayedBefore.any((message) => message.info is MessageUser)) {
        keptStaleIds.addAll([for (final row in before) row.messageId]);
      }
    }

    final retained = [
      for (final row in storedRows)
        if (!importedIds.contains(row.messageId) &&
            !semanticallyImportedStoredIds.contains(row.messageId) &&
            !emptyReplyAnchors.containsKey(row.messageId) &&
            (isCurrent(row) || keptStaleIds.contains(row.messageId)))
          row,
    ];
    // Stored row id -> the imported row replacing the closest stored row below
    // it. A retained row the replay doesn't hold goes before that row when
    // creation times can't order it, so it keeps its place.
    final importedIndexBelow = <String, int>{};
    int? below;
    for (final row in storedRows.reversed) {
      if (below != null) importedIndexBelow[row.messageId] = below;
      below = importedIndexByStoredId[row.messageId] ?? below;
    }
    importedIndexBelow.addAll(keptPlaces);
    final retainedCreatedAt = [
      for (final row in retained) infoOf(row: row).time?.created,
    ];
    int? nextRetainedCreatedAt;
    for (var index = retainedCreatedAt.length - 1; index >= 0; index--) {
      nextRetainedCreatedAt = retainedCreatedAt[index] ?? nextRetainedCreatedAt;
      retainedCreatedAt[index] = nextRetainedCreatedAt;
    }
    int? previousRetainedCreatedAt;
    for (var index = 0; index < retainedCreatedAt.length; index++) {
      final createdAt = retainedCreatedAt[index] ?? previousRetainedCreatedAt;
      if (createdAt == null) continue;
      final orderedCreatedAt = previousRetainedCreatedAt == null || createdAt >= previousRetainedCreatedAt
          ? createdAt
          : previousRetainedCreatedAt;
      retainedCreatedAt[index] = orderedCreatedAt;
      previousRetainedCreatedAt = orderedCreatedAt;
    }

    final importedOrder = _importedOrder(
      importedCount: messages.length,
      storedNamedTurns: storedNamedTurns,
      importedIndexByStoredIndex: importedIndexByStoredIndex,
    );
    final orderPositions = {
      for (var position = 0; position < importedOrder.length; position++) importedOrder[position]: position,
    };
    // A retained row's place in [importedOrder].
    final retainedAnchors = [
      for (final row in retained) orderPositions[importedIndexBelow[row.messageId]],
    ];
    final messageRows = <HistoryMessagesTableData>[];
    var importedIndex = 0;
    var retainedIndex = 0;
    while (importedIndex < importedOrder.length || retainedIndex < retained.length) {
      final useRetained =
          importedIndex == importedOrder.length ||
          (retainedIndex < retained.length &&
              switch ((retainedCreatedAt[retainedIndex], messages[importedOrder[importedIndex]].info.time?.created)) {
                (final int retainedAt, final int importedAt) => retainedAt < importedAt,
                _ => switch (retainedAnchors[retainedIndex]) {
                  final anchor? => anchor <= importedIndex,
                  null => false,
                },
              });
      final row = useRetained ? retained[retainedIndex++] : importedMessageRows[importedOrder[importedIndex++]];
      final orderedSeq = messageRows.length + 1;
      messageRows.add(row.seq == orderedSeq ? row : row.copyWith(seq: orderedSeq));
    }

    final retainedIds = {for (final row in retained) row.messageId};
    // By id, as the store keeps them: of two replayed rows under one id the
    // last stays.
    final finalMessages = {for (final row in messageRows) row.messageId: row};
    final finalParts = {
      for (final row in partRows) (messageId: row.messageId, partId: row.partId): row,
      for (final row in storedPartRows)
        if (keptPlaces.containsKey(row.messageId)) (messageId: row.messageId, partId: row.partId): row,
    };
    final storedById = {for (final row in writtenRows) row.messageId: row};
    final storedPartsByRef = {
      for (final row in writtenPartRows) (messageId: row.messageId, partId: row.partId): row,
    };
    final removedMessages = [
      for (final row in writtenRows)
        if (!finalMessages.containsKey(row.messageId)) row,
    ];
    final removedParts = [
      for (final MapEntry(key: ref, value: row) in storedPartsByRef.entries)
        if (!retainedIds.contains(ref.messageId) && !finalParts.containsKey(ref)) row,
    ];
    final changedMessages = [
      for (final row in finalMessages.values)
        if (storedById[row.messageId] case final stored
            when stored == null || stored.seq != row.seq || stored.infoJson != row.infoJson)
          row,
    ];
    final changedParts = [
      for (final MapEntry(key: ref, value: row) in finalParts.entries)
        if (storedPartsByRef[ref] case final stored
            when stored == null || stored.orderIndex != row.orderIndex || stored.partJson != row.partJson)
          row,
    ];
    await _chatHistoryDao.applySessionRowChanges(
      sessionId: sessionId,
      removedMessages: removedMessages,
      removedParts: removedParts,
      messages: changedMessages,
      parts: changedParts,
      // A kept turn counts as written by this import, so the next one keeps it too.
      retainedMessageIds: retainedIds.difference(keptPlaces.keys.toSet()),
      watermark: watermark,
      backendActivityAt: backendActivityAt,
      syncedAt: importedAt,
      // The full transcript: nothing is missing any more.
      keepIncomplete: false,
    );
    _messagesWritten.add((
      sessionId: sessionId,
      messageIds: {
        for (final row in [...removedMessages, ...changedMessages]) row.messageId,
        for (final row in [...removedParts, ...changedParts]) row.messageId,
      },
    ));
    final replacementIds = {
      ...emptyReplyAnchors,
      for (final MapEntry(key: storedId, value: importedIndex) in importedIndexByStoredId.entries)
        if (messages[importedIndex].info.id case final importedId when importedId != storedId) storedId: importedId,
    };
    return {
      ...replacementIds,
      for (final MapEntry(key: writtenId, value: newId) in newIds.entries) writtenId: replacementIds[newId] ?? newId,
    };
  }

  /// Every stored row of the session, read [_rowsPerStep] messages at a time so
  /// that other reads get their turn in between. Its caller holds the session's
  /// write queue, so nothing changes the rows meanwhile.
  Future<({List<HistoryMessagesTableData> messages, List<HistoryPartsTableData> parts})> _storedRowsInSteps({
    required String sessionId,
  }) async {
    final messageSteps = <List<HistoryMessagesTableData>>[];
    final parts = <HistoryPartsTableData>[];
    int? before;
    do {
      final messages = await _chatHistoryDao.getMessages(sessionId: sessionId, limit: _rowsPerStep, before: before);
      messageSteps.add(messages);
      parts.addAll(
        await _chatHistoryDao.getParts(
          sessionId: sessionId,
          messageIds: [for (final row in messages) row.messageId],
        ),
      );
      before = messages.length == _rowsPerStep ? messages.first.seq : null;
    } while (before != null);
    return (messages: [for (final step in messageSteps.reversed) ...step], parts: parts);
  }

  /// The id of the session's newest stored message, or null when it has none.
  Future<String?> getNewestMessageId({required String sessionId}) async =>
      (await _chatHistoryDao.getMessages(sessionId: sessionId, limit: 1, before: null)).firstOrNull?.messageId;

  Future<void> advanceSyncState({
    required String sessionId,
    required int watermark,
    required int backendActivityAt,
  }) {
    return _chatHistoryDao.advanceSyncState(
      sessionId: sessionId,
      watermark: watermark,
      backendActivityAt: backendActivityAt,
      // A live write doesn't bring back what was missed before it.
      keepIncomplete: true,
    );
  }

  Future<void> markIncomplete({required String sessionId}) {
    return _chatHistoryDao.markIncomplete(sessionId: sessionId);
  }

  Future<void> clearSyncedAt({required String sessionId}) {
    return _chatHistoryDao.clearSyncedAt(sessionId: sessionId);
  }

  Future<void> clearSyncedAtForSessions({required List<String> sessionIds}) {
    return _chatHistoryDao.clearSyncedAtForSessions(sessionIds: sessionIds);
  }

  Future<Set<String>> getStoredSessionIds() => _chatHistoryDao.getStoredSessionIds();

  /// Writes the session's audit file. Its attachment references continue to
  /// address the shared backend-session scope; archiving does not copy bytes.
  Future<void> exportSession({
    required StoredSession session,
    required String? title,
    required int createdAt,
    required int updatedAt,
    required int archivedAt,
    required ArchivedSessionCompleteness completeness,
  }) async {
    final messageRows = await _chatHistoryDao.getMessages(sessionId: session.id, limit: null, before: null);
    final partRows = await _chatHistoryDao.getParts(sessionId: session.id, messageIds: null);
    final partsByMessage = <String, List<Map<String, dynamic>>>{};
    for (final row in partRows) {
      // Stored (spilled) form, kept verbatim: the audit file references the
      // shared spill scope and never carries base64.
      partsByMessage.putIfAbsent(row.messageId, () => []).add(jsonDecodeMap(row.partJson));
    }

    final file = ArchivedSessionFileDto(
      schemaVersion: _archiveSchemaVersion,
      archivedAt: archivedAt,
      completeness: completeness,
      session: ArchivedSessionSnapshotDto(
        sessionId: session.id,
        backendSessionId: session.backendSessionId,
        pluginId: session.pluginId,
        projectId: session.projectId,
        parentSessionId: session.parentSessionId,
        directory: session.directory,
        worktreePath: session.worktreePath,
        branchName: session.branchName,
        baseBranch: session.baseBranch,
        baseCommit: session.baseCommit,
        title: title,
        createdAt: createdAt,
        updatedAt: updatedAt,
      ),
      messages: [
        for (final row in messageRows)
          ArchivedMessageDto(
            seq: row.seq,
            info: Message.fromJson(jsonDecodeMap(row.infoJson)),
            parts: partsByMessage[row.messageId] ?? const [],
          ),
      ],
    );

    await _archivedSessionStorage.write(sessionId: session.id, contents: jsonEncode(file.toJson()));
  }

  /// The audit file's messages in `seq` order, or null when there is no
  /// readable audit file. Quarantines an unreadable file and refuses a schema
  /// version this bridge does not implement.
  Future<List<ArchivedMessageDto>?> _readArchivedMessages({required String sessionId}) async {
    final contents = await _archivedSessionStorage.read(sessionId: sessionId);
    if (contents == null) return null;

    // Read the version from the raw envelope first. A newer format may change
    // required fields or enum values, so typed decoding would fail and the
    // file would be quarantined as corrupt when it is merely too new.
    final Map<String, dynamic> raw;
    try {
      raw = jsonDecodeMap(contents);
    } on Object catch (error, stackTrace) {
      Log.w("[archive] quarantining an unreadable audit file for session $sessionId", error, stackTrace);
      await _archivedSessionStorage.quarantine(sessionId: sessionId);
      return null;
    }
    // Refuse any version this bridge does not implement, not merely newer
    // ones: an unrecognised older format would otherwise be decoded as v1 and
    // silently misread. There is one version today, so this is exact equality.
    final version = raw["schemaVersion"];
    if (version is! int || version != _archiveSchemaVersion) {
      throw ChatHistoryArchiveVersionException(
        sessionId: sessionId,
        fileVersion: version is int ? version : -1,
        supportedVersion: _archiveSchemaVersion,
      );
    }

    final ArchivedSessionFileDto file;
    try {
      file = ArchivedSessionFileDto.fromJson(raw);
    } on Object catch (error, stackTrace) {
      Log.w("[archive] quarantining an unreadable audit file for session $sessionId", error, stackTrace);
      await _archivedSessionStorage.quarantine(sessionId: sessionId);
      return null;
    }
    if (file.completeness == ArchivedSessionCompleteness.storeOnly) {
      Log.i(
        "[archive] session $sessionId was archived without a backend fetch, "
        "so its audit file may be missing the most recent messages",
      );
    }
    return file.messages.toList(growable: false)..sort((left, right) => left.seq.compareTo(right.seq));
  }

  /// The archived transcript for [sessionId], or null when no audit file
  /// exists. Attachments are rehydrated from the shared backend-session scope.
  Future<ChatHistoryPage?> getArchivedSessionMessages({
    required String sessionId,
    required AttachmentStorageScope storageScope,
    required HistoryWindow window,
    required MessageAttachmentProjection attachmentProjection,
    required ToolOutputDelivery toolOutputDelivery,
  }) async {
    final ordered = await _readArchivedMessages(sessionId: sessionId);
    if (ordered == null) return null;

    // Archived reads are rare audit views, so the page is sliced in memory
    // rather than earning an index. The count is too.
    int userMessagesBelow({required int seq}) =>
        ordered.where((entry) => entry.seq < seq && entry.info is MessageUser).length;
    final List<ArchivedMessageDto> page;
    final int? nextCursor;
    final int? newerCursor;
    final int userMessagesBefore;
    switch (window) {
      case HistoryWindowAll():
        page = ordered;
        nextCursor = null;
        newerCursor = null;
        userMessagesBefore = 0;
      case HistoryWindowNewest(:final limit, :final before):
        final eligible = [
          for (final entry in ordered)
            if (before == null || entry.seq < before) entry,
        ];
        page = eligible.length <= limit ? eligible : eligible.sublist(eligible.length - limit);
        nextCursor = eligible.length > limit ? page.firstOrNull?.seq : null;
        newerCursor = before == null ? null : page.lastOrNull?.seq;
        userMessagesBefore = switch (page.firstOrNull) {
          null => 0,
          final first => userMessagesBelow(seq: first.seq),
        };
      case HistoryWindowThrough(:final throughSeq, :final before):
        page = [
          for (final entry in ordered)
            if (entry.seq >= throughSeq && entry.seq < before) entry,
        ];
        nextCursor = ordered.any((entry) => entry.seq < throughSeq) ? throughSeq : null;
        newerCursor = page.lastOrNull?.seq;
        userMessagesBefore = userMessagesBelow(seq: throughSeq);
      case HistoryWindowFrom(:final from, :final older, :final newer):
        final split = ordered.where((entry) => entry.seq < from).length;
        final start = max(0, split - older);
        final end = min(ordered.length, split + newer);
        page = ordered.sublist(start, end);
        nextCursor = start == 0 ? null : page.firstOrNull?.seq;
        newerCursor = end == ordered.length ? null : page.lastOrNull?.seq;
        userMessagesBefore = switch (page.firstOrNull) {
          null => 0,
          final first => userMessagesBelow(seq: first.seq),
        };
    }
    return (
      messages: [
        for (final entry in page)
          _pageMessage(
            message: MessageWithParts(
              info: entry.info,
              parts: await _rehydrateParts(
                storageScope: storageScope,
                partJsons: [for (final part in entry.parts) jsonEncode(part)],
                attachmentProjection: attachmentProjection,
              ),
            ),
            toolOutputDelivery: toolOutputDelivery,
          ),
      ],
      nextCursor: nextCursor,
      newerCursor: newerCursor,
      userMessagesBefore: userMessagesBefore,
      promptBefore: _promptIndexMapper.promptBefore(
        userMessages: ordered.reversed
            .where((entry) => page.isNotEmpty && entry.seq < page.first.seq && entry.info is MessageUser)
            .map(
              (entry) => (
                seq: entry.seq,
                message: MessageWithParts(
                  info: entry.info,
                  parts: [for (final part in entry.parts) _indexPart(json: part)],
                ),
              ),
            ),
        userMessagesBefore: userMessagesBefore,
      ),
    );
  }

  /// Every prompt in the session's stored transcript, oldest first.
  ///
  /// The rows come from one database snapshot. Attachments decode as metadata
  /// and never touch spill files: the index needs only their names.
  /// [turnEndMessageIds] are as in [PromptIndexMapper.indexOf].
  Future<List<SessionPromptIndexEntry>> getPromptIndex({
    required String sessionId,
    required Set<String> turnEndMessageIds,
  }) async {
    final rows = await _chatHistoryDao.getPageRowsWithSyncState(sessionId: sessionId, limit: null, before: null);
    return _promptIndexMapper.indexOf(
      messages: _indexMessages(messageRows: rows.messages, partRows: rows.parts),
      userMessagesBefore: 0,
      turnEndMessageIds: turnEndMessageIds,
    );
  }

  /// The words of up to [limit] messages before [before], or of the newest
  /// ones when it is null, with the ids of all of them and where to go on;
  /// null there at the start of the transcript.
  Future<({List<String> messageIds, List<MessageText> texts, int? nextCursor})> getMessageTextsBefore({
    required String sessionId,
    required int? before,
    required int limit,
  }) async {
    final rows = await _chatHistoryDao.getMessages(sessionId: sessionId, limit: limit, before: before);
    return (
      messageIds: [for (final row in rows) row.messageId],
      texts: await _textsOf(sessionId: sessionId, rows: rows),
      nextCursor: rows.length < limit ? null : rows.first.seq,
    );
  }

  /// The words of those of [messageIds] that are stored and have some.
  Future<List<MessageText>> getMessageTexts({required String sessionId, required List<String> messageIds}) async =>
      await _textsOf(
        sessionId: sessionId,
        rows: await _chatHistoryDao.getMessagesById(sessionId: sessionId, messageIds: messageIds),
      );

  Future<List<MessageText>> _textsOf({
    required String sessionId,
    required List<HistoryMessagesTableData> rows,
  }) async {
    final parts = await _chatHistoryDao.getTextAndFileParts(
      sessionId: sessionId,
      messageIds: [for (final row in rows) row.messageId],
    );
    return [
      for (final (seq: _, :message) in _indexMessages(messageRows: rows, partRows: parts))
        ?_messageTextMapper.textOf(message: message),
    ];
  }

  /// Stored rows with the parts that the prompt index and the search read.
  List<SequencedMessage> _indexMessages({
    required List<HistoryMessagesTableData> messageRows,
    required List<HistoryPartsTableData> partRows,
  }) {
    final partJsonByMessage = <String, List<String>>{};
    for (final row in partRows) {
      partJsonByMessage.putIfAbsent(row.messageId, () => []).add(row.partJson);
    }
    return [
      for (final row in messageRows)
        (
          seq: row.seq,
          message: MessageWithParts(
            info: Message.fromJson(jsonDecodeMap(row.infoJson)),
            parts: [
              for (final partJson in partJsonByMessage[row.messageId] ?? const <String>[])
                _indexPart(json: jsonDecodeMap(partJson)),
            ],
          ),
        ),
    ];
  }

  /// Up to [limit] prompts of the session's stored transcript at [position],
  /// from one database snapshot. [turnEndMessageIds] are as in
  /// [PromptIndexMapper.indexOf].
  Future<SessionPromptPage> getPromptPage({
    required String sessionId,
    required SessionPromptPagePosition position,
    required int limit,
    required Set<String> turnEndMessageIds,
  }) => _chatHistoryDao.readSnapshot(
    read: () async {
      final hidden = await _hiddenPromptSeqs(sessionId: sessionId);
      Future<List<int>> before({required int? seq}) async {
        final seqs = await _chatHistoryDao.getUserSeqsBefore(
          sessionId: sessionId,
          excluded: hidden,
          before: seq,
          limit: limit,
        );
        return seqs.reversed.toList();
      }

      Future<List<int>> from({required int seq}) =>
          _chatHistoryDao.getUserSeqsFrom(sessionId: sessionId, excluded: hidden, from: seq, limit: limit);

      final seqs = switch (position) {
        SessionPromptPageNewest() => await before(seq: null),
        SessionPromptPageBefore(:final seq) => await before(seq: seq),
        SessionPromptPageAfter(:final seq) => await from(seq: seq + 1),
        SessionPromptPageDate(:final at) => switch (await _chatHistoryDao.getFirstUserSeqSince(
          sessionId: sessionId,
          excluded: hidden,
          at: at,
        )) {
          final seq? => await from(seq: seq),
          null => await before(seq: null),
        },
      };
      final userMessages = await _chatHistoryDao.countUserMessagesBefore(sessionId: sessionId, seq: null);
      final total = userMessages - hidden.length;
      if (seqs.isEmpty) {
        return (entries: const <SessionPromptIndexEntry>[], olderCursor: null, newerCursor: null, total: total);
      }
      final first = seqs.first;
      final last = seqs.last;
      final older = await _chatHistoryDao.getUserSeqsBefore(
        sessionId: sessionId,
        excluded: hidden,
        before: first,
        limit: 1,
      );
      final newer = await _chatHistoryDao.getUserSeqsFrom(
        sessionId: sessionId,
        excluded: hidden,
        from: last + 1,
        limit: 1,
      );
      return (
        entries: await _promptEntriesBetween(
          sessionId: sessionId,
          first: first,
          last: last,
          hidden: hidden,
          turnEndMessageIds: turnEndMessageIds,
        ),
        olderCursor: older.isEmpty ? null : first,
        newerCursor: newer.isEmpty ? null : last,
        total: total,
      );
    },
  );

  /// Where the user messages lie that the transcript hides. One with some text
  /// is always shown, so only the others are read.
  Future<Set<int>> _hiddenPromptSeqs({required String sessionId}) async {
    final rows = await _chatHistoryDao.getUserMessagesWithoutText(sessionId: sessionId);
    return {
      for (final (:seq, :message) in _indexMessages(messageRows: rows.messages, partRows: rows.parts))
        if (!message.hasRenderableUserContent) seq,
    };
  }

  /// The index entries of the prompts from [first] to [last], [hidden] being
  /// [_hiddenPromptSeqs].
  ///
  /// Whether a prompt joined a turn shows in the messages since the prompt
  /// that opened it, so this reads on from a few prompts earlier, and further
  /// back while the first one's opener may lie before what it read.
  Future<List<SessionPromptIndexEntry>> _promptEntriesBetween({
    required String sessionId,
    required int first,
    required int last,
    required Set<int> hidden,
    required Set<String> turnEndMessageIds,
  }) async {
    for (var earlier = _earlierPromptsRead; ; earlier *= _earlierPromptsRead) {
      final seqs = await _chatHistoryDao.getUserSeqsBefore(
        sessionId: sessionId,
        excluded: hidden,
        before: first,
        limit: earlier,
      );
      final reachesStart = seqs.length < earlier;
      final from = reachesStart ? 0 : seqs.last;
      final rows = await _chatHistoryDao.getRowsBetween(sessionId: sessionId, from: from, before: last + 1);
      final entries = _promptIndexMapper.indexOf(
        messages: _indexMessages(messageRows: rows.messages, partRows: rows.parts),
        userMessagesBefore: await _chatHistoryDao.countUserMessagesBefore(sessionId: sessionId, seq: from),
        turnEndMessageIds: turnEndMessageIds,
      );
      final page = entries.skipWhile((entry) => entry.seq < first).toList();
      // The first message read passes for an opener without being known as one.
      final openerIsKnown = switch (page.firstOrNull) {
        SessionPromptIndexFollowUp(:final openerMessageId) => openerMessageId != entries.first.messageId,
        SessionPromptIndexOpener() || null => true,
      };
      if (reachesStart || openerIsKnown) return page;
    }
  }

  /// Up to [limit] prompts at [position] in the session's audit file, or null
  /// when no audit file exists.
  Future<SessionPromptPage?> getArchivedPromptPage({
    required String sessionId,
    required SessionPromptPagePosition position,
    required int limit,
    required Set<String> turnEndMessageIds,
  }) async {
    final all = await getArchivedPromptIndex(sessionId: sessionId, turnEndMessageIds: turnEndMessageIds);
    if (all == null) return null;
    int startOf({required int end}) => max(0, end - limit);
    int firstWhere({required bool Function(SessionPromptIndexEntry entry) test, required int orElse}) {
      final index = all.indexWhere(test);
      return index == -1 ? orElse : index;
    }

    final (start, end) = switch (position) {
      SessionPromptPageNewest() => (startOf(end: all.length), all.length),
      SessionPromptPageBefore(:final seq) => switch (firstWhere(
        test: (entry) => entry.seq >= seq,
        orElse: all.length,
      )) {
        final end => (startOf(end: end), end),
      },
      SessionPromptPageAfter(:final seq) => switch (firstWhere(test: (entry) => entry.seq > seq, orElse: all.length)) {
        final start => (start, min(all.length, start + limit)),
      },
      SessionPromptPageDate(:final at) => switch (all.indexWhere(
        (entry) => switch (entry.createdAt) {
          final createdAt? => createdAt >= at,
          null => false,
        },
      )) {
        -1 => (startOf(end: all.length), all.length),
        final start => (start, min(all.length, start + limit)),
      },
    };
    final entries = all.sublist(start, end);
    return (
      entries: entries,
      olderCursor: start == 0 ? null : entries.firstOrNull?.seq,
      newerCursor: end == all.length ? null : entries.lastOrNull?.seq,
      total: all.length,
    );
  }

  /// Every prompt in the session's audit file, oldest first, or null when no
  /// audit file exists. Attachments and [turnEndMessageIds] are as in
  /// [getPromptIndex].
  Future<List<SessionPromptIndexEntry>?> getArchivedPromptIndex({
    required String sessionId,
    required Set<String> turnEndMessageIds,
  }) async {
    final ordered = await _readArchivedMessages(sessionId: sessionId);
    if (ordered == null) return null;
    return _promptIndexMapper.indexOf(
      messages: [
        for (final entry in ordered)
          (
            seq: entry.seq,
            message: MessageWithParts(
              info: entry.info,
              parts: [for (final part in entry.parts) _indexPart(json: part)],
            ),
          ),
      ],
      userMessagesBefore: 0,
      turnEndMessageIds: turnEndMessageIds,
    );
  }

  /// The prompts in the session's stored transcript that hold [pattern],
  /// oldest first. Only user rows are read, from one database snapshot, and
  /// attachments decode as in [getPromptIndex].
  Future<List<SessionPromptSearchMatch>> searchPrompts({required String sessionId, required RegExp pattern}) async {
    final rows = await _chatHistoryDao.getUserMessageRows(sessionId: sessionId);
    final partJsonByMessage = <String, List<String>>{};
    for (final row in rows.parts) {
      partJsonByMessage.putIfAbsent(row.messageId, () => []).add(row.partJson);
    }
    return _promptSearchMapper.matchesOf(
      messages: [
        for (final row in rows.messages)
          MessageWithParts(
            info: Message.fromJson(jsonDecodeMap(row.infoJson)),
            parts: [
              for (final partJson in partJsonByMessage[row.messageId] ?? const <String>[])
                _indexPart(json: jsonDecodeMap(partJson)),
            ],
          ),
      ],
      pattern: pattern,
    );
  }

  /// The prompts in the session's audit file that hold [pattern], oldest
  /// first, or null when no audit file exists.
  Future<List<SessionPromptSearchMatch>?> searchArchivedPrompts({
    required String sessionId,
    required RegExp pattern,
  }) async {
    final ordered = await _readArchivedMessages(sessionId: sessionId);
    if (ordered == null) return null;
    return _promptSearchMapper.matchesOf(
      messages: [
        // Only user messages decode their parts, as the store reads only user
        // rows, so an assistant part never costs time or aborts the search.
        for (final entry in ordered)
          if (entry.info is MessageUser)
            MessageWithParts(
              info: entry.info,
              parts: [for (final part in entry.parts) _indexPart(json: part)],
            ),
      ],
      pattern: pattern,
    );
  }

  /// A stored part for the prompt index and search. A `stored_file`
  /// attachment, which the shared union would read as unknown, becomes its
  /// metadata, as a page shows it when its spill file is gone, so an
  /// image-only prompt stays listed.
  MessagePart _indexPart({required Map<String, dynamic> json}) => _decodeStoredPart(
    json: switch (json["attachment"]) {
      final Map<String, dynamic> attachment when attachment["source"] == "stored_file" => {
        ...json,
        "attachment": _metadataAttachment(attachment: attachment),
      },
      _ => json,
    },
  );

  /// The output and error of the stored tool part [partId] of message
  /// [messageId], read by its primary key.
  Future<ToolOutputLookup> getToolOutput({
    required String sessionId,
    required String messageId,
    required String partId,
  }) async {
    final row = await _chatHistoryDao.getPart(sessionId: sessionId, messageId: messageId, partId: partId);
    return row == null ? const ToolOutputMissing() : _toolOutputOf(json: jsonDecodeMap(row.partJson));
  }

  /// The output and error of tool part [partId] of message [messageId] in the
  /// session's audit file, or null when no audit file exists.
  Future<ToolOutputLookup?> getArchivedToolOutput({
    required String sessionId,
    required String messageId,
    required String partId,
  }) async {
    final ordered = await _readArchivedMessages(sessionId: sessionId);
    if (ordered == null) return null;
    for (final entry in ordered) {
      if (entry.info.id != messageId) continue;
      for (final part in entry.parts) {
        if (part["id"] == partId) return _toolOutputOf(json: part);
      }
    }
    return const ToolOutputMissing();
  }

  /// A stored tool part decodes directly: output and error never hold
  /// attachments, so a `stored_file` attachment reading as unknown is unused.
  ToolOutputLookup _toolOutputOf({required Map<String, dynamic> json}) {
    if (_decodeStoredPart(json: json) case MessagePartTool(state: ToolStateFull(:final output, :final error))) {
      return ToolOutputFound(output: output, error: error);
    }
    return const ToolOutputMissing();
  }

  Future<bool> hasUserPrompt({required String sessionId, required String promptId}) =>
      _chatHistoryDao.hasUserPrompt(sessionId: sessionId, promptId: promptId);

  Future<bool> hasUserMessage({required String sessionId, required String messageId}) =>
      _chatHistoryDao.hasUserMessage(sessionId: sessionId, messageId: messageId);

  Future<bool> hasArchive({required String sessionId}) => _archivedSessionStorage.exists(sessionId: sessionId);

  Future<Set<String>> getArchivedSessionIds() => _archivedSessionStorage.listArchivedSessionIds();

  /// Drops data-directory-local history for [sessionIds]. Shared attachment
  /// bytes have manual lifetime because another bridge database may reference
  /// the same backend-session scope.
  Future<void> purgeSessions({
    required List<String> sessionIds,
    bool includeArchive = false,
  }) async {
    if (sessionIds.isEmpty) return;
    await _chatHistoryDao.deleteSessionRows(sessionIds: sessionIds);
    (Object, StackTrace)? firstFailure;
    if (includeArchive) {
      for (final sessionId in sessionIds) {
        try {
          await _archivedSessionStorage.delete(sessionId: sessionId);
        } on Object catch (error, stackTrace) {
          firstFailure ??= (error, stackTrace);
        }
      }
    }
    await _chatHistoryDao.reclaimFreedPages();
    if (firstFailure case (final error, final stackTrace)) Error.throwWithStackTrace(error, stackTrace);
  }

  Set<String> _anchoredReplayExtensionStoredIds({
    required List<MessageWithParts> importedMessages,
    required List<_SemanticMessageFingerprints?> importedFingerprints,
    required List<HistoryMessagesTableData> storedRows,
    required List<_SemanticMessageFingerprints?> storedFingerprints,
    required Set<String> importedIds,
    required Set<String> storedIds,
  }) {
    final importedIdCounts = <String, int>{};
    for (final message in importedMessages) {
      final id = message.info.id;
      importedIdCounts[id] = (importedIdCounts[id] ?? 0) + 1;
    }
    final storedIdCounts = <String, int>{};
    final storedIndexById = <String, int>{};
    for (var index = 0; index < storedRows.length; index++) {
      final id = storedRows[index].messageId;
      storedIdCounts[id] = (storedIdCounts[id] ?? 0) + 1;
      storedIndexById[id] = index;
    }

    final candidates = <({int importedStart, int storedStart})>[];
    for (var importedAnchorIndex = 1; importedAnchorIndex + 1 < importedMessages.length; importedAnchorIndex++) {
      final anchorId = importedMessages[importedAnchorIndex].info.id;
      if (importedIdCounts[anchorId] != 1 || storedIdCounts[anchorId] != 1) continue;
      final storedAnchorIndex = storedIndexById[anchorId];
      if (storedAnchorIndex == null || storedAnchorIndex <= 0 || storedAnchorIndex + 1 >= storedRows.length) continue;
      if (storedRows[storedAnchorIndex - 1].seq + 1 != storedRows[storedAnchorIndex].seq ||
          storedRows[storedAnchorIndex].seq + 1 != storedRows[storedAnchorIndex + 1].seq) {
        continue;
      }

      final importedStart = importedAnchorIndex - 1;
      final storedStart = storedAnchorIndex - 1;
      if (storedIds.contains(importedMessages[importedStart].info.id) ||
          storedIds.contains(importedMessages[importedAnchorIndex + 1].info.id) ||
          importedIds.contains(storedRows[storedStart].messageId) ||
          importedIds.contains(storedRows[storedAnchorIndex + 1].messageId)) {
        continue;
      }

      final importedBefore = importedFingerprints[importedStart];
      final importedAnchor = importedFingerprints[importedAnchorIndex];
      final importedAfter = importedFingerprints[importedAnchorIndex + 1];
      final storedBefore = storedFingerprints[storedStart];
      final storedAnchor = storedFingerprints[storedAnchorIndex];
      final storedAfter = storedFingerprints[storedAnchorIndex + 1];
      if (importedBefore == null ||
          importedAnchor == null ||
          importedAfter == null ||
          storedBefore == null ||
          storedAnchor == null ||
          storedAfter == null) {
        continue;
      }
      if (!importedAnchor.isAssistant ||
          !storedAnchor.isAssistant ||
          !importedAnchor.isStandaloneTool ||
          !storedAnchor.isStandaloneTool ||
          importedAnchor.content != storedAnchor.content ||
          !importedBefore.isAssistant ||
          !storedBefore.isAssistant ||
          importedBefore.content != storedBefore.content ||
          !importedAfter.isAssistant ||
          !storedAfter.isAssistant ||
          !_knownTimesAgree(imported: importedBefore, stored: storedBefore) ||
          !_knownTimesAgree(imported: importedAnchor, stored: storedAnchor) ||
          !_knownTimesAgree(imported: importedAfter, stored: storedAfter) ||
          !_isStrictImportedTextExtension(imported: importedAfter, stored: storedAfter)) {
        continue;
      }
      candidates.add((importedStart: importedStart, storedStart: storedStart));
    }

    // Distinct exact tool anchors can cross-align through one assistant index
    // on only the imported or stored side. Count both sides so no replay or
    // retained occurrence can authorize two otherwise-valid windows.
    final importedUsage = <int, int>{};
    final storedUsage = <int, int>{};
    for (final candidate in candidates) {
      for (var offset = 0; offset < 3; offset++) {
        final importedIndex = candidate.importedStart + offset;
        final storedIndex = candidate.storedStart + offset;
        importedUsage[importedIndex] = (importedUsage[importedIndex] ?? 0) + 1;
        storedUsage[storedIndex] = (storedUsage[storedIndex] ?? 0) + 1;
      }
    }

    final matchedStoredIds = <String>{};
    for (final candidate in candidates) {
      var uniquelyConsumed = true;
      for (var offset = 0; offset < 3; offset++) {
        if (importedUsage[candidate.importedStart + offset] != 1 || storedUsage[candidate.storedStart + offset] != 1) {
          uniquelyConsumed = false;
          break;
        }
      }
      if (!uniquelyConsumed) continue;
      for (var offset = 0; offset < 3; offset++) {
        matchedStoredIds.add(storedRows[candidate.storedStart + offset].messageId);
      }
    }
    return matchedStoredIds;
  }

  /// The notice to store for an imported error notice that replaces a stored
  /// one, or null to store the imported row unchanged.
  ///
  /// A backend can send a failed turn's real reason live and save only a fixed
  /// closing row for it (Hermes does), so the two copies of one notice can be
  /// worded differently. The stored wording leads, since it is what the user
  /// saw live. The error name is the notice's kind:
  /// - The same kind is the same notice, so the replayed wording is a stand-in
  ///   and the stored wording stands alone. A replayed wording an earlier
  ///   reconciliation added after it is dropped again.
  /// - Another kind says something of its own, so its wording follows the
  ///   stored one, under the stored kind; a stored copy that already holds it
  ///   keeps it. A different wording under the same message id is an update
  ///   from the backend and replaces it.
  ///
  /// A stopped notice the harness saved as a failure stays the stored one, and
  /// so does a failure it saved under the same message id as a differently
  /// named stop: Codex records a turn its own reviewer ended like a user Stop.
  MessageError? _reconciledNotice({required Message imported, required Message stored, required bool sameIdentity}) {
    if ((imported, stored) case (
      final MessageError imported && MessageError(kind: MessageErrorKind.failure),
      MessageError(
        kind: final kind && (MessageErrorKind.stopped || MessageErrorKind.permissionRefused),
        :final errorName,
        :final errorMessage,
      ),
    )) {
      return imported.copyWith(kind: kind, errorName: errorName, errorMessage: errorMessage);
    }
    if ((imported, stored)
        case (
          final MessageError imported && MessageError(kind: MessageErrorKind.stopped),
          MessageError(kind: MessageErrorKind.failure, :final errorName, :final errorMessage),
        )
        when sameIdentity && errorName != imported.errorName) {
      return imported.copyWith(kind: MessageErrorKind.failure, errorName: errorName, errorMessage: errorMessage);
    }
    if ((imported, stored) case (final MessageError imported, final MessageError stored)
        when stored.errorMessage != imported.errorMessage) {
      final added = "\n\n${imported.errorMessage}";
      if (stored.errorName == imported.errorName) {
        final wording = stored.errorMessage.endsWith(added)
            ? stored.errorMessage.substring(0, stored.errorMessage.length - added.length)
            : stored.errorMessage;
        return imported.copyWith(errorMessage: wording);
      }
      final kept = stored.errorMessage.contains(imported.errorMessage);
      if (kept) return imported.copyWith(errorName: stored.errorName, errorMessage: stored.errorMessage);
      if (!sameIdentity) {
        return imported.copyWith(errorName: stored.errorName, errorMessage: "${stored.errorMessage}$added");
      }
    }
    return null;
  }

  /// Keeps that the user refused a step in Sesori when the harness's own history
  /// words that failure its own way. [storedPartJsons] are the parts of the
  /// stored message that the replayed one replaces. A tool that a harness
  /// replays under another id is the only part of its message.
  MessagePart _withStoredRefusal({required MessagePart part, required List<String> storedPartJsons}) {
    if (part case MessagePartTool(:final ToolStateFull state) when state.status == ToolStatus.error) {
      final refused = PluginPermissionEnd.refusedInSesori.notRunText;
      for (final json in storedPartJsons) {
        if (_decodeStoredPart(json: jsonDecodeMap(json))
            case MessagePartTool(
              :final id,
              state: ToolStateFull(:final error),
            )
            when error == refused && (id == part.id || storedPartJsons.length == 1)) {
          return part.copyWith(state: state.copyWith(error: refused));
        }
      }
    }
    return part;
  }

  /// How the rows an earlier import wrote line up with a replay that renames
  /// its messages, matched by the user's texts from the newest back.
  ///
  /// A harness that compacts a session replays it without some turns, and one
  /// that sends no message ids has them numbered by place, so a later message
  /// can come under an earlier one's id. `newIds` moves each stored row to the
  /// id its message has in the replay, or off an id another message took.
  /// `keptPlaces` holds the rows of the turns the replay lacks, and the replies
  /// a compaction summary took the place of in a turn it holds, each with the
  /// index of the replayed row it goes before.
  Future<({Map<String, String> newIds, Map<String, int> keptPlaces})> _turnsTheReplayLacks({
    required List<MessageWithParts> messages,
    required List<HistoryMessagesTableData> storedRows,
    required List<HistoryPartsTableData> storedPartRows,
    required int lastImportedAt,
    required int syncedAt,
    required _EventLoopPace pace,
  }) async {
    final storedTexts = <String, StringBuffer>{};
    for (final row in storedPartRows) {
      await pace.letOthersRun();
      storedTexts
          .putIfAbsent(row.messageId, StringBuffer.new)
          .write(_textOf(part: MessagePart.fromJson(jsonDecodeMap(row.partJson))));
    }
    String storedText({required HistoryMessagesTableData row}) =>
        _comparable(text: "${storedTexts[row.messageId] ?? ""}");
    final replayedTexts = [
      for (final message in messages) _comparable(text: message.parts.map((part) => _textOf(part: part)).join()),
    ];
    final isUser = [for (final row in storedRows) Message.fromJson(jsonDecodeMap(row.infoJson)) is MessageUser];

    // How many more times the last import held each user text than this one.
    final missing = <String, int>{};
    void count({required String text, required int by}) => missing[text] = (missing[text] ?? 0) + by;
    for (final (index, message) in messages.indexed) {
      if (message.info is MessageUser) count(text: replayedTexts[index], by: -1);
    }
    for (final (index, row) in storedRows.indexed) {
      if (isUser[index] && row.updatedAt == lastImportedAt) count(text: storedText(row: row), by: 1);
    }

    final replayedIndexes = <int, int>{};
    var before = messages.length;
    for (var index = storedRows.length - 1; index >= 0; index--) {
      // A live row an earlier import kept is no part of any replay.
      if (!isUser[index] || storedRows[index].updatedAt < lastImportedAt) continue;
      final text = storedText(row: storedRows[index]);
      for (var candidate = before - 1; candidate >= 0; candidate--) {
        if (messages[candidate].info is! MessageUser || replayedTexts[candidate] != text) continue;
        replayedIndexes[index] = before = candidate;
        break;
      }
    }

    final replayedIndexById = {for (var index = 0; index < messages.length; index++) messages[index].info.id: index};
    final takenIds = {
      for (final row in storedRows)
        if (row.updatedAt > lastImportedAt) row.messageId,
    };
    final newIds = <String, String>{};
    final keptPlaces = <String, int>{};
    var isKeptTurn = false;
    var isCompactedTurn = false;
    // The replayed row the next stored one is looked for at.
    var next = 0;
    for (final (index, row) in storedRows.indexed) {
      if (row.updatedAt > lastImportedAt) continue;
      final text = storedText(row: row);
      int? replayed;
      if (isUser[index]) {
        replayed = replayedIndexes[index];
        final times = missing[text];
        isKeptTurn = replayed == null && (times == null || times > 0);
        if (isKeptTurn && times != null) count(text: text, by: -1);
        isCompactedTurn =
            replayed != null &&
            messages
                .skip(replayed + 1)
                .takeWhile((message) => message.info is! MessageUser)
                .any((message) => message.parts.any((part) => part is MessagePartCompaction));
      } else {
        // Also in a kept turn: Oh My Pi replays a skill run's reply alone.
        for (var at = next; at < messages.length && messages[at].info is! MessageUser; at++) {
          if (replayedTexts[at] != text) continue;
          replayed = at;
          break;
        }
      }
      if (replayed != null) next = replayed + 1;
      final sameId = replayedIndexById[row.messageId];
      // Also a tool row, which has no text and an id of its own.
      final isSame = sameId != null && !(isUser[index] && isKeptTurn) && replayedTexts[sameId] == text;
      var id = replayed == null || (isSame && !isUser[index]) ? row.messageId : messages[replayed].info.id;
      if (takenIds.contains(id) || (replayed == null && sameId != null && !isSame)) {
        id = "${row.messageId}-kept-$syncedAt";
      }
      takenIds.add(id);
      if (id != row.messageId) newIds[row.messageId] = id;
      final isKept = isKeptTurn || (isCompactedTurn && !isUser[index]);
      if (isKept && !replayedIndexById.containsKey(id)) keptPlaces[id] = next;
    }
    return (newIds: newIds, keptPlaces: keptPlaces);
  }

  static String _textOf({required MessagePart part}) => part is MessagePartText ? part.text : "";

  /// Harnesses trim a prompt and join its text blocks each in their own way.
  static String _comparable({required String text}) => text.replaceAll(RegExp(r"\s+"), "");

  HistoryMessagesTableData _withMessageId({required HistoryMessagesTableData row, required String messageId}) =>
      row.copyWith(
        messageId: messageId,
        infoJson: jsonEncode(Message.fromJson(jsonDecodeMap(row.infoJson)).copyWith(id: messageId).toJson()),
      );

  HistoryPartsTableData _partWithMessageId({required HistoryPartsTableData row, required String messageId}) =>
      row.copyWith(
        messageId: messageId,
        partJson: jsonEncode(
          MessagePart.fromJson(jsonDecodeMap(row.partJson)).copyWith(messageID: messageId).toJson(),
        ),
      );

  bool _knownTimesAgree({
    required _SemanticMessageFingerprints imported,
    required _SemanticMessageFingerprints stored,
  }) => imported.createdAt == null || stored.createdAt == null || imported.createdAt == stored.createdAt;

  bool _isStrictImportedTextExtension({
    required _SemanticMessageFingerprints imported,
    required _SemanticMessageFingerprints stored,
  }) {
    if (imported.info != stored.info || imported.parts.length != stored.parts.length) return false;
    var foundExtension = false;
    for (var index = 0; index < imported.parts.length; index++) {
      final importedPart = imported.parts[index];
      final storedPart = stored.parts[index];
      if (importedPart.content == storedPart.content) continue;
      final importedText = importedPart.text;
      final storedText = storedPart.text;
      if (foundExtension ||
          importedText == null ||
          storedText == null ||
          importedPart.contentWithoutText != storedPart.contentWithoutText) {
        return false;
      }
      // An empty retained snapshot is still a strict prefix when replay has
      // nonempty text; the anchored window already supplies exact identity.
      if (importedText.length <= storedText.length || !importedText.startsWith(storedText)) {
        return false;
      }
      foundExtension = true;
    }
    return foundExtension;
  }

  Future<_SemanticMessageFingerprints?> _semanticMessageFingerprints({
    required String sessionId,
    required String messageId,
    required AttachmentStorageScope storageScope,
    required String infoJson,
    required List<String> partJsons,
  }) async {
    try {
      final message = Message.fromJson(jsonDecodeMap(infoJson));
      final info = _withoutFields(
        source: message.toJson(),
        fields: {
          "id", "sessionID", "promptId", "time", "agent", "modelID", "providerID",
          // Only a live turn the bridge sent carries them; its replay doesn't.
          "invocation", "handoff",
          // An error notice says that a turn failed. Its wording may differ
          // between live and replay: a backend can send the real reason live
          // and save only a fixed closing row (see [_reconciledNotice]).
          if (message is MessageError) ...{"errorName", "errorMessage"},
        },
      );
      final parts = await _rehydrateParts(
        storageScope: storageScope,
        partJsons: partJsons,
        attachmentProjection: const StoredReferenceMessageAttachmentProjection(bridgeId: _semanticMatchBridgeId),
      );
      final canonicalParts = <Map<String, dynamic>>[];
      final contextParts = <Map<String, dynamic>>[];
      final partFingerprints = <_SemanticPartFingerprints>[];
      final visibleParts = <MessagePart>[];
      for (final part in parts) {
        if (!_isTranscriptVisiblePart(part: part)) continue;
        visibleParts.add(part);
        var compared = part;
        // Why a step failed may be worded differently too: only the live one
        // can name the user's refusal (see [_withStoredRefusal]).
        if (part case MessagePartTool(:final ToolStateFull state) when state.status == ToolStatus.error) {
          compared = part.copyWith(state: state.copyWith(error: null));
        }
        // A backend can replay the user's picture without its file name and
        // encoded anew (Oh My Pi does both), so only its being there counts.
        if (part case MessagePartFile(attachment: MessageAttachmentStoredImage()) when message is MessageUser) {
          compared = part.copyWith(
            attachment: const MessageAttachment.metadata(mime: "image/*", filename: null),
          );
        }
        final canonicalPart = _withoutFields(
          source: compared.toJson(),
          fields: const {"id", "sessionID", "messageID"},
        );
        canonicalParts.add(canonicalPart);
        final partContent = await _jsonFingerprint(value: canonicalPart);
        if (part case MessagePartText(:final text) || MessagePartReasoning(:final text)) {
          partFingerprints.add((
            content: partContent,
            contentWithoutText: await _jsonFingerprint(
              value: _withoutFields(source: canonicalPart, fields: const {"text"}),
            ),
            text: text,
          ));
        } else {
          partFingerprints.add((content: partContent, contentWithoutText: partContent, text: null));
        }
        // Some backends omit live reasoning from replay. It remains part of the
        // message's own identity, but not the visible neighbor anchor used to
        // correlate an otherwise equivalent adjacent prompt or response.
        if (part is! MessagePartReasoning) contextParts.add(canonicalPart);
      }
      final content = await _jsonFingerprint(value: {"info": info, "parts": canonicalParts});
      final context = contextParts.length == canonicalParts.length
          ? content
          : await _jsonFingerprint(value: {"info": info, "parts": contextParts});
      return (
        content: content,
        context: context,
        info: await _jsonFingerprint(value: info),
        parts: List<_SemanticPartFingerprints>.unmodifiable(partFingerprints),
        createdAt: message.time?.created,
        isAssistant: message is MessageAssistant,
        isStandaloneTool: visibleParts.length == 1 && visibleParts.single is MessagePartTool,
        isCompaction: visibleParts.isEmpty && parts.any((part) => part is MessagePartCompaction),
      );
    } on Object catch (error, stackTrace) {
      Log.w(
        "[history] could not compare message $messageId in session $sessionId during replay reconciliation",
        error is FormatException ? _HistoryReplayComparisonError(innerError: error) : error,
        stackTrace,
      );
      return null;
    }
  }

  Future<String> _jsonFingerprint({required Object value}) async {
    final digest = await calculateSha256(message: utf8.encode(jsonEncode(value)));
    return base64UrlEncode(digest);
  }

  String _exactIdentityAnchor({required String messageId}) => jsonEncode({"exactMessageId": messageId});

  /// The replayed rows for the turns whose rows differ from the captured ones,
  /// so that their full contexts can't match: a bridge stop ends the capture
  /// while the harness still records the reply, and a harness can record its
  /// own row for a turn the user stopped or one the bridge captured nothing of.
  ///
  /// A stored prompt pairs with a replayed one of identical content:
  /// - with the prompt of the replayed turn holding one of its replies, or
  /// - without a captured reply, with the first replayed user message after the
  ///   row that replaces the stored row before it. A prompt with a captured
  ///   reply never pairs by order.
  ///
  /// Pairs are one to one, so equal prompts in a row each keep a row. The
  /// stopped row of a paired turn is the failure the replayed turn ends on.
  List<({int importedIndex, int storedIndex})> _turnPairs({
    required List<MessageWithParts> messages,
    required List<_SemanticMessageFingerprints?> importedFingerprints,
    required List<HistoryMessagesTableData> storedRows,
    required Map<String, _SemanticMessageFingerprints?> storedFingerprintById,
    required Map<String, int> storedContextIndexById,
    required Map<int, int> semanticPairs,
    required Message Function({required HistoryMessagesTableData row}) infoOf,
  }) {
    final storedIds = {for (final row in storedRows) row.messageId};
    final takenIndexes = {
      ...semanticPairs.keys,
      for (var index = 0; index < messages.length; index++)
        if (storedIds.contains(messages[index].info.id)) index,
    };
    final importedIndexByStoredIndex = {
      for (final MapEntry(key: importedIndex, value: storedIndex) in semanticPairs.entries) storedIndex: importedIndex,
    };
    final importedIndexById = {
      for (var index = 0; index < messages.length; index++) messages[index].info.id: index,
      for (final MapEntry(key: messageId, value: storedIndex) in storedContextIndexById.entries)
        messageId: ?importedIndexByStoredIndex[storedIndex],
    };
    final pairs = <({int importedIndex, int storedIndex})>[];
    void pair({required HistoryMessagesTableData row, required int importedIndex}) {
      final storedIndex = storedContextIndexById[row.messageId];
      if (storedIndex == null || !takenIndexes.add(importedIndex)) return;
      pairs.add((importedIndex: importedIndex, storedIndex: storedIndex));
      importedIndexById[row.messageId] = importedIndex;
    }

    void pairPrompt({required HistoryMessagesTableData row, required int importedIndex}) {
      if (importedIndex == -1 || importedIndexById.containsKey(row.messageId)) return;
      if ((importedFingerprints[importedIndex], storedFingerprintById[row.messageId])
          case (final imported?, final stored?)
          when imported.content == stored.content && _knownTimesAgree(imported: imported, stored: stored)) {
        pair(row: row, importedIndex: importedIndex);
      }
    }

    bool isPrompt(MessageWithParts message) => message.info is MessageUser;

    HistoryMessagesTableData? prompt;
    for (final row in storedRows) {
      if (infoOf(row: row) is MessageUser) {
        prompt = row;
      } else if ((prompt, importedIndexById[row.messageId]) case (final prompt?, final replyIndex?)
          when _isAgentReply(info: infoOf(row: row))) {
        pairPrompt(row: prompt, importedIndex: messages.lastIndexWhere(isPrompt, replyIndex));
      }
    }

    final contentRows = [
      for (final row in storedRows)
        if (storedFingerprintById[row.messageId] case final fingerprint
            when fingerprint == null || !_hasNoReplyContent(row: fingerprint))
          row,
    ];
    // A stopped row is no captured reply.
    final rows = [
      for (final row in contentRows)
        if (!_isStopped(info: infoOf(row: row))) row,
    ];
    // The imported index of the row before, -1 before the first row and null
    // when the replay doesn't hold it.
    int? anchor = -1;
    for (var index = 0; index < rows.length; index++) {
      final row = rows[index];
      final isUnanswered = index == rows.length - 1 || infoOf(row: rows[index + 1]) is MessageUser;
      if (anchor != null && isUnanswered && infoOf(row: row) is MessageUser) {
        pairPrompt(row: row, importedIndex: messages.indexWhere(isPrompt, anchor + 1));
      }
      anchor = importedIndexById[row.messageId];
    }

    int? promptIndex;
    for (var index = 0; index < contentRows.length; index++) {
      final row = contentRows[index];
      if (infoOf(row: row) is MessageUser) {
        promptIndex = importedIndexById[row.messageId];
        continue;
      }
      final endsTurn = index == contentRows.length - 1 || infoOf(row: contentRows[index + 1]) is MessageUser;
      if (promptIndex != null &&
          endsTurn &&
          _isStopped(info: infoOf(row: row)) &&
          !importedIndexById.containsKey(row.messageId)) {
        final turnEnd = _importedTurnEnd(messages: messages, promptIndex: promptIndex);
        if (messages[turnEnd].info is MessageError) pair(row: row, importedIndex: turnEnd);
      }
    }
    return pairs;
  }

  /// The index of the last imported row of the turn [promptIndex] starts.
  int _importedTurnEnd({required List<MessageWithParts> messages, required int promptIndex}) {
    final next = messages.indexWhere((message) => message.info is MessageUser, promptIndex + 1);
    return (next == -1 ? messages.length : next) - 1;
  }

  bool _isAgentReply({required Message info}) => switch (info) {
    MessageAssistant(sender: MessageSender.agent) => true,
    MessageUser() || MessageAssistant() || MessageError() => false,
  };

  /// A reply row holding nothing but empty text, as the bridge leaves it when
  /// it stops while the reply streams.
  bool _hasNoReplyContent({required _SemanticMessageFingerprints row}) =>
      row.isAssistant && !row.isCompaction && row.parts.every((part) => part.text?.isEmpty ?? false);

  /// A reply row the bridge stored when it started, before any part finished.
  bool _isEmptyReply({required _SemanticMessageFingerprints row}) =>
      row.isAssistant && row.parts.isEmpty && !row.isCompaction;

  /// The replayed row for the newest stored row when the replay goes on past
  /// it: a bridge stop cut its turn off right after it, or a read came while
  /// the reply to it streams, whose row the bridge stores without parts until
  /// they finish, or the session went on outside Sesori after a finished reply.
  /// The stored row has no next neighbor the replay holds, so its full context
  /// can't match. It pairs with the one unpaired replayed row of the same
  /// previous neighbor whose content equals its own or, except for a finished
  /// reply, completes it.
  ({int importedIndex, int storedIndex})? _interruptedTailPair({
    required String? interruptedAfterMessageId,
    required Set<String> staleContexts,
    required List<MessageWithParts> messages,
    required List<_SemanticMessageFingerprints?> importedFingerprints,
    required List<String?> importedContexts,
    required List<HistoryMessagesTableData> storedRows,
    required List<_SemanticMessageFingerprints?> storedFingerprints,
    required List<String?> storedContexts,
    required Set<String> storedIds,
    required Set<String> pairedStoredIds,
    required Set<int> pairedImportedIndexes,
  }) {
    var streamingIndex = storedRows.length - 1;
    while (streamingIndex >= 0) {
      final fingerprint = storedFingerprints[streamingIndex];
      if (fingerprint == null || !_isEmptyReply(row: fingerprint)) break;
      streamingIndex--;
    }
    final isStreamingTail = streamingIndex < storedRows.length - 1;
    final interruptedIndex = isStreamingTail
        ? streamingIndex
        : storedRows.indexWhere((row) => row.messageId == interruptedAfterMessageId);
    // Hermes streams a turn from outside Sesori too, without its prompt, so a
    // reply still without text can follow the finished one.
    final finishedIndex = storedFingerprints.lastIndexWhere(
      (fingerprint) => fingerprint == null || !_hasNoReplyContent(row: fingerprint),
    );
    final isFinishedTail =
        interruptedIndex == -1 && finishedIndex != -1 && (storedFingerprints[finishedIndex]?.isAssistant ?? false);
    final storedIndex = isFinishedTail ? finishedIndex : interruptedIndex;
    if (storedIndex == -1 || pairedStoredIds.contains(storedRows[storedIndex].messageId)) return null;
    final storedContext = storedContexts[storedIndex];
    // A stale row of the same context, such as an earlier send of the same
    // prompt, may be the occurrence the replay holds.
    if (storedContext == null || ((isStreamingTail || isFinishedTail) && staleContexts.contains(storedContext))) {
      return null;
    }
    final storedFingerprint = storedFingerprints[storedIndex];
    if ((storedFingerprint, jsonDecode(storedContext)) case (
      final storedFingerprint?,
      [final previous, final content, null],
    )) {
      bool continuesStoredRow(int index) {
        if (pairedImportedIndexes.contains(index) || storedIds.contains(messages[index].info.id)) return false;
        final importedFingerprint = importedFingerprints[index];
        final context = importedContexts[index];
        if (importedFingerprint == null ||
            context == null ||
            !_knownTimesAgree(imported: importedFingerprint, stored: storedFingerprint)) {
          return false;
        }
        // The stop can land mid-stream, so the stored row may hold only the
        // start of the text the replay completes.
        return switch (jsonDecode(context)) {
          [final importedPrevious, final importedContent, _] =>
            importedPrevious == previous &&
                (importedContent == content ||
                    (!isFinishedTail &&
                        _isStrictImportedTextExtension(imported: importedFingerprint, stored: storedFingerprint))),
          _ => false,
        };
      }

      final candidates = [
        for (var index = 0; index < messages.length; index++)
          if (continuesStoredRow(index)) index,
      ];
      if (candidates case [final importedIndex]) return (importedIndex: importedIndex, storedIndex: storedIndex);
    }
    return null;
  }

  List<String?> _semanticContextFingerprints({
    required List<_SemanticMessageFingerprints?> fingerprints,
    required List<String?> anchorOverrides,
  }) {
    // A compaction row anchors no neighbour: several harnesses show it live
    // only, so a neighbour beside it in the live transcript sits directly
    // beside the same neighbours in replay.
    String? anchor(int index) =>
        fingerprints[index]?.isCompaction ?? false ? null : anchorOverrides[index] ?? fingerprints[index]?.context;
    final previousDistinct = List<String?>.filled(fingerprints.length, null);
    String? currentRun;
    String? beforeRun;
    for (var index = 0; index < fingerprints.length; index++) {
      final fingerprint = anchor(index);
      if (fingerprint == null) continue;
      if (fingerprint != currentRun) {
        beforeRun = currentRun;
        currentRun = fingerprint;
      }
      previousDistinct[index] = beforeRun;
    }

    final nextDistinct = List<String?>.filled(fingerprints.length, null);
    currentRun = null;
    String? afterRun;
    for (var index = fingerprints.length - 1; index >= 0; index--) {
      final fingerprint = anchor(index);
      if (fingerprint == null) continue;
      if (fingerprint != currentRun) {
        afterRun = currentRun;
        currentRun = fingerprint;
      }
      nextDistinct[index] = afterRun;
    }

    return [
      for (var index = 0; index < fingerprints.length; index++)
        if (fingerprints[index] case final _SemanticMessageFingerprints fingerprint)
          // A compaction row has no transcript-visible content, and its live
          // neighbours can be rows the replay never has, such as the bridge's
          // own `/compact` bubble before a Claude compaction. A known creation
          // time identifies it instead, so it matches without neighbours, only
          // a row with that same time; distinct compactions never share one.
          // An untimed row keeps the neighbour match, so it never pairs with
          // a live failure note that only shares its content.
          fingerprint.isCompaction && fingerprint.createdAt != null
              ? jsonEncode(["compaction", fingerprint.content])
              : jsonEncode([previousDistinct[index], fingerprint.content, nextDistinct[index]])
        else
          null,
    ];
  }

  bool _isTranscriptVisiblePart({required MessagePart part}) =>
      part is! MessagePartSnapshot && part is! MessagePartPatch && part is! MessagePartCompaction;

  Map<String, dynamic> _withoutFields({
    required Map<String, dynamic> source,
    required Set<String> fields,
  }) {
    final result = Map<String, dynamic>.of(source);
    fields.forEach(result.remove);
    return result;
  }

  /// The stored JSON for [part], with inline attachment bytes moved to spill
  /// files and replaced by a `stored_file` reference.
  ///
  /// The reference is a bridge-internal attachment source that exists only
  /// inside `chat_history.db`; [_rehydratePart] projects it into the delivery
  /// shape requested by the client before anything reaches the wire.
  Future<String> _encodePart({
    required AttachmentStorageScope storageScope,
    required MessagePart part,
  }) async {
    final json = part.toJson();
    final Object? rawAttachment = json["attachment"];
    if (rawAttachment case final Map<String, dynamic> attachment) {
      json["attachment"] = await _spillAttachment(
        storageScope: storageScope,
        attachment: attachment,
      );
    }
    final Object? rawState = json["state"];
    if (rawState case final Map<String, dynamic> state) {
      final Object? rawAttachments = state["attachments"];
      if (rawAttachments case final List<dynamic> attachments) {
        state["attachments"] = [
          for (final attachment in attachments)
            if (attachment is Map<String, dynamic>)
              await _spillAttachment(
                storageScope: storageScope,
                attachment: attachment,
              )
            else
              attachment,
        ];
      }
    }
    return jsonEncode(json);
  }

  Future<Map<String, dynamic>> _spillAttachment({
    required AttachmentStorageScope storageScope,
    required Map<String, dynamic> attachment,
  }) async {
    if (attachment["source"] != "inline_image") return attachment;
    final base64Data = attachment["base64"];
    if (base64Data is! String || base64Data.isEmpty) {
      return {"source": "metadata", "mime": attachment["mime"], "filename": attachment["filename"]};
    }
    final Uint8List bytes;
    try {
      bytes = base64Decode(base64Data);
    } on FormatException {
      // Undecodable inline data cannot be stored or re-served, so keep the
      // slot with the metadata the client can still render.
      return {"source": "metadata", "mime": attachment["mime"], "filename": attachment["filename"]};
    }
    return {
      "source": "stored_file",
      "mime": attachment["mime"],
      "filename": attachment["filename"],
      "sha256": await _attachmentSpillStorage.write(scope: storageScope, bytes: bytes),
      "byteLength": bytes.length,
    };
  }

  Future<List<MessagePart>> _rehydrateParts({
    required AttachmentStorageScope storageScope,
    required List<String> partJsons,
    required MessageAttachmentProjection attachmentProjection,
  }) async {
    var remainingInlineBytes = maxInlineMessageAttachmentBytes;
    final parts = <MessagePart>[];
    for (final partJson in partJsons) {
      final projected = await _rehydratePart(
        storageScope: storageScope,
        partJson: partJson,
        attachmentProjection: attachmentProjection,
        remainingInlineBytes: remainingInlineBytes,
      );
      parts.add(projected.part);
      remainingInlineBytes = projected.remainingInlineBytes;
    }
    return parts;
  }

  Future<({MessagePart part, int remainingInlineBytes})> _rehydratePart({
    required AttachmentStorageScope storageScope,
    required String partJson,
    required MessageAttachmentProjection attachmentProjection,
    required int remainingInlineBytes,
  }) async {
    var remaining = remainingInlineBytes;
    final json = jsonDecodeMap(partJson);
    final Object? rawAttachment = json["attachment"];
    if (rawAttachment case final Map<String, dynamic> attachment) {
      final projected = await _rehydrateAttachment(
        storageScope: storageScope,
        attachment: attachment,
        attachmentProjection: attachmentProjection,
        remainingInlineBytes: remaining,
      );
      json["attachment"] = projected.attachment;
      remaining = projected.remainingInlineBytes;
    }
    final Object? rawState = json["state"];
    if (rawState case final Map<String, dynamic> state) {
      final Object? rawAttachments = state["attachments"];
      if (rawAttachments case final List<dynamic> attachments) {
        final projectedAttachments = <dynamic>[];
        for (final attachment in attachments) {
          if (attachment is! Map<String, dynamic>) {
            projectedAttachments.add(attachment);
            continue;
          }
          final projected = await _rehydrateAttachment(
            storageScope: storageScope,
            attachment: attachment,
            attachmentProjection: attachmentProjection,
            remainingInlineBytes: remaining,
          );
          projectedAttachments.add(projected.attachment);
          remaining = projected.remainingInlineBytes;
        }
        state["attachments"] = projectedAttachments;
      }
    }
    return (part: _decodeStoredPart(json: json), remainingInlineBytes: remaining);
  }

  /// A stored part this bridge can no longer decode must not fail its whole
  /// page: it shows without its Sesori detail, or as an empty step when even
  /// that fails.
  static MessagePart _decodeStoredPart({required Map<String, dynamic> json}) {
    try {
      return MessagePart.fromJson(json);
    } on Object catch (error, stackTrace) {
      Log.w("Showing stored part ${json["id"]} without what this bridge cannot decode", error, stackTrace);
    }
    try {
      return MessagePart.fromJson({...json, "sesoriDetail": null});
    } on Object {
      return MessagePart.stepStart(
        id: json["id"].toString(),
        sessionID: json["sessionID"].toString(),
        messageID: json["messageID"].toString(),
      );
    }
  }

  Future<({Map<String, dynamic> attachment, int remainingInlineBytes})> _rehydrateAttachment({
    required AttachmentStorageScope storageScope,
    required Map<String, dynamic> attachment,
    required MessageAttachmentProjection attachmentProjection,
    required int remainingInlineBytes,
  }) async {
    if (attachment["source"] == "inline_image" && attachmentProjection is InlineMessageAttachmentProjection) {
      final base64Data = attachment["base64"];
      if (base64Data is String) {
        final byteLength = decodedBase64Length(base64Data: base64Data);
        if (byteLength > remainingInlineBytes) {
          return (
            attachment: _metadataAttachment(attachment: attachment),
            remainingInlineBytes: remainingInlineBytes,
          );
        }
        return (
          attachment: attachment,
          remainingInlineBytes: remainingInlineBytes - byteLength,
        );
      }
      return (attachment: attachment, remainingInlineBytes: remainingInlineBytes);
    }
    if (attachment["source"] != "stored_file") {
      return (attachment: attachment, remainingInlineBytes: remainingInlineBytes);
    }
    final digest = attachment["sha256"];
    if (digest is! String || !AttachmentSpillStorage.isContentAddress(digest: digest)) {
      return (
        attachment: _metadataAttachment(attachment: attachment),
        remainingInlineBytes: remainingInlineBytes,
      );
    }
    final actualByteLength = await _attachmentSpillStorage.byteLength(
      scope: storageScope,
      digest: digest,
    );
    if (actualByteLength == null) {
      return (
        attachment: _metadataAttachment(attachment: attachment),
        remainingInlineBytes: remainingInlineBytes,
      );
    }
    if (attachmentProjection case StoredReferenceMessageAttachmentProjection(:final bridgeId)) {
      final storedByteLength = attachment["byteLength"];
      return (
        attachment: {
          "source": "stored_image",
          "attachmentId": digest,
          "bridgeId": bridgeId,
          "mime": attachment["mime"],
          "filename": attachment["filename"],
          "byteLength": storedByteLength is int && storedByteLength >= 0 ? storedByteLength : actualByteLength,
        },
        remainingInlineBytes: remainingInlineBytes,
      );
    }
    if (actualByteLength > remainingInlineBytes) {
      return (
        attachment: _metadataAttachment(attachment: attachment),
        remainingInlineBytes: remainingInlineBytes,
      );
    }
    final bytes = await _attachmentSpillStorage.read(scope: storageScope, digest: digest);
    if (bytes == null || bytes.length > remainingInlineBytes) {
      return (
        attachment: _metadataAttachment(attachment: attachment),
        remainingInlineBytes: remainingInlineBytes,
      );
    }
    return (
      attachment: {
        "source": "inline_image",
        "mime": attachment["mime"],
        "filename": attachment["filename"],
        "base64": base64Encode(bytes),
      },
      remainingInlineBytes: remainingInlineBytes - bytes.length,
    );
  }

  Map<String, dynamic> _metadataAttachment({required Map<String, dynamic> attachment}) => {
    "source": "metadata",
    "mime": attachment["mime"],
    "filename": attachment["filename"],
  };
}
