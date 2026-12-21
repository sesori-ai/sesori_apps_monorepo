import 'dart:io';

const _unstamped = 'const bool bridgeStableRelease = false;';
const _stamped = 'const bool bridgeStableRelease = true;';

/// Marks the source as a stable release before the stable release jobs compile
/// it. Never commit the result.
///
/// Only dart:io, so it runs without this package's dependencies.
Future<void> main(List<String> args) async {
  if (args.isNotEmpty) {
    stderr.writeln('Usage: dart tool/stamp_stable_release.dart');
    exitCode = 1;
    return;
  }
  // The script is in bridge/app/tool/.
  final bridge = File(Platform.script.toFilePath()).parent.parent.parent;
  final file = File('${bridge.path}/sesori_bridge_foundation/lib/src/bridge_release.dart');
  final content = await file.readAsString();
  if (_unstamped.allMatches(content).length != 1) {
    stderr.writeln('Error: expected exactly one "$_unstamped" in ${file.path}');
    exitCode = 1;
    return;
  }
  await file.writeAsString(content.replaceFirst(_unstamped, _stamped));
  stdout.writeln('Stamped a stable release in ${file.path}');
}
