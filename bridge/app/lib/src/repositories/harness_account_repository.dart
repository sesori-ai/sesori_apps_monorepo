import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/database/daos/harness_account_dao.dart";
import "../api/database/database.dart";

/// The accounts added for each harness beside the computer's own login. Only
/// their names live here; each sign-in secret stays with its plugin.
class HarnessAccountRepository({required final HarnessAccountDao _dao}) {
  static final RegExp _defaultLabel = RegExp(r"^Account (\d{1,9})$");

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

  /// The next free "Account N" name of [pluginId]: one past the highest N in
  /// use, so a removal never brings a name back.
  Future<String> nextDefaultLabel({required String pluginId}) async {
    var highest = 0;
    for (final label in await _dao.getLabels(pluginId: pluginId)) {
      final number = int.tryParse(_defaultLabel.firstMatch(label)?.group(1) ?? "");
      if (number != null && number > highest) highest = number;
    }
    return "Account ${highest + 1}";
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
