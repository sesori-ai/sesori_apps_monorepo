import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/codex_app_server_api.dart";
import "../codex_app_server_client.dart";
import "../codex_stdio_app_server_client.dart";
import "../repositories/codex_account_home_repository.dart";
import "../repositories/codex_skill_repository.dart";

/// A server request one account's app-server sent. Ids are only unique per
/// server, so the account is part of the id the approval registry keeps.
typedef CodexAccountRequestId = ({String accountId, Object id});

/// Creates the stdio app-server client of one account.
typedef CodexAccountClientFactory = CodexStdioAppServerClient Function({required Map<String, String> environment});

/// Runs one plain `codex app-server` over stdio per account that has a thread
/// on it, and remembers which server each thread lives on: a thread is on at
/// most one server at a time, the shared one unless an account is assigned.
///
/// Codex refreshes each account's login itself, so a server needs nothing but
/// its account home. A server starts on first use and stops when the session
/// service releases its last thread, when the shared connection drops, and
/// with the plugin.
class CodexAccountServerService({
  required final CodexAccountClientFactory _clientFactory,
  required final CodexAccountHomeRepository _homes,

  /// The computer's Codex home; null when neither `CODEX_HOME` nor a home
  /// folder is set, which leaves accounts unusable.
  required final String? _sharedHome,
  required final Map<String, String> _environment,

  /// The Sesori skill folders, applied to each account server as it starts
  /// like the shared server's.
  required final List<String> Function() _skillRoots,
}) {
  /// Requests that only the shared server gets: thread names, archiving and
  /// deletion belong to the shared home, and MCP sign-in writes the shared
  /// credentials.
  static const Set<String> _sharedOnlyMethods = {
    "thread/name/set",
    "thread/archive",
    "thread/delete",
    "mcpServer/oauth/login",
  };

  /// A null value is a thread moved back to the shared server; an absent one
  /// never moved.
  final Map<String, String?> _threadAccounts = {};
  final Map<String, Future<CodexStdioAppServerClient>> _servers = {};
  final StreamController<CodexServerNotification> _notifications = StreamController.broadcast();
  final StreamController<CodexServerRequest> _serverRequests = StreamController.broadcast();

  /// Notifications of every account server. The sub-agent threads an account's
  /// turn spawns are first seen here, and stay on that account's server.
  Stream<CodexServerNotification> get notifications => _notifications.stream;

  /// Server requests of every account server, with [CodexAccountRequestId]
  /// ids for [respond] and [respondWithError].
  Stream<CodexServerRequest> get serverRequests => _serverRequests.stream;

  String? accountOf({required String threadId}) => _threadAccounts[threadId];

  /// Whether [threadId] has a server, an account's or the shared one.
  bool isRouted({required String threadId}) => _threadAccounts.containsKey(threadId);

  void assign({required String threadId, required String? accountId}) => _threadAccounts[threadId] = accountId;

  /// A transport that sends every request to [accountId]'s server.
  CodexAppServerTransport forAccount({required String accountId}) =>
      _AccountTransport(service: this, accountId: accountId);

  /// A transport that sends each thread's request to the server the thread
  /// lives on, and everything else to [shared].
  CodexAppServerTransport routing({required CodexAppServerTransport shared}) =>
      _RoutingTransport(service: this, shared: shared);

  void respond({required CodexAccountRequestId id, required Object? result}) => _answer(
    accountId: id.accountId,
    send: (client) => client.respondToServerRequest(id: id.id, result: result),
  );

  void respondWithError({required CodexAccountRequestId id, required int code, required String message}) => _answer(
    accountId: id.accountId,
    send: (client) => client.respondToServerRequestWithError(id: id.id, code: code, message: message),
  );

  Future<void> stop({required String accountId}) async {
    final server = _servers.remove(accountId);
    if (server == null) return;
    try {
      await (await server).dispose();
    } on Object catch (error, stackTrace) {
      Log.w("[codex] stopping the app-server of account $accountId failed", error, stackTrace);
    }
  }

  Future<void> stopAll() => Future.wait([for (final accountId in _servers.keys.toList()) stop(accountId: accountId)]);

  Future<dynamic> _request({
    required String accountId,
    required String method,
    required Object? params,
    required Duration timeout,
  }) async {
    final client = await _server(accountId: accountId);
    return await client.request(method: method, params: params, timeout: timeout);
  }

  /// A server whose request is still pending answers it; a stopped one
  /// already dropped it.
  void _answer({required String accountId, required void Function(CodexStdioAppServerClient client) send}) {
    unawaited(
      _servers[accountId]?.then(send).catchError((Object error, StackTrace stackTrace) {
        Log.w("[codex] answering the app-server of account $accountId failed", error, stackTrace);
      }),
    );
  }

  Future<CodexStdioAppServerClient> _server({required String accountId}) {
    final running = _servers[accountId];
    if (running != null) return running;
    final started = _start(accountId: accountId);
    _servers[accountId] = started;
    unawaited(_forgetWhenDone(accountId: accountId, server: started));
    return started;
  }

  Future<CodexStdioAppServerClient> _start({required String accountId}) async {
    final sharedHome = _sharedHome;
    if (sharedHome == null) throw StateError("The Codex home folder could not be found.");
    await _homes.prepare(accountId: accountId, sharedHome: sharedHome);
    final client = _clientFactory(
      environment: _homes.environmentFor(accountId: accountId, sharedHome: sharedHome, environment: _environment),
    );
    try {
      await client.connect(timeout: codexRequestTimeout);
    } on Object {
      await client.dispose();
      rethrow;
    }
    client.notifications.listen((notification) => _forward(accountId: accountId, notification: notification));
    client.serverRequests.listen(
      (request) => _serverRequests.add(
        CodexServerRequest(id: (accountId: accountId, id: request.id), method: request.method, params: request.params),
      ),
    );
    final roots = _skillRoots();
    if (roots.isNotEmpty) {
      try {
        await CodexSkillRepository(appServerApi: CodexAppServerApi(client: client)).setExtraRoots(roots: roots);
      } on Object catch (error, stackTrace) {
        Log.w("[codex] loading Sesori's skills on account $accountId failed", error, stackTrace);
      }
    }
    return client;
  }

  /// Forgets a server that failed to start or exited on its own, so the next
  /// request starts it afresh. Its running turns end with it.
  Future<void> _forgetWhenDone({
    required String accountId,
    required Future<CodexStdioAppServerClient> server,
  }) async {
    final CodexStdioAppServerClient client;
    try {
      client = await server;
    } on Object {
      // The request that started it reports the failure.
      if (identical(_servers[accountId], server)) _servers.remove(accountId)?.ignore();
      return;
    }
    await client.processExit;
    if (!identical(_servers[accountId], server)) return;
    Log.w("[codex] the app-server of account $accountId exited");
    _servers.remove(accountId)?.ignore();
    await client.dispose();
  }

  void _forward({required String accountId, required CodexServerNotification notification}) {
    final params = notification.params;
    if (params["threadId"] case final String threadId when !_threadAccounts.containsKey(threadId)) {
      _threadAccounts[threadId] = accountId;
    }
    _notifications.add(switch ((notification.method, params["requestId"])) {
      ("serverRequest/resolved", final Object id) => CodexServerNotification(
        method: notification.method,
        params: {...params, "requestId": (accountId: accountId, id: id)},
      ),
      _ => notification,
    });
  }
}

final class _AccountTransport({required final CodexAccountServerService service, required final String accountId})
    implements CodexAppServerTransport {
  @override
  Stream<CodexServerNotification> get notifications => service.notifications;

  @override
  Future<dynamic> request({required String method, required Object? params, required Duration timeout}) =>
      service._request(accountId: accountId, method: method, params: params, timeout: timeout);
}

final class _RoutingTransport({
  required final CodexAccountServerService service,
  required final CodexAppServerTransport shared,
}) implements CodexAppServerTransport {
  @override
  Stream<CodexServerNotification> get notifications => shared.notifications;

  @override
  Future<dynamic> request({required String method, required Object? params, required Duration timeout}) {
    final accountId = switch (params) {
      {"threadId": final String threadId} when !CodexAccountServerService._sharedOnlyMethods.contains(method) =>
        service.accountOf(threadId: threadId),
      _ => null,
    };
    if (accountId == null) return shared.request(method: method, params: params, timeout: timeout);
    return service._request(accountId: accountId, method: method, params: params, timeout: timeout);
  }
}
