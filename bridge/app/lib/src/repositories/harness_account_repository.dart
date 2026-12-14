import "package:sesori_shared/sesori_shared.dart";

import "../api/database/daos/harness_account_dao.dart";

/// The accounts added for each harness beside the computer's own login. Only
/// their names live here; each sign-in secret stays with its plugin.
class HarnessAccountRepository({required final HarnessAccountDao _dao}) {
  /// The added accounts of each harness, oldest first, again after each
  /// change. A harness with none has no entry.
  Stream<Map<String, List<HarnessAccountSummary>>> watchAccountsByPluginId() {
    return _dao.watchAccounts().map((rows) {
      final accountsByPluginId = <String, List<HarnessAccountSummary>>{};
      for (final row in rows) {
        accountsByPluginId.putIfAbsent(row.pluginId, () => []).add(HarnessAccountSummary(id: row.id, label: row.label));
      }
      return accountsByPluginId;
    });
  }

  /// Whether [accountId] is an account added for [pluginId].
  Future<bool> exists({required String pluginId, required String accountId}) async {
    final row = await _dao.getAccount(id: accountId);
    return row?.pluginId == pluginId;
  }

  /// Deletes [accountId]. The sessions and new-session defaults on it return
  /// to the computer's own login.
  Future<void> delete({required String accountId}) async {
    await _dao.deleteAccount(id: accountId);
  }
}
