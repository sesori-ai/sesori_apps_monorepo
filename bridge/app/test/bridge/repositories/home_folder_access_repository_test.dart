import "dart:io";

import "package:path/path.dart" as p;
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

  group("mayRead", () {
    late String home;

    setUp(() {
      final root = Directory.systemTemp.createTempSync("path_access_guard_").resolveSymbolicLinksSync();
      addTearDown(() => Directory(root).deleteSync(recursive: true));
      home = p.join(root, "home");
      Directory(p.join(home, "Documents", "thesis")).createSync(recursive: true);
      Directory(p.join(home, "code", "app")).createSync(recursive: true);
      Link(p.join(home, "code", "thesis")).createSync(p.join(home, "Documents", "thesis"));
      Link(p.join(home, "code", "app-link")).createSync(p.join(home, "code", "app"));
    });

    HomeFolderAccessRepository repository({required bool fullDiskAccess}) => HomeFolderAccessRepository(
      platform: PlatformOs.macos,
      filesystem: _Api(
        error: fullDiskAccess ? null : const FileSystemException("Cannot open", "TCC.db", OSError("refused", 1)),
        refusedUnder: p.join(home, "Documents"),
      ),
      gated: GatedFolders(homePath: home),
    );

    test("without Full Disk Access, refuses a gated folder and any link into one, reading nothing there", () async {
      final guard = repository(fullDiskAccess: false);

      expect(await guard.mayRead(path: p.join(home, "Documents", "thesis")), isFalse);
      // A link outside Documents whose target is inside it.
      expect(await guard.mayRead(path: p.join(home, "code", "thesis")), isFalse);
      expect(await guard.mayRead(path: p.join(home, "code", "thesis", "chapter")), isFalse);
      expect(await guard.mayRead(path: "/Volumes/Drive/work"), isFalse);
      expect(await guard.mayRead(path: "relative/path"), isFalse);
      expect(await guard.mayRead(path: p.join(home, "code", "app")), isTrue);
      expect(await guard.mayRead(path: p.join(home, "code", "app-link")), isTrue);
      expect(await guard.mayRead(path: p.join(home, "code", "gone", "deeper")), isTrue);
    });

    test("with Full Disk Access, every path can be read", () async {
      final guard = repository(fullDiskAccess: true);

      expect(await guard.mayRead(path: p.join(home, "code", "thesis")), isTrue);
      expect(await guard.mayRead(path: p.join(home, "Documents", "thesis")), isTrue);
      // Whether a path lies behind a gate does not change with access.
      expect(guard.isBehindGate(path: p.join(home, "code", "thesis")), isTrue);
      expect(guard.isBehindGate(path: p.join(home, "code", "app-link")), isFalse);
    });

    test("when HOME is a link, gates its real folders too, reading nothing there", () async {
      final homeLink = p.join(p.dirname(home), "home-link");
      Link(homeLink).createSync(home);
      final guard = HomeFolderAccessRepository(
        platform: PlatformOs.macos,
        filesystem: _Api(
          error: const FileSystemException("Cannot open", "TCC.db", OSError("refused", 1)),
          refusedUnder: p.join(home, "Documents"),
        ),
        gated: GatedFolders(homePath: homeLink),
      );

      expect(await guard.mayRead(path: p.join(homeLink, "Documents", "thesis")), isFalse);
      expect(await guard.mayRead(path: p.join(home, "Documents", "thesis")), isFalse);
      expect(await guard.mayRead(path: p.join(home, "code", "thesis")), isFalse);
      expect(await guard.mayRead(path: p.join(home, "code", "app")), isTrue);
    });
  });
}

/// The privacy database answering as [error] says, and the real file system
/// elsewhere, failing the test on any read under [refusedUnder].
class _Api({required final FileSystemException? error, final String? refusedUnder}) extends FilesystemApi {
  int opens = 0;

  @override
  Future<void> openAndClose({required String path}) async {
    expect(path, HomeFolderAccessRepository.privacyDatabasePath);
    opens++;
    if (error case final error?) throw error;
  }

  @override
  FileSystemEntityType entityType({required String path}) {
    _refuse(path: path);
    return super.entityType(path: path);
  }

  @override
  String? linkTarget({required String path}) {
    _refuse(path: path);
    return super.linkTarget(path: path);
  }

  void _refuse({required String path}) {
    if (refusedUnder case final gated? when p.equals(gated, path) || p.isWithin(gated, path)) fail("read gated $path");
  }
}
