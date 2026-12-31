import "dart:async";

import "package:get_it/get_it.dart";
import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/models/sse_event.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";
import "../repositories/models/skill_share_undo.dart";
import "../repositories/open_sesori_profile_store.dart";
import "../repositories/sesori_repository.dart";
import "models/sesori_computer_state.dart";
import "models/sesori_profile_add.dart";

/// Owns Sesori on the computer the app works on: whether its bridge is new
/// enough, its profiles, and which profile is open there.
///
/// The computer is the connection's target. Sesori loads again on every
/// connect, and whenever the bridge says a profile was added, so a profile set
/// up on another surface shows here too. Reconnecting to the same computer
/// keeps the last state on screen.
/// The open profile is remembered per computer, so switching computers and
/// back reopens it; a computer with no remembered profile, or one that is
/// gone, opens its oldest.
@lazySingleton
class SesoriProfileService({
  required final ConnectionService _connectionService,
  required final SesoriRepository _repository,
  required final OpenSesoriProfileStore _openProfileStore,
}) with Disposable {
  final BehaviorSubject<SesoriComputerState> _computer = BehaviorSubject.seeded(const SesoriComputerState.pending());
  final BehaviorSubject<SesoriProfileSelection?> _selection = BehaviorSubject.seeded(null);
  late final StreamSubscription<ConnectionStatus> _statusSubscription;
  late final StreamSubscription<SseEvent> _eventsSubscription;

  final StreamController<void> _loads = StreamController.broadcast();
  final StreamController<SesoriKeptProfileAdd> _keptAdds = StreamController.broadcast();

  /// The profile chosen on each computer in this run, by bridge id.
  final Map<String, String> _chosenProfileIds = {};

  /// The latest add, until it succeeds, a load after its failure does not
  /// list it, a newer add replaces it, or its screen closes. The connection
  /// may drop after the bridge stored the profile, and only a later load
  /// lists it.
  _ProfileAdd? _add;

  /// The attempts whose screen closed, so a retry still reloading for one
  /// neither adds its profile nor takes up its add again.
  final Expando<bool> _closedAttempts = Expando("closed profile add attempts");

  /// Bumped by every connection change and setup answer, so an answer that a
  /// newer one superseded, on the same computer or another, is dropped.
  int _generation = 0;

  /// How many loads of Sesori have not shown the bridge's answer yet.
  int _loadsInFlight = 0;

  /// The computer a [setUp] runs on, or null while none does.
  String? _settingUpBridgeId;

  this {
    _statusSubscription = _connectionService.status.listen((status) => unawaited(_onStatus(status: status)));
    _eventsSubscription = _connectionService.events
        .where(
          (event) =>
              !_isSettingUp &&
              (event.data is SesoriProfilesChanged ||
                  // The answer a load waits for may predate the change.
                  (event.data is SesoriPluginManagementChanged && (_loadsInFlight > 0 || _harnessChangeMatters))),
        )
        .listen((_) => unawaited(refresh()));
  }

  /// Whether [setUp] runs on the current computer. The bridge lists the new
  /// profile before its chat exists, so a load would leave the setup too early;
  /// the setup's own answer, or the load after its failure, covers the change.
  bool get _isSettingUp {
    final settingUp = _settingUpBridgeId;
    return settingUp != null && settingUp == _connectionService.currentStatus.targetBridgeId;
  }

  /// Whether a harness change has to load Sesori again. The first run always
  /// does: the bridge leaves some harnesses out until their check ends, so
  /// nothing on screen says one is still coming. Later only the end of a
  /// listed harness's check matters.
  bool get _harnessChangeMatters => switch (_computer.value) {
    SesoriComputerNotSetUp() => true,
    SesoriComputerReady(sesori: SesoriState(:final eligibleHarnesses)) => eligibleHarnesses.any(
      (harness) => harness.unavailableReason == SesoriHarnessUnavailableReason.checking,
    ),
    SesoriComputerPending() || SesoriComputerBridgeOutdated() || SesoriComputerLoadFailed() => false,
  };

  /// Sesori on the computer the app works on. Late subscribers get the latest
  /// value.
  ValueStream<SesoriComputerState> get computer => _computer.stream;

  /// The profile open on the computer the app works on, or `null` while
  /// Sesori is not ready there. Every profile-scoped screen follows it.
  ValueStream<SesoriProfileSelection?> get selection => _selection.stream;

  /// Each profile an add left on the bridge without answering with it, such
  /// as when the connection dropped first, once a later load lists it and
  /// opens it, with the attempt it belongs to.
  Stream<SesoriKeptProfileAdd> get keptProfileAdds => _keptAdds.stream;

  /// Fires after every load that a computer answered, also when nothing
  /// changed and [computer] stays as it was.
  Stream<void> get loads => _loads.stream;

  /// Loads Sesori again from the connected computer, e.g. to retry a failed
  /// load. Does nothing while no Sesori-capable computer is connected.
  Future<void> refresh() => _onStatus(status: _connectionService.currentStatus);

  /// Opens the profile [profileId] on the current computer and remembers it
  /// there. Does nothing unless it is one of the computer's profiles.
  Future<void> select({required String profileId}) async {
    final current = _computer.value;
    if (current is! SesoriComputerReady) return;
    final profile = current.sesori.profiles.where((profile) => profile.id == profileId).firstOrNull;
    if (profile == null) return;
    _chosenProfileIds[current.bridgeId] = profileId;
    _publish(state: current.copyWith(openProfile: profile));
    await _openProfileStore.write(bridgeId: current.bridgeId, profileId: profileId);
  }

  /// Sets Sesori up on the current computer with its first profile, whose
  /// orchestrator runs on the harness [pluginId]. The new profile opens on
  /// success; a refusal or failure is returned for the caller to show.
  Future<ApiResponse<SesoriState>> setUp({required String profileName, required String pluginId}) async {
    final bridgeId = _connectionService.currentStatus.targetBridgeId;
    _settingUpBridgeId = bridgeId;
    final ApiResponse<SesoriState> response;
    try {
      response = await _repository.setUp(
        profileName: profileName,
        pluginId: pluginId,
        computer: OnlyComputer(bridgeId: bridgeId),
      );
    } finally {
      _settingUpBridgeId = null;
    }
    final stillThere = _connectionService.currentStatus.targetBridgeId == bridgeId;
    if (response case SuccessResponse(:final data) when bridgeId != null && stillThere) {
      // The setup answer is the newest state, so it supersedes any load
      // still in flight.
      await _apply(bridgeId: bridgeId, sesori: data, generation: ++_generation);
    }
    if (response is ErrorResponse) {
      // The bridge keeps a profile it created before a later step failed;
      // reloading opens its chat instead of offering a setup it would refuse.
      await refresh();
    }
    return response;
  }

  /// Undoes Sesori sharing the skill [skillId] of profile [profileId] with
  /// everyone.
  Future<SkillShareUndo> unshareSkill({required String profileId, required String skillId}) =>
      _repository.unshareSkill(profileId: profileId, skillId: skillId, computer: _connectionService.currentComputer);

  /// Adds the empty profile of [attempt] to the current computer, with its
  /// own orchestrator on the harness it names. The new profile opens on
  /// success, and also after a failure that left it stored on the bridge; any
  /// other refusal or failure is returned for the caller to show.
  ///
  /// A failed add stays pending until a load that starts after the failure
  /// answers it: when that load, such as the one after a reconnect, lists the
  /// profile the bridge kept, the profile opens and [keptProfileAdds] reports
  /// it; when it does not, the add is forgotten. Adding the same name on the
  /// same harness again meanwhile, or once it is kept, first reloads and
  /// answers with the kept profile instead of adding a second one.
  Future<ApiResponse<SesoriProfileSummary>> addProfile({required SesoriProfileAddAttempt attempt}) async {
    final bridgeId = _connectionService.currentStatus.targetBridgeId;
    final name = attempt.profileName.trim();
    final pluginId = attempt.pluginId;
    final earlier = _add;
    if (earlier != null && earlier.isFor(bridgeId: bridgeId, name: name, pluginId: pluginId)) {
      // The earlier add's profile now belongs to this newer pick.
      earlier.attempt = attempt;
      if (earlier.kept == null) await refresh();
      if (_closedAttempts[attempt] ?? false) {
        logw("Not adding profile on $pluginId: its screen closed during the retry");
        return ApiResponse.error(ApiError.generic());
      }
      if (earlier.kept case final kept?) {
        await select(profileId: kept.id);
        return ApiResponse.success(kept);
      }
      // Only a load of this computer that succeeds after the failure, and
      // does not list the profile, shows the bridge stored nothing. Until one
      // has, the bridge may hold it, so adding it again could make a second
      // one.
      if (!earlier.absent) {
        logw("Not adding profile on $pluginId again: whether the bridge kept the earlier add is not known yet");
        return ApiResponse.error(ApiError.generic());
      }
      // The reload may have run while the app switched computers; the add
      // was meant for the one it started on.
      if (_connectionService.currentStatus.targetBridgeId != bridgeId) {
        logw("Not adding profile on $pluginId: the app switched computers during the retry");
        return ApiResponse.error(ApiError.generic());
      }
    }
    final before = _computer.value;
    final add = _ProfileAdd(
      attempt: attempt,
      bridgeId: bridgeId,
      name: name,
      pluginId: pluginId,
      knownIds: switch (before) {
        SesoriComputerReady(:final sesori) when before.bridgeId == bridgeId => {
          for (final profile in sesori.profiles) profile.id,
        },
        SesoriComputerPending() ||
        SesoriComputerBridgeOutdated() ||
        SesoriComputerLoadFailed() ||
        SesoriComputerNotSetUp() ||
        SesoriComputerReady() => const {},
      },
    );
    _add = add;
    final response = await _repository.addProfile(
      profileName: attempt.profileName,
      pluginId: pluginId,
      computer: OnlyComputer(bridgeId: bridgeId),
    );
    final current = _computer.value;
    final stillThere = current is SesoriComputerReady && current.bridgeId == bridgeId;
    switch (response) {
      case SuccessResponse():
        if (identical(_add, add)) _add = null;
      case ErrorResponse():
        // Only a load that starts from here on can tell whether the bridge
        // kept the profile.
        add.failedAt = _generation;
    }
    switch (response) {
      case SuccessResponse(:final data) when stillThere:
        // A load still in flight predates the new profile, so it is dropped.
        // It may also list a profile another surface added meanwhile, which
        // this answer lacks, so Sesori loads once more afterwards.
        final reloadDropped = _loadsInFlight > 0;
        ++_generation;
        _chosenProfileIds[current.bridgeId] = data.id;
        // A reload during the wait may already list it, still restarting.
        final profiles = [...current.sesori.profiles.where((profile) => profile.id != data.id), data];
        _publish(
          state: current.copyWith(
            sesori: current.sesori.copyWith(profiles: profiles),
            openProfile: data,
          ),
        );
        await _openProfileStore.write(bridgeId: current.bridgeId, profileId: data.id);
        if (reloadDropped) unawaited(refresh());
      case SuccessResponse(:final data):
        // The app switched computers meanwhile; the new profile opens once
        // the app is back on the one that added it.
        if (bridgeId != null) {
          _chosenProfileIds[bridgeId] = data.id;
          await _openProfileStore.write(bridgeId: bridgeId, profileId: data.id);
        }
      case ErrorResponse(:final error):
        // The bridge keeps a profile it stored before a later step failed, or
        // before the connection dropped. A reload lists it, as Sesori
        // restarting, and opens it, which keeps a retry from creating a
        // second one. While disconnected, the load after the reconnect does.
        await refresh();
        if (add.kept case final kept?) {
          logw("Adding profile on $pluginId failed after the bridge stored it; opening it", error);
          return ApiResponse.success(kept);
        }
    }
    return response;
  }

  /// Forgets the add of [attempt] once its screen closes, so a profile that
  /// shows up later is not opened in its name.
  void forgetAdd({required SesoriProfileAddAttempt attempt}) {
    _closedAttempts[attempt] = true;
    if (identical(_add?.attempt, attempt)) _add = null;
  }

  Future<void> _onStatus({required ConnectionStatus status}) async {
    final generation = ++_generation;
    final bridgeId = status.targetBridgeId;
    switch (status) {
      case ConnectionConnected(:final health) when bridgeId != null:
        if (!_runsSesori(bridgeVersion: health.version)) {
          _publish(
            state: SesoriComputerState.bridgeOutdated(
              bridgeId: bridgeId,
              bridgeVersion: health.version,
              bridgeKind: health.bridgeKind,
            ),
          );
          return;
        }
        await _load(bridgeId: bridgeId, generation: generation);
      case ConnectionDisconnected() ||
          ConnectionConnected() ||
          ConnectionReconnecting() ||
          ConnectionLost() ||
          ConnectionBridgeOffline():
        // Reconnecting to the same computer keeps what it showed; another
        // computer, or none, is unknown until it answers.
        if (bridgeId != _computer.value.bridgeId) _publish(state: const SesoriComputerState.pending());
    }
  }

  Future<void> _load({required String bridgeId, required int generation}) async {
    if (_computer.value.bridgeId != bridgeId) _publish(state: const SesoriComputerState.pending());
    _loadsInFlight++;
    try {
      switch (await _repository.loadState()) {
        case SuccessResponse(:final data):
          await _apply(bridgeId: bridgeId, sesori: data, generation: generation);
          if (generation == _generation && !_loads.isClosed) _loads.add(null);
        case ErrorResponse(:final error):
          logw("Failed to load Sesori from bridge $bridgeId", error);
          if (generation != _generation) return;
          // A failed reload keeps the Sesori this computer already showed.
          final shown = _computer.value;
          final showsSesori = shown is SesoriComputerReady || shown is SesoriComputerNotSetUp;
          if (showsSesori && shown.bridgeId == bridgeId) return;
          _publish(state: SesoriComputerState.loadFailed(bridgeId: bridgeId));
      }
    } finally {
      _loadsInFlight--;
    }
  }

  /// Publishes [sesori] for [bridgeId] unless a newer connection change or
  /// answer has superseded [generation] meanwhile.
  Future<void> _apply({required String bridgeId, required SesoriState sesori, required int generation}) async {
    final profiles = sesori.profiles;
    // A reload of the computer on screen keeps the profile open there.
    final shown = _computer.value;
    final shownId = shown is SesoriComputerReady && shown.bridgeId == bridgeId ? shown.openProfile.id : null;
    final storedId = _chosenProfileIds.containsKey(bridgeId) || shownId != null
        ? null
        : await _openProfileStore.read(bridgeId: bridgeId);
    if (generation != _generation) return;
    final add = _add;
    final kept = add == null ? null : _settle(add: add, bridgeId: bridgeId, profiles: profiles, generation: generation);
    // A choice made in this run wins over the stored one, whose write may
    // still be in flight.
    final openId = _chosenProfileIds[bridgeId] ?? shownId ?? storedId;
    final openProfile = profiles.where((profile) => profile.id == openId).firstOrNull ?? profiles.firstOrNull;
    _publish(
      state: switch (openProfile) {
        null => SesoriComputerState.notSetUp(bridgeId: bridgeId, eligibleHarnesses: sesori.eligibleHarnesses),
        final profile => SesoriComputerState.ready(bridgeId: bridgeId, sesori: sesori, openProfile: profile),
      },
    );
    if (add != null && kept != null) {
      if (!_keptAdds.isClosed) _keptAdds.add((attempt: add.attempt, profile: kept));
      await _openProfileStore.write(bridgeId: bridgeId, profileId: kept.id);
    }
  }

  /// Answers [add] from the current load of [bridgeId], which listed
  /// [profiles]. A load that lists the profile the bridge kept chooses it,
  /// and the add keeps it, so a retry answers with it. A load that starts
  /// after the add failed and does not list it means the bridge stored
  /// nothing, so the add is forgotten. The bridge answers `GET /sesori` only
  /// once every add it received has stored its profile or refused, so a
  /// harness still starting for the add cannot make the load miss it.
  SesoriProfileSummary? _settle({
    required _ProfileAdd add,
    required String bridgeId,
    required List<SesoriProfileSummary> profiles,
    required int generation,
  }) {
    if (add.bridgeId != bridgeId || add.kept != null) return null;
    final found = profiles
        .where(
          (profile) =>
              profile.name == add.name && profile.pluginId == add.pluginId && !add.knownIds.contains(profile.id),
        )
        .firstOrNull;
    if (found != null) {
      add.kept = found;
      _chosenProfileIds[bridgeId] = found.id;
      return found;
    }
    if (add.failedAt case final failedAt? when generation > failedAt) {
      add.absent = true;
      if (identical(_add, add)) _add = null;
    }
    return null;
  }

  void _publish({required SesoriComputerState state}) {
    if (_computer.isClosed) return;
    if (_computer.value != state) _computer.add(state);
    final selection = switch (state) {
      SesoriComputerReady(:final bridgeId, :final openProfile) => SesoriProfileSelection(
        bridgeId: bridgeId,
        profileId: openProfile.id,
      ),
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => null,
    };
    if (_selection.value != selection) _selection.add(selection);
  }

  @override
  FutureOr<void> onDispose() async {
    await _statusSubscription.cancel();
    await _eventsSubscription.cancel();
    await _computer.close();
    await _selection.close();
    await _keptAdds.close();
    await _loads.close();
  }
}

/// Sesori needs a 2.0.0 bridge or newer, so only the major version counts. An
/// internal build reports `2.0.0-internal.<build>`, which runs Sesori like
/// `2.0.0` even though semver orders it before.
const _sesoriMinimumBridgeMajor = 2;

final _majorVersionPattern = RegExp(r"^(\d+)\.");

/// Whether a bridge at [bridgeVersion] can run Sesori. A version this app
/// cannot read is treated as too old, so the user is asked to update.
bool _runsSesori({required String bridgeVersion}) {
  final major = _majorVersionPattern.firstMatch(bridgeVersion)?.group(1);
  return major != null && int.parse(major) >= _sesoriMinimumBridgeMajor;
}

/// The add of the profile [name] on the harness [pluginId] to the computer
/// [bridgeId], which listed [knownIds] before it, on behalf of [attempt]: the
/// newest pick it belongs to, since a retry of the same profile takes it over.
///
/// The bridge's answer to `GET /sesori` has no creation time or request id,
/// so the profile it kept is the one with this name and harness that the
/// computer did not list before.
class _ProfileAdd({
  required var SesoriProfileAddAttempt attempt,
  required final String? bridgeId,
  required final String name,
  required final String pluginId,
  required final Set<String> knownIds,
}) {
  /// The generation when the add's failure came back, so only a load that
  /// starts after it can forget the add.
  int? failedAt;

  /// The profile a load found for this add, once one has.
  SesoriProfileSummary? kept;

  /// Whether a load that started after the failure listed no such profile,
  /// so the bridge stored nothing and adding it again makes no second one.
  bool absent = false;

  bool isFor({required String? bridgeId, required String name, required String pluginId}) =>
      bridgeId == this.bridgeId && name == this.name && pluginId == this.pluginId;
}
