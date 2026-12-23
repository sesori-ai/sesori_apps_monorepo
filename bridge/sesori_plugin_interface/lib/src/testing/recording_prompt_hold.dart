import "dart:async";

import "../models/plugin_prompt_hold.dart";

/// What a plugin told the bridge about one prompt.
class RecordingPromptHold() implements PluginPromptHold {
  bool allows = true;
  int handOvers = 0;
  int takeBacks = 0;

  /// Holds each answer to [handOver] while set.
  Completer<void>? handOverGate;

  @override
  Future<bool> handOver() async {
    handOvers++;
    await handOverGate?.future;
    return allows;
  }

  @override
  Future<void> takeBack() async => takeBacks++;
}
