import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show PluginAuthenticationRecovery, PluginAuthenticationRequiredException, SesoriMcpLaunch;

import "../acp_protocol.dart";
import "../acp_stdio_client.dart";

/// The agent took `authenticate` but never answered it. An agent may be waiting
/// for the user to finish a sign-in it opened in the browser.
class AcpAuthenticationTimeoutException(super.message, [super.duration]) extends TimeoutException;

/// Typed standard-ACP requests over one connected [AcpStdioClient].
///
/// Owns the wire shape of every standard `initialize`/`authenticate`/
/// `session/*` request and the parsing of its result, so the live plugin and
/// the per-harness scratch processes (catalog discovery, persisted cleanup)
/// speak the protocol identically instead of each re-encoding params and
/// re-parsing results. Harness extensions (`cursor/*`, Hermes's
/// `session/set_model`) go straight to [client].
///
/// `session/prompt` is deliberately absent: the live plugin drives it through
/// [AcpStdioClient.dispatchRequest] to separate frame delivery from the turn
/// result, which no other caller needs.
class AcpAgentApi({required final AcpStdioClient client}) {
  /// Per-request budget for a live (non-scratch) connection — the same value
  /// [AcpStdioClient.request] defaults to. Callers with their own deadline
  /// (scratch catalog/cleanup leases) pass their remaining budget instead.
  static const Duration defaultRequestTimeout = Duration(seconds: 60);

  /// Runs the ACP `initialize` handshake and, when the agent advertises auth
  /// methods, `authenticate` — both within one [timeout] deadline, so a caller
  /// with a remaining budget (the scratch catalog/cleanup leases) cannot
  /// overrun it by a second full timeout on the auth round trip.
  ///
  /// Existing callers use this combined operation. Runtime probes that must
  /// inspect an unauthenticated agent use [initializeOnly] instead.
  ///
  /// Throws [StateError] for an unsupported protocol version,
  /// [PluginAuthenticationRequiredException] when no usable method exists or
  /// authentication fails, and [TimeoutException] when the shared deadline
  /// passes.
  Future<AcpInitializeResult> initialize({
    required AcpClientIdentity clientIdentity,
    required bool formElicitation,
    required Map<String, dynamic>? capabilityMeta,
    required String? authMethodId,
    required Set<String>? authMethodAllowlist,
    required Duration timeout,
  }) async {
    final deadline = Stopwatch()..start();
    final init = await initializeOnly(
      clientIdentity: clientIdentity,
      formElicitation: formElicitation,
      capabilityMeta: capabilityMeta,
      timeout: timeout,
    );
    _validateProtocolVersion(init);
    if (!init.requiresAuth) return init;

    final remaining = timeout - deadline.elapsed;
    if (remaining <= Duration.zero) {
      throw TimeoutException("${client.logTag} initialize handshake exceeded its deadline before authenticate");
    }
    await authenticate(
      initializeResult: init,
      authMethodId: authMethodId,
      authMethodAllowlist: authMethodAllowlist,
      timeout: remaining,
    );
    return init;
  }

  /// [initialize] without the `authenticate` step, for an agent whose only
  /// advertised method is an interactive sign-in. Such an agent checks its
  /// login itself and refuses `session/new` with ACP `auth_required` while
  /// logged out; the caller maps that refusal. Still rejects an unsupported
  /// protocol version.
  Future<AcpInitializeResult> initializeWithoutAuthentication({
    required AcpClientIdentity clientIdentity,
    required bool formElicitation,
    required Map<String, dynamic>? capabilityMeta,
    required Duration timeout,
  }) async {
    final init = await initializeOnly(
      clientIdentity: clientIdentity,
      formElicitation: formElicitation,
      capabilityMeta: capabilityMeta,
      timeout: timeout,
    );
    _validateProtocolVersion(init);
    return init;
  }

  /// Sends and parses only the standard ACP `initialize` request.
  ///
  /// This deliberately returns the negotiated version and advertised auth
  /// methods without validating policy or invoking authentication. It is for
  /// runtime probes that must inspect an unauthenticated agent. The combined
  /// [initialize] operation still rejects unsupported protocol versions.
  Future<AcpInitializeResult> initializeOnly({
    required AcpClientIdentity clientIdentity,
    required bool formElicitation,
    required Map<String, dynamic>? capabilityMeta,
    required Duration timeout,
  }) async {
    final raw = await client.request(
      method: AcpMethods.initialize,
      params: buildInitializeParams(
        clientIdentity: clientIdentity,
        formElicitation: formElicitation,
        capabilityMeta: capabilityMeta,
      ),
      timeout: timeout,
    );
    return AcpInitializeResult.fromJson(_asJson(raw));
  }

  /// Authenticates using a method advertised by [initializeResult].
  ///
  /// [authMethodId] names the method explicitly. When it is `null`, the first
  /// advertised non-terminal method allowed by [authMethodAllowlist] is used.
  /// A `null` allowlist preserves the unrestricted stock behavior. Throws
  /// [PluginAuthenticationRequiredException] when no usable method exists or
  /// authentication fails, [AcpAuthenticationTimeoutException] when the agent
  /// leaves the request unanswered, and [TimeoutException] for a deadline that
  /// had elapsed before.
  Future<void> authenticate({
    required AcpInitializeResult initializeResult,
    required String? authMethodId,
    required Set<String>? authMethodAllowlist,
    required Duration timeout,
  }) async {
    if (!initializeResult.requiresAuth) return;
    final methodId =
        authMethodId ?? _firstNonTerminalAuthMethod(init: initializeResult, allowlist: authMethodAllowlist);
    if (methodId == null) {
      throw PluginAuthenticationRequiredException(
        operation: AcpMethods.authenticate,
        actionHint: "Authenticate the configured agent locally, then retry.",
        recovery: PluginAuthenticationRecovery.login,
        message: "${client.logTag} requires an authentication method the bridge cannot complete",
      );
    }
    if (timeout <= Duration.zero) {
      throw TimeoutException("${client.logTag} authentication deadline has elapsed");
    }
    try {
      await client.request(
        method: AcpMethods.authenticate,
        params: {"methodId": methodId},
        timeout: timeout,
      );
    } on TimeoutException {
      throw AcpAuthenticationTimeoutException("${client.logTag} left authenticate unanswered", timeout);
    } on AcpRpcException catch (error) {
      if (error.method != AcpRpcException.responseMethod) rethrow;
      throw PluginAuthenticationRequiredException(
        operation: AcpMethods.authenticate,
        actionHint: "Authenticate the configured agent locally, then retry.",
        recovery: PluginAuthenticationRecovery.login,
        message: "${client.logTag} authentication failed",
        cause: error,
      );
    }
  }

  /// `session/new` in [cwd], with Sesori's MCP server when [sesoriMcp] is
  /// given and [meta] as the request's `_meta`. Throws [FormatException] when the agent answers without a session
  /// id, since nothing can be done with such a session.
  Future<AcpNewSessionResult> newSession({
    required String cwd,
    required SesoriMcpLaunch? sesoriMcp,
    required Map<String, dynamic>? meta,
    required Duration timeout,
  }) async {
    final raw = await client.request(
      method: AcpMethods.sessionNew,
      params: _sessionActivationParams(cwd: cwd, sesoriMcp: sesoriMcp, meta: meta),
      timeout: timeout,
    );
    return AcpNewSessionResult.fromJson(_asJson(raw));
  }

  /// `session/load` — re-activates [sessionId] with history replay. Throws
  /// [StateError] on a non-object result: the session's modes/config catalog
  /// rides in that object, and a null/void answer is treated as a failed load
  /// (the caller decides whether to retry).
  Future<AcpNewSessionResult> loadSession({
    required String sessionId,
    required String cwd,
    required SesoriMcpLaunch? sesoriMcp,
    required Map<String, dynamic>? meta,
    required Duration timeout,
  }) => _activateSession(
    method: AcpMethods.sessionLoad,
    sessionId: sessionId,
    cwd: cwd,
    sesoriMcp: sesoriMcp,
    meta: meta,
    timeout: timeout,
  );

  /// `session/resume` — re-activates [sessionId] without history replay. Same
  /// result contract as [loadSession].
  Future<AcpNewSessionResult> resumeSession({
    required String sessionId,
    required String cwd,
    required SesoriMcpLaunch? sesoriMcp,
    required Map<String, dynamic>? meta,
    required Duration timeout,
  }) => _activateSession(
    method: AcpMethods.sessionResume,
    sessionId: sessionId,
    cwd: cwd,
    sesoriMcp: sesoriMcp,
    meta: meta,
    timeout: timeout,
  );

  /// One `session/list` page; [cwd] null means the unfiltered form.
  Future<AcpSessionListResult> listSessionsPage({
    required String? cwd,
    required String? cursor,
    required Duration timeout,
  }) async {
    final raw = await client.request(
      method: AcpMethods.sessionList,
      params: {"cwd": ?cwd, "cursor": ?cursor},
      timeout: timeout,
    );
    return AcpSessionListResult.fromJson(_asJson(raw));
  }

  /// `session/set_config_option`. Returns the agent's updated config state, or
  /// null when it answered without one.
  Future<AcpNewSessionResult?> setConfigOption({
    required String sessionId,
    required String configId,
    required String value,
    required Duration timeout,
  }) async {
    final raw = await client.request(
      method: AcpMethods.sessionSetConfigOption,
      params: {"sessionId": sessionId, "configId": configId, "value": value},
      timeout: timeout,
    );
    return raw is Map ? AcpNewSessionResult.forSession(sessionId: sessionId, json: raw.cast<String, dynamic>()) : null;
  }

  Future<void> setMode({
    required String sessionId,
    required String modeId,
    required Duration timeout,
  }) => client.request(
    method: AcpMethods.sessionSetMode,
    params: AcpSetModeParams(sessionId: sessionId, modeId: modeId).toJson(),
    timeout: timeout,
  );

  Future<void> closeSession({
    required String sessionId,
    required Duration timeout,
  }) => client.request(
    method: AcpMethods.sessionClose,
    params: {"sessionId": sessionId},
    timeout: timeout,
  );

  Future<AcpNewSessionResult> _activateSession({
    required String method,
    required String sessionId,
    required String cwd,
    required SesoriMcpLaunch? sesoriMcp,
    required Map<String, dynamic>? meta,
    required Duration timeout,
  }) async {
    final raw = await client.request(
      method: method,
      params: {
        "sessionId": sessionId,
        ..._sessionActivationParams(cwd: cwd, sesoriMcp: sesoriMcp, meta: meta),
      },
      timeout: timeout,
    );
    if (raw is! Map) throw StateError("$method returned no session for $sessionId");
    return AcpNewSessionResult.forSession(sessionId: sessionId, json: raw.cast<String, dynamic>());
  }

  /// `mcpServers` is required by the spec for `session/new`, `session/load`
  /// and `session/resume`. It carries only Sesori's own server, as a streamable
  /// HTTP entry whose token rides in a header, never in the URL. Agents that
  /// replace a session's servers on every activation (OMP, Grok) get the same
  /// list each time, so callers pass the session's one launch throughout.
  static Map<String, dynamic> _sessionActivationParams({
    required String cwd,
    required SesoriMcpLaunch? sesoriMcp,
    required Map<String, dynamic>? meta,
  }) => {
    "cwd": cwd,
    "mcpServers": [
      if (sesoriMcp != null)
        {
          "type": "http",
          "name": sesoriMcp.serverName,
          "url": sesoriMcp.url,
          "headers": [
            {"name": "Authorization", "value": "Bearer ${sesoriMcp.token}"},
          ],
        },
    ],
    "_meta": ?meta,
  };

  static Map<String, dynamic> _asJson(Object? raw) =>
      raw is Map ? raw.cast<String, dynamic>() : const <String, dynamic>{};

  static void _validateProtocolVersion(AcpInitializeResult init) {
    // A missing version parses as v1, so agents that omit the field (some
    // cursor-agent builds) still connect.
    if (init.protocolVersion != acpProtocolVersion) {
      throw StateError(
        "ACP agent negotiated protocol version ${init.protocolVersion}, "
        "but this client only speaks v$acpProtocolVersion",
      );
    }
  }

  static String? _firstNonTerminalAuthMethod({
    required AcpInitializeResult init,
    required Set<String>? allowlist,
  }) {
    for (final method in init.authMethods) {
      if (method.type != AcpAuthMethodType.terminal && (allowlist == null || allowlist.contains(method.id))) {
        return method.id;
      }
    }
    return null;
  }
}
