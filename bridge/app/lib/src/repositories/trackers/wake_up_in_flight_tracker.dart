import "../models/session_notice.dart";
import "../models/session_wake_up.dart";

/// A one-shot whose command ran, with the notice that carries its result.
typedef UnsentWakeUp = ({StoredSessionWakeUp wakeUp, SessionNotice notice});

/// The wake-ups whose current time is being delivered, or whose command
/// waits for the user's answer before it runs. The wake-up service starts
/// and finishes each; the adoption into duties leaves one in flight alone
/// until it finishes, so its current time is delivered or settled once and
/// only its later times move to a duty. Held only in this process: a
/// restart leaves nothing in flight.
///
/// It also keeps the notice of each one-shot whose command ran, until that
/// notice is sent.
// ponytail: in memory, so a restart loses a kept notice, as it loses a running command's; store it if that matters.
class WakeUpInFlightTracker() {
  final Set<String> _wakeUpIds = {};
  final Map<String, UnsentWakeUp> _unsent = {};

  List<UnsentWakeUp> get unsent => _unsent.values.toList();

  /// Marks [wakeUpId] in flight; false when it already was.
  bool start({required String wakeUpId}) => _wakeUpIds.add(wakeUpId);

  void finish({required String wakeUpId}) => _wakeUpIds.remove(wakeUpId);

  bool isInFlight({required String wakeUpId}) => _wakeUpIds.contains(wakeUpId);

  void keepUnsent({required UnsentWakeUp unsent}) => _unsent[unsent.wakeUp.id] = unsent;

  bool isUnsent({required String wakeUpId}) => _unsent.containsKey(wakeUpId);

  /// Forgets the kept notice of [sessionId]'s [wakeUpId]; false when there
  /// was none.
  bool removeUnsent({required String wakeUpId, required String sessionId}) =>
      _unsent[wakeUpId]?.wakeUp.sessionId == sessionId && _unsent.remove(wakeUpId) != null;
}
