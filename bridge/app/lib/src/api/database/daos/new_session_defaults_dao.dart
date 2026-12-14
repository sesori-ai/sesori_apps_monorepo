import "package:drift/drift.dart";

import "../database.dart";
import "../tables/new_session_defaults_table.dart";

part "new_session_defaults_dao.g.dart";

@DriftAccessor(tables: [NewSessionDefaultsTable])
class NewSessionDefaultsDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$NewSessionDefaultsDaoMixin {
  this : super(database);

  Future<NewSessionDefaultsTableData?> getRow({required String pluginId}) {
    return (select(newSessionDefaultsTable)..where((table) => table.pluginId.equals(pluginId))).getSingleOrNull();
  }

  /// Writes [row]. Its account falls back to the computer's login (null) when
  /// that account was removed before this write.
  Future<void> writeRow({required NewSessionDefaultsTableData row}) {
    return transaction(() async {
      final accountId = row.accountId;
      final accounts = attachedDatabase.harnessAccountsTable;
      final existingAccountId = accountId == null
          ? null
          : (await (select(accounts)..where((t) => t.id.equals(accountId))).getSingleOrNull())?.id;
      final written = row.copyWith(accountId: Value(existingAccountId));
      await into(newSessionDefaultsTable).insert(
        written,
        onConflict: DoUpdate(
          (_) => NewSessionDefaultsTableCompanion(
            agent: Value(written.agent),
            agentModel: Value(written.agentModel),
            fastMode: Value(written.fastMode),
            accountId: Value(written.accountId),
          ),
          target: [newSessionDefaultsTable.pluginId],
        ),
      );
    });
  }
}
