import "package:drift/drift.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriInboxPriority;

import "../database.dart";
import "../tables/sesori_todos_table.dart";
import "settled_key.dart";

part "sesori_todo_dao.g.dart";

@DriftAccessor(tables: [SesoriTodosTable])
class SesoriTodoDao({required AppDatabase database}) extends DatabaseAccessor<AppDatabase> with _$SesoriTodoDaoMixin {
  this : super(database);

  Future<void> insertTodo({required SesoriTodoDto row}) async {
    await into(sesoriTodosTable).insert(row);
  }

  Future<SesoriTodoDto?> getTodo({required String id}) {
    return (select(sesoriTodosTable)..where((row) => row.id.equals(id))).getSingleOrNull();
  }

  /// [profileId]'s open To-dos, those sent back to refine included, oldest
  /// first.
  Future<List<SesoriTodoDto>> listOpen({required String profileId}) {
    return (select(sesoriTodosTable)
          ..where((row) => row.profileId.equals(profileId) & row.status.equalsValue(SesoriTodoStatus.open))
          ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  /// Every open To-do asking the user to sign in to the MCP server [serverKey].
  Future<List<SesoriTodoDto>> listOpenMcpSignIns({required String serverKey}) {
    return (select(
      sesoriTodosTable,
    )..where((row) => row.mcpServerKey.equals(serverKey) & row.status.equalsValue(SesoriTodoStatus.open))).get();
  }

  /// Every open approval To-do, in every profile.
  Future<List<SesoriTodoDto>> listOpenApprovals() {
    return (select(
      sesoriTodosTable,
    )..where((row) => row.approval.isNotNull() & row.status.equalsValue(SesoriTodoStatus.open))).get();
  }

  /// How many of [profileId]'s open To-dos are issue reports.
  Future<int> countOpenIssueReports({required String profileId}) {
    return _count(
      where:
          sesoriTodosTable.profileId.equals(profileId) &
          sesoriTodosTable.issueReport.isNotNull() &
          sesoriTodosTable.status.equalsValue(SesoriTodoStatus.open),
    );
  }

  /// How many issue-report To-dos [profileId] got at or after [since], in UTC
  /// milliseconds, whatever their state.
  Future<int> countIssueReportsCreatedSince({required String profileId, required int since}) {
    return _count(
      where:
          sesoriTodosTable.profileId.equals(profileId) &
          sesoriTodosTable.issueReport.isNotNull() &
          sesoriTodosTable.createdAt.isBiggerOrEqualValue(since),
    );
  }

  /// How many urgent notification To-dos [profileId] got after [since],
  /// in UTC milliseconds, from the agent [forAgentId], or from Sesori when it
  /// is null, whatever their state. A notification's priority is fixed by its
  /// kind, so an urgent one is an urgent notification.
  Future<int> countUrgentNotificationsCreatedSince({
    required String profileId,
    required String? forAgentId,
    required int since,
  }) {
    return _count(
      where:
          sesoriTodosTable.profileId.equals(profileId) &
          sesoriTodosTable.notification.isNotNull() &
          sesoriTodosTable.priority.equalsValue(SesoriInboxPriority.urgent) &
          switch (forAgentId) {
            final agentId? => sesoriTodosTable.forAgentId.equals(agentId),
            null => sesoriTodosTable.forAgentId.isNull(),
          } &
          sesoriTodosTable.createdAt.isBiggerThanValue(since),
    );
  }

  /// [profileId]'s issue-report To-dos that are open, or that the user marked
  /// can't do at or after [cantDoSince], in UTC milliseconds.
  Future<List<SesoriTodoDto>> listOpenOrRecentlyCantDoIssueReports({
    required String profileId,
    required int cantDoSince,
  }) async {
    return await (select(sesoriTodosTable)..where(
          (row) =>
              row.profileId.equals(profileId) &
              row.issueReport.isNotNull() &
              (row.status.equalsValue(SesoriTodoStatus.open) |
                  (row.status.equalsValue(SesoriTodoStatus.cantDo) & row.settledAt.isBiggerOrEqualValue(cantDoSince))),
        ))
        .get();
  }

  Future<int> _count({required Expression<bool> where}) async {
    final count = sesoriTodosTable.id.count();
    final query = selectOnly(sesoriTodosTable)
      ..addColumns([count])
      ..where(where);
    final row = await query.getSingle();
    final value = row.read(count);
    return value ?? 0;
  }

  /// [profileId]'s newest [limit] settled To-dos, most recently settled first.
  Future<List<SesoriTodoDto>> listSettled({
    required String profileId,
    required SettledKey? before,
    required int limit,
  }) {
    final query = select(sesoriTodosTable)
      ..where((row) => row.profileId.equals(profileId) & row.status.equalsValue(SesoriTodoStatus.open).not())
      ..orderBy([(row) => OrderingTerm.desc(row.settledAt), (row) => OrderingTerm.desc(row.id)])
      ..limit(limit);
    if (before case (:final settledAt, :final id)) {
      query.where(
        (row) =>
            row.settledAt.isSmallerThanValue(settledAt) |
            (row.settledAt.equals(settledAt) & row.id.isSmallerThanValue(id)),
      );
    }
    return query.get();
  }

  Future<int> countSettled({required String profileId}) async {
    final count = sesoriTodosTable.id.count();
    final query = selectOnly(sesoriTodosTable)
      ..addColumns([count])
      ..where(
        sesoriTodosTable.profileId.equals(profileId) & sesoriTodosTable.status.equalsValue(SesoriTodoStatus.open).not(),
      );
    final row = await query.getSingle();
    final value = row.read(count);
    return value ?? 0;
  }

  /// [profileId]'s settled To-dos whose orchestrator has not been told,
  /// oldest settlement first. Notifications are never told, so never listed.
  Future<List<SesoriTodoDto>> listUnnotified({required String profileId}) {
    return (select(sesoriTodosTable)
          ..where((row) => row.profileId.equals(profileId) & _unnotified(row: row))
          ..orderBy([(row) => OrderingTerm.asc(row.settledAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  /// The profiles with a settled To-do whose orchestrator has not been told.
  Future<List<String>> listUnnotifiedProfileIds() async {
    final query = selectOnly(sesoriTodosTable, distinct: true)
      ..addColumns([sesoriTodosTable.profileId])
      ..where(_unnotified(row: sesoriTodosTable));
    return [for (final row in await query.get()) ?row.read(sesoriTodosTable.profileId)];
  }

  /// Stamps the To-dos [ids] as told to their orchestrator; a To-do told
  /// before keeps its first stamp.
  Future<void> markNotified({required List<String> ids, required int notifiedAt}) async {
    final statement = update(sesoriTodosTable)..where((row) => row.id.isIn(ids) & row.notifiedAt.isNull());
    await statement.write(SesoriTodosTableCompanion(notifiedAt: Value(notifiedAt)));
  }

  /// How many of [profileId]'s To-dos wait for the user. Issue reports are
  /// left out: they are an agent's bug report for Sesori, not the user's work.
  Future<int> countOpen({required String profileId}) {
    return _count(
      where:
          sesoriTodosTable.profileId.equals(profileId) &
          _waitsForUser(row: sesoriTodosTable) &
          sesoriTodosTable.issueReport.isNull(),
    );
  }

  /// How many of [profileId]'s open To-dos are unread and not snoozed, issue
  /// reports left out as in [countOpen].
  Future<int> countUnread({required String profileId}) {
    return _count(
      where:
          sesoriTodosTable.profileId.equals(profileId) &
          _waitsForUser(row: sesoriTodosTable) &
          sesoriTodosTable.issueReport.isNull() &
          sesoriTodosTable.readAt.isNull() &
          sesoriTodosTable.snoozedUntil.isNull(),
    );
  }

  /// Sets when To-do [id] was read, or null for unread. Returns the updated
  /// row, or null when there is no such To-do.
  Future<SesoriTodoDto?> setReadAt({required String id, required int? readAt}) async {
    final statement = update(sesoriTodosTable)..where((row) => row.id.equals(id));
    final rows = await statement.writeReturning(
      SesoriTodosTableCompanion(readAt: Value(readAt), lastReadAt: Value.absentIfNull(readAt)),
    );
    return rows.firstOrNull;
  }

  /// Snoozes To-do [id] until [snoozedUntil]. Returns the updated row, or
  /// null when there is no such To-do.
  Future<SesoriTodoDto?> setSnoozedUntil({required String id, required int snoozedUntil}) async {
    final statement = update(sesoriTodosTable)..where((row) => row.id.equals(id));
    final rows = await statement.writeReturning(SesoriTodosTableCompanion(snoozedUntil: Value(snoozedUntil)));
    return rows.firstOrNull;
  }

  /// Ends every snooze due at [now] and marks the To-dos among them that wait
  /// for the user unread. Returns those woken rows.
  Future<List<SesoriTodoDto>> wakeSnoozed({required int now}) => transaction(() async {
    final waiting = _waitsForUser(row: sesoriTodosTable);
    // A To-do the user acted on during its snooze only loses it: it is neither unread nor reminded.
    await (update(sesoriTodosTable)..where((row) => row.snoozedUntil.isSmallerOrEqualValue(now) & waiting.not())).write(
      const SesoriTodosTableCompanion(snoozedUntil: Value(null)),
    );
    return await (update(sesoriTodosTable)..where((row) => row.snoozedUntil.isSmallerOrEqualValue(now) & waiting))
        .writeReturning(const SesoriTodosTableCompanion(snoozedUntil: Value(null), readAt: Value(null)));
  });

  /// Moves To-do [id] from open to [status] in one statement, which ends any
  /// refine request on it. Returns the updated row, or null when no open To-do
  /// has that id.
  Future<SesoriTodoDto?> settleOpen({
    required String id,
    required SesoriTodoStatus status,
    required String? note,
    required String? withdrawReason,
    required int settledAt,
    required int? notifiedAt,
  }) async {
    final statement = update(sesoriTodosTable)
      ..where((row) => row.id.equals(id) & row.status.equalsValue(SesoriTodoStatus.open));
    final rows = await statement.writeReturning(
      SesoriTodosTableCompanion(
        status: Value(status),
        note: Value(note),
        withdrawReason: Value(withdrawReason),
        settledAt: Value(settledAt),
        notifiedAt: Value(notifiedAt),
        handedOverAt: const Value(null),
      ),
    );
    return rows.firstOrNull;
  }

  /// Sets the question of the open To-do [id] to [question], asked at
  /// [askedAt], replacing any earlier one and its answer, and numbers it one
  /// past the last. That ends a snooze. Returns the updated row, or null when
  /// no open To-do has that id.
  Future<SesoriTodoDto?> askOpen({required String id, required String question, required int askedAt}) async {
    final statement = update(sesoriTodosTable)
      ..where((row) => row.id.equals(id) & row.status.equalsValue(SesoriTodoStatus.open));
    final rows = await statement.writeReturning(
      SesoriTodosTableCompanion.custom(
        question: Variable(question),
        askedAt: Variable(askedAt),
        questionRevision:
            coalesce([sesoriTodosTable.questionRevision, const Constant<int>(0)]) + const Constant<int>(1),
        questionNotifiedAt: const Constant<int>(null),
        answeredAt: const Constant<int>(null),
        reply: const Constant<String>(null),
        snoozedUntil: const Constant<int>(null),
      ),
    );
    return rows.firstOrNull;
  }

  /// Stamps the To-do [id] updated at [updatedAt] and writes the given fields;
  /// a null one stays as it is. Returns whether it did.
  Future<bool> updateContent({
    required String id,
    required String? title,
    required String? details,
    required String? summary,
    required int updatedAt,
    required int? answeredAt,
    required String? reply,
  }) async {
    final statement = update(sesoriTodosTable)..where((row) => row.id.equals(id));
    final written = await statement.write(
      SesoriTodosTableCompanion(
        title: Value.absentIfNull(title),
        details: Value.absentIfNull(details),
        summary: Value.absentIfNull(summary),
        updatedAt: Value(updatedAt),
        answeredAt: Value.absentIfNull(answeredAt),
        reply: Value.absentIfNull(reply),
        readAt: const Value(null),
      ),
    );
    return written == 1;
  }

  /// Makes the To-do [id], which is handed over, wait for the user again.
  Future<void> reopenHandedOver({required String id}) async {
    final statement = update(sesoriTodosTable)..where((row) => row.id.equals(id) & row.handedOverAt.isNotNull());
    await statement.write(
      const SesoriTodosTableCompanion(
        status: Value(SesoriTodoStatus.open),
        note: Value(null),
        settledAt: Value(null),
        notifiedAt: Value(null),
        handedOverAt: Value(null),
        snoozedUntil: Value(null),
      ),
    );
  }

  /// [profileId]'s open To-dos with a question Sesori has neither heard nor
  /// answered, oldest question first.
  Future<List<SesoriTodoDto>> listUnnotifiedQuestions({required String profileId}) {
    return (select(sesoriTodosTable)
          ..where((row) => row.profileId.equals(profileId) & _unnotifiedQuestion(row: row))
          ..orderBy([(row) => OrderingTerm.asc(row.askedAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  /// The profiles with an open To-do whose question Sesori has not heard.
  Future<List<String>> listUnnotifiedQuestionProfileIds() async {
    final query = selectOnly(sesoriTodosTable, distinct: true)
      ..addColumns([sesoriTodosTable.profileId])
      ..where(_unnotifiedQuestion(row: sesoriTodosTable));
    return [for (final row in await query.get()) ?row.read(sesoriTodosTable.profileId)];
  }

  /// Stamps question [questionRevision] of To-do [id] as told; a newer
  /// question stays unstamped.
  Future<void> markQuestionNotified({
    required String id,
    required int questionRevision,
    required int notifiedAt,
  }) async {
    final statement = update(sesoriTodosTable)
      ..where(
        (row) => row.id.equals(id) & row.questionRevision.equals(questionRevision) & row.questionNotifiedAt.isNull(),
      );
    await statement.write(SesoriTodosTableCompanion(questionNotifiedAt: Value(notifiedAt)));
  }

  static Expression<bool> _waitsForUser({required $SesoriTodosTableTable row}) =>
      row.status.equalsValue(SesoriTodoStatus.open) & row.handedOverAt.isNull();

  static Expression<bool> _unnotifiedQuestion({required $SesoriTodosTableTable row}) =>
      row.status.equalsValue(SesoriTodoStatus.open) &
      row.question.isNotNull() &
      row.answeredAt.isNull() &
      row.questionNotifiedAt.isNull();

  static Expression<bool> _unnotified({required $SesoriTodosTableTable row}) =>
      row.status.equalsValue(SesoriTodoStatus.open).not() & row.notifiedAt.isNull() & row.notification.isNull();

  /// Every To-do handed over and not settled by its owner yet, in [profileId]
  /// or, when it is null, in every profile.
  Future<List<SesoriTodoDto>> listHandedOver({required String? profileId}) =>
      (select(sesoriTodosTable)..where(
            (row) => switch (profileId) {
              final profileId? => row.handedOverAt.isNotNull() & row.profileId.equals(profileId),
              null => row.handedOverAt.isNotNull(),
            },
          ))
          .get();

  /// The ids of the open To-dos with an unanswered question that no one was
  /// handed: the user asked before a question handed the To-do over.
  Future<List<String>> listAskedNotHandedOver() async {
    final rows =
        await (select(sesoriTodosTable)..where(
              (row) =>
                  _waitsForUser(row: row) &
                  row.question.isNotNull() &
                  row.answeredAt.isNull() &
                  row.issueReport.isNull() &
                  row.notification.isNull() &
                  row.approval.isNull(),
            ))
            .get();
    return [for (final row in rows) row.id];
  }

  Future<void> setHandedOver({required String id, required int handedOverAt}) async {
    final statement = update(sesoriTodosTable)..where((row) => row.id.equals(id));
    await statement.write(SesoriTodosTableCompanion(handedOverAt: Value(handedOverAt)));
  }

  /// Stores [result] on the To-do [id] while it is handed over, which ends
  /// that, and moves it to the newest of the settled ones, at [settledAt]. One
  /// the user only sent back to refine is withdrawn for [result].
  Future<void> settleHandedOver({required String id, required String result, required int settledAt}) =>
      transaction(() async {
        await (update(sesoriTodosTable)..where(
              (row) => row.id.equals(id) & row.handedOverAt.isNotNull() & row.status.equalsValue(SesoriTodoStatus.open),
            ))
            .write(
              SesoriTodosTableCompanion(
                status: const Value(SesoriTodoStatus.withdrawn),
                withdrawReason: Value(result),
                settledAt: Value(settledAt),
                notifiedAt: Value(settledAt),
              ),
            );
        await (update(sesoriTodosTable)..where((row) => row.id.equals(id) & row.handedOverAt.isNotNull())).write(
          SesoriTodosTableCompanion(
            handedOverAt: const Value(null),
            result: Value(result),
            settledAt: Value(settledAt),
          ),
        );
      });
}
