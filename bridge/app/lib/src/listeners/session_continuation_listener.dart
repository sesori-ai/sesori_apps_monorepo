import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../services/session_continuation_service.dart";

/// Forwards [SessionContinuationService.watchTriggers] to the service, one at
/// a time, so a due check and a republish never overlap.
class SessionContinuationListener({required final SessionContinuationService _service}) {
  StreamSubscription<void>? _subscription;
  Future<void> _inFlight = Future<void>.value();

  void start() {
    _subscription ??= _service
        .watchTriggers()
        .asyncMap((trigger) => _inFlight = _handle(trigger: trigger))
        .listen(null);
  }

  Future<void> _handle({required SessionContinuationTrigger trigger}) async {
    try {
      await _service.handle(trigger: trigger);
    } on Object catch (error, stackTrace) {
      Log.w("Quota continuation ${trigger.name} failed", error, stackTrace);
    }
  }

  Future<void> dispose() async {
    unawaited(_subscription?.cancel());
    await _inFlight;
  }
}
