import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../../../widgets/chat_link.dart";
import "../../../widgets/defer_until_route_open.dart";
import "../../../widgets/markdown_styles.dart";
import "../session_detail_presentation_scope.dart";
import "text_part_widget.dart";

/// Opens [markdown] that a transcript row stands for, such as a compaction's
/// summary, in a reading sheet on touch or a dialog under a pointer.
Future<void> showTranscriptMarkdownSheet({
  required BuildContext context,
  required String title,
  required String markdown,
}) {
  final scope = SessionDetailPresentationScope.read(context);
  return showPregoModal<void>(
    context: context,
    title: title,
    width: PregoModalWidth.reading,
    // The sheet's route does not inherit the page's scope, which its images
    // and their viewer read.
    builder: (modalContext) => scope.around(
      openSession: scope.openSession,
      child: DeferUntilRouteOpen(
        contentLength: markdown.length,
        child: PregoReadableSelectionArea(
          child: TranscriptSheetMarkdown(
            markdown: markdown,
            onTapLink: buildMarkdownLinkTapHandler(context: context, openExternalLink: scope.openExternalLink),
          ),
        ),
      ),
    ),
  );
}

/// [markdown] as a transcript sheet reads it, with the transcript's blocks
/// and images. Its images read the [SessionDetailPresentationScope] above it.
class const TranscriptSheetMarkdown({
  super.key,
  required final String markdown,
  required final MarkdownTapLinkCallback onTapLink,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final styleSheet = buildSessionMarkdownStyleSheet(
      prego: prego,
      paragraphStyle: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
    );
    Widget buildImage(Uri uri, String? title, String? alt) =>
        MarkdownMessageImage(uri: uri, semanticLabel: alt, isStreaming: false);
    return MarkdownBody(
      data: markdown,
      selectable: false,
      blockSyntaxes: sessionMarkdownBlockSyntaxes,
      imageBuilder: buildImage,
      onTapLink: onTapLink,
      builders: {"a": ChatLinkMarkdownBuilder(onTapLink: onTapLink, imageBuilder: buildImage)},
      styleSheet: styleSheet,
      bulletBuilder: buildMarkdownBulletBuilder(styleSheet: styleSheet),
    );
  }
}
