import "dart:async";

import "package:clock/clock.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";

import "invocation_card.dart";
import "transcript_message_menu.dart";
import "user_message_card.dart";

sealed class const QueuedMessageBubblePresentation() {
  /// [harnessName] is null until the harness status loads. [sendingSince] is
  /// the instant the send began when it predates this bubble, so a bubble
  /// rebuilt mid-send keeps its slow-send copy; null starts the clock now.
  /// [reservesLine] keeps the line's room from the first frame, so the line
  /// fades into it and moves nothing: a session's first message nearly always
  /// outlasts the wait. Other sends usually arrive first, so they take no room
  /// until the line shows, as the message they become has none.
  const factory sending({
    required String? harnessName,
    required DateTime? sendingSince,
    required bool reservesLine,
  }) = SendingMessageBubblePresentation;

  /// [sentAt] is when the message was sent, as the Queued line follows the same
  /// clock as a send's status. Null for a message this surface has no send time
  /// for, which shows its line at once.
  const factory pending({required VoidCallback onCancel, required DateTime? sentAt}) = PendingMessageBubblePresentation;
  const factory pendingReadOnly({required DateTime? sentAt}) = ReadOnlyPendingMessageBubblePresentation;
  const factory commandUnavailable({required VoidCallback? onRemove}) = UnavailableCommandBubblePresentation;

  /// A send that failed, or one nobody knows the outcome of when
  /// [mayHaveBeenSent]. [reason] is the harness's explanation, written for
  /// the user, when it gave one. The callbacks are null on a read-only surface.
  const factory failed({
    required bool mayHaveBeenSent,
    required String? reason,
    required VoidCallback? onRetry,
    required VoidCallback? onRemove,
  }) = FailedMessageBubblePresentation;

  /// The user removed it and the bridge has not answered yet.
  const factory removing() = RemovingMessageBubblePresentation;

  /// A message that has arrived: [message] takes the bubble's place, under the
  /// line it had while it waited, if any, on its way out, and fades its outline.
  const factory delivered({required Widget Function({required Duration? outlineFade}) message}) =
      DeliveredMessageBubblePresentation;
}

final class const SendingMessageBubblePresentation({
  required final String? harnessName,
  required final DateTime? sendingSince,
  required final bool reservesLine,
}) extends QueuedMessageBubblePresentation;

final class const PendingMessageBubblePresentation({
  required final VoidCallback onCancel,
  required final DateTime? sentAt,
}) extends QueuedMessageBubblePresentation;

final class const ReadOnlyPendingMessageBubblePresentation({required final DateTime? sentAt})
    extends QueuedMessageBubblePresentation;

final class const UnavailableCommandBubblePresentation({required final VoidCallback? onRemove})
    extends QueuedMessageBubblePresentation;

final class const FailedMessageBubblePresentation({
  required final bool mayHaveBeenSent,
  required final String? reason,
  required final VoidCallback? onRetry,
  required final VoidCallback? onRemove,
}) extends QueuedMessageBubblePresentation;

final class const RemovingMessageBubblePresentation() extends QueuedMessageBubblePresentation;

final class const DeliveredMessageBubblePresentation({
  required final Widget Function({required Duration? outlineFade}) message,
}) extends QueuedMessageBubblePresentation;

class const QueuedMessageBubble({
  super.key,
  required final String? displayText,
  required final bool isCommand,

  /// Whether the message waits as an invocation card or a bubble. A card's
  /// status line sits under it at the leading edge, a bubble's at the trailing.
  required final PromptTurnShape shape,
  required final int attachmentCount,

  /// This surface retains bounded local previews through bridge queue dispatch.
  /// Evicted previews and prompts from another surface render an attachment
  /// count instead.
  required final List<ComposerAttachment> localAttachments,
  required final QueuedMessageBubblePresentation presentation,

  /// What the prompt shows as while it waits, at the leading edge, when it
  /// reads as something other than a message; null for its bubble or card.
  required final Widget? body,
}) extends StatefulWidget {
  @override
  State<QueuedMessageBubble> createState() => _QueuedMessageBubbleState();
}

class _QueuedMessageBubbleState() extends State<QueuedMessageBubble> {
  /// How long a message waits before it shows its Sending or Queued line at all.
  /// Until then its row has no status line, the same height as the delivered
  /// message, so one delivered by then moves nothing.
  static const _statusDelay = Duration(seconds: 2);

  static const _statusFade = Duration(milliseconds: 240);

  Timer? _statusTimer;
  bool _isStatusDue = false;

  /// Whether the last build outlined the bubble, for a message delivered on it to
  /// fade the outline.
  bool _wasOutlined = false;

  /// The states whose line waits. A failure and an unavailable command need
  /// acting on, so theirs shows at once.
  static bool _waitsForStatus(QueuedMessageBubblePresentation presentation) => switch (presentation) {
    SendingMessageBubblePresentation() ||
    PendingMessageBubblePresentation() ||
    ReadOnlyPendingMessageBubblePresentation() => true,
    UnavailableCommandBubblePresentation() ||
    FailedMessageBubblePresentation() ||
    RemovingMessageBubblePresentation() ||
    DeliveredMessageBubblePresentation() => false,
  };

  static DateTime? _statusClock(QueuedMessageBubblePresentation presentation) => switch (presentation) {
    SendingMessageBubblePresentation(:final sendingSince) => sendingSince,
    PendingMessageBubblePresentation(:final sentAt) => sentAt,
    ReadOnlyPendingMessageBubblePresentation(:final sentAt) => sentAt,
    UnavailableCommandBubblePresentation() ||
    FailedMessageBubblePresentation() ||
    RemovingMessageBubblePresentation() ||
    DeliveredMessageBubblePresentation() => null,
  };

  @override
  void initState() {
    super.initState();
    _syncStatusTimer();
  }

  @override
  void didUpdateWidget(QueuedMessageBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.presentation;
    final presentation = widget.presentation;
    final since = _statusClock(presentation);
    // A line that has shown stays, whatever waiting state the message moves on to,
    // and a state with no send time of its own carries on from the one before it.
    if (_waitsForStatus(previous) != _waitsForStatus(presentation) ||
        (!_isStatusDue && since != null && since != _statusClock(previous))) {
      _syncStatusTimer();
    }
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  void _syncStatusTimer() {
    _statusTimer?.cancel();
    final presentation = widget.presentation;
    final remaining = switch (_statusClock(presentation)) {
      final since? => _statusDelay - clock.now().difference(since),
      null => presentation is SendingMessageBubblePresentation ? _statusDelay : Duration.zero,
    };
    _isStatusDue = remaining <= Duration.zero;
    if (_isStatusDue) return;
    _statusTimer = Timer(remaining, () {
      if (mounted) setState(() => _isStatusDue = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final presentation = widget.presentation;
    final card = switch (widget.shape) {
      final InvocationPromptTurnShape card => card,
      BubblePromptTurnShape() => null,
    };
    // A card already says it is a command.
    final isCommand = widget.isCommand && card == null;
    final body = widget.body;
    final leading = card != null || body != null;
    final edge = leading ? CrossAxisAlignment.start : CrossAxisAlignment.end;
    final wrapEdge = leading ? WrapAlignment.start : WrapAlignment.end;
    final displayText = widget.displayText;
    final attachmentCount = widget.attachmentCount;
    final localAttachments = widget.localAttachments;
    final Widget? status = switch (presentation) {
      // Absent rather than hidden, so that Cancel can't be reached before it shows.
      SendingMessageBubblePresentation(reservesLine: false) ||
      PendingMessageBubblePresentation() ||
      ReadOnlyPendingMessageBubblePresentation() when !_isStatusDue => null,
      SendingMessageBubblePresentation(:final harnessName, reservesLine: false) => _sendingLine(
        prego: prego,
        loc: loc,
        harnessName: harnessName,
      ),
      // A reserved line waits unseen and unread, then fades in where it is.
      SendingMessageBubblePresentation(:final harnessName) => ExcludeSemantics(
        excluding: !_isStatusDue,
        child: AnimatedOpacity(
          opacity: _isStatusDue ? 1 : 0,
          duration: _statusFade,
          child: _sendingLine(prego: prego, loc: loc, harnessName: harnessName),
        ),
      ),
      PendingMessageBubblePresentation(:final onCancel) => Wrap(
        alignment: wrapEdge,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: PregoSpacing.xs,
        runSpacing: PregoSpacing.xs,
        children: [
          _status(
            prego: prego,
            icon: Icon(
              isCommand ? TablerRegular.terminal : TablerRegular.clock,
              size: PregoIconSize.sm,
              color: prego.colors.textTertiary,
            ),
            label: isCommand ? loc.sessionDetailQueuedCommand : loc.sessionDetailQueuedMessage,
            color: prego.colors.textTertiary,
          ),
          TextButton.icon(
            onPressed: onCancel,
            icon: const Icon(TablerRegular.x, size: PregoIconSize.sm),
            label: Text(loc.sessionDetailCancelQueued),
            style: TextButton.styleFrom(
              foregroundColor: prego.colors.textTertiary,
              minimumSize: const Size(44, 44),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: PregoSpacing.md,
              ),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: prego.textTheme.textXs.medium,
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ),
      ReadOnlyPendingMessageBubblePresentation() => _status(
        prego: prego,
        icon: Icon(
          isCommand ? TablerRegular.terminal : TablerRegular.clock,
          size: PregoIconSize.sm,
          color: prego.colors.textTertiary,
        ),
        label: isCommand ? loc.sessionDetailQueuedCommand : loc.sessionDetailQueuedMessage,
        color: prego.colors.textTertiary,
      ),
      UnavailableCommandBubblePresentation(:final onRemove) => Wrap(
        alignment: wrapEdge,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: PregoSpacing.xs,
        runSpacing: PregoSpacing.xs,
        children: [
          _status(
            prego: prego,
            icon: Icon(
              TablerRegular.alert_circle,
              size: PregoIconSize.sm,
              color: prego.colors.fgErrorPrimary,
            ),
            label: loc.sessionDetailUnavailableCommand,
            color: prego.colors.textErrorPrimary,
          ),
          if (onRemove != null) ...[
            TextButton.icon(
              onPressed: onRemove,
              icon: const Icon(TablerRegular.x, size: PregoIconSize.sm),
              label: Text(loc.sessionDetailRemoveQueued),
              style: TextButton.styleFrom(
                foregroundColor: prego.colors.textErrorPrimary,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: PregoSpacing.md,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: prego.textTheme.textXs.medium,
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ],
      ),
      // Wraps so both actions stay reachable in a narrow pane or at large text.
      // The harness's reason, when it gave one, reads as a second line under
      // the failure and fades in with it.
      FailedMessageBubblePresentation(:final mayHaveBeenSent, :final reason, :final onRetry, :final onRemove) => Column(
        crossAxisAlignment: edge,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: wrapEdge,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: PregoSpacing.xs,
            runSpacing: PregoSpacing.xs,
            children: [
              // Inside the Wrap the label is bounded, so it may wrap itself.
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(TablerRegular.alert_circle, size: PregoIconSize.sm, color: prego.colors.fgErrorPrimary),
                  const SizedBox(width: PregoSpacing.xs),
                  Flexible(
                    child: Text(
                      mayHaveBeenSent ? loc.sessionDetailMayNotHaveBeenSent : loc.sessionDetailSendFailed,
                      style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textErrorPrimary),
                    ),
                  ),
                ],
              ),
              if (onRetry != null)
                _action(prego: prego, icon: TablerRegular.refresh, label: loc.sessionDetailRetry, onPressed: onRetry),
              if (onRemove != null)
                _action(prego: prego, icon: TablerRegular.x, label: loc.sessionDetailRemoveQueued, onPressed: onRemove),
            ],
          ),
          if (reason != null) _FailureReason(reason: reason, textAlign: leading ? TextAlign.start : TextAlign.end),
        ],
      ),
      RemovingMessageBubblePresentation() => _status(
        prego: prego,
        icon: Icon(TablerRegular.x, size: PregoIconSize.sm, color: prego.colors.textTertiary),
        label: loc.sessionDetailRemovingMessage,
        color: prego.colors.textTertiary,
      ),
      DeliveredMessageBubblePresentation() => null,
    };

    // Nothing says it is queued before its line does.
    final outlined = status != null && presentation is! SendingMessageBubblePresentation;
    final wasOutlined = _wasOutlined;
    _wasOutlined = outlined;

    // Nothing at all without a status, padding included, so that the row is the
    // same height as the delivered message.
    final statusRail = status == null
        ? const SizedBox.shrink()
        : KeyedSubtree(
            key: ValueKey(presentation.runtimeType),
            child: Padding(
              padding: leading
                  ? const EdgeInsetsDirectional.only(start: PregoSpacing.x2l, bottom: PregoSpacing.xs)
                  : const EdgeInsetsDirectional.only(end: PregoSpacing.x2l, bottom: PregoSpacing.xs),
              child: status,
            ),
          );

    final attachments = [
      if (localAttachments.isNotEmpty) _QueuedAttachmentPreviews(attachments: localAttachments),
      if (attachmentCount > 0 && (localAttachments.isEmpty || displayText == null))
        _QueuedAttachmentCount(count: attachmentCount),
    ];
    return Column(
      crossAxisAlignment: edge,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (presentation case DeliveredMessageBubblePresentation(:final message))
          message(outlineFade: wasOutlined ? _statusFade : null)
        else if (body != null)
          body
        else if (card != null)
          TranscriptMessageMenu.wrap(
            spotlight: PregoMenuSpotlight.listRow,
            text: card.arguments,
            actions: const [],
            builder: (selectionArea) => InvocationCard(
              selectionArea: selectionArea,
              name: card.name,
              source: card.source,
              arguments: card.arguments,
              attachments: attachments,
              outlined: outlined,
              transitionDuration: _statusFade,
            ),
          )
        else
          TranscriptMessageMenu.wrap(
            spotlight: PregoMenuSpotlight.listRow,
            text: displayText,
            actions: const [],
            builder: (selectionArea) => UserMessageBubble(
              selectionArea: selectionArea,
              markdown: displayText,
              attachments: attachments,
              outlined: outlined,
              transitionDuration: _statusFade,
            ),
          ),
        // Cross-fade the status rail between its states, a line's arrival among
        // them, so the swap reads as one row changing state; the enclosing prompt
        // row eases the height difference. Reduced motion keeps the fade, which
        // moves nothing, and the row takes its height at once.
        // Cancelling a queued prompt must not dismiss an in-progress draft.
        TextFieldTapRegion(
          child: AnimatedSwitcher(
            duration: _statusFade,
            // A line on its way out has been overtaken: its Cancel is for a state
            // the message has left.
            transitionBuilder: (child, animation) {
              final outgoing = child.key != statusRail.key;
              return ExcludeSemantics(
                excluding: outgoing,
                child: ExcludeFocus(
                  excluding: outgoing,
                  child: IgnorePointer(
                    ignoring: outgoing,
                    // Delivery takes the line's room at once, for the prompt row to
                    // ease, and the line rides on below the message as it fades.
                    child: Align(
                      alignment: Alignment.topCenter,
                      widthFactor: 1,
                      heightFactor: outgoing && presentation is DeliveredMessageBubblePresentation ? 0 : 1,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                  ),
                ),
              );
            },
            child: statusRail,
          ),
        ),
      ],
    );
  }

  /// The label names the harness, so it wraps rather than overflowing a narrow
  /// pane at large text. The spinner starts only once the line is due.
  Widget _sendingLine({
    required PregoDesignSystem prego,
    required AppLocalizations loc,
    required String? harnessName,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: SizedBox.square(
            dimension: 14,
            child: _isStatusDue ? const PregoActivityIndicator(color: null) : null,
          ),
        ),
        const SizedBox(width: PregoSpacing.xs),
        Flexible(
          child: Text(
            harnessName != null ? loc.sessionDetailSendingToHarness(harnessName) : loc.sessionDetailSendingMessage,
            style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary),
          ),
        ),
      ],
    );
  }

  Widget _action({
    required PregoDesignSystem prego,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: PregoIconSize.sm),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: prego.colors.textErrorPrimary,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: PregoSpacing.md),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: prego.textTheme.textXs.medium,
        shape: const StadiumBorder(),
      ),
    );
  }

  Widget _status({
    required PregoDesignSystem prego,
    required Widget icon,
    required String label,
    required Color color,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: PregoSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: prego.textTheme.textXs.medium.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// A failed send's reason. A long one stops at a few lines; tapping it shows
/// the rest, and the enclosing prompt row eases the height change.
class const _FailureReason({required final String reason, required final TextAlign textAlign}) extends StatefulWidget {
  @override
  State<_FailureReason> createState() => _FailureReasonState();
}

class _FailureReasonState() extends State<_FailureReason> {
  static const _collapsedLines = 4;

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final style = prego.textTheme.textXs.regular.copyWith(color: prego.colors.textSecondary);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xs),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // As wide as the message bubble at most, so the line reads as part of
          // the message instead of running across the pane.
          final maxWidth = UserMessageBubble.maxContentWidth(rowWidth: constraints.maxWidth);
          final painter = TextPainter(
            text: TextSpan(text: widget.reason, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: _collapsedLines,
          )..layout(maxWidth: maxWidth);
          final truncated = painter.didExceedMaxLines;
          painter.dispose();
          final text = ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Text(
              widget.reason,
              style: style,
              textAlign: widget.textAlign,
              maxLines: _expanded ? null : _collapsedLines,
              overflow: _expanded ? null : TextOverflow.ellipsis,
            ),
          );
          if (!truncated) return text;
          return Semantics(
            button: true,
            expanded: _expanded,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _expanded = !_expanded),
                child: text,
              ),
            ),
          );
        },
      ),
    );
  }
}

class const _QueuedAttachmentPreviews({required final List<ComposerAttachment> attachments}) extends StatelessWidget {
  static const double _thumbnailSize = 64;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.sm),
      child: Wrap(
        spacing: PregoSpacing.sm,
        runSpacing: PregoSpacing.sm,
        children: [
          for (final attachment in attachments)
            switch (attachment) {
              ComposerFileAttachment(:final filename) ||
              ComposerHostFileAttachment(:final filename) => _QueuedFilePreview(
                fileName: filename,
                size: _thumbnailSize,
              ),
              ComposerImageAttachment(:final filename, :final bytes) => Semantics(
                image: true,
                label: filename ?? context.loc.sessionDetailAttachedImage,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(prego.radius.lg),
                  child: Image.memory(
                    bytes,
                    width: _thumbnailSize,
                    height: _thumbnailSize,
                    cacheWidth: (_thumbnailSize * MediaQuery.devicePixelRatioOf(context)).round(),
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: prego.colors.bgSurface2,
                      child: Icon(TablerRegular.photo_off, color: prego.colors.textSecondary),
                    ),
                  ),
                ),
              ),
            },
        ],
      ),
    );
  }
}

/// A queued file, named the way its staged tile was.
class const _QueuedFilePreview({required final String fileName, required final double size}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: fileName,
      child: Tooltip(
        message: fileName,
        excludeFromSemantics: true,
        child: ExcludeSemantics(
          child: SizedBox.square(
            dimension: size,
            child: PregoFileAttachmentFace(fileName: fileName),
          ),
        ),
      ),
    );
  }
}

class const _QueuedAttachmentCount({required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.sm),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(TablerRegular.paperclip, size: PregoIconSize.sm, color: prego.colors.textBrandPrimary),
          const SizedBox(width: PregoSpacing.xs),
          Text(
            context.loc.sessionDetailQueuedAttachmentCount(count),
            style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textBrandPrimary),
          ),
        ],
      ),
    );
  }
}
