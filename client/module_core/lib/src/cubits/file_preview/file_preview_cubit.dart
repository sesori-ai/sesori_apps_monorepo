import "dart:async";
import "dart:typed_data";

import "package:bloc/bloc.dart";

import "../../capabilities/server_connection/request_computer.dart";
import "../../foundation/models/file_preview/file_load_event.dart";
import "../../foundation/models/file_preview/file_preview_result.dart";
import "../../foundation/models/file_preview/long_text.dart";
import "../../foundation/models/file_reference/file_reference.dart";
import "../../logging/logging.dart";
import "../../repositories/file_preview_repository.dart";
import "../../services/large_file_load_service.dart";
import "../../services/video_stream_service.dart";
import "file_preview_state.dart";

/// Loads one file's preview, for as long as its preview screen is open. A file
/// over the preview limit loads once [loadAnyway] asks for it, and a video
/// plays meanwhile; a text shows its first part right away. What it keeps on this device lives as long as the
/// cubit.
class FilePreviewCubit({
  required final OnlyComputer _computer,
  required final FilePreviewRepository _repository,
  required final LargeFileLoadService _largeFiles,
  required final VideoStreamService _videos,
  required final FileReference reference,
}) extends Cubit<FilePreviewState> {
  this : super(const FilePreviewLoading()) {
    unawaited(_load());
  }

  /// The file on this device, or the page beside it, that the preview shows.
  String? _filePath;

  /// A file over the preview limit.
  ({int byteLength, LargeFileKind kind})? _large;
  LongText? _text;

  /// Whether the video that streams has started.
  bool _videoStarted = false;

  /// Whether it waits for the connection.
  bool _videoWaits = false;

  /// A video that cannot play while it loads.
  bool _videoNeedsWholeFile = false;
  StreamSubscription<void>? _loading;

  Future<void> _load() async {
    final next = switch (await _repository.load(path: reference.absolutePath, computer: _computer)) {
      FilePreviewTextContent(:final content) => FilePreviewShowsText(content: content),
      FilePreviewImageContent(:final bytes, :final mime) => FilePreviewShowsImage(bytes: bytes, mime: mime),
      FilePreviewPdfContent(:final bytes) => FilePreviewShowsPdf(bytes: bytes),
      FilePreviewVideoContent(:final bytes) => await _writeVideo(bytes: bytes),
      FilePreviewOverLimitContent(:final byteLength, :final kind) => _overLimit(byteLength: byteLength, kind: kind),
      FilePreviewContentUnavailable(:final reason) => FilePreviewUnavailable(reason: reason),
      FilePreviewBridgeTooOld() => const FilePreviewUnavailable(reason: FilePreviewUnavailableReason.bridgeTooOld),
      FilePreviewFailed(:final innerError, :final stackTrace) => _failed(error: innerError, stackTrace: stackTrace),
    };
    if (isClosed) return;
    emit(next);
    if (_large case (byteLength: _, kind: LargeTextFile())) _loadText();
  }

  FilePreviewState _overLimit({required int byteLength, required LargeFileKind kind}) {
    _large = (byteLength: byteLength, kind: kind);
    return switch (kind) {
      LargeTextFile() => const FilePreviewLoading(),
      LargeMediaFile() => FilePreviewOverLimit(byteLength: byteLength, isVideo: kind is LargeVideoFile),
    };
  }

  /// Loads a file over the preview limit from its start, or the first part of
  /// a text. Also tries again after an interruption.
  void loadAnyway() {
    // A second tap while the button fades out would leave the first running.
    unawaited(_loading?.cancel());
    switch (_large) {
      case null:
        return;
      case (byteLength: _, kind: LargeTextFile()):
        _text = null;
        _loadText();
      case (:final byteLength, kind: LargeVideoFile(:final mime)) when !_videoNeedsWholeFile:
        _streamVideo(byteLength: byteLength, mime: mime);
      case (:final byteLength, :final LargeMediaFile kind):
        emit(FilePreviewLoadingAnyway(loadedBytes: 0, byteLength: byteLength, waitsForConnection: false));
        _loading = _largeFiles
            .loadToDisk(computer: _computer, path: reference.absolutePath, byteLength: byteLength)
            .listen((event) => _onLargeFile(event: event, byteLength: byteLength, kind: kind));
    }
  }

  /// Stops loading and drops what is loaded.
  void cancelLoading() {
    final large = _large;
    if (large == null) return;
    // Loaded just now, and about to show.
    if (_filePath case final filePath?) {
      _filePath = null;
      unawaited(_discardFile(filePath: filePath));
    }
    _stop(
      next: FilePreviewOverLimit(byteLength: large.byteLength, isVideo: large.kind is LargeVideoFile),
    );
  }

  /// Loads the next part of a long text, or starts over when it changed.
  void loadMore() {
    if (state case FilePreviewShowsLongText(:final more)) {
      switch (more) {
        case LongTextInterrupted(reason: FilePreviewInterruption.changed):
          loadAnyway();
        case LongTextIdle() || LongTextInterrupted():
          _loadText();
        case LongTextLoading():
          break;
      }
    }
  }

  void _streamVideo({required int byteLength, required String mime}) {
    _videoStarted = false;
    _videoWaits = false;
    _loading = _videos
        .open(computer: _computer, path: reference.absolutePath, byteLength: byteLength, mime: mime)
        .listen(_onVideo);
  }

  void _onVideo(VideoStreamEvent event) {
    switch (event) {
      case VideoStreamReady(:final address):
        // It may be new because the app came back, with the connection still out.
        emit(FilePreviewStreamsVideo(address: address, waitsForConnection: _videoWaits));
      case FileLoadConnectionLost():
        _showVideoConnection(isLost: true);
      case FileLoadConnectionBack():
        _showVideoConnection(isLost: false);
      case VideoStreamNotStarting():
        if (!_videoStarted) _loadWholeVideo();
      case FileLoadChanged(:final byteLength):
        if (_large case (byteLength: _, :final kind)) _large = (byteLength: byteLength, kind: kind);
        _stop(next: const FilePreviewInterrupted(reason: FilePreviewInterruption.changed));
      case FileLoadWithinLimit():
        _startOver();
      case FileLoadStopped(:final reason):
        _stop(next: _stateFor(reason: reason));
    }
  }

  void _showVideoConnection({required bool isLost}) {
    _videoWaits = isLost;
    if (state case FilePreviewStreamsVideo(:final address)) {
      emit(FilePreviewStreamsVideo(address: address, waitsForConnection: isLost));
    }
  }

  /// The player shows the first picture of the video that streams.
  void videoStarted() => _videoStarted = true;

  /// The player gave up on the video that streams.
  void videoFailed() {
    // While the connection is lost, going on with it is what helps.
    if (state case FilePreviewStreamsVideo(waitsForConnection: false)) _loadWholeVideo();
  }

  void _loadWholeVideo() {
    _videoNeedsWholeFile = true;
    loadAnyway();
  }

  void _onLargeFile({required LargeFileEvent event, required int byteLength, required LargeMediaFile kind}) {
    switch (event) {
      case LargeFileProgress(:final loadedBytes, :final byteLength, :final waitsForConnection):
        emit(
          FilePreviewLoadingAnyway(
            loadedBytes: loadedBytes,
            byteLength: byteLength,
            waitsForConnection: waitsForConnection,
          ),
        );
      case LargeFileNeedsSpace(:final freeBytes):
        emit(FilePreviewNeedsSpace(byteLength: byteLength, freeBytes: freeBytes));
      case FileLoadChanged(:final byteLength):
        _large = (byteLength: byteLength, kind: kind);
        emit(const FilePreviewInterrupted(reason: FilePreviewInterruption.changed));
      case FileLoadWithinLimit():
        _startOver();
      case FileLoadStopped(:final reason):
        emit(_stateFor(reason: reason));
      case LargeFileFinished(:final filePath):
        _filePath = filePath;
        unawaited(_showFile(filePath: filePath, kind: kind));
    }
  }

  Future<void> _showFile({required String filePath, required LargeMediaFile kind}) async {
    FilePreviewState next;
    try {
      next = switch (kind) {
        LargeImageFile(:final mime) => FilePreviewShowsImage(
          bytes: await _repository.readFile(filePath: filePath),
          mime: mime,
        ),
        LargePdfFile() => FilePreviewShowsPdfFile(filePath: filePath),
        LargeVideoFile() => FilePreviewShowsVideo(
          pagePath: await _repository.writeVideoPage(filePath: filePath, autoplay: true),
        ),
      };
    } on Object catch (error, stackTrace) {
      next = _failed(error: error, stackTrace: stackTrace);
    }
    // Closed or cancelled meanwhile.
    if (!isClosed && _filePath == filePath) emit(next);
  }

  void _loadText() {
    _showText(more: const LongTextLoading(waitsForConnection: false));
    _loading = _largeFiles.readText(computer: _computer, path: reference.absolutePath, loaded: _text).listen(_onText);
  }

  void _onText(LongTextEvent event) {
    switch (event) {
      case LongTextLoaded(:final text):
        _text = text;
        _large = (byteLength: text.byteLength, kind: const LargeTextFile());
        _showText(more: const LongTextIdle());
      case FileLoadConnectionLost():
        _showText(more: const LongTextLoading(waitsForConnection: true));
      case FileLoadConnectionBack():
        _showText(more: const LongTextLoading(waitsForConnection: false));
      case FileLoadChanged(:final byteLength):
        _large = (byteLength: byteLength, kind: const LargeTextFile());
        _interruptText(next: const FilePreviewInterrupted(reason: FilePreviewInterruption.changed));
      case FileLoadWithinLimit():
        if (_text != null) {
          _interruptText(next: const FilePreviewInterrupted(reason: FilePreviewInterruption.changed));
        } else {
          _startOver();
        }
      case FileLoadStopped(:final reason):
        _interruptText(next: _stateFor(reason: reason));
    }
  }

  /// Stops loading on [next], unless trying again can help and some of the
  /// text already shows, which then stays.
  void _interruptText({required FilePreviewState next}) {
    if (next case FilePreviewInterrupted(:final reason) when _text != null) {
      unawaited(_loading?.cancel());
      _showText(more: LongTextInterrupted(reason: reason));
    } else {
      _stop(next: next);
    }
  }

  void _showText({required LongTextMore more}) {
    final byteLength = _large?.byteLength ?? 0;
    final text = _text;
    emit(
      switch (more) {
        _ when text != null => FilePreviewShowsLongText(
          content: text.content,
          loadedBytes: text.loadedBytes,
          byteLength: byteLength,
          more: more,
        ),
        LongTextLoading(waitsForConnection: true) => FilePreviewLoadingAnyway(
          loadedBytes: 0,
          byteLength: byteLength,
          waitsForConnection: true,
        ),
        LongTextLoading() || LongTextIdle() || LongTextInterrupted() => const FilePreviewLoading(),
      },
    );
  }

  /// Reads the preview again: the file no longer needs parts.
  void _startOver() {
    _large = null;
    _stop(next: const FilePreviewLoading());
    unawaited(_load());
  }

  void _stop({required FilePreviewState next}) {
    // The part on its way still arrives, so there is nothing to wait for.
    unawaited(_loading?.cancel());
    emit(next);
  }

  static FilePreviewState _stateFor({required FileLoadStopReason reason}) => switch (reason) {
    FileLoadStopReason.otherComputer => const FilePreviewInterrupted(reason: FilePreviewInterruption.otherComputer),
    FileLoadStopReason.failed => const FilePreviewInterrupted(reason: FilePreviewInterruption.failed),
    FileLoadStopReason.missing => const FilePreviewUnavailable(reason: FilePreviewUnavailableReason.missing),
    FileLoadStopReason.unsupported => const FilePreviewUnavailable(reason: FilePreviewUnavailableReason.unsupported),
    FileLoadStopReason.denied => const FilePreviewUnavailable(reason: FilePreviewUnavailableReason.denied),
  };

  Future<FilePreviewState> _writeVideo({required Uint8List bytes}) async {
    // Closed while the video downloaded: nothing will show it.
    if (isClosed) return state;
    try {
      final pagePath = await _repository.stageVideo(path: reference.absolutePath, bytes: bytes);
      // Closed while it was written: close() saw no files to delete.
      if (isClosed) {
        await _discardFile(filePath: pagePath);
        return state;
      }
      _filePath = pagePath;
      return FilePreviewShowsVideo(pagePath: pagePath);
    } on Object catch (error, stackTrace) {
      return _failed(error: error, stackTrace: stackTrace);
    }
  }

  Future<void> _discardFile({required String filePath}) async {
    try {
      await _repository.discardFile(filePath: filePath);
    } on Object catch (error, stackTrace) {
      logw("Failed to delete the file preview at $filePath", error, stackTrace);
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
    unawaited(_loading?.cancel());
    if (_filePath case final filePath?) await _discardFile(filePath: filePath);
    await super.close();
  }
}
