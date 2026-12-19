import "dart:io";

import "package:sesori_bridge/src/api/home_folder_access_api.dart";
import "package:sesori_bridge/src/repositories/home_folder_access_repository.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:test/test.dart";

void main() {
  group("HomeFolderAccessRepository", () {
    test("on Linux and Windows the home folder is open, and nothing is probed", () async {
      for (final platform in [PlatformOs.linux, PlatformOs.windows]) {
        final api = _Api(error: null);
        final repository = HomeFolderAccessRepository(platform: platform, api: api);

        expect(await repository.isOpen(), isTrue);
        expect(api.opens, 0);
      }
    });

    test("on macOS it is open when the privacy database opens, which takes Full Disk Access", () async {
      final api = _Api(error: null);

      expect(await HomeFolderAccessRepository(platform: PlatformOs.macos, api: api).isOpen(), isTrue);
      expect(api.opens, 1);
    });

    test("on macOS a refused or failed open means gated", () async {
      for (final code in [1, 13, 2]) {
        final api = _Api(error: FileSystemException("Cannot open", "TCC.db", OSError("refused", code)));

        expect(
          await HomeFolderAccessRepository(platform: PlatformOs.macos, api: api).isOpen(),
          isFalse,
          reason: "errno $code",
        );
      }
    });
  });
}

class _Api({required final FileSystemException? error}) implements HomeFolderAccessApi {
  int opens = 0;

  @override
  Future<void> openPrivacyDatabase() async {
    opens++;
    if (error case final error?) throw error;
  }

  @override
  String? linkTarget({required String path}) =>
      throw UnimplementedError("Only the first run's folder check reads links");

  @override
  FileSystemEntityType typeOf({required String path}) => throw UnimplementedError("Only the folder check reads types");

  @override
  String readText({required String path}) => throw UnimplementedError("Only the folder check reads .git files");
}
