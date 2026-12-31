import "package:freezed_annotation/freezed_annotation.dart";

part "file_preview.freezed.dart";
part "file_preview.g.dart";

/// The largest text or PDF file, in bytes, that `POST /filesystem/file`
/// returns. Images use [maxTranscriptImageBytes] instead.
///
/// Large enough for a self-contained HTML page with inline images. Such text
/// escaped twice as JSON, or a PDF as base64, stays far below the relay's
/// per-message cap (`RelayProtocol.maxMessageBytes`), and the response is
/// deflated.
const maxFilePreviewBytes = 20 * 1024 * 1024;

/// The size of the parts `POST /filesystem/file-part` returns; a file's last
/// part is shorter. The relay forwards a bridge's messages one after another,
/// so everything else from that computer waits while one part is on its way.
const filePartBytes = 1024 * 1024;

/// Asks the bridge for a read-only preview of the file at [path], which must
/// be absolute. The client resolves a relative reference before sending it.
@Freezed(fromJson: true, toJson: true)
sealed class FilePreviewRequest with _$FilePreviewRequest {
  const factory({
    required String path,
    // COMPATIBILITY 2026-11-09 (v1.12.0): apps that predate PDF previews omit
    // acceptsPdf and cannot parse a pdf response, so the bridge answers
    // unsupported for them. Remove the field, and serve every PDF, once the
    // minimum supported app sends it.
    @Default(false) bool acceptsPdf,
    // COMPATIBILITY 2026-12-12 (v1.x): apps that predate video previews omit
    // acceptsVideo and cannot parse a video response, so the bridge answers
    // unsupported for them. Remove the field, and serve every video, once the
    // minimum supported app sends it.
    @Default(false) bool acceptsVideo,
  }) = _FilePreviewRequest;

  factory fromJson(Map<String, dynamic> json) => _$FilePreviewRequestFromJson(json);
}

/// The bridge's answer to `POST /filesystem/file`. Every variant is a domain
/// outcome sent with HTTP 200, so a 404 means the bridge has no such route.
@Freezed(unionKey: "type", fromJson: true, toJson: true)
sealed class FilePreviewResponse with _$FilePreviewResponse {
  /// A UTF-8 text file of at most [maxFilePreviewBytes] bytes.
  @FreezedUnionValue("text")
  const factory text({
    required String content,
  }) = FilePreviewText;

  /// An image of at most [maxTranscriptImageBytes] bytes.
  @FreezedUnionValue("image")
  const factory image({
    required String mime,
    required String base64,
    required int byteLength,
  }) = FilePreviewImage;

  /// A PDF of at most [maxFilePreviewBytes] bytes, sent only when the request
  /// accepts PDFs.
  @FreezedUnionValue("pdf")
  const factory pdf({
    required String base64,
  }) = FilePreviewPdf;

  /// A video of at most [maxFilePreviewBytes] bytes, sent only when the
  /// request accepts videos.
  @FreezedUnionValue("video")
  const factory video({
    required String base64,
  }) = FilePreviewVideo;

  @FreezedUnionValue("missing")
  const factory missing() = FilePreviewMissing;

  /// Over the limit for its kind. The client can still read it in parts with a
  /// [FilePartRequest].
  @FreezedUnionValue("too_large")
  const factory tooLarge({
    // COMPATIBILITY 2026-12-31 (v2.0.3): null comes from a bridge that predates
    // file parts, so the client must not ask it for one. Make it non-nullable
    // once the minimum supported bridge sends it.
    required int? byteLength,
  }) = FilePreviewTooLarge;

  /// A directory, a binary file, or text that is not UTF-8.
  @FreezedUnionValue("unsupported")
  const factory unsupported() = FilePreviewUnsupported;

  /// The host refused the bridge permission to read the file.
  @FreezedUnionValue("denied")
  const factory denied() = FilePreviewDenied;

  factory fromJson(Map<String, dynamic> json) => _$FilePreviewResponseFromJson(json);
}

/// Asks the bridge for one part of the file at [path], which must be absolute
/// and too large for a [FilePreviewRequest]. Part 0 is the first
/// [filePartBytes] bytes, part 1 the next, and so on.
@Freezed(fromJson: true, toJson: true)
sealed class FilePartRequest with _$FilePartRequest {
  const factory({
    required String path,
    required int part,
  }) = _FilePartRequest;

  factory fromJson(Map<String, dynamic> json) => _$FilePartRequestFromJson(json);
}

/// The bridge's answer to `POST /filesystem/file-part`. Every variant is a
/// domain outcome sent with HTTP 200.
@Freezed(unionKey: "type", fromJson: true, toJson: true)
sealed class FilePartResponse with _$FilePartResponse {
  /// The whole part, which is empty past the file's end.
  @FreezedUnionValue("part")
  const factory part({
    required String base64,

    /// The size of the whole file.
    required int byteLength,

    /// Differs once the file changed. Compare it only for equality.
    required String changeMark,
  }) = FilePartContent;

  /// The file is not, or no longer, over the limit for its kind: a
  /// [FilePreviewRequest] reads it.
  @FreezedUnionValue("within_limit")
  const factory withinLimit() = FilePartWithinLimit;

  @FreezedUnionValue("missing")
  const factory missing() = FilePartMissing;

  /// Not a regular file, or one no preview can show.
  @FreezedUnionValue("unsupported")
  const factory unsupported() = FilePartUnsupported;

  /// The host refused the bridge permission to read the file.
  @FreezedUnionValue("denied")
  const factory denied() = FilePartDenied;

  factory fromJson(Map<String, dynamic> json) => _$FilePartResponseFromJson(json);
}
