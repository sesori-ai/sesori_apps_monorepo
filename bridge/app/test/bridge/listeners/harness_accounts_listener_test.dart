import "dart:async";

import "package:sesori_bridge/src/listeners/harness_accounts_listener.dart";
import "package:sesori_bridge/src/services/harness_account_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("publishes each account change with the emails the logins keep, until disposed", () async {
    final service = _FakeHarnessAccountService();
    final lifecycle = _FakePluginLifecycleService(
      emails: {("codex", "work"): "work@example.com", ("codex", null): "me@example.com"},
    );
    final listener = HarnessAccountsListener(harnessAccountService: service, pluginLifecycleService: lifecycle)
      ..start();

    service.accounts.add(const {
      "codex": [
        HarnessAccountSummary(id: "work", label: "Work", email: null),
        HarnessAccountSummary(id: "home", label: "Home", email: null),
      ],
    });
    lifecycle.ready.add(const ["codex", "claude"]);
    await pumpEventQueue();
    await listener.dispose();
    service.accounts.add(const {});
    await pumpEventQueue();

    expect(lifecycle.published, hasLength(1));
    expect(lifecycle.published.single.accounts, const {
      "codex": [
        HarnessAccountSummary(id: "work", label: "Work", email: "work@example.com"),
        HarnessAccountSummary(id: "home", label: "Home", email: null),
      ],
    });
    expect(lifecycle.published.single.computerEmails, const {"codex": "me@example.com"});
    await service.accounts.close();
    await lifecycle.ready.close();
  });

  test("reads the computer's email again when a harness becomes ready", () async {
    final service = _FakeHarnessAccountService();
    final lifecycle = _FakePluginLifecycleService(emails: {("claude", null): "me@example.com"});
    final listener = HarnessAccountsListener(harnessAccountService: service, pluginLifecycleService: lifecycle)
      ..start();
    addTearDown(listener.dispose);

    service.accounts.add(const {});
    lifecycle.ready.add(const []);
    await pumpEventQueue();
    lifecycle.ready.add(const ["claude"]);
    await pumpEventQueue();

    expect(lifecycle.published.map((entry) => entry.computerEmails), [
      const <String, String>{},
      const {"claude": "me@example.com"},
    ]);
  });

  test("reads the emails again when a sign-in completes, for an account and for the computer", () async {
    final service = _FakeHarnessAccountService();
    final lifecycle = _FakePluginLifecycleService(
      emails: {("codex", "work"): "old@example.com", ("codex", null): "old-me@example.com"},
    );
    final listener = HarnessAccountsListener(harnessAccountService: service, pluginLifecycleService: lifecycle)
      ..start();
    addTearDown(listener.dispose);

    service.accounts.add(const {
      "codex": [HarnessAccountSummary(id: "work", label: "Work", email: null)],
    });
    lifecycle.ready.add(const ["codex"]);
    await pumpEventQueue();
    lifecycle.emails[("codex", "work")] = "new@example.com";
    lifecycle.authentication.add((pluginId: "codex", progress: const PluginAuthenticationProgress.completed()));
    await pumpEventQueue();
    lifecycle.emails[("codex", null)] = "new-me@example.com";
    lifecycle.authentication.add((
      pluginId: "codex",
      progress: const PluginAuthenticationProgress.failed(message: "x"),
    ));
    await pumpEventQueue();
    expect(lifecycle.published.last.computerEmails, const {"codex": "old-me@example.com"});
    lifecycle.authentication.add((pluginId: "codex", progress: const PluginAuthenticationProgress.completed()));
    await pumpEventQueue();

    expect(lifecycle.published[1].accounts, const {
      "codex": [HarnessAccountSummary(id: "work", label: "Work", email: "new@example.com")],
    });
    expect(lifecycle.published.last.computerEmails, const {"codex": "new-me@example.com"});
  });
}

class _FakeHarnessAccountService() implements HarnessAccountService {
  final StreamController<Map<String, List<HarnessAccountSummary>>> accounts = StreamController.broadcast();

  @override
  Stream<Map<String, List<HarnessAccountSummary>>> watchAccountsByPluginId() => accounts.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePluginLifecycleService({required final Map<(String, String?), String> emails})
    implements PluginLifecycleService {
  final StreamController<List<String>> ready = StreamController.broadcast();
  final StreamController<PluginAuthenticationProgressUpdate> authentication = StreamController.broadcast();
  final List<({Map<String, List<HarnessAccountSummary>> accounts, Map<String, String> computerEmails})> published = [];

  @override
  Stream<List<String>> get readyPluginIds => ready.stream;

  @override
  Stream<PluginAuthenticationProgressUpdate> get authenticationProgress => authentication.stream;

  @override
  Future<String?> accountEmail({required String pluginId, required String? accountId}) async =>
      emails[(pluginId, accountId)];

  @override
  void replaceAccounts({
    required Map<String, List<HarnessAccountSummary>> accountsByPluginId,
    required Map<String, String> computerAccountEmails,
  }) => published.add((accounts: accountsByPluginId, computerEmails: computerAccountEmails));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
