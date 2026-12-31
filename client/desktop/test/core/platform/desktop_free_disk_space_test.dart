import "dart:io";

import "package:flutter/foundation.dart";
import "package:flutter_test/flutter_test.dart";
import "package:sesori_desktop/core/platform/desktop_free_disk_space.dart";

void main() {
  (String, String)? ran;

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  Future<int> freeBytes({
    required TargetPlatform platform,
    required ProcessResult result,
  }) {
    debugDefaultTargetPlatformOverride = platform;
    return DesktopFreeDiskSpace.forTesting(
      runProcess: ({required executable, required arguments}) async {
        ran = (executable, arguments.last);
        return result;
      },
    ).freeBytes(folder: "/tmp/it's here");
  }

  test("reads the available blocks from df, also with spaces in the names", () async {
    expect(
      await freeBytes(
        platform: TargetPlatform.macOS,
        result: ProcessResult(
          0,
          0,
          "Filesystem     1024-blocks      Used Available Capacity  Mounted on\n"
              "/dev/my disk 3   971350180 703210456  40039062    95%    /Volumes/Data 2\n",
          "",
        ),
      ),
      40039062 * 1024,
    );
    expect(ran, ("df", "/tmp/it's here"));
  });

  test("reads the drive's free bytes on Windows, with the folder quoted", () async {
    expect(
      await freeBytes(
        platform: TargetPlatform.windows,
        result: ProcessResult(0, 0, "41000000\r\n", ""),
      ),
      41000000,
    );
    expect(ran, ("powershell", "(Get-Item -LiteralPath '/tmp/it''s here').PSDrive.Free"));
  });

  test("fails when the tool fails or says something else", () {
    for (final (result, error) in [
      (ProcessResult(0, 1, "", "no such folder"), throwsA(isA<ProcessException>())),
      (ProcessResult(0, 0, "nothing", ""), throwsFormatException),
    ]) {
      expect(
        freeBytes(platform: TargetPlatform.linux, result: result),
        error,
      );
    }
  });
}
