import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../models/openapi/token_usage_info.g.dart";
import "../models/v2_event.g.dart";

/// Sums the tokens of each session's model calls ("steps") until its turn ends.
class OpenCodeV2TurnUsageTracker() {
  /// Steps seen starting and not ended yet, by message id. A step that started
  /// before the bridge did is never here, so it isn't counted.
  final Map<String, Set<String>> _runningBySession = {};
  final Map<String, PluginTurnUsage> _usedBySession = {};

  void observe({required V2EventData event}) {
    if (event case V2SessionStepStarted(:final sessionID, :final assistantMessageID)) {
      // A retry starts the same step again.
      _runningBySession.putIfAbsent(sessionID, () => {}).add(assistantMessageID);
    } else if (event case V2SessionStepEnded(:final sessionID, :final assistantMessageID, :final tokens)) {
      _settle(sessionId: sessionID, stepId: assistantMessageID, tokens: tokens);
    } else if (event case V2SessionStepFailed(:final sessionID, :final assistantMessageID, :final tokens)) {
      _settle(sessionId: sessionID, stepId: assistantMessageID, tokens: tokens);
    } else if (event case V2SessionDeleted(:final sessionID)) {
      takeTurn(sessionId: sessionID);
    }
  }

  /// What [sessionId]'s ended turn used, or null when no step reported tokens.
  PluginTurnUsage? takeTurn({required String sessionId}) {
    _runningBySession.remove(sessionId);
    return _usedBySession.remove(sessionId);
  }

  void reset() {
    _runningBySession.clear();
    _usedBySession.clear();
  }

  /// Counts a step's tokens once. A step cut off mid-reply reports none.
  void _settle({required String sessionId, required String stepId, required TokenUsageInfo? tokens}) {
    final running = _runningBySession[sessionId];
    if (running == null || !running.remove(stepId) || tokens == null) return;
    final used = _usedBySession[sessionId];
    _usedBySession[sessionId] = PluginTurnUsage(
      inputTokens: (used?.inputTokens ?? 0) + tokens.input.toInt(),
      cacheReadTokens: (used?.cacheReadTokens ?? 0) + tokens.cache.read.toInt(),
      cacheWriteTokens: (used?.cacheWriteTokens ?? 0) + tokens.cache.write.toInt(),
      outputTokens: (used?.outputTokens ?? 0) + (tokens.output + tokens.reasoning).toInt(),
    );
  }
}
