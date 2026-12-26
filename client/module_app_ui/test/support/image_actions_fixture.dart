import "dart:convert";
import "dart:typed_data";

import "package:flutter/widgets.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

class _MockImageClipboard() extends Mock implements ImageClipboard;

class _MockImageSharer() extends Mock implements ImageSharer;

/// Records the images the viewer saves.
class RecordingImageSaver() implements ImageSaver {
  final List<({Uint8List bytes, String mime, String filename})> saved = [];

  @override
  Future<ImageSaveResult> saveImage({
    required Uint8List bytes,
    required String mime,
    required String filename,
  }) async {
    saved.add((bytes: bytes, mime: mime, filename: filename));
    return ImageSaveResult.saved;
  }
}

/// The image actions a shell provides above its router, saving through [saver].
Widget imageActionsScope({required ImageSaver saver, required Widget? child}) => ImageActionsScope(
  imageSaver: () => saver,
  imageClipboard: _MockImageClipboard.new,
  imageSharer: _MockImageSharer.new,
  canShareImages: true,
  child: child ?? const SizedBox.shrink(),
);

/// A 1×1 transparent PNG.
final Uint8List onePixelPng = base64Decode(
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==",
);
