import "dart:io";
import "dart:typed_data";

import "package:injectable/injectable.dart";
import "package:path/path.dart" as path;

import "../platform/application_cache_directory_provider.dart";

/// Keeps a previewed file on disk while its preview is open, each in a fresh
/// folder in the app's own cache directory: a web view plays a local
/// video only from a file, and a large file never fits in memory.
@lazySingleton
class PreviewFileStorage({required final ApplicationCacheDirectoryProvider _cacheDirectoryProvider}) {
  static const _folderName = "sesori_file_previews";
  static const _previewPrefix = "preview_";

  Future<Directory> get _folder async => Directory(path.join(await root, _folderName));

  /// A folder on the volume every file is written to. Throws when the platform
  /// names no absolute path, which would mean the current folder.
  Future<String> get root async {
    final root = (await _cacheDirectoryProvider.applicationCacheDirectory()).path;
    if (!path.isAbsolute(root)) throw FileSystemException("The app's cache folder has no absolute path", root);
    return root;
  }

  /// Creates an empty file with [extension], such as `.mp4`, and returns its
  /// path.
  Future<String> create({required String extension}) async {
    final folder = await (await (await _folder).create(recursive: true)).createTemp(_previewPrefix);
    return (await File(path.join(folder.path, "file$extension")).create()).path;
  }

  /// Adds [bytes] to the end of the file [create] made at [filePath].
  Future<void> append({required String filePath, required Uint8List bytes}) async {
    await File(filePath).writeAsBytes(bytes, mode: FileMode.append, flush: true);
  }

  Future<Uint8List> read({required String filePath}) => File(filePath).readAsBytes();

  /// Writes a page that plays the video at [filePath] beside it, by itself with
  /// [autoplay], and returns the page's path.
  Future<String> writeVideoPage({required String filePath, required bool autoplay}) async {
    final page = File(path.join(path.dirname(filePath), "index.html"));
    await page.writeAsString(_page(video: path.basename(filePath), autoplay: autoplay), flush: true);
    return page.path;
  }

  /// Deletes the folder of [filePath], a file or page made here, if it is still
  /// there.
  Future<void> delete({required String filePath}) async {
    final folder = Directory(path.dirname(filePath));
    if (folder.existsSync()) await folder.delete(recursive: true);
  }

  /// Deletes the previews earlier runs left behind, such as after a crash, and
  /// nothing else in their folder. Runs once at app start, before any preview
  /// opens.
  Future<void> deleteLeftovers() async {
    final folder = await _folder;
    if (!folder.existsSync()) return;
    await for (final entry in folder.list(followLinks: false)) {
      if (entry is Directory && path.basename(entry.path).startsWith(_previewPrefix)) {
        await entry.delete(recursive: true);
      }
    }
  }

  /// A page that shows [video], a file beside it, fitted to the view, with the
  /// platform's playback controls.
  static String _page({required String video, required bool autoplay}) =>
      """
<!doctype html>
<html>
<head>
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>html,body{margin:0;height:100%;background:#000}video{width:100%;height:100%;object-fit:contain}</style>
</head>
<body><video src="$video" controls playsinline${autoplay ? " autoplay" : ""}></video></body>
</html>
""";
}
