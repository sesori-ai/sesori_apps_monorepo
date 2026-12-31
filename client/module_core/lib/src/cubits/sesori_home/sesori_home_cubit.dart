import "dart:async";

import "package:bloc/bloc.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../logging/logging.dart";
import "../../repositories/inbox_repository.dart";
import "../../repositories/models/inbox_counts.dart";
import "../../repositories/models/skill_share_undo.dart";
import "../../repositories/sesori_setup_store.dart";
import "../../services/inbox_item_open_service.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/sesori_chat_service.dart";
import "../../services/sesori_profile_service.dart";
import "sesori_home_state.dart";

/// Sesori's home: follows Sesori on the computer the app works on, through
/// computer switches, profile switches and bridge updates, and counts what
/// waits in the open profile's Questions and To-dos.
class SesoriHomeCubit({
  required final SesoriProfileService _profileService,
  required final InboxRepository _inboxRepository,
  required final ConnectionService _connectionService,
  required final SesoriSetupStore _setupStore,
  required final SesoriChatService _chatService,
  required final InboxItemOpenService _inboxItemOpenService,
}) extends Cubit<SesoriHomeState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<InboxCounts> _countsSubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;

  this
    : super(
        _toHomeState(
          computer: _profileService.computer.value,
          previous: null,
          setupUnconfirmed: !_setupStore.hasChatOpened,
        ),
      ) {
    if (state is SesoriHomeChat) unawaited(_setupStore.markChatOpened());
    _computerSubscription = _profileService.computer.skip(1).listen(_onComputer);
    _countsSubscription = _inboxRepository.countChanges.listen(_applyCounts);
    // Count changes sent while the app was away are not replayed.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => unawaited(_loadCounts()));
    unawaited(_loadCounts());
  }

  /// Asks to show the chat, such as when the person taps one of its
  /// notifications.
  Stream<void> get chatRequests => _chatService.showRequests;

  /// Tells which session's chat [home] shows, null while it shows something
  /// else, so that chat's notifications stay quiet.
  void setChatInFront({required SesoriChatHome home, required String? sessionId}) =>
      _chatService.setInFront(home: home, sessionId: sessionId);

  /// Forgets what [home] showed once it is gone.
  void removeHome({required SesoriChatHome home}) => _chatService.removeHome(home: home);

  /// The Inbox item of the open profile to open, such as when the person taps
  /// its notification, or null while there is none.
  ValueStream<InboxItemOpenRequest?> get inboxItemRequests => _inboxItemOpenService.ready;

  /// Ends [request], which the home opens now; false when it ended before.
  bool takeInboxItem({required InboxItemOpenRequest request}) => _inboxItemOpenService.take(request: request);

  /// Forgets the item still to open: the person moved on.
  void dropInboxItem() => _inboxItemOpenService.drop();

  /// Tells whether the page or To-do [itemId] is on screen, so a tap on its
  /// notification leaves it alone.
  void setInboxItemOpen({required String itemId, required bool isOpen}) =>
      _inboxItemOpenService.setOpen(itemId: itemId, isOpen: isOpen);

  /// Loads Sesori's state on the computer again, such as after a failed load
  /// or once harness settings close.
  Future<void> refresh() => _profileService.refresh();

  /// Sets Sesori up on the harness [pluginId], with its first profile named
  /// [profileName]. The chat opens once the computer reports Sesori set up; a
  /// failure is shown on the first run.
  Future<void> setUp({required String profileName, required String pluginId}) async {
    final current = state;
    if (current is! SesoriHomeFirstRun || current.setup is SesoriFirstRunSettingUp) return;
    emit(current.copyWith(setup: SesoriFirstRunSetup.settingUp(pluginId: pluginId)));
    final response = await _profileService.setUp(profileName: profileName, pluginId: pluginId);
    if (isClosed) return;
    if (response case ErrorResponse(:final error)) {
      logw("Could not set Sesori up on $pluginId", error);
      final now = state;
      // Only the attempt still shown as setting up fails; a reconnect may
      // have reset the screen since.
      if (now is SesoriHomeFirstRun && now.setup == SesoriFirstRunSetup.settingUp(pluginId: pluginId)) {
        emit(now.copyWith(setup: SesoriFirstRunSetup.failed(pluginId: pluginId)));
      }
    }
  }

  /// Undoes Sesori sharing the skill [skillId] of the open profile with
  /// everyone. What came of it, for the card to say.
  Future<SkillShareUndo> undoSkillShare({required String skillId}) async {
    // The chat that shows the card is the open profile's.
    final current = state;
    if (current is! SesoriHomeChat) return SkillShareUndo.failed;
    return await _profileService.unshareSkill(profileId: current.profile.id, skillId: skillId);
  }

  void _onComputer(SesoriComputerState computer) {
    final previous = state;
    if (computer is SesoriComputerReady) unawaited(_setupStore.markChatOpened());
    final next = _toHomeState(
      computer: computer,
      previous: previous,
      setupUnconfirmed: !_setupStore.hasChatOpened,
    );
    emit(next);
    final opensProfile = switch ((previous, next)) {
      (SesoriHomeChat(:final profile), SesoriHomeChat(profile: final nextProfile)) => profile.id != nextProfile.id,
      (_, SesoriHomeChat()) => true,
      _ => false,
    };
    if (opensProfile) unawaited(_loadCounts());
  }

  Future<void> _loadCounts() async {
    final current = state;
    if (current is! SesoriHomeChat) return;
    final profileId = current.profile.id;
    final countsBefore = current.counts;
    switch (await _inboxRepository.loadCounts(profileId: profileId)) {
      case SuccessResponse(:final data):
        // A count change that landed while this loaded is newer than it.
        final now = state;
        if (now is SesoriHomeChat && now.counts == countsBefore) _applyCounts(data);
      case ErrorResponse(:final error):
        // The tabs show no counts until the next change or connect.
        logw("Could not load the inbox counts of Sesori profile $profileId", error);
    }
  }

  void _applyCounts(InboxCounts counts) {
    final current = state;
    if (isClosed || current is! SesoriHomeChat || current.profile.id != counts.profileId) return;
    emit(current.copyWith(counts: counts));
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _countsSubscription.cancel();
    await _statusSubscription.cancel();
    await super.close();
  }
}

/// Keeps what [previous] showed that the computer does not report: a setup
/// still in flight, and the open profile's counts.
SesoriHomeState _toHomeState({
  required SesoriComputerState computer,
  required SesoriHomeState? previous,
  required bool setupUnconfirmed,
}) => switch (computer) {
  SesoriComputerPending() => SesoriHomeState.loading(setupUnconfirmed: setupUnconfirmed),
  SesoriComputerBridgeOutdated(:final bridgeVersion, :final bridgeKind) => SesoriHomeState.bridgeUpdateRequired(
    bridgeVersion: bridgeVersion,
    bridgeKind: bridgeKind,
  ),
  SesoriComputerLoadFailed() => const SesoriHomeState.loadFailed(),
  SesoriComputerNotSetUp(:final eligibleHarnesses) => SesoriHomeState.firstRun(
    eligibleHarnesses: eligibleHarnesses,
    setup: switch (previous) {
      SesoriHomeFirstRun(:final setup) => setup,
      SesoriHomeLoading() ||
      SesoriHomeBridgeUpdateRequired() ||
      SesoriHomeLoadFailed() ||
      SesoriHomeChat() ||
      null => const SesoriFirstRunSetup.idle(),
    },
  ),
  SesoriComputerReady(:final openProfile) => SesoriHomeState.chat(
    profile: openProfile,
    counts: switch (previous) {
      SesoriHomeChat(:final counts?) when counts.profileId == openProfile.id => counts,
      SesoriHomeLoading() ||
      SesoriHomeBridgeUpdateRequired() ||
      SesoriHomeLoadFailed() ||
      SesoriHomeFirstRun() ||
      SesoriHomeChat() ||
      null => null,
    },
  ),
};
