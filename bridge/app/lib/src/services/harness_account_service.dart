import "package:sesori_shared/sesori_shared.dart";

import "../repositories/harness_account_repository.dart";
import "harness_account_not_found_exception.dart";

/// Owns the accounts added for a harness beside the computer's own login: a
/// session may run only on an account of its own harness, and removing an
/// account returns everything on it to the computer's login.
class HarnessAccountService({required final HarnessAccountRepository _repository}) {
  /// The added accounts of each harness, oldest first, again after each change.
  Stream<Map<String, List<HarnessAccountSummary>>> watchAccountsByPluginId() => _repository.watchAccountsByPluginId();

  /// Throws [HarnessAccountNotFoundException] unless [accountId] is an account
  /// added for [pluginId].
  Future<void> requireAccount({required String pluginId, required String accountId}) async {
    if (await _repository.exists(pluginId: pluginId, accountId: accountId)) return;
    throw HarnessAccountNotFoundException(pluginId: pluginId, accountId: accountId);
  }

  /// Removes [accountId] from [pluginId]. Its sessions and the harness's
  /// remembered pick fall back to the computer's own login on their next turn.
  Future<void> removeAccount({required String pluginId, required String accountId}) async {
    await requireAccount(pluginId: pluginId, accountId: accountId);
    await _repository.delete(accountId: accountId);
  }
}
