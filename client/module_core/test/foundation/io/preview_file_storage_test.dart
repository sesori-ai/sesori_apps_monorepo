import "dart:io";
import "dart:typed_data";

import "package:path/path.dart" as path;
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _FixedCacheDirectoryProvider({required final Directory _directory}) implements ApplicationCacheDirectoryProvider {
  @override
  Future<Directory> applicationCacheDirectory() async => _directory;
}

void main() {
  late Directory temporaryDirectory;
  late PreviewFileStorage storage;

  setUp(() {
    temporaryDirectory = Directory.systemTemp.createTempSync("preview_storage_test_");
    addTearDown(() => temporaryDirectory.deleteSync(recursive: true));
    storage = PreviewFileStorage(
      cacheDirectoryProvider: _FixedCacheDirectoryProvider(directory: temporaryDirectory),
    );
  });

  test("writes a file part by part, with a page that plays it, and deletes both", () async {
    final filePath = await storage.create(extension: ".mov");
    await storage.append(filePath: filePath, bytes: Uint8List.fromList([0, 0]));
    await storage.append(filePath: filePath, bytes: Uint8List.fromList([0, 24]));

    expect(path.isWithin(temporaryDirectory.path, filePath), isTrue);
    expect(path.extension(filePath), ".mov");
    expect(await storage.read(filePath: filePath), [0, 0, 0, 24]);

    final pagePath = await storage.writeVideoPage(filePath: filePath, autoplay: false);
    expect(path.dirname(pagePath), path.dirname(filePath));
    expect(File(pagePath).readAsStringSync(), contains('<video src="file.mov" controls playsinline>'));
    await storage.writeVideoPage(filePath: filePath, autoplay: true);
    expect(File(pagePath).readAsStringSync(), contains('<video src="file.mov" controls playsinline autoplay>'));

    await storage.delete(filePath: pagePath);
    expect(Directory(path.dirname(path.dirname(pagePath))).listSync(), isEmpty);
    // Deleting it twice is harmless.
    await storage.delete(filePath: pagePath);
  });

  test("clears the previews earlier runs left, and nothing else", () async {
    final left = await storage.create(extension: ".mov");
    final others = [
      for (final other in [
        path.join(path.dirname(path.dirname(left)), "notes", "file"),
        path.join(temporaryDirectory.path, "file_previews", "file"),
      ])
        File(other)..createSync(recursive: true),
    ];

    await storage.deleteLeftovers();

    expect(File(left).existsSync(), isFalse);
    expect([for (final other in others) other.existsSync()], everyElement(isTrue));
    expect(File(await storage.create(extension: ".mov")).existsSync(), isTrue);
  });

  test("has nothing to clear before the first preview", () async {
    await storage.deleteLeftovers();
    expect(temporaryDirectory.listSync(), isEmpty);
  });

  test("works behind a link, as macOS' /var is one, and keeps what is not ours there", () async {
    final target = Directory(path.join(temporaryDirectory.path, "target"))..createSync();
    final link = Link(path.join(temporaryDirectory.path, "link"))..createSync(target.path);
    final linked = PreviewFileStorage(
      cacheDirectoryProvider: _FixedCacheDirectoryProvider(directory: Directory(link.path)),
    );
    final left = await linked.create(extension: ".mov");
    final foreign = File(path.join(target.path, "sesori_file_previews", "foreign.txt"))..createSync();

    await linked.deleteLeftovers();

    expect(File(left).existsSync(), isFalse);
    expect(foreign.existsSync(), isTrue);
    // Creating a link needs extra rights on Windows.
  }, testOn: "!windows");

  for (final (name, cachePath) in [("empty", ""), ("relative", "cache")]) {
    test("touches nothing when the cache path is $name", () async {
      final nowhere = PreviewFileStorage(
        cacheDirectoryProvider: _FixedCacheDirectoryProvider(directory: Directory(cachePath)),
      );

      await IOOverrides.runZoned(() async {
        await expectLater(nowhere.deleteLeftovers(), throwsA(isA<FileSystemException>()));
        await expectLater(nowhere.create(extension: ".mov"), throwsA(isA<FileSystemException>()));
      }, createDirectory: (path) => fail("Used the folder $path"));
    });
  }
}
