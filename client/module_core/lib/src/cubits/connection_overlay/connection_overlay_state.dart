import "package:freezed_annotation/freezed_annotation.dart";

import "../../capabilities/server_connection/models/connection_status.dart";
import "../../services/models/bridge_restart.dart";

part "connection_overlay_state.freezed.dart";

/// What the app-wide connection banner should display, derived from the
/// connection status and whether the account has a registered bridge.
///
/// The bridge-offline distinction is the reason this is a view-state rather than
/// the raw `ConnectionStatus`: a `ConnectionBridgeOffline` park only warrants the
/// [bridgeOffline] banner when the account actually has a registered bridge. An
/// account that has never registered one parks offline as a normal part of
/// onboarding and must show nothing ([hidden]).
@Freezed()
sealed class ConnectionOverlayState with _$ConnectionOverlayState {
  /// Nothing shown — connected, pre-connection, or a bridge-offline park for an
  /// account that has never registered a bridge (its onboarding owns that
  /// messaging).
  ///
  /// [connected] disambiguates those cases for consumers that need a positive
  /// availability signal (the sessions bar's status dot): `true` only while the
  /// relay↔bridge chain is fully up (`ConnectionConnected`), `false` for the
  /// bannerless offline states.
  const factory hidden({required bool connected}) = ConnectionOverlayHidden;

  /// The relay dropped and auto-reconnect has been running for longer than the
  /// cubit's grace window — shown as a warning banner. Reconnects that resolve
  /// within the grace window never surface this state.
  const factory reconnecting() = ConnectionOverlayReconnecting;

  /// The blocking "connection lost" card with Reconnect / Disconnect actions.
  /// [reason] tells a dropped connection apart from a refused handshake.
  const factory connectionLost({required ConnectionLostReason reason}) = ConnectionOverlayConnectionLost;

  /// The non-blocking bridge-offline banner — shown only when the account has a
  /// registered bridge, so an offline bridge is worth flagging.
  const factory bridgeOffline() = ConnectionOverlayBridgeOffline;

  /// The bridge is offline because [computerName] restarts [app] into an
  /// update this app asked for: a wait, not a disconnect. [slow] once it has
  /// taken longer than a restart usually does.
  const factory bridgeRestarting({
    required String computerName,
    required RestartingApp app,
    required bool slow,
  }) = ConnectionOverlayBridgeRestarting;
}
