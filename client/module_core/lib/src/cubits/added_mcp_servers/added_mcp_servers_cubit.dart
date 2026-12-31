import "dart:async";

import "package:bloc/bloc.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/request_computer.dart";
import "../../repositories/added_mcp_servers_repository.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/project_inventory_service.dart" show failedLoadRetryDelays;
import "../../services/sesori_profile_service.dart";
import "added_mcp_servers_state.dart";

/// Settings › MCP servers: the servers the user added for the open profile's
/// agents. The list follows what changes on the computer while it shows.
class AddedMcpServersCubit({
  required final AddedMcpServersRepository _repository,
  required final SesoriProfileService _profileService,
  required final ConnectionService _connectionService,
}) extends Cubit<AddedMcpServersState> {
  final CompositeSubscription _subscriptions = CompositeSubscription();

  SesoriProfileSelection? _profile;

  /// Bumped by every read and removal, so only a read nothing overtook lands.
  int _generation = 0;

  /// Repeats a failed read, so a missed change still shows.
  Timer? _retry;
  int _retries = 0;

  this : super(const AddedMcpServersNoProfile()) {
    _onProfile(_profileService.selection.value);
    _profileService.selection.skip(1).distinct().listen(_onProfile).addTo(_subscriptions);
    Rx.merge<void>([
      _connectionService.events.where((event) => event.data is SesoriProfilesChanged),
      // Changes made while the app was away are not replayed.
      _connectionService.status.skip(1).where((status) => status is ConnectionConnected),
      _profileService.computer.map((computer) => _canSignIn(computer: computer)).distinct().skip(1),
    ]).listen((_) => unawaited(_readChanges())).addTo(_subscriptions);
  }

  Future<void> refresh() => _read(inBackground: false);

  /// The computer an action started now is for, taken before asking to confirm.
  OnlyComputer get computer => _connectionService.currentComputer;

  /// Removes the server on the computer. False when that was not confirmed.
  Future<bool> remove({required OnlyComputer computer, required String serverId}) async {
    final before = state;
    if (before is! AddedMcpServersReady || before.removing.contains(serverId)) return false;
    _emitReady(before: before, servers: before.servers, removing: {...before.removing, serverId});
    final removed = await _repository.remove(serverId: serverId, computer: computer);
    if (isClosed) return removed;
    if (state case final AddedMcpServersReady now) {
      _emitReady(
        before: now,
        servers: removed ? [...now.servers.where((server) => server.id != serverId)] : now.servers,
        removing: {...now.removing}..remove(serverId),
      );
    }
    // The answer may be all that was lost, and a read this overtook is due.
    await _readChanges();
    return removed;
  }

  void _onProfile(SesoriProfileSelection? profile) {
    if (profile == _profile) return;
    _profile = profile;
    _retry?.cancel();
    _retries = 0;
    _generation++;
    if (profile == null) return emit(const AddedMcpServersNoProfile());
    emit(const AddedMcpServersLoading());
    unawaited(refresh());
  }

  Future<void> _readChanges() {
    _retries = 0;
    return _read(inBackground: true);
  }

  Future<void> _read({required bool inBackground}) async {
    _retry?.cancel();
    final profile = _profile;
    if (profile == null) return;
    final generation = ++_generation;
    final servers = await _repository.list(profileId: profile.profileId);
    if (isClosed || generation != _generation) return;
    final shown = state;
    if (servers == null) {
      if (_retries < failedLoadRetryDelays.length) {
        _retry = Timer(failedLoadRetryDelays[_retries++], () => unawaited(_read(inBackground: true)));
      }
      // Nobody asked for this read, so its failure doesn't take the list away.
      if (!inBackground || shown is! AddedMcpServersReady) emit(const AddedMcpServersFailed());
      return;
    }
    _retries = 0;
    emit(
      AddedMcpServersReady(
        profileId: profile.profileId,
        servers: servers,
        removing: shown is AddedMcpServersReady ? shown.removing : const {},
        canSignInInBrowser: _canSignIn(computer: _profileService.computer.value),
      ),
    );
  }

  void _emitReady({
    required AddedMcpServersReady before,
    required List<AddedMcpServerSummary> servers,
    required Set<String> removing,
  }) {
    _generation++;
    emit(
      AddedMcpServersReady(
        profileId: before.profileId,
        servers: servers,
        removing: removing,
        canSignInInBrowser: before.canSignInInBrowser,
      ),
    );
  }

  static bool _canSignIn({required SesoriComputerState computer}) => switch (computer) {
    SesoriComputerReady(:final sesori) => sesori.supportsAddedMcpSignIn,
    SesoriComputerPending() ||
    SesoriComputerBridgeOutdated() ||
    SesoriComputerLoadFailed() ||
    SesoriComputerNotSetUp() => false,
  };

  @override
  Future<void> close() async {
    _retry?.cancel();
    await _subscriptions.cancel();
    await super.close();
  }
}
