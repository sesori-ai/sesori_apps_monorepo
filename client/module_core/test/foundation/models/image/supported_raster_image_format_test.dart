import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

void main() {
  for (final (fileName, format) in [
    ("page.png", SupportedRasterImageFormat.png),
    ("Photo.JPG", SupportedRasterImageFormat.jpeg),
    ("photo.jpeg", SupportedRasterImageFormat.jpeg),
    ("clip.mp4", null),
    ("report.pdf", null),
    ("png", null),
  ]) {
    test("$fileName names ${format?.name ?? "no picture"}", () {
      expect(supportedRasterImageFormatForFileName(fileName: fileName), format);
    });
  }
}
