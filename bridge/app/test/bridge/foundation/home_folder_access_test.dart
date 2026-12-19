import "dart:io";

import "package:sesori_bridge/src/foundation/home_folder_access.dart";
import "package:test/test.dart";

void main() {
  group("HomeFolderAccess", () {
    test("off macOS the home folder is open, and nothing is probed", () async {
      final access = HomeFolderAccess.forTesting(
        isMacOS: false,
        open: ({required path}) => throw StateError("probed"),
      );

      expect(await access.isOpen(), isTrue);
    });

    test("on macOS it is open when the privacy database opens, which takes Full Disk Access", () async {
      final opened = <String>[];
      final access = HomeFolderAccess.forTesting(isMacOS: true, open: ({required path}) async => opened.add(path));

      expect(await access.isOpen(), isTrue);
      expect(opened, [HomeFolderAccess.protectedFilePath]);
    });

    test("on macOS a refused or failed open means gated", () async {
      for (final code in [1, 13, 2]) {
        final access = HomeFolderAccess.forTesting(
          isMacOS: true,
          open: ({required path}) => throw FileSystemException("Cannot open", path, OSError("refused", code)),
        );

        expect(await access.isOpen(), isFalse, reason: "errno $code");
      }
    });
  });
}
