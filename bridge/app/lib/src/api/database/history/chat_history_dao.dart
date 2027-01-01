import "dart:convert";

import "package:drift/drift.dart";

import "chat_history_database.dart";
import "tables/history_messages_table.dart";
import "tables/history_parts_table.dart";
import "tables/history_sync_state_table.dart";

part "chat_history_dao.g.dart";

/// One page's stored rows plus the freshness they were read with.
typedef PagedHistoryRows = ({
  HistorySyncStateTableData? syncState,
  List<HistoryMessagesTableData> messages,
  List<HistoryPartsTableData> parts,

  /// How many of the session's user messages are older than [messages].
  int userMessagesBefore,

  /// The newest user messages older than [messages], newest first.
  UserMessageRows userRowsBefore,
});

/// User messages' stored rows and their parts.
typedef UserMessageRows = ({List<HistoryMessagesTableData> messages, List<HistoryPartsTableData> parts});

@DriftAccessor(tables: [HistoryMessagesTable, HistoryPartsTable, HistorySyncStateTable])
class ChatHistoryDao(super.attachedDatabase) extends DatabaseAccessor<ChatHistoryDatabase> with _$ChatHistoryDaoMixin {
  /// Keeps a row whose message has role `user`. The role lives only inside
  /// `info_json`, so typed Drift cannot express it.
  static const _isUserMessageSql = r"json_extract(info_json, '$.role') = 'user'";

  /// How many user messages before a page are read to find the prompt before
  /// it. The transcript hides only the rare one without text or a known file.
  static const _precedingUserMessages = 10;

  static const _createdAtSql = r"json_extract(info_json, '$.time.created')";

  /// Finds a session's user messages in order without reading its other rows.
  /// Its condition has to stay the one the queries use.
  Future<void> ensurePromptIndex() => customStatement(
    "CREATE INDEX IF NOT EXISTS idx_history_messages_prompts "
    "ON history_messages (session_id, seq, $_createdAtSql) WHERE $_isUserMessageSql",
  );

  /// Runs [read] on one snapshot of the store.
  Future<T> readSnapshot<T>({required Future<T> Function() read}) => transaction(read);

  Future<HistorySyncStateTableData?> getSyncState({required String sessionId}) {
    return (select(historySyncStateTable)..where((table) => table.sessionId.equals(sessionId))).getSingleOrNull();
  }

  /// The session's messages oldest-first.
  ///
  /// With [limit] set, returns the newest [limit] messages ordered strictly
  /// below [before] (or from the newest when [before] is null), still
  /// oldest-first within the page.
  Future<List<HistoryMessagesTableData>> getMessages({
    required String sessionId,
    required int? limit,
    required int? before,
  }) async {
    if (limit == null) {
      return await (select(historyMessagesTable)
            ..where((table) => table.sessionId.equals(sessionId))
            ..orderBy([(table) => OrderingTerm(expression: table.seq)]))
          .get();
    }
    // Take the newest rows first so the limit selects the right end of the
    // transcript, then flip the page back into reading order.
    final page =
        await (select(historyMessagesTable)
              ..where(
                (table) => before == null
                    ? table.sessionId.equals(sessionId)
                    : table.sessionId.equals(sessionId) & table.seq.isSmallerThanValue(before),
              )
              ..orderBy([(table) => OrderingTerm(expression: table.seq, mode: OrderingMode.desc)])
              ..limit(limit))
            .get();
    return page.reversed.toList(growable: false);
  }

  /// The sync state and one page's raw rows, read from a single snapshot.
  ///
  /// A caller reading outside the history service's per-session queue can
  /// otherwise have a backfill or purge commit between the three statements
  /// and receive parts belonging to a different transcript than its messages.
  /// The database runs in WAL mode, so this read transaction is a snapshot and
  /// does not block that writer. Rows are returned raw: attachment
  /// rehydration reads files, and holding the transaction across that would
  /// stall unrelated database work for no added consistency.
  Future<PagedHistoryRows> getPageRowsWithSyncState({
    required String sessionId,
    required int? limit,
    required int? before,
  }) {
    return transaction(() async {
      final syncState = await getSyncState(sessionId: sessionId);
      final messages = await getMessages(sessionId: sessionId, limit: limit, before: before);
      final parts = await getParts(
        sessionId: sessionId,
        messageIds: limit == null ? null : [for (final row in messages) row.messageId],
      );
      // Counted in the same snapshot, so a backfill cannot shift it against
      // the page. An unlimited or empty page has nothing before it to count.
      final userMessagesBefore = limit == null || messages.isEmpty
          ? 0
          : await countUserMessagesBefore(sessionId: sessionId, seq: messages.first.seq);
      return (
        syncState: syncState,
        messages: messages,
        parts: parts,
        userMessagesBefore: userMessagesBefore,
        userRowsBefore: userMessagesBefore == 0
            ? (messages: const <HistoryMessagesTableData>[], parts: const <HistoryPartsTableData>[])
            : await _getUserMessagesBefore(sessionId: sessionId, seq: messages.first.seq),
      );
    });
  }

  /// The sync state and every row from [throughSeq] up to, but not including,
  /// [before], read from a single snapshot like [getPageRowsWithSyncState].
  ///
  /// The range is not cut by a limit, so [hasOlder] comes from an exists
  /// query, and the user count is taken below [throughSeq]. Parts are selected
  /// through a subquery on the same range, which keeps a long range clear of
  /// SQLite's bound-variable limit.
  Future<({PagedHistoryRows rows, bool hasOlder})> getRowsThroughWithSyncState({
    required String sessionId,
    required int throughSeq,
    required int before,
  }) {
    return transaction(() async {
      final syncState = await getSyncState(sessionId: sessionId);
      final (:messages, :parts) = await getRowsBetween(sessionId: sessionId, from: throughSeq, before: before);
      final older =
          await (selectOnly(historyMessagesTable)
                ..addColumns([historyMessagesTable.seq])
                ..where(
                  historyMessagesTable.sessionId.equals(sessionId) &
                      historyMessagesTable.seq.isSmallerThanValue(throughSeq),
                )
                ..limit(1))
              .getSingleOrNull();
      return (
        rows: (
          syncState: syncState,
          messages: messages,
          parts: parts,
          userMessagesBefore: await countUserMessagesBefore(sessionId: sessionId, seq: throughSeq),
          userRowsBefore: await _getUserMessagesBefore(sessionId: sessionId, seq: throughSeq),
        ),
        hasOlder: older != null,
      );
    });
  }

  /// Every message from [from] up to, but not including, [before], oldest
  /// first, and their parts.
  Future<({List<HistoryMessagesTableData> messages, List<HistoryPartsTableData> parts})> getRowsBetween({
    required String sessionId,
    required int from,
    required int before,
  }) async {
    Expression<bool> inRange(HistoryMessagesTable table) =>
        table.sessionId.equals(sessionId) & table.seq.isBiggerOrEqualValue(from) & table.seq.isSmallerThanValue(before);
    final messages =
        await (select(historyMessagesTable)
              ..where(inRange)
              ..orderBy([(table) => OrderingTerm(expression: table.seq)]))
            .get();
    final rangeMessageIds = selectOnly(historyMessagesTable)
      ..addColumns([historyMessagesTable.messageId])
      ..where(inRange(historyMessagesTable));
    final parts =
        await (select(historyPartsTable)
              ..where((table) => table.sessionId.equals(sessionId) & table.messageId.isInQuery(rangeMessageIds))
              ..orderBy([
                (table) => OrderingTerm(expression: table.messageId),
                (table) => OrderingTerm(expression: table.orderIndex),
              ]))
            .get();
    return (messages: messages, parts: parts);
  }

  /// The session's user messages oldest-first and their parts, read from a
  /// single snapshot like [getPageRowsWithSyncState].
  ///
  /// Parts are selected through a subquery on the same rows, which keeps a
  /// long session clear of SQLite's bound-variable limit.
  Future<UserMessageRows> getUserMessageRows({
    required String sessionId,
  }) {
    const isUser = CustomExpression<bool>(_isUserMessageSql);
    return transaction(() async {
      final messages =
          await (select(historyMessagesTable)
                ..where((table) => table.sessionId.equals(sessionId) & isUser)
                ..orderBy([(table) => OrderingTerm(expression: table.seq)]))
              .get();
      final userMessageIds = selectOnly(historyMessagesTable)
        ..addColumns([historyMessagesTable.messageId])
        ..where(historyMessagesTable.sessionId.equals(sessionId) & isUser);
      final parts =
          await (select(historyPartsTable)
                ..where((table) => table.sessionId.equals(sessionId) & table.messageId.isInQuery(userMessageIds))
                ..orderBy([
                  (table) => OrderingTerm(expression: table.messageId),
                  (table) => OrderingTerm(expression: table.orderIndex),
                ]))
              .get();
      return (messages: messages, parts: parts);
    });
  }

  /// The sync state, the [older] closest messages below [from] and the [newer]
  /// closest ones from it on, read from a single snapshot like
  /// [getPageRowsWithSyncState].
  Future<({PagedHistoryRows rows, bool hasOlder, bool hasNewer})> getWindowRowsWithSyncState({
    required String sessionId,
    required int from,
    required int older,
    required int newer,
  }) {
    return transaction(() async {
      final below = await getMessages(sessionId: sessionId, limit: older + 1, before: from);
      final above =
          await (select(historyMessagesTable)
                ..where((table) => table.sessionId.equals(sessionId) & table.seq.isBiggerOrEqualValue(from))
                ..orderBy([(table) => OrderingTerm(expression: table.seq)])
                ..limit(newer + 1))
              .get();
      final messages = [...below.skip(below.length > older ? 1 : 0), ...above.take(newer)];
      final firstSeq = messages.firstOrNull?.seq;
      return (
        rows: (
          syncState: await getSyncState(sessionId: sessionId),
          messages: messages,
          parts: await getParts(sessionId: sessionId, messageIds: [for (final row in messages) row.messageId]),
          userMessagesBefore: firstSeq == null ? 0 : await countUserMessagesBefore(sessionId: sessionId, seq: firstSeq),
          userRowsBefore: firstSeq == null
              ? (messages: const <HistoryMessagesTableData>[], parts: const <HistoryPartsTableData>[])
              : await _getUserMessagesBefore(sessionId: sessionId, seq: firstSeq),
        ),
        hasOlder: below.length > older,
        hasNewer: above.length > newer,
      );
    });
  }

  /// How many of [sessionId]'s messages ordered below [seq], or of all when it
  /// is null, have role `user`.
  ///
  /// The role lives only inside `info_json`, and typed Drift has no
  /// `json_extract`, so this one statement is raw SQL.
  Future<int> countUserMessagesBefore({required String sessionId, required int? seq}) async {
    final row = await customSelect(
      "SELECT COUNT(*) AS c FROM history_messages WHERE session_id = ? AND $_isUserMessageSql"
      "${seq == null ? "" : " AND seq < ?"}",
      variables: [Variable<String>(sessionId), if (seq != null) Variable<int>(seq)],
      readsFrom: {historyMessagesTable},
    ).getSingle();
    return row.read<int>("c");
  }

  /// The [_precedingUserMessages] newest user messages below [seq], newest
  /// first, with their parts.
  Future<UserMessageRows> _getUserMessagesBefore({required String sessionId, required int seq}) async {
    final messages =
        await (select(historyMessagesTable)
              ..where(
                (table) =>
                    table.sessionId.equals(sessionId) &
                    table.seq.isSmallerThanValue(seq) &
                    const CustomExpression<bool>(_isUserMessageSql),
              )
              ..orderBy([(table) => OrderingTerm(expression: table.seq, mode: OrderingMode.desc)])
              ..limit(_precedingUserMessages))
            .get();
    return (
      messages: messages,
      parts: await getParts(sessionId: sessionId, messageIds: [for (final row in messages) row.messageId]),
    );
  }

  /// The `seq` of up to [limit] user messages older than [before], newest
  /// first; of the newest ones when it is null. Those in [excluded] don't count.
  Future<List<int>> getUserSeqsBefore({
    required String sessionId,
    required int? before,
    required Set<int> excluded,
    required int limit,
  }) => _userSeqs(
    sessionId: sessionId,
    where: before == null ? const Constant(true) : historyMessagesTable.seq.isSmallerThanValue(before),
    excluded: excluded,
    mode: OrderingMode.desc,
    limit: limit,
  );

  /// The `seq` of up to [limit] user messages from [from] on, oldest first.
  /// Those in [excluded] don't count.
  Future<List<int>> getUserSeqsFrom({
    required String sessionId,
    required int from,
    required Set<int> excluded,
    required int limit,
  }) => _userSeqs(
    sessionId: sessionId,
    where: historyMessagesTable.seq.isBiggerOrEqualValue(from),
    excluded: excluded,
    mode: OrderingMode.asc,
    limit: limit,
  );

  /// The `seq` of the first user message created at or after [at] and not in
  /// [excluded], or null.
  Future<int?> getFirstUserSeqSince({
    required String sessionId,
    required int at,
    required Set<int> excluded,
  }) async => (await _userSeqs(
    sessionId: sessionId,
    where: const CustomExpression<int>(_createdAtSql).isBiggerOrEqualValue(at),
    excluded: excluded,
    mode: OrderingMode.asc,
    limit: 1,
  )).firstOrNull;

  Future<List<int>> _userSeqs({
    required String sessionId,
    required Expression<bool> where,
    required Set<int> excluded,
    required OrderingMode mode,
    required int limit,
  }) async {
    final query = selectOnly(historyMessagesTable)
      ..addColumns([historyMessagesTable.seq])
      ..where(
        historyMessagesTable.sessionId.equals(sessionId) &
            const CustomExpression<bool>(_isUserMessageSql) &
            where &
            historyMessagesTable.seq.isNotIn(excluded),
      )
      ..orderBy([OrderingTerm(expression: historyMessagesTable.seq, mode: mode)])
      ..limit(limit);
    return [for (final row in await query.get()) ?row.read(historyMessagesTable.seq)];
  }

  /// The session's user messages without any text, oldest first, and their parts.
  Future<UserMessageRows> getUserMessagesWithoutText({
    required String sessionId,
  }) async {
    // Their ids first, which the index alone answers.
    final query = selectOnly(historyMessagesTable)
      ..addColumns([historyMessagesTable.messageId])
      ..where(
        historyMessagesTable.sessionId.equals(sessionId) &
            const CustomExpression<bool>(_isUserMessageSql) &
            const CustomExpression<bool>(
              "NOT EXISTS (SELECT 1 FROM history_parts p WHERE p.session_id = history_messages.session_id "
              r"AND p.message_id = history_messages.message_id AND json_extract(p.part_json, '$.type') = 'text' "
              r"AND json_extract(p.part_json, '$.text') <> '')",
            ),
      );
    final messageIds = [for (final row in await query.get()) ?row.read(historyMessagesTable.messageId)];
    if (messageIds.isEmpty) {
      return (messages: const <HistoryMessagesTableData>[], parts: const <HistoryPartsTableData>[]);
    }
    return (
      messages:
          await (select(historyMessagesTable)
                ..where((table) => table.sessionId.equals(sessionId) & table.messageId.isIn(messageIds))
                ..orderBy([(table) => OrderingTerm(expression: table.seq)]))
              .get(),
      parts: await getParts(sessionId: sessionId, messageIds: messageIds),
    );
  }

  Future<bool> hasUserPrompt({required String sessionId, required String promptId}) async {
    final row = await customSelect(
      "SELECT 1 FROM history_messages WHERE session_id = ? AND $_isUserMessageSql "
      r"AND json_extract(info_json, '$.promptId') = ? LIMIT 1",
      variables: [Variable<String>(sessionId), Variable<String>(promptId)],
      readsFrom: {historyMessagesTable},
    ).getSingleOrNull();
    return row != null;
  }

  Future<bool> hasUserMessage({required String sessionId, required String messageId}) async {
    final row = await customSelect(
      "SELECT 1 FROM history_messages WHERE session_id = ? AND message_id = ? AND $_isUserMessageSql",
      variables: [Variable<String>(sessionId), Variable<String>(messageId)],
      readsFrom: {historyMessagesTable},
    ).getSingleOrNull();
    return row != null;
  }

  /// Parts of [messageIds], or of the whole session when [messageIds] is null.
  Future<List<HistoryPartsTableData>> getParts({
    required String sessionId,
    required List<String>? messageIds,
  }) {
    return (select(historyPartsTable)
          ..where(
            (table) => messageIds == null
                ? table.sessionId.equals(sessionId)
                : table.sessionId.equals(sessionId) & table.messageId.isIn(messageIds),
          )
          ..orderBy([
            (table) => OrderingTerm(expression: table.messageId),
            (table) => OrderingTerm(expression: table.orderIndex),
          ]))
        .get();
  }

  /// The text and file parts of [messageIds], without reading the others'
  /// larger ones into memory.
  Future<List<HistoryPartsTableData>> getTextAndFileParts({
    required String sessionId,
    required List<String> messageIds,
  }) {
    return (select(historyPartsTable)
          ..where(
            (table) =>
                table.sessionId.equals(sessionId) &
                table.messageId.isIn(messageIds) &
                const CustomExpression<bool>(r"json_extract(part_json, '$.type') IN ('text', 'file')"),
          )
          ..orderBy([
            (table) => OrderingTerm(expression: table.messageId),
            (table) => OrderingTerm(expression: table.orderIndex),
          ]))
        .get();
  }

  Future<List<HistoryMessagesTableData>> getMessagesById({
    required String sessionId,
    required List<String> messageIds,
  }) => (select(
    historyMessagesTable,
  )..where((table) => table.sessionId.equals(sessionId) & table.messageId.isIn(messageIds))).get();

  /// The session's parts whose JSON holds one of [markers].
  Future<List<HistoryPartsTableData>> getPartsContaining({
    required String sessionId,
    required List<String> markers,
  }) {
    return (select(historyPartsTable)
          ..where(
            (table) =>
                table.sessionId.equals(sessionId) &
                Expression.or([
                  for (final marker in markers)
                    FunctionCallExpression<int>("INSTR", [table.partJson, Variable(marker)]).isBiggerThanValue(0),
                ]),
          )
          ..orderBy([
            (table) => OrderingTerm(expression: table.messageId),
            (table) => OrderingTerm(expression: table.orderIndex),
          ]))
        .get();
  }

  Future<int?> getMaxSeq({required String sessionId}) async {
    final maxSeq = historyMessagesTable.seq.max();
    final row =
        await (selectOnly(historyMessagesTable)
              ..addColumns([maxSeq])
              ..where(historyMessagesTable.sessionId.equals(sessionId)))
            .getSingle();
    return row.read(maxSeq);
  }

  Future<HistoryMessagesTableData?> getMessage({required String sessionId, required String messageId}) =>
      (select(historyMessagesTable)..where(
            (table) => table.sessionId.equals(sessionId) & table.messageId.equals(messageId),
          ))
          .getSingleOrNull();

  Future<int?> getMaxPartOrderIndex({required String sessionId, required String messageId}) async {
    final maxOrder = historyPartsTable.orderIndex.max();
    final row =
        await (selectOnly(historyPartsTable)
              ..addColumns([maxOrder])
              ..where(historyPartsTable.sessionId.equals(sessionId) & historyPartsTable.messageId.equals(messageId)))
            .getSingle();
    return row.read(maxOrder);
  }

  Future<int?> getPartOrderIndex({
    required String sessionId,
    required String messageId,
    required String partId,
  }) async {
    final row = await getPart(sessionId: sessionId, messageId: messageId, partId: partId);
    return row?.orderIndex;
  }

  /// One part by its primary key.
  Future<HistoryPartsTableData?> getPart({
    required String sessionId,
    required String messageId,
    required String partId,
  }) {
    return (select(historyPartsTable)..where(
          (table) =>
              table.sessionId.equals(sessionId) & table.messageId.equals(messageId) & table.partId.equals(partId),
        ))
        .getSingleOrNull();
  }

  Future<void> upsertMessage({required HistoryMessagesTableData row}) {
    return into(historyMessagesTable).insertOnConflictUpdate(row);
  }

  Future<void> upsertPart({required HistoryPartsTableData row}) {
    return into(historyPartsTable).insertOnConflictUpdate(row);
  }

  Future<void> deleteMessage({required String sessionId, required String messageId}) {
    return transaction(() async {
      await (delete(historyPartsTable)..where(
            (table) => table.sessionId.equals(sessionId) & table.messageId.equals(messageId),
          ))
          .go();
      await (delete(historyMessagesTable)..where(
            (table) => table.sessionId.equals(sessionId) & table.messageId.equals(messageId),
          ))
          .go();
    });
  }

  Future<void> deletePart({
    required String sessionId,
    required String messageId,
    required String partId,
  }) async {
    await (delete(historyPartsTable)..where(
          (table) =>
              table.sessionId.equals(sessionId) & table.messageId.equals(messageId) & table.partId.equals(partId),
        ))
        .go();
  }

  /// Applies what a re-read changed in the session's transcript and marks the
  /// session synced at [syncedAt] in the same transaction.
  ///
  /// [removedMessages] and [removedParts] go, and [messages] and [parts] are
  /// written whole. Every other row stays untouched, so the write is as long as
  /// the change and not as the transcript. Reads wait behind it. Only the
  /// messages' `updatedAt` moves to [syncedAt] on all rows but
  /// [retainedMessageIds], in one statement: it tells the rows this transcript
  /// holds from live ones it doesn't.
  ///
  /// One transaction so a crash can never leave a replaced transcript whose
  /// freshness marks describe the previous one. The freshness timestamps only
  /// ever move forward: capture that landed while the transcript was being
  /// fetched keeps its newer marks, so a backfill cannot rewind them.
  Future<void> applySessionRowChanges({
    required String sessionId,
    required List<HistoryMessagesTableData> removedMessages,
    required List<HistoryPartsTableData> removedParts,
    required List<HistoryMessagesTableData> messages,
    required List<HistoryPartsTableData> parts,
    required Set<String> retainedMessageIds,
    required int watermark,
    required int backendActivityAt,
    required int syncedAt,
    required bool keepIncomplete,
  }) {
    return transaction(() async {
      // Parts captured live whose message never followed, so no row the caller
      // compared names them. The transcript may hold that message with others.
      final storedMessageIds = selectOnly(historyMessagesTable)
        ..addColumns([historyMessagesTable.messageId])
        ..where(historyMessagesTable.sessionId.equals(sessionId));
      await (delete(historyPartsTable)..where(
            (table) => table.sessionId.equals(sessionId) & table.messageId.isNotInQuery(storedMessageIds),
          ))
          .go();
      await batch((batch) {
        for (final row in removedParts) {
          batch.delete(historyPartsTable, row);
        }
        for (final row in removedMessages) {
          batch.delete(historyMessagesTable, row);
        }
        // Deleted before any is written, so a row that moves never meets the
        // unique (session_id, seq) of another that moves too.
        for (final row in messages) {
          batch.delete(historyMessagesTable, row);
        }
        batch
          ..insertAll(historyMessagesTable, messages)
          ..insertAllOnConflictUpdate(historyPartsTable, parts);
      });
      await (update(historyMessagesTable)..where(
            (table) => table.sessionId.equals(sessionId) & table.messageId.isNotIn(retainedMessageIds),
          ))
          .write(HistoryMessagesTableCompanion(updatedAt: Value(syncedAt)));
      await _writeSyncState(
        sessionId: sessionId,
        watermark: watermark,
        backendActivityAt: backendActivityAt,
        syncedAt: Value(syncedAt),
        keepIncomplete: keepIncomplete,
      );
    });
  }

  /// The watermark of a transcript known to miss something the harness has.
  /// Below every time, so the store stays behind until a full import.
  static const int _incompleteWatermark = -1;

  /// Marks the stored transcript behind its harness until the next import.
  ///
  /// `syncedAt` stays, unlike in [clearSyncedAt], so that import still knows
  /// which rows the last one wrote.
  Future<void> markIncomplete({required String sessionId}) async {
    // Asked for every streamed piece, so an already marked row isn't written.
    await (update(historySyncStateTable)..where(
          (table) => table.sessionId.equals(sessionId) & table.watermark.equals(_incompleteWatermark).not(),
        ))
        .write(
          const HistorySyncStateTableCompanion(watermark: Value(_incompleteWatermark)),
        );
  }

  /// Creates the row if absent, then advances its timestamps.
  Future<void> advanceSyncState({
    required String sessionId,
    required int watermark,
    required int backendActivityAt,
    required bool keepIncomplete,
  }) {
    return _writeSyncState(
      sessionId: sessionId,
      watermark: watermark,
      backendActivityAt: backendActivityAt,
      syncedAt: const Value.absent(),
      keepIncomplete: keepIncomplete,
    );
  }

  /// Upserts the row, keeping whichever timestamps are later, and with
  /// [keepIncomplete] also the mark of [markIncomplete].
  ///
  /// `MAX` runs inside the statement so a concurrent writer cannot land
  /// between a read and a write and lose its marks.
  Future<void> _writeSyncState({
    required String sessionId,
    required int watermark,
    required int backendActivityAt,
    required Value<int?> syncedAt,
    required bool keepIncomplete,
  }) async {
    await into(historySyncStateTable).insert(
      HistorySyncStateTableCompanion.insert(
        sessionId: sessionId,
        watermark: watermark,
        backendActivityAt: backendActivityAt,
        syncedAt: syncedAt,
      ),
      onConflict: DoUpdate(
        (old) => HistorySyncStateTableCompanion.custom(
          watermark: keepIncomplete
              ? CaseWhenExpression(
                  cases: [
                    CaseWhen(
                      old.watermark.equals(_incompleteWatermark),
                      then: const Constant(_incompleteWatermark),
                    ),
                  ],
                  orElse: _greatest(left: old.watermark, right: Constant(watermark)),
                )
              : _greatest(left: old.watermark, right: Constant(watermark)),
          backendActivityAt: _greatest(left: old.backendActivityAt, right: Constant(backendActivityAt)),
          syncedAt: syncedAt.present ? Constant(syncedAt.value) : null,
        ),
      ),
    );
  }

  Expression<int> _greatest({required Expression<int> left, required Expression<int> right}) =>
      FunctionCallExpression("MAX", [left, right]);

  Future<void> clearSyncedAt({required String sessionId}) async {
    await (update(historySyncStateTable)..where((table) => table.sessionId.equals(sessionId))).write(
      const HistorySyncStateTableCompanion(syncedAt: Value(null)),
    );
  }

  Future<void> clearSyncedAtForSessions({required List<String> sessionIds}) {
    if (sessionIds.isEmpty) return Future<void>.value();
    return transaction(() async {
      for (var start = 0; start < sessionIds.length; start += _maxBindVariables) {
        final end = start + _maxBindVariables;
        final chunk = sessionIds.sublist(start, end > sessionIds.length ? sessionIds.length : end);
        await (update(historySyncStateTable)..where((table) => table.sessionId.isIn(chunk))).write(
          const HistorySyncStateTableCompanion(syncedAt: Value(null)),
        );
      }
    });
  }

  /// Every session id the store holds rows for.
  Future<Set<String>> getStoredSessionIds() async {
    final rows = await (selectOnly(
      historyMessagesTable,
      distinct: true,
    )..addColumns([historyMessagesTable.sessionId])).get();
    final syncRows = await (selectOnly(
      historySyncStateTable,
      distinct: true,
    )..addColumns([historySyncStateTable.sessionId])).get();
    return {
      for (final row in rows) ?row.read(historyMessagesTable.sessionId),
      for (final row in syncRows) ?row.read(historySyncStateTable.sessionId),
    };
  }

  /// Removes every stored row for [sessionIds] and their searchable texts in one
  /// transaction.
  ///
  /// Ids are chunked because each one becomes a bind variable and a session
  /// family is unbounded; SQLite would otherwise reject the statement for a
  /// large enough subtree.
  Future<void> deleteSessionRows({required List<String> sessionIds}) {
    if (sessionIds.isEmpty) return Future<void>.value();
    return transaction(() async {
      for (var start = 0; start < sessionIds.length; start += _maxBindVariables) {
        final chunk = sessionIds.sublist(
          start,
          start + _maxBindVariables > sessionIds.length ? sessionIds.length : start + _maxBindVariables,
        );
        await (delete(historyPartsTable)..where((table) => table.sessionId.isIn(chunk))).go();
        await (delete(historyMessagesTable)..where((table) => table.sessionId.isIn(chunk))).go();
        await (delete(historySyncStateTable)..where((table) => table.sessionId.isIn(chunk))).go();
        await customStatement(
          "DELETE FROM history_search_texts WHERE session_id IN (SELECT value FROM json_each(?))",
          [jsonEncode(chunk)],
        );
      }
    });
  }

  /// Comfortably below SQLite's default `SQLITE_MAX_VARIABLE_NUMBER` (999 on
  /// older builds), which bounds how many ids one statement may carry.
  static const _maxBindVariables = 500;

  /// Returns freed pages to the filesystem after a purge.
  Future<void> reclaimFreedPages() => customStatement("PRAGMA incremental_vacuum");
}
