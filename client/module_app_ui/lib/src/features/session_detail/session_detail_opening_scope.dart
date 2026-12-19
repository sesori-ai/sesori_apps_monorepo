import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Builds what a loaded session shows in place of [transcript], its transcript
/// as the page would show it.
typedef SessionDetailTranscriptBuilder = Widget Function({
  required SessionDetailLoaded state,
  required Widget transcript,
});

/// Builds what a loaded session shows in place of [composer], its bottom
/// controls as the page would show them.
typedef SessionDetailComposerBuilder = Widget Function({required SessionDetailLoaded state, required Widget composer});

/// Lets the page around a session present its transcript and composer its own
/// way for a while, as Sesori's chat does for its opening.
///
/// Without this scope, a session shows both as they are.
class const SessionDetailOpeningScope({
  super.key,
  required final SessionDetailTranscriptBuilder transcriptBuilder,
  required final SessionDetailComposerBuilder composerBuilder,
  required super.child,
}) extends InheritedWidget {
  static SessionDetailOpeningScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SessionDetailOpeningScope>();

  @override
  bool updateShouldNotify(SessionDetailOpeningScope oldWidget) =>
      transcriptBuilder != oldWidget.transcriptBuilder || composerBuilder != oldWidget.composerBuilder;
}
