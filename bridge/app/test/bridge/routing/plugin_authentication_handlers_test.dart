import "dart:convert";

import "package:sesori_bridge/src/routing/plugin_authentication_handlers.dart";
import "package:sesori_bridge/src/services/plugin_authentication_conflict_exception.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/plugin_management_plugin_not_found_exception.dart";
import "package:sesori_bridge/src/services/plugin_sign_in_target.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "routing_test_helpers.dart";

void main() {
  test("authentication handlers match only their exact methods and path", () {
    final service = _FakePluginLifecycleService();
    final start = PostPluginAuthenticationHandler(lifecycleService: service);
    final redirect = PostPluginAuthenticationRedirectHandler(lifecycleService: service);
    final code = PostPluginAuthenticationCodeHandler(lifecycleService: service);
    final cancel = DeletePluginAuthenticationHandler(lifecycleService: service);

    expect(start.canHandle(makeRequest("POST", "/plugin/codex/authentication")), isTrue);
    expect(start.canHandle(makeRequest("DELETE", "/plugin/codex/authentication")), isFalse);
    expect(redirect.canHandle(makeRequest("POST", "/plugin/codex/authentication/redirect")), isTrue);
    expect(code.canHandle(makeRequest("POST", "/plugin/codex/authentication/code")), isTrue);
    expect(code.canHandle(makeRequest("POST", "/plugin/codex/authentication/redirect")), isFalse);
    expect(cancel.canHandle(makeRequest("DELETE", "/plugin/codex/authentication")), isTrue);
    expect(cancel.canHandle(makeRequest("POST", "/plugin/codex/authentication")), isFalse);
  });

  test("POST returns a typed challenge and DELETE cancels", () async {
    final service = _FakePluginLifecycleService();
    final request = makeRequest("POST", "/plugin/codex/authentication");
    final started = await PostPluginAuthenticationHandler(lifecycleService: service).routeForTest(
      request,
    );
    final cancelled = await DeletePluginAuthenticationHandler(lifecycleService: service).routeForTest(
      makeRequest("DELETE", "/plugin/codex/authentication"),
    );

    expect(started.status, 200);
    expect(
      PluginAuthenticationChallengeResponse.fromJson(jsonDecodeMap(started.body ?? fail("missing body"))).toJson(),
      const PluginAuthenticationChallengeResponse.deviceCode(
        verificationUrl: "https://auth.example/device",
        userCode: "ABCD-EFGH",
      ).toJson(),
    );
    expect(cancelled.status, 200);
    expect(service.startedPluginId, "codex");
    expect(service.cancelledPluginId, "codex");
  });

  test("only an app that says so gets the browser way", () async {
    final service = _FakePluginLifecycleService();
    final handler = PostPluginAuthenticationHandler(lifecycleService: service);

    await handler.routeForTest(makeRequest("POST", "/plugin/codex/authentication", body: "{}"));
    expect(service.startedAcceptsBrowserReturn, isFalse);

    await handler.routeForTest(
      makeRequest(
        "POST",
        "/plugin/codex/authentication",
        body: jsonEncode(const StartPluginAuthenticationRequest(acceptsBrowserReturn: true).toJson()),
      ),
    );
    expect(service.startedAcceptsBrowserReturn, isTrue);
  });

  test("use-code POST switches to a code and maps a conflict", () async {
    final service = _FakePluginLifecycleService();
    final handler = PostPluginAuthenticationUseCodeHandler(lifecycleService: service);
    final request = makeRequest("POST", "/plugin/codex/authentication/use-code");

    expect(handler.canHandle(request), isTrue);
    expect((await handler.routeForTest(request)).status, 200);
    expect(service.switchedPluginId, "codex");

    service.error = const PluginAuthenticationConflictException(conflict: _conflict);
    expect((await handler.routeForTest(request)).status, 409);
  });

  test("POST maps unknown plugins and typed conflicts", () async {
    final service = _FakePluginLifecycleService();
    final handler = PostPluginAuthenticationHandler(lifecycleService: service);
    service.error = const PluginManagementPluginNotFoundException(pluginId: "missing");
    final missing = await handler.routeForTest(
      makeRequest("POST", "/plugin/missing/authentication"),
    );
    service.error = const PluginAuthenticationConflictException(conflict: _conflict);
    final conflict = await handler.routeForTest(
      makeRequest("POST", "/plugin/codex/authentication"),
    );

    expect(missing.status, 404);
    expect(conflict.status, 409);
    expect(PluginAuthenticationConflict.fromJson(jsonDecodeMap(conflict.body ?? fail("missing body"))), _conflict);
  });

  test("redirect POST parses bounded URIs and maps typed failures", () async {
    final service = _FakePluginLifecycleService();
    final handler = PostPluginAuthenticationRedirectHandler(lifecycleService: service);
    const request = PluginAuthenticationRedirectRequest(
      redirectUrl: "http://127.0.0.1:43120/callback?code=opaque",
    );
    Future<RelayResponse> send() => handler.routeForTest(
      makeRequest("POST", "/plugin/codex/authentication/redirect", body: jsonEncode(request.toJson())),
    );
    final accepted = await send();
    expect(
      (accepted.status, service.redirectPluginId, service.submittedRedirect),
      (200, "codex", Uri.parse(request.redirectUrl)),
    );
    service.redirectError = const PluginAuthenticationContinuationConflictException(
      reason: PluginAuthenticationContinuationConflictReason.alreadySubmitted,
      conflict: _continuationConflict,
    );
    final conflict = await send();
    expect(conflict.status, 409);
    expect(
      PluginAuthenticationConflict.fromJson(jsonDecodeMap(conflict.body ?? fail("missing body"))),
      _continuationConflict,
    );
    final oversizedUrl = List.filled(PluginAuthenticationRedirectRequest.maxRedirectUrlLength + 1, "x").join();
    expect(
      (await handler.routeForTest(
        makeRequest("POST", "/plugin/codex/authentication/redirect", body: jsonEncode({"redirectUrl": oversizedUrl})),
      )).status,
      400,
    );
  });

  test("a failed redirect keeps the return address out of the log and the answer", () async {
    final log = StringBuffer();
    final sink = Log.sink;
    Log.sink = log.writeln;
    addTearDown(() => Log.sink = sink);
    const address = "http://127.0.0.1:1455/auth/callback?code=made-up-code&state=made-up-state";
    final service = _FakePluginLifecycleService()..redirectError = Exception("Connection refused, uri=$address");

    final response = await PostPluginAuthenticationRedirectHandler(lifecycleService: service).routeForTest(
      makeRequest("POST", "/plugin/codex/authentication/redirect", body: jsonEncode({"redirectUrl": address})),
    );

    expect(response.status, 500);
    expect(log.toString(), contains("plugin authentication redirect failed"));
    expect("$log${response.body}", isNot(anyOf(contains("made-up"), contains("/auth/callback"))));
  });

  test("code POST normalizes pasted codes and maps typed failures", () async {
    final service = _FakePluginLifecycleService();
    final handler = PostPluginAuthenticationCodeHandler(lifecycleService: service);
    Future<RelayResponse> send({required String? body}) => handler.routeForTest(
      makeRequest("POST", "/plugin/codex/authentication/code", body: body),
    );
    String codeBody({required String code}) => jsonEncode(PluginAuthenticationCodeRequest(code: code).toJson());

    final accepted = await send(body: codeBody(code: "  opaque#state\n"));
    expect((accepted.status, service.codePluginId, service.submittedCode), (200, "codex", "opaque#state"));
    final oversizedCode = List.filled(PluginAuthenticationCodeRequest.maxCodeLength + 1, "x").join();
    for (final body in [
      null,
      "{}",
      codeBody(code: " "),
      codeBody(code: "opaque state"),
      codeBody(code: oversizedCode),
    ]) {
      expect((await send(body: body)).status, 400, reason: "body: $body");
    }
    expect(service.submittedCode, "opaque#state");

    service.codeError = const PluginManagementPluginNotFoundException(pluginId: "codex");
    expect((await send(body: codeBody(code: "opaque"))).status, 404);
    service.codeError = const PluginAuthenticationContinuationConflictException(
      reason: PluginAuthenticationContinuationConflictReason.alreadySubmitted,
      conflict: _continuationConflict,
    );
    final conflict = await send(body: codeBody(code: "opaque"));
    expect(conflict.status, 409);
    expect(
      conflict.body,
      isA<String>().having(
        (body) => PluginAuthenticationConflict.fromJson(jsonDecodeMap(body)),
        "conflict",
        _continuationConflict,
      ),
    );
  });

  test("DELETE maps typed unsupported conflicts", () async {
    final service = _FakePluginLifecycleService()
      ..cancelError = const PluginAuthenticationConflictException(conflict: _conflict);
    final response = await DeletePluginAuthenticationHandler(lifecycleService: service).routeForTest(
      makeRequest("DELETE", "/plugin/codex/authentication"),
    );

    expect(response.status, 409);
    expect(PluginAuthenticationConflict.fromJson(jsonDecodeMap(response.body ?? fail("missing body"))), _conflict);
  });
}

const _metadata = PluginManagementMetadata(
  setup: PluginSetupMetadata(
    id: "codex",
    displayName: "Codex",
    state: PluginSetupState.authenticationRequired,
    runtimeVersion: "0.42.0",
    newerRuntimeVersion: null,
    actionHint: "Sign in.",
  ),
  runtimeState: PluginRuntimeState.blocked,
  workState: PluginManagementWorkState.unknown,
  installActivity: PluginInstallActivity.idle,
  installProgress: null,
  authenticationState: PluginAuthenticationState.idle,
  idleTimeoutMins: 0,
  hasIdleTimeoutOverride: false,
  managementCapabilities: {PluginManagementCapability.authentication},
  mcpScopes: null,
  actionHint: "Sign in.",
  failureReason: null,
  accountsSupport: null,
  accountDefaultName: null,
  accountRemovalNotice: null,
  computerAccountEmail: null,
);

const _conflict = PluginAuthenticationConflict(
  pluginId: "codex",
  reasons: [PluginAuthenticationConflictReason.inFlight],
  current: _metadata,
);

const _continuationConflict = PluginAuthenticationConflict(
  pluginId: "codex",
  reasons: [PluginAuthenticationConflictReason.alreadySubmitted],
  current: _metadata,
);

class _FakePluginLifecycleService() implements PluginLifecycleService {
  String? startedPluginId;
  bool? startedAcceptsBrowserReturn;
  String? switchedPluginId;
  String? cancelledPluginId;
  String? redirectPluginId;
  Uri? submittedRedirect;
  String? codePluginId;
  String? submittedCode;
  Object? error;
  Object? cancelError;
  Object? redirectError;
  Object? codeError;

  @override
  Future<PluginAuthenticationChallengeResponse> authenticate({
    required bool acceptsBrowserReturn,
    required PluginSignInTarget target,
    required String pluginId,
  }) async {
    startedPluginId = pluginId;
    startedAcceptsBrowserReturn = acceptsBrowserReturn;
    final currentError = error;
    if (currentError != null) throw currentError;
    return const PluginAuthenticationChallengeResponse.deviceCode(
      verificationUrl: "https://auth.example/device",
      userCode: "ABCD-EFGH",
    );
  }

  @override
  Future<PluginAuthenticationChallengeResponse> useAuthenticationCode({required String pluginId}) async {
    switchedPluginId = pluginId;
    if (error case final currentError?) throw currentError;
    return const PluginAuthenticationChallengeResponse.deviceCode(
      verificationUrl: "https://auth.example/device",
      userCode: "ABCD-EFGH",
    );
  }

  @override
  Future<void> submitAuthenticationRedirect({required String pluginId, required Uri redirectUri}) async {
    redirectPluginId = pluginId;
    submittedRedirect = redirectUri;
    final currentError = redirectError;
    if (currentError != null) throw currentError;
  }

  @override
  Future<void> submitAuthenticationCode({required String pluginId, required String code}) async {
    codePluginId = pluginId;
    submittedCode = code;
    if (codeError case final currentError?) throw currentError;
  }

  @override
  Future<SuccessEmptyResponse> cancelAuthentication({required String pluginId}) async {
    cancelledPluginId = pluginId;
    final currentError = cancelError;
    if (currentError != null) throw currentError;
    return const SuccessEmptyResponse();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
