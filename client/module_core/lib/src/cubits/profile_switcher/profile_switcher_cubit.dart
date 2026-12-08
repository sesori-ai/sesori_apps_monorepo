import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../repositories/inbox_repository.dart";
import "../../repositories/models/inbox_counts.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/sesori_profile_service.dart";
import "profile_switcher_state.dart";

/// The profile switcher: every Sesori profile on the computer the app works
/// on, each with a badge of what waits in it, and the one open.
///
/// The list and its counts load with Sesori on every connect; the counts the
/// bridge sends for any profile afterwards replace the loaded ones until the
/// list loads again.
class ProfileSwitcherCubit({
  required final SesoriProfileService _profileService,
  required final InboxRepository _inboxRepository,
}) extends Cubit<ProfileSwitcherState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<InboxCounts> _countsSubscription;

  /// The list as it last loaded, whose counts [_sentCounts] refines.
  SesoriState? _loaded;

  /// The waiting count of each profile the bridge sent since [_loaded] loaded.
  final Map<String, int> _sentCounts = {};

  this : super(const ProfileSwitcherState.unavailable()) {
    _onComputer(_profileService.computer.value);
    _computerSubscription = _profileService.computer.skip(1).listen(_onComputer);
    _countsSubscription = _inboxRepository.countChanges.listen(_onCounts);
  }

  /// Opens [profileId], which every profile-scoped screen follows.
  Future<void> select({required String profileId}) => _profileService.select(profileId: profileId);

  void _onComputer(SesoriComputerState computer) {
    if (computer case SesoriComputerReady(:final sesori) when sesori != _loaded) {
      _loaded = sesori;
      _sentCounts.clear();
    }
    _emitFor(computer: computer);
  }

  void _onCounts(InboxCounts counts) {
    _sentCounts[counts.profileId] = counts.questions + counts.todos;
    _emitFor(computer: _profileService.computer.value);
  }

  void _emitFor({required SesoriComputerState computer}) {
    if (isClosed) return;
    emit(switch (computer) {
      SesoriComputerReady(:final sesori, :final openProfile) => ProfileSwitcherState.ready(
        profiles: [
          for (final profile in sesori.profiles)
            profile.copyWith(openCount: _sentCounts[profile.id] ?? profile.openCount),
        ],
        openProfileId: openProfile.id,
      ),
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => const ProfileSwitcherState.unavailable(),
    });
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _countsSubscription.cancel();
    await super.close();
  }
}
