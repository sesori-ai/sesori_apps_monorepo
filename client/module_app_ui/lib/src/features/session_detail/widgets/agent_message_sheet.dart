import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../widgets/defer_until_route_open.dart";
import "../../../widgets/markdown_styles.dart";
import "../session_detail_presentation_scope.dart";
import "transcript_markdown_sheet.dart";

/// One message between Sesori and its agent [agentName] ([agentId]), going
/// [direction], whose recipient and text are known, with the [workItem] it
/// handed the agent, if any. [isPreview] says [text] is only its start.
typedef AgentMessage = ({
  String agentId,
  String agentName,
  String text,
  int? sentAt,
  SesoriMessageDirection direction,
  SesoriWorkItemRef? workItem,
  bool isPreview,
});

/// [line] as a message the sheet shows, or null for one Sesori is still
/// sending, failed to send, or whose recipient the bridge did not name.
AgentMessage? agentMessageOf({required AgentTalkLine line}) => switch (line) {
  AgentTalkFromAgent(:final agentId, :final agentName, :final text, :final sentAt) => (
    agentId: agentId,
    agentName: agentName,
    text: text,
    sentAt: sentAt,
    direction: SesoriMessageDirection.toSesori,
    workItem: null,
    isPreview: false,
  ),
  AgentTalkFromSesori(status: TranscriptStepStatus.failed) || AgentTalkFromSesori(message: null) => null,
  AgentTalkFromSesori(
    message: (:final agentId, :final agentName, :final text)?,
    :final sentAt,
    :final workItem,
    :final isPreview,
  ) =>
    (
      agentId: agentId,
      agentName: agentName,
      text: text,
      sentAt: sentAt,
      direction: SesoriMessageDirection.toAgent,
      workItem: workItem,
      isPreview: isPreview,
    ),
};

/// Opens [message] in a sheet on touch or a dialog under a pointer: who sent
/// it to whom and when, its text, and below it [reply], the next message the
/// other way, when there is one. Its ⋯ menu, and the chip of a work item the
/// message handed over, open the agent's page through [openAgent], which
/// shows its work.
Future<void> showAgentMessageSheet({
  required BuildContext context,
  required AgentMessage message,
  required AgentMessage? reply,
  required void Function({required String agentId, required String agentName}) openAgent,
}) {
  final loc = context.loc;
  final scope = SessionDetailPresentationScope.read(context);
  final onTapLink = buildMarkdownLinkTapHandler(context: context, openExternalLink: scope.openExternalLink);
  return showPregoModal<void>(
    context: context,
    title: switch (message.direction) {
      SesoriMessageDirection.toAgent => loc.agentMessageFromSesori(message.agentName),
      SesoriMessageDirection.toSesori => loc.agentMessageToSesori(message.agentName),
    },
    width: PregoModalWidth.reading,
    // The sheet's route does not inherit the page's scope, which its images
    // and their viewer read.
    builder: (modalContext) => scope.around(
      openSession: scope.openSession,
      child: DeferUntilRouteOpen(
        contentLength: message.text.length + (reply?.text.length ?? 0),
        child: AgentMessageSheetBody(
          message: message,
          reply: reply,
          onTapLink: onTapLink,
          onOpenAgent: () {
            Navigator.of(modalContext).pop();
            openAgent(agentId: message.agentId, agentName: message.agentName);
          },
        ),
      ),
    ),
  );
}

/// The body of [showAgentMessageSheet].
class const AgentMessageSheetBody({
  super.key,
  required final AgentMessage message,
  required final AgentMessage? reply,
  required final MarkdownTapLinkCallback onTapLink,
  required final VoidCallback onOpenAgent,
}) extends StatelessWidget {
  /// Finds the ⋯ menu's Open item in widget tests.
  static const openAgentKey = ValueKey("agentMessage.openAgent");

  /// Finds the handed-over work item's chip in widget tests.
  static const workItemKey = ValueKey("agentMessage.workItem");

  /// Finds the Preview tag of a message the app has only the start of, in
  /// widget tests.
  static const previewKey = ValueKey("agentMessage.preview");

  /// Finds the reply in widget tests.
  static const replyKey = ValueKey("agentMessage.reply");

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final reply = this.reply;
    final metaStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary);
    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: prego.spacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: prego.spacing.md,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  spacing: prego.spacing.sm,
                  children: [
                    if (message.sentAt case final sentAt?)
                      Text(context.formatMessageTimestamp(sentAt), style: metaStyle),
                    if (message.isPreview) PregoTag(key: previewKey, label: loc.agentMessagePreview, accent: null),
                  ],
                ),
              ),
              PregoAnchorMenu(
                flat: true,
                placement: PregoMenuPlacement.belowRightAligned,
                entriesBuilder: () => [
                  PregoMenuItem(
                    key: openAgentKey,
                    title: loc.agentMessageOpenAgent(message.agentName),
                    subtitle: null,
                    isSelected: false,
                    isEnabled: true,
                    leadingIcon: TablerRegular.user,
                    shortcutLabel: null,
                    onTap: onOpenAgent,
                  ),
                ],
                triggerBuilder: (context, openMenu) => PregoButtonsSolid.iconOnly(
                  leadingIcon: TablerRegular.dots,
                  semanticLabel: loc.agentMessageActions,
                  showsTooltip: true,
                  hierarchy: PregoButtonsSolidHierarchy.tertiary,
                  size: PregoButtonsSolidSize.sm,
                  onPressed: openMenu,
                ),
              ),
            ],
          ),
          PregoReadableSelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: prego.spacing.md,
              children: [
                _MessageBody(message: message, onTapLink: onTapLink, onOpenAgent: onOpenAgent),
                if (reply != null)
                  Container(
                    key: replyKey,
                    padding: EdgeInsets.symmetric(horizontal: prego.spacing.md, vertical: prego.spacing.sm),
                    decoration: BoxDecoration(
                      border: Border.all(color: prego.colors.borderSecondary),
                      borderRadius: BorderRadius.circular(PregoRadius.xs),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: prego.spacing.xs,
                      children: [
                        Wrap(
                          spacing: prego.spacing.sm,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: loc.agentMessageReplyFrom(switch (reply.direction) {
                                      SesoriMessageDirection.toSesori => reply.agentName,
                                      SesoriMessageDirection.toAgent => loc.sesoriTalkSesori,
                                    }),
                                    style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary),
                                  ),
                                  if (reply.sentAt case final sentAt?)
                                    TextSpan(text: " · ${context.formatMessageTimestamp(sentAt)}"),
                                ],
                              ),
                              style: metaStyle,
                            ),
                            if (reply.isPreview)
                              PregoTag(key: previewKey, label: loc.agentMessagePreview, accent: null),
                          ],
                        ),
                        _MessageBody(message: reply, onTapLink: onTapLink, onOpenAgent: onOpenAgent),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// [message]'s text, ending in an ellipsis when it is only the start, and
/// below it the chip of the work item it handed over, which opens the agent
/// through [onOpenAgent].
class const _MessageBody({
  required final AgentMessage message,
  required final MarkdownTapLinkCallback onTapLink,
  required final VoidCallback onOpenAgent,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.prego.spacing.md,
      children: [
        TranscriptSheetMarkdown(
          markdown: message.isPreview ? "${message.text}…" : message.text,
          onTapLink: onTapLink,
        ),
        if (message.workItem case final item?)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SelectionContainer.disabled(
              child: PregoButtonsSolid(
                key: AgentMessageSheetBody.workItemKey,
                label: item.name,
                leadingIcon: TablerRegular.checklist,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.sm,
                onPressed: onOpenAgent,
              ),
            ),
          ),
      ],
    );
  }
}
