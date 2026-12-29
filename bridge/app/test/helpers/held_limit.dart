import "dart:async";

/// Holds back the timers of one length that [run] starts, until [expire], so
/// a test decides when a limit passes instead of a slow computer.
class HeldLimit({final Duration length = const Duration(minutes: 7)}) {
  final List<({Timer timer, void Function() onTime})> _held = [];

  T run<T>(T Function() body) => runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      createTimer: (self, parent, zone, duration, onTime) {
        if (duration != length) return parent.createTimer(zone, duration, onTime);
        final timer = parent.createTimer(zone, const Duration(hours: 1), onTime);
        _held.add((timer: timer, onTime: onTime));
        return timer;
      },
    ),
  );

  /// Lets the limit pass for all that still wait for it, in their order.
  void expire() {
    for (final (:timer, :onTime) in [..._held]) {
      if (!timer.isActive) continue;
      timer.cancel();
      onTime();
    }
    _held.clear();
  }
}
