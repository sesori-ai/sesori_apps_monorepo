import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart" show RelayCloseCodes;

import "../foundation/relay_client.dart";
import "../runtime/terminal_failure_reporter.dart";

/// Tells the person at a quiet terminal when a running bridge has been unable to
/// reach Sesori for [_checksBeforeReport] checks, and when it is back.
class OfflineTerminalListener({
  required final Stream<RelayConnectionState> _connectionState,
  required final TerminalFailureReporter _reporter,
  required final Clock _clock,
}) {
  static const _checkInterval = Duration(seconds: 30);

  /// Five minutes.
  static const _checksBeforeReport = 10;

  StreamSubscription<RelayConnectionState>? _subscription;
  Timer? _timer;
  bool _reported = false;

  /// Counts as offline until the first connection.
  void start() {
    _subscription = _connectionState.listen(_onConnectionState);
    _startCounting();
  }

  Future<void> dispose() async {
    _stopCounting();
    await _subscription?.cancel();
  }

  void _onConnectionState(RelayConnectionState state) {
    switch (state) {
      case RelayConnecting():
        break;
      case RelayConnected():
        _stopCounting();
        if (_reported) _reporter.reportBackOnline();
        _reported = false;
      case RelayDisconnected(closeCode: RelayCloseCodes.bridgeReplaced):
        // Sesori was reached, and the takeover has its own warning.
        _stopCounting();
      case RelayDisconnected():
        _startCounting();
    }
  }

  void _startCounting() {
    if (_timer != null || _reported) return;
    var checks = 0;
    var lastCheck = _clock.now();
    _timer = Timer.periodic(_checkInterval, (_) {
      final now = _clock.now();
      // A check that comes far too late means the computer slept.
      final slept = now.difference(lastCheck) > _checkInterval * 2;
      lastCheck = now;
      checks = slept ? 0 : checks + 1;
      if (checks < _checksBeforeReport) return;
      _stopCounting();
      _reported = true;
      _reporter.reportOffline();
    });
  }

  void _stopCounting() {
    _timer?.cancel();
    _timer = null;
  }
}
