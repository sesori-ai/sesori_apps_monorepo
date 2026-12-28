import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show SemanticVersion;

/// Holds the DeepSeek adapter version last seen, from the setup probe or from
/// the running adapter's `initialize`, or null when none is known. Descriptors
/// are immutable declarations, so the one thing they learn lives here. Give
/// each descriptor its own.
final class DeepSeekProbedVersion() {
  SemanticVersion? get version => _version;
  SemanticVersion? _version;

  void record({required SemanticVersion? version}) => _version = version;
}
