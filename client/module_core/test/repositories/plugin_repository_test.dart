import "dart:async";
import "dart:convert";

import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/plugin_api.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_client.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/repositories/models/plugin_discovery_snapshot.dart";
import "package:sesori_dart_core/src/repositories/models/plugin_management_result.dart";
import "package:sesori_dart_core/src/repositories/plugin_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class MockPluginApi() extends Mock implements PluginApi;

void main() {
  late MockPluginApi api;
  late PluginRepository repository;

  setUpAll(() {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    registerFallbackValue(const PluginLifecycleCommandRequest.enable());
    registerFallbackValue(const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 0));
    registerFallbackValue(const PluginAuthenticationRedirectRequest(redirectUrl: "http://127.0.0.1"));
    registerFallbackValue(const PluginAuthenticationCodeRequest(code: "fallback"));
    registerFallbackValue(const AddHarnessAccountRequest(label: null));
    registerFallbackValue(const StartPluginAuthenticationRequest());
  });

  setUp(() {
    api = MockPluginApi();
    repository = PluginRepository(api: api);
  });

  test("maps the plugin API response to a backend-neutral snapshot", () async {
    const response = PluginListResponse(
      bridgeId: "br_abc12345",
      supportsSessionOptions: true,
      supportsFileUploads: true,
      plugins: [
        PluginMetadata(
          id: "plugin-b",
          displayName: "Plugin B",
          isDefault: false,
          state: PluginLifecycleState.failed,
          actionHint: "Restart the bridge.",
          failureBlock: null,
          mcpScopes: null,
          supportsPromptAttachments: true,
          failureReason: null,
        ),
        PluginMetadata(
          id: "plugin-a",
          displayName: "Plugin A",
          isDefault: true,
          state: PluginLifecycleState.ready,
          actionHint: null,
          failureBlock: null,
          mcpScopes: null,
          failureReason: null,
        ),
      ],
    );
    when(api.listPlugins).thenAnswer((_) async => ApiResponse.success(response));

    final result = await repository.listPlugins();

    expect(
      result,
      isA<SuccessResponse<PluginDiscoverySnapshot>>()
          .having((value) => value.data.bridgeId, "bridgeId", response.bridgeId)
          .having(
            (value) => value.data.supportsSessionOptions,
            "supportsSessionOptions",
            response.supportsSessionOptions,
          )
          .having((value) => value.data.supportsFileUploads, "supportsFileUploads", isTrue)
          .having((value) => value.data.plugins, "plugins", response.plugins),
    );
  });

  test("maps an unsupported discovery route to the legacy OpenCode plugin", () async {
    when(api.listPlugins).thenAnswer(
      (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null)),
    );

    expect(
      await repository.listPlugins(),
      isA<SuccessResponse<PluginDiscoverySnapshot>>()
          .having((value) => value.data.bridgeId, "bridgeId", isNull)
          .having((value) => value.data.supportsSessionOptions, "supportsSessionOptions", isFalse)
          .having((value) => value.data.supportsFileUploads, "supportsFileUploads", isFalse)
          .having(
            (value) => value.data.plugins.single.supportsPromptAttachments,
            "supportsPromptAttachments",
            isTrue,
          )
          .having(
            (value) => value.data.plugins,
            "plugins",
            const [
              PluginMetadata(
                id: legacyMissingPluginId,
                displayName: "OpenCode",
                isDefault: true,
                state: PluginLifecycleState.ready,
                actionHint: null,
                failureBlock: null,
                mcpScopes: null,
                supportsPromptAttachments: true,
                failureReason: null,
              ),
            ],
          ),
    );
  });

  test("preserves legacy OpenCode attachment support when discovery omits capabilities", () async {
    const response = PluginListResponse(
      bridgeId: null,
      supportsSessionOptions: false,
      plugins: [
        PluginMetadata(
          id: legacyMissingPluginId,
          displayName: "OpenCode",
          isDefault: true,
          state: PluginLifecycleState.ready,
          actionHint: null,
          failureBlock: null,
          mcpScopes: null,
          failureReason: null,
        ),
        PluginMetadata(
          id: "codex",
          displayName: "Codex",
          isDefault: false,
          state: PluginLifecycleState.ready,
          actionHint: null,
          failureBlock: null,
          mcpScopes: null,
          failureReason: null,
        ),
      ],
    );
    when(api.listPlugins).thenAnswer((_) async => ApiResponse.success(response));

    final result = await repository.listPlugins() as SuccessResponse<PluginDiscoverySnapshot>;

    expect(result.data.plugins.first.supportsPromptAttachments, isTrue);
    expect(result.data.plugins.last.supportsPromptAttachments, isFalse);
  });

  test("reports no file uploads from a bridge whose listing omits the flag", () async {
    final response = PluginListResponse.fromJson(const {
      "bridgeId": "br_abc12345",
      "supportsSessionOptions": true,
      "plugins": <Object>[],
    });
    when(api.listPlugins).thenAnswer((_) async => ApiResponse.success(response));

    expect(
      await repository.listPlugins(),
      isA<SuccessResponse<PluginDiscoverySnapshot>>().having(
        (value) => value.data.supportsFileUploads,
        "supportsFileUploads",
        isFalse,
      ),
    );
  });

  test("surfaces errors other than an unsupported discovery route", () async {
    final error = ApiError.nonSuccessCode(errorCode: 503, rawErrorString: null);
    when(api.listPlugins).thenAnswer((_) async => ApiResponse.error(error));

    expect(await repository.listPlugins(), ApiResponse<PluginDiscoverySnapshot>.error(error));
  });

  group("getManagement", () {
    test("maps a typed snapshot to supported", () async {
      when(api.getManagement).thenAnswer((_) async => ApiResponse.success(_managementResponse));

      final result = await repository.getManagement();

      expect(
        result,
        isA<PluginManagementLoadResultSupported>()
            .having((r) => r.response, "response", _managementResponse)
            .having((r) => r.refreshError, "refreshError", isNull),
      );
    });

    test("maps an unknown management route to unsupported", () async {
      when(api.getManagement).thenAnswer(
        (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null)),
      );

      expect(await repository.getManagement(), isA<PluginManagementLoadResultUnsupported>());
    });

    test("maps other errors to explicit failure", () async {
      final error = ApiError.nonSuccessCode(errorCode: 503, rawErrorString: null);
      when(api.getManagement).thenAnswer((_) async => ApiResponse.error(error));

      expect(
        await repository.getManagement(),
        isA<PluginManagementLoadResultFailure>().having((r) => r.error, "error", error),
      );
    });
  });

  group("mutations", () {
    test("maps a typed success body", () async {
      when(
        () => api.command(
          pluginId: any(named: "pluginId"),
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(_managementResponse));

      final result = await repository.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.enable(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(
        result,
        isA<PluginManagementMutationResultSuccess>().having((r) => r.response, "response", _managementResponse),
      );
    });

    test("maps an unknown plugin to notFound", () async {
      when(
        () => api.updateIdleTimeout(
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null)));

      final result = await repository.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 30),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(result, isA<PluginManagementMutationResultNotFound>());
    });

    test("parses a typed conflict", () async {
      when(
        () => api.command(
          pluginId: any(named: "pluginId"),
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(
          ApiError.nonSuccessCode(errorCode: 409, rawErrorString: jsonEncode(_conflictJson)),
        ),
      );

      final result = await repository.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(
        result,
        isA<PluginManagementMutationResultConflict>().having((r) => r.conflict.pluginId, "pluginId", "codex").having(
          (r) => r.conflict.reasons,
          "reasons",
          [PluginLifecycleConflictReason.busy],
        ),
      );
    });

    test("maps a malformed conflict body to explicit failure", () async {
      final error = ApiError.nonSuccessCode(errorCode: 409, rawErrorString: "not json");
      when(
        () => api.command(
          pluginId: any(named: "pluginId"),
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(error));

      final result = await repository.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(
        result,
        isA<PluginManagementMutationResultFailure>().having((r) => r.error, "error", error),
      );
    });

    test("maps an undecodable successful mutation body to uncertain", () async {
      when(
        () => api.command(
          pluginId: any(named: "pluginId"),
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.jsonParsing(jsonString: "garbage", innerError: null)));

      final result = await repository.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.refresh(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(result, isA<PluginManagementMutationResultUncertain>());
    });

    test("maps an empty successful mutation body to uncertain", () async {
      when(
        () => api.updateIdleTimeout(
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.emptyResponse()));

      final result = await repository.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "codex"),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(result, isA<PluginManagementMutationResultUncertain>());
    });

    test("maps a bridge-reported uncertain mutation to uncertain", () async {
      when(
        () => api.updateIdleTimeout(
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(
          ApiError.nonSuccessCode(errorCode: 503, rawErrorString: "plugin mutation outcome is uncertain"),
        ),
      );

      final result = await repository.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 30),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(result, isA<PluginManagementMutationResultUncertain>());
    });

    test("maps a post-dispatch response loss to uncertain", () async {
      when(
        () => api.command(
          pluginId: any(named: "pluginId"),
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(
          ApiError.dartHttpClient(TimeoutException("Relay request timed out", const Duration(seconds: 30))),
        ),
      );

      final result = await repository.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(result, isA<PluginManagementMutationResultUncertain>());
    });

    test("maps a socket-close response loss to uncertain", () async {
      when(
        () => api.command(
          pluginId: any(named: "pluginId"),
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(
          ApiError.dartHttpClient(const RelayResponseLostException(message: "Relay socket closed (code=1001)")),
        ),
      );

      final result = await repository.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(result, isA<PluginManagementMutationResultUncertain>());
    });

    test("maps generic mutation errors to explicit failure", () async {
      final error = ApiError.generic();
      when(
        () => api.updateIdleTimeout(
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(error));

      final result = await repository.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 30),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(
        result,
        isA<PluginManagementMutationResultFailure>().having((r) => r.error, "error", error),
      );
    });
  });

  group("accounts", () {
    const challenge = PluginAuthenticationChallengeResponse.deviceCode(
      verificationUrl: "https://auth.example/device",
      userCode: "ABCD-1234",
    );

    test("a new account and a signed-in-again one start on their own routes", () async {
      when(
        () => api.addAccount(
          pluginId: "codex",
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(challenge));
      when(
        () => api.signInAccountAgain(
          request: any(named: "request"),
          pluginId: "codex",
          accountId: "work",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(challenge));

      expect(
        await repository.startAuthentication(
          pluginId: "codex",
          target: const PluginAuthenticationTarget.newAccount(label: "Side"),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartChallenge>(),
      );
      expect(
        await repository.startAuthentication(
          pluginId: "codex",
          target: const PluginAuthenticationTarget.existingAccount(accountId: "work"),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartChallenge>(),
      );

      expect(
        verify(
          () => api.addAccount(
            pluginId: "codex",
            request: captureAny(named: "request"),
            computer: any(named: "computer"),
          ),
        ).captured.single,
        isA<AddHarnessAccountRequest>()
            .having((request) => request.label, "label", "Side")
            .having((request) => request.acceptsBrowserReturn, "acceptsBrowserReturn", isTrue),
      );
      verify(
        () => api.signInAccountAgain(
          request: any(named: "request"),
          pluginId: "codex",
          accountId: "work",
          computer: any(named: "computer"),
        ),
      ).called(1);
      verifyNever(
        () => api.startAuthentication(
          request: any(named: "request"),
          pluginId: any(named: "pluginId"),
          computer: any(named: "computer"),
        ),
      );
    });

    test("reads the session count, and an older bridge's 404 as unknown", () async {
      when(
        () => api.countAccountSessions(pluginId: "codex", accountId: "work"),
      ).thenAnswer((_) async => ApiResponse.success(const HarnessAccountSessionCountResponse(count: 3)));
      expect(await repository.countAccountSessions(pluginId: "codex", accountId: "work"), 3);

      when(
        () => api.countAccountSessions(pluginId: "codex", accountId: "work"),
      ).thenAnswer(
        (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "not found")),
      );
      expect(await repository.countAccountSessions(pluginId: "codex", accountId: "work"), isNull);
    });

    test("maps a removal's outcome", () async {
      Future<HarnessAccountRemoveResult> remove(ApiResponse<SuccessEmptyResponse> response) {
        when(
          () => api.removeAccount(
            pluginId: "codex",
            accountId: "work",
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => response);
        return repository.removeAccount(
          pluginId: "codex",
          accountId: "work",
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
      }

      expect(await remove(ApiResponse.success(const SuccessEmptyResponse())), isA<HarnessAccountRemoveResultRemoved>());
      expect(
        await remove(ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null))),
        isA<HarnessAccountRemoveResultRemoved>(),
      );
      expect(
        await remove(ApiResponse.error(ApiError.dartHttpClient(TimeoutException("lost")))),
        isA<HarnessAccountRemoveResultUncertain>(),
      );
      expect(
        await remove(ApiResponse.error(ApiError.nonSuccessCode(errorCode: 409, rawErrorString: null))),
        isA<HarnessAccountRemoveResultFailure>(),
      );
    });
  });

  group("authentication", () {
    test("maps challenge, unsupported conflict, and response loss", () async {
      when(
        () => api.startAuthentication(
          request: any(named: "request"),
          pluginId: any(named: "pluginId"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          const PluginAuthenticationChallengeResponse.browser(
            authorizationUrl: "https://accounts.example/authorize",
            expectedCallbackUrl: "http://127.0.0.1/callback",
          ),
        ),
      );
      final result = await repository.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      ) as PluginAuthenticationStartChallenge;
      expect(result.challenge, isA<PluginAuthenticationBrowserChallenge>());

      const conflict = PluginAuthenticationConflict(
        pluginId: "codex",
        reasons: [PluginAuthenticationConflictReason.unsupported],
        current: _managementPlugin,
      );
      when(
        () => api.startAuthentication(
          request: any(named: "request"),
          pluginId: any(named: "pluginId"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(
          ApiError.nonSuccessCode(errorCode: 409, rawErrorString: jsonEncode(conflict.toJson())),
        ),
      );
      expect(
        await repository.startAuthentication(
          pluginId: "codex",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartFailed>().having(
          (result) => result.failure,
          "failure",
          isA<PluginAuthenticationFailureUnsupported>(),
        ),
      );

      when(
        () => api.startAuthentication(
          request: any(named: "request"),
          pluginId: any(named: "pluginId"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(
          ApiError.dartHttpClient(const RelayResponseLostException(message: "socket closed")),
        ),
      );
      expect(
        await repository.startAuthentication(
          pluginId: "codex",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartFailed>().having(
          (result) => result.failure,
          "failure",
          isA<PluginAuthenticationFailureUncertain>(),
        ),
      );
    });

    test("a link sign-in keeps its code and takes only an HTTPS page", () async {
      Future<PluginAuthenticationStartResult> start({required String url}) {
        when(
          () => api.startAuthentication(
            request: any(named: "request"),
            pluginId: any(named: "pluginId"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            PluginAuthenticationChallengeResponse.link(
              authorizationUrl: url,
              matchingCode: "WXYZ-AB2C",
              showsHost: true,
            ),
          ),
        );
        return repository.startAuthentication(
          pluginId: "grok",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
      }

      expect(
        await start(url: "https://accounts.example/made-up"),
        isA<PluginAuthenticationStartChallenge>().having(
          (result) => result.challenge,
          "challenge",
          isA<PluginAuthenticationLinkChallenge>()
              .having((challenge) => challenge.authorizationUri, "page", Uri.parse("https://accounts.example/made-up"))
              .having((challenge) => challenge.matchingCode, "code", "WXYZ-AB2C")
              .having((challenge) => challenge.showsHost, "showsHost", isTrue),
        ),
      );
      expect(await start(url: "http://accounts.example/made-up"), isA<PluginAuthenticationStartFailed>());
    });

    test("maps pasted-code challenges and code submissions", () async {
      when(
        () => api.startAuthentication(
          request: any(named: "request"),
          pluginId: any(named: "pluginId"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          const PluginAuthenticationChallengeResponse.pastedCode(authorizationUrl: "https://accounts.example/oauth"),
        ),
      );
      expect(
        await repository.startAuthentication(
          pluginId: "claude",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartChallenge>().having(
          (result) => result.challenge,
          "challenge",
          isA<PluginAuthenticationPastedCodeChallenge>().having(
            (challenge) => challenge.authorizationUri,
            "authorizationUri",
            Uri.parse("https://accounts.example/oauth"),
          ),
        ),
      );

      when(
        () => api.startAuthentication(
          request: any(named: "request"),
          pluginId: any(named: "pluginId"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          const PluginAuthenticationChallengeResponse.pastedCode(authorizationUrl: "http://accounts.example/oauth"),
        ),
      );
      expect(
        await repository.startAuthentication(
          pluginId: "claude",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartFailed>().having(
          (result) => result.failure,
          "failure",
          isA<PluginAuthenticationFailureRequest>(),
        ),
      );

      final responses = <ApiResponse<SuccessEmptyResponse>>[
        ApiResponse.success(const SuccessEmptyResponse()),
        ApiResponse.error(ApiError.nonSuccessCode(errorCode: 400, rawErrorString: null)),
        ApiResponse.error(
          ApiError.nonSuccessCode(
            errorCode: 409,
            rawErrorString: jsonEncode(
              const PluginAuthenticationConflict(
                pluginId: "claude",
                reasons: [PluginAuthenticationConflictReason.alreadySubmitted],
                current: _managementPlugin,
              ).toJson(),
            ),
          ),
        ),
        ApiResponse.error(ApiError.dartHttpClient(const RelayResponseLostException(message: "socket closed"))),
      ];
      when(
        () => api.submitAuthenticationCode(
          pluginId: any(named: "pluginId"),
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => responses.removeAt(0));

      expect(
        await repository.submitAuthenticationCode(
          pluginId: "claude",
          code: "opaque#state",
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationContinuationApplied>(),
      );
      final request =
          verify(
                () => api.submitAuthenticationCode(
                  pluginId: "claude",
                  request: captureAny(named: "request"),
                  computer: any(named: "computer"),
                ),
              ).captured.single
              as PluginAuthenticationCodeRequest;
      expect(request.toJson(), {"code": "opaque#state"});
      expect(
        await repository.submitAuthenticationCode(
          pluginId: "claude",
          code: "opaque#state",
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationContinuationInvalidInput>(),
      );
      expect(
        await repository.submitAuthenticationCode(
          pluginId: "claude",
          code: "opaque#state",
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationContinuationRejected>().having(
          (result) => result.reason,
          "reason",
          PluginAuthenticationContinuationRejection.alreadySubmitted,
        ),
      );
      expect(
        await repository.submitAuthenticationCode(
          pluginId: "claude",
          code: "opaque#state",
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationContinuationUncertain>(),
      );
    });

    test("maps cancellation success and uncertain response loss", () async {
      when(
        () => api.cancelAuthentication(
          pluginId: any(named: "pluginId"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
      expect(
        await repository.cancelAuthentication(
          pluginId: "codex",
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationCancelSuccess>(),
      );

      when(
        () => api.cancelAuthentication(
          pluginId: any(named: "pluginId"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.emptyResponse()));
      expect(
        await repository.cancelAuthentication(
          pluginId: "codex",
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationCancelFailed>().having(
          (result) => result.failure,
          "failure",
          isA<PluginAuthenticationFailureUncertain>(),
        ),
      );
    });

    test("maps typed authentication conflicts and malformed conflict bodies", () async {
      const conflict = PluginAuthenticationConflict(
        pluginId: "codex",
        reasons: [PluginAuthenticationConflictReason.alreadySubmitted, PluginAuthenticationConflictReason.inFlight],
        current: _managementPlugin,
      );
      when(
        () => api.cancelAuthentication(
          pluginId: any(named: "pluginId"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(
          ApiError.nonSuccessCode(errorCode: 409, rawErrorString: jsonEncode(conflict.toJson())),
        ),
      );
      expect(
        await repository.cancelAuthentication(
          pluginId: "codex",
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationCancelFailed>().having(
          (result) => result.failure,
          "failure",
          isA<PluginAuthenticationFailureConflict>().having((failure) => failure.conflict, "conflict", conflict),
        ),
      );
      final redirectUri = Uri.parse("http://127.0.0.1/callback?code=opaque");
      when(
        () => api.submitAuthenticationRedirect(
          pluginId: "codex",
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(
          ApiError.nonSuccessCode(errorCode: 409, rawErrorString: jsonEncode(conflict.toJson())),
        ),
      );
      expect(
        await repository.submitAuthenticationRedirect(
          pluginId: "codex",
          redirectUri: redirectUri,
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationContinuationRejected>().having(
          (result) => result.reason,
          "reason",
          PluginAuthenticationContinuationRejection.alreadySubmitted,
        ),
      );

      when(
        () => api.startAuthentication(
          request: any(named: "request"),
          pluginId: any(named: "pluginId"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 409, rawErrorString: "not-json")),
      );
      expect(
        await repository.startAuthentication(
          pluginId: "codex",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartFailed>().having(
          (result) => result.failure,
          "failure",
          isA<PluginAuthenticationFailureRequest>().having(
            (failure) => failure.error,
            "error",
            isA<JsonParsingError>(),
          ),
        ),
      );
    });
  });
}

const _managementPlugin = PluginManagementMetadata(
  setup: PluginSetupMetadata(
    id: "codex",
    displayName: "Codex",
    state: PluginSetupState.ready,
    runtimeVersion: "0.42.0",
    newerRuntimeVersion: null,
    actionHint: null,
  ),
  runtimeState: PluginRuntimeState.active,
  workState: PluginManagementWorkState.busy,
  installActivity: PluginInstallActivity.idle,
  installProgress: null,
  idleTimeoutMins: 30,
  hasIdleTimeoutOverride: false,
  managementCapabilities: {
    PluginManagementCapability.lifecycle,
    PluginManagementCapability.setupRefresh,
    PluginManagementCapability.idleTimeout,
  },
  mcpScopes: null,
  actionHint: null,
  failureReason: null,
  accountsSupport: null,
  accountDefaultName: null,
  accountRemovalNotice: null,
  computerAccountEmail: null,
);

const _managementResponse = PluginManagementResponse(
  snapshotToken: "snapshot-token",
  bridgeId: "br_abc12345",
  defaultPluginId: "codex",
  defaultIdleTimeoutMins: 30,
  plugins: [_managementPlugin],
);

const _conflictJson = {
  "pluginId": "codex",
  "reasons": ["busy"],
  "current": {
    "setup": {"id": "codex", "displayName": "Codex", "state": "ready", "actionHint": null},
    "runtimeState": "active",
    "workState": "busy",
    "idleTimeoutMins": 30,
    "hasIdleTimeoutOverride": false,
    "managementCapabilities": ["lifecycle", "setupRefresh", "idleTimeout"],
  },
};
