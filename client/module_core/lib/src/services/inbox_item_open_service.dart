import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";

import "../platform/notification_open_request.dart";
import "models/sesori_computer_state.dart";
import "sesori_profile_service.dart";

/// One tap on an Inbox notification. Two taps are never equal, also on the
/// same item.
final class InboxItemOpenRequest({required final NotificationOpenInboxItem item});

/// Keeps the Inbox item a tapped notification names until the home can open
/// it: Sesori on its computer has to load first, which takes a while after a
/// cold start or offline. It opens the item's profile meanwhile.
@lazySingleton
class InboxItemOpenService({required final SesoriProfileService _profileService}) {
  final BehaviorSubject<InboxItemOpenRequest?> _ready = BehaviorSubject.seeded(null);

  /// The items on screen, so a tap on one's notification leaves it alone.
  final Set<String> _openItems = {};
  StreamSubscription<SesoriComputerState>? _computer;

  /// The item to open in the open profile, or null while there is none. It
  /// stays until [take] or [drop], so a home that mounts later still gets it.
  ValueStream<InboxItemOpenRequest?> get ready => _ready.stream;

  bool isOpen({required String itemId}) => _openItems.contains(itemId);

  void setOpen({required String itemId, required bool isOpen}) =>
      isOpen ? _openItems.add(itemId) : _openItems.remove(itemId);

  /// Has the home open [item] on computer [bridgeId] (any, when null), in place
  /// of an earlier one. The user moving to another computer or profile before
  /// that drops it.
  void request({required NotificationOpenInboxItem item, required String? bridgeId}) {
    drop();
    final request = InboxItemOpenRequest(item: item);
    var isCurrentState = true;
    var profileOpened = false;
    _computer = _profileService.computer.listen((computer) {
      // Right after a switch it can still be the computer left behind.
      final mayBeOutdated = isCurrentState;
      isCurrentState = false;
      if (computer is! SesoriComputerReady) return;
      if (bridgeId != null && computer.bridgeId != bridgeId) {
        if (!mayBeOutdated) drop();
        return;
      }
      final exists = computer.sesori.profiles.any((profile) => profile.id == item.profileId);
      // An item whose profile is gone is looked for in the open one, which then
      // says that it is gone too.
      if (!exists || computer.openProfile.id == item.profileId) {
        profileOpened = true;
        if (_ready.value != request) _ready.add(request);
      } else if (profileOpened) {
        drop();
      } else {
        profileOpened = true;
        unawaited(_profileService.select(profileId: item.profileId));
      }
    });
  }

  /// Ends [request], which the home opens now. False when a newer tap or the
  /// user moving on ended it before.
  bool take({required InboxItemOpenRequest request}) {
    if (_ready.value != request) return false;
    drop();
    return true;
  }

  /// Forgets the item still to open, if any.
  void drop() {
    unawaited(_computer?.cancel());
    _computer = null;
    if (_ready.value != null) _ready.add(null);
  }

  @disposeMethod
  Future<void> dispose() async {
    await _computer?.cancel();
    await _ready.close();
  }
}
