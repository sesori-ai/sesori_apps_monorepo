import "dart:async";

import "package:flutter/foundation.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../../extensions/build_context_x.dart";
import "transcript_jump_notifier.dart";
import "transcript_motion.dart";

/// An old part of the chat on screen, and what the reader can ask of it.
class const MessageWindow({
  required final MessageWindowLoaded loaded,
  required final AsyncCallback onLoadOlder,
  required final AsyncCallback onLoadNewer,

  /// Opens the part of the chat around the prompt pinned above this one.
  required final Future<LoadThroughOutcome> Function({required String messageId, required int seq}) onLoadThrough,

  /// Leaves for the newest message.
  required final VoidCallback onLeave,

  /// Hands over the list's handle as the list appears.
  required final ValueSetter<MessageWindowHandle> onShown,
});

/// What the page follows and steers in the list of one [MessageWindow].
class MessageWindowHandle() {
  final currentPromptId = ValueNotifier<String?>(null);
  final jumpNotifier = TranscriptJumpNotifier();

  void dispose() {
    currentPromptId.dispose();
    jumpNotifier.dispose();
  }
}

/// Fades between the live transcript and an old part of the chat. The live one
/// stays built beneath, so it follows its replies and keeps its place as if
/// nothing covered it.
class const MessageWindowSwitcher({
  super.key,
  required final MessageWindow? window,
  required final Widget live,
  required final MessageWindowBuilder windowBuilder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final window = this.window;
    final duration = context.isReducedMotion ? Duration.zero : transcriptMotionDuration;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            ignoring: window != null,
            child: ExcludeFocus(
              excluding: window != null,
              child: AnimatedOpacity(opacity: window == null ? 1 : 0, duration: duration, child: live),
            ),
          ),
        ),
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: duration,
            child: window == null
                ? const SizedBox.shrink()
                : MessageWindowTranscript(
                    key: ValueKey(window.loaded.messageId),
                    window: window,
                    builder: windowBuilder,
                  ),
          ),
        ),
      ],
    );
  }
}

typedef MessageWindowBuilder = Widget Function({required MessageWindow window, required MessageWindowHandle handle});

/// Owns the handle of a window's list, so a list fading out never takes a jump
/// meant for the next one.
class const MessageWindowTranscript({
  super.key,
  required final MessageWindow window,
  required final MessageWindowBuilder builder,
}) extends StatefulWidget {
  @override
  State<MessageWindowTranscript> createState() => _MessageWindowTranscriptState();
}

class _MessageWindowTranscriptState() extends State<MessageWindowTranscript> {
  final _handle = MessageWindowHandle();

  @override
  void initState() {
    super.initState();
    widget.window.onShown(_handle);
    // Also when a reload of the chat builds the list again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_handle.jumpNotifier.jumpTo(messageId: widget.window.loaded.messageId));
    });
  }

  @override
  void dispose() {
    _handle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(window: widget.window, handle: _handle);
}
