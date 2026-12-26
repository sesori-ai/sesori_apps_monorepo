import "package:sesori_shared/sesori_shared.dart";

sealed class const SecretsState();

final class const SecretsLoading() extends SecretsState;

final class const SecretsReady({
  required final List<SesoriSecretSummary> secrets,

  /// The change on its way to the bridge, by secret id.
  required final Map<String, SecretChange> pending,
}) extends SecretsState;

/// The bridge predates Settings › Secrets.
final class const SecretsNeedBridgeUpdate() extends SecretsState;

final class const SecretsFailed() extends SecretsState;

/// A change to one secret the user made in Settings › Secrets.
enum SecretChange() {
  /// Whether its runs ask for approval or go ahead.
  permission,

  /// Its name and note.
  label,
  removal,
}
