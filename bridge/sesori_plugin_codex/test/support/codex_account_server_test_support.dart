import "dart:async";

import "package:codex_plugin/src/api/codex_account_home_api.dart";
import "package:codex_plugin/src/codex_app_server_client.dart";
import "package:codex_plugin/src/codex_stdio_app_server_client.dart";
import "package:codex_plugin/src/repositories/codex_account_home_repository.dart";
import "package:codex_plugin/src/repositories/codex_thread_repository.dart";
import "package:codex_plugin/src/services/codex_account_server_service.dart";

/// Account servers for tests that never use an account.
CodexAccountServerService unusedAccountServers() => CodexAccountServerService(
  clientFactory: ({required environment}) => throw StateError("no account server in this test"),
  homes: CodexAccountHomeRepository(api: const CodexAccountHomeApi(), stateDirectory: "/unused"),
  sharedHome: null,
  environment: const {},
  skillRoots: () => const [],
);

CodexThreadRepository unusedAccountThreadRepository({required String accountId}) =>
    throw StateError("no account server in this test");

/// Account servers whose app-servers are [FakeCodexAccountClient]s, added to
/// [clients] in start order.
CodexAccountServerService fakeAccountServers({
  required String stateDirectory,
  required String sharedHome,
  required List<FakeCodexAccountClient> clients,
  required List<String> skillRoots,
  required Map<String, Object?> results,
}) => CodexAccountServerService(
  clientFactory: ({required environment}) {
    final client = FakeCodexAccountClient(environment: environment, results: results);
    clients.add(client);
    return client;
  },
  homes: CodexAccountHomeRepository(api: const CodexAccountHomeApi(), stateDirectory: stateDirectory),
  sharedHome: sharedHome,
  environment: const {"PATH": "/usr/bin"},
  skillRoots: () => skillRoots,
);

/// A fake account app-server: records each request and answers it with its
/// method's entry in [results], else an empty object.
class FakeCodexAccountClient({
  required final Map<String, String> environment,
  required final Map<String, Object?> results,
}) implements CodexStdioAppServerClient {
  final List<({String method, Object? params})> requests = [];
  final List<({Object id, Object? result})> responses = [];
  final StreamController<CodexServerNotification> notificationController = StreamController.broadcast();
  final StreamController<CodexServerRequest> serverRequestController = StreamController.broadcast();
  final Completer<int> exit = Completer();
  bool disposed = false;

  @override
  Stream<CodexServerNotification> get notifications => notificationController.stream;

  @override
  Stream<CodexServerRequest> get serverRequests => serverRequestController.stream;

  @override
  Future<int> get processExit => exit.future;

  @override
  Future<CodexInitializeResult> connect({required Duration timeout}) async =>
      const CodexInitializeResult(userAgent: "codex_cli_rs/0.177.3");

  @override
  Future<dynamic> request({required String method, required Object? params, required Duration timeout}) async {
    requests.add((method: method, params: params));
    return results[method] ?? <String, dynamic>{};
  }

  @override
  void respondToServerRequest({required Object id, required Object? result}) => responses.add((id: id, result: result));

  @override
  void respondToServerRequestWithError({required Object id, required int code, required String message}) =>
      responses.add((id: id, result: {"code": code, "message": message}));

  @override
  Future<void> dispose() async {
    disposed = true;
    await notificationController.close();
    await serverRequestController.close();
  }
}
