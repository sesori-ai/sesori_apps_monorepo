import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../api/models/codex_image_bearing_item_dto.dart";
import "../api/models/codex_rollout_dto.dart";
import "mappers/codex_rollout_tool_mapper.dart";

/// Finds the scripts that did nothing but call one MCP tool.
///
/// From 0.179.0 Codex runs MCP tools from a script (its `exec` tool), so one
/// call gives two rows: the script's and the tool's. The rollout names
/// no parent, but it writes the tool call, whose id starts with `exec-`,
/// between the script's call and its output (verified live on 0.180.0). When
/// it is not certain that the script did only that, both rows stay.
class CodexMcpScriptTracker({required final CodexRolloutToolMapper _rolloutToolMapper}) {
  final Map<String, Map<String, _OpenScript>> _openByThread = {};

  /// The call id of the script that ended with [line] and whose row the Sesori
  /// tool's own row replaces, or null.
  String? observe({required String threadId, required CodexRolloutLineDto line}) {
    if (line case CodexRolloutResponseItemLineDto(:final payload)) {
      if (payload case CodexRolloutCustomToolCallDto(:final callId, name: "exec", :final input)) {
        _openByThread.putIfAbsent(threadId, () => {})[callId] = _OpenScript(input: input);
      } else if (payload is CodexRolloutCustomToolCallOutputDto) {
        return _ended(threadId: threadId, payload: payload);
      }
    } else if (line case CodexRolloutEventMessageLineDto(:final payload)) {
      if (payload case CodexRolloutItemCompletedEventDto(:final item)) {
        _observeItem(open: _openByThread[threadId], item: item);
      } else if (payload is CodexRolloutTaskStartedEventDto ||
          payload is CodexRolloutTaskCompleteEventDto ||
          payload is CodexRolloutTurnAbortedEventDto) {
        _openByThread.remove(threadId);
      }
    }
    return null;
  }

  void _observeItem({
    required Map<String, _OpenScript>? open,
    required CodexRolloutCompletedItemDto item,
  }) {
    if (open == null || item is CodexRolloutCompletedUserMessageDto) return;
    final call = item is CodexRolloutCompletedMcpToolCallDto && _rolloutToolMapper.isScriptMcpCall(item: item)
        ? item
        : null;
    // Which of several open scripts made a call cannot be told.
    final isOnly = call != null && open.length == 1;
    for (final script in open.values) {
      if (isOnly && script.call == null) {
        script.call = call;
      } else {
        script.didMore = true;
      }
    }
  }

  String? _ended({required String threadId, required CodexRolloutCustomToolCallOutputDto payload}) {
    final open = _openByThread[threadId];
    final script = open?[payload.callId];
    if (open == null || script == null) return null;
    switch (_rolloutToolMapper.mapResult(payload: payload)) {
      case CodexRolloutToolCompletedResult():
        open.remove(payload.callId);
        final call = script.call;
        return call != null &&
                !script.didMore &&
                script.namesOneTool &&
                _rowShowsAll(call: call) &&
                _printsOnly(call: call, output: payload.output)
            ? payload.callId
            : null;
      case CodexRolloutToolErrorResult() || null:
        open.remove(payload.callId);
        return null;
      // It goes on in the background and may still call tools.
      case CodexRolloutToolRunningResult() || CodexRolloutToolErrorWithRunningCellsResult():
        script.didMore = true;
        return null;
    }
  }

  /// Whether the tool's row has everything the tool returned.
  bool _rowShowsAll({required CodexRolloutCompletedMcpToolCallDto call}) =>
      call.content.every((part) => part is! CodexUnknownImageBearingContentDto);

  /// Whether the script printed nothing, or only what the tool returned.
  bool _printsOnly({
    required CodexRolloutCompletedMcpToolCallDto call,
    required List<CodexRolloutContentDto> output,
  }) {
    // Codex puts its own words first and each thing the script printed after.
    if (output.isEmpty) return false;
    if (output.first case CodexRolloutInputTextDto(:final text) || CodexRolloutOutputTextDto(:final text)
        when text.endsWith("Output:\n")) {
      return output
          .skip(1)
          .every((printed) => printed is CodexRolloutInputTextDto && _isResult(call: call, text: printed.text));
    }
    return false;
  }

  bool _isResult({required CodexRolloutCompletedMcpToolCallDto call, required String text}) {
    if (call.content.isEmpty) return false;
    if (call.content.any((part) => part is CodexMcpTextContentDto && part.text == text)) return true;
    if (!text.startsWith("{")) return false;
    try {
      final printed = const CodexMcpResultContentConverter().fromJson(jsonDecodeMap(text));
      return printed.length == call.content.length &&
          printed.indexed.every((entry) => entry.$2 == call.content[entry.$1]);
    } on FormatException {
      return false;
    }
  }

  void clear() => _openByThread.clear();

  void clearThread({required String threadId}) => _openByThread.remove(threadId);
}

class _OpenScript({required String input}) {
  static final RegExp _toolsReference = RegExp(r"\btools\b");

  /// Some tools leave nothing in the rollout, so the script must name only one.
  final bool namesOneTool = _toolsReference.allMatches(input).length == 1;
  CodexRolloutCompletedMcpToolCallDto? call;
  bool didMore = false;
}
