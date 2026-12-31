import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart"
    show isInlineMessageAttachmentWithinSizeLimit, maxInlineMessageAttachmentBytes;
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../widgets/chat_link.dart";
import "../../../widgets/markdown_styles.dart";
import "../file_preview/file_preview_screen.dart";
import "../file_preview/file_reference_code_syntax.dart";
import "../session_detail_markdown_link_handler.dart";
import "../session_detail_presentation_scope.dart";
import "file_part_widget.dart";
import "image_attachment_viewer.dart";

class const TextPartWidget({
  super.key,
  required final String text,
  final bool isStreaming = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();

    final onTapLink = buildSessionDetailMarkdownLinkTapHandler(context: context);
    final styleSheet = buildChatMessageMarkdownStyleSheet(prego: context.prego);
    final buildImage = markdownMessageImageBuilder(isStreaming: isStreaming);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: MarkdownBody(
        // Markdown builds again only for new text, and the last piece can come
        // before the text counts as complete: pictures and code wait for that.
        key: ValueKey(isStreaming),
        data: text,
        selectable: false,
        onTapLink: onTapLink,
        imageBuilder: buildImage,
        styleSheet: styleSheet,
        bulletBuilder: buildMarkdownBulletBuilder(styleSheet: styleSheet),
        blockSyntaxes: sessionMarkdownBlockSyntaxes,
        inlineSyntaxes: sessionMarkdownInlineSyntaxes,
        builders: buildSessionMarkdownBuilders(
          highlightEnabled: !isStreaming,
          copyTooltip: context.loc.sessionDetailCopy,
          onTapLink: onTapLink,
          imageBuilder: buildImage,
        ),
      ),
    );
  }
}

const _maxDecodedImageDimension = 2048;

/// Draws the pictures in a session's Markdown.
MarkdownImageBuilder markdownMessageImageBuilder({required bool isStreaming}) =>
    (uri, _, alt) => MarkdownMessageImage(uri: uri, semanticLabel: alt, isStreaming: isStreaming);

class const MarkdownMessageImage({
  super.key,
  required final Uri uri,
  required final String? semanticLabel,

  /// Whether the text around the picture is still being written.
  required final bool isStreaming,
}) extends StatefulWidget {
  @override
  State<MarkdownMessageImage> createState() => _MarkdownMessageImageState();
}

class _MarkdownMessageImageState() extends State<MarkdownMessageImage> {
  late ImageProvider? _provider;

  @override
  void initState() {
    super.initState();
    _provider = _imageProvider(uri: widget.uri);
  }

  @override
  void didUpdateWidget(covariant MarkdownMessageImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uri != widget.uri) {
      _provider = _imageProvider(uri: widget.uri);
    }
  }

  ImageProvider? _imageProvider({required Uri uri}) {
    final scheme = uri.scheme.toLowerCase();
    if ((scheme == "http" || scheme == "https") && uri.host.isNotEmpty && uri.userInfo.isEmpty) {
      return _boundedImageProvider(provider: NetworkImage(uri.toString()));
    }
    if (scheme == "resource" && uri.path.isNotEmpty) {
      return _boundedImageProvider(provider: AssetImage(uri.path));
    }
    if (scheme != "data") return null;

    try {
      final data = uri.data;
      if (data == null || !data.mimeType.toLowerCase().startsWith("image/")) return null;
      final encoded = uri.toString();
      final separator = encoded.indexOf(",");
      if (separator < 0) return null;
      final encodedDataLength = encoded.length - separator - 1;
      final isWithinEncodedLimit = data.isBase64
          ? isInlineMessageAttachmentWithinSizeLimit(base64Length: encodedDataLength)
          : encodedDataLength <= maxInlineMessageAttachmentBytes * 3;
      if (!isWithinEncodedLimit) return null;

      final bytes = data.contentAsBytes();
      if (bytes.length > maxInlineMessageAttachmentBytes) return null;
      return _boundedImageProvider(provider: MemoryImage(bytes));
    } on FormatException {
      return null;
    }
  }

  String? get _displayFilename {
    final scheme = widget.uri.scheme.toLowerCase();
    if (scheme != "http" && scheme != "https") return null;
    final segments = widget.uri.pathSegments;
    if (segments.isEmpty) return null;
    final filename = segments.last.trim();
    if (filename.isEmpty) return null;
    return String.fromCharCodes(filename.runes.take(255));
  }

  Uri? get _originalUri {
    final scheme = widget.uri.scheme.toLowerCase();
    return scheme == "http" || scheme == "https" ? widget.uri : null;
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    if (provider == null) {
      return _FileImage(uri: widget.uri, semanticLabel: widget.semanticLabel, isStreaming: widget.isStreaming);
    }
    return _LoadedMarkdownImage(
      image: ViewOnlyMessageImage(provider: provider, originalUri: _originalUri),
      filename: _displayFilename,
      semanticLabel: widget.semanticLabel,
    );
  }
}

ImageProvider _boundedImageProvider({required ImageProvider provider}) => ResizeImage(
  provider,
  width: _maxDecodedImageDimension,
  height: _maxDecodedImageDimension,
  policy: ResizeImagePolicy.fit,
);

/// A picture linked by its path on the bridge's computer, read as a tap on a
/// link to it would. Each time it scrolls into view it is read again, so a
/// file replaced since then shows as it is now.
///
/// While the text is still being written, Markdown rebuilds the picture with
/// almost every new piece of it, so the file is read once the text is complete.
class const _FileImage({
  required final Uri uri,
  required final String? semanticLabel,
  required final bool isStreaming,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final raw = uri.toString();
    // Sheets show a session's text without its cubit, so only an absolute path
    // resolves there.
    final directory = context.read<SessionDetailCubit?>()?.state.hydratedSession?.directory;
    final reference = directory == null
        ? parseAbsoluteFileReference(raw: raw)
        : parseFileReference(raw: raw, sessionDirectory: directory);
    final scope = SessionDetailPresentationScope.maybeRead(context);
    if (reference == null || scope == null) {
      return _UnavailableImage(
        semanticLabel: semanticLabel,
        onTap: () => showLinkCantOpen(context: context, reason: null),
      );
    }
    // A video or a document shows in the preview only, so it isn't read here.
    if (supportedRasterImageFormatForFileName(fileName: reference.fileName) == null) {
      return _UnavailableFileImage(reference: reference, semanticLabel: semanticLabel);
    }
    if (isStreaming) return const _ImageSquare(child: null);
    return BlocProvider<FilePreviewCubit>(
      key: ValueKey(reference.absolutePath),
      create: (_) => scope.createFilePreviewCubit(reference: reference),
      child: _FileImageContent(reference: reference, semanticLabel: semanticLabel),
    );
  }
}

class const _FileImageContent({
  required final FileReference reference,
  required final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (context.watch<FilePreviewCubit>().state) {
    FilePreviewLoading() => const _ImageSquare(child: PregoActivityIndicator(color: null)),
    FilePreviewShowsImage(:final bytes, :final mime) => _LoadedMarkdownImage(
      image: LoadedMessageImage(
        bytes: bytes,
        provider: _boundedImageProvider(provider: MemoryImage(bytes)),
        mime: mime,
        actionFilename: reference.fileName,
        originalUri: null,
      ),
      filename: reference.fileName,
      semanticLabel: semanticLabel,
    ),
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
    FilePreviewUnavailable() => _UnavailableFileImage(reference: reference, semanticLabel: semanticLabel),
  };
}

/// A file that shows no picture here. The preview a tap opens reads it, and
/// shows it or says why it can't.
class const _UnavailableFileImage({
  required final FileReference reference,
  required final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _UnavailableImage(
    semanticLabel: semanticLabel ?? reference.fileName,
    onTap: () => unawaited(showFilePreview(context: context, reference: reference)),
  );
}

class const _UnavailableImage({
  required final String? semanticLabel,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: LinkedPictureScope.maybeOf(context) ?? onTap,
        child: const _ImageSquare(child: _ImageUnavailableIcon()),
      ),
    ),
  );
}

/// The square every state of a picture keeps, so the text around it stays put.
class const _ImageSquare({required final Widget? child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: FilePartWidget.previewSize,
    height: FilePartWidget.previewSize,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.prego.colors.bgSurface2,
      borderRadius: BorderRadius.circular(context.prego.radius.xs),
    ),
    child: child,
  );
}

class const _ImageUnavailableIcon() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Icon(
    TablerRegular.photo_off,
    size: context.prego.spacing.x6l,
    color: context.prego.colors.textTertiary,
  );
}

class const _LoadedMarkdownImage({
  required final MessageImageViewerImage image,
  required final String? filename,
  required final String? semanticLabel,
}) extends StatefulWidget {
  @override
  State<_LoadedMarkdownImage> createState() => _LoadedMarkdownImageState();
}

class _LoadedMarkdownImageState() extends State<_LoadedMarkdownImage> {
  final _heroTag = UniqueKey();
  bool _isDecoded = false;

  @override
  void didUpdateWidget(covariant _LoadedMarkdownImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image.provider != widget.image.provider) _isDecoded = false;
  }

  void _markDecoded() {
    if (_isDecoded) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isDecoded) setState(() => _isDecoded = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final openLink = _isDecoded ? null : LinkedPictureScope.maybeOf(context);
    final canTap = _isDecoded || openLink != null;
    return Semantics(
      button: _isDecoded,
      link: openLink != null,
      label: (openLink == null ? null : widget.semanticLabel) ?? context.loc.sessionDetailImageOpen,
      child: MouseRegion(
        cursor: canTap ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: !_isDecoded
              ? openLink
              : () => unawaited(
                  showImageAttachmentViewer(
                    context: context,
                    image: widget.image,
                    heroPresentation: ImageAttachmentHeroPresentation.cropped,
                    filename: widget.filename,
                    heroTag: _heroTag,
                  ),
                ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            heightFactor: 1,
            child: SizedBox(
              width: FilePartWidget.previewSize,
              child: Hero(
                tag: _heroTag,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(context.prego.radius.xs),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image(
                      image: widget.image.provider,
                      fit: BoxFit.cover,
                      semanticLabel: widget.semanticLabel,
                      frameBuilder: (_, child, frame, _) {
                        if (frame != null) _markDecoded();
                        return child;
                      },
                      errorBuilder: (_, _, _) => const _ImageUnavailableIcon(),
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
