import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "transcript_motion.dart";
import "turn_end_line.dart";

/// Inline display for a [MessageError].
///
/// A failure uses the transcript's leading alignment and body typography,
/// with error colour to distinguish a terminal failure from ongoing retry
/// activity. A turn the user stopped or refused a step of is no failure, so it ends with the quiet
/// [TurnEndLine] instead and never shows the harness's own wording.
class const ErrorMessageCard({
  super.key,
  required final MessageError message,

  /// Whether the turn's streamed reply shows above it.
  required final bool followsReply,

  /// Continues a failed turn from under its error; null hides Continue, which
  /// then folds away under the text.
  required final ContinueTurnAction? continueTurn,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return switch (message.kind) {
      // A cancelled tool's icon, since a Stop or a refused step cancels the turn.
      MessageErrorKind.stopped || MessageErrorKind.permissionRefused => TurnEndLine(
        icon: TablerSolid.circle_x,
        label: context.loc.sessionDetailTurnStopped,
        detail: message.kind == MessageErrorKind.permissionRefused
            ? context.loc.sessionDetailTurnPermissionRefused
            : null,
        followsReply: followsReply,
      ),
      MessageErrorKind.failure => TranscriptPresenceColumn(
        children: [
          Padding(
            key: const ValueKey("error"),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                message.errorMessage,
                style: context.prego.textTheme.textSm.regular.copyWith(
                  color: context.prego.colors.fgErrorPrimary,
                ),
              ),
            ),
          ),
          if (continueTurn case final action?)
            ContinueTurnButton(key: const ValueKey("continue"), action: action, start: 16),
        ],
      ),
    };
  }
}
