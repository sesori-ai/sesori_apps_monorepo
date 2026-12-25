import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../../api/models/claude_stream_message.dart";
import "../../api/models/claude_token_usage_dto.dart";

typedef _Tokens = ({int input, int cacheRead, int cacheCreation, int output});

/// Turns one CLI process's running session total into the usage of each turn.
class ClaudeTurnUsageTracker({required bool resumed}) {
  static const _Tokens _zero = (input: 0, cacheRead: 0, cacheCreation: 0, output: 0);

  /// The session total already counted. Null until a resumed process, whose
  /// first total includes the restored history, reports it.
  _Tokens? _counted = resumed ? null : _zero;
  bool _warned = false;

  /// What the turn [result] ends used, or null when there is nothing to count.
  PluginTurnUsage? settle({required ClaudeResultMessage result}) {
    final models = result.modelUsage;
    if (models == null) return _uncounted(result: result, unreadable: "modelUsage");
    var total = _zero;
    for (final model in models) {
      final tokens = _complete(usage: model);
      if (tokens == null) return _uncounted(result: result, unreadable: "a model's counts in modelUsage");
      total = (
        input: total.input + tokens.input,
        cacheRead: total.cacheRead + tokens.cacheRead,
        cacheCreation: total.cacheCreation + tokens.cacheCreation,
        output: total.output + tokens.output,
      );
    }
    final counted = _counted;
    _counted = total;
    if (counted == null) {
      final turn = _complete(usage: result.turnUsage);
      return turn == null ? _uncounted(result: result, unreadable: "usage") : _toPlugin(tokens: turn);
    }
    final growth = (
      input: total.input - counted.input,
      cacheRead: total.cacheRead - counted.cacheRead,
      cacheCreation: total.cacheCreation - counted.cacheCreation,
      output: total.output - counted.output,
    );
    // `/clear` restarts the total, so a lower one is all new.
    final restarted = growth.input < 0 || growth.cacheRead < 0 || growth.cacheCreation < 0 || growth.output < 0;
    return _toPlugin(tokens: restarted ? total : growth);
  }

  /// Warns once per process, because a shape we can't read repeats every turn.
  Null _uncounted({required ClaudeResultMessage result, required String unreadable}) {
    if (_warned) return;
    _warned = true;
    Log.w("[claude] turn usage not counted in ${result.sessionId}: $unreadable is missing or unreadable");
  }

  /// Null unless all four counts are there.
  static _Tokens? _complete({required ClaudeTokenUsageDto? usage}) {
    if (usage case ClaudeTokenUsageDto(
      inputTokens: final input?,
      cacheReadTokens: final cacheRead?,
      cacheCreationTokens: final cacheCreation?,
      outputTokens: final output?,
    )) {
      return (input: input, cacheRead: cacheRead, cacheCreation: cacheCreation, output: output);
    }
    return null;
  }

  static PluginTurnUsage? _toPlugin({required _Tokens tokens}) => tokens == _zero
      ? null
      : PluginTurnUsage(
          inputTokens: tokens.input,
          cacheReadTokens: tokens.cacheRead,
          cacheWriteTokens: tokens.cacheCreation,
          outputTokens: tokens.output,
        );
}
