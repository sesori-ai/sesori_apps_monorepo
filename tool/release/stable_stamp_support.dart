import 'dart:io';

const _constantPath = 'bridge/sesori_bridge_foundation/lib/src/bridge_release.dart';
const _stampToolPath = 'bridge/app/tool/stamp_stable_release.dart';

/// Tells a stable release job whether to stamp the product it builds.
///
/// Production can be submitted from any older tag, and a tag from before the
/// stamp has neither the constant nor the tool. Prints `legacy` for such a tag,
/// which is built without the stamp, and `stamp` for a product that has both.
/// Fails when it has only one of them, or when the job's desktop staging tool
/// can't stamp.
///
/// It runs with the product's Dart SDK, so it uses only dart:io and no recent
/// language features.
void main(List<String> args) {
  final String source;
  final String? stagingTool;
  switch (args) {
    case ['--source', final path]:
      source = path;
      stagingTool = null;
    case ['--source', final path, '--staging-tool', final tool]:
      source = path;
      stagingTool = tool;
    default:
      _fail('Usage: dart stable_stamp_support.dart --source <product checkout> [--staging-tool <file>]');
      return;
  }
  if (!Directory('$source/bridge/app').existsSync()) {
    _fail('No bridge source at $source');
    return;
  }

  final missing = [
    for (final path in [_constantPath, _stampToolPath])
      if (!File('$source/$path').existsSync()) path,
  ];
  if (missing.length == 2) {
    stdout.writeln('legacy');
    return;
  }
  if (missing.isNotEmpty) {
    _fail('This source can only be stamped in part: ${missing.single} is missing');
    return;
  }
  if (stagingTool != null && !File(stagingTool).readAsStringSync().contains('addFlag("stable-release"')) {
    _fail('$stagingTool does not support --stable-release, so the desktop helper would not be stamped');
    return;
  }
  stdout.writeln('stamp');
}

void _fail(String message) {
  stderr.writeln('::error::$message');
  exitCode = 1;
}
