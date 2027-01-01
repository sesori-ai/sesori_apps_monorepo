import "dart:async";
import "dart:math" as math;
import "dart:typed_data";

import "package:flutter/foundation.dart" show defaultTargetPlatform;
import "package:flutter/services.dart" show LogicalKeyboardKey;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:markdown/markdown.dart" as md;
import "package:material_ui/material_ui.dart";
import "package:mermaid_flutter/mermaid_flutter.dart";
import "package:pdfrx/pdfrx.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";
import "package:webview_flutter/webview_flutter.dart";

import "../../../extensions/build_context_x.dart";
import "../../../platform/external_link_opener.dart";
import "../../../utils/code_highlighter.dart";
import "../../../utils/copy_text_to_clipboard.dart";
import "../../../widgets/code_block.dart";
import "../../../widgets/markdown_styles.dart";
import "../../../widgets/top_bar_leading_clearance.dart";
import "../session_detail_presentation_scope.dart";
import "../widgets/image_attachment_viewer.dart";
import "../widgets/push_transient_route.dart";
import "large_file_views.dart";
import "streamed_video.dart";

const _openDuration = Duration(milliseconds: 320);
const _closeDuration = Duration(milliseconds: 240);
const _contentDuration = Duration(milliseconds: 200);
const _headerHeight = 52.0;

/// Text up to this many characters is syntax highlighted; larger files show
/// as plain text so opening them stays quick.
const _maxHighlightedLength = 200 * 1024;

/// Each line shows at most this many characters, then an ellipsis, so one
/// huge line, such as an inline image's data, lays out quickly. Copy still
/// takes the whole file.
const _maxShownLineLength = 10000;

/// Markdown up to this many characters renders; larger files, which would
/// build a widget for every block at once, show only their source.
const _maxRenderedMarkdownLength = 1024 * 1024;

const _maxDecodedImageDimension = 2048;

/// Matches lines with non-ASCII characters, which are measured with a
/// [TextPainter] because their glyph widths differ from the digit width.
final _nonAscii = RegExp(r"[^\x00-\x7F]");

/// Slides [reference]'s preview up over the session. Its cubit comes from the
/// session's [SessionDetailPresentationScope] and lives as long as the route.
Future<void> showFilePreview({required BuildContext context, required FileReference reference}) {
  final scope = SessionDetailPresentationScope.read(context);
  return _pushFilePreview(
    context: context,
    reference: reference,
    createCubit: () => scope.createFilePreviewCubit(reference: reference),
    openExternalLink: scope.openExternalLink,
    around: ({required navigator, required child}) => scope.around(
      openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {
        navigator.pop();
        scope.openSession(projectId: projectId, sessionId: sessionId, sessionTitle: sessionTitle, readOnly: readOnly);
      },
      child: child,
    ),
  );
}

/// Slides [reference]'s preview up over a page shown outside any session, such
/// as a question page Sesori filed. [createCubit] makes its cubit, which lives
/// as long as the route.
Future<void> showPageFilePreview({
  required BuildContext context,
  required FileReference reference,
  required FilePreviewCubit Function() createCubit,
  required ExternalLinkOpener openExternalLink,
}) => _pushFilePreview(
  context: context,
  reference: reference,
  createCubit: createCubit,
  openExternalLink: openExternalLink,
  around: ({required navigator, required child}) => child,
);

Future<void> _pushFilePreview({
  required BuildContext context,
  required FileReference reference,
  required FilePreviewCubit Function() createCubit,
  required ExternalLinkOpener openExternalLink,
  required Widget Function({required NavigatorState navigator, required Widget child}) around,
}) {
  final reducedMotion = context.isReducedMotion;
  // ignore: no_slop_linter/avoid_navigator_of, the preview is a transient route over the page below
  final navigator = Navigator.of(context);
  late final _FilePreviewRoute route;
  route = _FilePreviewRoute(
    transitionDuration: reducedMotion ? Duration.zero : _openDuration,
    reverseTransitionDuration: reducedMotion ? Duration.zero : _closeDuration,
    pageBuilder: (_, _, _) => around(
      navigator: navigator,
      child: BlocProvider(
        create: (_) => createCubit(),
        child: BlocListener<FilePreviewCubit, FilePreviewState>(
          listenWhen: (_, state) => state is FilePreviewShowsImage,
          listener: (_, _) => route.imageShown(),
          child: FilePreviewScreen(reference: reference, openExternalLink: openExternalLink, onClose: navigator.pop),
        ),
      ),
    ),
  );
  return pushTransientRoute(context: context, navigator: navigator, route: route);
}

/// Slides a preview up and back down. Once it shows an image, the page below
/// paints behind it, so dragging the image away uncovers that page, and closing
/// fades the image out where the drag left it.
class _FilePreviewRoute({
  required super.pageBuilder,
  required super.transitionDuration,
  required super.reverseTransitionDuration,
}) extends PageRouteBuilder<void> {
  bool _showsImage = false;

  @override
  bool get opaque => !_showsImage;

  void imageShown() {
    // A preview closed while loading keeps sliding down.
    if (!isActive) return;
    _showsImage = true;
    // The framework reads [opaque] only when the slide ends, which may be over.
    if (overlayEntries.isNotEmpty) overlayEntries.first.opaque = false;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final fadesOut = _showsImage && animation.status == AnimationStatus.reverse;
    return FadeTransition(
      opacity: fadesOut ? animation : kAlwaysCompleteAnimation,
      child: SlideTransition(
        position: fadesOut
            ? const AlwaysStoppedAnimation(Offset.zero)
            : Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic),
              ),
        child: child,
      ),
    );
  }
}

/// A read-only view of one file from the bridge's computer: highlighted text
/// with line numbers, rendered Markdown or HTML with a source toggle, a PDF, or
/// a video. An image takes the whole page as the image viewer. A file over the
/// preview limit says its size and loads on request; a long text shows its
/// first part, with a bar to load more. Every other outcome is a one-line
/// message. Web and mail links in the file open through [openExternalLink].
class const FilePreviewScreen({
  super.key,
  required final FileReference reference,
  required final ExternalLinkOpener openExternalLink,
  required final VoidCallback onClose,
}) extends StatefulWidget {
  @override
  State<FilePreviewScreen> createState() => _FilePreviewScreenState();
}

class _FilePreviewScreenState() extends State<FilePreviewScreen> {
  /// A Markdown or HTML file opens formatted, unless the reference names a
  /// line, which only its source can show.
  late bool _showsSource = widget.reference.line != null;

  /// An HTML file's page, kept while its source shows, so switching back shows
  /// it at once, where it was.
  WebViewController? _htmlPage;

  /// Whether [_htmlPage] has finished loading the file. Until then a loading
  /// indicator covers the blank web view.
  bool _htmlPageLoaded = false;

  /// When a finger or pointer last lifted from [_htmlPage].
  DateTime? _htmlPageTouchedAt;

  /// Whether the page was just touched, so a link it opens was a tap rather
  /// than a script.
  // ponytail: any pointer-up within a second counts, including the end of a
  // scroll, and a script may navigate in that second. The platform's own
  // navigation type would be exact, but webview_flutter does not expose it.
  bool get _htmlPageJustTouched => switch (_htmlPageTouchedAt) {
    final touchedAt? => DateTime.now().difference(touchedAt) < const Duration(seconds: 1),
    null => false,
  };

  /// How [content] renders besides its source, or null when it has only
  /// source. HTML needs a web view, which Windows and Linux lack.
  _Rendering? _renderingOf({required String content}) {
    final name = widget.reference.fileName.toLowerCase();
    if (name.endsWith(".md") || name.endsWith(".markdown")) {
      return content.length > _maxRenderedMarkdownLength ? null : _Rendering.markdown;
    }
    if (!name.endsWith(".html") && !name.endsWith(".htm")) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.android || TargetPlatform.macOS => _Rendering.html,
      TargetPlatform.windows || TargetPlatform.linux || TargetPlatform.fuchsia => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final state = context.watch<FilePreviewCubit>().state;
    final rendering = switch (state) {
      FilePreviewShowsText(:final content) => _renderingOf(content: content),
      FilePreviewLoading() ||
      FilePreviewShowsImage() ||
      FilePreviewShowsPdf() ||
      FilePreviewShowsPdfFile() ||
      FilePreviewShowsVideo() ||
      FilePreviewStreamsVideo() ||
      // Part of a page or document would not render as it should.
      FilePreviewShowsLongText() ||
      FilePreviewOverLimit() ||
      FilePreviewLoadingAnyway() ||
      FilePreviewInterrupted() ||
      FilePreviewNeedsSpace() ||
      FilePreviewUnavailable() => null,
    };
    final page = switch (state) {
      FilePreviewShowsImage(:final bytes, :final mime) => _ImagePreview(
        bytes: bytes,
        mime: mime,
        fileName: widget.reference.fileName,
      ),
      FilePreviewLoading() ||
      FilePreviewShowsText() ||
      FilePreviewShowsPdf() ||
      FilePreviewShowsPdfFile() ||
      FilePreviewShowsVideo() ||
      FilePreviewStreamsVideo() ||
      FilePreviewShowsLongText() ||
      FilePreviewOverLimit() ||
      FilePreviewLoadingAnyway() ||
      FilePreviewInterrupted() ||
      FilePreviewNeedsSpace() ||
      FilePreviewUnavailable() => Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        // Clear of a cutout or, on a foldable, the clock beside the page.
        child: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(
                reference: widget.reference,
                onClose: widget.onClose,
                actions: [
                  if (state case FilePreviewShowsText(:final content) || FilePreviewShowsLongText(:final content)) ...[
                    if (rendering != null)
                      IconButton(
                        key: const Key("file-preview-source-toggle"),
                        tooltip: _showsSource
                            ? context.loc.filePreviewShowFormatted
                            : context.loc.filePreviewShowSource,
                        icon: Icon(
                          switch ((_showsSource, rendering)) {
                            (false, _) => TablerRegular.code,
                            (true, _Rendering.markdown) => TablerRegular.markdown,
                            (true, _Rendering.html) => TablerRegular.browser,
                          },
                          size: PregoIconSize.md,
                        ),
                        // Like the Copy button beside it. Set here because the
                        // phone theme leaves icon buttons Material's colour.
                        style: ButtonStyle(
                          foregroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                                ? prego.colors.textPrimary
                                : prego.colors.textSecondary,
                          ),
                        ),
                        onPressed: () => setState(() => _showsSource = !_showsSource),
                      ),
                    PregoCopyIconButton(
                      tooltip: context.loc.sessionDetailCopy,
                      iconSize: PregoIconSize.md,
                      onCopy: () => copyTextToClipboard(text: content, operation: "file preview"),
                    ),
                  ],
                ],
              ),
              Divider(height: 1, thickness: 1, color: prego.colors.borderSecondary),
              Expanded(
                child: AnimatedSwitcher(
                  duration: context.isReducedMotion ? Duration.zero : _contentDuration,
                  // Each view fills the page, so text starts at the top and edges.
                  layoutBuilder: (current, previous) => Stack(
                    fit: StackFit.expand,
                    children: [...previous, ?current],
                  ),
                  child: KeyedSubtree(
                    // HTML switches to its source inside its own view.
                    key: ValueKey((state.runtimeType, _showsSource && rendering != _Rendering.html)),
                    child: _body(state: state, rendering: rendering),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    };
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
      },
      child: Focus(
        autofocus: true,
        child: AnimatedSwitcher(
          duration: context.isReducedMotion ? Duration.zero : _contentDuration,
          // The loading page stays solid under the image as it fades in, so
          // the page below does not flash through both.
          switchOutCurve: const Threshold(0),
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.expand,
            children: [...previous, ?current],
          ),
          child: KeyedSubtree(key: ValueKey(state is FilePreviewShowsImage), child: page),
        ),
      ),
    );
  }

  /// The view for [state], with text shown as [rendering] or as its source.
  Widget _body({required FilePreviewState state, required _Rendering? rendering}) => switch (state) {
    FilePreviewLoading() => const Center(child: PregoActivityIndicator(color: null)),
    FilePreviewShowsText(:final content) when rendering == _Rendering.markdown && !_showsSource => _MarkdownPreview(
      content: content,
      openExternalLink: widget.openExternalLink,
    ),
    FilePreviewShowsText(:final content) when rendering == _Rendering.html => _htmlBody(content: content),
    FilePreviewShowsText(:final content) => _source(content: content),
    // The image viewer takes the whole page instead.
    FilePreviewShowsImage() => const SizedBox.shrink(),
    FilePreviewShowsPdf(:final bytes) => _PdfPreview(
      document: PdfDocumentRefData(
        bytes,
        sourceName: widget.reference.absolutePath,
        // pdfrx shares one open document per key while a viewer shows it, so the
        // key holds this load's bytes: an edited file read again while an
        // earlier preview of it is still closing gets its own document.
        key: PdfDocumentRefKey(widget.reference.absolutePath, [bytes]),
      ),
      path: widget.reference.absolutePath,
    ),
    // Each load has its own file.
    FilePreviewShowsPdfFile(:final filePath) => _PdfPreview(
      document: PdfDocumentRefFile(filePath),
      path: widget.reference.absolutePath,
    ),
    FilePreviewShowsVideo(:final pagePath) => _VideoPreview(pagePath: pagePath),
    final FilePreviewShowsLongText text => LongTextView(
      text: text,
      onLoadMore: context.read<FilePreviewCubit>().loadMore,
      source: _source(content: text.content),
    ),
    FilePreviewStreamsVideo(:final address, :final waitsForConnection) => StreamedVideo(
      address: address,
      waitsForConnection: waitsForConnection,
      onStarted: context.read<FilePreviewCubit>().videoStarted,
      onFailed: context.read<FilePreviewCubit>().videoFailed,
    ),
    FilePreviewOverLimit(:final byteLength, :final isVideo) => LargeFileOffer(
      fileName: widget.reference.fileName,
      byteLength: byteLength,
      isVideo: isVideo,
      onLoad: context.read<FilePreviewCubit>().loadAnyway,
    ),
    final FilePreviewLoadingAnyway progress => LargeFileProgressView(
      progress: progress,
      onCancel: context.read<FilePreviewCubit>().cancelLoading,
    ),
    FilePreviewInterrupted(:final reason) => LargeFileInterruptedView(
      reason: reason,
      onTryAgain: context.read<FilePreviewCubit>().loadAnyway,
    ),
    FilePreviewNeedsSpace(:final byteLength, :final freeBytes) => LargeFileNeedsSpaceView(
      fileName: widget.reference.fileName,
      byteLength: byteLength,
      freeBytes: freeBytes,
      onTryAgain: context.read<FilePreviewCubit>().loadAnyway,
    ),
    FilePreviewUnavailable(:final reason) => _UnavailableMessage(reason: reason),
  };

  /// An HTML file's page with its source over it while that shows. The page
  /// fades out but stays mounted: a web view that leaves the tree comes back
  /// scrolled to the top.
  Widget _htmlBody({required String content}) {
    final duration = context.isReducedMotion ? Duration.zero : _contentDuration;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_htmlPage == null && _showsSource)
          const SizedBox.shrink()
        else
          IgnorePointer(
            ignoring: _showsSource,
            child: AnimatedOpacity(
              opacity: _showsSource ? 0 : 1,
              duration: duration,
              child: _htmlPageView(content: content),
            ),
          ),
        AnimatedSwitcher(
          duration: duration,
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.expand,
            children: [...previous, ?current],
          ),
          child: _showsSource ? _source(content: content) : const SizedBox.shrink(),
        ),
      ],
    );
  }

  /// The page fills to the bottom edge, under the home indicator, as in
  /// Safari, with room at its end to scroll its last line out from under it.
  Widget _htmlPageView({required String content}) => Stack(
    fit: StackFit.expand,
    children: [
      Listener(
        behavior: HitTestBehavior.translucent,
        onPointerUp: (_) => _htmlPageTouchedAt = DateTime.now(),
        child: WebViewWidget(
          controller: _htmlPage ??= _loadHtmlPage(
            page: _withBottomRoom(content: content, bottomInset: MediaQuery.viewPaddingOf(context).bottom),
            openExternalLink: widget.openExternalLink,
            onLinkBlocked: () {
              if (mounted) showLinkCantOpen(context: context, reason: null);
            },
            justTouched: () => _htmlPageJustTouched,
            onLoaded: () {
              if (mounted && !_htmlPageLoaded) setState(() => _htmlPageLoaded = true);
            },
          ),
        ),
      ),
      if (!_htmlPageLoaded)
        ColoredBox(
          key: const Key("file-preview-html-loading"),
          color: Theme.of(context).scaffoldBackgroundColor,
          child: const Center(child: PregoActivityIndicator(color: null)),
        ),
    ],
  );

  Widget _source({required String content}) => _CodePreview(
    content: content,
    language: _languageOf(fileName: widget.reference.fileName),
    line: widget.reference.line,
  );

  static String? _languageOf({required String fileName}) {
    final dot = fileName.lastIndexOf(".");
    return dot < 0 ? null : fileName.substring(dot + 1);
  }
}

class const _Header({
  required final FileReference reference,
  required final VoidCallback onClose,
  required final List<Widget> actions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final padding = MediaQuery.paddingOf(context);
    return Container(
      constraints: BoxConstraints(minHeight: padding.top + _headerHeight),
      padding: EdgeInsetsDirectional.only(top: padding.top, start: PregoSpacing.xs, end: PregoSpacing.sm),
      alignment: Alignment.center,
      // On a desktop the shell may draw over the top-start corner: the window's
      // controls and the cockpit's title-line buttons.
      child: TopBarLeadingClearance.clear(
        context: context,
        child: Row(
          children: [
            IconButton(
              key: const Key("file-preview-close"),
              tooltip: context.loc.filePreviewClose,
              icon: const Icon(TablerRegular.chevron_down, size: PregoIconSize.md),
              // Like the back button on the app's other screens. Set here because
              // the phone theme leaves icon buttons Material's colour.
              style: ButtonStyle(foregroundColor: WidgetStatePropertyAll(prego.colors.textPrimary)),
              onPressed: onClose,
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A long name or path loses its middle, so the file name and
                  // its extension stay in view.
                  PregoEllipsisText(
                    text: reference.fileName,
                    ellipsis: PregoEllipsis.middle,
                    style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary),
                  ),
                  PregoEllipsisText(
                    text: reference.absolutePath,
                    ellipsis: PregoEllipsis.middle,
                    style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
                  ),
                ],
              ),
            ),
            // The text's actions fade in with it rather than popping in.
            AnimatedSwitcher(
              duration: context.isReducedMotion ? Duration.zero : _contentDuration,
              child: Row(key: ValueKey(actions.length), mainAxisSize: MainAxisSize.min, children: actions),
            ),
          ],
        ),
      ),
    );
  }
}

class const _MarkdownPreview({
  required final String content,
  required final ExternalLinkOpener openExternalLink,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final onTapLink = buildMarkdownLinkTapHandler(context: context, openExternalLink: openExternalLink);
    final styleSheet = buildChatMessageMarkdownStyleSheet(prego: context.prego);
    // Its own selection: an island under any area around it, though as an
    // overlay route it sits outside the desktop page's.
    return SelectionContainer.disabled(
      child: PregoReadableSelectionArea(
        child: SingleChildScrollView(
          padding: EdgeInsetsDirectional.fromSTEB(
            PregoSpacing.lg,
            PregoSpacing.lg,
            PregoSpacing.lg,
            PregoSpacing.lg + MediaQuery.paddingOf(context).bottom,
          ),
          child: MarkdownBody(
            data: content,
            selectable: false,
            onTapLink: onTapLink,
            styleSheet: styleSheet,
            bulletBuilder: buildMarkdownBulletBuilder(styleSheet: styleSheet),
            blockSyntaxes: sessionMarkdownBlockSyntaxes,
            builders: {
              ...buildSessionMarkdownBuilders(
                highlightEnabled: true,
                copyTooltip: context.loc.sessionDetailCopy,
                onTapLink: onTapLink,
                imageBuilder: null,
              ),
              "pre": _DiagramOrCodeBlockBuilder(copyTooltip: context.loc.sessionDetailCopy),
            },
          ),
        ),
      ),
    );
  }
}

/// Code blocks as in chat, except that a `mermaid` block shows its diagram.
class _DiagramOrCodeBlockBuilder({required super.copyTooltip}) extends CodeBlockMarkdownBuilder {
  this : super(highlightEnabled: true);

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) => switch (codeBlockLanguage(element: element)) {
    "mermaid" => _MermaidBlock(
      source: codeBlockText(element: element),
      copyTooltip: copyTooltip,
    ),
    _ => super.visitElementAfterWithContext(context, element, preferredStyle, parentStyle),
  };
}

/// A Mermaid diagram, scaled down to fit the page's width, or its source as a
/// code block when it does not render, such as a syntax error or a diagram
/// type the renderer does not know.
class const _MermaidBlock({required final String source, required final String? copyTooltip}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: MermaidDiagram(
        key: const Key("file-preview-mermaid-diagram"),
        source: source,
        theme: switch (Theme.of(context).brightness) {
          Brightness.dark => MermaidTheme.darkTheme,
          Brightness.light => null,
        },
        keepLastGoodSceneOnError: false,
        errorBuilder: (context, error) {
          logw("Mermaid diagram did not render, showing its source", error);
          // The page's width, which the fitted box around it leaves unbounded.
          return SizedBox(
            width: constraints.maxWidth,
            child: CodeBlock(
              code: source,
              language: "mermaid",
              highlightEnabled: true,
              copyTooltip: copyTooltip,
              isFullView: false,
            ),
          );
        },
      ),
    ),
  );
}

/// The ways a text file renders besides its source.
enum _Rendering() {
  markdown,
  html,
}

/// [content] with [bottomInset] of room after its end, so its last line can
/// scroll out from under the home indicator: the web view keeps no inset of
/// its own. The style goes last, where the parser moves it into the body;
/// anything before a doctype would put the page in quirks mode. A spacer at
/// the end of the body, unlike padding on the root, also follows content that
/// overflows a body held to the viewport's height.
String _withBottomRoom({required String content, required double bottomInset}) =>
    bottomInset <= 0 ? content : "$content<style>body::after{content:'';display:block;height:${bottomInset}px}</style>";

/// Loads [page], an HTML file's text, into a web view. Its scripts and in-page
/// anchors work, but it never navigates away: a link tapped while
/// [justTouched] holds opens outside the app, or runs [onLinkBlocked] when the
/// app doesn't open its address, and anything else is blocked.
/// [onLoaded] runs once the file has loaded. Relative assets beside the file
/// do not load; only the file is here.
WebViewController _loadHtmlPage({
  required String page,
  required ExternalLinkOpener openExternalLink,
  required VoidCallback onLinkBlocked,
  required bool Function() justTouched,
  required VoidCallback onLoaded,
}) {
  NavigationDecision decide(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    // The loaded file and its in-page anchors are about:blank, and frames load
    // their own content. A link with a new-window target arrives here first as
    // a frame request and then again for the main frame.
    if (uri.isScheme("about") || !request.isMainFrame) return NavigationDecision.navigate;
    if (!justTouched()) return NavigationDecision.prevent;
    if (isAllowedExternalLinkUri(uri: uri)) {
      unawaited(openExternalLink(url: uri, mode: UrlLaunchMode.externalApp).then<void>((_) {}));
    } else {
      onLinkBlocked();
    }
    return NavigationDecision.prevent;
  }

  final controller = WebViewController();

  // Android never asks [decide] about a POST, such as a submitted form, so a
  // page that starts anywhere but the file is replaced with the file again.
  // Without a touch a script started it, and would again from the reloaded
  // file, so the file comes back with its scripts off.
  void returnToFile(String url) {
    final scheme = Uri.tryParse(url)?.scheme ?? "";
    if (scheme.isEmpty || scheme == "about" || scheme == "data") return;
    if (!justTouched()) unawaited(controller.setJavaScriptMode(JavaScriptMode.disabled));
    unawaited(controller.loadHtmlString(page));
  }

  unawaited(controller.setJavaScriptMode(JavaScriptMode.unrestricted));
  unawaited(
    controller.setNavigationDelegate(
      NavigationDelegate(onNavigationRequest: decide, onPageStarted: returnToFile, onPageFinished: (_) => onLoaded()),
    ),
  );
  unawaited(controller.loadHtmlString(page));
  return controller;
}

/// A file's lines for [_CodePreview]: [highlighted] spans for a small file,
/// otherwise plain [texts]; and the width of the widest line.
typedef _Lines = ({List<String> texts, List<TextSpan>? highlighted, double widest});

/// Text with line numbers, one row per line, opened on [line] with that row
/// tinted. Rows have one fixed height, so the list starts at [line] without
/// measuring anything and nothing moves once it shows.
class const _CodePreview({
  required final String content,
  required final String? language,
  required final int? line,
}) extends StatefulWidget {
  @override
  State<_CodePreview> createState() => _CodePreviewState();
}

class _CodePreviewState() extends State<_CodePreview> {
  ScrollController? _controller;
  (String, Brightness, TextStyle, TextScaler)? _linesKey;
  _Lines _laidOut = (texts: const [], highlighted: null, widest: 0);

  /// The file's lines, cut to [_maxShownLineLength], and the width of the
  /// widest one.
  ///
  /// A file small enough to highlight keeps its highlighted spans and is
  /// measured exactly. A larger one, up to millions of lines, keeps only its
  /// text: each row builds its span as it scrolls into view, and a line with
  /// non-ASCII characters is estimated at two digit widths per character
  /// rather than laid out, since laying out every such line at once froze the
  /// app for seconds.
  _Lines _layOut({
    required Brightness brightness,
    required TextStyle style,
    required TextScaler textScaler,
    required double charWidth,
  }) {
    final key = (widget.content, brightness, style, textScaler);
    if (key == _linesKey) return _laidOut;
    _linesKey = key;
    final code = widget.content.replaceAll("\t", "    ");
    final wordSpacing = style.wordSpacing ?? 0;
    double estimate({required String text, required double perChar}) =>
        text.length * perChar + (wordSpacing == 0 ? 0 : " ".allMatches(text).length * wordSpacing);
    if (code.length > _maxHighlightedLength) {
      final texts = <String>[];
      var widest = 0.0;
      for (final line in code.split("\n")) {
        final cut = line.length > _maxShownLineLength;
        final text = cut ? _clipText(text: line, length: _maxShownLineLength) : line;
        texts.add(text);
        // A cut line is classified without its ellipsis, which is not ASCII,
        // and the ellipsis is estimated at two digit widths.
        final body = cut ? text.substring(0, text.length - 1) : text;
        final perChar = _nonAscii.hasMatch(body) ? charWidth * 2 : charWidth;
        widest = math.max(widest, estimate(text: text, perChar: perChar) + (cut ? charWidth : 0));
      }
      return _laidOut = (texts: texts, highlighted: null, widest: widest);
    }

    final highlighted = CodeHighlighter.highlight(
      code: code,
      language: widget.language,
      brightness: brightness,
      baseStyle: style,
    );
    final lines = highlighted == null
        ? [
            for (final text in code.split("\n"))
              _clipLine(
                line: TextSpan(text: text, style: style),
              ),
          ]
        : [for (final line in splitSpanIntoLines(span: highlighted)) _clipLine(line: line)];
    var widest = 0.0;
    final measured = <InlineSpan>[];
    for (final line in lines) {
      final text = line.toPlainText();
      if (!_nonAscii.hasMatch(text)) {
        widest = math.max(widest, estimate(text: text, perChar: charWidth));
        continue;
      }
      if (measured.isNotEmpty) measured.add(const TextSpan(text: "\n"));
      measured.add(line);
    }
    // Wide and fallback-font glyphs only show their width when laid out, so
    // those lines share one layout pass whose width is their widest line.
    if (measured.isNotEmpty) {
      final painter = TextPainter(
        text: TextSpan(style: style, children: measured),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout();
      widest = math.max(widest, painter.width.ceilToDouble());
      painter.dispose();
    }
    return _laidOut = (texts: const [], highlighted: lines, widest: widest);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    // Resolved the way [Text] resolves each row, over the ambient text style
    // and with the platform's spacing overrides, so rows are measured as they
    // show.
    final style = DefaultTextStyle.of(context).style.merge(
      prego.textTheme.code.copyWith(
        color: prego.colors.textPrimary,
        height: MediaQuery.maybeLineHeightScaleFactorOverrideOf(context),
        letterSpacing: MediaQuery.maybeLetterSpacingOverrideOf(context),
        wordSpacing: MediaQuery.maybeWordSpacingOverrideOf(context),
      ),
    );
    final textScaler = MediaQuery.textScalerOf(context);
    final glyph = TextPainter(
      text: TextSpan(text: "0", style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout();
    final rowHeight = glyph.height;
    final charWidth = glyph.width;
    glyph.dispose();
    final (:texts, :highlighted, :widest) = _layOut(
      brightness: Theme.of(context).brightness,
      style: style,
      textScaler: textScaler,
      charWidth: charWidth,
    );
    final lineCount = highlighted?.length ?? texts.length;
    final gutterWidth = "$lineCount".length * charWidth;
    const gap = PregoSpacing.md;
    const horizontalPadding = PregoSpacing.md;
    final targetIndex = switch (widget.line) {
      final line? when line <= lineCount => line - 1,
      _ => null,
    };
    final targetColor = prego.colors.bgBrandPrimary;
    final numberStyle = style.copyWith(color: prego.colors.textTertiary);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Created at the first layout, when the viewport's height is known, so
        // the target line opens a third of the way down.
        final controller = _controller ??= ScrollController(
          initialScrollOffset: targetIndex == null
              ? 0
              : math.max(0, targetIndex * rowHeight - constraints.maxHeight / 3),
        );
        // Wide enough for the longest line, so rows never wrap and the
        // whole text scrolls sideways together.
        final contentWidth = math.max(
          constraints.maxWidth,
          horizontalPadding * 2 + gutterWidth + gap + widest,
        );
        return Scrollbar(
          controller: controller,
          notificationPredicate: (notification) => notification.depth == 1,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: contentWidth,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                child: ListView.builder(
                  controller: controller,
                  itemExtent: rowHeight,
                  padding: EdgeInsetsDirectional.only(
                    top: PregoSpacing.sm,
                    bottom: PregoSpacing.sm + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: lineCount,
                  itemBuilder: (context, index) => ColoredBox(
                    color: index == targetIndex ? targetColor : Colors.transparent,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: gutterWidth,
                            child: Text("${index + 1}", textAlign: TextAlign.end, style: numberStyle),
                          ),
                          const SizedBox(width: gap),
                          Expanded(
                            child: Text.rich(
                              highlighted?[index] ?? TextSpan(text: texts[index], style: style),
                              softWrap: false,
                              overflow: TextOverflow.clip,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// [line], a plain line or one from [splitSpanIntoLines], cut after
/// [_maxShownLineLength] characters with an ellipsis.
TextSpan _clipLine({required TextSpan line}) {
  if (line case TextSpan(:final text?, :final style)) {
    return text.length <= _maxShownLineLength
        ? line
        : TextSpan(
            text: _clipText(text: text, length: _maxShownLineLength),
            style: style,
          );
  }
  var room = _maxShownLineLength;
  final kept = <InlineSpan>[];
  for (final piece in line.children ?? const <InlineSpan>[]) {
    switch (piece) {
      case TextSpan(:final text?, :final style) when text.length > room:
        kept.add(
          TextSpan(
            text: _clipText(text: text, length: room),
            style: style,
          ),
        );
        return TextSpan(style: line.style, children: kept);
      case TextSpan(:final text?):
        room -= text.length;
    }
    kept.add(piece);
  }
  return line;
}

/// The first [length] characters of [text], never ending between the halves
/// of a surrogate pair, and an ellipsis.
String _clipText({required String text, required int length}) {
  final end = length > 0 && (text.codeUnitAt(length - 1) & 0xFC00) == 0xD800 ? length - 1 : length;
  return "${text.substring(0, end)}…";
}

/// Splits a highlighted span into one span per line, each carrying the
/// resolved style of every piece of text in it.
@visibleForTesting
List<TextSpan> splitSpanIntoLines({required TextSpan span}) {
  final lines = <TextSpan>[];
  var current = <TextSpan>[];
  void visit({required InlineSpan node, required TextStyle? inherited}) {
    if (node is! TextSpan) return;
    final style = inherited == null ? node.style : inherited.merge(node.style);
    final text = node.text;
    if (text != null) {
      final pieces = text.split("\n");
      for (var index = 0; index < pieces.length; index++) {
        if (index > 0) {
          lines.add(TextSpan(children: current));
          current = <TextSpan>[];
        }
        if (pieces[index].isNotEmpty) current.add(TextSpan(text: pieces[index], style: style));
      }
    }
    for (final child in node.children ?? const <InlineSpan>[]) {
      visit(node: child, inherited: style);
    }
  }

  visit(node: span, inherited: null);
  lines.add(TextSpan(children: current));
  return lines;
}

/// The image viewer as the preview's own page, so one dismissal leaves both.
class const _ImagePreview({
  required final Uint8List bytes,
  required final String mime,
  required final String fileName,
}) extends StatefulWidget {
  @override
  State<_ImagePreview> createState() => _ImagePreviewState();
}

class _ImagePreviewState() extends State<_ImagePreview> {
  final _heroTag = UniqueKey();
  late final _image = _createImage();

  MessageImageViewerImage _createImage() {
    // Bounded like the chat's attachment viewer, so a huge image cannot
    // exhaust memory when decoded.
    final provider = ResizeImage(
      MemoryImage(widget.bytes),
      width: _maxDecodedImageDimension,
      height: _maxDecodedImageDimension,
      policy: ResizeImagePolicy.fit,
    );
    return LoadedMessageImage(
      bytes: widget.bytes,
      provider: provider,
      mime: widget.mime,
      actionFilename: widget.fileName,
      originalUri: null,
    );
  }

  @override
  Widget build(BuildContext context) => ImageAttachmentViewer(
    image: _image,
    flightImageProvider: _image.provider,
    heroPresentation: ImageAttachmentHeroPresentation.contained,
    filename: widget.fileName,
    heroTag: _heroTag,
    originalPresentation: ImageAttachmentOriginalPresentation.idle,
    onRetryOriginal: null,
  );
}

/// A PDF's pages in one scrolling column, as pdfrx lays them out, zoomed by
/// pinching or by a double tap, which steps through pdfrx's zoom stops and back
/// to fit. The pages fill to the bottom edge, under the home indicator, with
/// room at the end to scroll the last page clear of it. A document PDFium
/// cannot open, such as a broken or password-protected one, shows as a file
/// that did not load.
class const _PdfPreview({required final PdfDocumentRef document, required final String path}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PdfViewer(
    document,
    params: PdfViewerParams(
      backgroundColor: context.prego.colors.bgSecondary,
      boundaryMargin: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      // pdfrx leaves a double tap to the app.
      onGeneralTap: (context, controller, details) {
        if (details.type != PdfViewerGeneralTapType.doubleTap) return false;
        unawaited(controller.zoomUpOnLocalPosition(localPosition: details.localPosition, loop: true));
        return true;
      },
      errorBannerBuilder: (context, error, stackTrace, documentRef) {
        loge("Failed to open the PDF preview of $path", error, stackTrace);
        return const _UnavailableMessage(reason: FilePreviewUnavailableReason.failed);
      },
    ),
  );
}

/// A video in a web view, which plays it with the platform's own controls,
/// from the page at [pagePath] beside it. Windows and Linux have no web view,
/// so there it is a file that can't be previewed.
class const _VideoPreview({required final String pagePath}) extends StatefulWidget {
  @override
  State<_VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState() extends State<_VideoPreview> {
  static final _hasWebView = switch (defaultTargetPlatform) {
    TargetPlatform.iOS || TargetPlatform.android || TargetPlatform.macOS => true,
    TargetPlatform.windows || TargetPlatform.linux || TargetPlatform.fuchsia => false,
  };

  late final _controller = createVideoController();

  @override
  void initState() {
    super.initState();
    if (!_hasWebView) return;
    unawaited(_controller.loadFile(widget.pagePath));
  }

  @override
  Widget build(BuildContext context) => _hasWebView
      ? ColoredBox(
          color: Colors.black,
          child: WebViewWidget(controller: _controller),
        )
      : const _UnavailableMessage(reason: FilePreviewUnavailableReason.unsupported);
}

class const _UnavailableMessage({required final FilePreviewUnavailableReason reason}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final message = switch (reason) {
      FilePreviewUnavailableReason.missing => loc.filePreviewMissing,
      FilePreviewUnavailableReason.tooLarge => loc.filePreviewTooLarge,
      FilePreviewUnavailableReason.unsupported => loc.filePreviewUnsupported,
      FilePreviewUnavailableReason.denied => loc.filePreviewDenied,
      FilePreviewUnavailableReason.bridgeTooOld => loc.filePreviewBridgeTooOld,
      FilePreviewUnavailableReason.failed => loc.filePreviewFailed,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PregoSpacing.x2l),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
        ),
      ),
    );
  }
}
