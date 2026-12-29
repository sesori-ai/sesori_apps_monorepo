import "package:drift/drift.dart";

import "../database.dart";
import "../tables/sesori_tool_records_table.dart";
import "../tables/sesori_tool_session_records_table.dart";

part "sesori_tool_record_dao.g.dart";

@DriftAccessor(tables: [SesoriToolSessionRecordsTable, SesoriToolRecordsTable])
class SesoriToolRecordDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$SesoriToolRecordDaoMixin {
  this : super(database);

  Future<SesoriToolSessionRecordDto?> getSessionRecord({
    required String groupId,
    required String sessionId,
    required String recordKey,
  }) {
    return (select(sesoriToolSessionRecordsTable)..where(
          (row) => row.groupId.equals(groupId) & row.sessionId.equals(sessionId) & row.recordKey.equals(recordKey),
        ))
        .getSingleOrNull();
  }

  /// The [groupId] record keyed [recordKey] in whichever session holds it,
  /// for keys unique across sessions.
  Future<SesoriToolSessionRecordDto?> findSessionRecordByKey({required String groupId, required String recordKey}) {
    return (select(sesoriToolSessionRecordsTable)
          ..where((row) => row.groupId.equals(groupId) & row.recordKey.equals(recordKey))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> upsertSessionRecord({required SesoriToolSessionRecordDto row}) async {
    await into(sesoriToolSessionRecordsTable).insertOnConflictUpdate(row);
  }

  /// True when the record existed.
  Future<bool> deleteSessionRecord({
    required String groupId,
    required String sessionId,
    required String recordKey,
  }) async {
    final statement = delete(sesoriToolSessionRecordsTable)
      ..where((row) => row.groupId.equals(groupId) & row.sessionId.equals(sessionId) & row.recordKey.equals(recordKey));
    return await statement.go() > 0;
  }

  /// Deletes every [groupId] record of [sessionId].
  Future<void> deleteSessionRecords({required String groupId, required String sessionId}) async {
    final statement = delete(sesoriToolSessionRecordsTable)
      ..where((row) => row.groupId.equals(groupId) & row.sessionId.equals(sessionId));
    await statement.go();
  }

  /// Puts the [groupId] record keyed [recordKey] into group [to] and returns
  /// it, in whichever session holds it when [sessionId] is null. Null when
  /// there is none.
  Future<SesoriToolSessionRecordDto?> regroupSessionRecord({
    required String groupId,
    required String? sessionId,
    required String recordKey,
    required String to,
  }) async {
    final statement = update(sesoriToolSessionRecordsTable)
      ..where((row) => row.groupId.equals(groupId) & row.recordKey.equals(recordKey));
    if (sessionId != null) statement.where((row) => row.sessionId.equals(sessionId));
    final rows = await statement.writeReturning(SesoriToolSessionRecordsTableCompanion(groupId: Value(to)));
    return rows.firstOrNull;
  }

  /// Deletes the [groupId] record keyed [recordKey], in whichever session
  /// holds it.
  Future<void> deleteSessionRecordByKey({required String groupId, required String recordKey}) async {
    final statement = delete(sesoriToolSessionRecordsTable)
      ..where((row) => row.groupId.equals(groupId) & row.recordKey.equals(recordKey));
    await statement.go();
  }

  Future<List<SesoriToolSessionRecordDto>> listRecordsOfSession({required String groupId, required String sessionId}) {
    return (select(sesoriToolSessionRecordsTable)
          ..where((row) => row.groupId.equals(groupId) & row.sessionId.equals(sessionId))
          ..orderBy([(row) => OrderingTerm.asc(row.recordKey)]))
        .get();
  }

  /// Whether a [groupId] record of any of [sessionIds] has a non-null value
  /// at [jsonPath] of its JSON, in one query that decodes nothing in Dart.
  Future<bool> anySessionRecordHasValueAt({
    required String groupId,
    required List<String> sessionIds,
    required String jsonPath,
  }) async {
    if (sessionIds.isEmpty) return false;
    final row =
        await (select(sesoriToolSessionRecordsTable)
              ..where(
                (row) =>
                    row.groupId.equals(groupId) &
                    row.sessionId.isIn(sessionIds) &
                    FunctionCallExpression<String>("json_extract", [
                      row.valueJson,
                      Variable.withString(jsonPath),
                    ]).isNotNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  /// [groupId]'s records of every session with a non-null value at
  /// [jsonPath] of their JSON.
  Future<List<SesoriToolSessionRecordDto>> listSessionRecordsWithValueAt({
    required String groupId,
    required String jsonPath,
  }) {
    return (select(sesoriToolSessionRecordsTable)..where(
          (row) =>
              row.groupId.equals(groupId) &
              FunctionCallExpression<String>("json_extract", [
                row.valueJson,
                Variable.withString(jsonPath),
              ]).isNotNull(),
        ))
        .get();
  }

  /// [groupId]'s records of every session.
  Future<List<SesoriToolSessionRecordDto>> listSessionRecords({required String groupId}) {
    return (select(sesoriToolSessionRecordsTable)
          ..where((row) => row.groupId.equals(groupId))
          ..orderBy([(row) => OrderingTerm.asc(row.sessionId), (row) => OrderingTerm.asc(row.recordKey)]))
        .get();
  }

  Future<SesoriToolRecordDto?> getRecord({required String groupId, required String recordKey}) {
    return (select(
      sesoriToolRecordsTable,
    )..where((row) => row.groupId.equals(groupId) & row.recordKey.equals(recordKey))).getSingleOrNull();
  }

  Future<void> upsertRecord({required SesoriToolRecordDto row}) async {
    await into(sesoriToolRecordsTable).insertOnConflictUpdate(row);
  }

  /// True when the record existed.
  Future<bool> deleteRecord({required String groupId, required String recordKey}) async {
    final statement = delete(sesoriToolRecordsTable)
      ..where((row) => row.groupId.equals(groupId) & row.recordKey.equals(recordKey));
    return await statement.go() > 0;
  }

  Future<List<SesoriToolRecordDto>> listRecords({required String groupId}) {
    return (select(sesoriToolRecordsTable)
          ..where((row) => row.groupId.equals(groupId))
          ..orderBy([(row) => OrderingTerm.asc(row.recordKey)]))
        .get();
  }
}
