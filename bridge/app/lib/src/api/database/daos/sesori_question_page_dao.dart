import "package:drift/drift.dart";
import "package:sesori_shared/sesori_shared.dart" show PendingPage;

import "../database.dart";
import "../tables/sesori_question_pages_table.dart";
import "settled_key.dart";

part "sesori_question_page_dao.g.dart";

@DriftAccessor(tables: [SesoriQuestionPagesTable])
class SesoriQuestionPageDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$SesoriQuestionPageDaoMixin {
  this : super(database);

  Future<void> insertPage({required SesoriQuestionPageDto row}) async {
    await into(sesoriQuestionPagesTable).insert(row);
  }

  Future<SesoriQuestionPageDto?> getPage({required String id}) {
    return (select(sesoriQuestionPagesTable)..where((row) => row.id.equals(id))).getSingleOrNull();
  }

  /// [profileId]'s pending pages, oldest first.
  Future<List<SesoriQuestionPageDto>> listPending({required String profileId}) {
    return (select(sesoriQuestionPagesTable)
          ..where(
            (row) => row.profileId.equals(profileId) & row.status.equalsValue(SesoriQuestionPageStatus.pending),
          )
          ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  /// [profileId]'s newest [limit] settled pages, or all of them when [limit]
  /// is null, most recently settled first.
  Future<List<SesoriQuestionPageDto>> listSettled({
    required String profileId,
    required SettledKey? before,
    required int? limit,
  }) {
    final query = select(sesoriQuestionPagesTable)
      ..where((row) => row.profileId.equals(profileId) & row.status.equalsValue(SesoriQuestionPageStatus.pending).not())
      ..orderBy([(row) => OrderingTerm.desc(row.settledAt), (row) => OrderingTerm.desc(row.id)]);
    if (before case (:final settledAt, :final id)) {
      query.where(
        (row) =>
            row.settledAt.isSmallerThanValue(settledAt) |
            (row.settledAt.equals(settledAt) & row.id.isSmallerThanValue(id)),
      );
    }
    if (limit != null) query.limit(limit);
    return query.get();
  }

  /// [profileId]'s pages the user acted on whose orchestrator has not been
  /// told, oldest settled first.
  Future<List<SesoriQuestionPageDto>> listUnnotified({required String profileId}) {
    return (select(sesoriQuestionPagesTable)
          ..where((row) => row.profileId.equals(profileId) & _unnotified(row: row))
          ..orderBy([(row) => OrderingTerm.asc(row.settledAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  /// The profiles with a page the user acted on whose orchestrator has not
  /// been told.
  Future<List<String>> listUnnotifiedProfileIds() async {
    final query = selectOnly(sesoriQuestionPagesTable, distinct: true)
      ..addColumns([sesoriQuestionPagesTable.profileId])
      ..where(_unnotified(row: sesoriQuestionPagesTable));
    return [for (final row in await query.get()) ?row.read(sesoriQuestionPagesTable.profileId)];
  }

  /// Stamps the pages [ids] as told to their orchestrator, those that are
  /// still pending, or with [pending] false those that settled; a page told
  /// before keeps its first stamp. Returns how many it stamped.
  Future<int> markNotified({required List<String> ids, required bool pending, required int notifiedAt}) async {
    final statement = update(sesoriQuestionPagesTable)
      ..where((row) {
        final isPending = row.status.equalsValue(SesoriQuestionPageStatus.pending);
        return row.id.isIn(ids) & row.notifiedAt.isNull() & (pending ? isPending : isPending.not());
      });
    return await statement.write(SesoriQuestionPagesTableCompanion(notifiedAt: Value(notifiedAt)));
  }

  Future<int> countSettled({required String profileId}) async {
    final count = sesoriQuestionPagesTable.id.count();
    final query = selectOnly(sesoriQuestionPagesTable)
      ..addColumns([count])
      ..where(
        sesoriQuestionPagesTable.profileId.equals(profileId) &
            sesoriQuestionPagesTable.status.equalsValue(SesoriQuestionPageStatus.pending).not(),
      );
    final row = await query.getSingle();
    final value = row.read(count);
    return value ?? 0;
  }

  Future<int> countPending({required String profileId}) async {
    final count = sesoriQuestionPagesTable.id.count();
    final query = selectOnly(sesoriQuestionPagesTable)
      ..addColumns([count])
      ..where(
        sesoriQuestionPagesTable.profileId.equals(profileId) & _waitsForUser(row: sesoriQuestionPagesTable),
      );
    final row = await query.getSingle();
    final value = row.read(count);
    return value ?? 0;
  }

  /// How many of [profileId]'s pending pages are unread and not snoozed.
  Future<int> countUnread({required String profileId}) async {
    final count = sesoriQuestionPagesTable.id.count();
    final query = selectOnly(sesoriQuestionPagesTable)
      ..addColumns([count])
      ..where(
        sesoriQuestionPagesTable.profileId.equals(profileId) &
            _waitsForUser(row: sesoriQuestionPagesTable) &
            sesoriQuestionPagesTable.readAt.isNull() &
            sesoriQuestionPagesTable.snoozedUntil.isNull(),
      );
    final row = await query.getSingle();
    final value = row.read(count);
    return value ?? 0;
  }

  /// Sets when page [id] was read, or null for unread. Returns the updated
  /// row, or null when there is no such page.
  Future<SesoriQuestionPageDto?> setReadAt({required String id, required int? readAt}) async {
    final statement = update(sesoriQuestionPagesTable)..where((row) => row.id.equals(id));
    final rows = await statement.writeReturning(
      SesoriQuestionPagesTableCompanion(readAt: Value(readAt), lastReadAt: Value.absentIfNull(readAt)),
    );
    return rows.firstOrNull;
  }

  /// Snoozes page [id] until [snoozedUntil]. Returns the updated row, or null
  /// when there is no such page.
  Future<SesoriQuestionPageDto?> setSnoozedUntil({required String id, required int snoozedUntil}) async {
    final statement = update(sesoriQuestionPagesTable)..where((row) => row.id.equals(id));
    final rows = await statement.writeReturning(SesoriQuestionPagesTableCompanion(snoozedUntil: Value(snoozedUntil)));
    return rows.firstOrNull;
  }

  /// Ends every snooze due at [now] and marks the pages among them that
  /// wait for the user unread, returned at [now]. Returns those woken rows.
  Future<List<SesoriQuestionPageDto>> wakeSnoozed({required int now}) => transaction(() async {
    final waiting = _waitsForUser(row: sesoriQuestionPagesTable);
    // A page the user acted on during its snooze only loses it: it is neither unread nor reminded.
    await (update(sesoriQuestionPagesTable)
          ..where((row) => row.snoozedUntil.isSmallerOrEqualValue(now) & waiting.not()))
        .write(const SesoriQuestionPagesTableCompanion(snoozedUntil: Value(null)));
    return await (update(
      sesoriQuestionPagesTable,
    )..where((row) => row.snoozedUntil.isSmallerOrEqualValue(now) & waiting)).writeReturning(
      SesoriQuestionPagesTableCompanion(
        snoozedUntil: const Value(null),
        readAt: const Value(null),
        returnedAt: Value(now),
        announcedAt: Value(now),
      ),
    );
  });

  /// Replaces the content of page [id] while it is pending, unopened and
  /// still at [revision], and moves it to the next revision. Returns whether
  /// it did.
  Future<bool> replaceUnopenedPage({required String id, required int revision, required PendingPage page}) async {
    final statement = update(sesoriQuestionPagesTable)
      ..where(
        (row) => row.id.equals(id) & _waitsForUser(row: row) & row.openedAt.isNull() & row.revision.equals(revision),
      );
    final written = await statement.write(
      SesoriQuestionPagesTableCompanion(
        pageJson: Value(page),
        revision: Value(revision + 1),
        readAt: const Value(null),
      ),
    );
    return written == 1;
  }

  /// Stamps when page [id] was first opened; later opens keep the first.
  Future<void> markOpened({required String id, required int openedAt}) async {
    final statement = update(sesoriQuestionPagesTable)..where((row) => row.id.equals(id) & row.openedAt.isNull());
    await statement.write(SesoriQuestionPagesTableCompanion(openedAt: Value(openedAt)));
  }

  /// Replaces the content of page [id], opened or not, while it is still at
  /// [revision], with [result] as the line on what changed; stamps [updatedAt]
  /// and moves it to the next revision. Returns whether it did.
  Future<bool> replacePage({
    required String id,
    required int revision,
    required PendingPage page,
    required String? result,
    required int updatedAt,
  }) async {
    final statement = update(sesoriQuestionPagesTable)
      ..where(
        (row) => row.id.equals(id) & row.revision.equals(revision),
      );
    final written = await statement.write(
      SesoriQuestionPagesTableCompanion(
        pageJson: Value(page),
        result: Value(result),
        updatedAt: Value(updatedAt),
        revision: Value(revision + 1),
        readAt: const Value(null),
      ),
    );
    return written == 1;
  }

  /// Makes the page [id], which is handed over, wait for the user again, with
  /// its answers so far in [sentParts], announced at [announcedAt].
  Future<void> reopenHandedOver({required String id, required String? sentParts, required int announcedAt}) async {
    final statement = update(sesoriQuestionPagesTable)
      ..where((row) => row.id.equals(id) & row.handedOverAt.isNotNull());
    await statement.write(
      SesoriQuestionPagesTableCompanion(
        status: const Value(SesoriQuestionPageStatus.pending),
        outcomeJson: const Value(null),
        settledAt: const Value(null),
        notifiedAt: const Value(null),
        handedOverAt: const Value(null),
        snoozedUntil: const Value(null),
        sentParts: Value(sentParts),
        refineNote: const Value(null),
        announcedAt: Value(announcedAt),
      ),
    );
  }

  /// Stores what the user sent on page [id] without ending it, only while it
  /// waits for them and its content is still at [revision]. Returns the
  /// updated row, or null when it did not.
  Future<SesoriQuestionPageDto?> storeSentAt({
    required String id,
    required int revision,
    required String? sentParts,
    required String? refineNote,
  }) async {
    final statement = update(sesoriQuestionPagesTable)
      ..where((row) => row.id.equals(id) & _waitsForUser(row: row) & row.revision.equals(revision));
    final rows = await statement.writeReturning(
      SesoriQuestionPagesTableCompanion(
        sentParts: Value(sentParts),
        refineNote: Value(refineNote),
        result: const Value(null),
        snoozedUntil: const Value(null),
      ),
    );
    return rows.firstOrNull;
  }

  /// Moves page [id] from pending to answered in one statement, only while
  /// its content is still at [revision]. Returns the updated row, or null
  /// when it did not.
  Future<SesoriQuestionPageDto?> answerPendingAt({
    required String id,
    required int revision,
    required String outcomeJson,
    required int settledAt,
  }) => _settlePendingWhere(
    id: id,
    status: SesoriQuestionPageStatus.answered,
    outcomeJson: outcomeJson,
    settledAt: settledAt,
    notifiedAt: null,
    result: null,
    atRevision: (row) => row.revision.equals(revision),
  );

  /// Moves page [id] from pending to [status] in one statement, whatever its
  /// content. Returns the updated row, or null when no pending page has
  /// that id.
  Future<SesoriQuestionPageDto?> settlePending({
    required String id,
    required SesoriQuestionPageStatus status,
    required String outcomeJson,
    required int settledAt,
    required int? notifiedAt,
    required String? result,
  }) => _settlePendingWhere(
    id: id,
    status: status,
    outcomeJson: outcomeJson,
    settledAt: settledAt,
    notifiedAt: notifiedAt,
    result: result,
    atRevision: (row) => const Constant(true),
  );

  Future<SesoriQuestionPageDto?> _settlePendingWhere({
    required String id,
    required SesoriQuestionPageStatus status,
    required String outcomeJson,
    required int settledAt,
    required int? notifiedAt,
    required String? result,
    required Expression<bool> Function($SesoriQuestionPagesTableTable row) atRevision,
  }) async {
    final statement = update(sesoriQuestionPagesTable)
      ..where(
        (row) => row.id.equals(id) & row.status.equalsValue(SesoriQuestionPageStatus.pending) & atRevision(row),
      );
    final rows = await statement.writeReturning(
      SesoriQuestionPagesTableCompanion(
        status: Value(status),
        outcomeJson: Value(outcomeJson),
        settledAt: Value(settledAt),
        notifiedAt: Value(notifiedAt),
        result: Value(result),
      ),
    );
    return rows.firstOrNull;
  }

  static Expression<bool> _waitsForUser({required $SesoriQuestionPagesTableTable row}) =>
      row.status.equalsValue(SesoriQuestionPageStatus.pending) & row.handedOverAt.isNull();

  static Expression<bool> _unnotified({required $SesoriQuestionPagesTableTable row}) =>
      _waitsForUser(row: row).not() & row.notifiedAt.isNull();

  /// Every page handed over and not settled by its owner yet, in [profileId]
  /// or, when it is null, in every profile.
  Future<List<SesoriQuestionPageDto>> listHandedOver({required String? profileId}) =>
      (select(sesoriQuestionPagesTable)..where(
            (row) => switch (profileId) {
              final profileId? => row.handedOverAt.isNotNull() & row.profileId.equals(profileId),
              null => row.handedOverAt.isNotNull(),
            },
          ))
          .get();

  /// Returns the updated row, or null when there is no such page.
  Future<SesoriQuestionPageDto?> setHandedOver({required String id, required int handedOverAt}) async {
    final statement = update(sesoriQuestionPagesTable)..where((row) => row.id.equals(id));
    final rows = await statement.writeReturning(SesoriQuestionPagesTableCompanion(handedOverAt: Value(handedOverAt)));
    return rows.firstOrNull;
  }

  /// Stores [result] on the page [id] while it is handed over, which ends
  /// that, and moves it to the newest of the settled ones, at [settledAt].
  Future<void> settleHandedOver({required String id, required String result, required int settledAt}) async {
    final statement = update(sesoriQuestionPagesTable)
      ..where((row) => row.id.equals(id) & row.handedOverAt.isNotNull());
    await statement.write(
      SesoriQuestionPagesTableCompanion(
        handedOverAt: const Value(null),
        result: Value(result),
        settledAt: Value(settledAt),
      ),
    );
  }
}
