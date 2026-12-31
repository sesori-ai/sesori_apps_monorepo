import "dart:convert";

import "../../foundation/models/file_preview/file_load_event.dart";

/// The loaded start of a text file. Bytes of a character cut at a part's end
/// wait for the next part.
class LongTextBuffer() {
  final _content = StringBuffer();
  late final _decoder = utf8.decoder.startChunkedConversion(StringConversionSink.fromStringSink(_content));

  int _parts = 0;
  int _loadedBytes = 0;
  String? _changeMark;

  /// How many parts were added.
  int get parts => _parts;

  /// How much of the file they hold.
  int get loadedBytes => _loadedBytes;

  /// The mark of the last part, or null before the first.
  String? get changeMark => _changeMark;

  String get content => _content.toString();

  /// Adds the bytes of [part]. Throws a [FormatException] when they are not
  /// UTF-8.
  void add({required FileLoadPart part}) {
    _decoder.add(part.bytes);
    _parts++;
    _loadedBytes = part.loadedBytes;
    _changeMark = part.changeMark;
    if (_loadedBytes >= part.byteLength) _decoder.close();
  }
}
