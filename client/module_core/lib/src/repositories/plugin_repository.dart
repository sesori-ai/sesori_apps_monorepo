import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/plugin_api.dart";
import "../capabilities/relay/relay_client.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";
import "models/catalog_import_result.dart";
import "models/plugin_discovery_snapshot.dart";
import "models/plugin_management_result.dart";

@lazySingleton
class PluginRepository({required final PluginApi _api}) {
  Future<PluginManagementLoadResult> getManagement() async {
    return switch (await _api.getManagement()) {
      SuccessResponse(:final data) => PluginManagementLoadResult.supported(response: data, refreshError: null),
      ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => const PluginManagementLoadResult.unsupported(),
      ErrorResponse(:final error) => PluginManagementLoadResult.failure(error: error),
    };
  }

  Future<PluginManagementMutationResult> command({
    required OnlyComputer computer,
    required String pluginId,
    required PluginLifecycleCommandRequest request,
  }) {
    return _mapMutation(
      future: _api.command(pluginId: pluginId, request: request, computer: computer),
    );
  }

  Future<PluginManagementMutationResult> updateIdleTimeout({
    required OnlyComputer computer,
    required PluginIdleTimeoutUpdateRequest request,
  }) {
    return _mapMutation(
      future: _api.updateIdleTimeout(request: request, computer: computer),
    );
  }

  Future<PluginAuthenticationStartResult> startAuthentication({
    required OnlyComputer computer,
    required String pluginId,
    required PluginAuthenticationTarget target,
  }) async {
    const start = StartPluginAuthenticationRequest(acceptsBrowserReturn: true);
    final response = switch (target) {
      PluginAuthenticationTargetComputer() => _api.startAuthentication(
        pluginId: pluginId,
        request: start,
        computer: computer,
      ),
      PluginAuthenticationTargetNewAccount(:final label) => _api.addAccount(
        pluginId: pluginId,
        request: AddHarnessAccountRequest(label: label, acceptsBrowserReturn: true),
        computer: computer,
      ),
      PluginAuthenticationTargetExistingAccount(:final accountId) => _api.signInAccountAgain(
        pluginId: pluginId,
        accountId: accountId,
        request: start,
        computer: computer,
      ),
    };
    return _mapAuthenticationStart(response: await response);
  }

  Future<PluginAuthenticationStartResult> useAuthenticationCode({
    required OnlyComputer computer,
    required String pluginId,
  }) async => _mapAuthenticationStart(
    response: await _api.useAuthenticationCode(pluginId: pluginId, computer: computer),
  );

  PluginAuthenticationStartResult _mapAuthenticationStart({
    required ApiResponse<PluginAuthenticationChallengeResponse> response,
  }) => switch (response) {
    SuccessResponse(:final data) => _mapAuthenticationChallenge(response: data),
    ErrorResponse(:final error) => PluginAuthenticationStartResult.failed(
      failure: _mapAuthenticationFailure(error: error),
    ),
  };

  Future<HarnessAccountRemoveResult> removeAccount({
    required OnlyComputer computer,
    required String pluginId,
    required String accountId,
  }) async {
    return switch (await _api.removeAccount(pluginId: pluginId, accountId: accountId, computer: computer)) {
      SuccessResponse() ||
      ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => const HarnessAccountRemoveResult.removed(),
      ErrorResponse(
        error: JsonParsingError() ||
            EmptyResponseError() ||
            DartHttpClientError(innerError: TimeoutException() || RelayResponseLostException()),
      ) =>
        const HarnessAccountRemoveResult.uncertain(),
      ErrorResponse(:final error) => HarnessAccountRemoveResult.failure(error: error),
    };
  }

  /// Names the account [label]; answers why it could not, or null once renamed.
  Future<ApiError?> renameAccount({
    required OnlyComputer computer,
    required String pluginId,
    required String accountId,
    required String label,
  }) async {
    return switch (await _api.renameAccount(
      pluginId: pluginId,
      accountId: accountId,
      request: RenameHarnessAccountRequest(label: label),
      computer: computer,
    )) {
      SuccessResponse() => null,
      ErrorResponse(:final error) => error,
    };
  }

  /// How many unarchived sessions use the account, or null when that is
  /// unknown, including on bridges older than the count route (404).
  Future<int?> countAccountSessions({required String pluginId, required String accountId}) async {
    switch (await _api.countAccountSessions(pluginId: pluginId, accountId: accountId)) {
      case SuccessResponse(:final data):
        return data.count;
      case ErrorResponse(:final error):
        logw("Couldn't count the sessions on a harness account", error);
        return null;
    }
  }

  Future<PluginAuthenticationContinuationResult> submitAuthenticationRedirect({
    required OnlyComputer computer,
    required String pluginId,
    required Uri redirectUri,
  }) async {
    final response = await _api.submitAuthenticationRedirect(
      pluginId: pluginId,
      request: PluginAuthenticationRedirectRequest(redirectUrl: redirectUri.toString()),
      computer: computer,
    );
    return _mapAuthenticationContinuation(response: response);
  }

  Future<PluginAuthenticationContinuationResult> submitAuthenticationCode({
    required OnlyComputer computer,
    required String pluginId,
    required String code,
  }) async {
    final response = await _api.submitAuthenticationCode(
      pluginId: pluginId,
      request: PluginAuthenticationCodeRequest(code: code),
      computer: computer,
    );
    return _mapAuthenticationContinuation(response: response);
  }

  PluginAuthenticationContinuationResult _mapAuthenticationContinuation({
    required ApiResponse<SuccessEmptyResponse> response,
  }) {
    return switch (response) {
      SuccessResponse() => const PluginAuthenticationContinuationResult.applied(),
      ErrorResponse(error: NonSuccessCodeError(errorCode: 400)) =>
        const PluginAuthenticationContinuationResult.invalidInput(),
      ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) =>
        const PluginAuthenticationContinuationResult.notFound(),
      ErrorResponse(error: NonSuccessCodeError(errorCode: 409, rawErrorString: final body)) =>
        _mapAuthenticationContinuationConflict(body: body),
      ErrorResponse(
        error: JsonParsingError() ||
            EmptyResponseError() ||
            DartHttpClientError(innerError: TimeoutException() || RelayResponseLostException()),
      ) =>
        const PluginAuthenticationContinuationResult.uncertain(),
      ErrorResponse(:final error) => PluginAuthenticationContinuationResult.request(error: error),
    };
  }

  PluginAuthenticationStartResult _mapAuthenticationChallenge({
    required PluginAuthenticationChallengeResponse response,
  }) {
    final challenge = switch (response) {
      PluginAuthenticationDeviceCodeChallengeResponse(:final verificationUrl, :final userCode) => switch (_httpsUri(
        url: verificationUrl,
      )) {
        final uri? => PluginAuthenticationDeviceCodeChallenge(verificationUri: uri, userCode: userCode),
        null => null,
      },
      PluginAuthenticationBrowserChallengeResponse(:final authorizationUrl, :final expectedCallbackUrl) => () {
        final authorizationUri = _httpsUri(url: authorizationUrl);
        final expectedCallbackUri = Uri.tryParse(expectedCallbackUrl);
        if (authorizationUri == null ||
            expectedCallbackUri == null ||
            !expectedCallbackUri.isAbsolute ||
            expectedCallbackUri.host.isEmpty) {
          return null;
        }
        return PluginAuthenticationBrowserChallenge(
          authorizationUri: authorizationUri,
          expectedCallbackUri: expectedCallbackUri,
        );
      }(),
      PluginAuthenticationPastedCodeChallengeResponse(:final authorizationUrl) => switch (_httpsUri(
        url: authorizationUrl,
      )) {
        final uri? => PluginAuthenticationPastedCodeChallenge(authorizationUri: uri),
        null => null,
      },
      PluginAuthenticationLinkChallengeResponse(:final authorizationUrl, :final matchingCode, :final showsHost) =>
        switch (_httpsUri(
          url: authorizationUrl,
        )) {
          final uri? => PluginAuthenticationLinkChallenge(
            authorizationUri: uri,
            matchingCode: matchingCode,
            showsHost: showsHost,
          ),
          null => null,
        },
      PluginAuthenticationUnknownChallengeResponse() => const PluginAuthenticationUnsupportedChallenge(),
    };
    return challenge == null
        ? PluginAuthenticationStartResult.failed(
            failure: PluginAuthenticationFailure.request(error: ApiError.generic()),
          )
        : PluginAuthenticationStartResult.challenge(challenge: challenge);
  }

  PluginAuthenticationContinuationResult _mapAuthenticationContinuationConflict({required String? body}) {
    final parsed = _parseAuthenticationConflict(body: body);
    switch (parsed) {
      case _AuthenticationConflictParseFailure(:final error):
        return PluginAuthenticationContinuationResult.request(error: error);
      case _AuthenticationConflictParsed(:final conflict):
        for (final reason in conflict.reasons) {
          final rejection = switch (reason) {
            PluginAuthenticationConflictReason.noActive => PluginAuthenticationContinuationRejection.noActive,
            PluginAuthenticationConflictReason.wrongKind => PluginAuthenticationContinuationRejection.wrongKind,
            PluginAuthenticationConflictReason.alreadySubmitted =>
              PluginAuthenticationContinuationRejection.alreadySubmitted,
            PluginAuthenticationConflictReason.inFlight ||
            PluginAuthenticationConflictReason.updating ||
            PluginAuthenticationConflictReason.setupNotRequired ||
            PluginAuthenticationConflictReason.setupNotReady ||
            PluginAuthenticationConflictReason.unsupported ||
            PluginAuthenticationConflictReason.unknown => null,
          };
          if (rejection != null) return PluginAuthenticationContinuationResult.rejected(reason: rejection);
        }
        return PluginAuthenticationContinuationResult.request(
          error: ApiError.nonSuccessCode(errorCode: 409, rawErrorString: body),
        );
    }
  }

  Future<CatalogImportMutationResult> startCatalogImport({
    required OnlyComputer computer,
    required String pluginId,
  }) async {
    return _mapCatalogImportMutation(await _api.startCatalogImport(pluginId: pluginId, computer: computer));
  }

  Future<CatalogImportStatusesResult> getCatalogImportStatuses() async {
    return switch (await _api.getCatalogImportStatuses()) {
      SuccessResponse(:final data) => CatalogImportStatusesResult.supported(statuses: data.statuses),
      ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => const CatalogImportStatusesResult.unsupported(),
      ErrorResponse(:final error) => CatalogImportStatusesResult.failure(error: error),
    };
  }

  CatalogImportMutationResult _mapCatalogImportMutation(ApiResponse<SuccessEmptyResponse> response) {
    return switch (response) {
      SuccessResponse() => const CatalogImportMutationResult.accepted(),
      ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => const CatalogImportMutationResult.notFound(),
      ErrorResponse(error: NonSuccessCodeError(errorCode: 503)) => const CatalogImportMutationResult.unavailable(),
      // A dispatched request whose outcome cannot be proven may well have
      // landed, so it is never reported as an ordinary failure.
      ErrorResponse(
        error: final error &&
            (JsonParsingError() ||
                EmptyResponseError() ||
                DartHttpClientError(innerError: TimeoutException() || RelayResponseLostException())),
      ) =>
        CatalogImportMutationResult.uncertain(error: error),
      ErrorResponse(:final error) => CatalogImportMutationResult.failure(error: error),
    };
  }

  Future<PluginAuthenticationCancelResult> cancelAuthentication({
    required OnlyComputer computer,
    required String pluginId,
  }) async {
    return switch (await _api.cancelAuthentication(pluginId: pluginId, computer: computer)) {
      SuccessResponse() => const PluginAuthenticationCancelResult.success(),
      ErrorResponse(:final error) => PluginAuthenticationCancelResult.failed(
        failure: _mapAuthenticationFailure(error: error),
      ),
    };
  }

  /// Start and cancel share these transport failures. Start may additionally
  /// return update-required after a successfully decoded future challenge.
  PluginAuthenticationFailure _mapAuthenticationFailure({required ApiError error}) {
    return switch (error) {
      NonSuccessCodeError(errorCode: 404) => const PluginAuthenticationFailure.notFound(),
      NonSuccessCodeError(errorCode: 409, rawErrorString: final body) => _mapAuthenticationConflict(body: body),
      // A malformed or empty body, and a timed-out or lost relay response, all
      // leave the bridge's actual state unknown.
      JsonParsingError() || EmptyResponseError() => const PluginAuthenticationFailure.uncertain(),
      DartHttpClientError(innerError: TimeoutException() || RelayResponseLostException()) =>
        const PluginAuthenticationFailure.uncertain(),
      NonSuccessCodeError() ||
      DartHttpClientError() ||
      GenericError() ||
      NotAuthenticatedError() => PluginAuthenticationFailure.request(error: error),
    };
  }

  PluginAuthenticationFailure _mapAuthenticationConflict({required String? body}) {
    return switch (_parseAuthenticationConflict(body: body)) {
      _AuthenticationConflictParsed(:final conflict) =>
        conflict.reasons.contains(PluginAuthenticationConflictReason.unsupported)
            ? const PluginAuthenticationFailure.unsupported()
            : PluginAuthenticationFailure.conflict(conflict: conflict),
      _AuthenticationConflictParseFailure(:final error) => PluginAuthenticationFailure.request(error: error),
    };
  }

  _AuthenticationConflictParseResult _parseAuthenticationConflict({required String? body}) {
    if (body == null) {
      return _AuthenticationConflictParseFailure(
        error: ApiError.nonSuccessCode(errorCode: 409, rawErrorString: null),
      );
    }
    try {
      return _AuthenticationConflictParsed(
        conflict: PluginAuthenticationConflict.fromJson(jsonDecodeMap(body)),
      );
    } on Object catch (error) {
      return _AuthenticationConflictParseFailure(
        error: ApiError.jsonParsing(jsonString: body, innerError: error),
      );
    }
  }

  Future<PluginManagementMutationResult> _mapMutation({
    required Future<ApiResponse<PluginManagementResponse>> future,
  }) async {
    return switch (await future) {
      SuccessResponse(:final data) => PluginManagementMutationResult.success(response: data),
      ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => const PluginManagementMutationResult.notFound(),
      ErrorResponse(error: NonSuccessCodeError(errorCode: 409, rawErrorString: final body)) => _mapConflict(body: body),
      // Management handlers use 503 when a mutation committed but its identity
      // fence moved before they could publish an authoritative response.
      ErrorResponse(error: NonSuccessCodeError(errorCode: 503)) => const PluginManagementMutationResult.uncertain(),
      // A sent mutation whose outcome cannot be proven may have committed;
      // never surface it as a retryable ordinary failure. This covers an
      // undecodable or empty 2xx body and a post-dispatch response loss.
      ErrorResponse(
        error: JsonParsingError() ||
            EmptyResponseError() ||
            DartHttpClientError(innerError: TimeoutException() || RelayResponseLostException()),
      ) =>
        const PluginManagementMutationResult.uncertain(),
      ErrorResponse(:final error) => PluginManagementMutationResult.failure(error: error),
    };
  }

  PluginManagementMutationResult _mapConflict({required String? body}) {
    if (body != null) {
      try {
        return PluginManagementMutationResult.conflict(
          conflict: PluginLifecycleConflict.fromJson(jsonDecodeMap(body)),
        );
      } on Object {
        // The typed failure below is the single observable outcome.
      }
    }
    return PluginManagementMutationResult.failure(
      error: ApiError.nonSuccessCode(errorCode: 409, rawErrorString: body),
    );
  }

  Future<ApiResponse<PluginDiscoverySnapshot>> listPlugins() async {
    final response = await _api.listPlugins();
    return switch (response) {
      SuccessResponse(:final data) => ApiResponse.success(
        PluginDiscoverySnapshot(
          bridgeId: data.bridgeId,
          supportsSessionOptions: data.supportsSessionOptions,
          supportsFileUploads: data.supportsFileUploads,
          supportsSideQuestions: data.supportsSideQuestions,
          // COMPATIBILITY 2026-08-04 (v1.8.0): Discovery responses that omit
          // session-options capability also predate prompt capability, while
          // their sole released OpenCode path already carried fileData parts.
          // Remove this mapping with support for those bridges.
          plugins: [
            for (final plugin in data.plugins)
              if (!data.supportsSessionOptions && plugin.id == legacyMissingPluginId)
                plugin.copyWith(supportsPromptAttachments: true)
              else
                plugin,
          ],
        ),
      ),
      // COMPATIBILITY 2026-07-18 (v1.6.0): Bridges without plugin
      // discovery return 404 and can only target OpenCode. Remove this
      // fallback once those bridges are unsupported.
      ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => ApiResponse.success(
        PluginDiscoverySnapshot(
          bridgeId: null,
          supportsSessionOptions: false,
          supportsFileUploads: false,
          supportsSideQuestions: false,
          plugins: [
            const PluginMetadata(
              id: legacyMissingPluginId,
              displayName: "OpenCode",
              isDefault: true,
              state: PluginLifecycleState.ready,
              actionHint: null,
              failureBlock: null,
              supportsPromptAttachments: true,
              mcpScopes: null,
              failureReason: null,
            ),
          ],
        ),
      ),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }
}

/// Provider pages the user opens must be absolute HTTPS URLs with a host.
Uri? _httpsUri({required String url}) => switch (Uri.tryParse(url)) {
  final uri? when uri.isAbsolute && uri.scheme == "https" && uri.host.isNotEmpty => uri,
  _ => null,
};

sealed class const _AuthenticationConflictParseResult();

final class const _AuthenticationConflictParsed({required final PluginAuthenticationConflict conflict})
    extends _AuthenticationConflictParseResult;

final class const _AuthenticationConflictParseFailure({required final ApiError error})
    extends _AuthenticationConflictParseResult;
