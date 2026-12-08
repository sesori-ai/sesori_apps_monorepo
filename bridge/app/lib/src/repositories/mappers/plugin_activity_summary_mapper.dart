import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginActiveSession;
import "package:sesori_shared/sesori_shared.dart" show ActiveSession, ActiveSessionBackgroundCommand;

extension PluginActiveSessionMapper on PluginActiveSession {
  ActiveSession toSharedActiveSession({
    required String sessionId,
    required List<String> childSessionIds,
    required int? lastUserActivityAt,
    required int updatedAt,

    /// Whether the session's plugin can stop one background command.
    required bool canStopBackgroundCommands,
  }) {
    return ActiveSession(
      id: sessionId,
      mainAgentRunning: mainAgentRunning,
      awaitingInput: awaitingInput,
      isRetrying: isRetrying,
      childSessionIds: childSessionIds,
      lastUserActivityAt: lastUserActivityAt,
      updatedAt: updatedAt,
      // The send service overlays its own sends where the summary is built.
      sending: null,
      backgroundCommands: [
        for (final command in backgroundCommands)
          ActiveSessionBackgroundCommand(
            id: command.id,
            command: _commandSummary(command: command.command),
            startedAt: command.startedAt?.millisecondsSinceEpoch,
            stoppable: canStopBackgroundCommands,
          ),
      ],
    );
  }
}

const _commandSummaryLimit = 200;

/// The first line of [command], capped at 200 characters, for naming a
/// running command on one line. A cut command ends with an ellipsis.
String? _commandSummary({required String? command}) {
  if (command == null) return null;
  final lines = command.trim().split("\n");
  final first = lines.first.trimRight();
  if (first.isEmpty) return null;
  // By runes, so the cut never splits a surrogate pair.
  if (first.runes.length > _commandSummaryLimit) {
    return "${String.fromCharCodes(first.runes.take(_commandSummaryLimit))}\u2026";
  }
  return lines.length > 1 ? "$first \u2026" : first;
}
