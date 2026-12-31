import "dart:async";

import "package:bloc/bloc.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/request_computer.dart";
import "../../capabilities/server_connection/target_bridge_change_tracker.dart";
import "../../repositories/secrets_repository.dart";
import "../../services/project_inventory_service.dart" show failedLoadRetryDelays;
import "secrets_state.dart";

/// Settings › Secrets: the secrets the bridge keeps, which the user can name,
/// allow to run and remove. Values never reach the app. The list follows the
/// changes agents and runs make while it shows.
class SecretsCubit({
  required final SecretsRepository _repository,
  required final ConnectionService _connectionService,
}) extends Cubit<SecretsState> {
  late final StreamSubscription<void> _reloads;

  this : super(const SecretsLoading()) {
    unawaited(refresh());
    _reloads =
        Rx.merge<void>([
          _connectionService.events.where((event) => event.data is SesoriProfilesChanged),
          // Changes made while the app was away are not replayed.
          _connectionService.status.skip(1).doOnData(_onStatus).where((status) => status is ConnectionConnected),
        ]).listen((_) {
          _retries = 0;
          unawaited(_latestRead = _read(inBackground: true));
        });
  }

  final TargetBridgeChangeTracker _targetChange = TargetBridgeChangeTracker(
    initialStatus: _connectionService.currentStatus,
  );

  /// The secrets of the computer before are not this one's: they leave the
  /// screen, and a read of them still on its way no longer lands.
  void _onStatus(ConnectionStatus status) {
    if (!_targetChange.changed(status: status)) return;
    _retry?.cancel();
    _reads++;
    _latestRead = Future.value();
    emit(const SecretsLoading());
  }

  @override
  Future<void> close() async {
    _retry?.cancel();
    await _reloads.cancel();
    await super.close();
  }

  /// Bumped by every read, so only the newest read lands.
  int _reads = 0;

  /// Bumped by every change, so a list read before a change landed never
  /// overwrites it: that read runs again instead.
  int _changes = 0;

  /// The newest read, which an overtaken read waits for before it returns.
  Future<void> _latestRead = Future.value();

  /// Repeats a failed background read, so a missed change still shows.
  Timer? _retry;
  int _retries = 0;

  Future<void> refresh() => _latestRead = _read(inBackground: false);

  Future<void> _read({required bool inBackground}) async {
    _retry?.cancel();
    final read = ++_reads;
    final changes = _changes;
    final result = await _repository.list();
    if (isClosed) return;
    if (read != _reads) return await _latestRead;
    if (changes != _changes) return await (_latestRead = _read(inBackground: inBackground));
    if (inBackground && result is SecretsLoadFailed && _retries < failedLoadRetryDelays.length) {
      _retry = Timer(
        failedLoadRetryDelays[_retries++],
        () => unawaited(_latestRead = _read(inBackground: true)),
      );
    }
    // Nobody asked for this read, so its failure doesn't take the list away. A
    // row still being changed needs the real list, though.
    if (inBackground && result is SecretsLoadFailed) {
      if (state case SecretsReady(:final pending) when pending.isEmpty) return;
    }
    emit(switch (result) {
      // Rows still being changed stay locked; the change applies on top.
      SecretsLoaded(:final secrets) => SecretsReady(
        secrets: secrets,
        pending: switch (state) {
          SecretsReady(:final pending) => pending,
          SecretsLoading() || SecretsNeedBridgeUpdate() || SecretsFailed() => const <String, SecretChange>{},
        },
      ),
      SecretsUnsupported() => const SecretsNeedBridgeUpdate(),
      SecretsLoadFailed() => const SecretsFailed(),
    });
  }

  /// The computer an action started now is for, taken before asking to confirm.
  OnlyComputer get computer => _connectionService.currentComputer;

  /// Deletes the secret on the bridge. False when it could not be reached.
  Future<bool> remove({required OnlyComputer computer, required String secretId}) => _change(
    secretId: secretId,
    change: SecretChange.removal,
    send: () => _repository.remove(secretId: secretId, computer: computer),
    apply: ({required ready}) => [
      for (final secret in ready.secrets)
        if (secret.id != secretId) secret,
    ],
  );

  /// Names the secret and sets its note: null keeps what it has, an empty
  /// note takes it away. Returns once the list shows what was saved.
  Future<SecretUpdateResult> update({
    required OnlyComputer computer,
    required String secretId,
    required String? title,
    required String? note,
  }) async {
    final result = await _repository.update(secretId: secretId, title: title, note: note, computer: computer);
    if (result == SecretUpdateResult.saved && !isClosed) {
      _retries = 0;
      await (_latestRead = _read(inBackground: true));
    }
    return result;
  }

  /// Sets whether later runs with the secret go ahead without asking. The
  /// list shows the new permission once the bridge took it, or after a failed
  /// try whatever the bridge then holds. False when the change wasn't
  /// confirmed.
  Future<bool> setAlwaysAllowed({
    required OnlyComputer computer,
    required String secretId,
    required bool alwaysAllowed,
  }) => _change(
    secretId: secretId,
    change: SecretChange.permission,
    send: () => _repository.setAlwaysAllowed(secretId: secretId, alwaysAllowed: alwaysAllowed, computer: computer),
    apply: ({required ready}) => [
      for (final secret in ready.secrets)
        if (secret.id == secretId)
          secret.copyWith(
            alwaysAllowed: alwaysAllowed,
            permission: switch (secret.permission) {
              null => null,
              _ when alwaysAllowed => const SesoriSecretPermission.always(),
              _ => const SesoriSecretPermission.ask(endedAt: null),
            },
          )
        else
          secret,
    ],
  );

  /// Lets every agent that may use the secret do so without asking for [time]
  /// from now, as [setAlwaysAllowed] does without an end.
  Future<bool> allowForTime({
    required OnlyComputer computer,
    required String secretId,
    required Duration time,
  }) => _change(
    secretId: secretId,
    change: SecretChange.permission,
    send: () => _repository.allowForTime(secretId: secretId, time: time, computer: computer),
    apply: ({required ready}) {
      final until = DateTime.now().add(time).millisecondsSinceEpoch;
      return [
        for (final secret in ready.secrets)
          if (secret.id == secretId)
            secret.copyWith(
              alwaysAllowed: false,
              permission: SesoriSecretPermission.forTime(
                times: [
                  for (final agent in secret.usableBy ?? const <String>[])
                    SesoriSecretTime(agentName: agent, until: until),
                ],
              ),
            )
          else
            secret,
      ];
    },
  );

  Future<bool> _change({
    required String secretId,
    required SecretChange change,
    required Future<bool> Function() send,
    required List<SesoriSecretSummary> Function({required SecretsReady ready}) apply,
  }) async {
    if (state case final SecretsReady ready when !ready.pending.containsKey(secretId)) {
      emit(SecretsReady(secrets: ready.secrets, pending: {...ready.pending, secretId: change}));
    } else {
      return false;
    }
    _changes++;
    final sent = await send();
    _changes++;
    // An unconfirmed change may still have reached the bridge, as when only
    // its reply was lost: the row stays locked until the list shows what the
    // bridge holds, not what was asked.
    if (!sent && !isClosed) await refresh();
    if (isClosed) return sent;
    if (state case final SecretsReady ready) {
      emit(
        SecretsReady(
          secrets: sent ? apply(ready: ready) : ready.secrets,
          pending: {...ready.pending}..remove(secretId),
        ),
      );
    }
    return sent;
  }
}
