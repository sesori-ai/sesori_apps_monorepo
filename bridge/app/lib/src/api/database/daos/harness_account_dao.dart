import "package:drift/drift.dart";

import "../database.dart";
import "../tables/harness_accounts_table.dart";
import "../tables/session_table.dart";

part "harness_account_dao.g.dart";

@DriftAccessor(tables: [HarnessAccountsTable, SessionTable])
class HarnessAccountDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$HarnessAccountDaoMixin {
  this : super(database);

  Future<void> insertAccount({required HarnessAccountDto account}) async {
    await into(harnessAccountsTable).insert(account);
  }

  Future<List<String>> getLabels({required String pluginId}) {
    final query = selectOnly(harnessAccountsTable)
      ..addColumns([harnessAccountsTable.label])
      ..where(harnessAccountsTable.pluginId.equals(pluginId));
    return query.map((row) => row.read(harnessAccountsTable.label) ?? "").get();
  }

  Future<HarnessAccountDto?> getAccount({required String id}) {
    return (select(harnessAccountsTable)..where((table) => table.id.equals(id))).getSingleOrNull();
  }

  /// Every account, oldest first, again after each change.
  Stream<List<HarnessAccountDto>> watchAccounts() {
    return (select(harnessAccountsTable)..orderBy([
          (table) => OrderingTerm.asc(table.createdAt),
          (table) => OrderingTerm.asc(table.id),
        ]))
        .watch();
  }

  /// How many sessions that are not archived run on the account [accountId].
  Future<int> countUnarchivedSessions({required String accountId}) {
    final count = sessionTable.sessionId.count();
    final query = selectOnly(sessionTable)
      ..addColumns([count])
      ..where(sessionTable.accountId.equals(accountId) & sessionTable.archivedAt.isNull());
    return query.map((row) => row.read(count) ?? 0).getSingle();
  }

  /// Every session on the account [accountId], archived ones too.
  Future<List<String>> getSessionIds({required String accountId}) {
    final query = select(sessionTable)..where((table) => table.accountId.equals(accountId));
    return query.map((row) => row.sessionId).get();
  }

  /// Deletes [id]'s row; its foreign keys return the sessions, new-session
  /// defaults and Sesori orchestrators on it to the computer's login.
  Future<void> deleteAccount({required String id}) async {
    await (delete(harnessAccountsTable)..where((table) => table.id.equals(id))).go();
  }

  Future<void> updateLabel({required String id, required String label}) async {
    await (update(harnessAccountsTable)..where((table) => table.id.equals(id))).write(
      HarnessAccountsTableCompanion(label: Value(label)),
    );
  }
}
