import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/foundation/filesystem_permission_validator.dart";
import "package:sesori_bridge/src/repositories/filesystem_repository.dart";
import "package:sesori_bridge/src/routing/read_file_part_handler.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_drive_roots_api.dart";
import "routing_test_helpers.dart";

void main() {
  group("ReadFilePartHandler", () {
    late Directory tempDir;
    late ReadFilePartHandler handler;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync("sesori_part_handler_");
      handler = ReadFilePartHandler(
        filesystemRepository: FilesystemRepository(
          filesystemApi: const FilesystemApi(),
          permissionValidator: const FilesystemPermissionValidator(),
          driveRootsApi: windowsDriveRootsApi,
        ),
      );
    });

    tearDown(() => tempDir.deleteSync(recursive: true));

    Future<FilePartResponse> read({required String path, required int part}) => handler.handle(
      request: makeRequest("POST", "/filesystem/file-part"),
      body: FilePartRequest(path: path, part: part),
    );

    test("handles only POST /filesystem/file-part", () {
      expect(handler.canHandle(makeRequest("POST", "/filesystem/file-part")), isTrue);
      expect(handler.canHandle(makeRequest("POST", "/filesystem/file")), isFalse);
    });

    test("returns whole parts, whatever smaller range a request names", () async {
      final path = "${tempDir.path}/clip.mov";
      File(path).writeAsBytesSync(Uint8List(maxFilePreviewBytes + 1));

      final response = await handler.handle(
        request: makeRequest("POST", "/filesystem/file-part"),
        body: FilePartRequest.fromJson({"path": path, "part": 0, "offset": 5, "length": 1}),
      );

      expect(
        response,
        isA<FilePartContent>()
            .having((part) => base64Decode(part.base64).length, "length", filePartBytes)
            .having((part) => part.byteLength, "byteLength", maxFilePreviewBytes + 1),
      );
      expect(await read(path: path, part: 20), isA<FilePartContent>().having((part) => part.base64, "base64", "AA=="));
      expect(await read(path: "${tempDir.path}/absent.txt", part: 0), const FilePartResponse.missing());
    });

    test("rejects a relative path, a parent segment or a negative part with 400", () async {
      for (final (path, part) in [
        ("notes.txt", 0),
        ("${tempDir.path}/../notes.txt", 0),
        ("${tempDir.path}/a.txt", -1),
      ]) {
        await expectLater(
          () => read(path: path, part: part),
          throwsA(isA<RelayResponse>().having((response) => response.status, "status", 400)),
          reason: "$path $part",
        );
      }
    });
  });
}
