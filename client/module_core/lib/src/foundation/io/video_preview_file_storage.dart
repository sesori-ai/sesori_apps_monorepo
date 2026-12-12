import "dart:io";
import "dart:typed_data";

import "package:injectable/injectable.dart";
import "package:path/path.dart" as path;

import "temporary_directory_client.dart";

/// Writes a previewed video, beside a page that plays it, into a fresh folder
/// under the platform's temporary directory: a web view plays a local video
/// only from a file.
@lazySingleton
class VideoPreviewFileStorage({required final TemporaryDirectoryClient _temporaryDirectoryClient}) {
  /// Writes [bytes] as a video with [extension], such as `.mp4`, and returns
  /// the path of the page that plays it.
  Future<String> write({required Uint8List bytes, required String extension}) async {
    final folder = await (await _temporaryDirectoryClient.directory).createTemp("sesori_video_");
    final video = "video$extension";
    await File(path.join(folder.path, video)).writeAsBytes(bytes, flush: true);
    final page = File(path.join(folder.path, "index.html"));
    await page.writeAsString(_page(video: video), flush: true);
    return page.path;
  }

  /// Deletes the folder [write] made for the page at [pagePath].
  Future<void> delete({required String pagePath}) async {
    await Directory(path.dirname(pagePath)).delete(recursive: true);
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
