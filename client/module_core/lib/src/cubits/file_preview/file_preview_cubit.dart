import "dart:async";
import "dart:typed_data";

import "package:bloc/bloc.dart";
import "package:path/path.dart" as path;

import "../../foundation/io/video_preview_file_storage.dart";
import "../../foundation/models/file_preview/file_preview_result.dart";
import "../../foundation/models/file_reference/file_reference.dart";
import "../../logging/logging.dart";
import "../../repositories/file_preview_repository.dart";
import "file_preview_state.dart";

/// Loads one file's preview once, for as long as its preview screen is open.
/// A video's files live as long as the cubit.
class FilePreviewCubit({
  required final FilePreviewRepository _repository,
  required final VideoPreviewFileStorage _videoFiles,
  required final FileReference reference,
}) extends Cubit<FilePreviewState> {
  this : super(const FilePreviewLoading()) {
    unawaited(_load());
  }

  String? _videoPagePath;

  Future<void> _load() async {
    final next = switch (await _repository.load(path: reference.absolutePath)) {
      FilePreviewTextContent(:final content) => FilePreviewShowsText(content: content),
      FilePreviewImageContent(:final bytes, :final mime) => FilePreviewShowsImage(bytes: bytes, mime: mime),
      FilePreviewPdfContent(:final bytes) => FilePreviewShowsPdf(bytes: bytes),
      FilePreviewVideoContent(:final bytes) => await _writeVideo(bytes: bytes),
      FilePreviewContentUnavailable(:final reason) => FilePreviewUnavailable(reason: reason),
      FilePreviewBridgeTooOld() => const FilePreviewUnavailable(reason: FilePreviewUnavailableReason.bridgeTooOld),
      FilePreviewFailed(:final innerError, :final stackTrace) => _failed(error: innerError, stackTrace: stackTrace),
    };
    if (!isClosed) emit(next);
  }

  Future<FilePreviewState> _writeVideo({required Uint8List bytes}) async {
    // Closed while the video downloaded: nothing will show it.
    if (isClosed) return state;
    try {
      final pagePath = await _videoFiles.write(
        bytes: bytes,
        // The bridge sends only videos whose extension the web views play.
        extension: path.extension(reference.absolutePath).toLowerCase(),
      );
      // Closed while it was written: close() saw no files to delete.
      if (isClosed) {
        await _deleteVideo(pagePath: pagePath);
        return state;
      }
      _videoPagePath = pagePath;
      return FilePreviewShowsVideo(pagePath: pagePath);
    } on Object catch (error, stackTrace) {
      return _failed(error: error, stackTrace: stackTrace);
    }
  }

  Future<void> _deleteVideo({required String pagePath}) async {
    try {
      await _videoFiles.delete(pagePath: pagePath);
    } on Object catch (error, stackTrace) {
      logw("Failed to delete the video preview at $pagePath", error, stackTrace);
    }
  }

  FilePreviewState _failed({
    required Object error,
    required StackTrace stackTrace,
  }) {
    loge("Failed to load the preview of ${reference.absolutePath}", error, stackTrace);
    return const FilePreviewUnavailable(reason: FilePreviewUnavailableReason.failed);
  }

  @override
  Future<void> close() async {
    if (_videoPagePath case final pagePath?) await _deleteVideo(pagePath: pagePath);
    await super.close();
  }
}
