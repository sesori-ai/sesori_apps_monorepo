import "dart:convert";
import "dart:typed_data";

import "file_load_event.dart";

/// The loaded start of a text file over the preview limit.
class const LongText._({
  required final String content,

  /// How many parts are loaded.
  required final int parts,

  /// How much of the file they hold.
  required final int loadedBytes,

  /// The size of the whole file.
  required final int byteLength,

  /// The mark of the last part.
  required final String changeMark,

  /// The start of a character that was cut at the last part's end.
  required final Uint8List _cut,
}) {
  /// [before], or nothing at the file's start, with [part] after it. Throws a
  /// [FormatException] when the bytes are not UTF-8.
  factory after({required LongText? before, required FileLoadPart part}) {
    final bytes =
        (BytesBuilder(copy: false)
              ..add(before?._cut ?? Uint8List(0))
              ..add(part.bytes))
            .takeBytes();
    final end = part.loadedBytes >= part.byteLength ? bytes.length : _lastCharacterEnd(bytes: bytes);
    return LongText._(
      content: "${before?.content ?? ""}${utf8.decode(Uint8List.sublistView(bytes, 0, end))}",
      parts: (before?.parts ?? 0) + 1,
      loadedBytes: part.loadedBytes,
      byteLength: part.byteLength,
      changeMark: part.changeMark,
      cut: Uint8List.fromList(Uint8List.sublistView(bytes, end)),
    );
  }

  /// Where the last whole character of [bytes] ends. A character is up to four
  /// bytes long, and its first byte tells how many.
  static int _lastCharacterEnd({required Uint8List bytes}) {
    for (var length = 1; length < 4 && length <= bytes.length; length++) {
      final byte = bytes[bytes.length - length];
      // A byte inside a character: its first one is further back.
      if (byte & 0xC0 == 0x80) continue;
      final expected = switch (byte) {
        >= 0xF0 => 4,
        >= 0xE0 => 3,
        >= 0xC0 => 2,
        _ => 1,
      };
      return expected > length ? bytes.length - length : bytes.length;
    }
    return bytes.length;
  }
}
