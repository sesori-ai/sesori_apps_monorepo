import "dart:async";

import "package:flutter/rendering.dart" show OverflowBoxFit;
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:markdown/markdown.dart" as md;
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "../platform/external_link_opener.dart";
import "chat_link.dart";
import "code_block.dart";

/// Creates a [MarkdownBody.onTapLink] handler backed by product-owned link
/// policy. A tap on a link the policy won't open still answers, with an alert.
MarkdownTapLinkCallback buildMarkdownLinkTapHandler({
  required BuildContext context,
  required ExternalLinkOpener openExternalLink,
}) {
  // ignore: no_slop_linter/prefer_required_named_parameters, callback signature is defined by MarkdownBody.onTapLink
  return (String text, String? href, String title) {
    final uri = Uri.tryParse(href ?? "");
    if (uri == null || !isAllowedExternalLinkUri(uri: uri)) {
      showLinkCantOpen(context: context, reason: null);
      return;
    }
    unawaited(openExternalLink(url: uri, mode: UrlLaunchMode.externalApp).then<void>((_) {}));
  };
}

/// Answers a tap on a link the app can't open, saying why when [reason] is
/// given.
void showLinkCantOpen({required BuildContext context, required String? reason}) =>
    PregoPopupAlertPresenter.of(context).show(
      title: context.loc.sesoriLinkCantOpen,
      content: PregoPopupAlertContent(message: reason),
      variant: PregoPopupAlertsNotificationsVariant.error,
    );

/// One line of Markdown as plain text: without a leading list or heading
/// marker, with links as their text, and without bold or code marks.
// ponytail: covers the Markdown agents write in titles and first lines; a full Markdown-to-text pass if stray marks show.
String markdownLinePlainText({required String line}) => line
    .trim()
    .replaceFirst(RegExp(r"^(#+|[-*+]|\d+[.)])\s+"), "")
    .replaceAllMapped(RegExp(r"\[([^\]]*)\]\([^)]*\)"), (match) => match[1] ?? "")
    .replaceAll(RegExp(r"\*\*|`"), "");

/// Whether [uri] is a link that may open outside the app: a web page without
/// credentials in it, or an email address.
bool isAllowedExternalLinkUri({required Uri uri}) {
  final scheme = uri.scheme.toLowerCase();
  return switch (scheme) {
    "http" || "https" => uri.host.isNotEmpty && uri.userInfo.isEmpty,
    "mailto" => uri.path.isNotEmpty,
    _ => false,
  };
}

// ignore: no_slop_linter/prefer_required_named_parameters, paragraphStyle is an optional override
MarkdownStyleSheet buildSessionMarkdownStyleSheet({
  required PregoDesignSystem prego,
  TextStyle? paragraphStyle,
}) {
  // Every surface sets its headings: on iOS and macOS the SDK's fallback is
  // Cupertino's, in the system font and far larger than the prose. They keep
  // the phone's sizes on desktop too, as the transcript prose does, so none
  // reads smaller than its paragraph. The weight stays the scale's.
  final headings = PregoTextTheme.light;
  TextStyle heading(FontVariation size) => size.bold.copyWith(
    color: paragraphStyle?.color ?? prego.colors.textPrimary,
    fontWeight: prego.textTheme.textSm.bold.fontWeight,
  );
  // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
  final headingPadding = prego.isDesktopScale ? EdgeInsets.zero.copyWith(top: PregoSpacing.lg) : null;
  final paragraph = paragraphStyle ?? prego.textTheme.textSm.regular;
  return _withTablesAndRules(
    prego: prego,
    sheet: MarkdownStyleSheet(
      p: paragraph,
      listBullet: paragraph,
      h1: heading(headings.textXl),
      h2: heading(headings.textLg),
      h3: heading(headings.textMd),
      h4: heading(headings.textSm),
      h5: heading(headings.textSm),
      h6: heading(headings.textSm),
      h1Padding: headingPadding,
      h2Padding: headingPadding,
      h3Padding: headingPadding,
      h4Padding: headingPadding,
      h5Padding: headingPadding,
      h6Padding: headingPadding,
      // The renderer wraps every code block, a [CodeBlock] included, in this box,
      // so it is the only one.
      codeblockDecoration: _codeBlockDecoration(prego: prego),
      code: TextStyle(
        fontSize: prego.textTheme.inlineCodeSize,
        color: prego.colors.textPrimary,
      ).monospace,
      // The Material fallback fills quotes with the default purple palette's
      // light surface, which Prego leaves unset: unreadable in dark mode.
      blockquotePadding: const EdgeInsets.only(left: 12, top: 2, bottom: 2),
      blockquoteDecoration: _blockquoteDecoration(prego: prego),
    ),
  );
}

/// The same raised inset as a tool's output, so code reads alike wherever it
/// appears and stands off the grey page in both themes.
// ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
BoxDecoration _codeBlockDecoration({required PregoDesignSystem prego}) => prego.isDesktopScale
    // The desktop page is too near the usual fill in light, and it glares in dark.
    ? BoxDecoration(
        color: prego.colors.brightness == .light ? prego.colors.bgSurface1 : prego.colors.bgSurface2,
        borderRadius: BorderRadius.circular(PregoRadius.md),
        border: Border.all(color: prego.colors.borderSecondary),
      )
    : BoxDecoration(
        color: prego.colors.bgSurface4,
        borderRadius: BorderRadius.circular(PregoRadius.xs),
      );

BoxDecoration _blockquoteDecoration({required PregoDesignSystem prego}) => BoxDecoration(
  border: Border(left: BorderSide(color: prego.colors.fgQuaternary, width: 3)),
);

/// Explicit so no surface falls back to the SDK's Material defaults: row lines
/// under a start-aligned header, and a hairline rule.
MarkdownStyleSheet _withTablesAndRules({required PregoDesignSystem prego, required MarkdownStyleSheet sheet}) {
  final line = BorderSide(color: prego.colors.borderSecondary);
  return sheet.copyWith(
    tableBorder: TableBorder(horizontalInside: line),
    tableHeadAlign: TextAlign.start,
    tableCellsPadding: const EdgeInsets.only(right: PregoSpacing.lg, top: 6, bottom: 6),
    horizontalRuleDecoration: BoxDecoration(border: Border(top: line)),
  );
}

/// Figma chat typography shared by outgoing bubbles and assistant responses.
MarkdownStyleSheet buildChatMessageMarkdownStyleSheet({required PregoDesignSystem prego}) {
  final foreground = prego.colors.textPrimary;
  final body = prego.textTheme.chat.regular.copyWith(color: foreground, letterSpacing: 0.14);
  final base = buildSessionMarkdownStyleSheet(
    prego: prego,
    paragraphStyle: body,
  );

  // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
  final desktop = prego.isDesktopScale;
  // Tight list items carry no paragraph, so they take only the block gap.
  return base.copyWith(
    blockSpacing: desktop ? PregoSpacing.xs : null,
    pPadding: desktop ? const EdgeInsets.symmetric(vertical: PregoSpacing.xxs) : null,
    // [ChatLinkMarkdownBuilder] keeps the surrounding text's size and weight
    // and takes only this colour.
    a: body.copyWith(color: prego.colors.textBrandSecondary),
    // Chat renders fenced blocks as a [CodeBlock], so this only reaches inline code.
    //
    // The chip must stay translucent: a paragraph paints its selection
    // highlight before its glyphs, so an opaque run background covers the
    // highlight and a selection crossing inline code looks like it skipped it.
    code: base.code?.copyWith(color: foreground, backgroundColor: prego.colors.alphaBlack10),
    em: body.copyWith(fontStyle: FontStyle.italic),
    strong: body.copyWith(fontWeight: prego.textTheme.chat.bold.fontWeight),
    del: body.copyWith(decoration: TextDecoration.lineThrough),
    blockquote: body,
    checkbox: body,
    listBullet: body,
    tableHead: body.copyWith(fontWeight: prego.textTheme.chat.bold.fontWeight),
    tableBody: body,
  );
}

/// Custom [MarkdownBody.builders] for session chat markdown. Replaces the
/// default fenced-code-block rendering with a syntax-highlighted, copyable
/// [CodeBlock], and links with an icon and a short label that [onTapLink]
/// opens. Pass `highlightEnabled: false` while a message is streaming so code
/// is not re-tokenized on every token delta.
Map<String, MarkdownElementBuilder> buildSessionMarkdownBuilders({
  required bool highlightEnabled,
  required String? copyTooltip,
  required MarkdownTapLinkCallback onTapLink,
  required MarkdownImageBuilder? imageBuilder,
}) {
  return <String, MarkdownElementBuilder>{
    "pre": CodeBlockMarkdownBuilder(
      highlightEnabled: highlightEnabled,
      copyTooltip: copyTooltip,
    ),
    "a": ChatLinkMarkdownBuilder(onTapLink: onTapLink, imageBuilder: imageBuilder),
  };
}

/// The list markers of a [MarkdownBody] with [styleSheet], as the package draws
/// them, but on one line: its column fits two digits and breaks a longer number.
/// Such a number starts further left instead, so the dots stay in line.
MarkdownBulletBuilder
buildMarkdownBulletBuilder({required MarkdownStyleSheet styleSheet}) =>
    // ignore: no_slop_linter/prefer_required_named_parameters, callback signature is defined by MarkdownBody.bulletBuilder
    (parameters) => switch (parameters.style) {
      BulletStyle.unorderedList => Text("•", textAlign: TextAlign.center, style: styleSheet.listBullet),
      BulletStyle.orderedList => OverflowBox(
        alignment: Alignment.centerRight,
        minWidth: 0,
        maxWidth: double.infinity,
        fit: OverflowBoxFit.deferToChild,
        child: Text("${parameters.index + 1}.", softWrap: false, style: styleSheet.listBullet),
      ),
    };

/// Renders a raw HTML block as a code block instead of dropping it.
///
/// The default [md.HtmlBlockSyntax] emits a bare text node under the document
/// root, and the Markdown widget skips text directly under the root, so a
/// pasted HTML page or error body silently disappears from the message. Chat
/// text is never trusted markup anyway, so showing the source is the honest
/// rendering, and a code block keeps its whitespace and stays copyable.
class const _LiteralHtmlBlockSyntax() extends md.HtmlBlockSyntax {
  @override
  md.Node parse(md.BlockParser parser) => md.Element("pre", [md.Text(super.parse(parser).textContent.trim())]);
}

/// Custom [MarkdownBody.blockSyntaxes] for session chat markdown.
const sessionMarkdownBlockSyntaxes = <md.BlockSyntax>[_LiteralHtmlBlockSyntax()];

/// Style sheet for the legal documents (terms, privacy) the backend serves as
/// markdown: a long-form reading layout with headings, numbered clauses and the
/// occasional inline link.
MarkdownStyleSheet buildLegalMarkdownStyleSheet({required PregoDesignSystem prego}) {
  final body = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
  return _withTablesAndRules(
    prego: prego,
    sheet: MarkdownStyleSheet(
      h1: prego.textTheme.textXl.bold.copyWith(color: prego.colors.textPrimary),
      h2: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary),
      h3: prego.textTheme.textSm.bold.copyWith(color: prego.colors.textPrimary),
      h1Padding: const EdgeInsets.only(bottom: PregoSpacing.md),
      h2Padding: const EdgeInsets.only(top: PregoSpacing.x2l, bottom: PregoSpacing.xxs),
      h3Padding: const EdgeInsets.only(top: PregoSpacing.lg, bottom: PregoSpacing.xxs),
      p: body,
      listBullet: body,
      strong: body.copyWith(
        color: prego.colors.textPrimary,
        // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
        fontWeight: prego.isDesktopScale ? FontWeight.w500 : FontWeight.w600,
      ),
      a: body.copyWith(
        color: prego.colors.textBrandSecondary,
        decoration: TextDecoration.underline,
      ),
      code: body.copyWith(color: prego.colors.textPrimary).monospace,
      codeblockDecoration: _codeBlockDecoration(prego: prego),
      blockquotePadding: const EdgeInsets.only(left: 12, top: 2, bottom: 2),
      blockquoteDecoration: _blockquoteDecoration(prego: prego),
    ),
  );
}

MarkdownStyleSheet buildAgreementMarkdownStyleSheet({required PregoDesignSystem prego}) {
  final paragraph = prego.textTheme.textSm.regular.copyWith(
    color: prego.colors.textPrimary,
  );
  return MarkdownStyleSheet(
    p: paragraph,
    a: paragraph.copyWith(
      decoration: TextDecoration.underline,
    ),
    textAlign: WrapAlignment.center,
    pPadding: EdgeInsets.zero,
    blockSpacing: 0,
  );
}
