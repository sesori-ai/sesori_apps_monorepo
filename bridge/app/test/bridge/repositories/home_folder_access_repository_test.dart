import "dart:io";

import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/foundation/gated_folders.dart";
import "package:sesori_bridge/src/repositories/home_folder_access_repository.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:test/test.dart";

const _gated = GatedFolders(homePath: "/Users/me");

void main() {
  group("HomeFolderAccessRepository", () {
    test("on Linux and Windows the home folder is open, and nothing is probed", () async {
      for (final platform in [PlatformOs.linux, PlatformOs.windows]) {
        final api = _Api(error: null);
        final repository = HomeFolderAccessRepository(platform: platform, filesystem: api, gated: _gated);

        expect(await repository.isOpen(), isTrue);
        expect(api.opens, 0);
      }
    });

    test("on macOS it is open when the privacy database opens, which takes Full Disk Access", () async {
      final api = _Api(error: null);

      expect(
        await HomeFolderAccessRepository(platform: PlatformOs.macos, filesystem: api, gated: _gated).isOpen(),
        isTrue,
      );
      expect(api.opens, 1);
    });

    test("the unreadable folders are the gated ones until Full Disk Access is granted", () async {
      final denied = _Api(error: const FileSystemException("Cannot open", "TCC.db", OSError("refused", 1)));

      expect(
        await HomeFolderAccessRepository(
          platform: PlatformOs.macos,
          filesystem: denied,
          gated: _gated,
        ).unreadableFolders(),
        same(_gated),
      );
      expect(
        await HomeFolderAccessRepository(
          platform: PlatformOs.macos,
          filesystem: _Api(error: null),
          gated: _gated,
        ).unreadableFolders(),
        isNull,
      );
      expect(
        await HomeFolderAccessRepository(
          platform: PlatformOs.linux,
          filesystem: denied,
          gated: _gated,
        ).unreadableFolders(),
        isNull,
      );
    });

    test("on macOS a refused or failed open means gated", () async {
      for (final code in [1, 13, 2]) {
        final api = _Api(error: FileSystemException("Cannot open", "TCC.db", OSError("refused", code)));

        expect(
          await HomeFolderAccessRepository(platform: PlatformOs.macos, filesystem: api, gated: _gated).isOpen(),
          isFalse,
          reason: "errno $code",
        );
      }
    });
  });
}

class _Api({required final FileSystemException? error}) extends FilesystemApi {
  int opens = 0;

  @override
  Future<void> openAndClose({required String path}) async {
    expect(path, HomeFolderAccessRepository.privacyDatabasePath);
    opens++;
    if (error case final error?) throw error;
  }
}
