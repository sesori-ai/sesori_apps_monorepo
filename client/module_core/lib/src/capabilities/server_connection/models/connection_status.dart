import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../server_connection_config.dart";

part "connection_status.freezed.dart";

@Freezed()
sealed class ConnectionStatus with _$ConnectionStatus {
  /// No config, not connected at all.
  const factory disconnected() = ConnectionDisconnected;

  /// SSE stream alive, heartbeats flowing.
  const factory connected({
    required ServerConnectionConfig config,
    required HealthResponse health,
  }) = ConnectionConnected;

  /// A relay connection attempt is in progress. Automatic retries use bounded
  /// exponential backoff; manual and lifecycle attempts may be immediate.
  /// UI stays as-is — no overlay yet.
  const factory reconnecting({
    required ServerConnectionConfig config,
  }) = ConnectionReconnecting;

  /// Automatic reconnect is paused or stopped (for example, while the app is
  /// backgrounded, authentication is missing, or the relay close is terminal).
  /// Overlay shows with Reconnect / Disconnect actions.
  /// [reason] tells a dropped connection from a refused handshake, which the
  /// app does not retry on its own.
  const factory connectionLost({
    required ServerConnectionConfig config,
    @Default(ConnectionLostReason.dropped) ConnectionLostReason reason,
  }) = ConnectionLost;

  /// Relay connection is active but the bridge (desktop process) is offline.
  /// Non-blocking — user can still view the app but cannot interact with sessions.
  /// Transitions back to [ConnectionConnected] when the bridge comes back online.
  /// No bridge answers in this state, so it carries no health; the last
  /// reported health stays on `ConnectionService.lastHealth`.
  const factory bridgeOffline({
    required ServerConnectionConfig config,
  }) = ConnectionBridgeOffline;
}

/// Why automatic reconnecting stopped.
enum ConnectionLostReason() {
  /// The relay connection dropped or can't be reached right now.
  dropped,

  /// The computer rejected this device, or its answer failed verification.
  secureConnectionRefused,

  /// The computer answered without the signed handshake and needs an update.
  computerNeedsUpdate,
}

extension ConnectionStatusTarget on ConnectionStatus {
  /// The computer this connection targets: the pinned bridge id, or the one
  /// the relay routed an unpinned connection to. `null` while disconnected or
  /// before an unpinned connection has reached a bridge.
  String? get targetBridgeId => switch (this) {
    ConnectionDisconnected() => null,
    ConnectionConnected(:final config) ||
    ConnectionReconnecting(:final config) ||
    ConnectionLost(:final config) ||
    ConnectionBridgeOffline(:final config) => config.bridgeId,
  };
}
