import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "../services/harness_account_service.dart";
import "../services/plugin_lifecycle_service.dart";

/// Keeps each harness's added accounts in the plugin management snapshot.
class HarnessAccountsListener({
  required final HarnessAccountService _harnessAccountService,
  required final PluginLifecycleService _pluginLifecycleService,
}) {
  StreamSubscription<Map<String, List<HarnessAccountSummary>>>? _subscription;
  bool _disposed = false;

  void start() {
    if (_subscription != null || _disposed) return;
    _subscription = _harnessAccountService.watchAccountsByPluginId().listen(
      (accounts) => _pluginLifecycleService.replaceAccounts(accountsByPluginId: accounts),
    );
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _subscription?.cancel();
  }
}
