import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/secrets_api.dart";

/// The bridge's kept secrets, or why they could not be read.
sealed class const SecretsLoadResult();

final class const SecretsLoaded({required final List<SesoriSecretSummary> secrets}) extends SecretsLoadResult;

/// The bridge predates Settings › Secrets.
final class const SecretsUnsupported() extends SecretsLoadResult;

final class const SecretsLoadFailed() extends SecretsLoadResult;

@lazySingleton
class SecretsRepository({required final SecretsApi _api}) {
  Future<SecretsLoadResult> list() async => switch (await _api.list()) {
    SuccessResponse(:final data) => SecretsLoaded(secrets: data.secrets),
    // COMPATIBILITY 2026-12-14 (v2.0.0): bridges before Settings › Secrets have no `/secrets` route. Remove once
    // every supported bridge has it.
    ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => const SecretsUnsupported(),
    ErrorResponse() => const SecretsLoadFailed(),
  };

  /// Whether the bridge deleted the secret, or already had.
  Future<bool> remove({required String secretId}) async =>
      await _api.remove(request: RemoveSecretRequest(secretId: secretId)) is SuccessResponse;

  /// Whether the bridge took the change. A null [note] leaves it without one.
  Future<bool> update({required String secretId, required String title, required String? note}) async =>
      await _api.update(
        request: UpdateSecretRequest(secretId: secretId, title: title, note: note),
      ) is SuccessResponse;

  /// Whether the bridge took the change.
  Future<bool> setAlwaysAllowed({required String secretId, required bool alwaysAllowed}) async =>
      await _api.setAlwaysAllowed(
        request: SetSecretAlwaysAllowedRequest(secretId: secretId, alwaysAllowed: alwaysAllowed),
      ) is SuccessResponse;
}
