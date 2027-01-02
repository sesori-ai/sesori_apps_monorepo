import "package:acp_plugin/acp_plugin.dart" show AcpStdioClient;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginTurnUsage;

import "../repositories/grok_turn_usage_repository.dart";

/// Counts the tokens of ended turns, one read at a time: a total read earlier
/// but handled later would look like one that started again at 0.
class GrokTurnUsageService({required final GrokTurnUsageRepository _repository}) {
  Future<void> _lastRead = Future.value();

  /// The usage of every turn that ended since the last call.
  List<Future<PluginTurnUsage?>> countEndedTurns({required AcpStdioClient client}) => [
    for (final sessionId in _repository.takeEndedTurns()) _enqueue(client: client, sessionId: sessionId),
  ];

  void reset() => _repository.reset();

  Future<PluginTurnUsage?> _enqueue({required AcpStdioClient client, required String sessionId}) {
    final read = _lastRead.then((_) => _count(client: client, sessionId: sessionId));
    _lastRead = read;
    return read;
  }

  Future<PluginTurnUsage?> _count({required AcpStdioClient client, required String sessionId}) async {
    try {
      return await _repository.countSession(client: client, sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("[grok] could not read the session's token usage; not counting this turn", error, stackTrace);
      _repository.recordUnreadTurn(sessionId: sessionId);
      return null;
    }
  }
}
