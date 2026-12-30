import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/database/daos/harness_account_dao.dart";
import "../api/database/database.dart";

/// The accounts added for each harness beside the computer's own login. Only
/// their names live here; each sign-in secret stays with its plugin.
class HarnessAccountRepository({required final HarnessAccountDao _dao}) {
  /// The added accounts of each harness, oldest first, again after each
  /// change. A harness with none has no entry.
  Stream<Map<String, List<HarnessAccountSummary>>> watchAccountsByPluginId() {
    return _dao.watchAccounts().map((rows) {
      final accountsByPluginId = <String, List<HarnessAccountSummary>>{};
      for (final row in rows) {
        accountsByPluginId
            .putIfAbsent(row.pluginId, () => [])
            .add(HarnessAccountSummary(id: row.id, label: row.label, email: null));
      }
      return accountsByPluginId;
    });
  }

  /// The added accounts of [pluginId], oldest first, read once.
  Future<List<HarnessAccountSummary>> accountsOf({required String pluginId}) async {
    return (await watchAccountsByPluginId().first)[pluginId] ?? const [];
  }

  /// Adds [accountId] to [pluginId] as the newest account.
  Future<void> add({required String accountId, required String pluginId, required String label}) async {
    await _dao.insertAccount(
      account: HarnessAccountDto(
        id: accountId,
        pluginId: pluginId,
        label: label,
        createdAt: clock.now().millisecondsSinceEpoch,
      ),
    );
  }

  /// The names of [pluginId]'s added accounts.
  Future<List<String>> labels({required String pluginId}) => _dao.getLabels(pluginId: pluginId);

  /// Whether [accountId] is an account added for [pluginId].
  Future<bool> exists({required String pluginId, required String accountId}) async {
    final row = await _dao.getAccount(id: accountId);
    return row?.pluginId == pluginId;
  }

  /// How many sessions that are not archived run on [accountId].
  Future<int> countUnarchivedSessions({required String accountId}) =>
      _dao.countUnarchivedSessions(accountId: accountId);

  /// Every session on [accountId], archived ones too.
  Future<List<String>> sessionIds({required String accountId}) => _dao.getSessionIds(accountId: accountId);

  /// Deletes [accountId]. The sessions, new-session defaults and Sesori
  /// orchestrators on it return to the computer's own login.
  Future<void> delete({required String accountId}) async {
    await _dao.deleteAccount(id: accountId);
  }

  /// Names [accountId] [label].
  Future<void> rename({required String accountId, required String label}) =>
      _dao.updateLabel(id: accountId, label: label);
}
