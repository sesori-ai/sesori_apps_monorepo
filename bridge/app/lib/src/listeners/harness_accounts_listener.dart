import "dart:async";

import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../services/harness_account_service.dart";
import "../services/plugin_lifecycle_service.dart";

/// Keeps each harness's added accounts, and the emails their logins and the
/// computer's login keep on this computer, in the plugin management snapshot.
/// The emails are read again whenever the accounts or the ready harnesses
/// change and whenever a sign-in completes, so a login that changed shows its
/// new email.
class HarnessAccountsListener({
  required final HarnessAccountService _harnessAccountService,
  required final PluginLifecycleService _pluginLifecycleService,
}) {
  StreamSubscription<void>? _subscription;
  bool _disposed = false;

  void start() {
    if (_subscription != null || _disposed) return;
    _subscription =
        Rx.combineLatest3(
              _harnessAccountService.watchAccountsByPluginId(),
              _pluginLifecycleService.readyPluginIds,
              _pluginLifecycleService.authenticationProgress
                  .where((update) => update.progress is PluginAuthenticationCompletedProgress)
                  .map((_) => null)
                  .startWith(null),
              (accounts, readyPluginIds, _) => (accounts: accounts, readyPluginIds: readyPluginIds),
            )
            .asyncMap((state) => _replace(accountsByPluginId: state.accounts, readyPluginIds: state.readyPluginIds))
            .listen(null);
  }

  Future<void> _replace({
    required Map<String, List<HarnessAccountSummary>> accountsByPluginId,
    required List<String> readyPluginIds,
  }) async {
    final withEmails = {
      for (final MapEntry(key: pluginId, value: accounts) in accountsByPluginId.entries)
        pluginId: [
          for (final account in accounts)
            account.copyWith(
              email: await _pluginLifecycleService.accountEmail(pluginId: pluginId, accountId: account.id),
            ),
        ],
    };
    final computerAccountEmails = <String, String>{
      for (final pluginId in readyPluginIds)
        pluginId: ?await _pluginLifecycleService.accountEmail(pluginId: pluginId, accountId: null),
    };
    if (_disposed) return;
    _pluginLifecycleService.replaceAccounts(
      accountsByPluginId: withEmails,
      computerAccountEmails: computerAccountEmails,
    );
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _subscription?.cancel();
  }
}
