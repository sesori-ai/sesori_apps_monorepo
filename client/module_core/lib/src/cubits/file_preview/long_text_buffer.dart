import "dart:convert";

import "../../foundation/models/file_preview/file_load_event.dart";

/// The loaded start of a text file. Bytes of a character cut at a part's end
/// wait for the next part.
class LongTextBuffer() {
  final _content = StringBuffer();
  late final _decoder = utf8.decoder.startChunkedConversion(StringConversionSink.fromStringSink(_content));

  int parts = 0;
  int loadedBytes = 0;
  String? changeMark;

  String get content => _content.toString();

  /// Adds the bytes of [part]. Throws a [FormatException] when they are not
  /// UTF-8.
  void add({required FileLoadPart part}) {
    _decoder.add(part.bytes);
    parts++;
    loadedBytes = part.loadedBytes;
    changeMark = part.changeMark;
    if (loadedBytes >= part.byteLength) _decoder.close();
  }
}
