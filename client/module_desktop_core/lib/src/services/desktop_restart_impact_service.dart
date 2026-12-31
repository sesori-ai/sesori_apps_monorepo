import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_dart_core/logging.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/control_channel_server.dart";
import "../repositories/control_command_repository.dart";

/// Asks this computer's own bridge what a restart would stop right now.
///
/// It goes over the control channel, since the window can show another
/// computer. `ControlMessageDispatcher` hands the answers back.
@lazySingleton
class DesktopRestartImpactService({required final ControlCommandRepository _controlCommands}) {
  /// How long the restart question waits for the answer before it does without.
  static const Duration timeout = Duration(seconds: 5);

  final Map<String, Completer<RestartImpact?>> _pending = {};
  int _requests = 0;

  /// Null when the bridge can't say or doesn't answer in time.
  Future<RestartImpact?> read() async {
    final id = "restart-impact-${++_requests}";
    final answer = Completer<RestartImpact?>();
    _pending[id] = answer;
    try {
      _controlCommands.requestRestartImpact(id: id);
      return await answer.future.timeout(timeout);
    } on ControlChannelNotConnectedException {
      logw("The bridge isn't connected to say what a restart stops");
      return null;
    } on TimeoutException {
      logw("The bridge took too long to say what a restart stops");
      return null;
    } finally {
      _pending.remove(id);
    }
  }

  void handleAnswer({required String id, required RestartImpact? impact}) => _pending.remove(id)?.complete(impact);
}
