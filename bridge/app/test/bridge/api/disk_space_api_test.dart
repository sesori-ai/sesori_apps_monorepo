import "dart:io";

import "package:sesori_bridge/src/api/disk_space_api.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:test/test.dart";

import "../../helpers/fake_process_runner.dart";

void main() {
  test("macOS reads the Available column of df -Pk in bytes", () async {
    final processRunner = RecordingProcessRunner(
      stdout: """
Filesystem   1024-blocks      Used Available Capacity  Mounted on
/dev/disk3s5   971350180 907476660  36068864    97%    /System/Volumes/Data
""",
    );
    final api = DiskSpaceApi.forPlatform(processRunner: processRunner, platform: PlatformOs.macos);

    expect(await api.freeBytes(path: "/Users/dev"), 36068864 * 1024);
    expect(processRunner.executable, "df");
    expect(processRunner.arguments, ["-Pk", "/Users/dev"]);
  });

  test("Linux df parsing tolerates spaces in the filesystem name and mount point", () async {
    final processRunner = RecordingProcessRunner(
      stdout: """
Filesystem                 1024-blocks    Used Available Capacity Mounted on
//dev@nas/My Share           104857600 1048576 103809024       2% /media/My Share
""",
    );
    final api = DiskSpaceApi.forPlatform(processRunner: processRunner, platform: PlatformOs.linux);

    expect(await api.freeBytes(path: "/media/My Share/dev"), 103809024 * 1024);
  });

  test("df output without a filesystem line is a format error", () async {
    final api = DiskSpaceApi.forPlatform(
      processRunner: RecordingProcessRunner(stdout: "Filesystem 1024-blocks Used Available Capacity Mounted on\n"),
      platform: PlatformOs.macos,
    );

    await expectLater(api.freeBytes(path: "/Users/dev"), throwsA(isA<FormatException>()));
  });

  test("unparsable PowerShell output is a format error", () async {
    final api = DiskSpaceApi.forPlatform(
      processRunner: RecordingProcessRunner(stdout: "Get-Item : Cannot find path\r\n"),
      platform: PlatformOs.windows,
    );

    await expectLater(api.freeBytes(path: r"C:\Users\dev"), throwsA(isA<FormatException>()));
  });

  test("a failing df throws a ProcessException", () async {
    final api = DiskSpaceApi.forPlatform(
      processRunner: RecordingProcessRunner(exitCode: 1, stderr: "df: /nope: No such file or directory"),
      platform: PlatformOs.linux,
    );

    await expectLater(api.freeBytes(path: "/nope"), throwsA(isA<ProcessException>()));
  });

  test("Windows reads the home drive's free bytes from PowerShell", () async {
    final processRunner = RecordingProcessRunner(stdout: "53687091200\r\n");
    final api = DiskSpaceApi.forPlatform(processRunner: processRunner, platform: PlatformOs.windows);

    expect(await api.freeBytes(path: r"C:\Users\O'Neil"), 53687091200);
    expect(processRunner.executable, "powershell");
    expect(processRunner.arguments?.last, r"(Get-Item -LiteralPath 'C:\Users\O''Neil').PSDrive.Free");
  });
}
