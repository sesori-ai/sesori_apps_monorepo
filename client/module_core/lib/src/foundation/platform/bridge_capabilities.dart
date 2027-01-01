import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

import "bridge_version.dart";

/// What contracts a connected bridge supports, mapped from the version it
/// reports in [HealthResponse].
///
/// Keeps the version-to-capability policy (which bridge release first speaks a
/// contract) out of the cubits: they read a typed capability here and forward
/// it into their state, instead of parsing the raw version themselves.
@immutable
class const BridgeCapabilities({
  /// Whether the bridge reports loss-aware "restart when idle" holds
  /// (populates `RestartWait`). A legacy bridge only waits a fixed 15 quiet
  /// minutes and never sends `waitingFor`.
  required final bool lossAwareRestart,
}) {
  /// Reads a bridge's capabilities from its reported [health].
  ///
  /// An unparseable version is taken as the oldest supported bridge, so every
  /// capability falls back to what works against any bridge: the safe default
  /// when the version can't be read.
  static BridgeCapabilities fromHealth({required HealthResponse health}) => switch (BridgeVersion.tryParse(
    health.version,
  )) {
    final version? => BridgeCapabilities(lossAwareRestart: version >= BridgeVersion.lossAwareRestart),
    null => const BridgeCapabilities(lossAwareRestart: false),
  };

  @override
  bool operator ==(Object other) => other is BridgeCapabilities && other.lossAwareRestart == lossAwareRestart;

  @override
  int get hashCode => lossAwareRestart.hashCode;
}
