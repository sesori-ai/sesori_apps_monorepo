import "dart:io";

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

    Future<FilePartResponse> read({required String path, required int offset, required int length}) => handler.handle(
      request: makeRequest("POST", "/filesystem/file-part"),
      body: FilePartRequest(path: path, offset: offset, length: length),
    );

    test("handles only POST /filesystem/file-part", () {
      expect(handler.canHandle(makeRequest("POST", "/filesystem/file-part")), isTrue);
      expect(handler.canHandle(makeRequest("POST", "/filesystem/file")), isFalse);
    });

    test("returns the asked part", () async {
      File("${tempDir.path}/notes.txt").writeAsStringSync("abcdef");

      expect(
        await read(path: "${tempDir.path}/notes.txt", offset: 2, length: 3),
        isA<FilePartContent>()
            .having((part) => part.base64, "base64", "Y2Rl")
            .having((part) => part.byteLength, "byteLength", 6),
      );
      expect(
        await read(path: "${tempDir.path}/absent.txt", offset: 0, length: 3),
        const FilePartResponse.missing(),
      );
    });

    test("rejects a relative path, a parent segment or an invalid range with 400", () async {
      File("${tempDir.path}/notes.txt").writeAsStringSync("abcdef");
      for (final (path, offset, length) in [
        ("notes.txt", 0, 1),
        ("${tempDir.path}/../notes.txt", 0, 1),
        ("${tempDir.path}/notes.txt", -1, 1),
        ("${tempDir.path}/notes.txt", 0, 0),
      ]) {
        await expectLater(
          () => read(path: path, offset: offset, length: length),
          throwsA(isA<RelayResponse>().having((response) => response.status, "status", 400)),
          reason: "$path $offset $length",
        );
      }
    });
  });
}
