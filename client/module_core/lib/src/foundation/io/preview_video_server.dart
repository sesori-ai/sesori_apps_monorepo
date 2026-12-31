import "dart:async";
import "dart:io";
import "dart:math";
import "dart:typed_data";

import "package:injectable/injectable.dart";

import "../../logging/logging.dart";

/// Serves a video to this app's own web view, which plays one before all of it
/// is loaded only from a web server.
@lazySingleton
class PreviewVideoServer() {
  static final _random = Random.secure();

  /// Serves a video of [byteLength] bytes, of type [mime], on this device only
  /// and at an address nobody can guess. [readPart] returns the video's part of
  /// [partBytes] with that number, or null when there will be none.
  ///
  /// Never log the address, nor an error's text, which may hold it.
  Future<PreviewVideoSession> start({
    required int byteLength,
    required int partBytes,
    required String mime,
    required Future<Uint8List?> Function({required int part}) readPart,
  }) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final secret = [for (var i = 0; i < 32; i++) _random.nextInt(256).toRadixString(16).padLeft(2, "0")].join();
    final session = PreviewVideoSession._(
      server: server,
      path: "/$secret",
      byteLength: byteLength,
      partBytes: partBytes,
      mime: mime,
      readPart: readPart,
    );
    server.listen(
      session._handle,
      onError: (Object error) => logw("The video preview's server failed: ${error.runtimeType.toString()}"),
    );
    return session;
  }
}

/// A video served at [address] until [close].
class PreviewVideoSession._({
  required final HttpServer _server,
  required final String _path,
  required final int _byteLength,
  required final int _partBytes,
  required final String _mime,
  required final Future<Uint8List?> Function({required int part}) _readPart,
}) {
  static final _range = RegExp(r"^bytes=(\d+)-(\d*)$");

  final Uri address = Uri(scheme: "http", host: _server.address.address, port: _server.port, path: _path);

  Future<void> close() => _server.close(force: true);

  Future<void> _handle(HttpRequest request) async {
    try {
      await _answer(request: request, response: request.response);
    } on Object catch (error) {
      // The player drops a request whenever it needs something else.
      logd("A video preview's request ended early: ${error.runtimeType}");
    }
  }

  /// Answers with no more than the rest of one part, whatever was asked for.
  /// Apple's player reads an answer to its end, even while it is paused, and
  /// asks for the next one only when it needs it.
  Future<void> _answer({required HttpRequest request, required HttpResponse response}) async {
    if (request.method != "GET" || request.uri.path != _path) {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return;
    }
    final range = _range.firstMatch(request.headers.value(HttpHeaders.rangeHeader) ?? "bytes=0-");
    final start = int.tryParse(range?.group(1) ?? "");
    if (start == null || start >= _byteLength) {
      response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
      response.headers.set(HttpHeaders.contentRangeHeader, "bytes */$_byteLength");
      await response.close();
      return;
    }
    final part = start ~/ _partBytes;
    final partStart = part * _partBytes;
    final lastAsked = int.tryParse(range?.group(2) ?? "") ?? _byteLength - 1;
    final last = [lastAsked, partStart + _partBytes - 1, _byteLength - 1].reduce(min);
    if (last < start) {
      response.statusCode = HttpStatus.badRequest;
      await response.close();
      return;
    }

    final bytes = await _readPart(part: part);
    if (bytes == null) {
      (await response.detachSocket(writeHeaders: false)).destroy();
      return;
    }
    response
      ..statusCode = HttpStatus.partialContent
      ..contentLength = last - start + 1;
    response.headers
      ..set(HttpHeaders.acceptRangesHeader, "bytes")
      ..set(HttpHeaders.contentRangeHeader, "bytes $start-$last/$_byteLength")
      ..set(HttpHeaders.contentTypeHeader, _mime)
      ..set(HttpHeaders.cacheControlHeader, "no-store");
    response.add(Uint8List.sublistView(bytes, start - partStart, last - partStart + 1));
    await response.close();
  }
}
