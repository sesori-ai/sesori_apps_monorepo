import "dart:async";
import "dart:math";

import "package:sesori_bridge/src/repositories/harness_account_repository.dart";
import "package:sesori_bridge/src/services/harness_account_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  late _FakeHarnessAccountRepository repository;
  late _FakePluginLifecycleService lifecycle;
  late HarnessAccountService service;

  setUp(() {
    repository = _FakeHarnessAccountRepository();
    lifecycle = _FakePluginLifecycleService(emails: {});
    service = HarnessAccountService(repository: repository, pluginLifecycleService: lifecycle, random: Random(0));
  });

  tearDown(() async {
    await repository.accounts.close();
    await lifecycle.ready.close();
    await lifecycle.authentication.close();
  });

  test("lists each account with the email its login keeps, and each ready harness's computer email", () async {
    lifecycle.emails.addAll({("codex", "work"): "work@example.com", ("codex", null): "me@example.com"});
    final snapshots = <HarnessAccountsSnapshot>[];
    final subscription = service.watchAccounts().listen(snapshots.add);
    addTearDown(subscription.cancel);

    repository.accounts.add(const {
      "codex": [
        HarnessAccountSummary(id: "work", label: "Work", email: null),
        HarnessAccountSummary(id: "home", label: "Home", email: null),
      ],
    });
    lifecycle.ready.add(const ["codex", "claude"]);
    await pumpEventQueue();

    expect(snapshots, hasLength(1));
    expect(snapshots.single.accountsByPluginId, const {
      "codex": [
        HarnessAccountSummary(id: "work", label: "Work", email: "work@example.com"),
        HarnessAccountSummary(id: "home", label: "Home", email: null),
      ],
    });
    expect(snapshots.single.computerAccountEmails, const {"codex": "me@example.com"});
  });

  test("reads the computer's email again when a harness becomes ready", () async {
    lifecycle.emails[("claude", null)] = "me@example.com";
    final snapshots = <HarnessAccountsSnapshot>[];
    final subscription = service.watchAccounts().listen(snapshots.add);
    addTearDown(subscription.cancel);

    repository.accounts.add(const {});
    lifecycle.ready.add(const []);
    await pumpEventQueue();
    lifecycle.ready.add(const ["claude"]);
    await pumpEventQueue();

    expect(snapshots.map((snapshot) => snapshot.computerAccountEmails), [
      const <String, String>{},
      const {"claude": "me@example.com"},
    ]);
  });

  test("reads the emails again when a sign-in completes, for an account and for the computer", () async {
    lifecycle.emails.addAll({("codex", "work"): "old@example.com", ("codex", null): "old-me@example.com"});
    final snapshots = <HarnessAccountsSnapshot>[];
    final subscription = service.watchAccounts().listen(snapshots.add);
    addTearDown(subscription.cancel);

    repository.accounts.add(const {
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
    expect(snapshots.last.computerAccountEmails, const {"codex": "old-me@example.com"});
    lifecycle.authentication.add((pluginId: "codex", progress: const PluginAuthenticationProgress.completed()));
    await pumpEventQueue();

    expect(snapshots[1].accountsByPluginId, const {
      "codex": [HarnessAccountSummary(id: "work", label: "Work", email: "new@example.com")],
    });
    expect(snapshots.last.computerAccountEmails, const {"codex": "new-me@example.com"});
  });
}

class _FakeHarnessAccountRepository() implements HarnessAccountRepository {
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

  @override
  Stream<List<String>> get readyPluginIds => ready.stream;

  @override
  Stream<PluginAuthenticationProgressUpdate> get authenticationProgress => authentication.stream;

  @override
  Future<String?> accountEmail({required String pluginId, required String? accountId}) async =>
      emails[(pluginId, accountId)];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
