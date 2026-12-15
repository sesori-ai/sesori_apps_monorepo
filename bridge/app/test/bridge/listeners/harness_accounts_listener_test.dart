import "dart:async";

import "package:sesori_bridge/src/listeners/harness_accounts_listener.dart";
import "package:sesori_bridge/src/services/harness_account_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("forwards each accounts snapshot into the management snapshot, until disposed", () async {
    final service = _FakeHarnessAccountService();
    final lifecycle = _FakePluginLifecycleService();
    final listener = HarnessAccountsListener(harnessAccountService: service, pluginLifecycleService: lifecycle)
      ..start();

    service.snapshots.add((
      accountsByPluginId: const {
        "codex": [HarnessAccountSummary(id: "work", label: "Work", email: "work@example.com")],
      },
      computerAccountEmails: const {"codex": "me@example.com"},
    ));
    await pumpEventQueue();
    await listener.dispose();
    service.snapshots.add((accountsByPluginId: const {}, computerAccountEmails: const {}));
    await pumpEventQueue();

    expect(lifecycle.published, hasLength(1));
    expect(lifecycle.published.single.accounts, const {
      "codex": [HarnessAccountSummary(id: "work", label: "Work", email: "work@example.com")],
    });
    expect(lifecycle.published.single.computerEmails, const {"codex": "me@example.com"});
    await service.snapshots.close();
  });
}

class _FakeHarnessAccountService() implements HarnessAccountService {
  final StreamController<HarnessAccountsSnapshot> snapshots = StreamController.broadcast();

  @override
  Stream<HarnessAccountsSnapshot> watchAccounts() => snapshots.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePluginLifecycleService() implements PluginLifecycleService {
  final List<({Map<String, List<HarnessAccountSummary>> accounts, Map<String, String> computerEmails})> published = [];

  @override
  void replaceAccounts({
    required Map<String, List<HarnessAccountSummary>> accountsByPluginId,
    required Map<String, String> computerAccountEmails,
  }) => published.add((accounts: accountsByPluginId, computerEmails: computerAccountEmails));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
