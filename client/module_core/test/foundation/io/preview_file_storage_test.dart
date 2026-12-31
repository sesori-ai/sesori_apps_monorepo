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
  late PreviewFileStorage storage;

  setUp(() {
    temporaryDirectory = Directory.systemTemp.createTempSync("preview_storage_test_");
    addTearDown(() => temporaryDirectory.deleteSync(recursive: true));
    storage = PreviewFileStorage(
      temporaryDirectoryClient: TemporaryDirectoryClient(
        provider: _FixedTemporaryDirectoryProvider(directory: temporaryDirectory),
      ),
    );
  });

  test("writes a file part by part, with a page that plays it, and deletes both", () async {
    final filePath = await storage.create(extension: ".mov");
    await storage.append(filePath: filePath, bytes: Uint8List.fromList([0, 0]));
    await storage.append(filePath: filePath, bytes: Uint8List.fromList([0, 24]));

    expect(path.isWithin(temporaryDirectory.path, filePath), isTrue);
    expect(path.extension(filePath), ".mov");
    expect(await storage.read(filePath: filePath), [0, 0, 0, 24]);

    final pagePath = await storage.writeVideoPage(filePath: filePath);
    expect(path.dirname(pagePath), path.dirname(filePath));
    expect(File(pagePath).readAsStringSync(), contains('<video src="file.mov" controls playsinline>'));

    await storage.delete(filePath: pagePath);
    expect(Directory(path.dirname(path.dirname(pagePath))).listSync(), isEmpty);
    // Deleting it twice is harmless.
    await storage.delete(filePath: pagePath);
  });

  test("clears what earlier runs left, and nothing of anyone else", () async {
    // A shared temporary directory can hold folders that sound like ours.
    final others = [
      for (final name in ["sesori_video_exports", "sesori_preview_old", "recordings"])
        File(path.join(temporaryDirectory.path, name, "file"))..createSync(recursive: true),
    ];
    final left = await storage.create(extension: ".mov");

    await storage.deleteLeftovers();

    expect(File(left).existsSync(), isFalse);
    expect([for (final other in others) other.existsSync()], everyElement(isTrue));
    // Nothing left to clear.
    await storage.deleteLeftovers();
    expect(File(await storage.create(extension: ".mov")).existsSync(), isTrue);
  });
}
