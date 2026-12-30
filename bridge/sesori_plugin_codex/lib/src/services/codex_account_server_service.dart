import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/codex_app_server_api.dart";
import "../codex_app_server_client.dart";
import "../codex_stdio_app_server_client.dart";
import "../repositories/codex_account_home_repository.dart";
import "../repositories/codex_skill_repository.dart";

/// A server request one account's app-server sent. Ids are only unique per
/// server process, so the account and the process are part of the id the
/// approval registry keeps: a reply never reaches a later process.
typedef CodexAccountRequestId = ({String accountId, int server, Object id});

/// Creates the stdio app-server client of one account.
typedef CodexAccountClientFactory = CodexStdioAppServerClient Function({required Map<String, String> environment});

/// Runs one plain `codex app-server` over stdio per account that has a thread
/// on it, and remembers which server each thread lives on: a thread is on at
/// most one server at a time, the shared one unless an account is assigned.
///
/// Codex refreshes each account's login itself, so a server needs nothing but
/// its account home. A server starts on first use and stops when the session
/// service releases its last thread, when the shared connection drops, and
/// with the plugin. One that exits on its own is reported on [exits].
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

  /// The process number of each account's running server.
  final Map<String, int> _serverNumbers = {};
  int _nextServerNumber = 0;

  /// Each running account server's unanswered requests: native id to thread.
  final Map<String, Map<Object, String>> _pendingRequests = {};
  final StreamController<CodexServerNotification> _notifications = StreamController.broadcast();
  final StreamController<CodexServerRequest> _serverRequests = StreamController.broadcast();
  final StreamController<String> _exits = StreamController.broadcast();

  /// Notifications of every account server. The sub-agent threads an account's
  /// turn spawns are first seen here, and stay on that account's server.
  Stream<CodexServerNotification> get notifications => _notifications.stream;

  /// Server requests of every account server, with [CodexAccountRequestId]
  /// ids for [respond] and [respondWithError].
  Stream<CodexServerRequest> get serverRequests => _serverRequests.stream;

  /// The account of each server that exited on its own, after its open
  /// questions and approvals are withdrawn. A stopped server is not reported.
  Stream<String> get exits => _exits.stream;

  String? accountOf({required String threadId}) => _threadAccounts[threadId];

  /// Whether [threadId] has a server, an account's or the shared one.
  bool isRouted({required String threadId}) => _threadAccounts.containsKey(threadId);

  void assign({required String threadId, required String? accountId}) => _threadAccounts[threadId] = accountId;

  List<String> threadsOn({required String accountId}) => [
    for (final MapEntry(key: threadId, value: account) in _threadAccounts.entries)
      if (account == accountId) threadId,
  ];

  /// A transport that sends every request to [accountId]'s server.
  CodexAppServerTransport forAccount({required String accountId}) =>
      _AccountTransport(service: this, accountId: accountId);

  /// A transport that sends each thread's request to the server the thread
  /// lives on, and everything else to [shared].
  CodexAppServerTransport routing({required CodexAppServerTransport shared}) =>
      _RoutingTransport(service: this, shared: shared);

  void respond({required CodexAccountRequestId id, required Object? result}) => _answer(
    id: id,
    send: (client) => client.respondToServerRequest(id: id.id, result: result),
  );

  void respondWithError({required CodexAccountRequestId id, required int code, required String message}) => _answer(
    id: id,
    send: (client) => client.respondToServerRequestWithError(id: id.id, code: code, message: message),
  );

  Future<void> stop({required String accountId}) async {
    final server = _servers.remove(accountId);
    if (server == null) return;
    _forgetServer(accountId: accountId);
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

  /// Only the process that asked gets the answer; a stopped one already
  /// dropped its request.
  void _answer({required CodexAccountRequestId id, required void Function(CodexStdioAppServerClient client) send}) {
    final accountId = id.accountId;
    if (_serverNumbers[accountId] != id.server) {
      Log.w("[codex] dropped an answer to an app-server of account $accountId that is gone");
      return;
    }
    unawaited(
      _servers[accountId]?.then(send).catchError((Object error, StackTrace stackTrace) {
        Log.w("[codex] answering the app-server of account $accountId failed", error, stackTrace);
      }),
    );
  }

  Future<CodexStdioAppServerClient> _server({required String accountId}) {
    final running = _servers[accountId];
    if (running != null) return running;
    final number = _nextServerNumber++;
    _serverNumbers[accountId] = number;
    final pending = _pendingRequests[accountId] = <Object, String>{};
    final started = _start(accountId: accountId, number: number, pending: pending);
    _servers[accountId] = started;
    unawaited(_forgetWhenDone(accountId: accountId, server: started));
    return started;
  }

  Future<CodexStdioAppServerClient> _start({
    required String accountId,
    required int number,
    required Map<Object, String> pending,
  }) async {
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
    client.notifications.listen(
      (notification) => _forward(accountId: accountId, number: number, pending: pending, notification: notification),
    );
    client.serverRequests.listen((request) {
      if (request.params case {"threadId": final String threadId}) pending[request.id] = threadId;
      _serverRequests.add(
        CodexServerRequest(
          id: (accountId: accountId, server: number, id: request.id),
          method: request.method,
          params: request.params,
        ),
      );
    });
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
      if (!identical(_servers[accountId], server)) return;
      _servers.remove(accountId)?.ignore();
      _forgetServer(accountId: accountId);
      return;
    }
    await client.processExit;
    if (!identical(_servers[accountId], server)) return;
    Log.w("[codex] the app-server of account $accountId exited");
    _servers.remove(accountId)?.ignore();
    _forgetServer(accountId: accountId);
    _exits.add(accountId);
    await client.dispose();
  }

  /// Withdraws the questions and approvals a server that is gone still had
  /// open, so none can answer a later server of the account, which may reuse
  /// their ids.
  void _forgetServer({required String accountId}) {
    final number = _serverNumbers.remove(accountId);
    final pending = _pendingRequests.remove(accountId);
    if (number == null || pending == null) return;
    for (final MapEntry(key: id, value: threadId) in pending.entries) {
      _notifications.add(
        CodexServerNotification(
          method: "serverRequest/resolved",
          params: {"threadId": threadId, "requestId": (accountId: accountId, server: number, id: id)},
        ),
      );
    }
  }

  void _forward({
    required String accountId,
    required int number,
    required Map<Object, String> pending,
    required CodexServerNotification notification,
  }) {
    final params = notification.params;
    if (params["threadId"] case final String threadId when !_threadAccounts.containsKey(threadId)) {
      _threadAccounts[threadId] = accountId;
    }
    _notifications.add(switch ((notification.method, params["requestId"])) {
      ("serverRequest/resolved", final Object id) => _resolved(
        notification: notification,
        requestId: (accountId: accountId, server: number, id: id),
        pending: pending,
      ),
      _ => CodexAccountServerNotification(
        method: notification.method,
        params: params,
        accountId: accountId,
        server: number,
      ),
    });
  }

  CodexServerNotification _resolved({
    required CodexServerNotification notification,
    required CodexAccountRequestId requestId,
    required Map<Object, String> pending,
  }) {
    pending.remove(requestId.id);
    return CodexServerNotification(
      method: notification.method,
      params: {...notification.params, "requestId": requestId},
    );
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
