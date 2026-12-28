import "dart:async";

import "../models/plugin_prompt_hold.dart";

/// What a plugin told the bridge about one prompt.
class RecordingPromptHold({final bool allows = true}) implements PluginPromptHold {
  int get handOvers => _handOvers;
  int _handOvers = 0;

  int get takeBacks => _takeBacks;
  int _takeBacks = 0;

  Completer<void>? _handOverGate;

  /// Holds each answer to [handOver] until the returned gate completes.
  Completer<void> gateHandOvers() => _handOverGate = Completer<void>();

  @override
  Future<bool> handOver() async {
    _handOvers++;
    await _handOverGate?.future;
    return allows;
  }

  @override
  Future<void> takeBack() async => _takeBacks++;
}
