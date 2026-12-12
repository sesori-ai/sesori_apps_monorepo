import "dart:io";
import "dart:typed_data";

import "package:path/path.dart" as path;
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _FixedTemporaryDirectoryProvider({required final Directory _directory}) implements TemporaryDirectoryProvider {
  @override
  Future<Directory> temporaryDirectory() async => _directory;
}

void main() {
  late Directory temporaryDirectory;
  late VideoPreviewFileStorage storage;

  setUp(() {
    temporaryDirectory = Directory.systemTemp.createTempSync("video_preview_storage_test_");
    addTearDown(() => temporaryDirectory.deleteSync(recursive: true));
    storage = VideoPreviewFileStorage(
      temporaryDirectoryClient: TemporaryDirectoryClient(
        provider: _FixedTemporaryDirectoryProvider(directory: temporaryDirectory),
      ),
    );
  });

  test("writes the video beside a page that plays it, and deletes both", () async {
    final bytes = Uint8List.fromList([0, 0, 0, 24]);

    final pagePath = await storage.write(bytes: bytes, extension: ".mov");

    final folder = path.dirname(pagePath);
    expect(path.isWithin(temporaryDirectory.path, folder), isTrue);
    expect(File(path.join(folder, "video.mov")).readAsBytesSync(), bytes);
    expect(File(pagePath).readAsStringSync(), contains('<video src="video.mov" controls playsinline>'));

    await storage.delete(pagePath: pagePath);
    expect(Directory(folder).existsSync(), isFalse);
  });
}
