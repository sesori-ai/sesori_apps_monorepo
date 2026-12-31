import "dart:async";

import "package:flutter/foundation.dart" show defaultTargetPlatform;
import "package:flutter/rendering.dart" show SelectedContent;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:markdown/markdown.dart" as md;
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "../platform/file_reveal_scope.dart";
import "../utils/copy_text_to_clipboard.dart";

/// Renders every Markdown link in chat as one inline [ChatLink]: an icon and a
/// short label in the link colour, as [presentChatLink] describes it.
///
/// A picture that is a link shows as [imageBuilder] draws it, with the link's
/// entries in its context menu. Null leaves pictures to the Markdown around it.
class ChatLinkMarkdownBuilder({
  required final MarkdownTapLinkCallback onTapLink,
  required final MarkdownImageBuilder? imageBuilder,
}) extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final href = element.attributes["href"];
    // Image links keep the default rendering so the image still shows.
    if (href == null) return null;
    if (element.children?.any((child) => child is md.Element && child.tag == "img") ?? false) {
      return _pictureLink(element: element, href: href);
    }
    final text = element.textContent;
    // The surrounding text's size and weight, in the link colour.
    final style = (parentStyle ?? preferredStyle)?.copyWith(
      color: preferredStyle?.color,
      decoration: TextDecoration.none,
    );
    return Text.rich(
      WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: ChatLink(
          href: href,
          presentation: presentChatLink(href: href, text: text),
          style: style,
          onTap: () => onTapLink(text, href, element.attributes["title"] ?? ""),
        ),
      ),
    );
  }

  /// The picture of a link that holds nothing else, else null.
  Widget? _pictureLink({required md.Element element, required String href}) {
    final imageBuilder = this.imageBuilder;
    if (imageBuilder == null) return null;
    if (element.children case [md.Element(tag: "img", :final attributes)]) {
      final uri = Uri.tryParse(attributes["src"] ?? "");
      if (uri == null) return null;
      return _ChatLinkMenu(
        href: href,
        presentation: presentChatLink(href: href, text: href),
        child: LinkedPictureScope(
          openLink: () => onTapLink(attributes["alt"] ?? "", href, element.attributes["title"] ?? ""),
          child: imageBuilder(uri, attributes["title"], attributes["alt"]),
        ),
      );
    }
    return null;
  }
}

/// Opens the link a picture stands for. The picture reads it for when it can't
/// be drawn, since a tap on a drawn one shows the picture.
class const LinkedPictureScope({super.key, required final VoidCallback openLink, required super.child})
    extends InheritedWidget {
  static VoidCallback? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LinkedPictureScope>()?.openLink;

  @override
  bool updateShouldNotify(LinkedPictureScope oldWidget) => openLink != oldWidget.openLink;
}

/// A link in chat. A press dims it, a desktop hover shows the full [href], and
/// selecting any part of it copies [href]. The context menu opened on it starts
/// with copying its address, or a file's path, then showing a file of this
/// computer in its file manager.
class const ChatLink({
  super.key,
  required final String href,
  required final ChatLinkPresentation presentation,
  required final TextStyle? style,
  required final VoidCallback onTap,
}) extends StatefulWidget {
  @override
  State<ChatLink> createState() => _ChatLinkState();
}

/// Offers what a link's context menu starts with on [child]: copying its
/// address, or a file's path, then showing a file of this computer in its file
/// manager.
class const _ChatLinkMenu({
  required final String href,
  required final ChatLinkPresentation presentation,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_ChatLinkMenu> createState() => _ChatLinkMenuState();
}

class _ChatLinkMenuState() extends State<_ChatLinkMenu> {
  Future<void> _copy({required String target}) async {
    if (!await copyTextToClipboard(text: target, operation: "link") || !mounted) return;
    PregoPopupAlertPresenter.of(context).show(
      title: context.loc.sessionDetailMessageCopied,
      variant: PregoPopupAlertsNotificationsVariant.success,
    );
  }

  Future<void> _reveal({required FileRevealScope scope, required String path}) async {
    final outcome = await scope.reveal(path: path);
    if (!mounted) return;
    final title = switch (outcome) {
      FileRevealOutcome.shown => null,
      FileRevealOutcome.missing => context.loc.filePreviewMissing,
      FileRevealOutcome.failed => context.loc.chatLinkRevealFailed,
    };
    if (title == null) return;
    PregoPopupAlertPresenter.of(context).show(title: title, variant: PregoPopupAlertsNotificationsVariant.error);
  }

  /// Shows the link's file in this computer's file manager, or null for any
  /// other link, a file on another computer, or a path that can't be resolved.
  PregoPressMenuAction? _revealAction() {
    final scope = FileRevealScope.maybeRead(context);
    if (scope == null || widget.presentation is! ChatFileLinkPresentation || !scope.canReveal()) return null;
    // As a tap resolves it: a relative path needs the session's directory.
    final directory = context.read<SessionDetailCubit?>()?.state.hydratedSession?.directory;
    final reference = directory == null
        ? parseAbsoluteFileReference(raw: widget.href)
        : parseFileReference(raw: widget.href, sessionDirectory: directory);
    final label = switch (defaultTargetPlatform) {
      TargetPlatform.macOS => context.loc.chatLinkRevealMacOS,
      TargetPlatform.windows => context.loc.chatLinkRevealWindows,
      TargetPlatform.linux => context.loc.chatLinkRevealLinux,
      TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => null,
    };
    if (reference == null || label == null) return null;
    return PregoPressMenuAction(
      label: label,
      icon: TablerRegular.folder,
      onPressed: () => unawaited(_reveal(scope: scope, path: reference.absolutePath)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final href = widget.href;
    final (copyLabel, target) = switch (widget.presentation) {
      ChatFileLinkPresentation() => (context.loc.chatLinkCopyPath, recognizeFilePath(raw: href)?.path ?? href),
      ChatGitHubLinkPresentation() ||
      ChatWebLinkPresentation() ||
      ChatPlainLinkPresentation() => (context.loc.chatLinkCopyLink, href),
    };
    return PregoPressMenuActions(
      actionsBuilder: () => [
        PregoPressMenuAction(
          label: copyLabel,
          icon: TablerRegular.link,
          onPressed: () => unawaited(_copy(target: target)),
        ),
        ?_revealAction(),
      ],
      child: widget.child,
    );
  }
}

typedef _LabelFitKey = ({
  String label,
  double maxWidth,
  TextStyle style,
  TextScaler textScaler,
  TextDirection textDirection,
});

class _ChatLinkState() extends State<ChatLink> {
  static const double _iconGap = 4;

  late final _selection = _CopiesHrefSelectionDelegate(href: widget.href);
  bool _isPressed = false;

  /// The label last fitted, and the inputs it was fitted for.
  ({_LabelFitKey key, String shown})? _lastFit;

  @override
  void didUpdateWidget(covariant ChatLink oldWidget) {
    super.didUpdateWidget(oldWidget);
    _selection.href = widget.href;
  }

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  void _setPressed({required bool isPressed}) {
    if (_isPressed != isPressed) setState(() => _isPressed = isPressed);
  }

  /// The label as the link draws it: whole, or cut in the middle to fit
  /// [maxWidth]. A label that fits costs one measure, and a rebuild at the
  /// same width, such as a press, costs none.
  String _fitLabel({required BuildContext context, required TextStyle style, required double maxWidth}) {
    // The same resolution [Text] applies to its spans: bold text, then the
    // span's own style, then the accessibility spacing overrides.
    var base = DefaultTextStyle.of(context).style;
    if (MediaQuery.boldTextOf(context)) base = base.merge(const TextStyle(fontWeight: FontWeight.bold));
    final key = (
      label: widget.presentation.label,
      maxWidth: maxWidth,
      style: withTextSpacingOverrides(context: context, style: base.merge(style)),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    );
    if (_lastFit case (key: final lastKey, :final shown) when lastKey == key) return shown;
    final painter = TextPainter(textDirection: key.textDirection, textScaler: key.textScaler, maxLines: 1);
    final shown = PregoEllipsis.middle.fit(
      text: key.label,
      maxWidth: maxWidth,
      measure: (candidate) {
        painter
          ..text = TextSpan(text: candidate, style: key.style)
          ..layout();
        return painter.width;
      },
    );
    painter.dispose();
    _lastFit = (key: key, shown: shown);
    return shown;
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? DefaultTextStyle.of(context).style;
    final color = style.color;
    final iconSize = (style.fontSize ?? 14) + 1;
    final icon = switch (widget.presentation) {
      ChatFileLinkPresentation(:final badge?) => _FileTypeBadge(badge: badge, size: iconSize, color: color),
      ChatFileLinkPresentation() => Icon(TablerRegular.file, size: iconSize, color: color),
      ChatGitHubLinkPresentation() => Icon(TablerRegular.brand_github, size: iconSize, color: color),
      ChatWebLinkPresentation() => Icon(TablerRegular.world, size: iconSize, color: color),
      ChatPlainLinkPresentation() => null,
    };
    return Tooltip(
      message: widget.href,
      // Hover still shows it on desktop; a long press stays free for selection.
      triggerMode: TooltipTriggerMode.manual,
      child: _ChatLinkMenu(
        href: widget.href,
        presentation: widget.presentation,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          // Selectable text sets its own cursor inside this region, the text
          // cursor unless the selection style names another.
          child: DefaultSelectionStyle.merge(
            mouseCursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: widget.onTap,
              onTapDown: (_) => _setPressed(isPressed: true),
              onTapUp: (_) => _setPressed(isPressed: false),
              onTapCancel: () => _setPressed(isPressed: false),
              child: AnimatedOpacity(
                opacity: _isPressed ? 0.5 : 1,
                duration: const Duration(milliseconds: 100),
                child: SelectionContainer(
                  delegate: _selection,
                  // One line: Markdown forces every line of a paragraph to the
                  // strut's height, so a link that wrapped would spill below its
                  // paragraph. A long label loses its middle instead, keeping
                  // the end of a file name and its extension.
                  child: LayoutBuilder(
                    builder: (context, constraints) => Text.rich(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      TextSpan(
                        style: style,
                        children: [
                          if (icon != null)
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(end: _iconGap),
                                child: icon,
                              ),
                            ),
                          TextSpan(
                            text: _fitLabel(
                              context: context,
                              style: style,
                              maxWidth: constraints.maxWidth - (icon == null ? 0 : iconSize + _iconGap),
                            ),
                            semanticsLabel: widget.presentation.label,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The file type as text in a small rounded square of the link colour.
class const _FileTypeBadge({
  required final FileTypeBadge badge,
  required final double size,
  required final Color? color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(1),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      child: FittedBox(
        child: Text(
          badge.label,
          style: TextStyle(
            fontSize: 7,
            fontWeight: FontWeight.w700,
            height: 1,
            color: context.prego.colors.bgSurface1,
          ),
        ),
      ),
    );
  }
}

/// Copies the link's full target, rather than its short label, whenever any
/// part of the link is selected.
class _CopiesHrefSelectionDelegate({required var String href}) extends StaticSelectionContainerDelegate {
  @override
  SelectedContent? getSelectedContent() => super.getSelectedContent() == null ? null : SelectedContent(plainText: href);
}
