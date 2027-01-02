import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/models/grok_protocol_dto.dart";

/// Turns each root session's running token total into the usage of its turns.
///
/// Counting growth instead of a turn's own numbers also covers the background
/// sub-agents that ended since the last turn, and can never count a token twice.
final class GrokTurnUsageTracker() {
  static const _zero = GrokSessionUsageDto(
    inputTokens: 0,
    outputTokens: 0,
    cachedReadTokens: 0,
    cacheCreationTokens: 0,
  );

  final Map<String, GrokSessionUsageDto> _countedBySession = {};

  /// Sessions with a turn whose total could not be read.
  final Set<String> _unreadSessionIds = {};
  final List<String> _endedTurnSessionIds = [];

  void recordEndedTurn({required String sessionId}) => _endedTurnSessionIds.add(sessionId);

  /// The sessions of the turns that ended since the last call.
  List<String> takeEndedTurns() {
    final sessionIds = _endedTurnSessionIds.toList(growable: false);
    _endedTurnSessionIds.clear();
    return sessionIds;
  }

  /// Gives up a turn whose total could not be read. The next total still holds
  /// its tokens, and sending them then could send a turn that ended while the
  /// account had analytics off.
  void recordUnreadTurn({required String sessionId}) => _unreadSessionIds.add(sessionId);

  /// What [total] adds to the tokens already counted for [sessionId], or null
  /// when that is nothing or includes an unread turn.
  PluginTurnUsage? count({required String sessionId, required GrokSessionUsageDto total}) {
    if (_unreadSessionIds.remove(sessionId)) {
      _countedBySession[sessionId] = total;
      return null;
    }
    var counted = _countedBySession[sessionId] ?? _zero;
    // A lower total started again at 0, so none of it is counted yet.
    if (total.inputTokens < counted.inputTokens || total.outputTokens < counted.outputTokens) counted = _zero;
    _countedBySession[sessionId] = total;
    final cacheRead = total.cachedReadTokens - counted.cachedReadTokens;
    final cacheWrite = total.cacheCreationTokens - counted.cacheCreationTokens;
    final input = total.inputTokens - counted.inputTokens - cacheRead - cacheWrite;
    final output = total.outputTokens - counted.outputTokens;
    if (cacheRead < 0 || cacheWrite < 0 || input < 0) {
      Log.w("[grok] session usage has cache counts that don't fit its input; not counting this turn");
      return null;
    }
    if (input + cacheRead + cacheWrite + output == 0) return null;
    return PluginTurnUsage(
      inputTokens: input,
      cacheReadTokens: cacheRead,
      // Grok's 0 may mean "not reported", which must not pass for a real 0.
      cacheWriteTokens: cacheWrite == 0 ? null : cacheWrite,
      outputTokens: output,
    );
  }

  /// A new Grok process starts every total at 0.
  void reset() {
    _countedBySession.clear();
    _unreadSessionIds.clear();
    _endedTurnSessionIds.clear();
  }
}
