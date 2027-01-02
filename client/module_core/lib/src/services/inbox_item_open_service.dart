import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";

import "../platform/notification_open_request.dart";
import "models/sesori_computer_state.dart";
import "sesori_profile_service.dart";

/// One tap on an Inbox notification. Two taps are never equal, also on the
/// same item. [item] is null for a tap that opens the Inbox alone.
final class InboxItemOpenRequest({required final NotificationOpenInboxItem? item});

/// Keeps the Inbox item a tapped notification names until the home can open
/// it: Sesori on its computer has to load first, which takes a while after a
/// cold start or offline. It opens the item's profile meanwhile.
@lazySingleton
class InboxItemOpenService({required final SesoriProfileService _profileService}) {
  final BehaviorSubject<InboxItemOpenRequest?> _ready = BehaviorSubject.seeded(null);

  InboxItemOpenRequest? _request;
  StreamSubscription<SesoriComputerState>? _computer;
  StreamSubscription<void>? _loads;

  /// The item to open in the open profile, or null while there is none. It
  /// stays until [take] or [drop], so a home that mounts later still gets it.
  ValueStream<InboxItemOpenRequest?> get ready => _ready.stream;

  /// Has the home open the Inbox of [profileId] (the open one, when null), and
  /// [item] in it, on computer [bridgeId] (any, when null), in place of an
  /// earlier request. The user moving to another computer or profile before that
  /// drops it.
  void request({
    required String? profileId,
    required NotificationOpenInboxItem? item,
    required String? bridgeId,
  }) {
    drop();
    final request = InboxItemOpenRequest(item: item);
    var isCurrentState = true;
    var profileOpened = false;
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
      final openId = computer.openProfile.id;
      final wantedId = profileId ?? openId;
      if (!_hasProfile(computer: computer, profileId: wantedId)) {
        // Perhaps added while the app was away, so the list is loaded once more.
        // An item whose profile is gone then too is looked for in the open one,
        // which says that the item is gone. A failed load leaves it waiting.
        if (_loads == null) {
          _loads = _profileService.loads.listen(
            (_) => _openWithoutProfile(request: request, profileId: wantedId, bridgeId: bridgeId),
          );
          unawaited(_profileService.refresh());
        }
      } else if (openId == wantedId) {
        profileOpened = true;
        if (_ready.value != request) _ready.add(request);
      } else if (profileOpened) {
        drop();
      } else {
        profileOpened = true;
        unawaited(_profileService.select(profileId: wantedId));
      }
    });
  }

  void _openWithoutProfile({
    required InboxItemOpenRequest request,
    required String profileId,
    required String? bridgeId,
  }) {
    final computer = _profileService.computer.value;
    if (computer is! SesoriComputerReady || (bridgeId != null && computer.bridgeId != bridgeId)) return;
    if (_ready.value != request && !_hasProfile(computer: computer, profileId: profileId)) {
      _ready.add(request);
    }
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
    unawaited(_loads?.cancel());
    _loads = null;
    _request = null;
    if (_ready.value != null) _ready.add(null);
  }

  @disposeMethod
  Future<void> dispose() async {
    await _computer?.cancel();
    await _loads?.cancel();
    await _ready.close();
  }
}
