import "dart:io";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

@lazySingleton
class FilesystemApi({required final RelayHttpApiClient _client}) {
  /// A preview can be tens of megabytes, so a slow link gets as long as a
  /// transcript attachment download.
  static const _previewTimeout = Duration(minutes: 2);

  /// Long enough for one part on a slow link.
  static const _partTimeout = Duration(minutes: 2);

  /// Whether a preview can play a video: Windows and Linux have no web view.
  @visibleForTesting
  static final playsVideo = !Platform.isWindows && !Platform.isLinux;

  /// Reads a preview of the file at the absolute [path] on the bridge's computer.
  ///
  /// An image preview can be tens of megabytes of base64, so it decodes off the
  /// UI isolate, and the file's content stays out of error reports.
  Future<ApiResponse<FilePreviewResponse>> readFilePreview({required OnlyComputer computer, required String path}) {
    return _client.postDecodedInBackground(
      path: "/filesystem/file",
      // A bridge that predates PDF or video previews ignores the opt-in and
      // answers unsupported for such a file, so the app shows it as it shows
      // any other binary file: "This file can't be previewed".
      body: FilePreviewRequest(path: path, acceptsPdf: true, acceptsVideo: playsVideo),
      fromJson: FilePreviewResponse.fromJson,
      sensitiveResponse: true,
      timeout: _previewTimeout,
      computer: computer,
    );
  }

  /// Reads part [part], of [filePartBytes], of the file at the absolute [path]
  /// on the bridge's computer. Only a bridge that answered with a too large
  /// file's size has this route.
  Future<ApiResponse<FilePartResponse>> readFilePart({
    required OnlyComputer computer,
    required String path,
    required int part,
  }) {
    return _client.postDecodedInBackground(
      path: "/filesystem/file-part",
      body: FilePartRequest(path: path, part: part),
      fromJson: FilePartResponse.fromJson,
      sensitiveResponse: true,
      timeout: _partTimeout,
      computer: computer,
    );
  }
}
