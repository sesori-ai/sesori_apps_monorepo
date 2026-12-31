import "dart:typed_data";

/// The outcome of asking the bridge for a file preview.
sealed class const FilePreviewResult();

/// A UTF-8 text file.
final class const FilePreviewTextContent({required final String content}) extends FilePreviewResult;

/// An image, decoded from the bridge's base64.
final class const FilePreviewImageContent({
  required final Uint8List bytes,
  required final String mime,
}) extends FilePreviewResult;

/// A PDF, decoded from the bridge's base64.
final class const FilePreviewPdfContent({required final Uint8List bytes}) extends FilePreviewResult;

/// A video, decoded from the bridge's base64.
final class const FilePreviewVideoContent({required final Uint8List bytes}) extends FilePreviewResult;

/// A file over the preview limit, of [byteLength] bytes, which can be read in
/// parts.
final class const FilePreviewOverLimitContent({
  required final int byteLength,
  required final LargeFileKind kind,
}) extends FilePreviewResult;

/// How a file over the preview limit shows once it is loaded.
sealed class const LargeFileKind();

/// Text shows its first part at once, and more of it on request.
final class const LargeTextFile() extends LargeFileKind;

/// Shows once all of it is on this device.
sealed class const LargeMediaFile() extends LargeFileKind;

final class const LargeImageFile({required final String mime}) extends LargeMediaFile;

final class const LargePdfFile() extends LargeMediaFile;

final class const LargeVideoFile({required final String mime}) extends LargeMediaFile;

/// The bridge answered but has nothing to show, for [reason].
final class const FilePreviewContentUnavailable({required final FilePreviewUnavailableReason reason})
    extends FilePreviewResult;

/// The bridge predates `POST /filesystem/file`.
final class const FilePreviewBridgeTooOld() extends FilePreviewResult;

/// The request failed in transport or on the bridge, or its image or PDF did not decode.
final class const FilePreviewFailed({
  required final Object innerError,
  required final StackTrace stackTrace,
}) extends FilePreviewResult;

enum FilePreviewUnavailableReason() {
  missing,
  tooLarge,

  /// A directory, a binary file, or text that is not UTF-8.
  unsupported,
  denied,

  /// The connected bridge cannot serve previews until it is updated.
  bridgeTooOld,
  failed,
}
