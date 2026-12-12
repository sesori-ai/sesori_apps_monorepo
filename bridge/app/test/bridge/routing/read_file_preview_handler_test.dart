import "dart:io";

import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/foundation/filesystem_permission_validator.dart";
import "package:sesori_bridge/src/repositories/filesystem_repository.dart";
import "package:sesori_bridge/src/routing/read_file_preview_handler.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_drive_roots_api.dart";
import "routing_test_helpers.dart";

void main() {
  group("ReadFilePreviewHandler", () {
    late Directory tempDir;
    late ReadFilePreviewHandler handler;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync("sesori_preview_handler_");
      handler = ReadFilePreviewHandler(
        filesystemRepository: FilesystemRepository(
          filesystemApi: const FilesystemApi(),
          permissionValidator: const FilesystemPermissionValidator(),
          driveRootsApi: windowsDriveRootsApi,
        ),
      );
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    Future<FilePreviewResponse> read(String path) {
      return handler.handle(
        request: makeRequest("POST", "/filesystem/file"),
        body: FilePreviewRequest(path: path),
      );
    }

    test("handles only POST /filesystem/file", () {
      expect(handler.canHandle(makeRequest("POST", "/filesystem/file")), isTrue);
      expect(handler.canHandle(makeRequest("GET", "/filesystem/file")), isFalse);
    });

    test("returns the repository's preview", () async {
      File("${tempDir.path}/main.dart").writeAsStringSync("void main() {}");

      expect(await read("${tempDir.path}/main.dart"), const FilePreviewResponse.text(content: "void main() {}"));
      expect(await read("${tempDir.path}/absent.dart"), const FilePreviewResponse.missing());
    });

    test("passes the request's PDF opt-in to the repository", () async {
      File("${tempDir.path}/report.pdf").writeAsStringSync("%PDF-1.7");
      Future<FilePreviewResponse> readPdf({required bool acceptsPdf}) => handler.handle(
        request: makeRequest("POST", "/filesystem/file"),
        body: FilePreviewRequest(path: "${tempDir.path}/report.pdf", acceptsPdf: acceptsPdf),
      );

      expect(await readPdf(acceptsPdf: true), isA<FilePreviewPdf>());
      expect(await readPdf(acceptsPdf: false), const FilePreviewResponse.unsupported());
    });

    test("passes the request's video opt-in to the repository", () async {
      File("${tempDir.path}/demo.mp4").writeAsBytesSync([0, 0, 0, 0x18, 0x66, 0x74, 0x79, 0x70]);
      Future<FilePreviewResponse> readVideo({required bool acceptsVideo}) => handler.handle(
        request: makeRequest("POST", "/filesystem/file"),
        body: FilePreviewRequest(path: "${tempDir.path}/demo.mp4", acceptsVideo: acceptsVideo),
      );

      expect(await readVideo(acceptsVideo: true), isA<FilePreviewVideo>());
      expect(await readVideo(acceptsVideo: false), const FilePreviewResponse.unsupported());
    });

    test("rejects a relative path or a parent segment with 400", () async {
      for (final path in ["src/main.dart", "${tempDir.path}/../main.dart"]) {
        await expectLater(
          () => read(path),
          throwsA(isA<RelayResponse>().having((response) => response.status, "status", 400)),
          reason: path,
        );
      }
    });
  });
}
