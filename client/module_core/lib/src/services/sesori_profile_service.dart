import "dart:async";

import "package:get_it/get_it.dart";
import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../logging/logging.dart";
import "../repositories/models/skill_share_undo.dart";
import "../repositories/open_sesori_profile_store.dart";
import "../repositories/sesori_repository.dart";
import "models/sesori_computer_state.dart";

/// Owns Sesori on the computer the app works on: whether its bridge is new
/// enough, its profiles, and which profile is open there.
///
/// The computer is the connection's target. Sesori loads again on every
/// connect, so a profile set up on another surface shows after the next
/// connect. Reconnecting to the same computer keeps the last state on screen.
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

  final StreamController<SesoriProfileSummary> _keptAdds = StreamController.broadcast();

  /// The profile chosen on each computer in this run, by bridge id.
  final Map<String, String> _chosenProfileIds = {};

  /// The latest add whose answer has not shown the new profile yet: the
  /// connection may drop after the bridge stored it, and only a later load
  /// lists it.
  _PendingProfileAdd? _pendingAdd;

  /// Bumped by every connection change and setup answer, so an answer that a
  /// newer one superseded, on the same computer or another, is dropped.
  int _generation = 0;

  this {
    _statusSubscription = _connectionService.status.listen((status) => unawaited(_onStatus(status: status)));
  }

  /// Sesori on the computer the app works on. Late subscribers get the latest
  /// value.
  ValueStream<SesoriComputerState> get computer => _computer.stream;

  /// The profile open on the computer the app works on, or `null` while
  /// Sesori is not ready there. Every profile-scoped screen follows it.
  ValueStream<SesoriProfileSelection?> get selection => _selection.stream;

  /// Each profile an add left on the bridge without answering with it, such
  /// as when the connection dropped first, once a later load lists it and
  /// opens it.
  Stream<SesoriProfileSummary> get keptProfileAdds => _keptAdds.stream;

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
    final response = await _repository.setUp(profileName: profileName, pluginId: pluginId);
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
      _repository.unshareSkill(profileId: profileId, skillId: skillId);

  /// Adds the empty profile [profileName] to the current computer, with its
  /// own orchestrator on the harness [pluginId]. The new profile opens on
  /// success, and also after a failure that left it stored on the bridge; any
  /// other refusal or failure is returned for the caller to show.
  ///
  /// A failed add stays pending: when a later load, such as the one after a
  /// reconnect, lists the profile the bridge kept, that profile opens and
  /// [keptProfileAdds] reports it. Adding the same name on the same harness
  /// again first reloads, and answers with the kept profile instead of adding
  /// a second one.
  Future<ApiResponse<SesoriProfileSummary>> addProfile({required String profileName, required String pluginId}) async {
    final bridgeId = _connectionService.currentStatus.targetBridgeId;
    final name = profileName.trim();
    final retried = _pendingAdd;
    final _PendingProfileAdd pending;
    if (retried != null && retried.isFor(bridgeId: bridgeId, name: name, pluginId: pluginId)) {
      await refresh();
      if (retried.kept case final kept?) return ApiResponse.success(kept);
      pending = retried;
    } else {
      final before = _computer.value;
      pending = _PendingProfileAdd(
        bridgeId: bridgeId,
        name: name,
        pluginId: pluginId,
        knownIds: switch (before) {
          SesoriComputerReady(:final sesori) when before.bridgeId == bridgeId => {
            for (final profile in sesori.profiles) profile.id,
          },
          _ => const {},
        },
      );
      _pendingAdd = pending;
    }
    final response = await _repository.addProfile(profileName: profileName, pluginId: pluginId);
    if (response is SuccessResponse<SesoriProfileSummary> && identical(_pendingAdd, pending)) _pendingAdd = null;
    final current = _computer.value;
    final stillThere = current is SesoriComputerReady && current.bridgeId == bridgeId;
    switch (response) {
      case SuccessResponse(:final data) when stillThere:
        // A load still in flight predates the new profile, so it is dropped.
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
      case SuccessResponse():
        break;
      case ErrorResponse(:final error):
        // The bridge keeps a profile it stored before a later step failed, or
        // before the connection dropped. A reload lists it, as Sesori
        // restarting, and opens it, which keeps a retry from creating a
        // second one. While disconnected, the load after the reconnect does.
        await refresh();
        if (pending.kept case final kept?) {
          logw("Adding profile on $pluginId failed after the bridge stored it; opening it", error);
          return ApiResponse.success(kept);
        }
    }
    return response;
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
      case _:
        // Reconnecting to the same computer keeps what it showed; another
        // computer, or none, is unknown until it answers.
        if (bridgeId != _computer.value.bridgeId) _publish(state: const SesoriComputerState.pending());
    }
  }

  Future<void> _load({required String bridgeId, required int generation}) async {
    if (_computer.value.bridgeId != bridgeId) _publish(state: const SesoriComputerState.pending());
    switch (await _repository.loadState()) {
      case SuccessResponse(:final data):
        await _apply(bridgeId: bridgeId, sesori: data, generation: generation);
      case ErrorResponse(:final error):
        logw("Failed to load Sesori from bridge $bridgeId", error);
        if (generation != _generation) return;
        // A failed reload keeps the Sesori this computer already showed.
        final shown = _computer.value;
        final showsSesori = shown is SesoriComputerReady || shown is SesoriComputerNotSetUp;
        if (showsSesori && shown.bridgeId == bridgeId) return;
        _publish(state: SesoriComputerState.loadFailed(bridgeId: bridgeId));
    }
  }

  /// Publishes [sesori] for [bridgeId] unless a newer connection change or
  /// answer has superseded [generation] meanwhile.
  Future<void> _apply({required String bridgeId, required SesoriState sesori, required int generation}) async {
    final profiles = sesori.profiles;
    // Any load that lists the profile a pending add kept chooses it, even one
    // a newer load supersedes: that newer load then opens it.
    final kept = _pendingAdd?.keptIn(bridgeId: bridgeId, profiles: profiles);
    if (kept != null) {
      _pendingAdd = null;
      _chosenProfileIds[bridgeId] = kept.id;
    }
    final storedId = _chosenProfileIds.containsKey(bridgeId) ? null : await _openProfileStore.read(bridgeId: bridgeId);
    if (generation == _generation) {
      // A choice made in this run wins over the stored one, whose write may
      // still be in flight.
      final openId = _chosenProfileIds[bridgeId] ?? storedId;
      final openProfile = profiles.where((profile) => profile.id == openId).firstOrNull ?? profiles.firstOrNull;
      _publish(
        state: switch (openProfile) {
          null => SesoriComputerState.notSetUp(bridgeId: bridgeId, eligibleHarnesses: sesori.eligibleHarnesses),
          final profile => SesoriComputerState.ready(bridgeId: bridgeId, sesori: sesori, openProfile: profile),
        },
      );
    }
    if (kept != null) {
      await _openProfileStore.write(bridgeId: bridgeId, profileId: kept.id);
      if (!_keptAdds.isClosed) _keptAdds.add(kept);
    }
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
    await _computer.close();
    await _selection.close();
    await _keptAdds.close();
  }
}

/// An add of the profile [name] on the harness [pluginId] to the computer
/// [bridgeId], which listed [knownIds] before it.
///
/// The bridge's answer to `GET /sesori` has no creation time or request id,
/// so the profile it kept is the one with this name and harness that the
/// computer did not list before.
class _PendingProfileAdd({
  required final String? bridgeId,
  required final String name,
  required final String pluginId,
  required final Set<String> knownIds,
}) {
  /// The profile a load found for this add, once one has.
  SesoriProfileSummary? kept;

  bool isFor({required String? bridgeId, required String name, required String pluginId}) =>
      bridgeId == this.bridgeId && name == this.name && pluginId == this.pluginId;

  /// Records and returns the profile among [profiles], loaded from
  /// [bridgeId], that this add left there, if any.
  SesoriProfileSummary? keptIn({required String bridgeId, required List<SesoriProfileSummary> profiles}) {
    if (bridgeId != this.bridgeId) return null;
    final found = profiles
        .where((profile) => profile.name == name && profile.pluginId == pluginId && !knownIds.contains(profile.id))
        .firstOrNull;
    if (found != null) kept = found;
    return found;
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
