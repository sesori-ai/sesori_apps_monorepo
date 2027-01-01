import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "../services/desktop_update_restart_service.dart";

/// Runs the recurring re-check while a "restart when idle" request waits.
///
/// [DesktopUpdateRestartService] keeps every restart-policy decision; this
/// listener owns only the timer's lifecycle. It watches the service's offer and
/// runs a periodic timer while the offer is [DesktopUpdateOfferRestartWhenIdle],
/// asking the service to look again each tick, and stops the timer once the
/// offer leaves that state.
class DesktopUpdateRestartPollListener({required final DesktopUpdateRestartService _service}) {
  StreamSubscription<DesktopUpdateOffer>? _subscription;
  Timer? _timer;

  void start() {
    if (_subscription != null) return;
    _syncTo(offer: _service.currentOffer);
    _subscription = _service.changes.listen((offer) => _syncTo(offer: offer), onDone: _stop);
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _syncTo({required DesktopUpdateOffer offer}) {
    if (offer is DesktopUpdateOfferRestartWhenIdle) {
      _timer ??= Timer.periodic(
        DesktopUpdateRestartService.checkInterval,
        (_) => unawaited(_service.checkWhileWaiting()),
      );
    } else {
      _stop();
    }
  }

  Future<void> dispose() async {
    _stop();
    await _subscription?.cancel();
  }
}
