import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../../widgets/markdown_styles.dart";
import "../file_preview/file_reference_code_syntax.dart";
import "../session_detail_markdown_link_handler.dart";
import "attachment_collection_widget.dart";
import "invocation_card.dart";
import "sent_bubble_landing.dart";
import "transcript_message_menu.dart";
import "transcript_motion.dart";
import "user_prompt_markdown_image.dart";

/// A user message in the transcript, as a bubble or an invocation card, with
/// its [TranscriptMessageMenu] when it has text or can be edited.
class const UserMessageCard({
  super.key,
  required final MessageWithParts message,

  /// Whether the message is an invocation card or a bubble.
  required final PromptTurnShape shape,

  /// How long to fade the outline this message's bubble had while it waited, or
  /// null when it had none.
  required final Duration? outlineFade,

  /// Whether the composer is editing this message, which keeps it outlined.
  required final bool editing,

  /// The menu's Edit and resend, or null when the session offers no edit.
  required final VoidCallback? onEdit,
}) extends StatefulWidget {
  @override
  State<UserMessageCard> createState() => _UserMessageCardState();

  /// The message's text, or null when it has only attachments.
  static String? markdownOf({required MessageWithParts message}) {
    final text = message.parts.whereType<MessagePartText>().map((part) => part.text).join("\n");
    return text.isEmpty ? null : text;
  }

  /// The menu's own actions for a user message, on its row and on its pin.
  static List<PregoMenuItem> actionsOf({required AppLocalizations loc, required VoidCallback? onEdit}) => [
    if (onEdit != null)
      PregoMenuItem(
        leadingIcon: TablerRegular.pencil,
        title: loc.sessionDetailEditAndResend,
        subtitle: null,
        isSelected: false,
        shortcutLabel: null,
        onTap: onEdit,
      ),
  ];

  /// The outline a waiting or edited message's surface has while [outlined].
  static Color outlineOf({required PregoDesignSystem prego, required bool outlined}) =>
      prego.colors.borderBrand.withValues(alpha: outlined ? 0.55 : 0);

  /// The message's attachments, as its bubble shows them.
  static Widget attachmentsOf({required MessageWithParts message}) => AttachmentCollectionWidget(
    sessionId: message.info.sessionID,
    attachments: _attachments(message: message),
  );

  /// The message's attachments, as its invocation card shows them: none when
  /// it has none, so the card keeps no room for them.
  static List<Widget> cardAttachmentsOf({required MessageWithParts message}) => [
    if (_attachments(message: message) case final attachments
        when attachments.any((attachment) => attachment is! MessageAttachmentUnknown))
      AttachmentCollectionWidget(sessionId: message.info.sessionID, attachments: attachments),
  ];

  static List<MessageAttachment> _attachments({required MessageWithParts message}) =>
      message.parts.whereType<MessagePartFile>().map((part) => part.attachment).whereType<MessageAttachment>().toList();
}

class _UserMessageCardState() extends State<UserMessageCard> {
  late bool _outlined = widget.outlineFade != null;

  /// The row's next build no longer has an outline to fade, and this one still fades.
  late final Duration _transitionDuration = widget.outlineFade ?? Duration.zero;

  @override
  void initState() {
    super.initState();
    if (!_outlined) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _outlined = false);
    });
  }

  /// Whether this build starts or ends the edit's outline.
  bool _editingChanged = false;

  @override
  void didUpdateWidget(covariant UserMessageCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _editingChanged = oldWidget.editing != widget.editing;
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final actions = UserMessageCard.actionsOf(loc: context.loc, onEdit: widget.onEdit);
    final outlined = _outlined || widget.editing;
    // The edit's outline comes and goes in the transcript's motion, only in
    // the build that changes it, so nothing else about the bubble animates.
    final transitionDuration = _editingChanged && !context.isReducedMotion
        ? transcriptMotionDuration
        : _transitionDuration;
    if (widget.shape case InvocationPromptTurnShape(:final name, :final source, :final arguments)) {
      return TranscriptMessageMenu.wrap(
        anchorRect: null,
        spotlight: PregoMenuSpotlight.listRow,
        text: arguments,
        actions: actions,
        builder: (selectionArea) => InvocationCard(
          name: name,
          source: source,
          arguments: arguments,
          attachments: UserMessageCard.cardAttachmentsOf(message: message),
          outlined: outlined,
          transitionDuration: transitionDuration,
          selectionArea: selectionArea,
        ),
      );
    }
    final markdown = UserMessageCard.markdownOf(message: message);
    return TranscriptMessageMenu.wrap(
      anchorRect: null,
      spotlight: PregoMenuSpotlight.listRow,
      text: markdown,
      actions: actions,
      builder: (selectionArea) => UserMessageBubble(
        markdown: markdown,
        attachments: [UserMessageCard.attachmentsOf(message: message)],
        outlined: outlined,
        transitionDuration: transitionDuration,
        selectionArea: selectionArea,
      ),
    );
  }
}

/// The shared surface and Markdown body for settled and queued user messages.
class const UserMessageBubble({
  super.key,
  required final String? markdown,
  required final List<Widget> attachments,
  required final bool outlined,
  required final Duration transitionDuration,

  /// The key of the text's selection area, through which a message menu
  /// selects it; null where no menu does.
  required final GlobalKey<PregoReadableSelectionAreaState>? selectionArea,
}) extends StatelessWidget {
  /// Space around the surface, inside the row.
  static const margin = EdgeInsets.symmetric(horizontal: PregoSpacing.xl, vertical: PregoSpacing.xs);

  /// Space between the surface's edge and its content.
  static const double padding = 10;

  static const double radius = PregoRadius.xl;

  /// The widest the content may be in a row [rowWidth] wide.
  static double maxContentWidth({required double rowWidth}) => (rowWidth - margin.horizontal) * 0.76 - padding * 2;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;

    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: .centerRight,
        child: SentBubbleSlot(
          text: markdown,
          child: AnimatedContainer(
            duration: transitionDuration,
            curve: Curves.easeInOutCubic,
            margin: margin,
            padding: const EdgeInsets.all(padding),
            constraints: BoxConstraints(
              maxWidth: maxContentWidth(rowWidth: constraints.maxWidth) + padding * 2,
            ),
            decoration: BoxDecoration(
              color:
                  // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
                  PregoInteractionScope.of(context) == PregoInteractionMode.pointer && prego.colors.brightness == .light
                  ? prego.colors.bgSurface1
                  : prego.colors.bgSurface2,
              borderRadius: BorderRadius.circular(radius),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: UserMessageCard.outlineOf(prego: prego, outlined: outlined),
              ),
            ),
            child: UserMessageBubbleContent(
              markdown: markdown,
              attachments: attachments,
              alignment: .end,
              selectionArea: selectionArea,
            ),
          ),
        ),
      ),
    );
  }
}

/// A user bubble's content without its surface: the attachments over the
/// Markdown body. The pinned prompt paints this same content on its own
/// surface, so a pin and the bubble it stands in for are pixel-identical.
class const UserMessageBubbleContent({
  super.key,
  required final String? markdown,
  required final List<Widget> attachments,

  /// Where the content sits: a bubble's at its end, a card's at its start.
  required final CrossAxisAlignment alignment,

  /// The key of the text's selection area, through which a message menu
  /// selects it; null where no menu does.
  required final GlobalKey<PregoReadableSelectionAreaState>? selectionArea,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final markdown = this.markdown;
    final onTapLink = buildSessionDetailMarkdownLinkTapHandler(context: context);
    final styleSheet = buildChatMessageMarkdownStyleSheet(prego: context.prego);
    final buildImage = _promptImageBuilder(context: context);
    return Column(
      crossAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        ...attachments,
        if (markdown != null)
          PregoReadableSelectionArea(
            key: selectionArea,
            child: MarkdownBody(
              data: markdown,
              selectable: false,
              softLineBreak: true,
              onTapLink: onTapLink,
              imageBuilder: buildImage,
              styleSheet: styleSheet,
              bulletBuilder: buildMarkdownBulletBuilder(styleSheet: styleSheet),
              blockSyntaxes: sessionMarkdownBlockSyntaxes,
              inlineSyntaxes: sessionMarkdownInlineSyntaxes,
              builders: buildSessionMarkdownBuilders(
                highlightEnabled: true,
                copyTooltip: context.loc.sessionDetailCopy,
                onTapLink: onTapLink,
                imageBuilder: buildImage,
              ),
            ),
          ),
      ],
    );
  }
}

MarkdownImageBuilder _promptImageBuilder({required BuildContext context}) =>
    (uri, _, alt) => buildUserPromptMarkdownImage(context: context, uri: uri, semanticLabel: alt);
