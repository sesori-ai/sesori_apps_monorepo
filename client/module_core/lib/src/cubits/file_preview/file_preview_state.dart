import "dart:typed_data";

import "../../foundation/models/file_preview/file_preview_result.dart";

sealed class const FilePreviewState();

final class const FilePreviewLoading() extends FilePreviewState;

/// A UTF-8 text file.
final class const FilePreviewShowsText({required final String content}) extends FilePreviewState;

/// An image, decoded from the bridge's base64.
final class const FilePreviewShowsImage({
  required final Uint8List bytes,
  required final String mime,
}) extends FilePreviewState;

/// A PDF, decoded from the bridge's base64.
final class const FilePreviewShowsPdf({required final Uint8List bytes}) extends FilePreviewState;

/// A video, written beside the page at [pagePath] that plays it.
final class const FilePreviewShowsVideo({required final String pagePath}) extends FilePreviewState;

/// A PDF over the preview limit, loaded to [filePath].
final class const FilePreviewShowsPdfFile({required final String filePath}) extends FilePreviewState;

/// The start of a text over the preview limit, with more of it on request.
final class const FilePreviewShowsLongText({
  required final String content,
  required final int loadedBytes,
  required final int byteLength,
  required final LongTextMore more,
}) extends FilePreviewState;

/// What the rest of a [FilePreviewShowsLongText] is doing.
sealed class const LongTextMore();

/// Nothing is loading: there is more to ask for, or the text is complete.
final class const LongTextIdle() extends LongTextMore;

final class const LongTextLoading({required final bool waitsForConnection}) extends LongTextMore;

final class const LongTextInterrupted({required final FilePreviewInterruption reason}) extends LongTextMore;

/// A file over the preview limit, which loads only when asked for.
final class const FilePreviewOverLimit({
  required final int byteLength,

  /// Whether it is a video, which plays while it loads.
  required final bool isVideo,
}) extends FilePreviewState;

/// A video over the preview limit plays from [address] while it loads. Another
/// address replaces the one before. Never log it.
final class const FilePreviewStreamsVideo({
  required final Uri address,
  required final bool waitsForConnection,
}) extends FilePreviewState;

/// A file over the preview limit is loading.
final class const FilePreviewLoadingAnyway({
  required final int loadedBytes,
  required final int byteLength,
  required final bool waitsForConnection,
}) extends FilePreviewState;

/// A file over the preview limit did not load, and can be tried again.
final class const FilePreviewInterrupted({required final FilePreviewInterruption reason}) extends FilePreviewState;

enum FilePreviewInterruption() {
  /// The file changed on its computer meanwhile.
  changed,

  /// The app is connected to another computer.
  otherComputer,
  failed,
}

/// Not enough space on this device for a file of [byteLength] bytes.
final class const FilePreviewNeedsSpace({
  required final int byteLength,
  required final int freeBytes,
}) extends FilePreviewState;

/// Nothing to show, for [reason].
final class const FilePreviewUnavailable({required final FilePreviewUnavailableReason reason}) extends FilePreviewState;
