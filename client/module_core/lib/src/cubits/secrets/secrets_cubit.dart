import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../repositories/secrets_repository.dart";
import "secrets_state.dart";

/// Settings › Secrets: the secrets the bridge keeps, which the user can
/// remove or stop always allowing. Values never reach the app.
class SecretsCubit({required final SecretsRepository _repository}) extends Cubit<SecretsState> {
  this : super(const SecretsLoading()) {
    unawaited(refresh());
  }

  Future<void> refresh() async {
    final result = await _repository.list();
    if (isClosed) return;
    emit(switch (result) {
      SecretsLoaded(:final secrets) => SecretsReady(secrets: secrets, pending: const {}),
      SecretsUnsupported() => const SecretsNeedBridgeUpdate(),
      SecretsLoadFailed() => const SecretsFailed(),
    });
  }

  /// Deletes the secret on the bridge. False when it could not be reached.
  Future<bool> remove({required String secretId}) => _change(
    secretId: secretId,
    send: () => _repository.remove(secretId: secretId),
    apply: ({required ready}) => [
      for (final secret in ready.secrets)
        if (secret.id != secretId) secret,
    ],
  );

  /// Makes later runs with the secret ask for approval again. False when the
  /// bridge could not be reached.
  Future<bool> stopAlwaysAllowing({required String secretId}) => _change(
    secretId: secretId,
    send: () => _repository.setAlwaysAllowed(secretId: secretId, alwaysAllowed: false),
    apply: ({required ready}) => [
      for (final secret in ready.secrets) secret.id == secretId ? secret.copyWith(alwaysAllowed: false) : secret,
    ],
  );

  Future<bool> _change({
    required String secretId,
    required Future<bool> Function() send,
    required List<SesoriSecretSummary> Function({required SecretsReady ready}) apply,
  }) async {
    if (state case final SecretsReady ready when !ready.pending.contains(secretId)) {
      emit(SecretsReady(secrets: ready.secrets, pending: {...ready.pending, secretId}));
    } else {
      return false;
    }
    final sent = await send();
    if (isClosed) return sent;
    if (state case final SecretsReady ready) {
      emit(
        SecretsReady(
          secrets: sent ? apply(ready: ready) : ready.secrets,
          pending: {...ready.pending}..remove(secretId),
        ),
      );
    }
    return sent;
  }
}
