import "package:sesori_shared/sesori_shared.dart";

sealed class const SecretsState();

final class const SecretsLoading() extends SecretsState;

final class const SecretsReady({
  required final List<SesoriSecretSummary> secrets,

  /// The secrets with a change on its way to the bridge.
  required final Set<String> pending,
}) extends SecretsState;

/// The bridge predates Settings › Secrets.
final class const SecretsNeedBridgeUpdate() extends SecretsState;

final class const SecretsFailed() extends SecretsState;
