import "dart:convert";

import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/control_channel_client.dart";
import "../foundation/relay_client.dart";

/// Owns ALL outbound status-class control sends in supervised mode: it
/// observes the bridge's live state streams and pushes `status` /
/// `registered` control messages to the GUI over the injected
/// [ControlChannelClient]. Higher layers (the Orchestrator) never call
/// `ControlChannelClient.send` directly.
///
/// Observed triggers — all push-based, no timers:
/// - startup: authentication/registration/relay progress, including server waits;
/// - plugin health: the lifecycle service's ordered eligible-plugin metadata
///   snapshots, reduced to the degraded or failed plugins with their action
///   hints (eligibility is not runtime residency);
/// - relay connection state: [RelayClient.connectionState];
/// - registration success: the auth-subsystem `registrations` stream, mapped
///   to a `registered{bridgeId, identityKey}` push so the GUI can persist a
///   readable copy of the id before any crash/stop (offline-unregister
///   fallback) and register the bridge's identity key with its own refresh
///   token (this bridge holds none);
/// - active-session summary: fed by the Orchestrator's SSE pipeline through
///   [handleProjectsSummary] (the same already-built summary event phones
///   receive), so no second derivation path into the plugin exists;
/// - Desktop update offer: the restart-scheduling service's typed offer
///   broadcasts (`DesktopUpdateRestartService.offerBroadcasts`), pushed as
///   `update_offer` so the GUI shows a waiting restart; the scheduling service
///   keeps no control-channel transport of its own for this;
/// - the control channel's own connection state: after a reconnect the GUI
///   may have missed edge-triggered pushes, so the current snapshot, the
///   `registered` event and the latest update offer are re-sent to converge.
///
/// Sends are best-effort and never throw to callers: status is informational,
/// and a frame lost to a channel blip is repaired by the reconnect re-sync.
/// Consecutive identical status frames are deduped so live state changes are
/// pushed exactly once (no periodic spam).
class ControlStatusNotifier({
  required final ControlChannelClient _client,
  required final Stream<ControlStartupState> _startupState,
  required final String _identityKey,
}) {
  final CompositeSubscription _subscriptions = CompositeSubscription();

  // The relay is genuinely not connected before the orchestrator's first
  // connect attempt. No plugin is reported unhealthy until the replay-latest
  // metadata stream delivers the current value (immediately on subscribe).
  ControlRelayConnectionState _relay = ControlRelayConnectionState.disconnected;
  List<ControlUnhealthyPlugin> _unhealthyPlugins = const [];
  int _activeSessionCount = 0;
  ControlStartupState _startup = ControlStartupState.starting;
  ControlStatus? _lastSentStatus;
  String? _bridgeId;
  DesktopUpdateOffer? _lastOffer;
  bool _started = false;

  /// Subscribes to the observed streams. Idempotent — a second call while
  /// already started does nothing.
  void start() {
    if (_started) return;
    _started = true;
    _startupState
        .listen((state) {
          _startup = state;
          _pushStatus();
        })
        .addTo(_subscriptions);
    _client.connectionState.listen(_handleControlChannelState).addTo(_subscriptions);
  }

  /// Attach live runtime sources once composition completes. Startup status is
  /// already available while authentication is waiting for the network.
  void observeRuntime({
    required Stream<List<PluginMetadata>> pluginMetadata,
    required Stream<RelayConnectionState> relayConnectionState,
    required Stream<String> registrations,
    // Null outside supervised mode, where there is no GUI to hear the offer.
    required Stream<DesktopUpdateOffer>? desktopUpdateOffers,
  }) {
    pluginMetadata.listen(_handlePluginMetadata).addTo(_subscriptions);
    relayConnectionState.listen(_handleRelayConnectionState).addTo(_subscriptions);
    registrations.listen(_handleRegistered).addTo(_subscriptions);
    desktopUpdateOffers?.listen(_handleUpdateOffer).addTo(_subscriptions);
  }

  Future<void> dispose() async {
    // Isolate the cancel so a failure still lets teardown finish.
    try {
      await _subscriptions.cancel();
    } on Object catch (error, stackTrace) {
      Log.w("[control][status] failed to cancel subscriptions", error, stackTrace);
    }
  }

  /// Typed delegate fed by the Orchestrator's SSE pipeline with the
  /// already-built projects-summary event (the same one phones receive), on
  /// startup and whenever the plugin reports project activity changes.
  void handleProjectsSummary({required SesoriProjectsSummary summary}) {
    final count = summary.projects.fold<int>(
      0,
      (total, project) => total + project.activeSessions.length,
    );
    if (count == _activeSessionCount) return;
    _activeSessionCount = count;
    _pushStatus();
  }

  void _handlePluginMetadata(List<PluginMetadata> metadata) {
    // _pushStatus dedupes an unchanged list by value.
    _unhealthyPlugins = _mapPluginMetadata(metadata);
    _pushStatus();
  }

  void _handleRelayConnectionState(RelayConnectionState state) {
    final mapped = _mapRelayState(state);
    if (mapped == _relay) return;
    _relay = mapped;
    _pushStatus();
  }

  void _handleRegistered(String bridgeId) {
    _bridgeId = bridgeId;
    _send(ControlMessage.registered(bridgeId: bridgeId, identityKey: _identityKey));
  }

  /// The scheduling service re-broadcasts on every report, so the offer is
  /// pushed each time without deduping; the reconnect re-sync sends the latest.
  void _handleUpdateOffer(DesktopUpdateOffer offer) {
    _lastOffer = offer;
    _send(ControlMessage.updateOffer(offer: offer));
  }

  /// After a control-channel blip the GUI may have missed edge-triggered
  /// pushes (sends throw while the channel is down), so a reconnect re-sends
  /// the `registered` event and the current status snapshot, bypassing the
  /// dedupe. A clean client dispose closes the state stream without emitting,
  /// so shutdown never triggers a re-sync.
  void _handleControlChannelState(ControlChannelConnectionState state) {
    if (state != ControlChannelConnectionState.connected) return;
    final bridgeId = _bridgeId;
    if (bridgeId != null) {
      _send(ControlMessage.registered(bridgeId: bridgeId, identityKey: _identityKey));
    }
    _pushStatus(force: true);
    final offer = _lastOffer;
    if (offer != null) _send(ControlMessage.updateOffer(offer: offer));
  }

  void _pushStatus({bool force = false}) {
    final status = ControlStatus(
      startup: _startup,
      relay: _relay,
      unhealthyPlugins: _unhealthyPlugins,
      activeSessionCount: _activeSessionCount,
    );
    if (!force && status == _lastSentStatus) return;
    _lastSentStatus = status;
    _send(status);
  }

  /// Best-effort send: status pushes are informational and must never throw
  /// into an observed stream's callback or block the caller.
  void _send(ControlMessage message) {
    try {
      _client.send(frame: jsonEncode(message.toJson()));
    } on ControlChannelNotConnectedException {
      // Expected while the GUI is briefly away; the reconnect re-sync in
      // _handleControlChannelState converges the missed state.
      Log.d("[control][status] channel down — dropping ${message.runtimeType}");
    } on Object catch (error, stackTrace) {
      Log.w("[control][status] failed to send ${message.runtimeType}", error, stackTrace);
    }
  }

  List<ControlUnhealthyPlugin> _mapPluginMetadata(List<PluginMetadata> metadata) => [
    for (final plugin in metadata)
      if (_unhealthyState(plugin.state) case final state?)
        ControlUnhealthyPlugin(
          displayName: plugin.displayName,
          state: state,
          // The plugin's own reason says more than the generic hint.
          actionHint: plugin.failureReason ?? plugin.actionHint,
        ),
  ];

  ControlUnhealthyPluginState? _unhealthyState(PluginLifecycleState state) => switch (state) {
    PluginLifecycleState.degraded => ControlUnhealthyPluginState.degraded,
    PluginLifecycleState.failed => ControlUnhealthyPluginState.failed,
    PluginLifecycleState.ready || PluginLifecycleState.unavailable => null,
  };

  ControlRelayConnectionState _mapRelayState(RelayConnectionState state) {
    return switch (state) {
      RelayConnecting() => ControlRelayConnectionState.connecting,
      RelayConnected() => ControlRelayConnectionState.connected,
      // A displaced-by-another-bridge drop surfaces as a distinct takenOver
      // status so the GUI can offer "take over" instead of a plain outage
      // (ADR A22); the reconnect loop keys its long backoff on the same code.
      RelayDisconnected(closeCode: RelayCloseCodes.bridgeReplaced) => ControlRelayConnectionState.takenOver,
      RelayDisconnected() => ControlRelayConnectionState.disconnected,
    };
  }
}
