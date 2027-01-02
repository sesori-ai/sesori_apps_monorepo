import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_dart_core/logging.dart";
import "package:sesori_dart_core/sesori_dart_core.dart" show ComposerDraftRepository;
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/control_channel_server.dart";
import "../repositories/control_command_repository.dart";

/// Asks this computer's own bridge what a restart would stop right now, and has
/// it restart once that is nothing.
///
/// It goes over the control channel, since the window can show another
/// computer. `ControlMessageDispatcher` hands the answers back.
@lazySingleton
class DesktopRestartImpactService({
  required final ControlCommandRepository _controlCommands,
  required final ComposerDraftRepository _drafts,
}) {
  /// How long the restart question waits for the answer before it does without.
  static const Duration timeout = Duration(seconds: 5);

  final Map<String, Completer<RestartWait?>> _pending = {};
  int _requests = 0;

  /// The files in unsent messages a restart of this app drops. The bridge
  /// doesn't know of them, and its waiting restart doesn't wait for them.
  int get unsentFileCount => _drafts.unsentFileCount;

  /// What a restart stops, and what [restartWhenIdle] would wait for. Null when
  /// the bridge can't say or doesn't answer in time.
  Future<RestartWait?> read() async {
    final id = "restart-impact-${++_requests}";
    final answer = Completer<RestartWait?>();
    _pending[id] = answer;
    try {
      _controlCommands.requestRestartImpact(id: id);
      return await answer.future.timeout(timeout);
    } on ControlHelperNotConnectedException {
      logw("The bridge isn't connected to say what a restart stops");
      return null;
    } on TimeoutException {
      logw("The bridge took too long to say what a restart stops");
      return null;
    } finally {
      _pending.remove(id);
    }
  }

  /// Restarts once restartable work is idle; in-memory secrets are not an idle
  /// blocker and may be lost, as the sheet warns. The bridge answers with its
  /// offer. False when it isn't connected to be asked.
  bool restartWhenIdle() => _send(send: _controlCommands.requestRestartWhenIdle);

  /// Withdraws a waiting restart. False when the bridge isn't connected.
  bool cancelScheduledRestart() => _send(send: _controlCommands.cancelScheduledRestart);

  bool _send({required void Function() send}) {
    try {
      send();
      return true;
    } on ControlHelperNotConnectedException catch (error, stackTrace) {
      logw("The bridge isn't connected to change a waiting restart", error, stackTrace);
      return false;
    }
  }

  void handleAnswer({required String id, required RestartWait? wait}) => _pending.remove(id)?.complete(wait);
}
