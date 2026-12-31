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

  /// The items on screen, the one in front last.
  final List<String> _openItems = [];
  InboxItemOpenRequest? _request;
  StreamSubscription<SesoriComputerState>? _computer;

  /// The item to open in the open profile, or null while there is none. It
  /// stays until [take] or [drop], so a home that mounts later still gets it.
  ValueStream<InboxItemOpenRequest?> get ready => _ready.stream;

  /// Whether the page or To-do [itemId] is on screen with no other over it.
  bool isInFront({required String itemId}) => _openItems.lastOrNull == itemId;

  void setOpen({required String itemId, required bool isOpen}) {
    if (isOpen) return _openItems.add(itemId);
    final index = _openItems.lastIndexOf(itemId);
    if (index >= 0) _openItems.removeAt(index);
  }

  /// Has the home open [item] on computer [bridgeId] (any, when null), in place
  /// of an earlier one. The user moving to another computer or profile before
  /// that drops it.
  void request({required NotificationOpenInboxItem item, required String? bridgeId}) {
    drop();
    final request = InboxItemOpenRequest(item: item);
    var isCurrentState = true;
    var profileOpened = false;
    var reloaded = false;
    _request = request;
    _computer = _profileService.computer.listen((computer) {
      // Right after a switch it can still be the computer left behind.
      final mayBeOutdated = isCurrentState;
      isCurrentState = false;
      if (computer is! SesoriComputerReady) return;
      if (bridgeId != null && computer.bridgeId != bridgeId) {
        if (!mayBeOutdated) drop();
        return;
      }
      if (!_hasProfile(computer: computer, profileId: item.profileId)) {
        // Perhaps added while the app was away, so the list is loaded once more.
        if (!reloaded) {
          reloaded = true;
          unawaited(_openWithoutProfile(request: request));
        }
      } else if (computer.openProfile.id == item.profileId) {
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

  /// Loads the profiles again. An item whose profile is gone is then looked for
  /// in the open one, which says that the item is gone too.
  Future<void> _openWithoutProfile({required InboxItemOpenRequest request}) async {
    await _profileService.refresh();
    final computer = _profileService.computer.value;
    if (_request != request || computer is! SesoriComputerReady) return;
    if (!_hasProfile(computer: computer, profileId: request.item.profileId)) _ready.add(request);
  }

  static bool _hasProfile({required SesoriComputerReady computer, required String profileId}) =>
      computer.sesori.profiles.any((profile) => profile.id == profileId);

  /// Ends [request], which the home opens now. False when a newer tap or the
  /// user moving on ended it before.
  bool take({required InboxItemOpenRequest request}) {
    if (_request != request) return false;
    drop();
    return true;
  }

  /// Forgets the item still to open, if any.
  void drop() {
    unawaited(_computer?.cancel());
    _computer = null;
    _request = null;
    if (_ready.value != null) _ready.add(null);
  }

  @disposeMethod
  Future<void> dispose() async {
    await _computer?.cancel();
    await _ready.close();
  }
}
