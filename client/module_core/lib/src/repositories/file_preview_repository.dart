import "dart:convert";
import "dart:isolate";
import "dart:math" show min;
import "dart:typed_data";

import "package:injectable/injectable.dart";
import "package:path/path.dart" as path_;
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/filesystem_api.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../foundation/io/preview_file_storage.dart";
import "../foundation/models/file_preview/file_load_event.dart";
import "../foundation/models/file_preview/file_preview_result.dart";
import "../foundation/platform/free_disk_space.dart";
import "../foundation/platform/video_playback.dart";
import "../logging/logging.dart";

/// Loads read-only file previews from the connected bridge. Nothing is cached:
/// each preview reads the file as it is now. A loaded video, or any file over the
/// preview limit but text, is on disk until its preview discards it.
@lazySingleton
class FilePreviewRepository({
  required final FilesystemApi _api,
  required final PreviewFileStorage _files,
  required final FreeDiskSpace _diskSpace,
  required final VideoPlayback _videoPlayback,
}) {
  /// The images the bridge serves, by extension, with their MIME types.
  static const _imageMimeTypes = {
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".gif": "image/gif",
    ".webp": "image/webp",
  };

  Future<FilePreviewResult> load({required OnlyComputer computer, required String path}) async {
    final response = await _api.readFilePreview(
      path: path,
      computer: computer,
      acceptsVideo: _videoPlayback.isSupported,
    );
    return switch (response) {
      SuccessResponse(:final data) => await _resultFor(path: path, response: data),
      // COMPATIBILITY 2026-10-27 (v1.10.2): a bridge without the
      // /filesystem/file route answers 404, while every outcome of a bridge
      // that has it is a 200. Remove once no supported bridge predates the route.
      ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => const FilePreviewBridgeTooOld(),
      ErrorResponse(:final error) => FilePreviewFailed(
        innerError: error,
        stackTrace: error.stackTrace ?? StackTrace.current,
      ),
    };
  }

  /// Stages the video [bytes] of the file at [path] beside a page that plays
  /// it, and returns that page's path.
  Future<String> stageVideo({required String path, required Uint8List bytes}) async {
    final filePath = await createFile(path: path);
    await appendToFile(filePath: filePath, bytes: bytes);
    return await writeVideoPage(filePath: filePath, autoplay: false);
  }

  /// Creates an empty file on this device for the bytes of the file at [path],
  /// and returns its path.
  Future<String> createFile({required String path}) =>
      // A viewer may tell a file's format by its extension.
      _files.create(extension: path_.extension(path).toLowerCase());

  Future<void> appendToFile({required String filePath, required Uint8List bytes}) =>
      _files.append(filePath: filePath, bytes: bytes);

  Future<Uint8List> readFile({required String filePath}) => _files.read(filePath: filePath);

  /// Writes a page that plays the video at [filePath], by itself with
  /// [autoplay], and returns its path.
  Future<String> writeVideoPage({required String filePath, required bool autoplay}) =>
      _files.writeVideoPage(filePath: filePath, autoplay: autoplay);

  /// Deletes a file [createFile] made, or a video [stageVideo] staged, with
  /// everything beside it.
  Future<void> discardFile({required String filePath}) => _files.delete(filePath: filePath);

  /// Deletes the files earlier runs of the app left behind, such as after a
  /// crash.
  Future<void> deleteLeftovers() async {
    try {
      await _files.deleteLeftovers();
    } on Object catch (error, stackTrace) {
      logw("Failed to look for leftover file previews", error, stackTrace);
    }
  }

  /// The free space for [createFile]'s files, or null when this device does not
  /// say.
  Future<int?> freeBytes() async {
    try {
      return await _diskSpace.freeBytes(folder: await _files.root);
    } on Object catch (error, stackTrace) {
      logw("Failed to read this device's free space", error, stackTrace);
      return null;
    }
  }

  /// Reads part [part], of [filePartBytes], of the file at [path] on
  /// [computer].
  Future<FilePartResult> readPart({
    required OnlyComputer computer,
    required String path,
    required int part,
  }) async {
    switch (await _api.readFilePart(computer: computer, path: path, part: part)) {
      case SuccessResponse(data: FilePartContent(:final base64, :final byteLength, :final changeMark)):
        final Uint8List bytes;
        try {
          bytes = base64Decode(base64);
        } on FormatException catch (error, stackTrace) {
          loge("Failed to decode part $part of $path", error, stackTrace);
          return const FileLoadStopped(reason: FileLoadStopReason.failed);
        }
        final start = part * filePartBytes;
        // Cut short, or past the end: the file shrank while it was read.
        if (bytes.length != min(filePartBytes, byteLength - start)) return FileLoadChanged(byteLength: byteLength);
        return FileLoadPart(
          bytes: bytes,
          loadedBytes: start + bytes.length,
          byteLength: byteLength,
          changeMark: changeMark,
        );
      case SuccessResponse(data: FilePartWithinLimit()):
        return const FileLoadWithinLimit();
      case SuccessResponse(data: FilePartMissing()):
        return const FileLoadStopped(reason: FileLoadStopReason.missing);
      case SuccessResponse(data: FilePartUnsupported()):
        return const FileLoadStopped(reason: FileLoadStopReason.unsupported);
      case SuccessResponse(data: FilePartDenied()):
        return const FileLoadStopped(reason: FileLoadStopReason.denied);
      case ErrorResponse(error: DartHttpClientError(innerError: OtherComputerConnectedException())):
        return const FileLoadStopped(reason: FileLoadStopReason.otherComputer);
      // The request or its answer got lost on the way.
      case ErrorResponse(error: DartHttpClientError(:final innerError)):
        logw("Lost part $part of $path", innerError);
        return const FileLoadConnectionLost();
      case ErrorResponse(:final error):
        loge("Failed to load part $part of $path", error, error.stackTrace);
        return const FileLoadStopped(reason: FileLoadStopReason.failed);
    }
  }

  LargeFileKind _kindOf({required String path}) {
    final extension = path_.extension(path).toLowerCase();
    if (_imageMimeTypes[extension] case final mime?) return LargeImageFile(mime: mime);
    return switch (extension) {
      ".pdf" => const LargePdfFile(),
      ".mp4" || ".m4v" => const LargeVideoFile(mime: "video/mp4"),
      ".mov" => const LargeVideoFile(mime: "video/quicktime"),
      _ => const LargeTextFile(),
    };
  }

  Future<FilePreviewResult> _resultFor({required String path, required FilePreviewResponse response}) async {
    switch (response) {
      case FilePreviewText(:final content):
        return FilePreviewTextContent(content: content);
      case FilePreviewImage(:final mime, :final base64):
        try {
          return FilePreviewImageContent(bytes: await Isolate.run(() => base64Decode(base64)), mime: mime);
        } on FormatException catch (error, stackTrace) {
          return FilePreviewFailed(innerError: error, stackTrace: stackTrace);
        }
      case FilePreviewPdf(:final base64):
        try {
          return FilePreviewPdfContent(bytes: await Isolate.run(() => base64Decode(base64)));
        } on FormatException catch (error, stackTrace) {
          return FilePreviewFailed(innerError: error, stackTrace: stackTrace);
        }
      case FilePreviewVideo(:final base64):
        try {
          return FilePreviewVideoContent(bytes: await Isolate.run(() => base64Decode(base64)));
        } on FormatException catch (error, stackTrace) {
          return FilePreviewFailed(innerError: error, stackTrace: stackTrace);
        }
      case FilePreviewMissing():
        return const FilePreviewContentUnavailable(reason: FilePreviewUnavailableReason.missing);
      case FilePreviewTooLarge(:final byteLength?):
        final kind = _kindOf(path: path);
        // The bridge calls a large .m4v too large also when it can't be played.
        if (kind is LargeVideoFile && !_videoPlayback.isSupported) {
          return const FilePreviewContentUnavailable(reason: FilePreviewUnavailableReason.unsupported);
        }
        return FilePreviewOverLimitContent(byteLength: byteLength, kind: kind);
      // A bridge that sends no size can't read the file in parts either.
      case FilePreviewTooLarge():
        return const FilePreviewContentUnavailable(reason: FilePreviewUnavailableReason.tooLarge);
      case FilePreviewUnsupported():
        return const FilePreviewContentUnavailable(reason: FilePreviewUnavailableReason.unsupported);
      case FilePreviewDenied():
        return const FilePreviewContentUnavailable(reason: FilePreviewUnavailableReason.denied);
    }
  }
}
