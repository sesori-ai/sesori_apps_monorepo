import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/file_preview/file_load_event.dart";
import "../foundation/models/file_preview/long_text.dart";
import "../logging/logging.dart";
import "../repositories/file_preview_repository.dart";

/// Reads files over the preview limit in parts, one after another, and goes on
/// from the last finished part after a lost connection. Cancelling a stream
/// stops the loading.
@lazySingleton
class LargeFileLoadService({
  required final FilePreviewRepository _repository,
  required final ConnectionService _connection,
}) {
  /// How long to leave a connection alone that lost a part.
  static const _retryDelay = Duration(seconds: 1);

  /// Reads the file at [path] from part [firstPart] on: up to [maxParts], or to
  /// its end when null. [changeMark] is the mark of the parts before, or null
  /// at the file's start.
  Stream<FilePartEvent> _readParts({
    required OnlyComputer computer,
    required String path,
    required int firstPart,
    required int? maxParts,
    required String? changeMark,
  }) async* {
    var part = firstPart;
    var mark = changeMark;
    while (maxParts == null || part < firstPart + maxParts) {
      final result = await _readPart(computer: computer, path: path, part: part);
      switch (result) {
        case FileLoadPart(:final changeMark, :final byteLength) when mark != null && mark != changeMark:
          yield FileLoadChanged(byteLength: byteLength);
          return;
        case FileLoadPart():
          mark = result.changeMark;
          part++;
          yield result;
          if (result.loadedBytes >= result.byteLength) return;
        case final FileLoadChanged result:
          yield result;
          return;
        case final FileLoadWithinLimit result:
          yield result;
          return;
        case FileLoadStopped():
          yield result;
          return;
        case FileLoadConnectionLost():
          yield result;
          // Delegated, so a cancel ends the wait at once.
          yield* _untilConnected();
          yield const FileLoadConnectionBack();
      }
    }
  }

  /// Reads the next part of the text at [path] after [loaded], or its first part
  /// when null. A file that is not UTF-8 stops as unsupported.
  Stream<LongTextEvent> readText({
    required OnlyComputer computer,
    required String path,
    required LongText? loaded,
  }) =>
      _readParts(
        computer: computer,
        path: path,
        firstPart: loaded?.parts ?? 0,
        maxParts: 1,
        changeMark: loaded?.changeMark,
      ).map(
        (event) => switch (event) {
          FileLoadPart() => _textWith(loaded: loaded, part: event),
          FileLoadConnectionLost() => event,
          FileLoadConnectionBack() => event,
          FileLoadChanged() => event,
          FileLoadWithinLimit() => event,
          FileLoadStopped() => event,
        },
      );

  static LongTextEvent _textWith({required LongText? loaded, required FileLoadPart part}) {
    try {
      return LongTextLoaded(
        text: LongText.after(before: loaded, part: part),
      );
    } on FormatException {
      return const FileLoadStopped(reason: FileLoadStopReason.unsupported);
    }
  }

  /// Loads the file at [path], of [byteLength] bytes, to disk. Unless it
  /// finishes, nothing of it stays there.
  Stream<LargeFileEvent> loadToDisk({
    required OnlyComputer computer,
    required String path,
    required int byteLength,
  }) async* {
    final freeBytes = await _repository.freeBytes();
    if (freeBytes != null && freeBytes < byteLength) {
      yield LargeFileNeedsSpace(freeBytes: freeBytes);
      return;
    }
    final String filePath;
    try {
      filePath = await _repository.createFile(path: path);
    } on Object catch (error, stackTrace) {
      loge("Failed to create a file for the preview of $path", error, stackTrace);
      yield const FileLoadStopped(reason: FileLoadStopReason.failed);
      return;
    }
    var progress = LargeFileProgress(loadedBytes: 0, byteLength: byteLength, waitsForConnection: false);
    var finished = false;
    try {
      yield* _readParts(computer: computer, path: path, firstPart: 0, maxParts: null, changeMark: null)
          .asyncMap<LargeFileEvent>((event) async {
            switch (event) {
              case FileLoadPart():
                final failure = await _write(part: event, filePath: filePath);
                if (failure != null) return failure;
                return progress = LargeFileProgress(
                  loadedBytes: event.loadedBytes,
                  byteLength: event.byteLength,
                  waitsForConnection: false,
                );
              case FileLoadConnectionLost() || FileLoadConnectionBack():
                return LargeFileProgress(
                  loadedBytes: progress.loadedBytes,
                  byteLength: progress.byteLength,
                  waitsForConnection: event is FileLoadConnectionLost,
                );
              case FileLoadChanged():
                return event;
              case FileLoadWithinLimit():
                return event;
              case FileLoadStopped():
                return event;
            }
          })
          .takeWhileInclusive((event) => event is LargeFileProgress);
      if (progress.loadedBytes >= progress.byteLength) {
        yield LargeFileFinished(filePath: filePath);
        finished = true;
      }
    } finally {
      if (!finished) await _discard(filePath: filePath);
    }
  }

  /// Writes [part] to [filePath], and returns why that failed, or null.
  Future<LargeFileEvent?> _write({required FileLoadPart part, required String filePath}) async {
    try {
      await _repository.appendToFile(filePath: filePath, bytes: part.bytes);
      return null;
    } on Object catch (error, stackTrace) {
      loge("Failed to write a part of a file preview", error, stackTrace);
      final freeBytes = await _repository.freeBytes();
      return freeBytes != null && freeBytes < part.bytes.length
          ? LargeFileNeedsSpace(freeBytes: freeBytes)
          : const FileLoadStopped(reason: FileLoadStopReason.failed);
    }
  }

  Future<void> _discard({required String filePath}) async {
    try {
      await _repository.discardFile(filePath: filePath);
    } on Object catch (error, stackTrace) {
      logw("Failed to delete an unfinished file preview", error, stackTrace);
    }
  }

  /// One part, or a lost connection as soon as the app knows of it: a computer
  /// that went offline never answers.
  Future<FilePartResult> _readPart({
    required OnlyComputer computer,
    required String path,
    required int part,
  }) => Rx.merge<FilePartResult>([
    _repository.readPart(computer: computer, path: path, part: part).asStream(),
    _connection.status.where((status) => status is! ConnectionConnected).map((_) => const FileLoadConnectionLost()),
  ]).first;

  Stream<Never> _untilConnected() => Rx.timer(
    null,
    _retryDelay,
  ).switchMap((_) => _connection.status).takeWhile((status) => status is! ConnectionConnected).ignoreElements();
}
