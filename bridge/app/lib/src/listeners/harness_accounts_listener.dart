import "dart:async";

import "../services/harness_account_service.dart";
import "../services/plugin_lifecycle_service.dart";

/// Keeps each harness's added accounts, and the emails their logins and the
/// computer's login keep, in the plugin management snapshot.
class HarnessAccountsListener({
  required final HarnessAccountService _harnessAccountService,
  required final PluginLifecycleService _pluginLifecycleService,
}) {
  StreamSubscription<HarnessAccountsSnapshot>? _subscription;
  bool _disposed = false;

  void start() {
    if (_subscription != null || _disposed) return;
    _subscription = _harnessAccountService.watchAccounts().listen(
      (snapshot) => _pluginLifecycleService.replaceAccounts(
        accountsByPluginId: snapshot.accountsByPluginId,
        computerAccountEmails: snapshot.computerAccountEmails,
      ),
    );
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _subscription?.cancel();
  }
}
