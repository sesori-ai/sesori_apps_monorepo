import "dart:io";

import "package:code_assets/code_assets.dart";
import "package:hooks/hooks.dart";

/// The macOS shims, by source file in `native/`: each builds into a dylib of
/// the same name, linked against its frameworks.
const Map<String, List<String>> _macosLibraries = {
  "macos_power_observer": ["IOKit", "CoreFoundation"],
  "macos_keychain": ["Security", "CoreFoundation"],
};

void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets || input.config.code.targetOS != OS.macOS) return;
    final minimum = input.config.code.macOS.deploymentVersion;
    for (final MapEntry(key: name, value: frameworks) in _macosLibraries.entries) {
      final source = input.packageRoot.resolve("native/$name.c");
      final library = input.outputDirectory.resolve("$name.dylib");
      final result = await Process.run("clang", [
        "-dynamiclib",
        "-fblocks",
        "-O2",
        "-mmacos-version-min=${minimum.major}.${minimum.minor}.${minimum.patch}",
        for (final framework in frameworks) ...["-framework", framework],
        source.toFilePath(),
        "-o",
        library.toFilePath(),
      ]);
      if (result.exitCode != 0) throw StateError("macOS $name build failed: ${result.stderr}");
      output.dependencies.add(source);
      output.assets.code.add(
        CodeAsset(
          package: input.packageName,
          name: "$name.dylib",
          file: library,
          linkMode: DynamicLoadingBundled(),
        ),
      );
    }
  });
}
