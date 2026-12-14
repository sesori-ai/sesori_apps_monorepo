import "package:drift/drift.dart";

import "../database.dart";
import "../tables/harness_accounts_table.dart";

part "harness_account_dao.g.dart";

@DriftAccessor(tables: [HarnessAccountsTable])
class HarnessAccountDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$HarnessAccountDaoMixin {
  this : super(database);

  Future<void> insertAccount({required HarnessAccountDto account}) async {
    await into(harnessAccountsTable).insert(account);
  }

  Future<int> countAccounts({required String pluginId}) {
    final count = harnessAccountsTable.id.count();
    final query = selectOnly(harnessAccountsTable)
      ..addColumns([count])
      ..where(harnessAccountsTable.pluginId.equals(pluginId));
    return query.map((row) => row.read(count) ?? 0).getSingle();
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

  /// Deletes [id]'s row; its foreign keys return the sessions and new-session
  /// defaults on it to the computer's login.
  Future<void> deleteAccount({required String id}) async {
    await (delete(harnessAccountsTable)..where((table) => table.id.equals(id))).go();
  }
}
