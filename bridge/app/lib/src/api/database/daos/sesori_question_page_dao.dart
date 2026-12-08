import "package:drift/drift.dart";
import "package:sesori_shared/sesori_shared.dart" show PendingPage;

import "../database.dart";
import "../tables/sesori_question_pages_table.dart";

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

  /// [profileId]'s newest [limit] settled pages, most recently settled first.
  Future<List<SesoriQuestionPageDto>> listSettled({required String profileId, required int limit}) {
    return (select(sesoriQuestionPagesTable)
          ..where(
            (row) => row.profileId.equals(profileId) & row.status.equalsValue(SesoriQuestionPageStatus.pending).not(),
          )
          ..orderBy([(row) => OrderingTerm.desc(row.settledAt), (row) => OrderingTerm.desc(row.id)])
          ..limit(limit))
        .get();
  }

  Future<int> countPending({required String profileId}) async {
    final count = sesoriQuestionPagesTable.id.count();
    final query = selectOnly(sesoriQuestionPagesTable)
      ..addColumns([count])
      ..where(
        sesoriQuestionPagesTable.profileId.equals(profileId) &
            sesoriQuestionPagesTable.status.equalsValue(SesoriQuestionPageStatus.pending),
      );
    final row = await query.getSingle();
    final value = row.read(count);
    return value ?? 0;
  }

  /// Replaces the content of page [id] while it is pending and unopened.
  /// Returns whether it did.
  Future<bool> replaceUnopenedPage({required String id, required PendingPage page}) async {
    final statement = update(sesoriQuestionPagesTable)
      ..where(
        (row) => row.id.equals(id) & row.status.equalsValue(SesoriQuestionPageStatus.pending) & row.openedAt.isNull(),
      );
    return await statement.write(SesoriQuestionPagesTableCompanion(pageJson: Value(page))) == 1;
  }

  /// Stamps when page [id] was first opened; later opens keep the first.
  Future<void> markOpened({required String id, required int openedAt}) async {
    final statement = update(sesoriQuestionPagesTable)..where((row) => row.id.equals(id) & row.openedAt.isNull());
    await statement.write(SesoriQuestionPagesTableCompanion(openedAt: Value(openedAt)));
  }

  /// Moves page [id] from pending to answered in one statement. Returns the
  /// updated row, or null when no pending page has that id.
  Future<SesoriQuestionPageDto?> answerPending({
    required String id,
    required String outcomeJson,
    required int settledAt,
  }) async {
    final statement = update(sesoriQuestionPagesTable)
      ..where((row) => row.id.equals(id) & row.status.equalsValue(SesoriQuestionPageStatus.pending));
    final rows = await statement.writeReturning(
      SesoriQuestionPagesTableCompanion(
        status: const Value(SesoriQuestionPageStatus.answered),
        outcomeJson: Value(outcomeJson),
        settledAt: Value(settledAt),
      ),
    );
    return rows.firstOrNull;
  }
}
