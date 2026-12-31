import "dart:io";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/filesystem_repository.dart";
import "request_handler.dart";

/// Handles `POST /filesystem/file-part` — returns one part of a file that is
/// too large for `POST /filesystem/file`, under the same rules. Every domain
/// outcome, such as a missing file, is answered with 200.
class ReadFilePartHandler({required final FilesystemRepository _filesystemRepository})
    extends BodyRequestHandler<FilePartRequest, FilePartResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/filesystem/file-part",
        fromJson: FilePartRequest.fromJson,
      );

  @override
  Future<FilePartResponse> handle({
    required RelayRequest request,
    required FilePartRequest body,
  }) async {
    final path = requirePreviewPath(request: request, path: body.path);
    if (body.offset < 0 || body.length < 1) {
      throw buildErrorResponse(request: request, status: 400, message: "invalid range");
    }

    try {
      return _filesystemRepository.readFilePart(absolutePath: path, offset: body.offset, length: body.length);
    } on FileSystemException catch (error, stackTrace) {
      Log.w("ReadFilePartHandler: failed to read $path", error, stackTrace);
      throw buildErrorResponse(request: request, status: 500, message: "failed to read file");
    }
  }
}
