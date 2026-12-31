import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/secrets_api.dart";
import "../capabilities/server_connection/request_computer.dart";

/// The bridge's kept secrets, or why they could not be read.
sealed class const SecretsLoadResult();

final class const SecretsLoaded({required final List<SesoriSecretSummary> secrets}) extends SecretsLoadResult;

/// The bridge predates Settings › Secrets.
final class const SecretsUnsupported() extends SecretsLoadResult;

final class const SecretsLoadFailed() extends SecretsLoadResult;

/// What became of a new name or note.
enum SecretUpdateResult() {
  saved,

  /// The bridge doesn't accept the name or note.
  refused,

  /// The bridge could not be reached, or didn't confirm the change.
  failed,
}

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
  Future<bool> remove({required OnlyComputer computer, required String secretId}) async => await _api.remove(
    request: RemoveSecretRequest(secretId: secretId),
    computer: computer,
  ) is SuccessResponse;

  /// Names the secret and sets its note: null keeps what it has, an empty
  /// note takes it away.
  Future<SecretUpdateResult> update({
    required OnlyComputer computer,
    required String secretId,
    required String? title,
    required String? note,
  }) async => switch (await _api.update(
    request: UpdateSecretRequest(secretId: secretId, title: title, note: note),
    computer: computer,
  )) {
    SuccessResponse() => SecretUpdateResult.saved,
    ErrorResponse(error: NonSuccessCodeError(errorCode: 400)) => SecretUpdateResult.refused,
    ErrorResponse() => SecretUpdateResult.failed,
  };

  /// Whether the bridge took the change.
  Future<bool> setAlwaysAllowed({
    required OnlyComputer computer,
    required String secretId,
    required bool alwaysAllowed,
  }) async => await _api.setAlwaysAllowed(
    request: SetSecretAlwaysAllowedRequest(secretId: secretId, alwaysAllowed: alwaysAllowed),
    computer: computer,
  ) is SuccessResponse;

  /// Whether the bridge took the change. Goes out as full seconds, rounded up:
  /// cut, a picked end would fall into the minute before it.
  Future<bool> allowForTime({
    required OnlyComputer computer,
    required String secretId,
    required Duration time,
  }) async => await _api.allowForTime(
    request: AllowSecretForTimeRequest(
      secretId: secretId,
      seconds: (time.inMicroseconds / Duration.microsecondsPerSecond).ceil(),
    ),
    computer: computer,
  ) is SuccessResponse;
}
