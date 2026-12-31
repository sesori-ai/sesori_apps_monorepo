import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "transcript_jump_notifier.dart";
import "transcript_motion.dart";

/// An old part of the chat, opened on [messageId], with what the page needs to
/// move in it. The [MessageWindowTranscript] showing it disposes it.
class MessageWindow({
  required final MessageWindowCubit cubit,
  required final String messageId,

  /// Takes the reader back to the live transcript's newest message.
  required final VoidCallback onLeave,

  /// Opens the part around a prompt above this one.
  required final Future<LoadThroughOutcome> Function({required String messageId, required int seq}) onLoadThrough,
}) {
  final currentPromptId = ValueNotifier<String?>(null);
  final jumpNotifier = TranscriptJumpNotifier();

  void dispose() {
    unawaited(cubit.close());
    currentPromptId.dispose();
    jumpNotifier.dispose();
  }
}

/// Fades between the [live] transcript and the old part of the chat in
/// [window]. The live one stays built and keeps up beneath, so coming back
/// shows it as it is by then.
class const MessageWindowSwitcher({
  super.key,
  required final MessageWindow? window,
  required final Widget live,
  required final Widget Function({required MessageWindow window, required MessageWindowLoaded loaded}) windowBuilder,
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
                : MessageWindowTranscript(key: ObjectKey(window), window: window, builder: windowBuilder),
          ),
        ),
      ],
    );
  }
}

/// The transcript of [window], which it disposes with itself.
class const MessageWindowTranscript({
  super.key,
  required final MessageWindow window,
  required final Widget Function({required MessageWindow window, required MessageWindowLoaded loaded}) builder,
}) extends StatefulWidget {
  @override
  State<MessageWindowTranscript> createState() => _MessageWindowTranscriptState();
}

class _MessageWindowTranscriptState() extends State<MessageWindowTranscript> {
  @override
  void dispose() {
    widget.window.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: widget.window.cubit,
    child: BlocListener<MessageWindowCubit, MessageWindowState>(
      listenWhen: (previous, current) =>
          previous is MessageWindowLoaded && !previous.isStale && current is MessageWindowLoaded && current.isStale,
      listener: (context, _) => PregoPopupAlertPresenter.of(context).show(
        title: context.loc.transcriptPromptsRefreshed,
        variant: PregoPopupAlertsNotificationsVariant.error,
      ),
      child: Builder(
        builder: (context) => switch (context.watch<MessageWindowCubit>().state) {
          final MessageWindowLoaded loaded => widget.builder(window: widget.window, loaded: loaded),
          // The page shows a window only once it has loaded.
          MessageWindowLoading() || MessageWindowUnavailable() => const SizedBox.shrink(),
        },
      ),
    ),
  );
}
