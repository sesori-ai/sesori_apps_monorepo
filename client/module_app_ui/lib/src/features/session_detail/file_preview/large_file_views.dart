import "package:flutter/foundation.dart" show defaultTargetPlatform;
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";

const _changeDuration = Duration(milliseconds: 200);
const _progressDuration = Duration(milliseconds: 300);
const _messageWidth = 300.0;

/// Up to this text scale the long text's bar has its words beside its button.
const _sideBySideTextScale = 1.3;

/// A file over the preview limit: its size, and a button that loads it, or
/// plays a video.
class const LargeFileOffer({
  super.key,
  required final String fileName,
  required final int byteLength,
  required final bool isVideo,
  required final VoidCallback onLoad,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final size = _sizeOf(loc: loc, bytes: byteLength);
    return _Message(
      progress: null,
      title: loc.filePreviewOverLimit(fileName, size),
      body: loc.filePreviewOverLimitBody,
      action: isVideo ? loc.filePreviewPlay(size) : loc.filePreviewLoadAnyway(size),
      hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
      onAction: onLoad,
    );
  }
}

/// How far a file over the preview limit is loaded.
class const LargeFileProgressView({
  super.key,
  required final FilePreviewLoadingAnyway progress,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final FilePreviewLoadingAnyway(:loadedBytes, :byteLength, :waitsForConnection) = progress;
    return _Message(
      progress: (value: loadedBytes / byteLength, waits: waitsForConnection),
      title: _loadedOf(loc: loc, loadedBytes: loadedBytes, byteLength: byteLength, text: loc.filePreviewLoaded),
      body: waitsForConnection ? loc.filePreviewConnectionLost : null,
      action: loc.filePreviewCancel,
      hierarchy: PregoButtonsSolidHierarchy.secondary,
      onAction: onCancel,
    );
  }
}

/// A file over the preview limit that did not load, for [reason].
class const LargeFileInterruptedView({
  super.key,
  required final FilePreviewInterruption reason,
  required final VoidCallback onTryAgain,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _Message(
    progress: null,
    title: context.loc.filePreviewFailed,
    body: _reasonText(loc: context.loc, reason: reason),
    action: context.loc.filePreviewTryAgain,
    hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
    onAction: onTryAgain,
  );
}

/// This device has too little free space for the file.
class const LargeFileNeedsSpaceView({
  super.key,
  required final String fileName,
  required final int byteLength,
  required final int freeBytes,
  required final VoidCallback onTryAgain,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return _Message(
      progress: null,
      title: switch (defaultTargetPlatform) {
        TargetPlatform.iOS || TargetPlatform.android => loc.filePreviewNoSpacePhone,
        TargetPlatform.macOS ||
        TargetPlatform.windows ||
        TargetPlatform.linux ||
        TargetPlatform.fuchsia => loc.filePreviewNoSpaceComputer,
      },
      body: loc.filePreviewNoSpaceBody(
        fileName,
        _sizeOf(loc: loc, bytes: byteLength),
        _sizeOf(loc: loc, bytes: freeBytes),
      ),
      action: loc.filePreviewTryAgain,
      hierarchy: PregoButtonsSolidHierarchy.secondary,
      onAction: onTryAgain,
    );
  }
}

/// The loaded start of a long text as [source], over a bar that says how much
/// of it that is and loads more. The bar goes once the text is complete.
class const LongTextView({
  super.key,
  required final FilePreviewShowsLongText text,
  required final VoidCallback onLoadMore,
  required final Widget source,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // A file that shrank below what is loaded is not complete, but changed.
    final complete = text.loadedBytes >= text.byteLength && text.more is! LongTextInterrupted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: MediaQuery.removePadding(context: context, removeBottom: !complete, child: source),
        ),
        AnimatedSize(
          duration: context.isReducedMotion ? Duration.zero : _changeDuration,
          alignment: Alignment.topCenter,
          child: complete ? const SizedBox(width: double.infinity) : _LongTextBar(text: text, onLoadMore: onLoadMore),
        ),
      ],
    );
  }
}

class const _LongTextBar({
  required final FilePreviewShowsLongText text,
  required final VoidCallback onLoadMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final FilePreviewShowsLongText(:loadedBytes, :byteLength, :more) = text;
    final status = switch (more) {
      LongTextLoading(waitsForConnection: true) => loc.filePreviewConnectionLost,
      LongTextInterrupted(:final reason) => _reasonText(loc: loc, reason: reason) ?? loc.filePreviewFailed,
      LongTextIdle() || LongTextLoading() => _loadedOf(
        loc: loc,
        loadedBytes: loadedBytes,
        byteLength: byteLength,
        text: loc.filePreviewFirstPart,
      ),
    };
    final message = AnimatedSwitcher(
      duration: context.isReducedMotion ? Duration.zero : _changeDuration,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [...previous, ?current],
      ),
      child: Text(
        key: ValueKey(status),
        status,
        style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
      ),
    );
    final button = PregoButtonsSolid(
      label: switch (more) {
        LongTextInterrupted() => loc.filePreviewTryAgain,
        LongTextIdle() || LongTextLoading() => loc.filePreviewLoadMore,
      },
      hierarchy: PregoButtonsSolidHierarchy.secondary,
      size: PregoButtonsSolidSize.md,
      isLoading: more is LongTextLoading,
      onPressed: onLoadMore,
    );
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        PregoSpacing.xl,
        PregoSpacing.lg,
        PregoSpacing.xl,
        PregoSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: MediaQuery.textScalerOf(context).scale(1) > _sideBySideTextScale
          // Beside the button, large text would wrap at every word.
          ? OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.center,
              spacing: PregoSpacing.lg,
              overflowSpacing: PregoSpacing.md,
              children: [message, button],
            )
          : Row(
              spacing: PregoSpacing.lg,
              children: [
                Expanded(child: message),
                button,
              ],
            ),
    );
  }
}

/// One centred message with its button, under a progress bar while loading.
class const _Message({
  required final ({double value, bool waits})? progress,
  required final String title,
  required final String? body,
  required final String action,
  required final PregoButtonsSolidHierarchy hierarchy,
  required final VoidCallback onAction,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final duration = context.isReducedMotion ? Duration.zero : _changeDuration;
    return Center(
      // Large text on a small phone can be taller than the page.
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.fromSTEB(
          PregoSpacing.x2l,
          PregoSpacing.x2l,
          PregoSpacing.x2l,
          PregoSpacing.x2l + MediaQuery.paddingOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _messageWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (progress case (:final value, :final waits)?) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(PregoRadius.full),
                  child: TweenAnimationBuilder(
                    tween: Tween<double>(end: value),
                    duration: context.isReducedMotion ? Duration.zero : _progressDuration,
                    builder: (context, shown, _) => TweenAnimationBuilder(
                      tween: ColorTween(end: waits ? prego.colors.textTertiary : prego.colors.fgBrandPrimary),
                      duration: duration,
                      builder: (context, color, _) => LinearProgressIndicator(
                        value: shown,
                        minHeight: 6,
                        backgroundColor: prego.colors.borderSecondary,
                        color: color,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: PregoSpacing.lg),
              ],
              Text(
                title,
                textAlign: TextAlign.center,
                style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary),
              ),
              AnimatedSize(
                duration: duration,
                child: AnimatedSwitcher(
                  duration: duration,
                  child: switch (body) {
                    final body? => Padding(
                      padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xs),
                      child: Text(
                        body,
                        textAlign: TextAlign.center,
                        style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
                      ),
                    ),
                    null => const SizedBox(width: double.infinity),
                  },
                ),
              ),
              const SizedBox(height: PregoSpacing.xl),
              // Shrinks rather than cutting the size off its end in large text.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: PregoButtonsSolid(
                  label: action,
                  hierarchy: hierarchy,
                  size: PregoButtonsSolidSize.md,
                  onPressed: onAction,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String? _reasonText({required AppLocalizations loc, required FilePreviewInterruption reason}) => switch (reason) {
  FilePreviewInterruption.changed => loc.filePreviewChanged,
  FilePreviewInterruption.otherComputer => loc.filePreviewOtherComputer,
  FilePreviewInterruption.failed => null,
};

const _megabyte = 1000 * 1000;
const _gigabyte = 1000 * _megabyte;

/// [bytes] such as "68 MB" or "2.1 GB", in the decimal units phones and
/// computers show.
String _sizeOf({required AppLocalizations loc, required int bytes}) => bytes < _gigabyte
    ? loc.filePreviewMegabytes((bytes / _megabyte).round().toString())
    : loc.filePreviewGigabytes((bytes / _gigabyte).toStringAsFixed(1));

/// [text] with [loadedBytes] in the unit [byteLength] shows in, or with its own
/// while it is smaller, never rounded up to more than is loaded.
String _loadedOf({
  required AppLocalizations loc,
  required int loadedBytes,
  required int byteLength,
  required String Function(String loaded, String total) text,
}) => text(
  switch (loadedBytes ~/ _megabyte) {
    final megabytes when byteLength < _gigabyte => megabytes.toString(),
    final megabytes when loadedBytes < _gigabyte => loc.filePreviewMegabytes(megabytes.toString()),
    _ => (loadedBytes ~/ (_gigabyte ~/ 10) / 10).toStringAsFixed(1),
  },
  _sizeOf(loc: loc, bytes: byteLength),
);
