import "dart:async";

import "package:sesori_bridge/src/listeners/harness_accounts_listener.dart";
import "package:sesori_bridge/src/services/harness_account_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("publishes each account change until disposed", () async {
    final service = _FakeHarnessAccountService();
    final lifecycle = _FakePluginLifecycleService();
    final listener = HarnessAccountsListener(harnessAccountService: service, pluginLifecycleService: lifecycle)
      ..start();
    const accounts = {
      "codex": [HarnessAccountSummary(id: "work", label: "Work")],
    };

    service.accounts.add(accounts);
    await Future<void>.delayed(Duration.zero);
    await listener.dispose();
    service.accounts.add(const {});
    await Future<void>.delayed(Duration.zero);

    expect(lifecycle.published, [accounts]);
    await service.accounts.close();
  });
}

class _FakeHarnessAccountService() implements HarnessAccountService {
  final StreamController<Map<String, List<HarnessAccountSummary>>> accounts = StreamController.broadcast();

  @override
  Stream<Map<String, List<HarnessAccountSummary>>> watchAccountsByPluginId() => accounts.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePluginLifecycleService() implements PluginLifecycleService {
  final List<Map<String, List<HarnessAccountSummary>>> published = [];

  @override
  void replaceAccounts({required Map<String, List<HarnessAccountSummary>> accountsByPluginId}) =>
      published.add(accountsByPluginId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
