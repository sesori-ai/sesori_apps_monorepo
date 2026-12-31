import "dart:async";
import "dart:typed_data";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../foundation/io/preview_video_server.dart";
import "../foundation/models/file_preview/file_load_event.dart";
import "../logging/logging.dart";
import "../platform/lifecycle_source.dart";
import "large_file_load_service.dart";

/// Plays videos over the preview limit while they load: serves one to the app's
/// own web view, and reads from the bridge only the parts the player asks for.
/// Nothing is written to disk here.
@lazySingleton
class VideoStreamService({
  required final LargeFileLoadService _files,
  required final PreviewVideoServer _server,
  required final LifecycleSource _lifecycle,
  @ignoreParam @visibleForTesting final ClockProvider _clock = const ClockProvider(),
}) {
  /// Apple's player gives up on a request after about a minute, without saying
  /// so, and then stands still for good.
  static const _playerPatience = Duration(seconds: 30);

  /// Serves the video at [path], of [byteLength] bytes, until the stream is
  /// cancelled.
  Stream<VideoStreamEvent> open({
    required OnlyComputer computer,
    required String path,
    required int byteLength,
    required String mime,
  }) {
    final events = StreamController<VideoStreamEvent>();
    final playerGaveUp = PublishSubject<void>();
    final parts = _VideoParts(
      readPart: ({required part, required changeMark}) => _files.readParts(
        computer: computer,
        path: path,
        firstPart: part,
        maxParts: 1,
        changeMark: changeMark,
      ),
      byteLength: byteLength,
      onEvent: events.add,
      onPartRead: ({required took}) {
        if (took > _playerPatience) playerGaveUp.add(null);
      },
      clock: _clock,
    );
    PreviewVideoSession? session;
    StreamSubscription<void>? opening;

    Future<void> serve() async {
      final before = session;
      try {
        final next = session = await _server.start(
          byteLength: byteLength,
          partBytes: filePartBytes,
          mime: mime,
          readPart: parts.read,
        );
        if (events.isClosed) return await next.close();
        events.add(VideoStreamReady(address: next.address));
      } on Object catch (error, stackTrace) {
        loge("Failed to serve a video preview", error, stackTrace);
        if (!events.isClosed) events.add(const FileLoadStopped(reason: FileLoadStopReason.failed));
      }
      await before?.close();
    }

    events
      ..onListen = () {
        opening = Rx.merge([
          _returnsToApp,
          playerGaveUp,
        ]).startWith(null).asyncMap((_) => serve()).listen(null);
      }
      ..onCancel = () async {
        unawaited(events.close());
        unawaited(playerGaveUp.close());
        unawaited(opening?.cancel());
        parts.close();
        await session?.close();
      };
    return events.stream;
  }

  /// The system may take the server's socket away while the app is suspended,
  /// without telling it.
  Stream<void> get _returnsToApp => _lifecycle.lifecycleStateStream
      .where((state) => state == LifecycleState.paused || state == LifecycleState.resumed)
      .distinct()
      .skip(1)
      .where((state) => state == LifecycleState.resumed);
}

/// Reads a video's parts one at a time, the newest request first, so jumping
/// ahead does not wait for what came before it.
class _VideoParts({
  required final Stream<FilePartEvent> Function({required int part, required String? changeMark}) _readPart,
  required final int _byteLength,
  required final void Function(VideoStreamEvent event) _onEvent,

  /// Reports how long a part took to arrive, with any lost connection.
  required final void Function({required Duration took}) _onPartRead,
  required final ClockProvider _clock,
}) {
  /// The player reads some parts twice, such as the one it starts in.
  static const _keptParts = 4;

  /// A player that has not started after this many parts never will before it
  /// has them all.
  static const _partsToStart = 16;

  final _kept = <int, Uint8List>{};
  final _waiting = <({int part, Completer<Uint8List?> bytes})>[];
  StreamSubscription<void>? _reading;
  String? _changeMark;
  int _partsRead = 0;
  bool _isClosed = false;

  /// The bytes of part [part], or null once closed.
  Future<Uint8List?> read({required int part}) {
    if (_isClosed) return Future.value(null);
    final bytes = Completer<Uint8List?>();
    _waiting.add((part: part, bytes: bytes));
    if (_reading == null) _readNext();
    return bytes.future;
  }

  void _readNext() {
    while (_waiting.isNotEmpty) {
      final next = _waiting.last;
      if (_kept[next.part] case final bytes?) {
        _waiting.removeLast();
        next.bytes.complete(bytes);
      } else {
        final since = _clock();
        _reading = _readPart(part: next.part, changeMark: _changeMark).listen(
          (event) => _onRead(event: event, part: next.part, since: since),
          onDone: _readNext,
        );
        return;
      }
    }
    _reading = null;
  }

  void _onRead({required FilePartEvent event, required int part, required DateTime since}) {
    switch (event) {
      case FileLoadPart(:final byteLength) when byteLength != _byteLength:
        _stop(event: FileLoadChanged(byteLength: byteLength));
      case FileLoadPart(:final bytes, :final changeMark):
        _changeMark = changeMark;
        if (_kept.length == _keptParts) _kept.remove(_kept.keys.first);
        _kept[part] = bytes;
        _onPartRead(took: _clock().difference(since));
        if (++_partsRead == _partsToStart) _onEvent(const VideoStreamNotStarting());
      case FileLoadConnectionLost():
        _onEvent(event);
      case FileLoadConnectionBack():
        _onEvent(event);
      case FileLoadChanged():
        _stop(event: event);
      case FileLoadWithinLimit():
        _stop(event: event);
      case FileLoadStopped():
        _stop(event: event);
    }
  }

  void _stop({required VideoStreamEvent event}) {
    close();
    _onEvent(event);
  }

  void close() {
    _isClosed = true;
    unawaited(_reading?.cancel());
    for (final waiting in _waiting) {
      waiting.bytes.complete(null);
    }
    _waiting.clear();
  }
}
