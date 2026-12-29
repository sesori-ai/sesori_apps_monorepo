import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

@lazySingleton
class FilesystemApi({required final RelayHttpApiClient _client}) {
  /// A preview can be tens of megabytes, so a slow link gets as long as a
  /// transcript attachment download.
  static const _previewTimeout = Duration(minutes: 2);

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
      body: FilePreviewRequest(path: path, acceptsPdf: true, acceptsVideo: true),
      fromJson: FilePreviewResponse.fromJson,
      sensitiveResponse: true,
      timeout: _previewTimeout,
      computer: computer,
    );
  }
}
