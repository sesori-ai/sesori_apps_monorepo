import "dart:async";

import "../services/low_disk_space_service.dart";

/// Checks the free disk space at start, then [interval] after each check.
class LowDiskSpaceTimerListener({required final LowDiskSpaceService _service}) {
  static const Duration interval = Duration(minutes: 5);

  Timer? _timer;
  Future<void>? _tick;
  bool _disposed = false;

  void start() {
    _tick = _run();
  }

  Future<void> _run() async {
    await _service.check();
    if (!_disposed) _timer = Timer(interval, () => _tick = _run());
  }

  Future<void> dispose() async {
    _disposed = true;
    _timer?.cancel();
    await _tick;
  }
}
