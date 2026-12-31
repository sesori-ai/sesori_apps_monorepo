import "dart:io";
import "dart:typed_data";

import "package:injectable/injectable.dart";
import "package:path/path.dart" as path;

import "temporary_directory_client.dart";

/// Keeps a previewed file on disk while its preview is open, each in a fresh
/// folder under the app's own one in the platform's temporary directory: a web view plays a local
/// video only from a file, and a large file never fits in memory.
@lazySingleton
class PreviewFileStorage({required final TemporaryDirectoryClient _temporaryDirectoryClient}) {
  // Linux shares its temporary directory with every other app, so the name says
  // whose folder this is.
  static const _folderName = "com.sesori.file_previews";

  Future<Directory> get _folder async =>
      Directory(path.join((await _temporaryDirectoryClient.directory).path, _folderName));

  /// A folder on the volume every file is written to.
  Future<String> get root async => (await _temporaryDirectoryClient.directory).path;

  /// Creates an empty file with [extension], such as `.mp4`, and returns its
  /// path.
  Future<String> create({required String extension}) async {
    final folder = await (await (await _folder).create(recursive: true)).createTemp();
    return (await File(path.join(folder.path, "file$extension")).create()).path;
  }

  /// Adds [bytes] to the end of the file [create] made at [filePath].
  Future<void> append({required String filePath, required Uint8List bytes}) async {
    await File(filePath).writeAsBytes(bytes, mode: FileMode.append, flush: true);
  }

  Future<Uint8List> read({required String filePath}) => File(filePath).readAsBytes();

  /// Writes a page that plays the video at [filePath] beside it, and returns
  /// the page's path.
  Future<String> writeVideoPage({required String filePath}) async {
    final page = File(path.join(path.dirname(filePath), "index.html"));
    await page.writeAsString(_page(video: path.basename(filePath)), flush: true);
    return page.path;
  }

  /// Deletes the folder of [filePath], a file or page made here, if it is still
  /// there.
  Future<void> delete({required String filePath}) async {
    final folder = Directory(path.dirname(filePath));
    if (folder.existsSync()) await folder.delete(recursive: true);
  }

  /// Deletes what earlier runs left behind, such as after a crash. Runs once at
  /// app start, before any preview opens.
  Future<void> deleteLeftovers() async {
    final folder = await _folder;
    if (folder.existsSync()) await folder.delete(recursive: true);
  }

  /// A page that shows [video], a file beside it, fitted to the view, with the
  /// platform's playback controls.
  static String _page({required String video}) =>
      """
<!doctype html>
<html>
<head>
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>html,body{margin:0;height:100%;background:#000}video{width:100%;height:100%;object-fit:contain}</style>
</head>
<body><video src="$video" controls playsinline></video></body>
</html>
""";
}
