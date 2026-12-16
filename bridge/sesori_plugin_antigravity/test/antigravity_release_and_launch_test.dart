import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:test/test.dart";

void main() {
  const macArm = PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64);
  const macX64 = PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.x64);
  const linuxX64 = PlatformTarget(os: PlatformOs.linux, arch: PlatformArch.x64);
  const linuxArm = PlatformTarget(os: PlatformOs.linux, arch: PlatformArch.arm64);
  const winX64 = PlatformTarget(os: PlatformOs.windows, arch: PlatformArch.x64);
  const winArm = PlatformTarget(os: PlatformOs.windows, arch: PlatformArch.arm64);

  test("pins the independently verified official release", () {
    expect(
      (
        AntigravityIdentity.pluginId,
        AntigravityIdentity.upstreamAgentName,
        AntigravityRelease.registryCommit,
        AntigravityRelease.registryPackageVersion,
        AntigravityRelease.agentVersion,
        AntigravityRelease.personalOauthMethodId,
      ),
      (
        "antigravity",
        "Antigravity ACP Server",
        "3947e4d039bd5bcd1f250516161bdf7d98dff1a2",
        "1.5.29",
        "1.5.29",
        "oauth-personal",
      ),
    );
  });

  test("maps an independently verified artifact for every host target", () {
    final expected = <PlatformTarget, (String, String, int)>{
      macX64: (
        "darwin-x64/cli_mac_x64.tar.gz",
        "3a7daf4897fca675e52cba96a81a94feb8f62d78812b22c27d80621f3acecf5d",
        103991761,
      ),
      macArm: (
        "darwin-arm/cli_mac_arm64.tar.gz",
        "66fd36a9d337ab7328d1c5fc617724c2bc1e4cd42918c4cb59dcaa8e4c26e664",
        97139070,
      ),
      linuxX64: (
        "linux-x64/cli_linux_x64.tar.gz",
        "617ab53be8c77ad6c496ca9d3d108f569612b82785d639c69c45b0075b263555",
        117410993,
      ),
      linuxArm: (
        "linux-arm/cli_linux_arm64.tar.gz",
        "b9669b72775e0fe604ae71389b2b4fd34bf4a0dc8ed4edae7806349a677a6a20",
        107400959,
      ),
      winX64: (
        "windows-x64/cli_windows_x64.exe",
        "1e6bc614f11310a6c6e9c6d643d3309f071d7d9f099e7e24c9007f0fea59e88c",
        297797400,
      ),
      winArm: (
        "windows-arm/cli_windows_arm64.exe",
        "be5ea15ffb58c82f7f59ee028b0d59bde28e9ef18287671c6325810d4573fb59",
        279774016,
      ),
    };
    expect(
      expected.keys,
      unorderedEquals([
        for (final os in PlatformOs.values)
          for (final arch in PlatformArch.values) PlatformTarget(os: os, arch: arch),
      ]),
    );
    for (final MapEntry(key: target, value: facts) in expected.entries) {
      final artifact = AntigravityRelease.artifactFor(target: target);
      expect(
        artifact.url,
        "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.29-4984632496750592/${facts.$1}",
      );
      expect((artifact.sha256, artifact.bytes), (facts.$2, facts.$3));
    }
    expect(AntigravityRelease.binaryFileName(target: macX64), "antigravity");
    expect(AntigravityRelease.binaryFileName(target: linuxArm), "antigravity");
    expect(AntigravityRelease.binaryFileName(target: winArm), "antigravity.exe");
  });

  test("launches ACP with one process per session in the isolated profile", () {
    const binary = AntigravityRuntimeBinary(path: "/runtime/antigravity", target: linuxArm);
    final launch = const AntigravityLaunchSpecBuilder().build(
      binary: binary,
      geminiHome: "/profile",
      cwd: "/workspace",
      environment: const {"AGY_CLI_DISABLE_AUTO_UPDATE": "1"},
    );
    expect((launch.command, launch.cwd), (binary.path, "/workspace"));
    expect(launch.args, ["acp", "--process-per-session", "--gemini-dir", "/profile"]);
    expect(launch.includeParentEnvironment, isFalse);
    expect(launch.environment, {"AGY_CLI_DISABLE_AUTO_UPDATE": "1"});
  });

  test("builds login arguments for the same profile", () {
    expect(
      const AntigravityLaunchSpecBuilder().loginArguments(geminiHome: "/profile"),
      ["acp", "--login", "--gemini-dir", "/profile"],
    );
  });
}
