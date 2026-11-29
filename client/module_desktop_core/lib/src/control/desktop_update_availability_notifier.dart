import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../foundation/control_channel_server.dart";
import "../foundation/models/desktop_update_state.dart";
import "../repositories/control_command_repository.dart";
import "../services/desktop_update_service.dart";

/// Tells the supervised helper which verified update Desktop could restart
/// into: once each time a helper connects, then on every update-state change
/// while it stays connected. Repeats are harmless to the helper.
@lazySingleton
class DesktopUpdateAvailabilityNotifier({
  required final ControlChannelServer _server,
  required final DesktopUpdateService _updateService,
  required final ControlCommandRepository _repository,
}) {
  StreamSubscription<DesktopUpdateState>? _subscription;

  void start() {
    _subscription ??= _server.helperConnectionStream
        .switchMap((connected) => connected ? _updateService.states : const Stream<DesktopUpdateState>.empty())
        .listen(_report);
  }

  @disposeMethod
  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  void _report(DesktopUpdateState state) {
    try {
      _repository.reportUpdateAvailability(state: state);
    } on ControlHelperNotConnectedException catch (error, stackTrace) {
      // The helper dropped between the connection change and this send; the
      // next connect reports the current state again.
      logw("Could not report the desktop update to a helper that just disconnected", error, stackTrace);
    }
  }
}
