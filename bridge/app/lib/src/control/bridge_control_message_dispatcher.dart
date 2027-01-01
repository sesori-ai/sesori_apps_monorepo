import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/control_channel_client.dart";
import "../services/control_channel_token_service.dart";
import "../services/control_prompt_service.dart";
import "../services/control_unregister_service.dart";
import "../services/desktop_host_update_check_service.dart";
import "../services/desktop_update_restart_service.dart";

/// The single inbound subscriber/decoder for GUI→helper control messages in
/// supervised mode: it owns the one subscription to
/// [ControlChannelClient.inbound], decodes each frame into a [ControlMessage]
/// exactly once, and routes it to the owning service through typed delegate
/// calls. The services keep their own correlation state and outbound send
/// paths — this class sends nothing.
///
/// An undecodable frame is logged and skipped so it can never stall the
/// channel.
/// Helper→GUI variants echoed back have no inbound meaning and are ignored.
class BridgeControlMessageDispatcher({
  required final ControlChannelClient _client,
  required final ControlChannelTokenService _tokenService,
  required final ControlPromptService _promptService,
  required final ControlUnregisterService _unregisterService,
  required final DesktopUpdateRestartService _desktopUpdateRestartService,
  required final DesktopHostUpdateCheckService _desktopHostUpdateCheckService,
  required final Future<void> Function() _shutdown,
}) {
  StreamSubscription<String>? _subscription;

  /// Subscribes to the client's inbound stream. Idempotent — a second call
  /// while already started does nothing.
  void start() {
    _subscription ??= _client.inbound.listen(_handleFrame);
  }

  Future<void> dispose() async {
    // Isolate the cancel so a failure still lets teardown finish.
    try {
      await _subscription?.cancel();
    } on Object catch (error, stackTrace) {
      Log.w("[control][dispatcher] failed to cancel inbound subscription", error, stackTrace);
    }
    _subscription = null;
  }

  void _handleFrame(String frame) {
    final ControlMessage message;
    try {
      message = ControlMessage.fromJson(jsonDecodeMap(frame));
    } on Object catch (error, stackTrace) {
      Log.w("[control][dispatcher] ignoring undecodable control frame", error, stackTrace);
      return;
    }
    switch (message) {
      case ControlTokenResponse(:final id, :final accessToken):
        _tokenService.handleTokenResponse(id: id, accessToken: accessToken);
      case ControlTokenRetryLater(:final id):
        _tokenService.handleTokenRetryLater(id: id);
      case ControlPromptResponse(:final id, :final accepted):
        _promptService.handlePromptResponse(id: id, accepted: accepted);
      case ControlShutdown():
        // The composition root owns graceful teardown + exit. Fire-and-forget:
        // a successful command terminates this process.
        unawaited(_shutdown());
      case ControlUnregisterAndExit():
        // Unregisters then terminates the process; fire-and-forget because the
        // flow ends in a graceful shutdown + exit and owns its own errors.
        unawaited(_unregisterService.handleUnregisterAndExit());
      case ControlUpdateAvailability(:final ready):
        _desktopUpdateRestartService.handleUpdateAvailability(ready: ready);
      case ControlUpdateCheckFinished(:final result):
        _desktopHostUpdateCheckService.handleCheckFinished(result: result);
      case ControlRestartImpactRequest(:final id):
        unawaited(_desktopUpdateRestartService.handleRestartImpactRequest(id: id));
      case ControlRestartWhenIdle():
        unawaited(_desktopUpdateRestartService.handleRestartWhenIdle());
      case ControlCancelScheduledRestart():
        _desktopUpdateRestartService.cancelPendingRestart();
      case ControlTokenRequest():
      case ControlStatus():
      case ControlPromptRequest():
      case ControlRegistered():
      case ControlRestartToUpdate():
      case ControlCheckForUpdates():
      case ControlRestartImpactResponse():
      case ControlUpdateOffer():
        // Helper→GUI variants have no inbound meaning here.
        Log.d("[control][dispatcher] ignoring inbound ${message.runtimeType}");
    }
  }
}
