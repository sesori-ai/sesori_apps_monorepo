/// The wake-ups whose current time is being delivered, or whose command
/// waits for the user's answer before it runs. The wake-up service starts
/// and finishes each; the adoption into duties leaves one in flight alone
/// until it finishes, so its current time is delivered or settled once and
/// only its later times move to a duty. Held only in this process: a
/// restart leaves nothing in flight.
class WakeUpInFlightTracker() {
  final Set<String> _wakeUpIds = {};

  /// Marks [wakeUpId] in flight; false when it already was.
  bool start({required String wakeUpId}) => _wakeUpIds.add(wakeUpId);

  void finish({required String wakeUpId}) => _wakeUpIds.remove(wakeUpId);

  bool isInFlight({required String wakeUpId}) => _wakeUpIds.contains(wakeUpId);
}
