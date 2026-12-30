@TestOn("!windows")
library;

import "dart:async";
import "dart:io";

import "package:codex_plugin/src/codex_app_server_client.dart";
import "package:codex_plugin/src/services/codex_account_server_service.dart";
import "package:path/path.dart" as p;
import "package:test/test.dart";

import "support/codex_account_server_test_support.dart";

void main() {
  late Directory root;
  late String sharedHome;
  late List<FakeCodexAccountClient> clients;
  late CodexAccountServerService service;
  late _SharedTransport shared;
  late CodexAppServerTransport routing;

  setUp(() {
    root = Directory.systemTemp.createTempSync("codex-account-servers-");
    sharedHome = p.join(root.path, "shared");
    Directory(sharedHome).createSync();
    clients = [];
    service = fakeAccountServers(
      stateDirectory: p.join(root.path, "state"),
      sharedHome: sharedHome,
      clients: clients,
      skillRoots: const ["/sesori/skills"],
      results: const {},
    );
    shared = _SharedTransport();
    routing = service.routing(shared: shared);
  });

  tearDown(() async {
    await service.stopAll();
    root.deleteSync(recursive: true);
  });

  Future<void> send({required String method, required String threadId}) =>
      routing.request(method: method, params: {"threadId": threadId}, timeout: const Duration(seconds: 1));

  test("a thread's requests go to the server it lives on", () async {
    await send(method: "turn/start", threadId: "t-shared");
    expect(shared.methods, ["turn/start"]);
    expect(clients, isEmpty);

    service.assign(threadId: "t-1", accountId: "account-a");
    await send(method: "turn/start", threadId: "t-1");
    await send(method: "thread/unsubscribe", threadId: "t-1");

    final client = clients.single;
    final home = p.join(root.path, "state", "accounts", "account-a", "home");
    expect(client.environment, {"PATH": "/usr/bin", "CODEX_HOME": home, "CODEX_SQLITE_HOME": sharedHome});
    expect(Directory(home).existsSync(), isTrue);
    expect(client.requests.map((request) => request.method), [
      "skills/extraRoots/set",
      "turn/start",
      "thread/unsubscribe",
    ]);
    expect(client.requests.first.params, {
      "extraRoots": ["/sesori/skills"],
    });
  });

  test("names, archiving, deletion and MCP sign-in stay on the shared server", () async {
    service.assign(threadId: "t-1", accountId: "account-a");
    for (final method in ["thread/name/set", "thread/archive", "thread/delete", "mcpServer/oauth/login"]) {
      await send(method: method, threadId: "t-1");
    }

    expect(shared.methods, ["thread/name/set", "thread/archive", "thread/delete", "mcpServer/oauth/login"]);
    expect(clients, isEmpty);
  });

  test("a thread moved back to the shared server leaves its account", () async {
    service.assign(threadId: "t-1", accountId: "account-a");
    service.assign(threadId: "t-1", accountId: null);
    await send(method: "turn/start", threadId: "t-1");

    expect(shared.methods, ["turn/start"]);
  });

  test("a thread an account server reports first lives on that server", () async {
    await service.forAccount(accountId: "account-a").request(method: "thread/start", params: null, timeout: _timeout);
    service.assign(threadId: "t-moved", accountId: null);
    final notifications = <CodexServerNotification>[];
    final subscription = service.notifications.listen(notifications.add);

    final client = clients.single;
    client.notificationController
      ..add(const CodexServerNotification(method: "turn/started", params: {"threadId": "t-child"}))
      ..add(const CodexServerNotification(method: "turn/completed", params: {"threadId": "t-moved"}));
    await pumpEventQueue();

    expect(notifications.map((notification) => notification.method), ["turn/started", "turn/completed"]);
    expect(
      notifications,
      everyElement(
        isA<CodexAccountServerNotification>().having(
          (notification) => notification.accountId,
          "accountId",
          "account-a",
        ),
      ),
    );
    expect(service.accountOf(threadId: "t-child"), "account-a");
    expect(service.accountOf(threadId: "t-moved"), isNull);
    await subscription.cancel();
  });

  test("an account server's requests carry its account and are answered there", () async {
    await service.forAccount(accountId: "account-a").request(method: "thread/start", params: null, timeout: _timeout);
    final requests = <CodexServerRequest>[];
    final notifications = <CodexServerNotification>[];
    final requestSubscription = service.serverRequests.listen(requests.add);
    final notificationSubscription = service.notifications.listen(notifications.add);
    final client = clients.single;

    client.serverRequestController.add(
      const CodexServerRequest(id: 7, method: "item/commandExecution/requestApproval", params: {"threadId": "t-1"}),
    );
    client.notificationController.add(
      const CodexServerNotification(method: "serverRequest/resolved", params: {"threadId": "t-1", "requestId": 7}),
    );
    await pumpEventQueue();

    final CodexAccountRequestId id = switch (requests.single.id) {
      final CodexAccountRequestId id => id,
      _ => throw StateError("not an account request id"),
    };
    expect((id.accountId, id.id), ("account-a", 7));
    expect(notifications.single.params["requestId"], id);
    service.respond(id: id, result: const {"decision": "accept"});
    service.respondWithError(id: id, code: -32603, message: "user rejected");
    await pumpEventQueue();
    expect(client.responses.map((response) => response.id), [7, 7]);
    expect(client.responses.map((response) => response.result), [
      {"decision": "accept"},
      {"code": -32603, "message": "user rejected"},
    ]);
    await requestSubscription.cancel();
    await notificationSubscription.cancel();
  });

  test("a server that is gone withdraws its open requests, and their answers never reach its successor", () async {
    final account = service.forAccount(accountId: "account-a");
    await account.request(method: "thread/start", params: null, timeout: _timeout);
    final requests = <CodexServerRequest>[];
    final notifications = <CodexServerNotification>[];
    final requestSubscription = service.serverRequests.listen(requests.add);
    final notificationSubscription = service.notifications.listen(notifications.add);
    const question = CodexServerRequest(id: 7, method: "item/tool/requestUserInput", params: {"threadId": "t-1"});
    clients.single.serverRequestController.add(question);
    await pumpEventQueue();
    final stale = requests.single.id;

    clients.single.exit.complete(1);
    await pumpEventQueue();
    expect(notifications.single.method, "serverRequest/resolved");
    expect(notifications.single.params, {"threadId": "t-1", "requestId": stale});

    await account.request(method: "thread/start", params: null, timeout: _timeout);
    clients.last.serverRequestController.add(question);
    await pumpEventQueue();
    expect(requests.last.id, isNot(stale));
    switch (stale) {
      case final CodexAccountRequestId stale:
        service.respond(id: stale, result: const {"answers": <String, Object?>{}});
      default:
        fail("not an account request id");
    }
    await pumpEventQueue();
    expect(clients.last.responses, isEmpty);
    await requestSubscription.cancel();
    await notificationSubscription.cancel();
  });

  test("a stopped or exited server starts afresh on the next request", () async {
    final account = service.forAccount(accountId: "account-a");
    await account.request(method: "thread/start", params: null, timeout: _timeout);

    await service.stop(accountId: "account-a");
    expect(clients.single.disposed, isTrue);

    await account.request(method: "thread/start", params: null, timeout: _timeout);
    expect(clients, hasLength(2));
    clients.last.exit.complete(1);
    await pumpEventQueue();
    expect(clients.last.disposed, isTrue);

    await account.request(method: "thread/start", params: null, timeout: _timeout);
    expect(clients, hasLength(3));
    expect(clients.last.disposed, isFalse);
  });
}

const _timeout = Duration(seconds: 1);

class _SharedTransport() implements CodexAppServerTransport {
  final List<String> methods = [];

  @override
  Stream<CodexServerNotification> get notifications => const Stream.empty();

  @override
  Future<dynamic> request({required String method, required Object? params, required Duration timeout}) async {
    methods.add(method);
    return <String, dynamic>{};
  }
}
