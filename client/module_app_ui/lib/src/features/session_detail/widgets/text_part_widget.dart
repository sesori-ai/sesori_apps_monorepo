import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart"
    show isInlineMessageAttachmentWithinSizeLimit, maxInlineMessageAttachmentBytes;
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: MarkdownBody(
        data: text,
        selectable: false,
        onTapLink: onTapLink,
        imageBuilder: (uri, title, alt) => MarkdownMessageImage(
          uri: uri,
          semanticLabel: alt,
        ),
        styleSheet: buildChatMessageMarkdownStyleSheet(prego: context.prego),
        blockSyntaxes: sessionMarkdownBlockSyntaxes,
        inlineSyntaxes: sessionMarkdownInlineSyntaxes,
        builders: buildSessionMarkdownBuilders(
          highlightEnabled: !isStreaming,
          copyTooltip: context.loc.sessionDetailCopy,
          onTapLink: onTapLink,
        ),
      ),
    );
  }
}

const _maxDecodedImageDimension = 2048;

class const MarkdownMessageImage({
  super.key,
  required final Uri uri,
  required final String? semanticLabel,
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
    if (provider == null) return _FileImage(uri: widget.uri, semanticLabel: widget.semanticLabel);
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
class const _FileImage({required final Uri uri, required final String? semanticLabel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final raw = uri.toString();
    // Sheets show a session's text without its cubit, so only an absolute path
    // resolves there.
    final directory = context.read<SessionDetailCubit?>()?.state.hydratedSession?.directory;
    final reference = directory == null
        ? parseAbsoluteFileReference(raw: raw)
        : parseFileReference(raw: raw, sessionDirectory: directory);
    if (reference == null) return const _ImageUnavailable();
    return BlocProvider<FilePreviewCubit>(
      key: ValueKey(reference.absolutePath),
      create: (_) => SessionDetailPresentationScope.read(context).createFilePreviewCubit(reference: reference),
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
    FilePreviewLoading() => SizedBox.square(
      dimension: FilePartWidget.previewSize,
      child: ColoredBox(
        color: context.prego.colors.bgSurface2,
        child: const Center(child: PregoActivityIndicator(color: null)),
      ),
    ),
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
    // The preview reads the file once more, and says why it can't be shown.
    FilePreviewShowsText() || FilePreviewShowsPdf() || FilePreviewShowsVideo() || FilePreviewUnavailable() => Semantics(
      button: true,
      label: semanticLabel ?? reference.fileName,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => unawaited(showFilePreview(context: context, reference: reference)),
          child: const _ImageUnavailable(),
        ),
      ),
    ),
  };
}

class const _ImageUnavailable() extends StatelessWidget {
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
    return Semantics(
      button: _isDecoded,
      label: context.loc.sessionDetailImageOpen,
      child: MouseRegion(
        cursor: _isDecoded ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: !_isDecoded
              ? null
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
                      errorBuilder: (_, _, _) => const _ImageUnavailable(),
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
