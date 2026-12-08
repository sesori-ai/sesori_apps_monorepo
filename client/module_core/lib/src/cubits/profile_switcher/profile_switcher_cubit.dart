import "dart:async";

import "package:bloc/bloc.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../repositories/inbox_repository.dart";
import "../../repositories/models/inbox_counts.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/sesori_profile_service.dart";
import "profile_switcher_state.dart";

/// The profile switcher: every Sesori profile on the computer the app works
/// on, each with a badge of what waits in it, and the one open.
///
/// The list and its counts load with Sesori on every connect. The counts the
/// bridge sends for any profile afterwards are newer, so they win until the
/// next connect, which also loads again what was missed while away.
class ProfileSwitcherCubit({
  required final SesoriProfileService _profileService,
  required final InboxRepository _inboxRepository,
  required final ConnectionService _connectionService,
}) extends Cubit<ProfileSwitcherState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<InboxCounts> _countsSubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;

  /// The waiting count of each profile the bridge sent since this connect.
  final Map<String, int> _sentCounts = {};

  this : super(const ProfileSwitcherState.unavailable()) {
    _emitFor(computer: _profileService.computer.value);
    _computerSubscription = _profileService.computer.skip(1).listen((computer) => _emitFor(computer: computer));
    _countsSubscription = _inboxRepository.countChanges.listen(_onCounts);
    // Counts sent while the app was away are not replayed; Sesori's reload on
    // connect brings them.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => _onConnected());
  }

  /// Opens [profileId], which every profile-scoped screen follows.
  Future<void> select({required String profileId}) => _profileService.select(profileId: profileId);

  void _onConnected() {
    _sentCounts.clear();
    _emitFor(computer: _profileService.computer.value);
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
    await _statusSubscription.cancel();
    await super.close();
  }
}
