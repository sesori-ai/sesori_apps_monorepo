/// One move's hold on the messages to its profile's Sesori, from before its
/// new session is stored until the session was told of the move.
final class SesoriMessageHold();

/// The holds on messages to each profile's Sesori while it moves: messages
/// wait while any hold remains, so Sesori hears of its move before anything
/// else. Each hold is ended only by the move that took it. Held only in
/// this process.
class SesoriMessageHoldTracker() {
  final Map<String, List<SesoriMessageHold>> _holdsByProfile = {};

  /// Starts a hold on [profileId]'s messages for a new move, the newest one.
  SesoriMessageHold hold({required String profileId}) {
    final hold = SesoriMessageHold();
    (_holdsByProfile[profileId] ??= []).add(hold);
    return hold;
  }

  bool isHeld({required String profileId}) => _holdsByProfile[profileId]?.isNotEmpty ?? false;

  /// Ends [hold] once its move's notice went out. The newest move's notice
  /// ends every hold of [profileId], the older moves' with it; an older one
  /// ends only its own. Returns whether the messages may go now.
  bool release({required String profileId, required SesoriMessageHold hold}) {
    final holds = _holdsByProfile[profileId];
    if (holds == null || !holds.contains(hold)) return false;
    if (identical(holds.last, hold)) {
      _holdsByProfile.remove(profileId);
      return true;
    }
    holds.remove(hold);
    return false;
  }

  /// Ends [hold] of a move that failed or was superseded, leaving the other
  /// moves' holds. Returns whether the messages may go now.
  bool abandon({required String profileId, required SesoriMessageHold hold}) {
    final holds = _holdsByProfile[profileId];
    if (holds == null || !holds.remove(hold)) return false;
    if (holds.isNotEmpty) return false;
    _holdsByProfile.remove(profileId);
    return true;
  }
}
